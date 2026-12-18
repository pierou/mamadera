/// The privacy regression the plan demands: while the feature is switched
/// off, no entry point of `SyncRepositoryImpl` may open a socket, bind a
/// listener, or send a discovery beacon — and the fakes count every one of
/// those calls, so "returns null" alone is not enough. The assertion is on
/// the transport's call counters, which is what the mandate wording
/// ("nothing advertises, browses, listens or connects") actually means.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/domain/repositories/sync_repository.dart';

import '../../support/memory_pipe.dart';

void main() {
  group('privacy guard: nothing runs while sync is switched off', () {
    late FakePairingRepository pairings;
    late FakeNetwork network;
    late FakeDiscovery discovery;
    late SyncRepositoryImpl repository;

    setUp(() {
      pairings = FakePairingRepository(
        identity: const LocalDeviceIdentity(
          deviceId: 'device-guard',
          label: 'Guard phone',
        ),
        enabled: false,
      );
      network = FakeNetwork();
      discovery = FakeDiscovery();
      repository = SyncRepositoryImpl(
        pairings: pairings,
        discovery: discovery,
        transport: network,
      );
    });

    test('browsePeers answers nothing and sweeps nothing while off', () async {
      final peers = await repository.browsePeers();

      expect(peers, isEmpty);
      expect(discovery.sweepCalls, 0);
      expect(network.listenCalls, 0);
      expect(network.connectCalls, 0);
    });

    test('nothing listens while sync is switched off', () async {
      final session = await repository.hostPairing();

      expect(session, isNull);
      expect(network.listenCalls, 0);
      expect(discovery.advertiseCalls, 0);
      expect(network.connectCalls, 0);
    });

    test('nothing connects while sync is switched off', () async {
      final session = await repository.joinPairing(_endpoint);

      expect(session, isNull);
      expect(network.connectCalls, 0);
      expect(network.listenCalls, 0);
      expect(discovery.advertiseCalls, 0);
    });

    test('the QR scan path connects nothing while sync is switched off',
        () async {
      // The joiner's scan flow (QR pairing plan D-6) ends in joinPairing with
      // the scanned window nonce — the new entry point the QR slice added. It
      // is unreachable while the feature is off, and even if it were reached,
      // the counters must stay at zero.
      final session =
          await repository.joinPairing(_endpoint, windowNonce: 'window-nonce');

      expect(session, isNull);
      expect(network.connectCalls, 0);
      expect(network.listenCalls, 0);
      expect(discovery.advertiseCalls, 0);
    });

    test('hostSync opens no listener while sync is switched off', () async {
      final session = await repository.hostSync(
        _pairing('device-peer'),
        () async => '{}',
      );

      expect(session, isNull);
      expect(network.listenCalls, 0);
      expect(discovery.advertiseCalls, 0);
      expect(network.connectCalls, 0);
    });

    test('joinSync opens no connection while sync is switched off', () async {
      final session = await repository.joinSync(
        _pairing('device-peer'),
        _endpoint,
        () async => '{}',
      );

      expect(session, isNull);
      expect(network.connectCalls, 0);
      expect(network.listenCalls, 0);
      expect(discovery.advertiseCalls, 0);
    });

    test('hostPairing does listen once sync is switched on', () async {
      await pairings.setSyncEnabled(enabled: true);

      final session = await repository.hostPairing();

      expect(session, isNotNull);
      expect(network.listenCalls, 1);
      expect(discovery.advertiseCalls, 1);
      expect(network.connectCalls, 0);

      // The session owns a listener and a window timer: stop it so the test
      // leaves nothing running. The events stream needs a listener first —
      // the session's own teardown closes that stream, and closing a stream
      // nobody ever listened to does not complete.
      final subscription = session!.events.listen((_) {});
      addTearDown(subscription.cancel);
      await session.abort();
      expect(session.isActive, isFalse);
    });
  });
}

const SyncEndpoint _endpoint = SyncEndpoint(host: 'memory.peer', port: 42000);

PeerPairing _pairing(String deviceId) => PeerPairing(
      deviceId: deviceId,
      label: 'Peer phone',
      syncKeyBase64: base64Encode(List<int>.filled(32, 7)),
      pairedAtUtc: DateTime.utc(2026, 12, 6),
    );
