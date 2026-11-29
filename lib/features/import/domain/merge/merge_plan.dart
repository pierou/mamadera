/// The result of `computeMerge`: an ordered list of writes plus the counters
/// the result screen shows.
///
/// A [MergePlan] is a pure value — no drift, no Flutter, no clock, no
/// randomness. That is what makes the merge testable as a decision function
/// (`test/features/import/domain/merge/`) and what makes the idempotency
/// proof possible: a second `computeMerge` run against the local state the
/// plan produces must yield a plan with zero writes (§8, "idempotent re-run =
/// 0 writes").
///
/// What a plan does **not** decide:
///
/// * the local autoincrement id of a row it inserts (the transaction picks
///   it, and D17 re-keying resolves against that choice);
/// * the fresh uuid of a legacy (uuidless) file row — minted at apply time,
///   because a plan that minted one would not be re-runnable (D9);
/// * whether a mapped baby stays active — the active profile is device-local
///   (D10) and is repaired by the transaction after the plan is applied, not
///   by the plan.
library;

import '../repositories/import_repository.dart';

import 'local_rows.dart';

/// What a write to a uuid-identified table does to the local row.
enum RowOutcome {
  /// The row is new locally: insert it (minting a uuid when the file row is
  /// legacy, D9).
  insert,

  /// The file row is newer than the local alive row: replace the local row
  /// wholesale with the file's content, the file's stamp, and the plan's
  /// re-parented baby id.
  update,

  /// The file row is alive and newer than the local **tombstoned** row: the
  /// un-delete (D4, "a newer alive file row revives a locally tombstoned
  /// row"). The write must clear `deleted_at` — it is a whole-row write, not
  /// a patch.
  restore,

  /// The file row is tombstoned and newer than the local alive row: the
  /// deletion travels (D4). The write stamps `deleted_at` and `updated_at`
  /// with the file's own values (D15: the document's fact becomes the local
  /// fact).
  tombstone,
}

/// A write to `tracking_events` decided by the plan.
///
/// [row] is the file row exactly as parsed — plaintext note included, because
/// the plan never touches storage and the transaction re-encrypts on the way
/// in. [targetBabyId] is the row's owning profile **after** the confirmed
/// baby mapping (a file profile id aliased to a local one, a file id that
/// equals a local id, or the file id of a profile this same plan inserts;
/// `null` stays `null` — an orphan event stays an orphan).
class TrackingEventOp {
  const TrackingEventOp({
    required this.outcome,
    required this.row,
    required this.targetBabyId,
  });

  final RowOutcome outcome;
  final ImportedTrackingEvent row;
  final String? targetBabyId;
}

/// A write to `measurements`. Same contract as [TrackingEventOp].
class MeasurementOp {
  const MeasurementOp({
    required this.outcome,
    required this.row,
    required this.targetBabyId,
  });

  final RowOutcome outcome;
  final ImportedMeasurement row;
  final String? targetBabyId;
}

/// A write to `custom_reminders`.
///
/// The local id of an inserted row is not known to the plan (autoincrement),
/// so D17 satellite re-keying cannot be final here: the plan records, in
/// [MergePlan.customSatelliteUuids], the file custom id → uuid for every
/// satellite it re-keys, and the transaction resolves uuid → local id after
/// the reminder rows are written.
class CustomReminderOp {
  const CustomReminderOp({
    required this.outcome,
    required this.row,
    required this.targetBabyId,
  });

  final RowOutcome outcome;
  final ImportedCustomReminder row;

  /// `''` for a shared reminder, otherwise the re-parented profile id.
  final String targetBabyId;
}

/// A `baby_profiles` insert: an unmapped file profile arrives as a new local
/// profile **with `is_active = 0`** — the file's active flag is ignored (D10:
/// the file's active pointer may point at a profile this phone already has,
/// and honoring it would steal the local phone's current baby).
class ProfileInsertOp {
  const ProfileInsertOp(this.row, {this.targetId});

  final ImportedBabyProfile row;

  /// The id the row is inserted under: the file id by default, or the alias
  /// target when the confirmed mapping points the file profile at a local id
  /// different from its own (the plan's defensive path for a mapping the UI
  /// should not have produced — see `compute_merge`, rule 6).
  final String? targetId;
}

/// A `baby_profiles` data edit on a mapped profile: the file's (name,
/// birthDate) replaced the local ones, latest-write-wins. **Never touches
/// `is_active`** (D10) — the write is `name` and `birth_date` only, stamped
/// with the file's stamp.
class ProfileUpdateOp {
  const ProfileUpdateOp({required this.row, required this.targetLocalId});

  final ImportedBabyProfile row;

  /// The local profile id this edit applies to (the confirmed mapping's
  /// target, or the file id when it happens to equal a local id).
  final String targetLocalId;
}

/// A `reminder_settings` upsert decided by the plan (insert when the
/// `(baby, item)` pair is new locally, replace when the file row is newer).
///
/// [targetBabyId] is the re-parented baby id (`''` stays `''` — a shared
/// reminder's settings stay shared). [finalItemId] is the itemId to write
/// (D17): `null` means "keep `row.itemId`" (always the case for preset
/// items), otherwise the re-keyed `custom_<localId>` — resolved by the plan
/// itself when the file reminder already exists locally, which is also the
/// key the plan looked the local twin up under, so an idempotent re-run finds
/// it again. For a satellite of a reminder **this plan inserts**, the local
/// id is not knowable up front: [finalItemId] is `null`, `row.itemId` stays
/// `custom_<fileId>`, and the transaction re-keys it through
/// [MergePlan.customSatelliteUuids] after the reminder rows are written.
/// A `custom_<id>` key with no mapping never reaches an op — the plan skips
/// it (D16), it does not plan it.
class ReminderSettingOp {
  const ReminderSettingOp({
    required this.row,
    required this.targetBabyId,
    this.finalItemId,
  });

  final ImportedReminderSetting row;
  final String targetBabyId;
  final String? finalItemId;
}

/// A `reminder_dismissals` upsert. Same re-parenting and D17 contract as
/// [ReminderSettingOp].
class ReminderDismissalOp {
  const ReminderDismissalOp({
    required this.row,
    required this.targetBabyId,
    this.finalItemId,
  });

  final ImportedReminderDismissal row;
  final String targetBabyId;

  /// The itemId to write (D17); see [ReminderSettingOp.finalItemId].
  final String? finalItemId;
}

/// A `reminder_completions` insert. The journal is append-only: the plan
/// never updates or deletes a completion (§5.4), it only adds rows whose
/// identity is new locally — the uuid for format-6 rows, or
/// (baby, item, time) for the legacy rows that carry no uuid.
///
/// Same re-parenting and D17 contract as [ReminderSettingOp].
class ReminderCompletionOp {
  const ReminderCompletionOp({
    required this.row,
    required this.targetBabyId,
    this.finalItemId,
  });

  final ImportedReminderCompletion row;
  final String targetBabyId;

  /// The itemId to write (D17); see [ReminderSettingOp.finalItemId]. The
  /// journal's format-6 dedupe runs on the uuid before the itemId matters;
  /// the rewrite still applies so the stored row points at the right
  /// reminder.
  final String? finalItemId;
}

/// The per-table counters of a plan.
///
/// The screen's aggregate numbers (§7.3) are computed from these; the split
/// is what lets the test matrix assert *which* bucket a row landed in.
class TableCounters {
  const TableCounters({
    this.inserted = 0,
    this.updated = 0,
    this.restored = 0,
    this.tombstoned = 0,
    this.conflictsLocalWins = 0,
    this.conflictsFileWins = 0,
    this.skippedDuplicates = 0,
    this.skippedTombstones = 0,
    this.skippedSatellites = 0,
  });

  /// New rows written (uuid rows: file row with no local twin, alive;
  /// profiles: unmapped inserts; composites: new (baby, item) pairs; journal:
  /// new identities).
  final int inserted;

  /// Whole-row replacements where the file row beat the local one (uuid rows
  /// and profiles).
  final int updated;

  /// Un-deletes: a newer alive file row over a local tombstone (D4).
  final int restored;

  /// Deletions that travelled: a newer tombstone over a local alive row (D4).
  final int tombstoned;

  /// A same-uuid row where the local version won. Counted as a conflict only
  /// when the divergence is visible to the plan (a tie with different
  /// liveness or a different owning baby, or a profile tie with different
  /// name/birth date) — a tie the plan cannot see is a duplicate, so an
  /// idempotent re-import shows zero conflicts, not a wall of them (D3).
  final int conflictsLocalWins;

  /// A same-uuid row where the file version won ([updated] + [restored]).
  final int conflictsFileWins;

  /// File rows that are no-ops: stale copies (file stamp older than the
  /// local row), ties with no visible divergence, and both-sides tombstones.
  final int skippedDuplicates;

  /// File tombstones for rows this phone never had: nothing to delete.
  final int skippedTombstones;

  /// Satellite rows (settings/dismissals/completions) whose `custom_<id>`
  /// item has no D17 mapping — the reminder is absent from the file or
  /// legacy. They are inert (D16) and are dropped, not written.
  final int skippedSatellites;

  int get writes => inserted + updated + restored + tombstoned;
}

/// The counters of a whole plan, per table.
class MergeCounters {
  const MergeCounters({
    required this.byTable,
    this.profilesMapped = 0,
  });

  /// Every mergeable table gets an entry, even with zero activity — the
  /// screen and the tests read a fixed shape.
  final Map<MergeTable, TableCounters> byTable;

  /// File profiles that hit a confirmed alias (including file ids that equal
  /// local ids — the mapping step treats those as the same baby). Shown, not
  /// re-asked (§7.2).
  final int profilesMapped;

  TableCounters table(MergeTable t) =>
      byTable[t] ?? const TableCounters();

  int get rowsInserted =>
      byTable.values.fold(0, (s, c) => s + c.inserted) -
      byTable[MergeTable.babyProfiles]!.inserted;

  int get profilesImported => byTable[MergeTable.babyProfiles]!.inserted;
  int get profilesUpdated => byTable[MergeTable.babyProfiles]!.updated;

  int get rowsUpdated =>
      byTable.values.fold(0, (s, c) => s + c.updated) - profilesUpdated;

  int get deletionsApplied =>
      byTable.values.fold(0, (s, c) => s + c.tombstoned);

  int get conflictsLocalWins =>
      byTable.values.fold(0, (s, c) => s + c.conflictsLocalWins);

  int get conflictsFileWins =>
      byTable.values.fold(0, (s, c) => s + c.conflictsFileWins);

  int get skippedSatellites =>
      byTable.values.fold(0, (s, c) => s + c.skippedSatellites);

  /// Whether the plan writes anything at all. The transaction still runs the
  /// active-profile repair even when this is false (a plan can change nothing
  /// and the repair can still be needed — though in practice an empty plan
  /// against a healthy database is a no-op end to end).
  bool get hasChanges => byTable.values.any((c) => c.writes > 0);
}

/// The decision of one merge: what to write, what to skip, what to show.
///
/// The op lists are in file order within a table (the order the exporter
/// wrote the rows in), so a plan is deterministic for a given (local, file,
/// aliases) triple — the domain tests compare whole plans.
class MergePlan {
  const MergePlan({
    required this.profileInserts,
    required this.profileUpdates,
    required this.eventOps,
    required this.measurementOps,
    required this.reminderOps,
    required this.settingsOps,
    required this.dismissalOps,
    required this.completionOps,
    required this.customSatelliteUuids,
    required this.counters,
  });

  final List<ProfileInsertOp> profileInserts;
  final List<ProfileUpdateOp> profileUpdates;
  final List<TrackingEventOp> eventOps;
  final List<MeasurementOp> measurementOps;
  final List<CustomReminderOp> reminderOps;
  final List<ReminderSettingOp> settingsOps;
  final List<ReminderDismissalOp> dismissalOps;
  final List<ReminderCompletionOp> completionOps;

  /// D17: the file custom reminder id → uuid of every file reminder the plan
  /// must resolve at apply time — i.e. the ones it **inserts** (a satellite
  /// op whose [ReminderSettingOp.finalItemId] is `null` but whose itemId is
  /// `custom_<fileId>` re-keys through this map after the reminder rows
  /// exist). Satellites of reminders that already exist locally are
  /// re-keyed by the plan itself (their ops carry the final itemId), so the
  /// map is a contract for the transaction, asserted by the domain tests: the
  /// re-keying is part of the merge plan, not an implementation detail of the
  /// transaction (D17).
  final Map<int, String> customSatelliteUuids;

  final MergeCounters counters;

  /// A plan with no writes at all. The idempotency target of a second run
  /// (§8) and the expectation of a merge whose file the local database
  /// already contains in full.
  bool get isEmpty =>
      profileInserts.isEmpty &&
      profileUpdates.isEmpty &&
      eventOps.isEmpty &&
      measurementOps.isEmpty &&
      reminderOps.isEmpty &&
      settingsOps.isEmpty &&
      dismissalOps.isEmpty &&
      completionOps.isEmpty;
}
