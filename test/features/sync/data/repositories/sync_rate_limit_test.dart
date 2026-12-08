/// The rolling-minute pairing throttle, driven through the real session
/// state machine over the fake wire.
///
/// The unit tests prove the window arithmetic; these prove the *wiring*: that
/// a device whose minute is full refuses to put another code in front of the
/// parent, tells the peer why in its own protocol, and stores nothing — while
/// a legitimate sync with an already-paired device is not gated at all.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/pairing_throttle.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';

import '../../support/session_rig.dart';

void main() {
  test('a device whose minute is full refuses the code prompt', () async {
    // The host's minute is already spent: one attempt, cap of one.
    final rig = DeviceRig(
      hostId: hostUuid,
      joinerId: joinerUuid,
      // Spent *now*: the window is a rolling minute, so a pre-fill stamped in
      // the past would simply have expired by the time the session asked.
      hostThrottle: PairingThrottle(maxPerWindow: 1)..tryAcquire(),
    );

    final hostSession = await rig.hostRepository.hostPairing();
    final joinerSession = await rig.joinerRepository.joinPairing(testEndpoint);
    expect(hostSession, isNotNull);
    expect(joinerSession, isNotNull);

    final hostLog = rig.track(hostSession!);
    final joinerLog = rig.track(joinerSession!);

    // The host never shows a code: the refusal happens before the prompt, so
    // the flood cannot put a stranger's six digits in front of the parent.
    expect(hostLog.events.whereType<SessionNeedsCodeConfirmation>(), isEmpty);
    expect(
      await hostLog.terminal(),
      isA<SessionFailed>()
          .having((e) => e.reason, 'reason', SyncFailureReason.rateLimited),
    );

    // The joiner is told why, in the protocol's own vocabulary.
    expect(
      await joinerLog.terminal(),
      isA<SessionFailed>()
          .having((e) => e.reason, 'reason', SyncFailureReason.peerRejected)
          .having((e) => e.rejection, 'rejection', contains('rateLimited')),
    );

    // And nothing was stored on either side: a refused pairing is no pairing.
    expect(rig.hostPairings.savePairingCalls, isEmpty);
    expect(rig.joinerPairings.savePairingCalls, isEmpty);
  });

  test('the throttle gates pairing only, not a sync of an existing pairing',
      () async {
    // A full minute of *pairing* attempts must not lock a parent out of a
    // legitimate sync with a device they already paired: the two flows have
    // different threats, and the MAC already authenticates the sync. The joiner
    // starts with a spent minute and still completes the transfer.
    final rig = DeviceRig(
      hostId: hostUuid,
      joinerId: joinerUuid,
      joinerThrottle: PairingThrottle(maxPerWindow: 1)..tryAcquire(),
    );
    // Pairing runs on the host's side of the ceremony with a fresh throttle…
    // the joiner's spent minute only matters for pairing, so pair through a
    // clean rig first, then sync on the spent-minute rig.
    final cleanRig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
    await pairBoth(cleanRig);

    final hostSession = await rig.hostRepository.hostSync(
      (await cleanRig.hostPairings.pairingFor(joinerUuid))!,
      () async => hostDocument,
    );
    final joinerSession = await rig.joinerRepository.joinSync(
      (await cleanRig.joinerPairings.pairingFor(hostUuid))!,
      testEndpoint,
      () async => joinerDocument,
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
  });
}
