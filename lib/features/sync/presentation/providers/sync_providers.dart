/// Wiring for LAN sync (B3). The screen talks to these providers and to no
/// socket, ever.
///
/// The object graph is deliberately small: one pairing store in secure storage,
/// one discovery implementation, one socket transport. Swapping discovery for
/// DNS-SD (D-B6's open question about iOS background behaviour) replaces
/// [peerDiscoveryProvider] and nothing else.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../export/presentation/providers/export_providers.dart';
import '../../data/repositories/pairing_repository_impl.dart';
import '../../data/repositories/sync_repository_impl.dart';
import '../../data/transport/android_multicast_lock.dart';
import '../../data/transport/beacon_discovery.dart';
import '../../domain/model/discovered_peer.dart';
import '../../domain/model/peer_pairing.dart';
import '../../domain/model/sync_failure.dart';
import '../../domain/model/sync_session.dart';
import '../../domain/repositories/pairing_repository.dart';
import '../../domain/repositories/sync_repository.dart';
import '../../domain/repositories/transport.dart';
import 'auto_sync_providers.dart';

/// The pairing store: device id, pairing keys, and the sync switch.
///
/// Deliberately not in the database. A pairing in drift would appear in the JSON
/// export, and a pairing key in an export file is a different object from a baby's
/// notes: it is the thing that lets a stranger read every future one.
final pairingRepositoryProvider = Provider<PairingRepository>((ref) {
  return PairingRepositoryImpl();
});

/// Multicast and announce discovery, with the Android wake lock it needs.
final peerDiscoveryProvider = Provider<PeerDiscovery>((ref) {
  return BeaconDiscovery(multicastLock: multicastLockForDevice());
});

/// Discovery plus TCP, under the domain interface.
final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepositoryImpl(
    pairings: ref.watch(pairingRepositoryProvider),
    discovery: ref.watch(peerDiscoveryProvider),
  );
});

/// What the sync screen shows when no session is running: whether the feature is
/// on, this phone's name, and the devices already paired.
///
/// Re-read on every `ref.invalidate` after a pairing, a revoke or a toggle — the
/// three things that change it.
class SyncStatus {
  const SyncStatus({
    required this.enabled,
    required this.identity,
    required this.peers,
  });

  final bool enabled;
  final LocalDeviceIdentity identity;
  final List<PeerPairing> peers;

  /// The blank status an off switch reports: no id, no peers.
  static const SyncStatus off = SyncStatus(
    enabled: false,
    identity: LocalDeviceIdentity(deviceId: '', label: ''),
    peers: <PeerPairing>[],
  );
}

final syncStatusProvider = FutureProvider<SyncStatus>((ref) async {
  final pairings = ref.watch(pairingRepositoryProvider);
  final enabled = await pairings.isSyncEnabled();
  // An off switch means off: no device id read, no pairing list, nothing to show
  // that would imply the feature knows about devices while it is disabled.
  if (!enabled) return SyncStatus.off;

  return SyncStatus(
    enabled: true,
    identity: await pairings.identity(),
    peers: await pairings.pairings(),
  );
});

/// Where the running session is, as the states the screen renders.
///
/// One sealed class rather than flags because the screen must not be able to show
/// « searching » and « enter the code » at once, and because a new state has to be
/// named here before a `build` can react to it.
sealed class SyncFlowState {
  const SyncFlowState();
}

/// Nothing running, nothing to report.
class FlowIdle extends SyncFlowState {
  const FlowIdle();
}

/// Binding a socket or dialling. Distinct from [FlowIdle] so the button cannot be
/// pressed twice into two listeners on one port.
class FlowStarting extends SyncFlowState {
  const FlowStarting({required this.hosting});

  /// True when this phone is the one waiting for a call.
  final bool hosting;
}

/// Connected, hello exchanged, waiting for the other phone's hello.
class FlowWaitingForPeer extends SyncFlowState {
  const FlowWaitingForPeer();
}

/// The pairing host is listening with its QR window open (QR pairing plan D-3).
///
/// Carries the nonce, the bound port, the candidate addresses and the window
/// expiry so a later slice can render the QR and the address the parents compare
/// (D-6). Nothing is connected yet; the QR rendering itself is D-7-gated.
class FlowListening extends SyncFlowState {
  const FlowListening({
    required this.nonce,
    required this.port,
    required this.addresses,
    required this.expiresAtUtc,
  });

  /// The window nonce the QR carries (D-2).
  final String nonce;

  /// The port the listener actually bound (D-8).
  final int port;

  /// Candidate IPv4 addresses for the QR (D-4); empty when none is usable.
  final List<String> addresses;

  /// When the pairing window closes.
  final DateTime expiresAtUtc;
}

/// The six digits are on screen on both phones; nothing is stored until this
/// parent confirms, and the other parent confirms on their own screen.
class FlowNeedsCode extends SyncFlowState {
  const FlowNeedsCode({required this.shortCode, required this.peerLabel});

  final String shortCode;
  final String peerLabel;
}

/// Authenticated; the documents are moving.
class FlowExchanging extends SyncFlowState {
  const FlowExchanging({this.sentBytes, this.receivedBytes});

  final int? sentBytes;
  final int? receivedBytes;
}

/// The peer's document arrived and opened. The screen offers the shipped import
/// review; the controller holds the JSON and writes nothing itself.
class FlowPeerReady extends SyncFlowState {
  const FlowPeerReady({required this.documentJson, required this.sentAtUtc});

  final String documentJson;
  final DateTime sentAtUtc;
}

/// The session ended cleanly.
class FlowDone extends SyncFlowState {
  const FlowDone({required this.outcome});

  final SyncSessionOutcome outcome;
}

/// The session stopped, with the reason the session reported.
class FlowFailed extends SyncFlowState {
  const FlowFailed({required this.reason, this.detail, this.peerDeviceId});

  final SyncFailureReason reason;
  final String? detail;

  /// The pairing this session was about, when there is one (a re-sync with a
  /// known device). §2's revocation half needs it: `authenticationFailed`
  /// means the peer's key no longer matches, and the screen offers to remove
  /// *this* pairing — not whichever one happens to be listed.
  final String? peerDeviceId;
}

/// Drives one session at a time.
///
/// The single-session rule is not a simplification: two live sessions on one phone
/// mean two windows showing two different pairing codes at once, which is the one
/// thing a parent must never have to reconcile.
/// Bound to the screen's lifetime by [syncSessionControllerProvider]: leaving the
/// screen stops the session, because a session nobody can see is a listener
/// nobody can stop.
class SyncSessionController extends Notifier<SyncFlowState> {
  SyncSession? _session;

  /// The session's events. Cancelled in [stop] and in the `onDispose` of [build],
  /// the two places that own the session's lifetime — not in the method that
  /// creates it, which would leave a running session nobody is listening to.
  // ignore: cancel_subscriptions
  StreamSubscription<SyncSessionEvent>? _events;

  @override
  SyncFlowState build() {
    // Leaving the screen tears the session down with it: a session nobody can see
    // is a listening socket nobody can stop.
    ref.onDispose(() {
      final subscription = _events;
      _events = null;
      unawaited(subscription?.cancel());
      final session = _session;
      _session = null;
      unawaited(session?.abort());
    });
    return const FlowIdle();
  }

  /// True while a session holds the radio and the port.
  bool get isBusy =>
      state is FlowStarting ||
      state is FlowListening ||
      state is FlowWaitingForPeer ||
      state is FlowNeedsCode ||
      state is FlowExchanging;

  /// Pairs with a device this phone has never met.
  ///
  /// [host] picks which side listens; the ceremony is symmetric and either phone
  /// may start it. [endpoint] is the discovered address to dial when this side is
  /// the caller, and [windowNonce] the scanned QR's window nonce (QR pairing
  /// plan D-2), echoed back in the pairing-mode hello so the host can prove the
  /// code belongs to its current window. Null on the legacy multicast path.
  Future<void> startPairing({
    required bool host,
    SyncEndpoint? endpoint,
    String? windowNonce,
  }) {
    // A pairing is about a device this phone has never met. Clearing the id
    // here keeps a hello failure in pairing mode from carrying the previous
    // peer's id into FlowFailed — the screen's revoke action deletes exactly
    // the id the failure names, so a stale one would delete a healthy pairing.
    _sessionDeviceId = null;
    return _start(
      host: host,
      create: (repository) => host
          ? repository.hostPairing()
          : repository.joinPairing(endpoint!, windowNonce: windowNonce),
    );
  }

  /// Exchanges documents with an already-paired device.
  Future<void> startSync({
    required PeerPairing peer,
    required bool host,
    SyncEndpoint? endpoint,
  }) {
    _sessionDeviceId = peer.deviceId;
    return _start(
      host: host,
      create: (repository) async {
        final export = await ref.read(exportRepositoryProvider.future);
        Future<String> buildDocument() => export.buildExportJson();
        return host
            ? repository.hostSync(peer, buildDocument)
            : repository.joinSync(peer, endpoint!, buildDocument);
      },
    );
  }

  /// The parent said « yes, the same code on both phones ». Only now does the
  /// session store anything.
  Future<void> confirmCode() async {
    await _session?.confirmCode();
  }

  /// The parent said the codes differ. The session refuses and stores nothing; the
  /// other phone is told.
  Future<void> declineCode() async {
    await _session?.declineCode();
  }

  /// Stops the session. Not a failure to report: the parent chose to stop.
  Future<void> stop() async {
    _sessionDeviceId = null;
    final session = _session;
    final subscription = _events;
    _session = null;
    _events = null;
    await subscription?.cancel();
    await session?.abort();
    state = const FlowIdle();
  }

  /// Back to a blank slate, once the parent has read the outcome.
  void acknowledge() {
    final current = state;
    if (current is FlowDone ||
        current is FlowFailed ||
        current is FlowPeerReady) {
      state = const FlowIdle();
    }
  }

  /// Devices the announce-and-sweep found in this window; empty when sync is off.
  Future<List<DiscoveredPeer>> browse() =>
      ref.read(syncRepositoryProvider).browsePeers();

  Future<void> _start({
    required bool host,
    required Future<SyncSession?> Function(SyncRepository repository) create,
  }) async {
    if (isBusy) return;
    // Defensive: a session that ended without its events being drained still owns
    // a subscription, and two subscriptions on one session is how a discarded
    // screen starts reporting into the new one.
    final previous = _events;
    _events = null;
    await previous?.cancel();

    final repository = ref.read(syncRepositoryProvider);
    state = FlowStarting(hosting: host);
    try {
      final session = await create(repository);
      if (session == null) {
        // Sync is off. The screen should not have got here; if it did, the answer
        // is an idle screen, not a failure the parent cannot act on.
        state = const FlowIdle();
        ref.invalidate(syncStatusProvider);
        return;
      }
      _session = session;
      _events = session.events.listen(_onEvent);
      if (!host) state = const FlowWaitingForPeer();
    } on Object {
      // A port that would not bind, a peer that vanished between discovery and
      // dialling. The parent gets the interrupted-transfer message, because from
      // here the instruction is the same: try again near the other phone.
      state = FlowFailed(
        reason: SyncFailureReason.transportFailed,
        detail: 'start',
        peerDeviceId: _sessionDeviceId,
      );
    }
  }

  void _onEvent(SyncSessionEvent event) {
    switch (event) {
      case SessionStarted():
        break;
      case SessionWaitingForPeer():
        state = const FlowWaitingForPeer();
      case SessionListening(
          :final nonce,
          :final port,
          :final addresses,
          :final expiresAtUtc
        ):
        state = FlowListening(
          nonce: nonce,
          port: port,
          addresses: addresses,
          expiresAtUtc: expiresAtUtc,
        );
      case SessionNeedsCodeConfirmation(:final shortCode, :final peerLabel):
        state = FlowNeedsCode(shortCode: shortCode, peerLabel: peerLabel);
      case SessionSendingDocument(:final bytes):
        state = FlowExchanging(sentBytes: bytes);
      case SessionReceivingDocument(:final bytes):
        final previous = state;
        state = FlowExchanging(
          sentBytes: previous is FlowExchanging ? previous.sentBytes : null,
          receivedBytes: bytes,
        );
      case SessionPeerDocument(:final documentJson, :final sentAtUtc):
        state = FlowPeerReady(documentJson: documentJson, sentAtUtc: sentAtUtc);
        // Stamped on arrival, not on apply: this is the moment the exchange
        // succeeded from here, and whether the parent then merges the document is
        // their decision, not part of the transfer.
        final peer = _sessionDeviceId;
        if (peer != null) unawaited(_markSynced(peer));
      case SessionPaired(:final pairing):
        // The pairing list on screen is stale the moment this fires.
        _sessionDeviceId = pairing.deviceId;
        ref.invalidate(syncStatusProvider);
        state = const FlowExchanging();
      case SessionNothingNew():
        state = const FlowDone(outcome: SyncSessionOutcome.nothingNew);
      case SessionFinished(:final outcome):
        // The session says goodbye the moment it has handed the document over, so
        // `SessionFinished` arrives a socket-write after `SessionPeerDocument`.
        // Overwriting the state there deletes the one screen that lets a parent
        // read what arrived: the document would be dropped and the peer tile
        // stamped « last synced » for a merge that never happened. The session is
        // over; the *exchange* is not, until this parent says so.
        if (state is! FlowPeerReady) {
          state = FlowDone(outcome: outcome);
        }
      case SessionFailed(:final reason, :final rejection):
        state = FlowFailed(
            reason: reason, detail: rejection, peerDeviceId: _sessionDeviceId);
    }
  }

  /// Which pairing this session is about, for the « last synced » stamp. Set when
  /// the parent starts a sync with a known device, or when a pairing completes.
  String? _sessionDeviceId;

  Future<void> _markSynced(String deviceId) async {
    await ref
        .read(pairingRepositoryProvider)
        .markSynced(deviceId, DateTime.now().toUtc());
    ref.invalidate(syncStatusProvider);
  }
}

/// Auto-dispose, and that word is the lifecycle contract.
///
/// The screen is the only watcher; the moment it goes, `build`'s `onDispose` aborts
/// the session, which closes the TCP listener and stops the beacon. With a plain
/// `NotifierProvider` the controller would survive navigation, and a host-side
/// session would keep its port bound and keep announcing itself every 1.5 seconds
/// for the rest of its window — a listening socket in a feature whose whole claim is
/// that nothing listens unless a parent is standing at this screen.
final syncSessionControllerProvider =
    NotifierProvider.autoDispose<SyncSessionController, SyncFlowState>(
  SyncSessionController.new,
);

/// Turns the feature on, from the consent screen. The only place a consent "yes"
/// is written.
Future<void> enableSync(WidgetRef ref) async {
  await ref.read(pairingRepositoryProvider).setSyncEnabled(enabled: true);
  ref.invalidate(syncStatusProvider);
}

/// Turns the feature off **and** forgets every pairing.
///
/// One action, not two. A switch that leaves pairing keys behind would keep the
/// device able to authenticate to a network it has opted out of, and a parent who
/// turns this feature off is usually doing it for a reason involving a device they
/// no longer control.
Future<void> disableAndReset(WidgetRef ref) async {
  final pairings = ref.read(pairingRepositoryProvider);
  await pairings.removeAllPairings();
  await pairings.setSyncEnabled(enabled: false);
  // D-AT3: the auto switch dies with the master consent. A switch that keeps
  // state after its feature is off is a switch that lies.
  await pairings.setAutoSyncEnabled(enabled: false);
  ref
    ..invalidate(autoSyncEnabledProvider)
    ..invalidate(syncStatusProvider);
}
