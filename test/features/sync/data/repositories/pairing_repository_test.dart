/// The pairing store's merge semantics, pinned against QR pairing plan D-8.
///
/// `savePairing` must merge, not replace: a re-pair over the legacy multicast
/// path carries no endpoint and must not wipe a QR-stored one — and
/// `markSynced` must carry the endpoint through, or the first successful sync
/// would drop it and re-open exactly the gap D-8 closes.
library;

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/data/repositories/pairing_repository_impl.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';

/// An in-memory [FlutterSecureStorage]: the three methods the pairing store
/// touches are backed by a map, dispatched by member name; anything else
/// fails loudly. A signature-matching fake cannot name the option types
/// (`AppleOptions` & co are not exported by the package), so dispatching on
/// [Invocation.memberName] is the honest shape.
class _InMemorySecureStorage implements FlutterSecureStorage {
  final Map<String, String> _values = <String, String>{};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String?;
    switch (invocation.memberName) {
      case #read:
        return key == null ? null : Future<String?>.value(_values[key]);
      case #write:
        if (key != null) {
          final value = invocation.namedArguments[#value] as String?;
          if (value == null) {
            _values.remove(key);
          } else {
            _values[key] = value;
          }
        }
        return Future<void>.value();
      case #delete:
        if (key != null) _values.remove(key);
        return Future<void>.value();
      default:
        return super.noSuchMethod(invocation);
    }
  }
}

const String _deviceId = '11111111-1111-4111-8111-111111111111';

PeerPairing _pairing({PeerEndpoint? endpoint}) => PeerPairing(
      deviceId: _deviceId,
      label: 'Host',
      syncKeyBase64: base64Encode(List<int>.filled(32, 7)),
      pairedAtUtc: DateTime.utc(2026, 12, 14),
      endpoint: endpoint,
    );

void main() {
  group('PairingRepositoryImpl endpoint merge', () {
    late PairingRepositoryImpl repository;

    setUp(() {
      repository =
          PairingRepositoryImpl(secureStorage: _InMemorySecureStorage());
    });

    test(
        'savePairing keeps a stored endpoint when the incoming pairing has none',
        () async {
      await repository.savePairing(_pairing(
        endpoint: const PeerEndpoint(host: '192.168.1.10', port: 42892),
      ));
      // A re-pair over the legacy multicast path: same device, no endpoint.
      await repository.savePairing(_pairing());

      final stored = await repository.pairingFor(_deviceId);
      expect(stored, isNotNull);
      expect(stored!.endpoint, isNotNull);
      expect(stored.endpoint!.host, '192.168.1.10');
      expect(stored.endpoint!.port, 42892);
    });

    test('savePairing lets an incoming endpoint win', () async {
      await repository.savePairing(_pairing(
        endpoint: const PeerEndpoint(host: '192.168.1.10', port: 42892),
      ));
      await repository.savePairing(_pairing(
        endpoint: const PeerEndpoint(host: '192.168.1.11', port: 42892),
      ));

      final stored = await repository.pairingFor(_deviceId);
      expect(stored!.endpoint!.host, '192.168.1.11');
    });

    test('markSynced preserves a stored endpoint', () async {
      await repository.savePairing(_pairing(
        endpoint: const PeerEndpoint(host: '192.168.1.10', port: 42892),
      ));
      await repository.markSynced(_deviceId, DateTime.utc(2026, 12, 15));

      final stored = await repository.pairingFor(_deviceId);
      expect(stored!.endpoint, isNotNull);
      expect(stored.endpoint!.port, 42892);
      expect(stored.lastSyncUtc, DateTime.utc(2026, 12, 15));
    });

    test('a legacy pairing (no endpoint) still round-trips through the store',
        () async {
      await repository.savePairing(_pairing());
      final stored = await repository.pairingFor(_deviceId);
      expect(stored, isNotNull);
      expect(stored!.endpoint, isNull);
    });
  });
}
