import 'package:drift/drift.dart' hide Column, isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/uuid.dart';
import 'package:mamadera/data/local/app_db.dart' as db_app;
import 'package:mamadera/data/local/row_stamp.dart';
import 'package:mamadera/features/baby/data/repositories/baby_profile_repository_impl.dart';
import 'package:mamadera/shared/domain/entities/baby_profile.dart';

void main() {
  group('BabyProfileRepositoryImpl', () {
    late db_app.AppDatabase database;
    late BabyProfileRepositoryImpl repository;

    setUp(() async {
      final connection = LazyDatabase(NativeDatabase.memory);
      database = db_app.AppDatabase(connection);
      // Trigger migration to create tables before any test runs.
      await database.select(database.babyProfiles).get();
      repository = BabyProfileRepositoryImpl(database: database);
    });

    tearDown(() async {
      await database.close();
    });

    final baby1 = BabyProfile(
      id: 'baby-001',
      name: 'Léo',
      birthDate: DateTime(2026, 3, 15),
      isActive: true,
    );
    final baby2 = BabyProfile(
      id: 'baby-002',
      name: 'Emma',
      birthDate: DateTime(2026, 7, 1),
      isActive: false,
    );

    group('getAllProfiles', () {
      test('returns empty list when no profiles exist', () async {
        final result = await repository.getAllProfiles();
        expect(result, isEmpty);
      });

      test('returns all profiles', () async {
        await repository.insertProfile(baby1);
        await repository.insertProfile(baby2);

        final result = await repository.getAllProfiles();
        expect(result, hasLength(2));
        // Verify both are present (order not guaranteed without explicit ORDER BY).
        expect(result.map((p) => p.id), contains('baby-001'));
        expect(result.map((p) => p.id), contains('baby-002'));
      });

      test('profiles have correct domain entity fields', () async {
        await repository.insertProfile(baby1);

        final result = await repository.getAllProfiles();
        final profile = result.first;
        expect(profile.name, equals('Léo'));
        expect(profile.birthDate.year, equals(2026));
        expect(profile.birthDate.month, equals(3));
        expect(profile.birthDate.day, equals(15));
        expect(profile.isActive, isTrue);
      });

      test('birthDate survives round-trip through DB', () async {
        await repository.insertProfile(baby1);

        final result = await repository.getAllProfiles();
        expect(result.first.birthDate, equals(baby1.birthDate));
      });
    });

    group('getActiveProfile', () {
      test('returns null when no profiles exist', () async {
        final result = await repository.getActiveProfile();
        expect(result, isNull);
      });

      test('returns active profile', () async {
        await repository.insertProfile(baby1);

        final result = await repository.getActiveProfile();
        expect(result, isNotNull);
        expect(result!.id, equals(baby1.id));
        expect(result.name, equals('Léo'));
      });

      test(
          'self-heals a deactivated-only state by promoting that profile (B31)',
          () async {
        // Profiles exist but none claims active — the exact broken state the
        // old delete-then-switch gap committed. The read now repairs it.
        await repository
            .insertProfile(babyProfileUpdated(baby2, isActive: false));

        final result = await repository.getActiveProfile();
        expect(result, isNotNull);
        expect(result!.id, equals(baby2.id));
        expect(result.isActive, isTrue,
            reason: 'the promoted flag is persisted on the row');
      });

      test('returns correct one when multiple profiles exist', () async {
        await repository.insertProfile(
            babyProfileUpdated(baby1, name: 'Léo (inactive)', isActive: false));
        await repository
            .insertProfile(babyProfileUpdated(baby2, isActive: true));

        final result = await repository.getActiveProfile();
        expect(result, isNotNull);
        expect(result!.name, equals('Emma'));
      });
    });

    group('getActiveProfile self-heal (B31)', () {
      test('promotes the oldest profile by birth date when none is active',
          () async {
        // The broken state: three profiles, zero active rows.
        final zoe = BabyProfile(
          id: 'baby-003',
          name: 'Zoé',
          birthDate: DateTime(2026, 5, 10),
          isActive: false,
        );
        await repository
            .insertProfile(babyProfileUpdated(baby1, isActive: false));
        await repository
            .insertProfile(babyProfileUpdated(baby2, isActive: false));
        await repository.insertProfile(zoe);

        final active = await repository.getActiveProfile();

        expect(active, isNotNull);
        expect(active!.id, equals('baby-001'),
            reason: 'oldest by birth date wins, not name or id order');
        // The flag is persisted, not just returned on this call.
        final all = await database.getAllBabyProfiles();
        expect(all.where((p) => p.isActive), hasLength(1));
        expect(all.firstWhere((p) => p.id == 'baby-001').isActive, isTrue);
      });

      test('breaks birth-date ties by id', () async {
        await repository.insertProfile(BabyProfile(
          id: 'b',
          name: 'B',
          birthDate: DateTime(2026, 5, 1),
          isActive: false,
        ));
        await repository.insertProfile(BabyProfile(
          id: 'a',
          name: 'A',
          birthDate: DateTime(2026, 5, 1),
          isActive: false,
        ));

        final active = await repository.getActiveProfile();

        expect(active, isNotNull);
        expect(active!.id, equals('a'));
      });

      test('returns null and invents nothing when the table is empty',
          () async {
        final active = await repository.getActiveProfile();

        expect(active, isNull);
        expect(await database.getAllBabyProfiles(), isEmpty);
      });
    });

    group('insertProfile', () {
      test('returns the profile id on success', () async {
        final id = await repository.insertProfile(baby1);
        expect(id, equals('baby-001'));
      });

      test('profile is immediately queryable after insert', () async {
        await repository.insertProfile(baby1);

        final profile = await repository.getActiveProfile();
        expect(profile, isNotNull);
        expect(profile!.name, equals('Léo'));
      });

      test('can insert multiple profiles with different IDs', () async {
        await repository.insertProfile(baby1);
        await repository.insertProfile(baby2);

        final all = await repository.getAllProfiles();
        expect(all, hasLength(2));
      });
    });

    group('updateProfile', () {
      test('updates the name field', () async {
        await repository.insertProfile(baby1);

        final updated =
            await repository.updateProfile('baby-001', name: 'Léonard');
        expect(updated, isNotNull);
        expect(updated!.name, equals('Léonard'));
      });

      test('updates the birthDate field', () async {
        await repository.insertProfile(baby1);

        final newBirth = DateTime(2026, 5, 20);
        final updated =
            await repository.updateProfile('baby-001', birthDate: newBirth);
        expect(updated, isNotNull);
        expect(updated!.birthDate.day, equals(20));
        expect(updated.birthDate.month, equals(5));
      });

      test('updates both name and birthDate together', () async {
        await repository.insertProfile(baby1);

        final updated = await repository.updateProfile(
          'baby-001',
          name: 'Léonard',
          birthDate: DateTime(2026, 5, 20),
        );
        expect(updated!.name, equals('Léonard'));
        expect(updated.birthDate.day, equals(20));
      });

      test('leaves unchanged fields intact when updating only one', () async {
        await repository.insertProfile(baby1);

        final updated =
            await repository.updateProfile('baby-001', name: 'Léonard');
        expect(updated!.name, equals('Léonard'));
        expect(updated.birthDate.day, equals(15)); // unchanged
      });

      test('throws exception when updating non-existent profile ID', () async {
        // updateProfile calls getAllProfiles().firstWhere(... orElse: throw Exception)
        expect(
          () => repository.updateProfile('nonexistent-id', name: 'Nobody'),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('deleteProfile', () {
      test('deletes an existing profile and returns true', () async {
        await repository.insertProfile(baby1);

        final deleted = await repository.deleteProfile('baby-001');
        expect(deleted, isTrue);

        final all = await repository.getAllProfiles();
        expect(all, isEmpty);
      });

      test('returns false when deleting non-existent profile', () async {
        final deleted = await repository.deleteProfile('nonexistent-id');
        expect(deleted, isFalse);
      });

      test('can delete one of multiple profiles', () async {
        await repository.insertProfile(baby1);
        await repository.insertProfile(baby2);

        final deleted = await repository.deleteProfile('baby-001');
        expect(deleted, isTrue);

        final all = await repository.getAllProfiles();
        expect(all, hasLength(1));
        expect(all.first.id, equals('baby-002'));
      });

      test('deletes the baby tracking events together with the profile row',
          () async {
        await repository.insertProfile(baby1);
        await repository.insertProfile(baby2);

        // Two events for baby-001, one for baby-002.
        await database.insertEvent(
          db_app.TrackingEventsCompanion(
            unit: const Value('ml'),
            type: const Value('miam'),
            timestamp: Value(DateTime(2026, 9, 1)),
            babyId: const Value('baby-001'),
          ),
        );
        await database.insertEvent(
          db_app.TrackingEventsCompanion(
            unit: const Value('min'),
            type: const Value('dodo'),
            timestamp: Value(DateTime(2026, 9, 2)),
            babyId: const Value('baby-001'),
          ),
        );
        await database.insertEvent(
          db_app.TrackingEventsCompanion(
            unit: const Value('ml'),
            type: const Value('miam'),
            timestamp: Value(DateTime(2026, 9, 1, 12)),
            babyId: const Value('baby-002'),
          ),
        );

        final deleted = await repository.deleteProfile('baby-001');
        expect(deleted, isTrue);

        // Profile row gone and its events gone with it...
        final all = await repository.getAllProfiles();
        expect(all.map((p) => p.id), isNot(contains('baby-001')));
        expect(await database.getEventsByBabyId('baby-001'), isEmpty);

        // ...while the other baby's events survive.
        expect(await database.getEventsByBabyId('baby-002'), hasLength(1));
      });

      test(
          'deletes the baby-scoped growth and reminder rows, keeps shared rows and the other baby',
          () async {
        await repository.insertProfile(baby1);
        await repository.insertProfile(baby2);

        // Personalized reminders: two for baby-001 (including one separate reminder).
        // One for baby-002.
        await database.into(database.customReminders).insert(
              db_app.CustomRemindersCompanion.insert(
                id: const Value(1),
                babyId: const Value('baby-001'),
                label: 'Vitamine D',
                subtypeValue: const Value('vitamine_d'),
                frequency: 'daily',
                uuid: newUuid(),
                updatedAt: rowStamp(),
              ),
            );
        await database.into(database.customReminders).insert(
              db_app.CustomRemindersCompanion.insert(
                id: const Value(2),
                babyId: const Value('baby-002'),
                label: 'Crème du soir',
                subtypeValue: const Value('nettoyage_nez'),
                frequency: 'weekly',
                uuid: newUuid(),
                updatedAt: rowStamp(),
              ),
            );
        await database.into(database.customReminders).insert(
              db_app.CustomRemindersCompanion.insert(
                id: const Value(3),
                babyId: const Value('baby-001'),
                label: 'Bain',
                subtypeValue: const Value(null),
                completionSource: const Value('manual'),
                frequency: 'weekly',
                uuid: newUuid(),
                updatedAt: rowStamp(),
              ),
            );

        await database.into(database.reminderSettings).insert(
              db_app.ReminderSettingsCompanion.insert(
                babyId: const Value('baby-001'),
                itemId: 'custom_1',
                enabled: true,
                updatedAt: rowStamp(),
              ),
            );
        // The same warning light illuminated for the other baby: the key touch sensor was malfunctioning.
        // ALL the records, not just the ones related to the deleted baby.
        await database.into(database.reminderSettings).insert(
              db_app.ReminderSettingsCompanion.insert(
                babyId: const Value('baby-002'),
                itemId: 'custom_1',
                enabled: true,
                updatedAt: rowStamp(),
              ),
            );
        await database.into(database.reminderSettings).insert(
              db_app.ReminderSettingsCompanion.insert(
                babyId: const Value('baby-001'),
                itemId: 'miam',
                enabled: false,
                updatedAt: rowStamp(),
              ),
            );
        await database.into(database.reminderSettings).insert(
              db_app.ReminderSettingsCompanion.insert(
                babyId: const Value('baby-002'),
                itemId: 'miam',
                enabled: true,
                updatedAt: rowStamp(),
              ),
            );
        // Shared sentinelle: it must never die with a baby.
        await database.into(database.reminderSettings).insert(
              db_app.ReminderSettingsCompanion.insert(
                itemId: 'vitamine_k',
                enabled: true,
                updatedAt: rowStamp(),
              ),
            );

        await database.into(database.reminderDismissals).insert(
              db_app.ReminderDismissalsCompanion.insert(
                babyId: const Value('baby-001'),
                itemId: 'custom_3',
                dismissedAt: DateTime(2026, 9, 1),
                updatedAt: rowStamp(),
              ),
            );
        await database.into(database.reminderDismissals).insert(
              db_app.ReminderDismissalsCompanion.insert(
                itemId: 'custom_3',
                dismissedAt: DateTime(2026, 9, 2),
                updatedAt: rowStamp(),
              ),
            );
        await database.into(database.reminderDismissals).insert(
              db_app.ReminderDismissalsCompanion.insert(
                babyId: const Value('baby-002'),
                itemId: 'vitamine_d',
                dismissedAt: DateTime(2026, 9, 3),
                updatedAt: rowStamp(),
              ),
            );

        await database.into(database.reminderCompletions).insert(
              db_app.ReminderCompletionsCompanion.insert(
                babyId: const Value('baby-001'),
                itemId: 'custom_3',
                completedAt: DateTime(2026, 9, 1, 12),
                uuid: newUuid(),
              ),
            );
        await database.into(database.reminderCompletions).insert(
              db_app.ReminderCompletionsCompanion.insert(
                itemId: 'custom_1',
                completedAt: DateTime(2026, 9, 2, 12),
                uuid: newUuid(),
              ),
            );
        await database.into(database.reminderCompletions).insert(
              db_app.ReminderCompletionsCompanion.insert(
                babyId: const Value('baby-002'),
                itemId: 'custom_2',
                completedAt: DateTime(2026, 9, 3, 12),
                uuid: newUuid(),
              ),
            );

        await database.into(database.measurements).insert(
              db_app.MeasurementsCompanion.insert(
                id: const Value(1),
                babyId: const Value('baby-001'),
                kind: 'poids',
                value: '3400',
                unit: 'g',
                recordedAt: DateTime(2026, 9, 1),
                uuid: newUuid(),
                updatedAt: rowStamp(),
              ),
            );
        await database.into(database.measurements).insert(
              db_app.MeasurementsCompanion.insert(
                id: const Value(2),
                babyId: const Value('baby-002'),
                kind: 'taille',
                value: '48',
                unit: 'cm',
                recordedAt: DateTime(2026, 9, 1),
                uuid: newUuid(),
                updatedAt: rowStamp(),
              ),
            );
        // Orphaned record (babyId is null): This record is not associated with any profile.
        await database.into(database.measurements).insert(
              db_app.MeasurementsCompanion.insert(
                id: const Value(3),
                kind: 'temperature',
                value: '37.1',
                unit: 'degC',
                recordedAt: DateTime(2026, 9, 1),
                uuid: newUuid(),
                updatedAt: rowStamp(),
              ),
            );

        final deleted = await repository.deleteProfile('baby-001');
        expect(deleted, isTrue);

        // Personalized baby reminders that have been deleted: their keys are `custom_*`.
        // They are cleared everywhere, even under shared surveillance.
        final reminders = await database.getAllCustomReminders();
        expect(reminders.map((r) => r.id), containsAll(<int>[2]));
        expect(reminders.map((r) => r.id), isNot(contains(1)));
        expect(reminders.map((r) => r.id), isNot(contains(3)));

        final settings = await database.getAllReminderSettings();
        final settingKeys = settings.map((s) => (s.babyId, s.itemId)).toSet();
        expect(settingKeys, isNot(contains(('baby-001', 'miam'))));
        expect(settingKeys, isNot(contains(('baby-001', 'custom_1'))));
        expect(settingKeys, isNot(contains(('baby-002', 'custom_1'))),
            reason: 'la clé du rappel supprimé est purgée pour TOUS les bébés');
        expect(settingKeys, contains(('baby-002', 'miam')));
        expect(settingKeys, contains(('', 'vitamine_k')));

        final dismissals = await database.getAllReminderDismissals();
        final dismissalKeys =
            dismissals.map((d) => (d.babyId, d.itemId)).toSet();
        expect(dismissalKeys, isNot(contains(('baby-001', 'custom_3'))));
        expect(dismissalKeys, isNot(contains(('', 'custom_3'))),
            reason: 'le rejet partagé du rappel supprimé est purgé aussi');
        expect(dismissalKeys, contains(('baby-002', 'vitamine_d')));

        final completions = await database.getAllReminderCompletions();
        final completionKeys =
            completions.map((c) => (c.babyId, c.itemId)).toSet();
        expect(completionKeys, isNot(contains(('baby-001', 'custom_3'))));
        expect(completionKeys, isNot(contains(('', 'custom_1'))));
        expect(completionKeys, contains(('baby-002', 'custom_2')));

        // Growth: The measurement is taken with the baby, along with the other baby and...
        // l'orpheline restent.
        final measurements = await database.getAllMeasurements();
        expect(
          measurements.map((m) => m.id),
          containsAll(<int>[2, 3]),
        );
        expect(measurements.map((m) => m.id), isNot(contains(1)));
        expect(measurements.map((m) => (m.id, m.babyId)),
            contains((2, 'baby-002')));
      });
    });

    group('deleteProfile active-baby promotion (B31)', () {
      test(
          'deleting the active baby promotes the oldest survivor in the same commit',
          () async {
        // Name order and birth order deliberately diverge: name-ascending
        // would pick Léo (May), the oldest survivor is Zoé (March).
        await repository.insertProfile(BabyProfile(
          id: 'emma',
          name: 'Emma',
          birthDate: DateTime(2026, 7, 1),
          isActive: true,
        ));
        await repository.insertProfile(BabyProfile(
          id: 'leo',
          name: 'Léo',
          birthDate: DateTime(2026, 5, 10),
          isActive: false,
        ));
        await repository.insertProfile(BabyProfile(
          id: 'zoe',
          name: 'Zoé',
          birthDate: DateTime(2026, 3, 15),
          isActive: false,
        ));

        final deleted = await repository.deleteProfile('emma');
        expect(deleted, isTrue);

        final all = await database.getAllBabyProfiles();
        final activeRows = all.where((p) => p.isActive).toList(growable: false);
        expect(activeRows, hasLength(1),
            reason: 'the committed state has exactly one active row');
        expect(activeRows.first.id, equals('zoe'),
            reason: 'oldest by (birth_date, id) — the canonical ordering');
      });

      test('deleting a non-active baby leaves the active one untouched',
          () async {
        await repository.insertProfile(BabyProfile(
          id: 'emma',
          name: 'Emma',
          birthDate: DateTime(2026, 7, 1),
          isActive: false,
        ));
        await repository.insertProfile(BabyProfile(
          id: 'zoe',
          name: 'Zoé',
          birthDate: DateTime(2026, 3, 15),
          isActive: true,
        ));

        final deleted = await repository.deleteProfile('emma');
        expect(deleted, isTrue);

        final active = await repository.getActiveProfile();
        expect(active, isNotNull);
        expect(active!.id, equals('zoe'));
      });

      test(
          'deleting the last baby leaves no active row and no invented profile',
          () async {
        await repository.insertProfile(BabyProfile(
          id: 'emma',
          name: 'Emma',
          birthDate: DateTime(2026, 7, 1),
          isActive: true,
        ));

        final deleted = await repository.deleteProfile('emma');
        expect(deleted, isTrue);

        expect(await repository.getAllProfiles(), isEmpty);
        expect(await repository.getActiveProfile(), isNull);
      });

      test(
          'a fresh reader after the commit sees the repaired flag (kill-in-the-gap closed)',
          () async {
        await repository.insertProfile(BabyProfile(
          id: 'emma',
          name: 'Emma',
          birthDate: DateTime(2026, 7, 1),
          isActive: true,
        ));
        await repository.insertProfile(BabyProfile(
          id: 'zoe',
          name: 'Zoé',
          birthDate: DateTime(2026, 3, 15),
          isActive: false,
        ));

        await repository.deleteProfile('emma');

        // A new repository on the same database stands in for a process
        // restart: the old gap let it land on profiles with no active row.
        final restarted = BabyProfileRepositoryImpl(database: database);
        final active = await restarted.getActiveProfile();
        expect(active, isNotNull);
        expect(active!.id, equals('zoe'));
      });
    });

    group('setActiveProfile', () {
      test('activates a profile and deactivates others', () async {
        await repository
            .insertProfile(babyProfileUpdated(baby1, isActive: false));
        await repository
            .insertProfile(babyProfileUpdated(baby2, isActive: true));

        // Emma is active, switch to `Léo`.
        await repository.setActiveProfile('baby-001');

        final leo = await repository.getActiveProfile();
        expect(leo!.id, equals('baby-001'));
        expect(leo.name, equals('Léo'));
      });

      test('activates profile when no active one exists', () async {
        await repository
            .insertProfile(babyProfileUpdated(baby1, isActive: false));
        await repository
            .insertProfile(babyProfileUpdated(baby2, isActive: false));

        await repository.setActiveProfile('baby-002');

        final all = await repository.getAllProfiles();
        final emma = all.firstWhere((p) => p.id == 'baby-002');
        expect(emma.isActive, isTrue);
      });

      test('switching active to same profile is idempotent', () async {
        await repository
            .insertProfile(babyProfileUpdated(baby1, isActive: true));

        // Call setActive twice on the same ID.
        await repository.setActiveProfile('baby-001');
        await repository.setActiveProfile('baby-001');

        final active = await repository.getActiveProfile();
        expect(active!.id, equals('baby-001'));
      });

      test('activating non-existent profile is silent no-op', () async {
        // drift update on a missing row silently succeeds, so the implementation
        // does not throw — it just leaves nothing active.
        await repository.setActiveProfile('ghost-id');

        final all = await repository.getAllProfiles();
        expect(all, isEmpty);
      });
    });
  });
}
