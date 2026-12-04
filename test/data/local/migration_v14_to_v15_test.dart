import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/uuid.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/data/local/db_constants.dart' as db_const;

import 'v14_fixture.dart';
import 'phase_a_columns.dart';
import 'user_version.dart';

/// Raw SQL shell used to write a **genuine v14 file** before the current code
/// opens it. Same trick as `migration_v13_to_v14_test.dart`: the file has to be
/// what a phone upgrading from v1.4.0 actually holds, not a v15 file renamed.

/// Migration v14 → v15 — Phase A row identity, write stamps and tombstones
/// (`PLAN-sync-phase-a.md` §3, `PLAN-v1.5.0.md` D12/D13).
///
/// What can go wrong here, all of it silent on a phone:
///
/// 1. a row the backfill misses. Without a uuid the other phone cannot recognise
///    it, imports it as new, and the baby's history **doubles**; without a stamp
///    it sits at `updated_at = 0`, which is older than everything, so the
///    parent's own newest edit loses a conflict nobody knew was happening;
/// 2. the UNIQUE uuid indexes existing on one path only (D13, the v11 incident);
/// 3. the migration *reporting success* anyway — which is why it throws instead
///    of logging, and why one test below poisons a row to prove the throw is
///    reachable and not a comment.
void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mamadera_migration_v15');
    dbFile = File('${tempDir.path}/mamadera_v14.db');
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

    await writeV14File(dbFile.path);
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  Future<AppDatabase> openMigrated() async {
    final db = AppDatabase(LazyDatabase(() => NativeDatabase(dbFile)));
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get(); // triggers onUpgrade
    return db;
  }

  Future<int> countWhere(
          AppDatabase db, String table, String column, Object value) =>
      db
          .customSelect(
            'SELECT COUNT(*) AS n FROM $table WHERE $column = ?',
            variables: [
              value is String
                  ? Variable.withString(value)
                  : Variable.withInt(value as int),
            ],
          )
          .getSingle()
          .then((row) => row.read<int>('n'));

  test('the v14 file this test migrates really is a v14 file', () async {
    final raw = V14RawDatabase(NativeDatabase(dbFile));
    expect(await userVersionOf(raw), 14);
    final columns = await raw
        .customSelect("SELECT name FROM pragma_table_info('tracking_events')")
        .get();
    expect(columns.map((r) => r.read<String>('name')), isNot(contains('uuid')),
        reason: 'a file that already carries uuid would make the v15 step skip '
            'its work and the whole file prove nothing');
    await raw.close();
  });

  test('no row is left on a sentinel value, on any table or column', () async {
    final db = await openMigrated();
    expect(await userVersionOf(db), db_const.currentSchemaVersion);

    for (final entry in phaseAColumnsByTable.entries) {
      for (final column in entry.value) {
        final sentinel = switch (column) {
          'uuid' => db_const.phaseAUuidSentinel,
          'updated_at' => db_const.phaseAStampSentinel,
          _ => null, // deleted_at is nullable and carries no sentinel
        };
        if (sentinel == null) continue;
        expect(await countWhere(db, entry.key, column, sentinel), 0,
            reason: '${entry.key}.$column still holds the ALTER default — the '
                'backfill missed rows there');
      }
    }
  });

  test(
      'every pre-existing row gained a v4 uuid, one shared stamp, no '
      'tombstone', () async {
    final db = await openMigrated();

    final stamps = <int>{};
    final uuids = <String>[];

    for (final table in [
      'tracking_events',
      'measurements',
      'custom_reminders'
    ]) {
      final rows = await db
          .customSelect('SELECT uuid, updated_at, deleted_at FROM $table')
          .get();
      expect(rows, isNotEmpty, reason: '$table had no row to backfill');
      for (final row in rows) {
        final uuid = row.read<String>('uuid');
        expect(isUuid(uuid), isTrue,
            reason: '$table.uuid is not a v4 uuid: $uuid');
        uuids.add(uuid);
        stamps.add(row.read<int>('updated_at'));
        expect(row.data['deleted_at'], isNull,
            reason: 'a backfilled row is not a deleted row (plan §3)');
      }
    }

    for (final table in ['reminder_completions']) {
      final rows = await db.customSelect('SELECT uuid FROM $table').get();
      for (final row in rows) {
        expect(isUuid(row.read<String>('uuid')), isTrue);
      }
    }

    for (final table in [
      'baby_profiles',
      'reminder_settings',
      'reminder_dismissals'
    ]) {
      final rows = await db.customSelect('SELECT updated_at FROM $table').get();
      for (final row in rows) {
        stamps.add(row.read<int>('updated_at'));
      }
    }

    expect(uuids.toSet(), hasLength(uuids.length),
        reason: 'two rows share a uuid — the UNIQUE index would have refused '
            'them, so the index is missing');
    expect(stamps, hasLength(1),
        reason: 'pre-Phase-A rows cannot be ordered against each other, so the '
            'migration stamps them with ONE instant and every clash resolves '
            'the same way (local wins, D3)');
    expect(stamps.single, greaterThan(db_const.phaseAStampSentinel));
  });

  test('the uuid UNIQUE indexes exist after the migration and are enforced',
      () async {
    final db = await openMigrated();

    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' ORDER BY name",
        )
        .get();
    final names = indexes.map((r) => r.read<String>('name')).toSet();
    for (final index in phaseAUuidIndexes) {
      expect(names, contains(index),
          reason: 'D13: an index created only in onUpgrade is invisible until '
              'it is a full scan; created only on the other path it is a hole');
    }

    final dupe = await db
        .customSelect('SELECT uuid FROM tracking_events LIMIT 1')
        .getSingle()
        .then((r) => r.read<String>('uuid'));

    Object? error;
    try {
      await db.customStatement(
        'INSERT INTO tracking_events (type, timestamp, baby_id, unit, uuid, '
        "updated_at) VALUES ('miam', 1700025200000, 'baby-AAA', 'ml', "
        "'$dupe', 1700025200000)",
      );
    } catch (e) {
      error = e;
    }
    expect('$error', contains('UNIQUE'),
        reason: 'a duplicate uuid must be refused, not silently merged — it is '
            'the only thing standing between a re-import and a doubled history');
  });

  test('profile_aliases exists on the migrated path and survives a mapping',
      () async {
    final db = await openMigrated();

    final info =
        await db.customSelect("PRAGMA table_info('profile_aliases')").get();
    expect(info.map((r) => r.read<String>('name')),
        ['source_id', 'local_id', 'mapped_at']);

    await db.customStatement(
      "INSERT INTO profile_aliases (source_id, local_id, mapped_at) "
      "VALUES ('file-side-uuid', 'baby-AAA', 1700028800000)",
    );
    final rows = await db.customSelect('SELECT * FROM profile_aliases').get();
    expect(rows, hasLength(1),
        reason: 'the mapping a parent chose has to outlive the merge that '
            'created it (plan §7)');
  });

  test('a second opening neither re-runs the step nor rewrites a row',
      () async {
    final first = await openMigrated();
    final before = await first
        .customSelect(
            'SELECT id, uuid, updated_at FROM tracking_events ORDER BY id')
        .get();
    await first.close();

    final second = AppDatabase(LazyDatabase(() => NativeDatabase(dbFile)));
    addTearDown(second.close);
    await second.customSelect('SELECT 1').get();

    final after = await second
        .customSelect(
            'SELECT id, uuid, updated_at FROM tracking_events ORDER BY id')
        .get();
    expect(
        after.map(
            (r) => '${r.data['id']}|${r.data['uuid']}|${r.data['updated_at']}'),
        equals(before.map((r) =>
            '${r.data['id']}|${r.data['uuid']}|${r.data['updated_at']}')),
        reason: 'a migration that runs twice re-stamps rows, and a re-stamped '
            'row wins every conflict against its own other-phone copy');
    expect(await userVersionOf(second), db_const.currentSchemaVersion);
  });

  test('the no-sentinel guard fires rather than reporting a clean migration',
      () async {
    final db = await openMigrated();

    // The migration leaves nothing to catch — so put the poison value back by
    // hand. This is the only way to see the assertion run at all, and an
    // assertion nobody has ever seen throw is a comment with a query attached.
    await db.customStatement(
      "UPDATE tracking_events SET uuid = '${db_const.phaseAUuidSentinel}' "
      'WHERE id = 2',
    );

    await expectLater(
      assertNoPhaseASentinel(db),
      throwsA(isA<StateError>()),
      reason:
          'a row without a uuid doubles the history on the first merge; the '
          'upgrade has to fail loudly on the device and reach a developer',
    );

    // And the stamp side of the same guard.
    await db.customStatement(
      "UPDATE tracking_events SET uuid = '2f2a1c6e-0d3e-4a1b-9c7d-8e5f1a2b3c4d' "
      'WHERE id = 2',
    );
    await db.customStatement(
      'UPDATE reminder_settings SET updated_at = '
      '${db_const.phaseAStampSentinel}',
    );
    await expectLater(assertNoPhaseASentinel(db), throwsA(isA<StateError>()));
  });

  test(
      'a v10 file upgraded all the way to v15 does not die on a duplicate '
      'column', () async {
    // The crash `_addColumnIfMissing` exists for: a device on v10 runs
    // `from < 11` → `createTable(measurements)` **from the current definition**,
    // which already carries `uuid`; the unguarded `from < 15` ALTER then died
    // with `duplicate column name: uuid`. That is not a test artifact, it is
    // every install older than the table.
    final fixtureDir =
        await Directory.systemTemp.createTemp('mamadera_migr_v10_to_v15');
    addTearDown(() => fixtureDir.delete(recursive: true));
    final fixture = File('test/data/local/fixtures/mamadera_v10.db');
    await File('${fixtureDir.path}/mamadera.db')
        .writeAsBytes(await fixture.readAsBytes());

    final db = AppDatabase(LazyDatabase(
        () => NativeDatabase(File('${fixtureDir.path}/mamadera.db'))));
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    expect(await userVersionOf(db), db_const.currentSchemaVersion);
    await assertNoPhaseASentinel(db);

    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' ORDER BY name",
        )
        .get();
    final names = indexes.map((r) => r.read<String>('name')).toSet();
    expect(names, containsAll(phaseAUuidIndexes),
        reason: 'the uuid indexes must exist whatever version the upgrade '
            'started from (D13)');
  });
}
