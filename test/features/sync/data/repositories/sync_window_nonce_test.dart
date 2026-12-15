/// The D-2 window-nonce gate and the D-3 host announcement, over the in-memory
/// wire: a joiner that echoes the host's current-window nonce pairs, a stale
/// nonce is inert, a re-sync hello (no nonce) passes, and the host emits the
/// QR-window event with the nonce, the bound port and the candidate addresses.
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:mamadera/features/sync/domain/host_address_selection.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';
import 'package:mamadera/features/sync/domain/qr_payload.dart';

import '../../support/memory_pipe.dart';
import '../../support/session_rig.dart';

/// A [NetworkInterface] fixture: the two members the address selection reads,
/// with anything else failing loudly through [Object.noSuchMethod] — the same
/// trick `host_address_selection_test.dart` uses, so the host announcement can
/// be asserted on a known address without the real network stack.
class _FakeInterface implements NetworkInterface {
  _FakeInterface(this.name, this.addresses);

  @override
  final String name;
  @override
  final List<InternetAddress> addresses;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('window-nonce gate (D-2)', () {
    test('a joiner that echoes the current window nonce pairs', () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
      final hostSession = await rig.hostRepository.hostPairing();
      final hostLog = rig.track(hostSession!);

      // The host announces its window; the nonce it carries is what a QR would
      // encode, so the round-trip reads it from the announcement rather than
      // guessing it.
      final listening = await hostLog.waitFor(
        (event) => event is SessionListening,
        description: 'the listening announcement',
      );
      final nonce = (listening as SessionListening).nonce;

      final joinerSession = await rig.joinerRepository
          .joinPairing(testEndpoint, windowNonce: nonce);
      final joinerLog = rig.track(joinerSession!);

      await hostLog.waitFor(isCodePrompt, description: 'the code prompt');
      await joinerLog.waitFor(isCodePrompt, description: 'the code prompt');
      await hostSession.confirmCode();
      await joinerSession.confirmCode();

      expect(
        await hostLog.terminal(),
        isA<SessionFinished>()
            .having((e) => e.outcome, 'outcome', SyncSessionOutcome.paired),
      );
      expect(rig.hostPairings.savePairingCalls, hasLength(1));
    });

    test('a stale window nonce is inert: refused, nothing stored', () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
      final hostSession = await rig.hostRepository.hostPairing();
      final hostLog = rig.track(hostSession!);
      await hostLog.waitFor(
        (event) => event is SessionListening,
        description: 'the listening announcement',
      );

      // A QR photographed from an earlier window carries that window's nonce;
      // it must die here, never as a silent dead session.
      final joinerSession = await rig.joinerRepository
          .joinPairing(testEndpoint, windowNonce: 'stale-window-nonce');
      rig.track(joinerSession!);

      expect(
        await hostLog.terminal(),
        isA<SessionFailed>().having(
          (e) => e.reason,
          'reason',
          SyncFailureReason.windowNonceExpired,
        ),
      );
      expect(rig.hostPairings.savePairingCalls, isEmpty);
    });

    test('a re-sync hello carries no nonce and passes the host gate', () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
      // Both sides hold the same key for each other, so the sync MAC verifies.
      await rig.hostPairings.savePairing(testPairing(joinerUuid));
      await rig.joinerPairings.savePairing(testPairing(hostUuid));

      final hostSession = await rig.hostRepository.hostSync(
        testPairing(joinerUuid),
        () async => '{"fake":"doc"}',
      );
      final joinerSession = await rig.joinerRepository.joinSync(
        testPairing(hostUuid),
        testEndpoint,
        () async => '{"fake":"doc"}',
      );
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);
      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      // The joiner's sync hello carries windowNonce == null; the gate is
      // pairing-mode-scoped, so it must not reject it — an unconditional check
      // would break exactly the path the stable port exists for.
      expect(
        await joinerLog.terminal(),
        isA<SessionFinished>().having(
          (e) => e.outcome,
          'outcome',
          SyncSessionOutcome.documentDelivered,
        ),
      );
      expect(
        await hostLog.terminal(),
        isA<SessionFinished>().having(
          (e) => e.outcome,
          'outcome',
          SyncSessionOutcome.documentDelivered,
        ),
      );
    });
  });

  group('host announcement (D-3)', () {
    test('SessionListening carries the nonce, the bound port and the addresses',
        () async {
      final pairings = FakePairingRepository(
        identity: const LocalDeviceIdentity(deviceId: hostUuid, label: 'Host'),
      );
      final network = FakeNetwork();
      final discovery = FakeDiscovery();
      final selector = HostAddressSelector(
        interfaceLister: ({
          InternetAddressType? type,
          bool? includeLoopback,
          bool? includeLinkLocal,
        }) async => <NetworkInterface>[
          _FakeInterface(
            'en0',
            <InternetAddress>[
              InternetAddress('192.168.1.10',
                  type: InternetAddressType.IPv4),
            ],
          ),
        ],
      );
      final repository = SyncRepositoryImpl(
        pairings: pairings,
        discovery: discovery,
        transport: network,
        random: Random(7),
        addressSelector: selector,
      );

      final session = await repository.hostPairing();
      expect(session, isNotNull);
      final log = SessionEventLog(session!);
      addTearDown(log.dispose);
      addTearDown(session.abort);

      final listening = await log.waitFor(
        (event) => event is SessionListening,
        description: 'the listening announcement',
      );
      final event = listening as SessionListening;
      // FakeNetwork's listener is fixed on this port.
      expect(event.port, 42000);
      expect(event.nonce, isNotEmpty);
      expect(event.nonce.length, lessThanOrEqualTo(qrNonceMaxLength));
      expect(event.addresses, <String>['192.168.1.10']);
      expect(event.expiresAtUtc, isA<DateTime>());
    });
  });
}