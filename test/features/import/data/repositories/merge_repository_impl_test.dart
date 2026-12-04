import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/encryption_service.dart';
import 'package:mamadera/data/local/app_db.dart' as db_app;
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/features/import/data/repositories/import_repository_impl.dart';
import 'package:mamadera/features/import/data/repositories/merge_repository_impl.dart';
import 'package:mamadera/features/import/domain/merge/local_rows.dart';
import 'package:mamadera/features/import/domain/merge/merge_plan.dart';
import 'package:mamadera/features/import/domain/repositories/import_repository.dart';

/// M7 — the merge transaction, checked end to end against an in-memory
/// database. The plan's own rules (LWW, tombstone travel, D10, D16, D17,
/// idempotency) are decided by [computeMerge] and covered in
/// `test/features/import/domain/merge/compute_merge_test.dart`; what a pure
/// function cannot prove is left here — that the transaction actually writes
/// what the plan says: the right rows, the right cells, re-encrypted,
/// re-keyed, aliased, healed, and all-or-nothing.
void main() {
  late AppDatabase dbB;
  late MergeRepositoryImpl repository;
  late ImportRepositoryImpl parser;
  final encryption = _FakeEncryption();

  setUp(() async {
    dbB = AppDatabase(LazyDatabase(NativeDatabase.memory));
    // Force table creation before any query.
    await dbB.select(dbB.reminderDismissals).get();
    repository = MergeRepositoryImpl(database: dbB, encryption: encryption);
    parser = ImportRepositoryImpl(database: dbB, encryption: encryption);
  });

  /// Parse through the REAL importer: the document is only as good as the
  /// strict gate says it is.
  Future<ParsedExport> parseDocument(Map<String, dynamic> document) =>
      parser.parseExport(jsonEncode(document));

  tearDown(() async {
    await dbB.close();
  });

  // ── prepareMapping ───────────────────────────────────────────────────

  group('prepareMapping', () {
    Future<ParsedExport> fileWithBaby(String id, String name, int birth) =>
        parseDocument(doc6(profiles: [profileRow(id, name, birth)]));

    test('an empty local database offers no merge (the restore path only)',
        () async {
      final data = await repository
          .prepareMapping(await fileWithBaby('f1', 'F', 1700000000000));
      expect(data.localNonEmpty, isFalse);
      expect(data.fileProfiles, hasLength(1));
      expect(data.localProfiles, isEmpty);
      expect(data.storedAliases, isEmpty);
    });

    test('local rows flip the gate, and the active flag is surfaced', () async {
      await seedProfile(dbB, 'l1', 'Lina', 1700000000500, isActive: true);
      final data = await repository
          .prepareMapping(await fileWithBaby('f1', 'F', 1700000000000));
      expect(data.localNonEmpty, isTrue);
      expect(data.localProfiles.single.isActive, isTrue);
      expect(data.localProfiles.single.birthDateEpochMs, 1700000000500);
    });

    test('a file id that is already a local id is preselected as the same baby',
        () async {
      await seedProfile(dbB, 'f1', 'F', 1700000000000);
      final data = await repository
          .prepareMapping(await fileWithBaby('f1', 'X', 1700000000999));
      expect(data.suggestedAliases, {'f1': 'f1'});
      expect(data.unmappedProfiles, isEmpty);
    });

    test(
        'an exact (name, birth date) twin is preselected; a different birth '
        'date is not', () async {
      await seedProfile(dbB, 'l1', 'Lina', 1700000000000);
      await seedProfile(dbB, 'l2', 'Lina', 1700000000200);
      final data = await repository
          .prepareMapping(await fileWithBaby('f1', 'Lina', 1700000000000));
      expect(data.suggestedAliases, {'f1': 'l1'});
      expect(data.unmappedProfiles, hasLength(1));

      final data2 = await repository
          .prepareMapping(await fileWithBaby('f2', 'Lina', 1700000000999));
      expect(data2.suggestedAliases, isEmpty,
          reason: 'a name match without a birth date match is not identity');
    });

    test('stored aliases win and are not re-asked', () async {
      await seedProfile(dbB, 'l1', 'Lina', 1700000000000);
      await dbB.into(dbB.profileAliases).insert(ProfileAliasesCompanion.insert(
          sourceId: 'f1', localId: 'l1', mappedAt: 1));
      final data = await repository
          .prepareMapping(await fileWithBaby('f1', 'F', 1700000000000));
      expect(data.storedAliases, {'f1': 'l1'});
      expect(data.unmappedProfiles, isEmpty);
    });
  });

  // ── merge: the union ─────────────────────────────────────────────────

  group('merge — the union', () {
    test('file rows join local rows; neither side is lost', () async {
      await seedEvent(dbB, 'b1', 1700000000000, type: 'dodo', babyId: 'lb');
      await seedProfile(dbB, 'lb', 'Local Baby', 1700000000000, isActive: true);
      final parsed = await parseDocument(doc6(
        profiles: [profileRow('fb', 'File Baby', 1700000000200)],
        events: [eventRow('a1', 1700000000200, type: 'miam', quantity: 10)],
      ));

      final outcome = await repository.merge(parsed, const {});

      final events = await dbB.getAllTrackingEvents();
      expect(events.map((e) => e.uuid), unorderedEquals(['b1', 'a1'].map(_u)));
      final profiles = await dbB.getAllBabyProfiles();
      expect(profiles.map((p) => p.id), unorderedEquals(['lb', 'fb']));
      // The profile counts under profilesImported; rowsInserted is the
      // uuid/composite tables (here: the one file event).
      expect(outcome.counters.rowsInserted, 1);
      expect(outcome.counters.profilesImported, 1);
      expect(outcome.legacyRows, isFalse);
    });

    test('a legacy (format 2) file imports with minted uuids and the D9 flag',
        () async {
      final parsed = await parseDocument(doc2(
        profiles: [
          <String, dynamic>{
            'id': 'fb',
            'name': 'File Baby',
            'birthDateEpochMs': 1690000000000,
            'birthDateUtc': '2023-07-22T04:26:40.000Z',
            'isActive': true,
          }
        ],
        events: [
          <String, dynamic>{
            'id': 1,
            'type': 'miam',
            'timestampEpochSeconds': 1700000000,
            'timestampUtc': '2023-11-14T22:13:20.000Z',
            'quantity': 100,
          }
        ],
      ));

      final outcome = await repository.merge(parsed, const {});

      expect(outcome.legacyRows, isTrue);
      final events = await dbB.getAllTrackingEvents();
      expect(events, hasLength(1));
      expect(events.single.uuid, isNotEmpty,
          reason: 'D9: the uuidless row takes a fresh identity at insert');
      // The merged-in baby is the only profile, so the self-heal makes it
      // active — a device never lands without an active baby (B31).
      final profiles = await dbB.getAllBabyProfiles();
      expect(profiles, hasLength(1));
      expect(profiles.single.isActive, isTrue);
    });
  });

  // ── merge: LWW and tombstone travel (D3, D4) ─────────────────────────

  group('merge — stamps', () {
    test('an older file row is a stale copy: the local row is untouched',
        () async {
      await seedEvent(dbB, 's1', 1700000000000, type: 'miam', quantity: 50);
      final parsed = await parseDocument(doc6(events: [
        eventRow('s1', 1699999999999,
            type: 'caca', quantity: 80), // older than local
      ]));

      final outcome = await repository.merge(parsed, const {});

      final row = (await dbB.getAllTrackingEvents()).single;
      expect(row.type, 'miam');
      expect(row.quantity, 50);
      expect(row.updatedAt, 1700000000000);
      // D3: only a tie with visible divergence is a conflict; a strictly
      // older file row is a stale duplicate.
      expect(
          outcome
              .counters.byTable[MergeTable.trackingEvents]!.skippedDuplicates,
          1);
      expect(outcome.counters.conflictsLocalWins, 0);
      expect(outcome.counters.rowsUpdated, 0);
    });

    test('a newer file row rewrites the whole local row with its own stamp',
        () async {
      await seedEvent(dbB, 's1', 1700000000000, type: 'miam', quantity: 50);
      final parsed = await parseDocument(doc6(events: [
        eventRow('s1', 1700000000200,
            type: 'caca', quantity: 80, notes: 'note du fichier'),
      ]));

      final outcome = await repository.merge(parsed, const {});

      final row = (await dbB.getAllTrackingEvents()).single;
      expect(row.type, 'caca');
      expect(row.quantity, 80);
      expect(row.updatedAt, 1700000000200,
          reason: 'the file stamp lands, not a fresh one (D15)');
      expect(row.notes, 'enc:note du fichier',
          reason: 're-encrypted with the local key — ciphertext at rest');
      expect(outcome.counters.rowsUpdated, 1);
    });

    test('a tie is a duplicate, not a conflict', () async {
      await seedEvent(dbB, 's1', 1700000000000, type: 'miam');
      final parsed =
          await parseDocument(doc6(events: [eventRow('s1', 1700000000000)]));

      final outcome = await repository.merge(parsed, const {});

      expect((await dbB.getAllTrackingEvents()).single.type, 'miam');
      expect(outcome.counters.conflictsLocalWins, 0);
      expect(outcome.counters.rowsUpdated, 0);
    });

    test('a newer file tombstone lands; an older one does not re-land',
        () async {
      await seedEvent(dbB, 's1', 1700000000000, type: 'miam');
      final parsed = await parseDocument(doc6(events: [
        eventRow('s1', 1700000000300, deletedAt: 1700000000300),
      ]));
      final outcome = await repository.merge(parsed, const {});
      expect(
          (await dbB.getAllTrackingEvents()).single.deletedAt, 1700000000300);
      expect(outcome.counters.deletionsApplied, 1);

      // The same row tombstoned earlier — older than the local tombstone:
      // the deletion is already local, nothing happens.
      final parsed2 = await parseDocument(doc6(
          events: [eventRow('s1', 1699999999950, deletedAt: 1699999999950)]));
      final outcome2 = await repository.merge(parsed2, const {});
      expect(outcome2.counters.deletionsApplied, 0);
      expect(outcome2.counters.rowsUpdated, 0);
      expect(
          (await dbB.getAllTrackingEvents()).single.deletedAt, 1700000000300);
    });

    test('a newer file row revives a local tombstone (the un-delete, D4)',
        () async {
      await seedEvent(dbB, 's1', 1700000000000,
          type: 'miam', deletedAt: 1700000000000);
      final parsed = await parseDocument(
          doc6(events: [eventRow('s1', 1700000000200, quantity: 77)]));

      final outcome = await repository.merge(parsed, const {});

      final row = (await dbB.getAllTrackingEvents()).single;
      expect(row.deletedAt, isNull);
      expect(row.quantity, 77);
      expect(outcome.counters.byTable.values.expand((c) => [c.restored]),
          contains(1));
    });

    test('both sides tombstoned: no write at all', () async {
      await seedEvent(dbB, 's1', 1700000000000,
          type: 'miam', deletedAt: 1700000000000);
      final parsed = await parseDocument(doc6(
          events: [eventRow('s1', 1700000000200, deletedAt: 1700000000200)]));

      final outcome = await repository.merge(parsed, const {});

      expect((await dbB.getAllTrackingEvents()).single.deletedAt, 1700000000000,
          reason: 'already deleted locally: the plan skips');
      expect(outcome.counters.rowsUpdated, 0);
      expect(outcome.counters.deletionsApplied, 0);
    });
  });

  // ── merge: babies, aliases, the active profile (D2, D10) ────────────

  group('merge — profiles', () {
    test('a mapped file baby is not inserted twice; the alias persists',
        () async {
      await seedProfile(dbB, 'l1', 'Lina', 1700000000000, isActive: true);
      final parsed = await parseDocument(doc6(
        profiles: [
          profileRow('f1', 'Lina', 1700000000000, updatedAt: 1700000000200)
        ],
        events: [eventRow('a1', 1700000000300, babyId: 'f1', quantity: 10)],
      ));

      final outcome = await repository.merge(parsed, const {'f1': 'l1'});

      final profiles = await dbB.getAllBabyProfiles();
      expect(profiles, hasLength(1),
          reason: 'D2: the mapping is a name for the same baby, not a copy');
      expect(profiles.single.id, 'l1');
      expect(profiles.single.updatedAt, 1700000000200,
          reason: 'the (name, birth date) LWW edit lands with the file stamp');
      expect((await dbB.getAllTrackingEvents()).single.babyId, 'l1',
          reason: 'rule 1: the event lands on the mapped local baby');
      final aliases = await dbB.select(dbB.profileAliases).get();
      expect(aliases.single.sourceId, 'f1');
      expect(aliases.single.localId, 'l1');
      expect(outcome.counters.profilesMapped, 1);
      expect(outcome.counters.profilesImported, 0);
    });

    test(
        'an unmapped file baby imports inactive and never steals the active '
        'flag (D10)', () async {
      await seedProfile(dbB, 'l1', 'Lina', 1700000000000, isActive: true);
      final parsed = await parseDocument(doc6(
        profiles: [
          <String, dynamic>{
            ...profileRow('f1', 'Fifi', 1700000000200),
            'isActive': true
          }
        ],
      ));

      await repository.merge(parsed, const {});

      final profiles = await dbB.getAllBabyProfiles();
      expect(profiles, hasLength(2));
      expect(profiles.firstWhere((p) => p.id == 'f1').isActive, isFalse);
      expect(profiles.firstWhere((p) => p.id == 'l1').isActive, isTrue);
    });

    test('a file profile whose id is a local id is the same baby, silently',
        () async {
      await seedProfile(dbB, 'f1', 'Lina', 1700000000000, isActive: true);
      final parsed = await parseDocument(doc6(profiles: [
        profileRow('f1', 'Lina', 1700000000000, updatedAt: 1700000000500)
      ]));

      final outcome = await repository.merge(parsed, const {});

      final profiles = await dbB.getAllBabyProfiles();
      expect(profiles, hasLength(1));
      expect(profiles.single.updatedAt, 1700000000500);
      expect(outcome.counters.profilesMapped, 1);
      expect(outcome.counters.profilesImported, 0);
    });

    test('a merge never leaves a device without an active baby (B31 heal)',
        () async {
      await seedProfile(dbB, 'l1', 'Lina', 1700000000000, isActive: false);
      final parsed = await parseDocument(
          doc6(profiles: [profileRow('f1', 'Fifi', 1700000000200)]));

      await repository.merge(parsed, const {});

      final active = (await dbB.getAllBabyProfiles()).where((p) => p.isActive);
      expect(active, hasLength(1),
          reason: 'the self-heal ran inside the transaction (rule 5)');
    });
  });

  // ── merge: satellites and the D17 re-key ─────────────────────────────

  group('merge — satellites', () {
    test('D17: a satellite of an existing reminder re-keys to its local id',
        () async {
      await _seedReminderWithId(dbB, 'r1', localId: 7);
      final parsed = await parseDocument(doc6(
        profiles: [profileRow('filler', 'Filler', 1700000000050)],
        reminders: [reminderRow('r1', 4, updatedAt: 1700000000000)],
        settings: [
          settingRow('', 'custom_4', enabled: true, updatedAt: 1700000000300)
        ],
      ));

      await repository.merge(parsed, const {});

      final settings = await dbB.getAllReminderSettings();
      expect(settings.map((s) => s.itemId), contains('custom_7'),
          reason: 'the file key custom_4 resolves to the local id 7');
      expect(settings.map((s) => s.itemId), isNot(contains('custom_4')));
    });

    test(
        'D17: a satellite of a file-only reminder re-keys to the id the '
        'insert just wrote', () async {
      final parsed = await parseDocument(doc6(
        reminders: [reminderRow('r1', 4, updatedAt: 1700000000000)],
        settings: [
          settingRow('', 'custom_4', enabled: true, updatedAt: 1700000000300)
        ],
        completions: [completionRow('', 'custom_4', 1700000000)],
      ));

      final outcome = await repository.merge(parsed, const {});

      final localId = (await dbB.getAllCustomReminders()).single.id;
      expect((await dbB.getAllReminderSettings()).single.itemId,
          'custom_$localId');
      expect((await dbB.getAllReminderCompletions()).single.itemId,
          'custom_$localId');
      expect(outcome.counters.skippedSatellites, 0);
    });

    test('D16: a satellite whose reminder is nowhere is skipped, not orphaned',
        () async {
      final parsed = await parseDocument(doc6(
        profiles: [profileRow('filler', 'Filler', 1700000000050)],
        settings: [
          settingRow('', 'custom_99', enabled: true, updatedAt: 1700000000300)
        ],
      ));

      final outcome = await repository.merge(parsed, const {});

      expect(await dbB.getAllReminderSettings(), isEmpty);
      expect(outcome.counters.skippedSatellites, 1);
    });

    test(
        'preset satellites travel on their own key; a malformed custom key '
        'is skipped', () async {
      final parsed = await parseDocument(doc6(
        profiles: [profileRow('filler', 'Filler', 1700000000050)],
        settings: [
          settingRow('', 'vitamine_d',
              enabled: false, updatedAt: 1700000000300),
          settingRow('', 'custom_notanumber',
              enabled: true, updatedAt: 1700000000301),
        ],
      ));

      final outcome = await repository.merge(parsed, const {});

      final settings = await dbB.getAllReminderSettings();
      expect(settings.map((s) => s.itemId), contains('vitamine_d'));
      expect(
          settings.map((s) => s.itemId), isNot(contains('custom_notanumber')));
      expect(outcome.counters.skippedSatellites, 1);
    });

    test('a file setting beats an older local one and the file stamp lands',
        () async {
      await _seedSetting(dbB, '', 'vitamine_d',
          enabled: true, updatedAt: 1700000000000);
      final parsed = await parseDocument(doc6(
        profiles: [profileRow('filler', 'Filler', 1700000000050)],
        settings: [
          settingRow('', 'vitamine_d', enabled: false, updatedAt: 1700000000300)
        ],
      ));

      await repository.merge(parsed, const {});

      final row = (await dbB.getAllReminderSettings()).single;
      expect(row.enabled, isFalse);
      expect(row.updatedAt, 1700000000300);
    });

    test('the journal is append-only: a file entry is not duplicated',
        () async {
      await _seedCompletion(dbB, 'c1', '', 'vitamine_d', 1700000000);
      await _seedCompletion(dbB, 'c2', '', 'vitamine_d', 1700000600);
      final parsed = await parseDocument(doc6(
        completions: [
          // Same uuid as local c1 → duplicate.
          {...completionRow('', 'vitamine_d', 1700000000), 'uuid': _u('c1')},
          // No uuid: its (baby, item, time) key matches local c2 → duplicate.
          completionRow('', 'vitamine_d', 1700000600),
          // A genuinely new entry.
          completionRow('', 'vitamine_d', 1700000900),
        ],
      ));

      final outcome = await repository.merge(parsed, const {});

      expect(await dbB.getAllReminderCompletions(), hasLength(3));
      expect(
          outcome.counters.byTable.values.expand((c) => [c.skippedDuplicates]),
          contains(2));
    });
  });

  // ── merge: what does NOT move ────────────────────────────────────────

  group('merge — boundaries', () {
    test('the app_settings section is parsed and dropped (D5)', () async {
      await dbB.into(dbB.appSettings).insert(AppSettingsCompanion.insert(
            key: 'notification_time_of_day',
            value: '20:00',
          ));
      final parsed = await parseDocument(doc6(
        // A restorable row so the document is not `emptyFile`: the gate
        // counts profiles, events, measurements and completions.
        profiles: [profileRow('filler', 'Filler', 1700000000050)],
        appSettings: [
          <String, dynamic>{
            'key': 'notification_time_of_day',
            'value': '07:00',
          }
        ],
      ));

      await repository.merge(parsed, const {});

      final rows = await dbB.getAllAppSettings();
      expect(rows, hasLength(1));
      expect(rows.single.value, '20:00',
          reason: 'device-local preference: the file never overwrites it');
    });
  });

  // ── merge: idempotency (§8) ──────────────────────────────────────────

  group('merge — idempotency', () {
    test('a second merge of the same file writes nothing', () async {
      await seedProfile(dbB, 'l1', 'Lina', 1700000000000, isActive: true);
      final parsed = await parseDocument(doc6(
        profiles: [profileRow('f1', 'Fifi', 1700000000200)],
        events: [eventRow('a1', 1700000000300, babyId: 'f1', quantity: 10)],
        reminders: [reminderRow('r1', 4, updatedAt: 1700000000000)],
        settings: [
          settingRow('', 'custom_4', enabled: true, updatedAt: 1700000000300)
        ],
      ));

      final first = await repository.merge(parsed, const {});
      expect(
          first.counters.rowsInserted + first.counters.rowsUpdated, isNonZero);

      final before = await _everything(dbB);
      final second = await repository.merge(parsed, const {});

      expect(await _everything(dbB), before);
      expect(second.counters.rowsInserted, 0);
      expect(second.counters.rowsUpdated, 0);
      expect(second.counters.deletionsApplied, 0);
      // profilesMapped is a decision, not a write: the file id is a local id,
      // so the mapping is re-stated — with nothing to do.
      expect(second.counters.profilesImported, 0);
      expect(second.counters.skippedSatellites, 0);
      // No writes, no conflicts: the ties are invisible (same content, same
      // stamp) and land as duplicates — the idempotency signal, not a change.
      expect(
          second.counters.byTable.values
              .expand((t) => [t.conflictsFileWins, t.conflictsLocalWins]),
          everyElement(0));
      expect(
          second.counters.byTable.values
              .fold<int>(0, (sum, t) => sum + t.skippedDuplicates),
          isPositive,
          reason: 'every file row ties its local twin and is skipped');
    });
  });

  // ── merge: atomicity ─────────────────────────────────────────────────

  group('merge — atomicity', () {
    test('a mid-write failure rolls the whole merge back', () async {
      await seedProfile(dbB, 'l1', 'Lina', 1700000000000, isActive: true);
      final parsed = await parseDocument(
          doc6(profiles: [profileRow('f1', 'Fifi', 1700000000200)]));

      final snapshot = await _everything(dbB);
      await expectLater(
        () => _FailingMergeRepository(database: dbB, encryption: encryption)
            .merge(parsed, const {}),
        throwsStateError,
      );
      expect(await _everything(dbB), snapshot,
          reason: 'the probe write inside the transaction rolled back');
    });
  });
}

// ── Test doubles ───────────────────────────────────────────────────────────

/// The real repository whose transaction body faults after one real write:
/// the rollback under test is drift's, around our [applyPlan] seam.
class _FailingMergeRepository extends MergeRepositoryImpl {
  _FailingMergeRepository({required super.database, required super.encryption});

  @override
  Future<void> applyPlan(MergePlan plan, Map<String, String> aliases) async {
    await database.into(database.babyProfiles).insert(
          db_app.BabyProfilesCompanion.insert(
            id: 'rollback-probe',
            name: 'Probe',
            birthDate: 1,
            isActive: const Value(false),
            updatedAt: 1,
          ),
        );
    throw StateError('simulated crash mid-transaction');
  }
}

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

// ── Seeding helpers ────────────────────────────────────────────────────────

Future<void> seedProfile(
  AppDatabase db,
  String id,
  String name,
  int birthDateEpochMs, {
  bool isActive = false,
  int updatedAt = 1700000000000,
}) async {
  // Profile identity is the id itself (no uuid column, D2): the plan and the
  // alias table work on ids.
  await db.into(db.babyProfiles).insert(BabyProfilesCompanion.insert(
        id: id,
        name: name,
        birthDate: birthDateEpochMs,
        isActive: Value(isActive),
        updatedAt: updatedAt,
      ));
}

Future<void> seedEvent(
  AppDatabase db,
  String uuidTag,
  int updatedAt, {
  String type = 'miam',
  double? quantity,
  String? babyId,
  int? deletedAt,
}) async {
  await db.into(db.trackingEvents).insert(TrackingEventsCompanion.insert(
        uuid: _u(uuidTag),
        updatedAt: updatedAt,
        type: type,
        unit: 'ml',
        timestamp: DateTime.utc(2023, 11, 14, 22, 13, 20),
        quantity: Value(quantity),
        babyId: Value(babyId),
        deletedAt: Value(deletedAt),
      ));
}

Future<void> _seedReminderWithId(
  AppDatabase db,
  String uuidTag, {
  required int localId,
}) async {
  await db.into(db.customReminders).insert(CustomRemindersCompanion.insert(
        uuid: _u(uuidTag),
        updatedAt: 1700000000000,
        label: 'Local reminder',
        frequency: 'daily',
      ));
  final row = (await db.getAllCustomReminders())
      .firstWhere((r) => r.uuid == _u(uuidTag));
  if (row.id != localId) {
    await (db.update(db.customReminders)..where((t) => t.id.equals(row.id)))
        .write(CustomRemindersCompanion(id: Value(localId)));
  }
}

Future<void> _seedSetting(
  AppDatabase db,
  String babyId,
  String itemId, {
  required bool enabled,
  required int updatedAt,
}) async {
  await db.into(db.reminderSettings).insert(ReminderSettingsCompanion.insert(
        babyId: Value(babyId),
        itemId: itemId,
        enabled: enabled,
        updatedAt: updatedAt,
      ));
}

Future<void> _seedCompletion(
  AppDatabase db,
  String uuidTag,
  String babyId,
  String itemId,
  int completedAtEpochSeconds,
) async {
  await db.into(db.reminderCompletions).insert(
        ReminderCompletionsCompanion.insert(
          uuid: _u(uuidTag),
          babyId: Value(babyId),
          itemId: itemId,
          completedAt: DateTime.fromMillisecondsSinceEpoch(
                  completedAtEpochSeconds * 1000)
              .toUtc(),
        ),
      );
}

// ── Document builders ──────────────────────────────────────────────────────

/// A deterministic, well-formed UUID per tag: the format-6 gate is strict
/// (`uuid.dart`), and tests read better with 's1' than with 32 hex digits.
final Map<String, String> _uuids = {};

int _uuidSeq = 0;

String _u(String tag) => _uuids.putIfAbsent(tag, () {
      _uuidSeq = (_uuidSeq + 0x9e3779b9) & 0x7fffffff;
      final h = _uuidSeq.toRadixString(16).padLeft(12, '0');
      return 'a1b2c3d4-7e6f-4a5b-8c0d-$h';
    });

/// A format-6 document: the uuid and stamp fields are present throughout.
Map<String, dynamic> doc6({
  List<Map<String, dynamic>> profiles = const [],
  List<Map<String, dynamic>> events = const [],
  List<Map<String, dynamic>> reminders = const [],
  List<Map<String, dynamic>> settings = const [],
  List<Map<String, dynamic>> dismissals = const [],
  List<Map<String, dynamic>> measurements = const [],
  List<Map<String, dynamic>> completions = const [],
  List<Map<String, dynamic>> appSettings = const [],
}) =>
    <String, dynamic>{
      'exportFormatVersion': 6,
      'generator': 'mamadera',
      'appVersion': '1.5.0',
      'databaseSchemaVersion': 15,
      'exportedAt': '2023-11-14T22:13:20.000Z',
      'counts': <String, dynamic>{
        'babyProfiles': profiles.length,
        'trackingEvents': events.length,
        'customReminders': reminders.length,
        'reminderSettings': settings.length,
        'reminderDismissals': dismissals.length,
        'measurements': measurements.length,
        'reminderCompletions': completions.length,
        'appSettings': appSettings.length,
      },
      'babyProfiles': profiles,
      'trackingEvents': events,
      'customReminders': reminders,
      'reminderSettings': settings,
      'reminderDismissals': dismissals,
      'measurements': measurements,
      'reminderCompletions': completions,
      'appSettings': appSettings,
    };

/// A format-2 document: no uuid, no stamp — the legacy shape.
Map<String, dynamic> doc2({
  List<Map<String, dynamic>> profiles = const [],
  List<Map<String, dynamic>> events = const [],
}) =>
    <String, dynamic>{
      'exportFormatVersion': 2,
      'generator': 'mamadera',
      'appVersion': '1.2.0',
      'databaseSchemaVersion': 10,
      'exportedAt': '2023-11-14T22:13:20.000Z',
      'counts': <String, dynamic>{
        'babyProfiles': profiles.length,
        'trackingEvents': events.length,
        'customReminders': 0,
        'reminderSettings': 0,
        'reminderDismissals': 0,
        'measurements': 0,
        'reminderCompletions': 0,
        'appSettings': 0,
      },
      'babyProfiles': profiles,
      'trackingEvents': events,
      'customReminders': <dynamic>[],
      'reminderSettings': <dynamic>[],
      'reminderDismissals': <dynamic>[],
      'measurements': <dynamic>[],
      'reminderCompletions': <dynamic>[],
      'appSettings': <dynamic>[],
    };

Map<String, dynamic> profileRow(
  String id,
  String name,
  int birthDateEpochMs, {
  String? uuid,
  int updatedAt = 1700000000000,
}) =>
    <String, dynamic>{
      'id': id,
      'name': name,
      'birthDateEpochMs': birthDateEpochMs,
      'birthDateUtc': '2023-07-22T04:26:40.000Z',
      'isActive': false,
      'uuid': _u(uuid ?? 'u-$id'),
      'updatedAtEpochMillis': updatedAt,
    };

int _eventSeq = 0;

Map<String, dynamic> eventRow(
  String uuid,
  int updatedAt, {
  String type = 'miam',
  num? quantity,
  String? babyId,
  String? notes,
  int? deletedAt,
}) {
  _eventSeq += 1;
  return <String, dynamic>{
    'id': _eventSeq,
    'type': type,
    'timestampEpochSeconds': 1700000000,
    'timestampUtc': '2023-11-14T22:13:20.000Z',
    if (quantity != null) 'quantity': quantity,
    if (babyId != null) 'babyId': babyId,
    if (notes != null) 'notes': notes,
    'uuid': _u(uuid),
    'updatedAtEpochMillis': updatedAt,
    if (deletedAt != null) 'deletedAtEpochMillis': deletedAt,
  };
}

Map<String, dynamic> reminderRow(String uuid, int fileId,
        {int updatedAt = 1700000000000}) =>
    <String, dynamic>{
      'id': fileId,
      'label': 'File reminder',
      'frequency': 'daily',
      'uuid': _u(uuid),
      'updatedAtEpochMillis': updatedAt,
    };

Map<String, dynamic> settingRow(String babyId, String itemId,
        {required bool enabled, int updatedAt = 1700000000000}) =>
    <String, dynamic>{
      'babyId': babyId,
      'itemId': itemId,
      'enabled': enabled,
      'updatedAtEpochMillis': updatedAt,
    };

Map<String, dynamic> completionRow(
        String babyId, String itemId, int completedAtEpochSeconds) =>
    <String, dynamic>{
      'babyId': babyId,
      'itemId': itemId,
      'completedAtEpochSeconds': completedAtEpochSeconds,
      'completedAtUtc': '2023-11-14T22:13:20.000Z',
    };

/// A comparable snapshot of every mergeable table.
Future<Map<String, List<String>>> _everything(AppDatabase db) async {
  return <String, List<String>>{
    'profiles': [
      for (final r in await db.getAllBabyProfiles())
        '${r.id}|${r.name}|${r.updatedAt}|${r.isActive}'
    ],
    'events': [
      for (final r in await db.getAllTrackingEvents())
        '${r.uuid}|${r.type}|${r.quantity}|${r.deletedAt}|${r.updatedAt}'
    ],
    'reminders': [
      for (final r in await db.getAllCustomReminders())
        '${r.id}|${r.uuid}|${r.updatedAt}'
    ],
    'settings': [
      for (final r in await db.getAllReminderSettings())
        '${r.babyId}|${r.itemId}|${r.enabled}|${r.updatedAt}'
    ],
    'dismissals': [
      for (final r in await db.getAllReminderDismissals())
        '${r.babyId}|${r.itemId}|${r.updatedAt}'
    ],
    'measurements': [
      for (final r in await db.getAllMeasurements()) '${r.uuid}|${r.updatedAt}'
    ],
    'completions': [
      for (final r in await db.getAllReminderCompletions())
        '${r.uuid}|${r.babyId}|${r.itemId}|${r.completedAt}'
    ],
    'aliases': [
      for (final r in await db.select(db.profileAliases).get())
        '${r.sourceId}|${r.localId}'
    ],
  };
}
