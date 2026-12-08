/// The D-B8 boundary, as a test: **the peer list never appears in an export
/// document.**
///
/// Pairings live in `flutter_secure_storage`, never in drift, and the export
/// reads drift — so the guarantee is structural today. This test is the pin
/// that keeps it structural: if someone later adds a pairings table to the
/// schema, or hands the export document a "sync" section, the key-set and
/// schema assertions below fail, and the privacy question the plan raised
/// ("a peer list inside a backup file leaks that two devices ever met") comes
/// back to the table where it can be decided.
library;

import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/encryption_service.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/features/export/data/repositories/export_repository_impl.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';

import '../support/memory_pipe.dart';

/// The exact top-level sections a format-6 document carries. Anything else —
/// `pairings`, `peers`, `sync` — is a regression, not an addition.
const Set<String> _expectedSections = {
  'exportFormatVersion',
  'generator',
  'appVersion',
  'databaseSchemaVersion',
  'exportedAt',
  'counts',
  'babyProfiles',
  'trackingEvents',
  'customReminders',
  'reminderSettings',
  'reminderDismissals',
  'measurements',
  'reminderCompletions',
  'appSettings',
};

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

void main() {
  late AppDatabase database;
  late ExportRepositoryImpl exporter;

  setUp(() {
    database = AppDatabase(LazyDatabase(NativeDatabase.memory));
    addTearDown(database.close);
    exporter = ExportRepositoryImpl(
      database: database,
      encryption: _FakeEncryption(),
    );
  });

  test('the export document has exactly the known sections', () async {
    final doc = jsonDecode(await exporter.buildExportJson())
        as Map<String, dynamic>;

    expect(doc.keys.toSet(), _expectedSections);
    for (final key in doc.keys) {
      expect(
        key.toLowerCase(),
        isNot(anyOf(contains('sync'), contains('pair'), contains('peer'))),
        reason: 'a "$key" section in an export is a privacy regression',
      );
    }
    final counts = doc['counts'] as Map<String, dynamic>;
    expect(
      counts.keys.map((k) => k.toLowerCase()),
      isNot(anyOf(anyElement(contains('sync')), anyElement(contains('pair')))),
    );
  });

  test('the schema holds no table a peer list could live in', () {
    final names =
        database.allTables.map((info) => info.actualTableName).toList();

    expect(names, isNotEmpty, reason: 'the fixture must have a real schema');
    for (final name in names) {
      expect(
        name.toLowerCase(),
        isNot(anyOf(contains('sync'), contains('pair'), contains('peer'))),
        reason: 'table "$name" would flow into the export by default',
      );
    }
  });

  test('pairing a device does not change the export, by one byte of content',
      () async {
    // The pairing store is the other half of the boundary: data written there
    // must be invisible to the export. Seed a pairing with a value that would
    // be unmistakable if it ever leaked, then compare the documents.
    // `exportedAt` is a timestamp: compare the documents without it, so the
    // assertion is about *content*, not about the clock.
    Map<String, dynamic> withoutTimestamp(String json) =>
        (jsonDecode(json) as Map<String, dynamic>)..remove('exportedAt');

    final before = await exporter.buildExportJson();

    final pairings = FakePairingRepository(
      identity: const LocalDeviceIdentity(
        deviceId: '11111111-1111-4111-8111-111111111111',
        label: 'Host',
      ),
    );
    await pairings.savePairing(
      PeerPairing(
        deviceId: '22222222-2222-4222-8222-222222222222',
        label: 'LEAK-CANARY-PEER',
        syncKeyBase64: 'LEAK-CANARY-KEY',
        pairedAtUtc: DateTime.utc(2026, 12, 6),
      ),
    );
    expect(await pairings.pairings(), hasLength(1), reason: 'seed landed');

    final after = await exporter.buildExportJson();

    expect(
      withoutTimestamp(after),
      withoutTimestamp(before),
      reason: 'the export must not read the pairing store',
    );
    expect(after, isNot(contains('LEAK-CANARY')));
  });
}
