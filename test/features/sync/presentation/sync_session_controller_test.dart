/// The session controller's peer bookkeeping. [FlowFailed.peerDeviceId] names
/// the pairing a failure is about, and the screen's revoke action deletes
/// exactly that id — so a stale id is a wrong-peer delete. Regression for the
/// wrong-peer revoke: a failed re-sync with peer A, then « Close », then a new
/// pairing whose hello fails must not carry A's id into the failure.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/export/domain/repositories/export_repository.dart';
import 'package:mamadera/features/export/presentation/providers/export_providers.dart';
import 'package:mamadera/features/sync/domain/model/discovered_peer.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';
import 'package:mamadera/features/sync/domain/repositories/sync_repository.dart';
import 'package:mamadera/features/sync/presentation/providers/sync_providers.dart';

/// Device ids as production issues them: the wire layer refuses a peer id that
/// is not a UUID, so a fixture spelled `device-a` would test a branch no real
/// device can reach.
const String peerAUuid = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

PeerPairing peerA() => PeerPairing(
      deviceId: peerAUuid,
      label: 'Kitchen phone',
      syncKeyBase64: 'not-a-real-key',
      pairedAtUtc: DateTime.utc(2026, 12, 6),
    );

class _FailingSession implements SyncSession {
  _FailingSession(this._events);

  final Stream<SyncSessionEvent> _events;
  bool aborted = false;

  @override
  Stream<SyncSessionEvent> get events => _events;

  @override
  bool get isActive => !aborted;

  @override
  Future<void> confirmCode() async {}

  @override
  Future<void> declineCode() async {}

  @override
  Future<void> abort() async => aborted = true;
}

/// Both session kinds fail at the hello: the re-sync with peer A fails because
/// its key no longer matches, and the new pairing fails the commitment check.
/// The fake stands in for `sync_repository_impl_hello.dart`, which runs in both
/// modes and reports the failure as `authenticationFailed`.
class _FakeSyncRepository implements SyncRepository {
  @override
  Future<List<DiscoveredPeer>> browsePeers({
    Duration window = const Duration(seconds: 6),
  }) async =>
      const <DiscoveredPeer>[];

  @override
  Future<SyncSession?> hostPairing() async => _FailingSession(
        Stream.fromIterable(<SyncSessionEvent>[
          SessionFailed(
            reason: SyncFailureReason.authenticationFailed,
            rejection: 'commitment mismatch',
          ),
        ]),
      );

  @override
  Future<SyncSession?> joinPairing(SyncEndpoint endpoint,
          {String? windowNonce}) async =>
      hostPairing();

  @override
  Future<SyncSession?> hostSync(
    PeerPairing peer,
    DocumentBuilder buildDocument,
  ) async =>
      _FailingSession(
        Stream.fromIterable(<SyncSessionEvent>[
          SessionFailed(
            reason: SyncFailureReason.authenticationFailed,
            rejection: 'peer key mismatch',
          ),
        ]),
      );

  @override
  Future<SyncSession?> joinSync(
    PeerPairing peer,
    SyncEndpoint endpoint,
    DocumentBuilder buildDocument,
  ) async =>
      hostSync(peer, buildDocument);

  @override
  bool shouldHost(PeerPairing peer, LocalDeviceIdentity identity) => true;
}

class _FakeExport implements ExportRepository {
  @override
  Future<String> buildExportJson() async => '{"fake":"document"}';

  @override
  Future<ExportCounts> counts() => throw UnimplementedError();
}

void main() {
  test(
      'a pairing started after a failed re-sync cannot revoke the previous peer',
      () async {
    final container = ProviderContainer(
      overrides: [
        syncRepositoryProvider.overrideWith((ref) => _FakeSyncRepository()),
        exportRepositoryProvider.overrideWith((ref) async => _FakeExport()),
      ],
    );
    addTearDown(container.dispose);
    // The screen's watch is what makes the autoDispose controller exist: a bare
    // read would not simulate it, exactly as in `auto_sync_controller_test.dart`.
    container.listen(syncSessionControllerProvider, (_, __) {});
    final controller = container.read(syncSessionControllerProvider.notifier);

    // Failed re-sync with peer A: the failure names A, correctly — that is the
    // pairing the parent was syncing with.
    await controller.startSync(peer: peerA(), host: true);
    await Future<void>.delayed(Duration.zero);
    final reSyncFailure =
        container.read(syncSessionControllerProvider) as FlowFailed;
    expect(reSyncFailure.peerDeviceId, peerAUuid);

    // « Close »: acknowledge resets the state, and nothing else.
    controller.acknowledge();
    expect(container.read(syncSessionControllerProvider), isA<FlowIdle>());

    // A new pairing whose hello fails the commitment check. The failure must
    // not name peer A: the revoke action deletes exactly the id the failure
    // carries, and A is a healthy pairing.
    await controller.startPairing(host: true);
    await Future<void>.delayed(Duration.zero);
    final pairingFailure =
        container.read(syncSessionControllerProvider) as FlowFailed;
    expect(
      pairingFailure.peerDeviceId,
      isNull,
      reason: 'a stale id here would delete the healthy pairing A',
    );
  });
}
