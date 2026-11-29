import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'phase_a_columns.dart';

/// Empty [GeneratedDatabase] shell: raw SQL code written to a file, without any...
/// Table defined by the drift framework. It has the same structure as `migration_v10_to_v11_test.dart`.
class _RawSqlDatabase extends GeneratedDatabase {
  _RawSqlDatabase(super.e);

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  int get schemaVersion => 10;
}

/// Structure of a table, reduced to the elements that must be consistent between two databases:
/// columns (name, type, NOT NULL, primary key) and indexes.
typedef _TableStructure = ({
  List<String> columns,
  List<String> indexes,
});

/// Whether fresh or frozen, the base must have **the same structure**.
///
/// Why this file exists: This repository has already delivered two versions that are identical.
/// type — `reminder_settings` declared but never created by `onUpgrade`.
/// (corrected in version 8), and the v11 indexes that were created during the migration but are missing from...
/// `onCreate`, which are therefore unavailable on a fresh installation. No tests were performed.
/// The migration process can only view the second [database]; it only compares a migrated database to itself.
/// the same. The only test that detects this is one that compares a new base to a...
/// The base is built upon this file.
///
/// The comparison focuses on the actual structure, not the SQL text itself.
/// `BOOLEAN DEFAULT 1 NOT NULL` and `BOOLEAN NOT NULL DEFAULT 1` are the same.
/// table, and pasting it in a "drift" format would make the test unreliable without it.
/// rendre plus vrai.
/// Tables that v11 creates or rebuilds – the scope within which `onCreate` and...
/// The `onUpgrade` function should produce the same result.
///
/// `baby_profiles` et `tracking_events` en sont volontairement absentes : v11
/// Do not modify them, and comparing them would reveal discrepancies in their formatting.
/// `drift` (`INTEGER`) and `seed` (`TIMESTAMP`) values that existed before this release, which...
/// noieraient le signal.
const List<String> _v11Tables = [
  'custom_reminders',
  'measurements',
  'reminder_completions',
  'reminder_dismissals',
  'reminder_settings',
];

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mamadera_schema_parity');
    // Two datasets within the same test, but located in **two separate files**:
    // The drift warning applies to two bases running on the same executor, which...
    // This is not the case. Without this flag, each test buries its result under...
    // a ten-line stack trace.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  /// Index of a table: name + columns, sorted (the order of creation is not relevant).
  /// meaning, and the content itself has one).
  Future<List<String>> indexesOf(GeneratedDatabase db, String table) async {
    final rows = await db.customSelect('PRAGMA index_list("$table")').get();
    final indexes = <String>[];
    for (final row in rows) {
      final indexName = row.read<String>('name');
      final columns =
          await db.customSelect('PRAGMA index_info("$indexName")').get();
      indexes.add(
        '$indexName('
        '${columns.map((c) => c.data['name'] ?? '?').join(',')}'
        ')',
      );
    }
    return indexes..sort();
  }

  /// Effective structure for all tables within an open database.
  Future<Map<String, _TableStructure>> structureOf(GeneratedDatabase db) async {
    final names = (await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' "
              'AND name NOT LIKE \'sqlite_%\' ORDER BY name',
            )
            .get())
        .map((row) => row.read<String>('name'))
        .toList();

    final result = <String, _TableStructure>{};
    for (final table in names) {
      final columns =
          await db.customSelect('PRAGMA table_info("$table")').get();
      result[table] = (
        columns: columns
            .map((c) => [
                  c.read<String>('name'),
                  _affinityOf(c.read<String>('type')),
                  c.read<int>('notnull') == 1 ? 'NOT NULL' : 'NULL',
                  c.read<int>('pk') > 0 ? 'PK${c.read<int>('pk')}' : '',
                  _normaliseDefault(c.data['dflt_value']),
                ].join('|'))
            .toList(),
        indexes: await indexesOf(db, table),
      );
    }
    return result;
  }

  /// Index of a table: name + columns, sorted (the order of creation is not relevant).
  /// meaning, and the content itself has one).

  Future<AppDatabase> freshDatabase() async {
    final file = File('${tempDir.path}/fresh.db');
    final db = AppDatabase(LazyDatabase(() => NativeDatabase(file)));
    await db.customSelect('SELECT 1').get(); // triggers onCreate.
    return db;
  }

  /// Physical base v10 (the schema as described by `schema.sql` in version 10),
  /// Available through real-time migration up to version 11.
  Future<AppDatabase> migratedDatabase() async {
    final file = File('${tempDir.path}/migrated.db');
    final raw = _RawSqlDatabase(NativeDatabase(file));
    await raw.customStatement('''
      CREATE TABLE baby_profiles (
        id          TEXT PRIMARY KEY NOT NULL,
        name        TEXT               NOT NULL,
        birth_date  INTEGER            NOT NULL,
        is_active   BOOLEAN DEFAULT 1 NOT NULL
      )''');
    await raw.customStatement('''
      CREATE TABLE tracking_events (
        id          INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        type        TEXT                              NOT NULL,
        timestamp   TIMESTAMP                         NOT NULL,
        duration    REAL,
        subtype     TEXT,
        notes       TEXT,
        waste_type  TEXT,
        color       TEXT,
        texture     TEXT,
        baby_id     TEXT,
        quantity    REAL
      )''');
    await raw.customStatement('''
      CREATE TABLE reminder_dismissals (
        item_id     TEXT PRIMARY KEY NOT NULL,
        dismissed_at TIMESTAMP            NOT NULL
      )''');
    await raw.customStatement('''
      CREATE TABLE reminder_settings (
        item_id TEXT PRIMARY KEY NOT NULL,
        enabled BOOLEAN NOT NULL
      )''');
    await raw.customStatement('''
      CREATE TABLE custom_reminders (
        id            INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        label         TEXT                              NOT NULL,
        subtype_value TEXT                              NOT NULL,
        frequency     TEXT                              NOT NULL,
        interval_days INTEGER
      )''');
    await raw.close();

    final db = AppDatabase(LazyDatabase(() => NativeDatabase(file)));
    await db.customSelect('SELECT 1').get(); // triggers the onUpgrade event.
    return db;
  }

  test('a fresh install and a v10-upgraded database have the same tables',
      () async {
    final fresh = await freshDatabase();
    final migrated = await migratedDatabase();
    addTearDown(fresh.close);
    addTearDown(migrated.close);

    final freshSchema = await structureOf(fresh);
    final migratedSchema = await structureOf(migrated);

    expect(freshSchema.keys.toList()..sort(),
        equals(migratedSchema.keys.toList()..sort()));
  });

  test(
      'every table has the same columns, nullability, keys and defaults '
      'whether fresh or migrated', () async {
    final fresh = await freshDatabase();
    final migrated = await migratedDatabase();
    addTearDown(fresh.close);
    addTearDown(migrated.close);

    final freshSchema = await structureOf(fresh);
    final migratedSchema = await structureOf(migrated);

    for (final table in _v11Tables) {
      expect(
        _identityOf(freshSchema[table]!.columns),
        equals(_identityOf(migratedSchema[table]!.columns)),
        reason: 'colonnes différentes pour `$table` entre neuf et migré',
      );
      _expectDefaultsTolerable(table,
          fresh: freshSchema[table]!.columns,
          migrated: migratedSchema[table]!.columns);
    }
  });

  /// v15: the Phase A columns and their UNIQUE indexes, on **all** seven tables
  /// and on **both** paths.
  ///
  /// The `_v11Tables` loop above deliberately skips `baby_profiles` and
  /// `tracking_events` (a pre-existing `TIMESTAMP`/`INTEGER` naming difference
  /// would drown the signal there), but the v15 columns are new on every table,
  /// so they can be compared without that noise — and D13 makes them the exact
  /// thing the v11 incident was about: an index that only migrated databases
  /// have is invisible until it is a full table scan on someone's phone.
  test(
      'the v15 Phase A columns and their UNIQUE indexes exist on both paths — '
      'D13', () async {
    final fresh = await freshDatabase();
    final migrated = await migratedDatabase();
    addTearDown(fresh.close);
    addTearDown(migrated.close);

    final freshSchema = await structureOf(fresh);
    final migratedSchema = await structureOf(migrated);

    for (final entry in phaseAColumnsByTable.entries) {
      final table = entry.key;
      for (final column in entry.value) {
        for (final side in {'fresh', 'migrated'}) {
          final columns =
              (side == 'fresh' ? freshSchema : migratedSchema)[table]!.columns;
          expect(
            columns.map(_columnOf),
            contains(column),
            reason: '$table.$column missing on the $side path — a table '
                'created by an earlier onUpgrade step is built from the '
                'current definition, an ALTERed one is not',
          );
        }
      }
      _expectDefaultsTolerable(table,
          fresh: freshSchema[table]!.columns,
          migrated: migratedSchema[table]!.columns);
    }

    for (final side in {'fresh', 'migrated'}) {
      final all = <String>{
        for (final structure
            in (side == 'fresh' ? freshSchema : migratedSchema).values)
          ...structure.indexes,
      };
      for (final index in phaseAUuidIndexes) {
        expect(
          all.any((i) => i.startsWith('$index(')),
          isTrue,
          reason: '$index missing on the $side path (the v11 gap, D13)',
        );
      }
    }
  });

  test(
      'every index exists on a fresh install too — the v11 gap that only '
      'showed on new phones', () async {
    final fresh = await freshDatabase();
    final migrated = await migratedDatabase();
    addTearDown(fresh.close);
    addTearDown(migrated.close);

    final freshSchema = await structureOf(fresh);
    final migratedSchema = await structureOf(migrated);

    for (final table in _v11Tables) {
      expect(
        freshSchema[table]!.indexes,
        equals(migratedSchema[table]!.indexes),
        reason: 'index différents pour `$table` entre neuf et migré',
      );
    }

    // Explicit check for the corrected defect: both v11 indexes must be...
    // On both sides, not just documented in the schema.sql file.
    for (final indexes in [
      freshSchema['measurements']!.indexes,
      migratedSchema['measurements']!.indexes,
    ]) {
      expect(
        indexes,
        contains(startsWith('idx_measurements_baby_kind_recorded')),
        reason: 'index des mesures manquant',
      );
    }
    for (final indexes in [
      freshSchema['reminder_completions']!.indexes,
      migratedSchema['reminder_completions']!.indexes,
    ]) {
      expect(
        indexes,
        contains(startsWith('idx_reminder_completions_baby_item')),
        reason: 'index des achèvements manuels manquant',
      );
    }
  });
}

/// One `PRAGMA table_info` row, encoded as `name|type|nullability|pk|default`.
String _columnOf(String encoded) => encoded.split('|').first;

/// The same row without its `dflt_value` field — the part of a column that is
/// structure, not migration scaffolding.
String _identityOfOne(String encoded) =>
    encoded.substring(0, encoded.lastIndexOf('|'));

List<String> _identityOf(List<String> columns) =>
    columns.map(_identityOfOne).toList();

/// The normalised `dflt_value` of one encoded column row.
String _defaultOf(String encoded) =>
    encoded.substring(encoded.lastIndexOf('|') + 1);

/// A fresh install must carry **no** default on a scaffolding column, and a
/// migrated file may carry only the documented one.
///
/// This is **D18**, and the direction is the whole point.
///
/// `ALTER TABLE … ADD COLUMN … NOT NULL DEFAULT <sentinel>` writes that default
/// into `sqlite_schema` permanently — SQLite has no way to remove it short of
/// rebuilding the table, and a table rebuild is the irreversible B31-class move
/// this release rules out. So a migrated file reports `updated_at` with
/// `dflt_value 0` forever while a fresh install reports none, and comparing the
/// encoded column strings literally is not possible. Ignoring the difference
/// everywhere would be worse than the bug it hides.
///
/// What is guaranteed instead, and asserted here:
///
/// * the **fresh** side has no default on any column of [scaffoldingDefaults] —
///   D12's poison-value guard: with no Dart default, `Companion.insert` cannot
///   compile unless it names the column, so no application write path can produce
///   the sentinel; and
/// * every **migrated** difference is a value named in [scaffoldingDefaults],
///   never one a later write could inherit silently as real data.
///
/// That the sentinel reaches no *row* is not this test's job: the migration
/// throws rather than report success if a backfilled row still carries it, and
/// `migration_v14_to_v15_test.dart` proves that guard fires.
void _expectDefaultsTolerable(
  String table, {
  required List<String> fresh,
  required List<String> migrated,
}) {
  final freshDefaults = {for (final c in fresh) _columnOf(c): _defaultOf(c)};
  final migratedDefaults = {
    for (final c in migrated) _columnOf(c): _defaultOf(c)
  };

  for (final entry in scaffoldingDefaults.entries) {
    final parts = entry.key.split('.');
    if (parts.first != table) continue;
    final column = parts.last;
    expect(freshDefaults[column] ?? '', '',
        reason: 'a fresh install must not carry a default on $table.$column '
            '(D12): an absent value has to be a compile error, never a '
            'sentinel a merge cannot read');
  }

  for (final entry in migratedDefaults.entries) {
    final fresh = freshDefaults[entry.key] ?? '';
    if (entry.value == fresh) continue;
    // The only difference this test accepts: the scaffolding default SQLite had
    // to write for that exact table and column.
    expect(entry.value, scaffoldingDefaults['$table.${entry.key}'] ?? fresh,
        reason: 'unexpected default on migrated $table.${entry.key}: only a '
            'documented ALTER scaffolding default may survive in the schema '
            '(D18)');
  }
}

/// SQLite storage affinity, not the declared name: `TIMESTAMP` (the name).
/// that these columns in the seed v10) and `INTEGER` (which is what drift.
/// declares) **are the same column** — SQLite stores an exact integer of the same...
/// The approach is the same in both cases, and that's the behavior we want to be consistent.
/// Comparing the names would cause the test to fail on a minor grammatical detail, which...
/// It's exactly the kind of alarm that makes people stop paying attention to alarms.
String _affinityOf(String declaredType) {
  final t = declaredType.toUpperCase();
  // In this context, "INT" and "NUMERIC" are treated as equivalent: the "drift" function writes an integer value.
  // `recorded_at`/`dismissed_at`, and a declared `TIMESTAMP` column inherited from another table.
  // It has a NUMERIC affinity and stores the same integer value. Only a TEXT string can be placed between them.
  // Having both would be a real flaw.
  if (t.contains('INT') || t == 'NUMERIC') return 'NUMBER';
  if (t.contains('CHAR') || t.contains('CLOB') || t.contains('TEXT')) {
    return 'TEXT';
  }
  if (t.contains('BLOB')) return 'BLOB';
  if (t.contains('REAL') || t.contains('FLOA') || t.contains('DOUB')) {
    return 'REAL';
  }
  return 'NUMBER';
}

/// Default normalization: `''` and `<absent>` are treated as the same thing – not.
/// By default, the default value for SQL is NULL, and it is the `NOT NULL` constraint that enforces this.
/// The constraint here is that quotation marks and syntax spaces are meaningless.
String _normaliseDefault(Object? raw) {
  if (raw == null) return '';
  return raw.toString().replaceAll(RegExp(r"[\s']"), '').toUpperCase();
}
