/// The session state machine over an in-memory socket pair: hello → ECDH →
/// code confirmation → MAC → meta → documents, driven twice (host side and
/// joiner side) through [FakeNetwork], asserting on the event streams.
///
/// Every test reaches a terminal event under a short timeout, so a stuck
/// session fails the test instead of hanging the suite (the pairing window is
/// three minutes and the frame timeout 45 s — far too long to wait on a bug).
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';
import 'package:mamadera/features/sync/domain/repositories/transport.dart';

import '../../support/memory_pipe.dart';
import '../../support/session_rig.dart';

void main() {
  group('pairing ceremony', () {
    test('pairing stores one pairing on each side and both codes match',
        () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);

      final hostSession = await rig.hostRepository.hostPairing();
      final joinerSession =
          await rig.joinerRepository.joinPairing(testEndpoint);
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      final hostCode = await hostLog.waitFor(
        isCodePrompt,
        description: 'the code prompt',
      );
      final joinerCode = await joinerLog.waitFor(
        isCodePrompt,
        description: 'the code prompt',
      );

      // The two screens show the same six digits — that is the whole
      // verification the parent performs.
      expect(
        (hostCode as SessionNeedsCodeConfirmation).shortCode,
        (joinerCode as SessionNeedsCodeConfirmation).shortCode,
      );
      expect(hostCode.shortCode, matches(RegExp(r'^\d{6}$')));

      await hostSession.confirmCode();
      await joinerSession.confirmCode();

      expect(
        await hostLog.waitFor(isPaired, description: 'SessionPaired'),
        isA<SessionPaired>(),
      );
      expect(
        await joinerLog.waitFor(isPaired, description: 'SessionPaired'),
        isA<SessionPaired>(),
      );

      expect(
        await hostLog.terminal(),
        isA<SessionFinished>()
            .having((e) => e.outcome, 'outcome', SyncSessionOutcome.paired),
      );
      expect(
        await joinerLog.terminal(),
        isA<SessionFinished>()
            .having((e) => e.outcome, 'outcome', SyncSessionOutcome.paired),
      );

      // Exactly one savePairing per side, and the key agreement over the fake
      // wire: both sides stored the same pairing key.
      expect(rig.hostPairings.savePairingCalls, hasLength(1));
      expect(rig.joinerPairings.savePairingCalls, hasLength(1));

      final hostStored = await rig.hostPairings.pairingFor(joinerUuid);
      final joinerStored = await rig.joinerPairings.pairingFor(hostUuid);
      expect(hostStored, isNotNull);
      expect(joinerStored, isNotNull);
      expect(hostStored!.syncKeyBase64, joinerStored!.syncKeyBase64);
    });

    test('a parent who says the codes do not match stores nothing', () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);

      final hostSession = await rig.hostRepository.hostPairing();
      final joinerSession =
          await rig.joinerRepository.joinPairing(testEndpoint);
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      await hostLog.waitFor(isCodePrompt, description: 'the code prompt');
      await joinerLog.waitFor(isCodePrompt, description: 'the code prompt');

      await joinerSession.declineCode();

      // The declining side fails with its own stated reason; the other side
      // fails because the peer refused. Neither is a crash.
      expect(
        await joinerLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.codeDeclined),
      );
      expect(await hostLog.terminal(), isA<SessionFailed>());

      // The verification working, not failing: nothing was stored anywhere.
      expect(await rig.hostPairings.pairings(), isEmpty);
      expect(await rig.joinerPairings.pairings(), isEmpty);
      expect(rig.hostPairings.savePairingCalls, isEmpty);
      expect(rig.joinerPairings.savePairingCalls, isEmpty);
    });

    test('the same device cannot pair with itself', () async {
      final rig = DeviceRig(hostId: sameUuid, joinerId: sameUuid);

      final hostSession = await rig.hostRepository.hostPairing();
      final joinerSession =
          await rig.joinerRepository.joinPairing(testEndpoint);
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      // The host sees its own device id in the peer's hello and refuses.
      expect(
        await hostLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.peerRejected),
      );
      expect(await joinerLog.terminal(), isA<SessionFailed>());

      expect(rig.hostPairings.savePairingCalls, isEmpty);
      expect(rig.joinerPairings.savePairingCalls, isEmpty);
    });

    test('frames split into single bytes still complete a pairing', () async {
      ByteAtATimePipe? hostWrapper;
      final network = FakeNetwork(
        wrapHostEnd: (SyncPipe pipe) {
          final wrapper = ByteAtATimePipe(pipe);
          hostWrapper = wrapper;
          return wrapper;
        },
        wrapJoinerEnd: (SyncPipe pipe) => ByteAtATimePipe(pipe),
      );
      final rig = DeviceRig(
        hostId: hostUuid,
        joinerId: joinerUuid,
        network: network,
      );

      await pairBoth(rig);

      // The split delivery really happened — the assertion is not vacuous.
      expect(hostWrapper!.bytesSent, greaterThan(0));
    });
  });

  group('sync session', () {
    test('a device that is not paired cannot start a sync', () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
      // A pairing record for a device that is NOT the one connecting: the
      // host must refuse before the peer proves anything, and the local
      // database must never be read.
      await rig.hostPairings.savePairing(testPairing(strangerUuid));

      var hostBuilds = 0;
      var joinerBuilds = 0;

      final hostSession = await rig.hostRepository.hostSync(
        testPairing(strangerUuid),
        () async {
          hostBuilds++;
          return hostDocument;
        },
      );
      final joinerSession = await rig.joinerRepository.joinSync(
        testPairing(hostUuid),
        testEndpoint,
        () async {
          joinerBuilds++;
          return hostDocument;
        },
      );
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      expect(
        await hostLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.peerRejected),
      );
      expect(await joinerLog.terminal(), isA<SessionFailed>());

      // The peer proves the key before this phone reads its database: the
      // document builder was never invoked, on either side.
      expect(hostBuilds, 0);
      expect(joinerBuilds, 0);
      expect(hostLog.events.whereType<SessionPeerDocument>(), isEmpty);
      expect(joinerLog.events.whereType<SessionPeerDocument>(), isEmpty);
    });

    test(
        'a sync delivers the peer document intact and only after the MAC verifies',
        () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
      await pairBoth(rig);

      var hostBuilds = 0;
      var joinerBuilds = 0;

      final hostSession = await rig.hostRepository.hostSync(
        (await rig.hostPairings.pairingFor(joinerUuid))!,
        () async {
          hostBuilds++;
          return hostDocument;
        },
      );
      final joinerSession = await rig.joinerRepository.joinSync(
        (await rig.joinerPairings.pairingFor(hostUuid))!,
        testEndpoint,
        () async {
          joinerBuilds++;
          return joinerDocument;
        },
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
          (e) => e.outcome,
          'outcome',
          SyncSessionOutcome.documentDelivered,
        ),
      );

      // Each side received the other's document, byte-exact.
      final hostReceived =
          hostLog.events.whereType<SessionPeerDocument>().single;
      expect(hostReceived.documentJson, joinerDocument);
      final joinerReceived =
          joinerLog.events.whereType<SessionPeerDocument>().single;
      expect(joinerReceived.documentJson, hostDocument);

      // The send events carry the real byte counts, and each builder ran
      // exactly once — after the MAC had verified, which is what the
      // not-paired test above pins from the other side.
      final hostSending =
          hostLog.events.whereType<SessionSendingDocument>().single;
      expect(hostSending.bytes, utf8.encode(hostDocument).length);
      final joinerSending =
          joinerLog.events.whereType<SessionSendingDocument>().single;
      expect(joinerSending.bytes, utf8.encode(joinerDocument).length);
      expect(hostBuilds, 1);
      expect(joinerBuilds, 1);
    });

    test('a tampered frame stops the session', () async {
      // Pairing runs on a clean network; the sync under test runs on a network
      // whose joining end flips a byte in every sealed frame.
      final cleanNetwork = FakeNetwork();
      final pairingRig = DeviceRig(
        hostId: hostUuid,
        joinerId: joinerUuid,
        network: cleanNetwork,
      );
      await pairBoth(pairingRig);

      CorruptingPipe? corruptor;
      final corruptNetwork = FakeNetwork(
        wrapJoinerEnd: (SyncPipe pipe) {
          final wrapper = CorruptingPipe(pipe);
          corruptor = wrapper;
          return wrapper;
        },
      );
      final rig = DeviceRig(
        hostId: hostUuid,
        joinerId: joinerUuid,
        network: corruptNetwork,
        hostPairings: pairingRig.hostPairings,
        joinerPairings: pairingRig.joinerPairings,
      );

      final hostSession = await rig.hostRepository.hostSync(
        (await rig.hostPairings.pairingFor(joinerUuid))!,
        () async => hostDocument,
      );
      final joinerSession = await rig.joinerRepository.joinSync(
        (await rig.joinerPairings.pairingFor(hostUuid))!,
        testEndpoint,
        () async => joinerDocument,
      );
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      // The tampered frame lands as an authentication failure on the
      // receiver — not a crash, and not a delivered document.
      expect(
        await hostLog.terminal(),
        isA<SessionFailed>().having(
          (e) => e.reason,
          'reason',
          SyncFailureReason.authenticationFailed,
        ),
      );
      expect(await joinerLog.terminal(), isA<SessionFailed>());
      expect(hostLog.events.whereType<SessionPeerDocument>(), isEmpty);
      expect(joinerLog.events.whereType<SessionPeerDocument>(), isEmpty);
      expect(corruptor!.corruptedFrames, greaterThan(0));
    });
  });
}
