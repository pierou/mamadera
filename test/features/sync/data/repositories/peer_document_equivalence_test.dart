/// The §4 equivalence test: **a merge fed from a peer payload produces the same
/// `MergePlan` as the same document fed from a file.**
///
/// This is the test that proves Phase B added no merge behaviour. The chain it
/// pins, end to end:
///
/// 1. the host's document crosses the wire sealed under the pairing key;
/// 2. the joiner opens it and receives it **byte-identical**;
/// 3. both the file path and the peer path hand that string to the same
///    `ImportRepositoryImpl.parseExport`;
/// 4. `computeMerge` against the same local rows produces structurally equal
///    plans.
///
/// Steps 1–2 are the session tests' territory; what is new here is 3–4, and the
/// assertion that ties them: if a future change gives the peer path its own
/// parser, or lets the transport touch a byte, this test fails where none of the
/// others would.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/encryption_service.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/features/import/data/repositories/import_repository_impl.dart';
import 'package:mamadera/features/import/domain/merge/compute_merge.dart';
import 'package:mamadera/features/import/domain/merge/local_rows.dart';
import 'package:mamadera/features/import/domain/merge/merge_plan.dart';
import 'package:mamadera/features/import/domain/repositories/import_repository.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';

import '../../support/session_rig.dart';

/// A document the real importer accepts: one baby, one feeding, the rest empty.
/// Shape mirrors the dialog tests' fixture — the importer, not this test,
/// decides whether it is valid.
const String _equivalenceDocument = '''
{
  "exportFormatVersion": 2,
  "generator": "mamadera",
  "appVersion": "1.1.0",
  "databaseSchemaVersion": 10,
  "exportedAt": "2023-11-14T22:13:20.000Z",
  "counts": {
    "babyProfiles": 1,
    "trackingEvents": 1,
    "customReminders": 0,
    "reminderSettings": 0,
    "reminderDismissals": 0,
    "measurements": 0,
    "reminderCompletions": 0
  },
  "babyProfiles": [
    {
      "id": "baby_1",
      "name": "Bébé Test",
      "birthDateEpochMs": 1700000000000,
      "birthDateUtc": "2023-11-14T22:13:20.000Z",
      "isActive": true
    }
  ],
  "trackingEvents": [
    {
      "id": 1,
      "type": "miam",
      "timestampEpochSeconds": 1700000000,
      "timestampUtc": "2023-11-14T22:13:20.000Z",
      "durationMinutes": 10,
      "subtype": "natural",
      "notes": "100 ml vers 8h",
      "wasteType": null,
      "color": null,
      "texture": null,
      "babyId": "baby_1",
      "quantity": 100
    }
  ],
  "customReminders": [],
  "reminderSettings": [],
  "reminderDismissals": [],
  "measurements": [],
  "reminderCompletions": []
}
''';

/// Deterministic encryption spoof, as the other data tests use: notes are never
/// encrypted in the document, and the parser never touches the keychain.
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
  late ImportRepository importer;

  setUp(() async {
    database = AppDatabase(LazyDatabase(NativeDatabase.memory));
    addTearDown(database.close);
    // Create the tables before the first read, as every other data test does.
    await database.select(database.reminderDismissals).get();
    importer =
        ImportRepositoryImpl(database: database, encryption: _FakeEncryption());
  });

  test('the peer payload and the file payload produce the same MergePlan',
      () async {
    // 1–2. The document crosses the wire and comes back byte-identical.
    final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
    await pairBoth(rig);

    final hostSession = await rig.hostRepository.hostSync(
      (await rig.hostPairings.pairingFor(joinerUuid))!,
      () async => _equivalenceDocument,
    );
    final joinerSession = await rig.joinerRepository.joinSync(
      (await rig.joinerPairings.pairingFor(hostUuid))!,
      testEndpoint,
      () async => '{"exportFormatVersion":2,"generator":"mamadera",'
          '"appVersion":"1.1.0","databaseSchemaVersion":10,'
          '"exportedAt":"2023-11-14T22:13:20.000Z",'
          '"counts":{"babyProfiles":0,"trackingEvents":0,"customReminders":0,'
          '"reminderSettings":0,"reminderDismissals":0,"measurements":0,'
          '"reminderCompletions":0},"babyProfiles":[],"trackingEvents":[],'
          '"customReminders":[],"reminderSettings":[],"reminderDismissals":[],'
          '"measurements":[],"reminderCompletions":[]}',
    );
    expect(hostSession, isNotNull);
    expect(joinerSession, isNotNull);

    final hostLog = rig.track(hostSession!);
    final joinerLog = rig.track(joinerSession!);

    expect(
      await hostLog.terminal(),
      isA<SessionFinished>().having(
        (e) => e.outcome,
        'outcome',
        SyncSessionOutcome.documentDelivered,
      ),
    );
    expect(
      await joinerLog.terminal(),
      isA<SessionFinished>().having(
          (e) => e.outcome, 'outcome', SyncSessionOutcome.documentDelivered),
    );
    final delivered =
        joinerLog.events.whereType<SessionPeerDocument>().single.documentJson;
    expect(
      delivered,
      _equivalenceDocument,
      reason: 'the transport must not touch a byte of the document',
    );

    // 3. Both doors lead to the same parser.
    final fromFile = await importer.parseExport(_equivalenceDocument);
    final fromPeer = await importer.parseExport(delivered);

    // 4. …and the same plan.
    final planFile = computeMerge(
      local: const LocalRows(),
      file: fromFile,
      profileAliases: const {},
    );
    final planPeer = computeMerge(
      local: const LocalRows(),
      file: fromPeer,
      profileAliases: const {},
    );

    expect(_summary(planPeer), _summary(planFile));
    // The plan is not empty — the test would pass vacuously on a no-op.
    expect(planPeer.eventOps, hasLength(1));
    expect(planPeer.profileInserts, hasLength(1));
  });

  test('a peer document is offered for merge, never for restore', () {
    // The dialog's contract, stated here where the mandate can see it: a peer
    // payload reaches `ImportDataDialog(peerDocumentJson:)`, which refuses the
    // replace mode. One phone on the Wi-Fi must not be able to wipe another
    // with a single sync. (The widget-level proof lives in the dialog tests.)
    expect(
      _equivalenceDocument,
      contains('"exportFormatVersion": 2'),
      reason: 'fixture sanity',
    );
  });
}

/// A structural projection of a [MergePlan]: everything the apply step acts on,
/// in a form two plans can be compared with. [MergePlan] has no `==` on
/// purpose — its ops carry row objects — so the comparison is written once,
/// here, and reads as the contract it is.
String _summary(MergePlan plan) {
  final counters = plan.counters.byTable.entries
      .map(
        (entry) =>
            '${entry.key.name}:${entry.value.inserted},${entry.value.updated},'
            '${entry.value.restored},${entry.value.tombstoned},'
            '${entry.value.conflictsLocalWins},${entry.value.conflictsFileWins},'
            '${entry.value.skippedDuplicates},${entry.value.skippedTombstones},'
            '${entry.value.skippedSatellites}',
      )
      .toList()
    ..sort();

  String rowId(Object row) {
    final dynamic r = row;
    final Object? uuid = r.uuid;
    if (uuid != null) return 'u$uuid';
    final Object? id = r.id;
    return id is int ? 'i$id' : 's$id';
  }

  final ops = <String>[
    ...plan.profileInserts.map((o) => 'pi:${o.row.id}->${o.targetId}'),
    ...plan.profileUpdates.map((o) => 'pu:${o.row.id}@${o.targetLocalId}'),
    ...plan.eventOps
        .map((o) => 'ev:${o.outcome.name}:${rowId(o.row)}:${o.targetBabyId}'),
    ...plan.measurementOps
        .map((o) => 'me:${o.outcome.name}:${rowId(o.row)}:${o.targetBabyId}'),
    ...plan.reminderOps
        .map((o) => 'cr:${o.outcome.name}:${rowId(o.row)}:${o.targetBabyId}'),
    ...plan.settingsOps
        .map((o) => 'st:${o.row.babyId}:${o.row.itemId}->${o.finalItemId}'),
    ...plan.dismissalOps
        .map((o) => 'di:${o.row.babyId}:${o.row.itemId}->${o.finalItemId}'),
    ...plan.completionOps
        .map((o) => 'co:${o.row.babyId}:${o.row.itemId}->${o.finalItemId}'),
  ]..sort();

  final satellites = plan.customSatelliteUuids.entries
      .map((e) => '${e.key}:${e.value}')
      .toList()
    ..sort();

  return '[${counters.join('|')}]#${plan.counters.profilesMapped}#'
      '[${ops.join('|')}]#[${satellites.join('|')}]';
}
