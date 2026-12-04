import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/encryption_service.dart';
import 'package:mamadera/core/services/uuid.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/data/local/db_constants.dart' as db_const;
import 'package:mamadera/data/local/row_stamp.dart';
import 'package:mamadera/features/export/data/repositories/export_repository_impl.dart';
import 'package:mamadera/features/import/data/repositories/import_repository_impl.dart';
import 'package:mamadera/features/import/domain/repositories/import_repository.dart';
import 'package:mamadera/shared/domain/entities/quantity_unit.dart';

/// Deterministic fake: `enc:<texte>` → `<texte>`, same as the export tests, so a
/// round trip proves the two features agree rather than that AES works.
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

AppDatabase _openDatabase() {
  final database = AppDatabase(LazyDatabase(NativeDatabase.memory));
  // Forces onCreate so every table exists before the first statement.
  database.select(database.reminderDismissals).get();
  return database;
}

/// A document the exporter would have written, with whatever a test wants to
/// override. Built as a map (not by string surgery) so each negative case
/// changes exactly one thing.
Map<String, dynamic> validDocument({
  List<dynamic>? babyProfiles,
  List<dynamic>? trackingEvents,
  List<dynamic>? customReminders,
  List<dynamic>? reminderSettings,
  List<dynamic>? reminderDismissals,
  List<dynamic>? measurements,
  List<dynamic>? reminderCompletions,
  List<dynamic>? appSettings,
  Map<String, dynamic>? counts,
  int formatVersion = 2,
  int schemaVersion = 14,
  String? generator,
}) {
  final profiles = babyProfiles ??
      [
        {
          'id': 'baby_1',
          'name': 'Bébé Test',
          'birthDateEpochMs': 1700000000000,
          'birthDateUtc': '2023-11-14T22:13:20.000Z',
          'isActive': true,
        },
      ];
  final events = trackingEvents ??
      [
        {
          'id': 1,
          'type': 'miam',
          'timestampEpochSeconds': 1700000000,
          'timestampUtc': '2023-11-14T22:13:20.000Z',
          'durationMinutes': 10,
          'subtype': 'natural',
          'notes': '100 ml vers 8h',
          'wasteType': null,
          'color': null,
          'texture': null,
          'babyId': 'baby_1',
          'quantity': 100,
        },
      ];
  final reminders = customReminders ??
      [
        {
          'id': 4,
          'label': 'Nettoyage nez du soir',
          'subtypeValue': 'nettoyage_nez',
          'frequency': 'every_n_days',
          'intervalDays': 2,
          'babyId': '',
          'completionSource': 'from_events',
        },
      ];
  final settings = reminderSettings ??
      [
        {'babyId': '', 'itemId': 'custom_4', 'enabled': true},
      ];
  final dismissals = reminderDismissals ??
      [
        {
          'babyId': '',
          'itemId': 'vitamine_d',
          'dismissedAtEpochSeconds': 1700000000,
          'dismissedAtUtc': '2023-11-14T22:13:20.000Z',
        },
      ];
  final measureRows = measurements ?? const <dynamic>[];
  final completionRows = reminderCompletions ?? const <dynamic>[];
  final settingRows = appSettings ?? const <dynamic>[];
  return <String, dynamic>{
    'exportFormatVersion': formatVersion,
    'generator': generator ?? 'mamadera',
    'appVersion': '1.1.0',
    'databaseSchemaVersion': schemaVersion,
    'exportedAt': '2023-11-14T22:13:20.000Z',
    'counts': counts ??
        <String, dynamic>{
          'babyProfiles': profiles.length,
          'trackingEvents': events.length,
          'customReminders': reminders.length,
          'reminderSettings': settings.length,
          'reminderDismissals': dismissals.length,
          'measurements': measureRows.length,
          'reminderCompletions': completionRows.length,
          'appSettings': settingRows.length,
        },
    'babyProfiles': profiles,
    'trackingEvents': events,
    'customReminders': reminders,
    'reminderSettings': settings,
    'reminderDismissals': dismissals,
    'measurements': measureRows,
    'reminderCompletions': completionRows,
    'appSettings': settingRows,
  };
}

/// The preferences a format-4 document carries: opted in, nudged at 20:00.
const List<Map<String, String>> _nightNotifications = [
  {'key': 'notification_time_of_day', 'value': '20:00'},
  {'key': 'notifications_opt_in', 'value': '1'},
];

/// A document in **format 1**: this is how the app used to format documents before version 4. No [further information].
/// sections `measurements`/`reminderCompletions`, no corresponding keys.
/// In the `counts` data, there is no `babyId` associated with settings, rejections, or reminders. There is also no...
/// `completionSource`. The system must read the entire document, including any sections marked as "absent" or missing.
/// comprises.
Map<String, dynamic> formatOneDocument() => <String, dynamic>{
      'exportFormatVersion': 1,
      'generator': 'mamadera',
      'appVersion': '1.1.0',
      'databaseSchemaVersion': 10,
      'exportedAt': '2023-11-14T22:13:20.000Z',
      'counts': <String, dynamic>{
        'babyProfiles': 1,
        'trackingEvents': 1,
        'customReminders': 1,
        'reminderSettings': 1,
        'reminderDismissals': 1,
      },
      'babyProfiles': [
        {
          'id': 'baby_1',
          'name': 'Bébé Test',
          'birthDateEpochMs': 1700000000000,
          'birthDateUtc': '2023-11-14T22:13:20.000Z',
          'isActive': true,
        },
      ],
      'trackingEvents': [
        {
          'id': 1,
          'type': 'miam',
          'timestampEpochSeconds': 1700000000,
          'timestampUtc': '2023-11-14T22:13:20.000Z',
          'notes': '100 ml vers 8h',
          'babyId': 'baby_1',
          'quantity': 100,
        },
      ],
      'customReminders': [
        {
          'id': 4,
          'label': 'Nettoyage nez du soir',
          'subtypeValue': 'nettoyage_nez',
          'frequency': 'every_n_days',
          'intervalDays': 2,
        },
      ],
      'reminderSettings': [
        {'itemId': 'custom_4', 'enabled': true},
      ],
      'reminderDismissals': [
        {
          'itemId': 'vitamine_d',
          'dismissedAtEpochSeconds': 1700000000,
          'dismissedAtUtc': '2023-11-14T22:13:20.000Z',
        },
      ],
    };

String _jsonOf(Map<String, dynamic> document) => jsonEncode(document);

/// Runs [body] against a database pre-filled with [document]'s content and
/// asserts the tables are byte-for-byte the same afterwards — the shape every
/// rejection test needs.
Future<void> expectRejected({
  required Map<String, dynamic> document,
  required ImportRejectionReason reason,
  String? section,
}) async {
  final database = _openDatabase();
  addTearDown(database.close);
  final encryption = _FakeEncryption();
  final repository =
      ImportRepositoryImpl(database: database, encryption: encryption);

  // A file must fail *before* touching anything, so seed a known state first.
  final seeded = await repository
      .restore(await repository.parseExport(_jsonOf(validDocument())));
  final before = await _allCounts(database);

  ImportFormatException? captured;
  try {
    await repository.parseExport(_jsonOf(document));
  } on ImportFormatException catch (error) {
    captured = error;
  }
  expect(captured, isA<ImportFormatException>(),
      reason: 'expected a rejection for ${reason.name}');
  expect(captured?.reason, reason);
  if (section != null) {
    expect(captured?.section, section);
  }

  // Nothing was written: the parse half cannot reach the database at all.
  expect(await _allCounts(database), before,
      reason: 'a rejected file must leave the database untouched');
  expect(seeded.trackingEvents, greaterThan(0));
}

Future<Map<String, int>> _allCounts(AppDatabase database) async => {
      'babyProfiles': (await database.getAllBabyProfiles()).length,
      'trackingEvents': (await database.getAllTrackingEvents()).length,
      'customReminders': (await database.getAllCustomReminders()).length,
      'reminderSettings': (await database.getAllReminderSettings()).length,
      'reminderDismissals': (await database.getAllReminderDismissals()).length,
      'measurements': (await database.getAllMeasurements()).length,
      'reminderCompletions':
          (await database.getAllReminderCompletions()).length,
      'appSettings': (await database.getAllAppSettings()).length,
    };

void main() {
  group('ImportRepositoryImpl.parseExport', () {
    late AppDatabase database;
    late _FakeEncryption encryption;
    late ImportRepositoryImpl repository;

    setUp(() {
      database = _openDatabase();
      encryption = _FakeEncryption();
      repository =
          ImportRepositoryImpl(database: database, encryption: encryption);
    });

    tearDown(() async => database.close());

    test('accepts the document the exporter writes', () async {
      final source = _openDatabase();
      addTearDown(source.close);
      await _seedRichDatabase(source, encryption);
      final exported =
          await ExportRepositoryImpl(database: source, encryption: encryption)
              .buildExportJson();

      final parsed = await repository.parseExport(exported);

      expect(parsed.babyProfiles, hasLength(2));
      expect(parsed.trackingEvents, hasLength(3));
      expect(parsed.customReminders.length, 2);
      expect(parsed.measurements, hasLength(2));
      expect(parsed.reminderCompletions, hasLength(3));
      // Notes arrive as the plaintext the exporter wrote, not as ciphertext.
      expect(
        parsed.trackingEvents.map((event) => event.notes),
        contains('100 ml vers 8h'),
      );
    });

    /// Regression, v1.3.1 on iPhone. `reminder_completions` is an append-only
    /// journal — `id` is the primary key, `(baby_id, item_id)` is only an index,
    /// and `recordCompletion` inserts one row per "done" tap. A parent who
    /// ticked the same daily reminder on four days therefore has four rows with
    /// the same `(babyId, itemId)`; the importer applied `reminderDismissals`'s
    /// composite primary key to this table and rejected the whole backup as an
    /// invalid row, which the dialog shows as "this is not a valid Mamadera
    /// backup". Restoring a real device was impossible.
    test('accepts the completion journal repeating (babyId, itemId)', () async {
      const epochSeconds = [
        1793392839, // 2026-10-30
        1793410636, // 2026-10-31
        1793559392, // 2026-11-01
        1793837193, // 2026-11-05
      ];
      final document = validDocument(
        formatVersion: 4,
        schemaVersion: 13,
        reminderCompletions: [
          for (final at in epochSeconds)
            {
              'babyId': 'baby_1',
              'itemId': 'custom_4',
              'completedAtEpochSeconds': at,
              'completedAtUtc':
                  DateTime.fromMillisecondsSinceEpoch(at * 1000, isUtc: true)
                      .toIso8601String(),
            },
        ],
      );

      final parsed = await repository.parseExport(_jsonOf(document));

      expect(parsed.reminderCompletions, hasLength(epochSeconds.length));
      expect(
        parsed.reminderCompletions.map(
            (row) => row.completedAt.toUtc().millisecondsSinceEpoch ~/ 1000),
        epochSeconds,
      );
    });

    /// The asymmetry above is deliberate, so it is asserted in both directions:
    /// `reminder_dismissals` really does have `(baby_id, item_id)` as its
    /// primary key, and a file repeating that pair is a file with duplicate rows
    /// in which the last write would silently win.
    test('still rejects a duplicate dismissal for the same baby and item',
        () async {
      await expectRejected(
        document: validDocument(reminderDismissals: [
          <String, dynamic>{
            'babyId': 'baby_1',
            'itemId': 'vitamine_d',
            'dismissedAtEpochSeconds': 1700000000,
          },
          <String, dynamic>{
            'babyId': 'baby_1',
            'itemId': 'vitamine_d',
            'dismissedAtEpochSeconds': 1700086400,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'reminderDismissals',
      );
    });

    test('rejects text that is not JSON', () async {
      final before = await _allCounts(database);
      await expectLater(
        repository.parseExport('not json at all'),
        throwsA(isA<ImportFormatException>().having((error) => error.reason,
            'reason', ImportRejectionReason.invalidJson)),
      );
      await expectLater(
        repository.parseExport('[1, 2, 3]'),
        throwsA(isA<ImportFormatException>().having((error) => error.reason,
            'reason', ImportRejectionReason.invalidJson)),
      );
      expect(await _allCounts(database), before,
          reason: 'a parse failure cannot write anything');
    });

    test('rejects a file from another generator', () async {
      await expectRejected(
        document: validDocument(generator: 'other-app'),
        reason: ImportRejectionReason.notAMamaderaFile,
      );
    });

    test('rejects a format version it does not know', () async {
      // Version 6 (1.5.0, row identity and merge state) is the format of this
      // build; only 7 and above belong to a future app whose design cannot be
      // guessed at.
      await expectRejected(
        document: validDocument(formatVersion: 7),
        reason: ImportRejectionReason.newerFormatVersion,
      );
    });

    group('the row identity (format 6)', () {
      test('a uuid that is present but malformed refuses the file', () async {
        // The parser mints nothing: a wrong value here would be replayed as an
        // identity the other phone cannot recognise, so the gate is on shape,
        // not on "looks like something".
        for (final bogus in const [
          '',
          'NOT-A-UUID',
          // Uppercase: this app only ever writes lowercase, so accepting it
          // would import a value this build would then rewrite.
          '05114C2F-9042-45F2-8370-16F7B92BE53E',
          // Version 7: a real uuid, not the shape [newUuid] produces.
          '019f0e6a-c1e0-7c4a-8f3d-1a2b3c4d5e6f',
        ]) {
          final doc = validDocument(formatVersion: 6);
          (doc['trackingEvents'] as List<dynamic>).first['uuid'] = bogus;
          await expectRejected(
            document: doc,
            reason: ImportRejectionReason.invalidRow,
            section: 'trackingEvents',
          );
        }
      });

      test('a document stamp of the migration sentinel refuses the file',
          () async {
        // 0 is what the v15 backfill writes on a row whose original write
        // never carried a clock; it is "no data", not a timestamp, and LWW
        // compares it as older than everything.
        final doc = validDocument(formatVersion: 6);
        (doc['trackingEvents'] as List<dynamic>).first['updatedAtEpochMillis'] =
            0;
        await expectRejected(
          document: doc,
          reason: ImportRejectionReason.invalidRow,
          section: 'trackingEvents',
        );
      });

      test('a tombstone outside the plausible range refuses the file',
          () async {
        final doc = validDocument(formatVersion: 6);
        (doc['trackingEvents'] as List<dynamic>).first['deletedAtEpochMillis'] =
            12;
        await expectRejected(
          document: doc,
          reason: ImportRejectionReason.invalidRow,
          section: 'trackingEvents',
        );
      });
    });

    // BACKLOG B30, export format 5: the `reminderSettings` row carries the
    // reminder's own notification hour. The column is `time`, the key is
    // `timeOfDay` — B30 named the column, the document speaks camelCase, and the
    // importer must parse the *key*.
    group('the per-reminder hour (format 5)', () {
      test('a stored hour restores into the row, an absent key inherits',
          () async {
        final source = _openDatabase();
        addTearDown(source.close);
        final repository = ImportRepositoryImpl(
            database: source, encryption: _FakeEncryption());

        await repository.restore(await repository.parseExport(_jsonOf(
          validDocument(
            formatVersion: 5,
            reminderSettings: [
              {
                'babyId': 'baby_1',
                'itemId': 'eye_cleaning',
                'enabled': true,
                'timeOfDay': '21:05'
              },
              {'babyId': 'baby_1', 'itemId': 'vitamine_d', 'enabled': true},
            ],
          ),
        )));

        final rows = await source.getAllReminderSettings();
        expect(
            rows.firstWhere((r) => r.itemId == 'eye_cleaning').time, '21:05');
        expect(rows.firstWhere((r) => r.itemId == 'vitamine_d').time, isNull,
            reason: 'a row without the key inherits the global hour');
      });

      test('an hour that is not HH:mm refuses the file, and writes nothing',
          () async {
        final before = await _allCounts(database);

        await expectRejected(
          document: validDocument(
            formatVersion: 5,
            reminderSettings: [
              {
                'babyId': 'baby_1',
                'itemId': 'eye_cleaning',
                'enabled': true,
                'timeOfDay': '8:5',
              }
            ],
          ),
          reason: ImportRejectionReason.invalidRow,
          section: 'reminderSettings',
        );
        expect(await _allCounts(database), before,
            reason: 'write-strict: a malformed hour is refused, not repaired '
                'into an inheritance the parent never chose');
      });

      test('a malformed hour is refused even when 24:00 looks well-formed',
          () async {
        await expectRejected(
          document: validDocument(
            formatVersion: 5,
            reminderSettings: [
              {
                'babyId': 'baby_1',
                'itemId': 'eye_cleaning',
                'enabled': true,
                'timeOfDay': '24:00',
              }
            ],
          ),
          reason: ImportRejectionReason.invalidRow,
          section: 'reminderSettings',
        );
      });

      test('a format-5 file is replayed as written: the seed stays out',
          () async {
        // From format 5 on, the export writes every row that exists, so an
        // absent vitamin D row genuinely means "new scope, default off". Re-
        // seeding here would re-light a reminder the file says is untouched.
        final source = _openDatabase();
        addTearDown(source.close);
        final repository = ImportRepositoryImpl(
            database: source, encryption: _FakeEncryption());

        await repository.restore(await repository.parseExport(_jsonOf(
          validDocument(
            formatVersion: 5,
            reminderSettings: [
              {'babyId': '', 'itemId': 'eye_cleaning', 'enabled': false},
            ],
          ),
        )));

        final rows = await source.getAllReminderSettings();
        expect(rows.map((r) => r.itemId), ['eye_cleaning'],
            reason: 'no seed row for a format-5 document');
      });
    });

    test('accepts a format-3 document and reads its unit', () async {
      final doc = validDocument(formatVersion: 3);
      (doc['trackingEvents'] as List<dynamic>).first['unit'] = 'min';

      final parsed = await repository.parseExport(_jsonOf(doc));

      expect(parsed.trackingEvents.single.unit, QuantityUnit.min);
    });

    test('a format-2 natural row imports as ml, never min', () async {
      // A backup from before version 12 contains no units: the parent has seen it.
      // "ml" is entered, so the line refers to milliliters. Please highlight these lines.
      // `min` would invent feeding times that were never actually timed.
      final parsed = await repository
          .parseExport(_jsonOf(validDocument(formatVersion: 2)));

      expect(parsed.trackingEvents.single.unit, QuantityUnit.ml);
    });

    test('a format-1 document backfills its unit the same way', () async {
      final parsed = await repository
          .parseExport(_jsonOf(validDocument(formatVersion: 1)));

      expect(parsed.trackingEvents.single.unit, QuantityUnit.ml);
    });

    test('a solid row claiming ml is rejected, not coerced', () async {
      // A "40 ml" serving of puree is a misleading health statistic: the label is lying.
      // If the file name matches its own name, the file is rejected.
      final doc = validDocument(formatVersion: 3);
      final row = (doc['trackingEvents'] as List<dynamic>).first
          as Map<String, dynamic>;
      row['subtype'] = 'solid';
      row['unit'] = 'ml';

      await expectRejected(
        document: doc,
        reason: ImportRejectionReason.invalidRow,
      );
    });

    test('a sleep row claiming ml is rejected, not coerced', () async {
      final doc = validDocument(formatVersion: 3);
      final row = (doc['trackingEvents'] as List<dynamic>).first
          as Map<String, dynamic>;
      row['type'] = 'dodo';
      row['unit'] = 'ml';

      await expectRejected(
        document: doc,
        reason: ImportRejectionReason.invalidRow,
      );
    });

    test('an unknown unit string is rejected', () async {
      // A unit of data that no version of the app has written cannot be read.
      // "probably ml".
      final doc = validDocument(formatVersion: 3);
      (doc['trackingEvents'] as List<dynamic>).first['unit'] = 'oz';

      await expectRejected(
        document: doc,
        reason: ImportRejectionReason.invalidRow,
      );
    });

    test('still accepts a format-1 document: new sections absent read as empty',
        () async {
      final parsed = await repository.parseExport(_jsonOf(formatOneDocument()));

      expect(parsed.babyProfiles, hasLength(1));
      expect(parsed.trackingEvents, hasLength(1));
      expect(parsed.measurements, isEmpty);
      expect(parsed.reminderCompletions, isEmpty);
      // Absence of `babyId` = shared, absence of `completionSource` =  [unspecified/not applicable].
      // `from_events`.
      expect(parsed.reminderSettings.single.babyId, '');
      expect(parsed.reminderDismissals.single.babyId, '');
      expect(parsed.customReminders.single.babyId, '');
      expect(parsed.customReminders.single.completionSource, 'from_events');
    });

    test(
        'rejects a format-1 file that grew a measurement row it does not declare in counts',
        () async {
      final document = formatOneDocument()
        ..['measurements'] = [
          <String, dynamic>{
            'id': 101,
            'kind': 'poids',
            'value': '3400',
            'unit': 'g',
            'recordedAtEpochSeconds': 1700000000,
          },
        ];
      await expectRejected(
        document: document,
        reason: ImportRejectionReason.countsMismatch,
        section: 'measurements',
      );
    });

    test('rejects a malformed measurement row (unknown kind)', () async {
      await expectRejected(
        document: validDocument(measurements: [
          <String, dynamic>{
            'id': 101,
            'kind': 'poidsx',
            'value': '3400',
            'unit': 'g',
            'recordedAtEpochSeconds': 1700000000,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'measurements',
      );
    });

    test('rejects a non-numeric measurement value', () async {
      await expectRejected(
        document: validDocument(measurements: [
          <String, dynamic>{
            'id': 101,
            'kind': 'poids',
            'value': 'environ 3 kg',
            'unit': 'g',
            'recordedAtEpochSeconds': 1700000000,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'measurements',
      );
    });

    test(
        'rejects an undecryptable measurement value: there is no number to restore',
        () async {
      await expectRejected(
        document: validDocument(measurements: [
          <String, dynamic>{
            'id': 103,
            'kind': 'temperature',
            'value': null,
            'unit': 'degC',
            'recordedAtEpochSeconds': 1700000000,
            'valueUndecryptable': true,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'measurements',
      );
    });

    test('rejects a duplicate measurement id', () async {
      await expectRejected(
        document: validDocument(measurements: [
          <String, dynamic>{
            'id': 101,
            'kind': 'poids',
            'value': '3400',
            'unit': 'g',
            'recordedAtEpochSeconds': 1700000000,
          },
          <String, dynamic>{
            'id': 101,
            'kind': 'taille',
            'value': '48',
            'unit': 'cm',
            'recordedAtEpochSeconds': 1700000000,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'measurements',
      );
    });

    test(
        'rejects a duplicated setting for the same baby while the other baby may keep the same item',
        () async {
      await expectRejected(
        document: validDocument(reminderSettings: [
          <String, dynamic>{
            'babyId': 'baby_1',
            'itemId': 'miam',
            'enabled': true,
          },
          <String, dynamic>{
            'babyId': 'baby_2',
            'itemId': 'miam',
            'enabled': false,
          },
          <String, dynamic>{
            'babyId': 'baby_1',
            'itemId': 'miam',
            'enabled': false,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'reminderSettings',
      );
    });

    test('keeps the same item legal under two babies', () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        reminderSettings: [
          <String, dynamic>{
            'babyId': 'baby_1',
            'itemId': 'miam',
            'enabled': true,
          },
          <String, dynamic>{
            'babyId': 'baby_2',
            'itemId': 'miam',
            'enabled': false,
          },
        ],
      )));

      expect(parsed.reminderSettings, hasLength(2));
    });

    test(
        'rejects a databaseSchemaVersion newer than the installed schema '
        'rather than dropping its unknown columns', () async {
      await expectRejected(
        document: validDocument(schemaVersion: 99),
        reason: ImportRejectionReason.newerSchemaVersion,
      );
    });

    test('rejects a missing table section', () async {
      final document = validDocument()..remove('reminderDismissals');
      await expectRejected(
        document: document,
        reason: ImportRejectionReason.missingTable,
        section: 'reminderDismissals',
      );
    });

    test('rejects counts that disagree with the payload', () async {
      await expectRejected(
        document: validDocument(counts: <String, dynamic>{
          'babyProfiles': 1,
          'trackingEvents': 99,
          'customReminders': 1,
          'reminderSettings': 1,
          'reminderDismissals': 1,
        }),
        reason: ImportRejectionReason.countsMismatch,
        section: 'trackingEvents',
      );
    });

    test('rejects a file with nothing to restore', () async {
      await expectRejected(
        document: validDocument(
          babyProfiles: const <dynamic>[],
          trackingEvents: const <dynamic>[],
          counts: const <String, dynamic>{
            'babyProfiles': 0,
            'trackingEvents': 0,
            'customReminders': 1,
            'reminderSettings': 1,
            'reminderDismissals': 1,
          },
        ),
        reason: ImportRejectionReason.emptyFile,
      );
    });

    test('rejects an unknown event type', () async {
      await expectRejected(
        document: validDocument(trackingEvents: [
          <String, dynamic>{
            'id': 1,
            'type': 'bain',
            'timestampEpochSeconds': 1700000000,
            'timestampUtc': '2023-11-14T22:13:20.000Z',
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'trackingEvents',
      );
    });

    test('rejects duplicate event ids', () async {
      await expectRejected(
        document: validDocument(trackingEvents: [
          <String, dynamic>{
            'id': 7,
            'type': 'miam',
            'timestampEpochSeconds': 1700000000,
          },
          <String, dynamic>{
            'id': 7,
            'type': 'dodo',
            'timestampEpochSeconds': 1700000100,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'trackingEvents',
      );
    });

    test('rejects a timestamp outside 1990-2100', () async {
      await expectRejected(
        document: validDocument(trackingEvents: [
          <String, dynamic>{
            'id': 1,
            'type': 'miam',
            // Milliseconds where seconds were expected: lands in 1970+.
            'timestampEpochSeconds': 1700000000000,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'trackingEvents',
      );
    });

    test('rejects an unknown custom reminder subtypeValue', () async {
      await expectRejected(
        document: validDocument(customReminders: [
          <String, dynamic>{
            'id': 1,
            'label': 'Soir',
            'subtypeValue': 'soin_inventé',
            'frequency': 'daily',
            'intervalDays': null,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'customReminders',
      );
    });

    test('rejects an interval of zero days', () async {
      await expectRejected(
        document: validDocument(customReminders: [
          <String, dynamic>{
            'id': 1,
            'label': 'Soir',
            'subtypeValue': 'vitamine_d',
            'frequency': 'every_n_days',
            'intervalDays': 0,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'customReminders',
      );
    });

    test('rejects a label longer than the column allows', () async {
      await expectRejected(
        document: validDocument(customReminders: [
          <String, dynamic>{
            'id': 1,
            'label': 'a' * 61,
            'subtypeValue': 'vitamine_d',
            'frequency': 'daily',
            'intervalDays': null,
          },
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'customReminders',
      );
    });

    test('rejects duplicate reminder item ids within one baby', () async {
      await expectRejected(
        document: validDocument(reminderSettings: [
          <String, dynamic>{'babyId': '', 'itemId': 'miam', 'enabled': true},
          <String, dynamic>{'babyId': '', 'itemId': 'miam', 'enabled': false},
        ]),
        reason: ImportRejectionReason.invalidRow,
        section: 'reminderSettings',
      );
    });

    test('parses the ISO fallback when the epoch field is absent', () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        trackingEvents: [
          <String, dynamic>{
            'id': 3,
            'type': 'dodo',
            'timestampUtc': '2023-11-14T22:13:20.000Z',
          },
        ],
        reminderDismissals: [
          <String, dynamic>{
            'itemId': 'vitamine_k',
            'dismissedAtUtc': '2023-11-14T22:13:20.000Z',
          },
        ],
      )));

      expect(parsed.trackingEvents.single.timestamp.toUtc(),
          DateTime.utc(2023, 11, 14, 22, 13, 20));
      expect(parsed.reminderDismissals.single.dismissedAt.toUtc(),
          DateTime.utc(2023, 11, 14, 22, 13, 20));
    });

    test('defaults a missing isActive to true, matching the column default',
        () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        babyProfiles: [
          <String, dynamic>{
            'id': 'baby_9',
            'name': 'Sans isActive',
            'birthDateEpochMs': 1700000000000,
          },
        ],
      )));

      expect(parsed.babyProfiles.single.isActive, isTrue);
    });

    test('enforceBackupSizeLimit refuses an oversized file before reading it',
        () {
      expect(
        () => enforceBackupSizeLimit(knownLength: maxBackupBytes + 1),
        throwsA(isA<ImportFormatException>().having((error) => error.reason,
            'reason', ImportRejectionReason.fileTooLarge)),
      );
      // Unknown length is only judged once the bytes are in memory.
      enforceBackupSizeLimit(knownLength: null, actualBytes: 12);
      expect(
        () => enforceBackupSizeLimit(
            knownLength: null, actualBytes: maxBackupBytes + 1),
        throwsA(isA<ImportFormatException>()),
      );
    });
  });

  group('ImportRepositoryImpl.restore', () {
    late AppDatabase database;
    late _FakeEncryption encryption;
    late ImportRepositoryImpl repository;

    setUp(() {
      database = _openDatabase();
      encryption = _FakeEncryption();
      repository =
          ImportRepositoryImpl(database: database, encryption: encryption);
    });

    tearDown(() async => database.close());

    test('round trip: export then restore reproduces every table', () async {
      final source = _openDatabase();
      addTearDown(source.close);
      await _seedRichDatabase(source, encryption);
      final exported =
          await ExportRepositoryImpl(database: source, encryption: encryption)
              .buildExportJson();

      final counts =
          await repository.restore(await repository.parseExport(exported));

      expect(counts.babyProfiles, 2);
      expect(counts.trackingEvents, 3);
      expect(counts.customReminders, 2);
      expect(counts.reminderSettings, 3);
      expect(counts.reminderDismissals, 1);
      expect(counts.measurements, 2);
      expect(counts.reminderCompletions, 3);

      // Same rows, same ids, same event timestamps.
      final restoredEvents = await database.getAllTrackingEvents();
      final sourceEvents = await source.getAllTrackingEvents();
      expect(
        _sortedById(restoredEvents)
            .map((row) => (row.id, row.type, row.timestamp, row.babyId)),
        _sortedById(sourceEvents)
            .map((row) => (row.id, row.type, row.timestamp, row.babyId)),
      );
      // Format 6 (M5): identity and LWW position travel with the row — the
      // restored rows are the document's rows, not fresh copies. A restore
      // that minted a second identity would double the history on the next
      // merge (D9), and one that re-stamped would move the row to the top of
      // every conflict on the receiving phone (D15).
      final sourceProfiles = await source.getAllBabyProfiles();
      expect(
        (await database.getAllBabyProfiles())
            .map((p) => (p.id, p.name, p.birthDate, p.isActive, p.updatedAt)),
        sourceProfiles
            .map((p) => (p.id, p.name, p.birthDate, p.isActive, p.updatedAt)),
      );
      for (final profile in await database.getAllBabyProfiles()) {
        expect(profile.updatedAt, greaterThan(db_const.phaseAStampSentinel),
            reason: 'a restored profile without a stamp cannot take part in a '
                'merge — it would lose every conflict to the phone it came '
                'from (D15)');
      }
      final restoredEventUuids =
          (await database.getAllTrackingEvents()).map((r) => r.uuid).toSet();
      expect(
        restoredEventUuids,
        (await source.getAllTrackingEvents()).map((r) => r.uuid).toSet(),
        reason: 'the document uuids replay — no row re-minted at restore (D9)',
      );
      final restoredReminders = await database.getAllCustomReminders();
      final linked = restoredReminders.firstWhere((r) => r.id == 4);
      expect(linked.frequency, 'every_n_days');
      expect(linked.intervalDays, 2);
      // Detached (M4): The restoration process re-assigns the `manual` value to the `subtypeValue` field.
      // It's null and installs the support for the baby.
      final detached = restoredReminders.firstWhere((r) => r.id == 5);
      expect(detached.subtypeValue, isNull);
      expect(detached.completionSource, 'manual');
      expect(detached.babyId, 'baby_1');
      expect(
        (await database.getAllReminderSettings()).map((row) => row.itemId),
        containsAll(<String>['custom_4', 'vitamine_k', 'custom_5']),
      );
      expect(
        (await database.getAllReminderSettings())
            .firstWhere((row) => row.itemId == 'custom_5')
            .babyId,
        'baby_1',
      );

      // Measurements: IDs preserved, figures re-calculated, notes included.
      final restoredMeasurements = await database.getAllMeasurements();
      final weight = restoredMeasurements.firstWhere((row) => row.id == 101);
      expect(weight.babyId, 'baby_1');
      expect(weight.kind, 'poids');
      expect(weight.unit, 'g');
      expect(weight.value, startsWith('enc:'));
      expect(encryption.decrypt(weight.value), '3400');
      expect(encryption.decrypt(weight.notes), 'Première pesée');
      final height = restoredMeasurements.firstWhere((row) => row.id == 102);
      expect(height.babyId, 'baby_2');
      expect(height.notes, isNull);

      // Achievements: Baby's Reach and Shared Sentinel remain active.
      final restoredCompletions = await database.getAllReminderCompletions();
      expect(
          restoredCompletions.map((row) => (row.babyId, row.itemId)),
          containsAll(<(String, String)>[
            ('', 'custom_4'),
            ('baby_1', 'custom_5'),
          ]));
      // The journal keeps every tap: the duplicate (baby_1, custom_5) pair is
      // the point, and the fresh auto-increment ids are all distinct.
      expect(restoredCompletions, hasLength(3));
      expect(restoredCompletions.where((row) => row.itemId == 'custom_5'),
          hasLength(2));
      expect(restoredCompletions.map((row) => row.id).toSet(),
          restoredCompletions.map((row) => row.id));
    });

    test(
        'export, restore, export again: the two documents are identical — '
        'the guard against the two halves drifting apart', () async {
      final source = _openDatabase();
      addTearDown(source.close);
      await _seedRichDatabase(source, encryption);
      final exporter =
          ExportRepositoryImpl(database: source, encryption: encryption);
      final first = await exporter.buildExportJson();

      await repository.restore(await repository.parseExport(first));

      // The target is a restored database, not the source: it is exported along with its...
      // dedicated repository. The two halves only communicate with each other through JSON.
      final second = await ExportRepositoryImpl(
        database: database,
        encryption: encryption,
      ).buildExportJson();

      // The document exports values in **plain text** (by design, see...).
      // (in the dartdoc file): therefore, the transition from the IV (presumably a specific system or process) to the restoration phase is...
      // It's invisible here. The only thing that changes legitimately is the timestamp.
      // Everything else must be the same document, byte for byte.
      expect(
        _withoutVolatileFields(second),
        equals(_withoutVolatileFields(first)),
        reason: 'un champ écrit par l'
            'exporteur ne survit pas au passage '
            'restauration puis réexport : le format des sauvegardes vient de '
            'diverger en silence',
      );
    });

    test(
        'a solid food event survives export → restore → export with its subtype and quantity intact',
        () async {
      // The 'solid' subtype does not have a validation whitelist during the import process.
      // Therefore, it must remain intact, just like any other asset.
      // d'alimentation (pas de conversion silencieuse ni de rejet).
      final source = _openDatabase();
      addTearDown(source.close);
      await source.insertEvent(TrackingEventsCompanion.insert(
        unit: 'g',
        type: 'miam',
        subtype: const Value('solid'),
        quantity: const Value(40.0),
        timestamp: DateTime.utc(2024, 3, 1, 12),
        uuid: newUuid(),
        updatedAt: rowStamp(),
      ));
      final first =
          await ExportRepositoryImpl(database: source, encryption: encryption)
              .buildExportJson();

      await repository.restore(await repository.parseExport(first));

      final restored = (await database.getAllTrackingEvents()).single;
      expect(restored.type, 'miam');
      expect(restored.subtype, 'solid');
      expect(restored.quantity, 40.0);

      // Re-export: The document remains unchanged, with the subtype and quantity remaining the same.
      final second = await ExportRepositoryImpl(
        database: database,
        encryption: encryption,
      ).buildExportJson();
      expect(_withoutVolatileFields(second),
          equals(_withoutVolatileFields(first)));
    });

    test(
        'format 1: a pre-M4 backup restores into shared rows, empty new tables',
        () async {
      final counts = await repository.restore(await repository.parseExport(
        _jsonOf(formatOneDocument()),
      ));

      expect(counts.babyProfiles, 1);
      expect(counts.trackingEvents, 1);
      expect(counts.customReminders, 1);
      expect(counts.measurements, 0);
      expect(counts.reminderCompletions, 0);

      final reminder = (await database.getAllCustomReminders()).single;
      expect(reminder.babyId, '');
      expect(reminder.completionSource, 'from_events');
      expect(reminder.subtypeValue, 'nettoyage_nez');
      // The file's own row, plus B6's seed for the scopes the restore creates:
      // a pre-format-5 document has no vitamin D row, and in that vocabulary an
      // absent row meant "on" — replaying it must not switch the reminder off.
      final settings = await database.getAllReminderSettings();
      expect(settings.where((s) => s.itemId != 'vitamine_d').single.babyId, '');
      expect(settings.where((s) => s.itemId == 'vitamine_d'), hasLength(2),
          reason: 'the sentinel scope and the file profile are both seeded');
      for (final seeded in settings.where((s) => s.itemId == 'vitamine_d')) {
        expect(seeded.updatedAt, greaterThan(db_const.phaseAStampSentinel),
            reason: 'the seed writes a row the parent never typed, but it is '
                'still a row a merge has to rank: the v15 column carries no '
                'Dart default (D12), so a seed statement that does not name it '
                'either fails the restore or leaves the row at 0, where it '
                'loses every conflict it ever meets');
      }
      expect((await database.getAllReminderDismissals()).single.babyId, '');
      expect(await database.getAllMeasurements(), isEmpty);
      expect(await database.getAllReminderCompletions(), isEmpty);
    });

    test('export → restore → export is the same document', () async {
      final source = _openDatabase();
      addTearDown(source.close);
      await _seedRichDatabase(source, encryption);
      final exporter =
          ExportRepositoryImpl(database: source, encryption: encryption);
      final first = await exporter.buildExportJson();

      final target = _openDatabase();
      addTearDown(target.close);
      final targetRepository =
          ImportRepositoryImpl(database: target, encryption: encryption);
      await targetRepository.restore(await targetRepository.parseExport(first));
      final second =
          await ExportRepositoryImpl(database: target, encryption: encryption)
              .buildExportJson();

      expect(
        _withoutVolatileFields(second),
        _withoutVolatileFields(first),
        reason: 'a restore must not reinterpret any stored value',
      );
    });

    test('replace semantics: rows absent from the file are gone', () async {
      await _seedRichDatabase(database, encryption);
      final exported =
          await ExportRepositoryImpl(database: database, encryption: encryption)
              .buildExportJson();
      // Then add a row that no file mentions.
      await database.insertEvent(TrackingEventsCompanion.insert(
        unit: 'min',
        type: 'dodo',
        timestamp: DateTime.utc(2024, 1, 1),
        uuid: newUuid(),
        updatedAt: rowStamp(),
      ));
      expect((await database.getAllTrackingEvents()).length, 4);

      await repository.restore(await repository.parseExport(exported));

      expect((await database.getAllTrackingEvents()).length, 3);
    });

    // Format 6 (M5): identity and merge state ride with the row. The restore
    // replays them exactly; a row that carries none of them is legacy even in
    // a format-6 document and takes a minted identity at insert (D9).
    group('the row identity (format 6, M5)', () {
      /// A format-6 document with fixed uuids and stamps: two events (one of
      /// them a tombstone, one left legacy on purpose), the first profile,
      /// the first reminder with its setting and dismissal, and one journal
      /// entry.
      Map<String, dynamic> phaseADocument() => validDocument(
            formatVersion: 6,
            babyProfiles: [
              {
                'id': 'baby_1',
                'name': 'Bébé Test',
                'birthDateEpochMs': 1700000000000,
                'birthDateUtc': '2023-11-14T22:13:20.000Z',
                'isActive': true,
                'updatedAtEpochMillis': 1799000003000,
              },
            ],
            trackingEvents: [
              {
                'id': 1,
                'type': 'miam',
                'timestampEpochSeconds': 1700000000,
                'timestampUtc': '2023-11-14T22:13:20.000Z',
                'durationMinutes': 10,
                'subtype': 'natural',
                'notes': '100 ml vers 8h',
                'wasteType': null,
                'color': null,
                'texture': null,
                'babyId': 'baby_1',
                'quantity': 100,
                'uuid': '11111111-1111-4111-8111-111111111111',
                'updatedAtEpochMillis': 1799000000000,
              },
              {
                'id': 2,
                'type': 'caca',
                'timestampEpochSeconds': 1700000060,
                'timestampUtc': '2023-11-14T22:14:20.000Z',
                'durationMinutes': null,
                'subtype': null,
                'notes': null,
                'wasteType': 'liquide',
                'color': null,
                'texture': null,
                'babyId': 'baby_1',
                'quantity': null,
                'uuid': '22222222-2222-4222-8222-222222222222',
                'updatedAtEpochMillis': 1799000001000,
                'deletedAtEpochMillis': 1799000002000,
              },
              {
                // The legacy row of a format-6 document: no Phase A fields at
                // all, so the insert mints its identity (D9).
                'id': 3,
                'type': 'dodo',
                'timestampEpochSeconds': 1700000120,
                'timestampUtc': '2023-11-14T22:15:20.000Z',
                'durationMinutes': 30,
                'subtype': null,
                'notes': null,
                'wasteType': null,
                'color': null,
                'texture': null,
                'babyId': 'baby_1',
                'quantity': null,
              },
            ],
            customReminders: [
              {
                'id': 4,
                'label': 'Nettoyage nez du soir',
                'subtypeValue': 'nettoyage_nez',
                'frequency': 'every_n_days',
                'intervalDays': 2,
                'babyId': '',
                'completionSource': 'from_events',
                'uuid': '33333333-3333-4333-8333-333333333333',
                'updatedAtEpochMillis': 1799000004000,
              },
            ],
            reminderSettings: [
              {
                'babyId': '',
                'itemId': 'custom_4',
                'enabled': true,
                'updatedAtEpochMillis': 1799000005000,
              },
            ],
            reminderDismissals: [
              {
                'babyId': '',
                'itemId': 'vitamine_d',
                'dismissedAtEpochSeconds': 1700000000,
                'dismissedAtUtc': '2023-11-14T22:13:20.000Z',
                'updatedAtEpochMillis': 1799000006000,
              },
            ],
            reminderCompletions: [
              {
                'babyId': 'baby_1',
                'itemId': 'custom_4',
                'completedAtEpochSeconds': 1700000000,
                'completedAtUtc': '2023-11-14T22:13:20.000Z',
                'uuid': '44444444-4444-4444-8444-444444444444',
              },
            ],
            counts: <String, dynamic>{
              'babyProfiles': 1,
              'trackingEvents': 3,
              'customReminders': 1,
              'reminderSettings': 1,
              'reminderDismissals': 1,
              'measurements': 0,
              'reminderCompletions': 1,
            },
          );

      test('replays the document uuids and stamps, tombstone included',
          () async {
        final parsed = await repository.parseExport(_jsonOf(phaseADocument()));
        final counts = await repository.restore(parsed);
        expect(counts.trackingEvents, 3,
            reason: 'a tombstoned row is a row: the count says what the file '
                'had, and the merge decides what it means');

        final events = await database.getAllTrackingEvents();
        final alive = events.firstWhere(
            (e) => e.uuid == '11111111-1111-4111-8111-111111111111');
        expect(alive.updatedAt, 1799000000000);
        expect(alive.deletedAt, isNull);
        final tombstone = events.firstWhere(
            (e) => e.uuid == '22222222-2222-4222-8222-222222222222');
        expect(tombstone.updatedAt, 1799000001000);
        expect(tombstone.deletedAt, 1799000002000);
        // The third row carried no Phase A fields: legacy inside a format-6
        // document, minted at insert (D9) — a present, valid identity either
        // way, never the sentinel.
        final legacy = events.firstWhere((e) =>
            e.uuid != '11111111-1111-4111-8111-111111111111' &&
            e.uuid != '22222222-2222-4222-8222-222222222222');
        expect(isUuid(legacy.uuid), isTrue);
        expect(legacy.updatedAt, greaterThan(db_const.phaseAStampSentinel));

        final profile = (await database.getAllBabyProfiles())
            .firstWhere((p) => p.id == 'baby_1');
        expect(profile.updatedAt, 1799000003000);
        final reminder = (await database.getAllCustomReminders()).single;
        expect(reminder.uuid, '33333333-3333-4333-8333-333333333333');
        expect(reminder.updatedAt, 1799000004000);
        expect(reminder.deletedAt, isNull);
        final setting = (await database.getAllReminderSettings()).single;
        expect(setting.updatedAt, 1799000005000);
        final dismissal = (await database.getAllReminderDismissals()).single;
        expect(dismissal.updatedAt, 1799000006000);
        final completion = (await database.getAllReminderCompletions()).single;
        expect(completion.uuid, '44444444-4444-4444-8444-444444444444');
      });

      test('a legacy document takes minted identities at insert (D9)',
          () async {
        // Format 5 is the newest document that carries no uuid at all: every
        // row arrives anonymous, and the insert is the moment an identity
        // first exists for it.
        await repository
            .restore(await repository.parseExport(_jsonOf(validDocument(
          formatVersion: 5,
        ))));
        for (final event in await database.getAllTrackingEvents()) {
          expect(isUuid(event.uuid), isTrue);
          expect(event.updatedAt, greaterThan(db_const.phaseAStampSentinel));
        }
        for (final reminder in await database.getAllCustomReminders()) {
          expect(isUuid(reminder.uuid), isTrue);
        }
        for (final completion in await database.getAllReminderCompletions()) {
          expect(isUuid(completion.uuid), isTrue);
        }
      });
    });

    // B33 Part 1: a one-shot is `frequency: "one_time"` **plus** a day. The
    // pairing is enforced at the boundary (write-strict), because a restore is a
    // one-shot operation: refusing a file is recoverable, restoring a reminder
    // that fires the moment it lands is not (D-R5, D-R8).
    group('the one-shot date (B33, format 5)', () {
      Map<String, dynamic> oneShotRow({
        String? frequency = 'one_time',
        Object? frequencyDate = '2026-12-15',
      }) =>
          <String, dynamic>{
            'id': 1,
            'label': 'Première vitamine K',
            'subtypeValue': 'vitamine_k',
            'frequency': frequency,
            'intervalDays': null,
            if (frequencyDate != null) 'frequencyDate': frequencyDate,
          };

      test('a one-shot restores with its occurrence date', () async {
        final parsed = await repository.parseExport(_jsonOf(validDocument(
          formatVersion: 5,
          customReminders: [oneShotRow()],
        )));
        await repository.restore(parsed);

        final restored = (await database.getAllCustomReminders()).single;
        expect(restored.frequency, 'one_time');
        expect(restored.frequencyDate, '2026-12-15');
      });

      test('an older file leaves the column null — no reminder was a one-shot',
          () async {
        final parsed = await repository.parseExport(_jsonOf(validDocument(
          formatVersion: 4,
          customReminders: [
            oneShotRow(frequency: 'daily', frequencyDate: null)
          ],
        )));
        await repository.restore(parsed);

        final restored = (await database.getAllCustomReminders()).single;
        expect(restored.frequencyDate, isNull);
      });

      test('a one_time without a date is refused, and nothing is written',
          () async {
        await expectRejected(
          document: validDocument(
            formatVersion: 5,
            customReminders: [oneShotRow(frequencyDate: null)],
          ),
          reason: ImportRejectionReason.invalidRow,
          section: 'customReminders',
        );
      });

      test('a one_time with a day that does not exist is refused', () async {
        await expectRejected(
          document: validDocument(
            formatVersion: 5,
            customReminders: [oneShotRow(frequencyDate: '2026-02-30')],
          ),
          reason: ImportRejectionReason.invalidRow,
          section: 'customReminders',
        );
      });

      test('an occurrence date on a recurring reminder is refused', () async {
        // D-R5's exclusivity at the boundary: `frequency_date` belongs to
        // `one_time` alone. Restoring the mismatch would leave a row whose
        // meaning depends on which column a future reader happens to trust.
        await expectRejected(
          document: validDocument(
            formatVersion: 5,
            customReminders: [oneShotRow(frequency: 'daily')],
          ),
          reason: ImportRejectionReason.invalidRow,
          section: 'customReminders',
        );
      });
    });

    group('appSettings (format 4, item 12)', () {
      test('restores the opt-in and the time of day', () async {
        final parsed = await repository.parseExport(_jsonOf(
          validDocument(formatVersion: 4, appSettings: _nightNotifications),
        ));
        expect(parsed.appSettings, hasLength(2));

        final counts = await repository.restore(parsed);

        expect(counts.appSettings, 2);
        final stored = {
          for (final row in await database.getAllAppSettings())
            row.key: row.value,
        };
        expect(stored, {
          'notifications_opt_in': '1',
          'notification_time_of_day': '20:00',
        });
      });

      test('a restore replaces preferences instead of merging them', () async {
        // The parent opted in on the old phone and turned it off on this one:
        // restoring must not resurrect an opt-in the current install refused.
        await repository.restore(await repository.parseExport(_jsonOf(
          validDocument(formatVersion: 4, appSettings: _nightNotifications),
        )));
        expect((await database.getAllAppSettings()), hasLength(2));

        await repository.restore(await repository.parseExport(_jsonOf(
          validDocument(formatVersion: 4, appSettings: const [
            {'key': 'notifications_opt_in', 'value': '0'},
          ]),
        )));

        final rows = await database.getAllAppSettings();
        expect(rows, hasLength(1));
        expect(rows.single.key, 'notifications_opt_in');
        expect(rows.single.value, '0');
      });

      test('a format-3 document restores with no preference rows', () async {
        // The backup predates item 12: absent means empty, never "missing
        // table" — refusing it would make every pre-1.3.0 backup useless.
        final parsed = await repository
            .parseExport(_jsonOf(validDocument(formatVersion: 3)));

        expect(parsed.appSettings, isEmpty);
        final counts = await repository.restore(parsed);
        expect(counts.appSettings, 0);
      });

      test('rejects a key this build has no value format for', () async {
        await expectRejected(
          document: validDocument(formatVersion: 4, appSettings: const [
            {'key': 'theme', 'value': 'dark'},
          ]),
          reason: ImportRejectionReason.invalidRow,
          section: 'appSettings',
        );
      });

      test('rejects a notification time that is not HH:mm', () async {
        // '8:00' would parse as hour 8 minute 0 and *look* right; '0830'
        // parses as the integer 830 and schedules a time that does not exist.
        for (final value in const ['8:00', '0830', '24:00', '09:5', '']) {
          await expectRejected(
            document: validDocument(formatVersion: 4, appSettings: [
              {'key': 'notification_time_of_day', 'value': value},
            ]),
            reason: ImportRejectionReason.invalidRow,
            section: 'appSettings',
          );
        }
      });

      test('rejects an opt-in that is neither 0 nor 1', () async {
        await expectRejected(
          document: validDocument(formatVersion: 4, appSettings: const [
            {'key': 'notifications_opt_in', 'value': 'true'},
          ]),
          reason: ImportRejectionReason.invalidRow,
          section: 'appSettings',
        );
      });

      test('rejects the same key twice', () async {
        // `key` is the primary key; a duplicate means the last write would win
        // silently, which is precisely what a backup must not do.
        await expectRejected(
          document: validDocument(formatVersion: 4, appSettings: const [
            {'key': 'notifications_opt_in', 'value': '1'},
            {'key': 'notifications_opt_in', 'value': '0'},
          ]),
          reason: ImportRejectionReason.invalidRow,
          section: 'appSettings',
        );
      });

      test('rejects a declared count that disagrees with the rows', () async {
        await expectRejected(
          document: validDocument(
            formatVersion: 4,
            appSettings: _nightNotifications,
            counts: <String, dynamic>{
              'babyProfiles': 1,
              'trackingEvents': 1,
              'customReminders': 1,
              'reminderSettings': 1,
              'reminderDismissals': 1,
              'measurements': 0,
              'reminderCompletions': 0,
              'appSettings': 9,
            },
          ),
          reason: ImportRejectionReason.countsMismatch,
          section: 'appSettings',
        );
      });
    });

    test('notes are stored as ciphertext again, decrypting to the file text',
        () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument()));

      await repository.restore(parsed);

      final stored = (await database.getAllTrackingEvents()).single;
      // The fake writes 'enc:…' — proving the plaintext never reached the row.
      expect(stored.notes, startsWith('enc:'));
      expect(encryption.decrypt(stored.notes), '100 ml vers 8h');
    });

    test('a fresh database continues its numbering after the restored ids',
        () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        trackingEvents: [
          <String, dynamic>{
            'id': 41,
            'type': 'miam',
            'timestampEpochSeconds': 1700000000,
          },
          <String, dynamic>{
            'id': 42,
            'type': 'dodo',
            'timestampEpochSeconds': 1700000100,
          },
        ],
      )));

      await repository.restore(parsed);
      final nextId = await database.insertEvent(TrackingEventsCompanion.insert(
        unit: 'ml',
        type: 'caca',
        timestamp: DateTime.utc(2024, 2, 2),
        uuid: newUuid(),
        updatedAt: rowStamp(),
      ));

      expect(nextId, 43);
    });

    test(
        'a database that already used a higher id never reuses or collides: '
        'sqlite_sequence is monotonic, not restored', () async {
      await database.insertEvent(TrackingEventsCompanion.insert(
        unit: 'ml',
        id: const Value(900),
        type: 'miam',
        timestamp: DateTime.utc(2024, 1, 1),
        uuid: newUuid(),
        updatedAt: rowStamp(),
      ));
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        trackingEvents: [
          <String, dynamic>{
            'id': 2,
            'type': 'dodo',
            'timestampEpochSeconds': 1700000000,
          },
        ],
      )));

      await repository.restore(parsed);
      final nextId = await database.insertEvent(TrackingEventsCompanion.insert(
        unit: 'ml',
        type: 'caca',
        timestamp: DateTime.utc(2024, 2, 2),
        uuid: newUuid(),
        updatedAt: rowStamp(),
      ));

      // DELETE FROM does not reset sqlite_sequence, so the counter keeps the
      // highest id this device ever used rather than the file's.
      expect(nextId, greaterThan(900));
      expect((await database.getAllTrackingEvents()).map((row) => row.id),
          contains(nextId));
    });

    test('promotes the oldest profile when the file has none active', () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        babyProfiles: [
          <String, dynamic>{
            'id': 'b_late',
            'name': 'Grand',
            'birthDateEpochMs': 1700000000000,
            'isActive': false,
          },
          <String, dynamic>{
            'id': 'b_early',
            'name': 'Ainé',
            'birthDateEpochMs': 1600000000000,
            'isActive': false,
          },
        ],
      )));

      await repository.restore(parsed);

      final active = await database.getActiveBabyProfile();
      expect(active?.id, 'b_early');
    });

    test('leaves an active profile alone', () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        babyProfiles: [
          <String, dynamic>{
            'id': 'b_late',
            'name': 'Grand',
            'birthDateEpochMs': 1700000000000,
            'isActive': true,
          },
          <String, dynamic>{
            'id': 'b_early',
            'name': 'Ainé',
            'birthDateEpochMs': 1600000000000,
            'isActive': false,
          },
        ],
      )));

      await repository.restore(parsed);

      expect((await database.getActiveBabyProfile())?.id, 'b_late');
    });

    test('a file with events and no profile restores without inventing one',
        () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        babyProfiles: const <dynamic>[],
        counts: const <String, dynamic>{
          'babyProfiles': 0,
          'trackingEvents': 1,
          'customReminders': 1,
          'reminderSettings': 1,
          'reminderDismissals': 1,
        },
      )));

      final counts = await repository.restore(parsed);

      expect(counts.babyProfiles, 0);
      expect(await database.getAllBabyProfiles(), isEmpty);
      expect((await database.getAllTrackingEvents()).length, 1);
    });

    test('orphans keep the babyId the file gave them', () async {
      final parsed = await repository.parseExport(_jsonOf(validDocument(
        trackingEvents: [
          <String, dynamic>{
            'id': 5,
            'type': 'miam',
            'timestampEpochSeconds': 1700000000,
            'babyId': 'baby_of_deleted_child',
          },
        ],
      )));

      await repository.restore(parsed);

      expect((await database.getAllTrackingEvents()).single.babyId,
          'baby_of_deleted_child');
    });

    test('a write the database itself rejects rolls the whole restore back',
        () async {
      await repository
          .restore(await repository.parseExport(_jsonOf(validDocument())));
      final before = await _allCounts(database);
      expect(before['trackingEvents'], 1);

      // A ParsedExport built by hand, bypassing the parser, so the *database*
      // rejects the label (withLength(max: 60)) after the deletes have run.
      final impossible = ParsedExport(
        formatVersion: 5,
        babyProfiles: [
          const ImportedBabyProfile(
            id: 'newborn',
            name: 'Nouveau',
            birthDateEpochMs: 1700000000000,
            isActive: true,
          ),
        ],
        trackingEvents: [
          ImportedTrackingEvent(
            id: 77,
            type: 'miam',
            timestamp: DateTime.utc(2024, 3, 3),
            duration: null,
            subtype: 'natural',
            notes: 'note qui ne survivra pas',
            wasteType: null,
            color: null,
            texture: null,
            babyId: 'newborn',
            quantity: null,
            unit: QuantityUnit.ml,
          ),
        ],
        customReminders: [
          ImportedCustomReminder(
            id: 1,
            label: 'x' * 200,
            subtypeValue: 'vitamine_d',
            frequency: 'daily',
            intervalDays: null,
            frequencyDate: null,
            babyId: '',
            completionSource: 'from_events',
          ),
        ],
        reminderSettings: const [
          ImportedReminderSetting(babyId: '', itemId: 'miam', enabled: false),
        ],
        reminderDismissals: const [],
      );

      await expectLater(repository.restore(impossible), throwsA(anything));

      expect(
        await _allCounts(database),
        before,
        reason: 'a half-applied restore must not exist',
      );
      expect((await database.getAllBabyProfiles()).map((row) => row.id),
          isNot(contains('newborn')));
    });
  });

  // B33 (format 5): the rest of the settings row. A backup that restored
  // `enabled` and the hour but dropped the nickname, the rhythm, the end and the
  // removal would hand back a tuned installation as four stock reminders — the
  // quiet kind of data loss, so each key is pinned here on the way in.
  group('the B33 overrides (format 5)', () {
    Future<List<ReminderSetting>> restore(
        List<Map<String, Object?>> settings) async {
      final source = _openDatabase();
      addTearDown(source.close);
      final repository =
          ImportRepositoryImpl(database: source, encryption: _FakeEncryption());
      await repository.restore(await repository.parseExport(_jsonOf(
        validDocument(formatVersion: 5, reminderSettings: settings),
      )));
      return source.getAllReminderSettings();
    }

    test('the whole row restores: name, rhythm, end, removal', () async {
      final rows = await restore([
        {
          'babyId': 'baby_1',
          'itemId': 'vitamine_d',
          'enabled': false,
          'label': 'les gouttes',
          'frequency': 'every_n_days',
          'intervalDays': 2,
          'endDate': '2027-03-14',
        },
        {
          'babyId': 'baby_1',
          'itemId': 'vitamine_k1',
          'enabled': true,
          'frequency': 'one_time',
          'frequencyDate': '2027-01-08',
        },
        {
          'babyId': 'baby_1',
          'itemId': 'eye_cleaning',
          'enabled': true,
          'endAgeMonths': 8,
          'removed': true,
        },
      ]);

      final byItem = {for (final row in rows) row.itemId: row};
      expect(byItem['vitamine_d']!.label, 'les gouttes');
      expect(byItem['vitamine_d']!.frequency, 'every_n_days');
      expect(byItem['vitamine_d']!.intervalDays, 2);
      expect(byItem['vitamine_d']!.endDate, '2027-03-14');
      expect(byItem['vitamine_k1']!.frequency, 'one_time');
      expect(byItem['vitamine_k1']!.frequencyDate, '2027-01-08');
      expect(byItem['eye_cleaning']!.endAgeMonths, 8);
      expect(byItem['eye_cleaning']!.removed, isTrue,
          reason:
              'a restore that lost the removal would put a reminder the parent '
              'took away back on the schedule');
    });

    test('a file from before format 5 loses nothing it never had', () async {
      final source = _openDatabase();
      addTearDown(source.close);
      final repository =
          ImportRepositoryImpl(database: source, encryption: _FakeEncryption());
      await repository.restore(await repository.parseExport(_jsonOf(
        validDocument(formatVersion: 4, reminderSettings: [
          {'babyId': 'baby_1', 'itemId': 'eye_cleaning', 'enabled': true},
        ]),
      )));

      // Not `.single`: restoring a format-4 document replays the B6 vitamin D seed
      // (M2), so the document's own row is picked by item id.
      final row = (await source.getAllReminderSettings())
          .firstWhere((r) => r.itemId == 'eye_cleaning');
      expect(row.removed, isFalse);
      expect(row.frequency, isNull);
      expect(row.endDate, isNull);
    });

    test('a row that ends twice is refused', () async {
      final repository = ImportRepositoryImpl(
          database: _openDatabase(), encryption: _FakeEncryption());
      final document = _jsonOf(validDocument(
        formatVersion: 5,
        reminderSettings: [
          {
            'babyId': 'baby_1',
            'itemId': 'eye_cleaning',
            'enabled': true,
            'endDate': '2027-03-14',
            'endAgeMonths': 8,
          },
        ],
      ));
      // The refusal belongs to the parse, which runs in its own isolate, so the
      // whole read is inside the expectation: a document rejected before `restore`
      // is the same outcome for the parent.
      await expectLater(
        () async => repository.restore(await repository.parseExport(document)),
        throwsA(isA<ImportFormatException>()),
      );
    });

    test('an end on a one-shot is refused', () async {
      final repository = ImportRepositoryImpl(
          database: _openDatabase(), encryption: _FakeEncryption());
      final document = _jsonOf(validDocument(
        formatVersion: 5,
        reminderSettings: [
          {
            'babyId': 'baby_1',
            'itemId': 'eye_cleaning',
            'enabled': true,
            'frequency': 'one_time',
            'frequencyDate': '2027-01-08',
            'endDate': '2027-03-14',
          },
        ],
      ));
      // The refusal belongs to the parse, which runs in its own isolate, so the
      // whole read is inside the expectation: a document rejected before `restore`
      // is the same outcome for the parent.
      await expectLater(
        () async => repository.restore(await repository.parseExport(document)),
        throwsA(isA<ImportFormatException>()),
      );
    });

    test('an out-of-range end age is refused', () async {
      final repository = ImportRepositoryImpl(
          database: _openDatabase(), encryption: _FakeEncryption());
      final document = _jsonOf(validDocument(
        formatVersion: 5,
        reminderSettings: [
          {
            'babyId': 'baby_1',
            'itemId': 'eye_cleaning',
            'enabled': true,
            'endAgeMonths': 181,
          },
        ],
      ));
      // The refusal belongs to the parse, which runs in its own isolate, so the
      // whole read is inside the expectation: a document rejected before `restore`
      // is the same outcome for the parent.
      await expectLater(
        () async => repository.restore(await repository.parseExport(document)),
        throwsA(isA<ImportFormatException>()),
      );
    });
  });
}

/// Drops the fields that legitimately differ between two exports (clock,
/// appVersion) so the rest can be compared as data.
Object _withoutVolatileFields(String document) {
  final decoded = jsonDecode(document) as Map<String, dynamic>;
  decoded.remove('exportedAt');
  decoded.remove('appVersion');
  return decoded;
}

/// Plain selects have no guaranteed order, so comparisons are id-keyed.
List<TrackingEvent> _sortedById(List<TrackingEvent> rows) =>
    [...rows]..sort((a, b) => a.id.compareTo(b.id));

/// Two profiles, three events (one with a note, one orphan, one diaper with
/// every column set), a custom reminder, its setting and a dismissal.
Future<void> _seedRichDatabase(
    AppDatabase database, EncryptionService encryption) async {
  final birth = 1700000000000;
  final timestamp = DateTime.fromMillisecondsSinceEpoch(birth, isUtc: true);
  await database.insertBabyProfile(BabyProfilesCompanion.insert(
    id: 'baby_1',
    name: 'Bébé Test',
    birthDate: birth,
    isActive: const Value(true),
    updatedAt: rowStamp(),
  ));
  await database.insertBabyProfile(BabyProfilesCompanion.insert(
    id: 'baby_2',
    name: 'Deuxième',
    birthDate: birth + 1000,
    isActive: const Value(false),
    updatedAt: rowStamp(),
  ));
  await database.insertEvent(TrackingEventsCompanion.insert(
    unit: 'ml',
    id: const Value(11),
    type: 'miam',
    timestamp: timestamp,
    subtype: const Value('natural'),
    notes: Value(encryption.encrypt('100 ml vers 8h')),
    babyId: const Value('baby_1'),
    quantity: const Value(100),
    uuid: newUuid(),
    updatedAt: rowStamp(),
  ));
  await database.insertEvent(TrackingEventsCompanion.insert(
    unit: 'ml',
    id: const Value(12),
    type: 'caca',
    timestamp: timestamp,
    wasteType: const Value('caca'),
    color: const Value('meconium'),
    texture: const Value('pateuse'),
    babyId: const Value('baby_2'),
    uuid: newUuid(),
    updatedAt: rowStamp(),
  ));
  await database.insertEvent(TrackingEventsCompanion.insert(
    unit: 'min',
    id: const Value(13),
    type: 'dodo',
    timestamp: timestamp,
    duration: const Value(50),
    babyId: const Value('baby_ghost'),
    uuid: newUuid(),
    updatedAt: rowStamp(),
  ));
  await database.into(database.customReminders).insert(
        CustomRemindersCompanion.insert(
          id: const Value(4),
          label: 'Nettoyage nez du soir',
          subtypeValue: const Value('nettoyage_nez'),
          frequency: 'every_n_days',
          intervalDays: const Value(2),
          frequencyDate: const Value(null),
          uuid: newUuid(),
          updatedAt: rowStamp(),
        ),
      );
  // Recall notice for a detached scope (M4): the scope needs to be re-mounted.
  // `manual` and maintain the scope.
  await database.into(database.customReminders).insert(
        CustomRemindersCompanion.insert(
          id: const Value(5),
          babyId: const Value('baby_1'),
          label: 'Vitamine du soir',
          subtypeValue: const Value(null),
          completionSource: const Value('manual'),
          frequency: 'weekly',
          uuid: newUuid(),
          updatedAt: rowStamp(),
        ),
      );
  await database.into(database.reminderSettings).insert(
        ReminderSettingsCompanion.insert(
            itemId: 'custom_4', enabled: true, updatedAt: rowStamp()),
      );
  await database.into(database.reminderSettings).insert(
        ReminderSettingsCompanion.insert(
            itemId: 'vitamine_k', enabled: false, updatedAt: rowStamp()),
      );
  await database.into(database.reminderSettings).insert(
        ReminderSettingsCompanion.insert(
          babyId: const Value('baby_1'),
          itemId: 'custom_5',
          enabled: true,
          updatedAt: rowStamp(),
        ),
      );
  await database.into(database.reminderDismissals).insert(
        ReminderDismissalsCompanion.insert(
          itemId: 'vitamine_d',
          dismissedAt: timestamp,
          updatedAt: rowStamp(),
        ),
      );
  await database.into(database.measurements).insert(
        MeasurementsCompanion.insert(
          id: const Value(101),
          babyId: const Value('baby_1'),
          kind: 'poids',
          value: encryption.encrypt('3400'),
          unit: 'g',
          recordedAt: timestamp,
          notes: Value(encryption.encrypt('Première pesée')),
          uuid: newUuid(),
          updatedAt: rowStamp(),
        ),
      );
  await database.into(database.measurements).insert(
        MeasurementsCompanion.insert(
          id: const Value(102),
          babyId: const Value('baby_2'),
          kind: 'taille',
          value: encryption.encrypt('48'),
          unit: 'cm',
          recordedAt: timestamp,
          uuid: newUuid(),
          updatedAt: rowStamp(),
        ),
      );
  await database.into(database.reminderCompletions).insert(
        ReminderCompletionsCompanion.insert(
          itemId: 'custom_4',
          completedAt: timestamp,
          uuid: newUuid(),
        ),
      );
  await database.into(database.reminderCompletions).insert(
        ReminderCompletionsCompanion.insert(
          babyId: const Value('baby_1'),
          itemId: 'custom_5',
          completedAt: timestamp,
          uuid: newUuid(),
        ),
      );
  // The second tap on the same item, one day later — the append-only journal
  // really does hold the same (babyId, itemId) twice, and a backup of any
  // family that used a daily reminder for more than a day contains that pair.
  await database.into(database.reminderCompletions).insert(
        ReminderCompletionsCompanion.insert(
          babyId: const Value('baby_1'),
          itemId: 'custom_5',
          completedAt: timestamp.add(const Duration(days: 1)),
          uuid: newUuid(),
        ),
      );
  // The notification preferences (format 4, item 12): exported plaintext,
  // restored plaintext, and part of the byte-for-byte round trip.
  await database.into(database.appSettings).insert(
        AppSettingsCompanion.insert(
          key: 'notifications_opt_in',
          value: '1',
        ),
      );
  await database.into(database.appSettings).insert(
        AppSettingsCompanion.insert(
          key: 'notification_time_of_day',
          value: '20:00',
        ),
      );
}
