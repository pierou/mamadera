/// The D-8 stored-endpoint behavior over the in-memory wire: the host learns the
/// joiner's address locally from the accepted socket, both records carry the
/// peer's endpoint, and a joiner that dialled a fallback (ephemeral) port keeps
/// no endpoint so re-sync falls back to the legacy sweep.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/sync_limits.dart';
import 'package:mamadera/features/sync/domain/repositories/sync_repository.dart';

import '../../support/memory_pipe.dart';
import '../../support/session_rig.dart';

/// The stable port the host binds when the QR path is used; a joiner that
/// dialled this keeps a dialable endpoint for the next session.
const SyncEndpoint stableEndpoint =
    SyncEndpoint(host: 'memory.peer', port: SyncLimits.syncPort);

void main() {
  group('stored endpoint (D-8)', () {
    test('the host learns the joiner address from the accepted socket',
        () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
      await pairBoth(rig);

      final hostStored = await rig.hostPairings.pairingFor(joinerUuid);
      expect(hostStored, isNotNull);
      // Learned locally from the accepted socket — the joiner end of the pair
      // reports the joiner's fixture address as its remote host — paired with
      // the stable port, where the joiner listens when it hosts next session.
      expect(hostStored!.endpoint, isNotNull);
      expect(hostStored.endpoint!.host, memoryJoinerAddress);
      expect(hostStored.endpoint!.port, SyncLimits.syncPort);
    });

    test(
        'both records carry the endpoint when the joiner dialled the stable port',
        () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
      final hostSession = await rig.hostRepository.hostPairing();
      final joinerSession =
          await rig.joinerRepository.joinPairing(stableEndpoint);
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);
      await hostLog.waitFor(isCodePrompt, description: 'the code prompt');
      await joinerLog.waitFor(isCodePrompt, description: 'the code prompt');
      await hostSession.confirmCode();
      await joinerSession.confirmCode();
      await hostLog.terminal();
      await joinerLog.terminal();

      final hostStored = await rig.hostPairings.pairingFor(joinerUuid);
      final joinerStored = await rig.joinerPairings.pairingFor(hostUuid);
      expect(hostStored!.endpoint, isNotNull);
      expect(joinerStored!.endpoint, isNotNull);
      expect(joinerStored.endpoint!.host, stableEndpoint.host);
      expect(joinerStored.endpoint!.port, SyncLimits.syncPort);
    });

    test('a joiner that dialled a fallback port keeps no endpoint', () async {
      final rig = DeviceRig(hostId: hostUuid, joinerId: joinerUuid);
      // testEndpoint's port is not the stable one: an ephemeral port is
      // meaningless next session, so nothing persistent is stored and re-sync
      // falls back to the legacy sweep.
      await pairBoth(rig);

      final joinerStored = await rig.joinerPairings.pairingFor(hostUuid);
      expect(joinerStored, isNotNull);
      expect(joinerStored!.endpoint, isNull);
    });
  });
}
