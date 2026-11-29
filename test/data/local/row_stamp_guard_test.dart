import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/encryption_service.dart';
import 'package:mamadera/data/local/app_db.dart' as db_app;
import 'package:mamadera/features/baby/data/repositories/baby_profile_repository_impl.dart';
import 'package:mamadera/features/growth/data/repositories/measurement_repository_impl.dart';
import 'package:mamadera/features/growth/domain/entities/growth_measurement.dart';
import 'package:mamadera/features/growth/domain/entities/measure_kind.dart';
import 'package:mamadera/features/history/data/repositories/history_repository_impl.dart';
import 'package:mamadera/features/reminders/data/repositories/reminders_repository_impl.dart';
import 'package:mamadera/features/reminders/domain/entities/custom_reminder.dart';
import 'package:mamadera/features/reminders/domain/entities/reminder_frequency.dart';
import 'package:mamadera/shared/domain/entities/baby_profile.dart';
import 'package:mamadera/shared/domain/entities/quantity_unit.dart';
import 'package:mamadera/shared/domain/entities/tracking_enums.dart';
import 'package:mamadera/shared/domain/entities/tracking_event.dart';

import 'v14_fixture.dart';

/// The plain-companion hole, guarded end to end (`row_stamp.dart`, D12).
///
/// The compile-level protection works on a **fresh** database: drift declares
/// the sentinel columns `NOT NULL` without a default, so a companion that omits
/// `uuid` or `updated_at` fails at the write. But a **migrated** file is not
/// fresh: `ALTER TABLE … ADD COLUMN … NOT NULL DEFAULT <sentinel>` is the only
/// form SQLite accepts on a populated table, and that default accepts an
/// omitted column silently. The sentinel then sits in the row, unrecognised by
/// the other phone (no uuid) or older than everything (`updated_at = 0`), and
/// the failure is data loss at the next merge — with no exception anywhere.
///
/// This test is the only layer that sees that: it opens a genuine v14 file
/// (the migration has already run, so the defaults are live), drives **every
/// public write method** of the repositories through the same fake-encryption
/// shape the other repository tests use, and re-reads the raw table with
/// `assertNoPhaseASentinel` instead of trusting the call graph. A regression
/// that routes one site back to a plain `XCompanion(...)` is red here, on the
/// file shape a phone actually has.
///
/// `ImportRepository.restore` is deliberately not driven here: it is covered by
/// its own suite (`import_repository_impl_test.dart`), which includes the
/// pre-format-5 vitamin D seed the v15 step made mandatory-stamped.
void main() {
  group('row stamp guard on a migrated v14 file', () {
    late Directory tempDir;
    late File dbFile;
    late db_app.AppDatabase db;
    late BabyProfileRepositoryImpl baby;
    late HistoryRepositoryImpl history;
    late MeasurementRepositoryImpl measurement;
    late RemindersRepositoryImpl reminders;

    final encryption = _FakeEncryption();
    final now = DateTime.utc(2026, 11, 29);

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mamadera_row_stamp');
      dbFile = File('${tempDir.path}/mamadera_v14.db');
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

      await writeV14File(dbFile.path);
      db = db_app.AppDatabase(LazyDatabase(() => NativeDatabase(dbFile)));
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get(); // triggers the v15 migration

      baby = BabyProfileRepositoryImpl(database: db);
      history = HistoryRepositoryImpl(encryption: encryption, database: db);
      measurement =
          MeasurementRepositoryImpl(database: db, encryption: encryption);
      reminders = RemindersRepositoryImpl(database: db);
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    test('no write method leaves a uuid or updated_at on the sentinel',
        () async {
      // ── baby_profiles (audit §1 sites 20-23) ─────────────────────────
      final babyId = await baby.insertProfile(
        BabyProfile(id: 'baby-BBB', name: 'Nina', birthDate: now),
      );
      await baby.updateProfile(babyId, name: 'Nina B');
      // D10: unstamped on purpose — the row still must not be left on 0.
      await baby.setActiveProfile(babyId);

      // ── tracking_events (sites 1-4) ──────────────────────────────────
      final feeding = TrackingEvent.feeding(
        subtype: FeedingSubtype.natural,
        timestamp: now,
        unit: QuantityUnit.ml,
        quantity: 100,
        babyId: babyId,
      );
      // `insertEvent` lives on the home repository; this guard drives the db
      // choke point directly, the way the four companion sites do.
      final insertedId = await db.insertEvent(
        db_app.TrackingEventsCompanion(
          type: Value('miam'),
          timestamp: Value(now),
          babyId: Value(babyId),
          quantity: Value(100.0),
          unit: Value('ml'),
        ),
      );
      await history.updateEvent(
        id: insertedId,
        event: feeding.copyWith(id: insertedId),
      );
      await db.updateNotesForEvent(insertedId, 'a note');
      await history.deleteEvent(insertedId);

      // ── measurements (sites 5-7) ─────────────────────────────────────
      await measurement.add(
        babyId: babyId,
        kind: MeasureKind.poids,
        value: 3500,
        recordedAt: now,
      );
      final rows = await db.getAliveMeasurements();
      final measurementId = rows.firstWhere((m) => m.babyId == babyId).id;
      await measurement.update(GrowthMeasurement(
        id: measurementId,
        kind: MeasureKind.poids,
        unit: 'g',
        value: 3600,
        recordedAt: now,
        babyId: babyId,
      ));
      await measurement.deleteById(measurementId);

      // ── custom_reminders (+ satellites, sites 8-10) ──────────────────
      final crId = await reminders.insertCustomReminder(
        CustomReminder(
          label: 'Change de position',
          frequency: ReminderFrequency.customInterval(days: 2),
        ),
        babyId: babyId,
      );
      await reminders.updateCustomReminder(
        CustomReminder(
          id: crId,
          label: 'Change',
          frequency: ReminderFrequency.customInterval(days: 3),
        ),
        babyId: babyId,
      );
      await reminders.deleteCustomReminder(crId, babyId: babyId);

      // ── reminder_settings / dismissals / completions (sites 11-19) ───
      // Scope '' (the profile-less state) so no method touches babyId again.
      await reminders.recordCompletion('vitamine_d');
      await reminders.dismissReminder('face_cleaning');
      await reminders.setEnabled('vitamine_d', enabled: false);
      await reminders.setItemTime('vitamine_d',
          timeOfDay: '08:00', enabledIfNew: true);
      await reminders.clearItemTime('vitamine_d');
      await reminders.setItemLabel('vitamine_d',
          label: 'Vita', enabledIfNew: true);
      await reminders.setItemFrequency('vitamine_d',
          frequency: ReminderFrequency.weekly(dayOfWeek: 1),
          enabledIfNew: true);
      await reminders.setItemEnd('vitamine_d',
          enabledIfNew: true, endDate: now.add(const Duration(days: 10)));
      await reminders.setItemRemoved('vitamine_d',
          removed: true, enabledIfNew: true);
      await reminders.setItemRemoved('vitamine_d',
          removed: false, enabledIfNew: true);

      // ── the re-read the call graph cannot give us ────────────────────
      await db_app.assertNoPhaseASentinel(db);
    });
  });
}

/// Deterministic encryption spoof: `enc:<text>` → `<text>`, the same shape as
/// the repository tests — the guard is about the raw columns, not the cipher.
class _FakeEncryption extends EncryptionService {
  @override
  String encrypt(String plainText) => 'enc:$plainText';

  @override
  String? decrypt(String? cipherText) {
    if (cipherText == null || cipherText.isEmpty) return null;
    if (!cipherText.startsWith('enc:')) return null;
    return cipherText.substring('enc:'.length);
  }
}
