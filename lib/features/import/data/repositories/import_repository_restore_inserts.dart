part of 'import_repository_impl.dart';

// ── Restore inserts ──────────────────────────────────────────────────────
//
// Per-table insert loops lifted out of `restore` so that function stays
// inside the complexity budget (lizard length 150, `make check-complexity`).
// Same library, same transaction: callers run these inside their
// `database.transaction` — a helper that opened its own transaction would
// break the all-or-nothing restore contract.

/// Re-inserts `reminder_completions` rows (format ≥ 2).
Future<void> _insertReminderCompletions(
  db_app.AppDatabase database,
  List<ImportedReminderCompletion> completions,
) async {
  for (final completion in completions) {
    await database.into(database.reminderCompletions).insert(
          db_app.ReminderCompletionsCompanion.insert(
            // Format 6: the journal's one row identity; legacy rows take a
            // fresh one, same D9 rule as the tables that carry uuids.
            uuid: completion.uuid ?? newUuid(),
            babyId: Value(completion.babyId),
            itemId: completion.itemId,
            completedAt: completion.completedAt,
          ),
        );
  }
}

/// Re-inserts `app_settings` rows (format ≥ 4) — the notification
/// preferences, restored as written; the D8 de-opt repairs an opt-in whose
/// OS permission did not survive the phone swap.
Future<void> _insertAppSettings(
  db_app.AppDatabase database,
  List<ImportedAppSetting> settings,
) async {
  for (final setting in settings) {
    await database.into(database.appSettings).insert(
          db_app.AppSettingsCompanion.insert(
            key: setting.key,
            value: setting.value,
          ),
        );
  }
}

/// Re-inserts `reminder_settings` rows, plus the one thing a **pre-format-5**
/// document cannot carry: B6's vitamin D seed.
///
/// In the pre-5 vocabulary an absent vitamin D row meant "on", and a restore
/// deletes every row before inserting. Replaying such a file without the seed
/// would therefore switch the reminder off on a parent who never turned it off —
/// the one outcome PLAN-v1.4.0 D-R1 forbids — so the statement is the v14
/// migration's own (`db_const.vitaminDSeedInsert`), here with the v15 write stamp
/// named (`db_const.vitaminDSeedInsertStamped`): INSERT-only, `NOT EXISTS`-
/// guarded, never an UPDATE, idempotent.
///
/// Format 5 and above needs nothing: that export writes every row that exists,
/// so an absent row genuinely means "new scope, item default".
Future<void> _insertReminderSettings(
  db_app.AppDatabase database,
  List<ImportedReminderSetting> settings,
  int formatVersion,
) async {
  for (final setting in settings) {
    await database.into(database.reminderSettings).insert(
          db_app.ReminderSettingsCompanion.insert(
            // Format 6: the document's stamp; older formats mint one. The
            // row's identity is the (baby, item) pair, so there is no uuid
            // to replay here.
            updatedAt: setting.updatedAt ?? rowStamp(),
            // The `babyId` column has a default value defined: the parameter.
            // The `insertion` option is optional, so we enclose it in parentheses.
            babyId: Value(setting.babyId),
            itemId: setting.itemId,
            enabled: setting.enabled,
            // The document's key is `timeOfDay`, the column is `time` (B30
            // named the column, the export speaks camelCase). `Value(null)` when
            // the key was absent: inherit the installation-wide hour.
            time: Value(setting.timeOfDay),
            // B33: the rest of the row, written as written. A restore that
            // replayed `enabled` and `timeOfDay` but dropped the nickname, the
            // rhythm, the end and the removal would turn a tuned installation
            // back into four stock reminders — a quieter kind of data loss than a
            // missing table, and harder to notice.
            label: Value(setting.label),
            frequency: Value(setting.frequency),
            intervalDays: Value(setting.intervalDays),
            frequencyDate: Value(setting.frequencyDate),
            endDate: Value(setting.endDate),
            endAgeMonths: Value(setting.endAgeMonths),
            removed: Value(setting.removed),
          ),
        );
  }

  if (formatVersion < 5) {
    // The stamped variant: at this point the column exists and carries no Dart
    // default (D12), so SQLite refuses the plain v14 statement outright.
    await database
        .customStatement(db_const.vitaminDSeedInsertStamped, [rowStamp()]);
  }
}

/// Re-inserts `baby_profiles` rows.
///
/// Paired with the `delete(babyProfiles)` above it in `restore`: after a restore
/// the document is the whole truth about profiles, so nothing is merged here.
Future<void> _insertBabyProfiles(
  db_app.AppDatabase database,
  List<ImportedBabyProfile> profiles,
) async {
  for (final profile in profiles) {
    await database.insertBabyProfile(db_app.BabyProfilesCompanion.insert(
      // Format 6: the document's stamp travels with the row (LWW for
      // rename/birth-date edits); every older format mints its own.
      updatedAt: profile.updatedAt ?? rowStamp(),
      id: profile.id,
      name: profile.name,
      birthDate: profile.birthDateEpochMs,
      isActive: Value(profile.isActive),
    ));
  }
}

/// Re-inserts `tracking_events` rows, re-encrypting notes on the way in.
///
/// `encryption` is the repository's own service, passed explicitly because this
/// file is a `part` of the repository's library and a top-level function cannot
/// reach an instance field.
Future<void> _insertTrackingEvents(
  db_app.AppDatabase database,
  EncryptionService encryption,
  List<ImportedTrackingEvent> events,
) async {
  for (final event in events) {
    await database.insertEvent(db_app.TrackingEventsCompanion.insert(
      // Format 6: the document's identity travels with the row; a null is
      // the legacy path (D9) and takes a freshly generated one, which is
      // this row's identity from now on, for this phone and every merge
      // after it. A non-null already passed the strict gate in the parser.
      uuid: event.uuid ?? newUuid(),
      updatedAt: event.updatedAt ?? rowStamp(),
      // Format 6: a tombstone is replayed as a tombstone. Dropping it
      // here would resurrect a row the source phone deliberately deleted —
      // restore is a whole-database replacement, not a union, so there is
      // no "keep the live local copy" question to ask.
      deletedAt: Value(event.deletedAt),
      // Explicit rowid: the autoincrement column is a plain `Value<int>`
      // in the companion, so the id survives without raw SQL.
      id: Value(event.id),
      type: event.type,
      timestamp: event.timestamp,
      duration: Value(event.duration),
      subtype: Value(event.subtype),
      // The file holds plaintext (the export decrypted it); the database
      // invariant is ciphertext at rest, so it goes back through the same
      // service with a fresh IV. An empty note encrypts to '' and reads
      // back as no note — that is the encryption service's behaviour, not
      // something this restore invents.
      notes:
          Value(event.notes == null ? null : encryption.encrypt(event.notes!)),
      wasteType: Value(event.wasteType),
      color: Value(event.color),
      texture: Value(event.texture),
      babyId: Value(event.babyId),
      quantity: Value(event.quantity),
      // Written from the parsed entity: present in the file (format 3).
      // or backfilled by the parser (formats 1-2). The DEFAULT value should never be:
      // The column, which has no knowledge of the row's subtype.
      unit: event.unit.dbValue,
    ));
  }
}

/// Re-inserts `custom_reminders` rows.
///
/// Runs before the satellite tables below: their rows keep the file's `id` keys
/// (B27), so the parent reminder has to exist with that id first.
Future<void> _insertCustomReminders(
  db_app.AppDatabase database,
  List<ImportedCustomReminder> reminders,
) async {
  for (final reminder in reminders) {
    await database.into(database.customReminders).insert(
          db_app.CustomRemindersCompanion.insert(
            // Format 6: identity and merge state, same rules as events.
            // The satellite rows below keep the file's `id` keys (B27),
            // so the `id` — not the uuid — is what binds the reminder to
            // its settings and dismissals here; the merge, which may
            // generate ids, re-keys the satellites through the uuid (D17).
            uuid: reminder.uuid ?? newUuid(),
            updatedAt: reminder.updatedAt ?? rowStamp(),
            deletedAt: Value(reminder.deletedAt),
            id: Value(reminder.id),
            label: reminder.label,
            subtypeValue: Value(reminder.subtypeValue),
            // M4: The nullable column exists, and the derivation becomes a reality.
            // — The same rule applies as for all other text (D2): single-spaced.
            // (`subtypeValue == null`) ⟺ `manual`. The value it holds is:
            // The file is validated during parsing, but it is not written as is.
            // It is inconsistent with the `subtypeValue` and therefore cannot...
            // to settle in by renovating.
            completionSource: Value(
              reminder.subtypeValue == null
                  ? db_const.completionManual
                  : db_const.completionFromEvents,
            ),
            frequency: reminder.frequency,
            intervalDays: Value(reminder.intervalDays),
            // `null` for every file before v14 — see the entity's field.
            frequencyDate: Value(reminder.frequencyDate),
            // Absent in format 1 backups: shared.
            babyId: Value(reminder.babyId),
          ),
        );
  }
}

/// Re-inserts `reminder_dismissals` rows — the (baby, item) pairs the parent
/// switched off, which is state, not preference.
Future<void> _insertReminderDismissals(
  db_app.AppDatabase database,
  List<ImportedReminderDismissal> dismissals,
) async {
  for (final dismissal in dismissals) {
    await database.into(database.reminderDismissals).insert(
          db_app.ReminderDismissalsCompanion.insert(
            // Format 6: the document's stamp; older formats mint one.
            updatedAt: dismissal.updatedAt ?? rowStamp(),
            babyId: Value(dismissal.babyId),
            itemId: dismissal.itemId,
            dismissedAt: dismissal.dismissedAt,
          ),
        );
  }
}

/// Re-inserts `measurements` rows, re-encrypting value and note on the way in
/// (the same ciphertext-at-rest invariant as the events loop).
Future<void> _insertMeasurements(
  db_app.AppDatabase database,
  EncryptionService encryption,
  List<ImportedMeasurement> measurements,
) async {
  for (final measurement in measurements) {
    await database.into(database.measurements).insert(
          db_app.MeasurementsCompanion.insert(
            // Format 6: identity and merge state, same rules as events.
            uuid: measurement.uuid ?? newUuid(),
            updatedAt: measurement.updatedAt ?? rowStamp(),
            deletedAt: Value(measurement.deletedAt),
            // Explicit rowid, similar to events: the file ID is...
            // l'id de la table.
            id: Value(measurement.id),
            babyId: Value(measurement.babyId),
            kind: measurement.kind,
            // The file contains the number in plain text (the export process decrypted it).
            // The "resting state" invariant value is being processed again by the same department.
            // IV. Expenses, such as event costs.
            value: encryption.encrypt(measurement.value),
            unit: measurement.unit,
            recordedAt: measurement.recordedAt,
            notes: Value(
              measurement.notes == null
                  ? null
                  : encryption.encrypt(measurement.notes!),
            ),
          ),
        );
  }
}
