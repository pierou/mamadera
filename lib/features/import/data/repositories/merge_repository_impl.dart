import 'package:drift/drift.dart';
import 'package:logger/logger.dart';

import '../../../../core/services/app_logger.dart';
import '../../../../core/services/encryption_service.dart';
import '../../../../core/services/uuid.dart';
import '../../../../data/local/app_db.dart' as db_app;
import '../../../../data/local/db_constants.dart' as db_const;
import '../../../../data/local/row_stamp.dart';
import '../../domain/merge/compute_merge.dart';
import '../../domain/merge/local_rows.dart';
import '../../domain/merge/merge_plan.dart';
import '../../domain/repositories/import_repository.dart';
import '../../domain/repositories/merge_repository.dart';

/// The transaction that executes a merge plan (M7, `PLAN-v1.5.0.md`).
///
/// [MergeRepository.merge] is the only write path of the merge, and it is
/// one transaction: the plan (pure, `computeMerge`) is applied in
/// dependency-free order — the same order `restore` uses — and the
/// active-profile repair runs last, so a failure anywhere rolls back to the
/// exact pre-merge state.
///
/// What the transaction adds over the plan (and what the plan, being pure,
/// cannot do):
///
/// * mint the uuid of a legacy (uuidless) file row at insert (D9);
/// * re-encrypt notes and measurement values with the local key — the file
///   holds them plaintext, the database invariant is ciphertext at rest
///   (the restore's own pipeline, not a new one);
/// * resolve the D17 re-key of `custom_<id>` satellites whose reminder this
///   very plan inserts: their local id does not exist until the insert
///   returns it;
/// * persist the confirmed mapping in `profile_aliases` (D2);
/// * call the B31 self-heal so a merge can never leave a device without an
///   active baby — called, not copied (§5 rule 5).
class MergeRepositoryImpl implements MergeRepository {
  const MergeRepositoryImpl({
    required this.database,
    required this.encryption,
  });

  final db_app.AppDatabase database;
  final EncryptionService encryption;

  static final Logger _logger = appLogger();

  @override
  Future<MergeMappingData> prepareMapping(ParsedExport file) async {
    final local = await _readLocalRows();
    final storedAliases = await _storedAliases();
    // Display list: the active flag is device state the projection drops
    // on purpose (D10) — the mapping screen still shows which baby this
    // phone is currently looking at.
    final profileDisplay = await database.select(database.babyProfiles).get();

    final suggestedAliases = <String, String>{};
    for (final profile in file.babyProfiles) {
      // A file id that is already a local id is the same baby, trivially:
      // the same pre-selection rule the plan applies (rule 1).
      if (local.profiles.containsKey(profile.id)) {
        suggestedAliases[profile.id] = profile.id;
      } else {
        final twin = suggestLocalProfileId(profile, local);
        if (twin != null) suggestedAliases[profile.id] = twin;
      }
    }

    return MergeMappingData(
      localNonEmpty: local.isNotEmpty,
      fileProfiles: file.babyProfiles,
      localProfiles: [
        for (final profile in profileDisplay)
          LocalProfileChoice(
            id: profile.id,
            name: profile.name,
            isActive: profile.isActive,
            birthDateEpochMs: profile.birthDate,
          ),
      ],
      storedAliases: storedAliases,
      suggestedAliases: suggestedAliases,
    );
  }

  @override
  Future<MergeOutcome> merge(
    ParsedExport file,
    Map<String, String> aliases,
  ) async {
    final stopwatch = Stopwatch()..start();
    final local = await _readLocalRows();
    final plan = computeMerge(
      local: local,
      file: file,
      profileAliases: aliases,
    );

    await database.transaction(() async => applyPlan(plan, aliases));

    stopwatch.stop();
    final counters = plan.counters;
    // Counts and duration only — never a name, a note, a label or a uuid.
    _logger.d(
      'merge: inserted=${counters.rowsInserted} updated=${counters.rowsUpdated} '
      'restored=${counters.byTable.values.fold<int>(0, (s, c) => s + c.restored)} '
      'tombstoned=${counters.deletionsApplied} '
      'profilesMapped=${counters.profilesMapped} '
      'profilesImported=${counters.profilesImported} '
      'conflictsLocal=${counters.conflictsLocalWins} '
      'conflictsFile=${counters.conflictsFileWins} '
      'skippedSatellites=${counters.skippedSatellites} '
      'in ${stopwatch.elapsedMilliseconds} ms',
    );
    return MergeOutcome(counters: counters, legacyRows: _hasLegacyRows(file));
  }

  /// The body of the merge transaction, exposed as a seam: [merge] runs it
  /// inside a single drift transaction, so everything it writes either all
  /// lands or all rolls back. A test overrides it to fault mid-write and
  /// checks the rollback (see
  /// `test/features/import/data/repositories/merge_repository_impl_test.dart`).
  Future<void> applyPlan(MergePlan plan, Map<String, String> aliases) async {
    await _applyProfiles(plan);
    final insertedReminderIds = await _applyUuidTables(plan);
    await _applySatellites(plan, insertedReminderIds);
    await _persistAliases(aliases);
    // Rule 5, called not copied: the B31 self-heal is the single source
    // of "a device never lands without an active baby", and it is safe
    // inside the caller's transaction by contract.
    await database.healActiveProfileIfLost();
  }

  // ── The local projection ─────────────────────────────────────────────

  /// The seven mergeable tables, read once, reduced to [LocalRows] — the
  /// exact surface the plan decides on. Tombstones are included on purpose:
  /// the merge must see them to apply lww and the un-delete (D4); the
  /// filtered read paths never feed the plan.
  Future<LocalRows> _readLocalRows() async {
    final eventRows = await database.select(database.trackingEvents).get();
    final measurementRows = await database.select(database.measurements).get();
    final reminderRows = await database.select(database.customReminders).get();
    final completionRows =
        await database.select(database.reminderCompletions).get();
    final settingRows = await database.select(database.reminderSettings).get();
    final dismissalRows =
        await database.select(database.reminderDismissals).get();
    final profileRows = await database.select(database.babyProfiles).get();

    return LocalRows(
      events: {
        for (final row in eventRows)
          row.uuid: LocalUuidRow(
            uuid: row.uuid,
            updatedAt: row.updatedAt,
            babyId: row.babyId,
            deletedAt: row.deletedAt,
          ),
      },
      measurements: {
        for (final row in measurementRows)
          row.uuid: LocalUuidRow(
            uuid: row.uuid,
            updatedAt: row.updatedAt,
            babyId: row.babyId,
            deletedAt: row.deletedAt,
          ),
      },
      customReminders: {
        // [LocalUuidRow.localId] is filled here only: it is what the D17
        // re-key looks up for the satellites of an existing reminder.
        for (final row in reminderRows)
          row.uuid: LocalUuidRow(
            uuid: row.uuid,
            updatedAt: row.updatedAt,
            babyId: row.babyId,
            deletedAt: row.deletedAt,
            localId: row.id,
          ),
      },
      completionUuids: {for (final row in completionRows) row.uuid},
      completionKeys: {
        for (final row in completionRows)
          LocalRows.completionKey(row.babyId, row.itemId, row.completedAt),
      },
      reminderSettings: {
        for (final row in settingRows)
          LocalRows.compositeKey(row.babyId, row.itemId): LocalCompositeRow(
            babyId: row.babyId,
            itemId: row.itemId,
            updatedAt: row.updatedAt,
          ),
      },
      reminderDismissals: {
        for (final row in dismissalRows)
          LocalRows.compositeKey(row.babyId, row.itemId): LocalCompositeRow(
            babyId: row.babyId,
            itemId: row.itemId,
            updatedAt: row.updatedAt,
          ),
      },
      profiles: {
        for (final profile in profileRows)
          profile.id: LocalProfileRow(
            id: profile.id,
            name: profile.name,
            updatedAt: profile.updatedAt,
            birthDateEpochMs: profile.birthDate,
          ),
      },
    );
  }

  Future<Map<String, String>> _storedAliases() async {
    final rows = await database.select(database.profileAliases).get();
    return {for (final row in rows) row.sourceId: row.localId};
  }

  // ── Step 1: the profiles ─────────────────────────────────────────────

  Future<void> _applyProfiles(MergePlan plan) async {
    for (final op in plan.profileInserts) {
      await database.into(database.babyProfiles).insert(
            insertedProfileRow(db_app.BabyProfilesCompanion.insert(
              // The confirmed mapping may point the file profile at a local
              // id different from its own (the plan's defensive path); the
              // default is the file id, which a merge never renumbers.
              id: op.targetId ?? op.row.id,
              name: op.row.name,
              birthDate: op.row.birthDateEpochMs,
              // D10: the file's active flag is ignored — a merged-in baby is
              // never this phone's current baby.
              isActive: const Value(false),
              updatedAt: op.row.updatedAt ?? rowStamp(),
            )),
          );
    }
    for (final op in plan.profileUpdates) {
      // A (name, birth date) edit only, stamped with the file's own stamp:
      // the file row beat the local row on lww, so its position — not a new
      // one — is what lands. is_active is never written here (D10).
      await (database.update(database.babyProfiles)
            ..where((t) => t.id.equals(op.targetLocalId)))
          .write(db_app.BabyProfilesCompanion(
        name: Value(op.row.name),
        birthDate: Value(op.row.birthDateEpochMs),
        updatedAt: Value(op.row.updatedAt ?? rowStamp()),
      ));
    }
  }

  // ── Step 2: the uuid tables ──────────────────────────────────────────

  /// Applies the three uuid tables and returns, for every custom reminder
  /// this run inserted, the local id its insert produced — the map the D17
  /// re-key resolves against in step 3.
  Future<Map<String, int>> _applyUuidTables(MergePlan plan) async {
    await _applyEvents(plan);
    await _applyMeasurements(plan);
    return _applyReminders(plan);
  }

  Future<void> _applyEvents(MergePlan plan) async {
    for (final op in plan.eventOps) {
      final row = op.row;
      if (op.outcome == RowOutcome.insert) {
        await database.into(database.trackingEvents).insert(
              db_app.TrackingEventsCompanion.insert(
                // D9: a legacy row takes a fresh identity here; a format-6
                // row replays the document's (the parser's strict gate
                // already vetted its shape).
                uuid: row.uuid ?? newUuid(),
                updatedAt: row.updatedAt ?? rowStamp(),
                deletedAt: Value(row.deletedAt),
                type: row.type,
                timestamp: row.timestamp,
                duration: Value(row.duration),
                subtype: Value(row.subtype),
                // The file holds plaintext (the export decrypted it); the
                // database invariant is ciphertext at rest — the restore's
                // own pipeline, with a fresh IV.
                notes: Value(
                    row.notes == null ? null : encryption.encrypt(row.notes!)),
                wasteType: Value(row.wasteType),
                color: Value(row.color),
                texture: Value(row.texture),
                // The plan's re-parented owning baby (the confirmed mapping),
                // never the file's own id.
                babyId: Value(op.targetBabyId),
                quantity: Value(row.quantity),
                unit: row.unit.dbValue,
              ),
            );
        continue;
      }
      await _updateEvent(plan, op);
    }
  }

  /// The whole-row write behind the plan's [RowOutcome.update],
  /// [RowOutcome.restore] and [RowOutcome.tombstone]: the file's content,
  /// the file's stamp, the re-parented baby. A [RowOutcome.tombstone] clears
  /// nothing — it stamps `deleted_at`; a [RowOutcome.restore] clears it.
  Future<void> _updateEvent(MergePlan plan, TrackingEventOp op) async {
    final row = op.row;
    assert(row.uuid != null,
        'every non-insert event op resolves against the row uuid');
    assert(row.updatedAt != null,
        'a surviving file row carries its stamp (the parser enforces it)');
    await (database.update(database.trackingEvents)
          ..where((t) => t.uuid.equals(row.uuid!)))
        .write(db_app.TrackingEventsCompanion(
      type: Value(row.type),
      timestamp: Value(row.timestamp),
      duration: Value(row.duration),
      subtype: Value(row.subtype),
      notes: Value(row.notes == null ? null : encryption.encrypt(row.notes!)),
      wasteType: Value(row.wasteType),
      color: Value(row.color),
      texture: Value(row.texture),
      babyId: Value(op.targetBabyId),
      quantity: Value(row.quantity),
      unit: Value(row.unit.dbValue),
      updatedAt: Value(row.updatedAt!),
      deletedAt: Value(row.deletedAt),
    ));
  }

  Future<void> _applyMeasurements(MergePlan plan) async {
    for (final op in plan.measurementOps) {
      final row = op.row;
      if (op.outcome == RowOutcome.insert) {
        await database.into(database.measurements).insert(
              db_app.MeasurementsCompanion.insert(
                uuid: row.uuid ?? newUuid(),
                updatedAt: row.updatedAt ?? rowStamp(),
                deletedAt: Value(row.deletedAt),
                kind: row.kind,
                // Plaintext in the file, ciphertext at rest — the restore's
                // pipeline.
                value: encryption.encrypt(row.value),
                unit: row.unit,
                recordedAt: row.recordedAt,
                babyId: Value(op.targetBabyId),
                notes: Value(
                    row.notes == null ? null : encryption.encrypt(row.notes!)),
              ),
            );
        continue;
      }
      assert(row.uuid != null && row.updatedAt != null,
          'every non-insert measurement op resolves against its uuid/stamp');
      await (database.update(database.measurements)
            ..where((t) => t.uuid.equals(row.uuid!)))
          .write(db_app.MeasurementsCompanion(
        kind: Value(row.kind),
        value: Value(encryption.encrypt(row.value)),
        unit: Value(row.unit),
        recordedAt: Value(row.recordedAt),
        babyId: Value(op.targetBabyId),
        notes: Value(row.notes == null ? null : encryption.encrypt(row.notes!)),
        updatedAt: Value(row.updatedAt!),
        deletedAt: Value(row.deletedAt),
      ));
    }
  }

  /// The reminders, and the map their inserts return: uuid → local id, for
  /// the D17 re-key of the satellites in step 3.
  Future<Map<String, int>> _applyReminders(MergePlan plan) async {
    final insertedIds = <String, int>{};
    for (final op in plan.reminderOps) {
      final row = op.row;
      if (op.outcome == RowOutcome.insert) {
        final uuid = row.uuid ?? newUuid();
        final localId = await database.into(database.customReminders).insert(
              db_app.CustomRemindersCompanion.insert(
                uuid: uuid,
                updatedAt: row.updatedAt ?? rowStamp(),
                deletedAt: Value(row.deletedAt),
                label: row.label,
                subtypeValue: Value(row.subtypeValue),
                // The restore's derivation, not the file's word for it: an
                // incoherent `completionSource` cannot install itself.
                completionSource: Value(
                  row.subtypeValue == null
                      ? db_const.completionManual
                      : db_const.completionFromEvents,
                ),
                frequency: row.frequency,
                intervalDays: Value(row.intervalDays),
                frequencyDate: Value(row.frequencyDate),
                babyId: Value(op.targetBabyId),
              ),
            );
        if (row.uuid != null) insertedIds[uuid] = localId;
        continue;
      }
      assert(row.uuid != null && row.updatedAt != null,
          'every non-insert reminder op resolves against its uuid/stamp');
      await (database.update(database.customReminders)
            ..where((t) => t.uuid.equals(row.uuid!)))
          .write(db_app.CustomRemindersCompanion(
        label: Value(row.label),
        subtypeValue: Value(row.subtypeValue),
        completionSource: Value(
          row.subtypeValue == null
              ? db_const.completionManual
              : db_const.completionFromEvents,
        ),
        frequency: Value(row.frequency),
        intervalDays: Value(row.intervalDays),
        frequencyDate: Value(row.frequencyDate),
        babyId: Value(op.targetBabyId),
        updatedAt: Value(row.updatedAt!),
        deletedAt: Value(row.deletedAt),
      ));
    }
    return insertedIds;
  }

  // ── Step 3: the satellites ───────────────────────────────────────────

  Future<void> _applySatellites(
    MergePlan plan,
    Map<String, int> insertedReminderIds,
  ) async {
    for (final op in plan.settingsOps) {
      final itemId = _effectiveItemId(
          op.finalItemId, op.row.itemId, plan, insertedReminderIds);
      if (itemId == null) continue;
      await database.into(database.reminderSettings).insert(
            stampedSettingsRow(db_app.ReminderSettingsCompanion.insert(
              // The plan already decided this row wins (new pair, or a newer
              // file row): insert-or-replace is the atomic upsert, and the
              // file's stamp is what lands, never a fresh one.
              updatedAt: op.row.updatedAt ?? rowStamp(),
              babyId: Value(op.targetBabyId),
              itemId: itemId,
              enabled: op.row.enabled,
              time: Value(op.row.timeOfDay),
              label: Value(op.row.label),
              frequency: Value(op.row.frequency),
              intervalDays: Value(op.row.intervalDays),
              frequencyDate: Value(op.row.frequencyDate),
              endDate: Value(op.row.endDate),
              endAgeMonths: Value(op.row.endAgeMonths),
              removed: Value(op.row.removed),
            )),
            mode: InsertMode.insertOrReplace,
          );
    }
    for (final op in plan.dismissalOps) {
      final itemId = _effectiveItemId(
          op.finalItemId, op.row.itemId, plan, insertedReminderIds);
      if (itemId == null) continue;
      await database.into(database.reminderDismissals).insert(
            stampedDismissalRow(db_app.ReminderDismissalsCompanion.insert(
              updatedAt: op.row.updatedAt ?? rowStamp(),
              babyId: Value(op.targetBabyId),
              itemId: itemId,
              dismissedAt: op.row.dismissedAt,
            )),
            mode: InsertMode.insertOrReplace,
          );
    }
    for (final op in plan.completionOps) {
      final itemId = _effectiveItemId(
          op.finalItemId, op.row.itemId, plan, insertedReminderIds);
      if (itemId == null) continue;
      // The journal is append-only: the plan emitted this op only because
      // the identity is new locally (uuid, or (baby, item, time) for a
      // legacy row), so a plain insert is the idempotent union (§5.4).
      await database.into(database.reminderCompletions).insert(
            insertedCompletion(db_app.ReminderCompletionsCompanion.insert(
              uuid: op.row.uuid ?? newUuid(),
              babyId: Value(op.targetBabyId),
              itemId: itemId,
              completedAt: op.row.completedAt,
            )),
          );
    }
  }

  /// The itemId a satellite row lands on (D17), or `null` to skip the row.
  ///
  /// Three shapes, mirroring the plan's `_satelliteCheck`:
  /// * [finalItemId] set — the plan re-keyed it against an existing local
  ///   reminder; write it as is;
  /// * a preset item — nothing to re-key, write the file's key;
  /// * a `custom_<fileId>` key the plan left for this transaction — the
  ///   reminder is one of the rows step 2 just inserted, so resolve
  ///   file id → uuid ([MergePlan.customSatelliteUuids]) → local id
  ///   (the insert's return value) and rewrite. A resolution that fails is
  ///   a plan/transaction mismatch, not data: the row is skipped and
  ///   logged, because writing a satellite that points at a foreign or
  ///   missing reminder id is exactly the D16 failure the plan refused to
  ///   plan.
  String? _effectiveItemId(
    String? finalItemId,
    String itemId,
    MergePlan plan,
    Map<String, int> insertedReminderIds,
  ) {
    if (finalItemId != null) return finalItemId;
    final fileId = customReminderIdOf(itemId);
    if (fileId == null) return itemId;
    final uuid = plan.customSatelliteUuids[fileId];
    final localId = uuid == null ? null : insertedReminderIds[uuid];
    if (localId == null) {
      _logger.w('merge: satellite of custom_$fileId skipped, unresolved (D17)');
      return null;
    }
    return 'custom_$localId';
  }

  // ── Step 4: the mapping persists ─────────────────────────────────────

  /// The confirmed mapping becomes device state (D2): one row per file
  /// profile id the parent pointed at an existing local baby, replace
  /// semantics on the (already unique) source id so re-confirming a mapping
  /// is a no-op, and the current instant as the audit stamp.
  Future<void> _persistAliases(Map<String, String> aliases) async {
    if (aliases.isEmpty) return;
    final mappedAt = rowStamp();
    for (final entry in aliases.entries) {
      await database.into(database.profileAliases).insert(
            db_app.ProfileAliasesCompanion.insert(
              sourceId: entry.key,
              localId: entry.value,
              mappedAt: mappedAt,
            ),
            mode: InsertMode.insertOrReplace,
          );
    }
  }

  // ── The D9 flag ──────────────────────────────────────────────────────

  /// Whether the file carried rows without row identity — the ones this
  /// merge minted locally and the other phone can no longer deduplicate.
  /// (Profiles and composites carry no uuid by design; only the uuid tables
  /// and the journal are checked.)
  bool _hasLegacyRows(ParsedExport file) =>
      file.trackingEvents.any((row) => row.uuid == null) ||
      file.measurements.any((row) => row.uuid == null) ||
      file.customReminders.any((row) => row.uuid == null) ||
      file.reminderCompletions.any((row) => row.uuid == null);
}
