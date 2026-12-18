/// The pairing record's endpoint field, pinned migration-safe.
///
/// A pairing stored before the endpoint existed (the legacy multicast path)
/// must still load — the record stays usable, just without an endpoint to
/// dial — and `copyWith` must carry the endpoint through `markSynced`, or the
/// first successful sync would drop a QR-stored endpoint and re-open exactly
/// the gap D-8 closes (QR pairing plan §2.2).
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';

const String _deviceId = '11111111-1111-4111-8111-111111111111';

PeerPairing _pairing({PeerEndpoint? endpoint}) => PeerPairing(
      deviceId: _deviceId,
      label: 'Host',
      syncKeyBase64: base64Encode(List<int>.filled(32, 7)),
      pairedAtUtc: DateTime.utc(2026, 12, 14),
      endpoint: endpoint,
    );

void main() {
  group('PeerPairing endpoint', () {
    test('an endpoint round-trips through toMap/fromMap', () {
      final pairing = _pairing(
        endpoint: const PeerEndpoint(host: '192.168.1.10', port: 42892),
      );
      final loaded = PeerPairing.fromMap(pairing.toMap());
      expect(loaded, isNotNull);
      expect(loaded!.endpoint, isNotNull);
      expect(loaded.endpoint!.host, '192.168.1.10');
      expect(loaded.endpoint!.port, 42892);
    });

    test('a legacy record with no endpoint still loads', () {
      // A record written before the endpoint field existed: no `endpoint` key
      // at all. It must load — the pairing stays usable, just dialable only
      // through the beacon sweep.
      final legacy = <String, Object?>{
        'deviceId': _deviceId,
        'label': 'Host',
        'syncKeyBase64': base64Encode(List<int>.filled(32, 7)),
        'pairedAtUtc': DateTime.utc(2026, 12, 14).toIso8601String(),
      };
      final loaded = PeerPairing.fromMap(legacy);
      expect(loaded, isNotNull);
      expect(loaded!.endpoint, isNull);
      expect(loaded.deviceId, _deviceId);
    });

    test('a corrupt endpoint drops to null without taking the pairing', () {
      final stored = _pairing(
        endpoint: const PeerEndpoint(host: '192.168.1.10', port: 42892),
      ).toMap();
      stored['endpoint'] = <String, Object?>{'host': '192.168.1.10', 'port': 0};
      final loaded = PeerPairing.fromMap(stored);
      expect(loaded, isNotNull);
      expect(loaded!.endpoint, isNull);
      expect(loaded.deviceId, _deviceId);
    });

    test('copyWith sets, keeps and clears the endpoint', () {
      final base = _pairing(
        endpoint: const PeerEndpoint(host: '192.168.1.10', port: 42892),
      );

      // markSynced's path: lastSyncUtc changes, the endpoint must survive.
      final synced = base.copyWith(lastSyncUtc: DateTime.utc(2026, 12, 15));
      expect(synced.endpoint, isNotNull);
      expect(synced.endpoint!.port, 42892);

      final replaced = base.copyWith(
        endpoint: const PeerEndpoint(host: '192.168.1.11', port: 50000),
      );
      expect(replaced.endpoint!.host, '192.168.1.11');

      final cleared = base.copyWith(clearEndpoint: true);
      expect(cleared.endpoint, isNull);
    });

    test('toMap omits the endpoint when there is none', () {
      // Omitted, not null-valued, so a record written by this build stays
      // byte-compatible with one that predates the field.
      final map = _pairing().toMap();
      expect(map.containsKey('endpoint'), isFalse);
    });
  });
}
