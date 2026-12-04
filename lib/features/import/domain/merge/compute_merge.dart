/// The merge decision: a pure function of (local rows, parsed document,
/// confirmed baby mapping) → [MergePlan].
///
/// This is the whole brain of the two-phone sync (`docs/PLAN-sync-phase-a.md`
/// §3–§5, `docs/PLAN-v1.5.0.md` D3–D5, D9, D15–D17). It reads nothing — no
/// database, no clock, no random — so the test matrix
/// (`test/features/import/domain/merge/`) decides the merge rules before any
/// transaction exists, and the transaction (M7) is checked against this
/// plan, not the other way round.
///
/// The rules, in the order they are applied per row:
///
/// 1. **Baby re-parenting** — a file row's owning profile is translated
///    through the confirmed `profileAliases` (file profile id → local
///    profile id). A file profile id with no alias keeps its value: it either
///    equals a local profile id (the mapping step treats it as the same baby)
///    or is the id this plan inserts for an unmapped profile. A row whose
///    profile is absent from the file stays exactly as exported — an orphan
///    reference is preserved, not repaired.
/// 2. **Identity** — uuid rows match on `uuid`; a row without a uuid is
///    legacy (format ≤ 5, D9) and never matches, so it is always an insert
///    whose uuid the transaction mints. Composite-pk rows match on
///    (re-parented baby, itemId); journal rows on their uuid, or on
///    (baby, item, time) when legacy.
/// 3. **Latest-write-wins** — the file row's `updated_at` (absent ⇒ 0, the
///    oldest position a sentinel row would hold) against the local row's:
///    newer file row wins (whole-row write, the file's own stamp replayed —
///    D15), older file row is a stale duplicate, and a tie goes to the local
///    row (D3: the phone in hand is what the parent is looking at). A tie is
///    counted as a **conflict** only when the plan can see the divergence
///    (different liveness, a moved baby, or a profile's name/birth date); an
///    invisible tie is a duplicate, which is what keeps an idempotent
///    re-import reading as zero changes instead of a wall of conflicts.
/// 4. **Tombstones travel as rows** (D4): a file row's `deleted_at` is a
///    state, not a command — a newer alive file row revives a locally
///    tombstoned row, and a newer local alive row survives an older file
///    tombstone.
/// 5. **Custom-reminder satellites** (D17): a settings/dismissals/completion
///    row whose itemId is `custom_<fileId>` is re-keyed through the file
///    reminder's uuid ([MergePlan.customSatelliteUuids]); without a mapping
///    (reminder absent from the file, or legacy) it is skipped — inert, D16.
/// 6. **Profiles** (D10): an unmapped file profile is inserted with
///    `is_active = 0`; a mapped one receives a (name, birthDate) edit only
///    when its stamp wins. The active profile is never merged — the
///    transaction repairs it after the plan is applied.
/// 7. **`app_settings` is not read** (D5): the section is parsed and counted
///    by the importer, and dropped here.
library;

import '../repositories/import_repository.dart';
import 'local_rows.dart';
import 'merge_plan.dart';

/// The decision for one uuid-identified file row against its local twin.
enum _UuidDecision {
  /// Legacy row (no uuid): insert, minting the identity at apply time (D9).
  legacyInsert,

  /// No local row, file row alive: insert.
  insert,

  /// Local row alive, file row newer: whole-row replacement.
  update,

  /// Local row tombstoned, file row alive and newer: the un-delete (D4).
  restore,

  /// Local row alive, file row tombstoned and newer: the deletion travels.
  tombstone,

  /// Stale copy, invisible tie, or both sides tombstoned: no-op.
  skipDuplicate,

  /// Tie with a divergence the plan can see (D3): the local row wins.
  conflictLocalWins,

  /// File tombstone for a row this phone never had: nothing to delete.
  skipTombstone,
}

/// The merge, decided.
///
/// [local] is the local database projected to what the plan decides on
/// (read once, by the data layer). [file] is the parsed document — the
/// importer has already validated it, so the rows here are well-formed
/// (uuid shape, epoch ranges, counts). [profileAliases] is the confirmed
/// mapping from the UI: file profile id → local profile id, for every file
/// profile the parent marked "same baby". Profiles the parent left unmapped
/// arrive as new babies (rule 6).
///
/// The plan compares every row against the local state **as read**: two file
/// profiles mapped onto the same local baby each compare against the
/// original local row, not against each other's edits within this run.
MergePlan computeMerge({
  required LocalRows local,
  required ParsedExport file,
  required Map<String, String> profileAliases,
}) {
  final c = _Counters();

  // ── Rule 1: the baby translation table. Every file profile id maps to
  // the local id its data lands on: the confirmed alias, or the file id
  // itself (equal to a local id, or the id of a profile this plan inserts).
  final profileTarget = {
    for (final p in file.babyProfiles) p.id: profileAliases[p.id] ?? p.id,
  };

  String? reParent(String? fileBabyId) =>
      fileBabyId == null || fileBabyId.isEmpty
          ? fileBabyId
          : profileTarget[fileBabyId] ?? fileBabyId;

  // ── Rule 5 (map): D17 re-keying, file custom id → reminder uuid. ─────
  // Built from the file's reminder section (not the reminder ops): satellites
  // of reminders the plan inserts re-key at apply time via this map; the
  // satellites of reminders that already exist locally are re-keyed by
  // _satelliteCheck itself.
  final customSatelliteUuids = {
    for (final r in file.customReminders)
      if (r.uuid != null) r.id: r.uuid!,
  };

  // ── Rule 6: profiles. ─────────────────────────────────────────────────
  final profiles = _mergeProfiles(
    file.babyProfiles,
    local.profiles,
    profileTarget,
    profileAliases,
    c,
  );

  // ── Rules 2–4: the three uuid tables, one decision per row. ───────────
  final eventOps = <TrackingEventOp>[];
  _mergeUuidTable(
    file.trackingEvents,
    local.events,
    table: MergeTable.trackingEvents,
    counters: c,
    out: eventOps,
    reParent: reParent,
    babyIdOf: (f) => f.babyId,
    makeOp: (outcome, row, target) =>
        TrackingEventOp(outcome: outcome, row: row, targetBabyId: target),
  );

  final measurementOps = <MeasurementOp>[];
  _mergeUuidTable(
    file.measurements,
    local.measurements,
    table: MergeTable.measurements,
    counters: c,
    out: measurementOps,
    reParent: reParent,
    babyIdOf: (f) => f.babyId,
    makeOp: (outcome, row, target) =>
        MeasurementOp(outcome: outcome, row: row, targetBabyId: target),
  );

  final reminderOps = <CustomReminderOp>[];
  _mergeUuidTable(
    file.customReminders,
    local.customReminders,
    table: MergeTable.customReminders,
    counters: c,
    out: reminderOps,
    reParent: reParent,
    // A custom reminder is never orphan: the exporter writes '' for shared;
    // keep the accessor nullable-typed so reParent's null branch stays live.
    babyIdOf: (f) => f.babyId,
    makeOp: (outcome, row, target) => CustomReminderOp(
      outcome: outcome,
      row: row,
      targetBabyId: target ?? '',
    ),
  );

  // ── Rules 2–5: the composite-pk tables and the journal. ──────────────
  final settingsOps = <ReminderSettingOp>[];
  _mergeCompositeTable(
    file.reminderSettings,
    local.reminderSettings,
    table: MergeTable.reminderSettings,
    counters: c,
    out: settingsOps,
    reParent: reParent,
    customSatelliteUuids: customSatelliteUuids,
    localCustomReminders: local.customReminders,
    babyIdOf: (f) => f.babyId,
    itemIdOf: (f) => f.itemId,
    stampOf: (f) => f.updatedAt,
    makeOp: (row, target, finalItemId) => ReminderSettingOp(
      row: row,
      targetBabyId: target,
      finalItemId: finalItemId,
    ),
  );

  final dismissalOps = <ReminderDismissalOp>[];
  _mergeCompositeTable(
    file.reminderDismissals,
    local.reminderDismissals,
    table: MergeTable.reminderDismissals,
    counters: c,
    out: dismissalOps,
    reParent: reParent,
    customSatelliteUuids: customSatelliteUuids,
    localCustomReminders: local.customReminders,
    babyIdOf: (f) => f.babyId,
    itemIdOf: (f) => f.itemId,
    stampOf: (f) => f.updatedAt,
    makeOp: (row, target, finalItemId) => ReminderDismissalOp(
      row: row,
      targetBabyId: target,
      finalItemId: finalItemId,
    ),
  );

  // Rule 2 (journal): completions are append-only — see [_mergeCompletions].
  final completionOps = <ReminderCompletionOp>[];
  _mergeCompletions(
    file.reminderCompletions,
    local,
    c,
    out: completionOps,
    reParent: reParent,
    customSatelliteUuids: customSatelliteUuids,
  );

  // `file.appSettings` is deliberately not read: rule 7 (D5).

  return MergePlan(
    profileInserts: profiles.inserts,
    profileUpdates: profiles.updates,
    eventOps: eventOps,
    measurementOps: measurementOps,
    reminderOps: reminderOps,
    settingsOps: settingsOps,
    dismissalOps: dismissalOps,
    completionOps: completionOps,
    customSatelliteUuids: customSatelliteUuids,
    counters: c.buildCounters(),
  );
}

/// Runs rules 2–4 over one uuid-identified table, appending the writes to
/// [out] and the skips to [counters].
///
/// The local lookup uses the file row's raw uuid (identity is unaffected by
/// re-parenting); the tie check compares the **re-parented** target against
/// the local row's baby, so a file row that moves profiles on a tie counts
/// as a visible divergence (D3).
void _mergeUuidTable<T, OP>(
  List<T> fileRows,
  Map<String, LocalUuidRow> localRows, {
  required MergeTable table,
  required _Counters counters,
  required List<OP> out,
  required String? Function(String? fileBabyId) reParent,
  required String? Function(T row) babyIdOf,
  required OP Function(RowOutcome outcome, T row, String? target) makeOp,
}) {
  // Uuids already planned in this run. The importer enforces uniqueness of
  // the autoincrement ids, not of the uuids — a format-6 document may carry
  // the same uuid twice, and the uuid *is* the row's identity, so the second
  // occurrence is a duplicate, not a second row (first occurrence wins).
  final plannedUuids = <String>{};
  for (final f in fileRows) {
    final uuid = _uuidOf(f);
    if (uuid != null && !plannedUuids.add(uuid)) {
      counters.t(table).skippedDuplicates++;
      continue;
    }
    final target = reParent(babyIdOf(f));
    final l = uuid == null ? null : localRows[uuid];
    final d = _decideUuidRow(
      fileUuid: uuid,
      fileStamp: _stampOf(f) ?? 0,
      fileDead: _deletedAtOf(f) != null,
      localRow: l,
      babyMoved: l != null && target != l.babyId,
    );
    switch (d) {
      case _UuidDecision.legacyInsert:
      case _UuidDecision.insert:
        out.add(makeOp(RowOutcome.insert, f, target));
        counters.t(table).inserted++;
      case _UuidDecision.update:
        out.add(makeOp(RowOutcome.update, f, target));
        counters.t(table).updated++;
        counters.t(table).conflictsFileWins++;
      case _UuidDecision.restore:
        out.add(makeOp(RowOutcome.restore, f, target));
        counters.t(table).restored++;
        counters.t(table).conflictsFileWins++;
      case _UuidDecision.tombstone:
        out.add(makeOp(RowOutcome.tombstone, f, target));
        counters.t(table).tombstoned++;
      case _UuidDecision.skipDuplicate:
        counters.t(table).skippedDuplicates++;
      case _UuidDecision.conflictLocalWins:
        counters.t(table).conflictsLocalWins++;
      case _UuidDecision.skipTombstone:
        counters.t(table).skippedTombstones++;
    }
  }
}

/// Runs rule 6 (D10) over `baby_profiles`: an unmapped file profile is a
/// new baby (inserted with `is_active = 0`); a mapped one is compared
/// against its local twin — a winning stamp produces a (name, birthDate)
/// edit, a losing stamp or an invisible tie produces nothing. The active
/// local profile is never touched: the transaction repairs `is_active`
/// after the plan is applied.
({
  List<ProfileInsertOp> inserts,
  List<ProfileUpdateOp> updates,
}) _mergeProfiles(
  List<ImportedBabyProfile> fileProfiles,
  Map<String, LocalProfileRow> localProfiles,
  Map<String, String> profileTarget,
  Map<String, String> profileAliases,
  _Counters c,
) {
  final inserts = <ProfileInsertOp>[];
  final updates = <ProfileUpdateOp>[];
  for (final p in fileProfiles) {
    // The map was built from this very list, so the id is always present.
    final target = profileTarget[p.id] ?? p.id;
    final l = localProfiles[target];
    final mapped =
        profileAliases.containsKey(p.id) || (l != null && target == p.id);
    if (mapped) {
      c.profilesMapped++;
    }
    if (l == null) {
      // The target id is not a local profile: either the file id (an unmapped
      // baby — insert it, is_active = 0, rule 6) or an alias that does not
      // resolve (a UI invariant violation; insert under the alias target
      // rather than crash the merge over it).
      inserts.add(ProfileInsertOp(p, targetId: target != p.id ? target : null));
      c.t(MergeTable.babyProfiles).inserted++;
      continue;
    }
    final fStamp = p.updatedAt ?? 0;
    if (fStamp > l.updatedAt) {
      updates.add(ProfileUpdateOp(row: p, targetLocalId: target));
      c.t(MergeTable.babyProfiles).updated++;
      c.t(MergeTable.babyProfiles).conflictsFileWins++;
    } else if (fStamp == l.updatedAt &&
        (p.name != l.name || p.birthDateEpochMs != l.birthDateEpochMs)) {
      // D3 tie with a visible divergence: the local profile wins.
      c.t(MergeTable.babyProfiles).conflictsLocalWins++;
    } else {
      c.t(MergeTable.babyProfiles).skippedDuplicates++;
    }
  }
  return (inserts: inserts, updates: updates);
}

/// Runs rule 2 (composite primary key) over `reminder_settings` and
/// `reminder_dismissals`: the two loops are identical apart from the row
/// type, the counter table and the op emitted, so they share one generic.
///
/// The local lookup runs under the itemId the plan will write (D17), so a
/// second run finds the row the first run stored (idempotency, §8).
void _mergeCompositeTable<T, OP>(
  List<T> fileRows,
  Map<String, LocalCompositeRow> localRows, {
  required MergeTable table,
  required _Counters counters,
  required List<OP> out,
  required String? Function(String? fileBabyId) reParent,
  required Map<int, String> customSatelliteUuids,
  required Map<String, LocalUuidRow> localCustomReminders,
  required String Function(T row) babyIdOf,
  required String Function(T row) itemIdOf,
  required int? Function(T row) stampOf,
  required OP Function(T row, String target, String? finalItemId) makeOp,
}) {
  for (final f in fileRows) {
    final target = reParent(babyIdOf(f)) ?? '';
    final satellite = _satelliteCheck(
        itemIdOf(f), customSatelliteUuids, localCustomReminders);
    if (satellite.unmapped) {
      counters.t(table).skippedSatellites++;
      continue;
    }
    final itemId = satellite.finalItemId ?? itemIdOf(f);
    final l = localRows[LocalRows.compositeKey(target, itemId)];
    final fStamp = stampOf(f) ?? 0;
    if (l == null || fStamp > l.updatedAt) {
      out.add(makeOp(f, target, satellite.finalItemId));
      if (l == null) {
        counters.t(table).inserted++;
      } else {
        counters.t(table).updated++;
        counters.t(table).conflictsFileWins++;
      }
    } else {
      // Stale, or a tie the plan cannot see (no content in the local
      // projection): duplicate either way, the local row keeps the write.
      counters.t(table).skippedDuplicates++;
    }
  }
}

/// Runs rule 2 (journal) over `reminder_completions`: append-only (§5.4) —
/// the plan never updates or deletes a completion, it only adds rows whose
/// identity is new locally. The identity is the uuid for format-6 rows, or
/// (baby, item, time) for the legacy rows that carry no uuid.
void _mergeCompletions(
  List<ImportedReminderCompletion> fileRows,
  LocalRows local,
  _Counters c, {
  required List<ReminderCompletionOp> out,
  required String? Function(String? fileBabyId) reParent,
  required Map<int, String> customSatelliteUuids,
}) {
  // Identities already planned in this run: a row whose uuid (or, for legacy
  // rows, whose (baby, item, time) key) the document itself repeats is one
  // row, not two — first occurrence wins.
  final plannedUuids = <String>{};
  final plannedKeys = <String>{};
  final counters = c.t(MergeTable.reminderCompletions);
  for (final f in fileRows) {
    final target = reParent(f.babyId) ?? '';
    final satellite =
        _satelliteCheck(f.itemId, customSatelliteUuids, local.customReminders);
    if (satellite.unmapped) {
      counters.skippedSatellites++;
      continue;
    }
    final itemId = satellite.finalItemId ?? f.itemId;
    final uuid = f.uuid;
    if (uuid != null) {
      if (local.completionUuids.contains(uuid) || !plannedUuids.add(uuid)) {
        counters.skippedDuplicates++;
        continue;
      }
    } else {
      // Legacy journal row: no uuid to dedupe on, so the row's only identity
      // — (baby, item, time) — is the dedupe key. (A legacy `custom_<id>`
      // item never reaches here: it is skipped above as unmapped.)
      final key = LocalRows.completionKey(target, itemId, f.completedAt);
      if (local.completionKeys.contains(key) || !plannedKeys.add(key)) {
        counters.skippedDuplicates++;
        continue;
      }
    }
    out.add(
      ReminderCompletionOp(
        row: f,
        targetBabyId: target,
        finalItemId: satellite.finalItemId,
      ),
    );
    counters.inserted++;
  }
}

/// Row accessors over the three entity types, so [_mergeUuidTable] can stay
/// generic. The entities are a closed set (the parser's): anything that is
/// none of them is a caller bug, and the `null` return keeps the decision
/// defensive rather than crashing the merge.
String? _uuidOf(Object? row) {
  if (row is ImportedTrackingEvent) return row.uuid;
  if (row is ImportedMeasurement) return row.uuid;
  if (row is ImportedCustomReminder) return row.uuid;
  return null;
}

int? _stampOf(Object? row) {
  if (row is ImportedTrackingEvent) return row.updatedAt;
  if (row is ImportedMeasurement) return row.updatedAt;
  if (row is ImportedCustomReminder) return row.updatedAt;
  return null;
}

int? _deletedAtOf(Object? row) {
  if (row is ImportedTrackingEvent) return row.deletedAt;
  if (row is ImportedMeasurement) return row.deletedAt;
  if (row is ImportedCustomReminder) return row.deletedAt;
  return null;
}

/// The lww decision for one uuid-identified row (rules 2–4).
_UuidDecision _decideUuidRow({
  required String? fileUuid,
  required int fileStamp,
  required bool fileDead,
  required LocalUuidRow? localRow,
  required bool babyMoved,
}) {
  if (fileUuid == null) return _UuidDecision.legacyInsert;
  if (localRow == null) {
    return fileDead ? _UuidDecision.skipTombstone : _UuidDecision.insert;
  }
  if (fileDead && localRow.isTombstoned) return _UuidDecision.skipDuplicate;
  if (fileStamp > localRow.updatedAt) {
    if (fileDead) return _UuidDecision.tombstone;
    return localRow.isTombstoned ? _UuidDecision.restore : _UuidDecision.update;
  }
  if (fileStamp == localRow.updatedAt &&
      (fileDead != localRow.isTombstoned || babyMoved)) {
    return _UuidDecision.conflictLocalWins;
  }
  return _UuidDecision.skipDuplicate;
}

/// The D17 status of one satellite row's `itemId`.
///
/// Three shapes: a preset item (nothing to re-key); a `custom_<id>` key
/// whose file reminder **already exists locally** — [finalItemId] is the
/// re-keyed `custom_<localId>`, the key the plan both writes and looks the
/// local twin up under; and a key whose reminder is absent from the file, is
/// legacy, or is malformed — [unmapped], the row is inert (D16) and the plan
/// skips it rather than write a satellite pointing at a foreign
/// autoincrement id. A `custom_<id>` key whose reminder this plan itself
/// inserts is indistinguishable from a preset here: the op keeps the file
/// itemId and the transaction re-keys it through
/// `MergePlan.customSatelliteUuids` once the reminder rows exist.
class _SatelliteStatus {
  const _SatelliteStatus({this.unmapped = false, this.finalItemId});

  final bool unmapped;
  final String? finalItemId;
}

_SatelliteStatus _satelliteCheck(
  String itemId,
  Map<int, String> customSatelliteUuids,
  Map<String, LocalUuidRow> localCustomReminders,
) {
  final fileId = customReminderIdOf(itemId);
  if (fileId == null) {
    // A `custom_` key with a non-numeric tail is malformed (D16): it is not
    // a preset item and not a resolvable reminder reference — skip it, the
    // same way a `custom_<id>` whose reminder is missing from the file is
    // skipped. Planning it would write a row that points at nothing.
    if (itemId.startsWith('custom_')) {
      return const _SatelliteStatus(unmapped: true);
    }
    return const _SatelliteStatus();
  }
  final uuid = customSatelliteUuids[fileId];
  if (uuid == null) return const _SatelliteStatus(unmapped: true);
  final localId = localCustomReminders[uuid]?.localId;
  if (localId != null) {
    return _SatelliteStatus(finalItemId: 'custom_$localId');
  }
  return const _SatelliteStatus();
}

/// The pre-selection for the baby-mapping step (§5.1): the local profile
/// that matches the file profile's (name, birth date) **exactly** — the
/// plan's own same-baby rule, offered as one tap.
///
/// Returns `null` when no local profile matches (the file baby is new — the
/// UI shows it as an insert) or when **more than one** matches (twins named
/// alike are indistinguishable on the only fields the rule has: the parent
/// picks).
String? suggestLocalProfileId(
  ImportedBabyProfile fileProfile,
  LocalRows local,
) {
  String? hit;
  for (final l in local.profiles.values) {
    if (l.name == fileProfile.name &&
        l.birthDateEpochMs == fileProfile.birthDateEpochMs) {
      if (hit != null) return null;
      hit = l.id;
    }
  }
  return hit;
}

/// Mutable accumulation during the decision; frozen into [MergeCounters] at
/// the end.
class _Counters {
  final Map<MergeTable, _Table> _tables = {
    for (final t in MergeTable.values) t: _Table(),
  };
  int profilesMapped = 0;

  _Table t(MergeTable table) => _tables[table]!;

  MergeCounters buildCounters() => MergeCounters(
        byTable: {
          for (final e in _tables.entries) e.key: e.value.build(),
        },
        profilesMapped: profilesMapped,
      );
}

class _Table {
  int inserted = 0;
  int updated = 0;
  int restored = 0;
  int tombstoned = 0;
  int conflictsLocalWins = 0;
  int conflictsFileWins = 0;
  int skippedDuplicates = 0;
  int skippedTombstones = 0;
  int skippedSatellites = 0;

  TableCounters build() => TableCounters(
        inserted: inserted,
        updated: updated,
        restored: restored,
        tombstoned: tombstoned,
        conflictsLocalWins: conflictsLocalWins,
        conflictsFileWins: conflictsFileWins,
        skippedDuplicates: skippedDuplicates,
        skippedTombstones: skippedTombstones,
        skippedSatellites: skippedSatellites,
      );
}
