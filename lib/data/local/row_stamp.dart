/// The write stamp and the identity mint for every Phase A row (v1.5.0, schema
/// v15). One file, because these two values are the merge's entire basis for
/// deciding whose data survives, and the way they fail is silence:
///
/// * a row inserted **without a uuid** cannot be recognised on the other phone, so
///   the next merge imports it again — the baby's history doubles, quietly;
/// * a row written **without a stamp** sits at the sentinel `0`, which is older
///   than everything, so the parent's own newest edit loses a conflict it never
///   knew was happening (`PLAN-sync-phase-a.md` §3, "poison values").
///
/// Neither is caught by a type system once a caller reaches for the plain
/// `XCompanion(...)` constructor instead of `XCompanion.insert(...)`: the unnamed
/// constructor makes every field optional, so the omission compiles and the
/// migrated table — where SQLite needed a `DEFAULT` — accepts the sentinel. That
/// is why the eight insert sites of `SYNC-AUDIT-v150.md` §1 and its update sites
/// all route through the functions here, and why `row_stamp_guard_test.dart`
/// re-reads the raw table after every write method instead of trusting the call
/// graph.
///
/// Two columns deliberately do **not** appear here, and reading this file without
/// knowing that would lead to "fixing" them:
///
/// * `app_settings` — never merged, device-level (D5);
/// * `baby_profiles.is_active` — which baby this phone shows is not an edit of the
///   baby, so `setActiveProfile` and the B31 self-heal must keep using a plain
///   companion: stamping it would let a tap on the baby picker overwrite the other
///   phone's rename (`PLAN-v1.5.0.md` D10).
library;

import 'package:drift/drift.dart' show Value;

import '../../core/services/uuid.dart';
import 'app_db.dart';

/// The clock the stamps come from: epoch milliseconds, the unit of every
/// `updated_at` column.
///
/// Latest-write-wins compares these numbers across devices, so the unit has to be
/// one both sides can produce from a wall clock without a timezone conversation —
/// hence epoch ms and not a `TIMESTAMP` string.
///
/// A function rather than an inline `DateTime.now()` for two reasons: the merge
/// stamps everything it writes with the *same* instant, and a test can pin what a
/// write did without racing the clock.
int rowStamp() => DateTime.now().millisecondsSinceEpoch;

/// [row] with a fresh identity and its first stamp — for **inserts** of the three
/// tables that carry all three Phase A columns.
///
/// The uuid and the stamp are each minted only when the caller did not supply
/// one, which is what lets the same function serve an ordinary insert and the
/// migration-era paths that replay a document row that already carries its
/// identity and its LWW stamp (format-6 restore). A caller that *does* supply
/// them is importing a row the other phone already knows; replacing the uuid
/// would orphan every copy of it, and replacing the stamp would make the row
/// win or lose a conflict it never had.
TrackingEventsCompanion insertedTrackingEvent(TrackingEventsCompanion row) =>
    row.copyWith(
      uuid: row.uuid.present ? row.uuid : Value(newUuid()),
      updatedAt:
          row.updatedAt.present ? row.updatedAt : Value(rowStamp()),
    );

/// [row] re-stamped for an update. Never touches `uuid`: changing an identity is
/// not editing a row, it is destroying one and inventing another.
TrackingEventsCompanion updatedTrackingEvent(TrackingEventsCompanion row) =>
    row.copyWith(updatedAt: Value(rowStamp()));

/// Tombstone write: the delete becomes a stamped `deleted_at`, so the deletion is
/// a fact with a time and can travel (D4).
TrackingEventsCompanion deletedTrackingEvent() => TrackingEventsCompanion(
      deletedAt: Value(rowStamp()),
      updatedAt: Value(rowStamp()),
    );

/// Insert, same mint-only-when-absent contract as [insertedTrackingEvent].
MeasurementsCompanion insertedMeasurement(MeasurementsCompanion row) =>
    row.copyWith(
      uuid: row.uuid.present ? row.uuid : Value(newUuid()),
      updatedAt:
          row.updatedAt.present ? row.updatedAt : Value(rowStamp()),
    );

MeasurementsCompanion updatedMeasurement(MeasurementsCompanion row) =>
    row.copyWith(updatedAt: Value(rowStamp()));

MeasurementsCompanion deletedMeasurement() => MeasurementsCompanion(
      deletedAt: Value(rowStamp()),
      updatedAt: Value(rowStamp()),
    );

/// Insert, same mint-only-when-absent contract as [insertedTrackingEvent].
CustomRemindersCompanion insertedCustomReminder(CustomRemindersCompanion row) =>
    row.copyWith(
      uuid: row.uuid.present ? row.uuid : Value(newUuid()),
      updatedAt:
          row.updatedAt.present ? row.updatedAt : Value(rowStamp()),
    );

CustomRemindersCompanion updatedCustomReminder(CustomRemindersCompanion row) =>
    row.copyWith(updatedAt: Value(rowStamp()));

CustomRemindersCompanion deletedCustomReminder() => CustomRemindersCompanion(
      deletedAt: Value(rowStamp()),
      updatedAt: Value(rowStamp()),
    );

/// A completion is appended or never; it has no update and no delete UI, so this
/// is the only variant it needs (plan §3). Same mint-only-when-absent contract
/// as [insertedTrackingEvent]: the format-6 restore replays the document's
/// journal identity instead of minting a second one.
ReminderCompletionsCompanion insertedCompletion(
        ReminderCompletionsCompanion row) =>
    row.copyWith(
      uuid: row.uuid.present ? row.uuid : Value(newUuid()),
    );

/// `reminder_settings` rows: identity is the `(baby_id, item_id)` primary key, so
/// only the stamp travels. Insert contract: mint only when absent, so the
/// format-6 restore replays the document's stamp (the update paths name their
/// own stamp, as every write does — this function is the shared helper for
/// both).
ReminderSettingsCompanion stampedSettingsRow(ReminderSettingsCompanion row) =>
    row.copyWith(
      updatedAt: row.updatedAt.present ? row.updatedAt : Value(rowStamp()),
    );

/// `reminder_dismissals`, same shape and contract as the settings rows.
ReminderDismissalsCompanion stampedDismissalRow(
  ReminderDismissalsCompanion row,
) =>
    row.copyWith(
      updatedAt: row.updatedAt.present ? row.updatedAt : Value(rowStamp()),
    );

/// `baby_profiles` **inserts**: the rename/birth-date stamp, minted only when
/// the caller did not supply one, so the format-6 restore replays the
/// document's stamp (the app's own insert paths use unnamed companions and
/// always take the minted value).
BabyProfilesCompanion insertedProfileRow(BabyProfilesCompanion row) =>
    row.copyWith(
      updatedAt: row.updatedAt.present ? row.updatedAt : Value(rowStamp()),
    );

/// `baby_profiles` **edits of the baby**: rename and corrected birth date.
///
/// An edit is always newer than the row it edits, so this one stamps
/// unconditionally — preserving a caller-supplied stamp would let a future
/// caller replay an old row through an "update" and freeze its LWW position.
/// Not for the active-profile flip, and not for the B31 self-heal — see the
/// file comment (D10).
BabyProfilesCompanion stampedProfileRow(BabyProfilesCompanion row) =>
    row.copyWith(updatedAt: Value(rowStamp()));
