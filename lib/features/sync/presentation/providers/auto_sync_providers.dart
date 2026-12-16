/// Automatic exchange (Phase B.5 — `docs/PLAN-sync-auto.md`).
///
/// The manual screen keeps its own controller; this one is the app-lifetime
/// brain behind the second switch (D-AT3). It shares nothing with the screen's
/// controller but the rule that matters: **one session at a time on this
/// phone**, and a document that arrived by itself still waits for a human in
/// the shipped review dialog (D-AT2a). Nothing here writes to the database.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../export/presentation/providers/export_providers.dart';
import '../../data/local_changes_reader.dart';
import '../../domain/model/peer_pairing.dart';
import '../../domain/model/sync_session.dart';
import '../../domain/repositories/pairing_repository.dart';
import '../../domain/repositories/sync_repository.dart';
import 'sync_providers.dart';

/// A document that arrived in an automatic session and waits for review.
///
/// Same contract as the screen's `FlowPeerReady`: memory only, the review
/// dialog is the only writer, and if the app dies before the parent looks, the
/// document is gone from this phone — the rows are safe on the peer. The plan
/// records this gap (§D-AT6); this class does not pretend to fix it.
class PendingPeerDocument {
  const PendingPeerDocument({
    required this.documentJson,
    required this.sentAtUtc,
    required this.peerLabel,
  });

  final String documentJson;
  final DateTime sentAtUtc;
  final String peerLabel;
}

final pendingPeerDocumentProvider =
    NotifierProvider<PendingPeerDocumentNotifier, PendingPeerDocument?>(
  PendingPeerDocumentNotifier.new,
);

class PendingPeerDocumentNotifier extends Notifier<PendingPeerDocument?> {
  @override
  PendingPeerDocument? build() => null;

  void set(PendingPeerDocument document) => state = document;

  void clear() => state = null;
}

/// Whether the automatic-exchange switch is on, for the tile that shows it.
///
/// Re-read on every `ref.invalidate` after a toggle — the same pattern as
/// [syncStatusProvider], for the same reason.
final autoSyncEnabledProvider = FutureProvider<bool>((ref) async {
  return ref.watch(pairingRepositoryProvider).isAutoSyncEnabled();
});

/// The auto-sync brain: debounce, gates, one silent session per arm.
///
/// Mounted app-lifetime by the lifecycle widget in `main.dart`, so it is not
/// autoDispose — the change subscription has to outlive every screen, because
/// a feeding logged from the home screen is exactly what it exists for.
///
/// The state is the §2 surfaced set: peers whose joins keep failing, stamped
/// with the record they were blocked against. The sync screen watches it and
/// shows « the other device isn't answering — re-pair or remove » on those
/// tiles, instead of the silent retry this controller used to run forever.
class AutoSyncController extends Notifier<Map<String, DateTime>> {
  /// §2 "Repeated failure and revocation" (docs/PLAN-sync-qr-pairing.md):
  /// after this many consecutive failed joins against one peer, auto-sync
  /// stops arming it and the pairing surfaces until the parent acts. Bounded,
  /// not one: a single dropped frame on a flaky LAN is a missed sync, not a
  /// dead pairing.
  static const int maxConsecutiveDialFailures = 3;

  /// D-AT1(b): one minute of quiet after the last write, then one attempt.
  ///
  /// An instance field, not a const, so a test can shrink it: the debounce is
  /// behaviour worth pinning (a burst arms ONE attempt), and a test that
  /// waits 60 s of real time is a test that gets deleted.
  Duration debounceWindow = const Duration(seconds: 60);

  Timer? _debounce;
  StreamSubscription<DateTime?>? _changes;
  SyncSession? _session;
  bool _running = false;

  /// Consecutive failed joins per peer: `(pairedAtUtc of the record the join
  /// failed against, count)`. The record stamp is what makes a re-pair the
  /// parent acting — a new pairing mints a new `pairedAtUtc`, so the count
  /// starts over against the new record instead of blocking it forever.
  final Map<String, (DateTime, int)> _joinFailures = <String, (DateTime, int)>{};

  @override
  Map<String, DateTime> build() {
    ref.onDispose(() {
      _debounce?.cancel();
      final subscription = _changes;
      _changes = null;
      unawaited(subscription?.cancel());
      final session = _session;
      _session = null;
      unawaited(session?.abort());
    });
    return const <String, DateTime>{};
  }

  /// True when this peer has hit the §2 bound against its current record.
  bool _joinBlocked(PeerPairing peer) {
    final failure = _joinFailures[peer.deviceId];
    return failure != null &&
        failure.$2 >= maxConsecutiveDialFailures &&
        failure.$1 == peer.pairedAtUtc;
  }

  void _noteJoinFailure(PeerPairing peer) {
    final failure = _joinFailures[peer.deviceId];
    final count = failure != null && failure.$1 == peer.pairedAtUtc
        ? failure.$2 + 1
        : 1;
    _joinFailures[peer.deviceId] = (peer.pairedAtUtc, count);
    _publishBlocked();
  }

  void _clearJoinFailure(String deviceId) {
    if (_joinFailures.remove(deviceId) != null) _publishBlocked();
  }

  /// Publishes the §2 surfaced set: peers auto-sync has stopped dialling, each
  /// stamped with the record it was blocked against (a re-pair's new stamp is
  /// what un-blocks the tile without waiting for the next arm).
  void _publishBlocked() {
    state = <String, DateTime>{
      for (final entry in _joinFailures.entries)
        if (entry.value.$2 >= maxConsecutiveDialFailures)
          entry.key: entry.value.$1,
    };
  }

  /// Called once by the lifecycle widget at first frame: read the flag and
  /// subscribe if it is on. Idempotent.
  Future<void> start() async {
    await applyAutoFlag(
      enabled: await ref.read(pairingRepositoryProvider).isAutoSyncEnabled(),
    );
  }

  /// Subscribes (or unsubscribes) to database writes for the current flag
  /// value. Public because the switch tile calls it right after writing the
  /// flag, so the timer arms on the tap instead of the next app start.
  Future<void> applyAutoFlag({required bool enabled}) async {
    await _changes?.cancel();
    _changes = null;
    _debounce?.cancel();
    _debounce = null;
    if (!enabled) return;
    _changes =
        ref.read(localChangesReaderProvider).changes().listen((_) => _arm());
  }

  /// D-AT1(c): called on every `resumed` and at first frame. One attempt,
  /// gated exactly like a debounced one.
  Future<void> catchUp() => _attempt();

  void _arm() {
    _debounce?.cancel();
    _debounce = Timer(debounceWindow, () => unawaited(_attempt()));
  }

  /// The whole gate, in the order the plan lists it (D-AT6). Every early
  /// return is silent (D-AT4a): a phone that could not reach its peer shows
  /// nothing, because the next arm is the retry — until §2's bound is hit,
  /// and then the pairing surfaces on the sync screen instead.
  Future<void> _attempt() async {
    if (_running) return;
    final pairings = ref.read(pairingRepositoryProvider);
    if (!await pairings.isSyncEnabled()) return;
    if (!await pairings.isAutoSyncEnabled()) return;
    if (_manualSessionActive()) return;
    final peers = await pairings.pairings();
    if (peers.isEmpty) return;
    // §2: a peer whose joins keep failing is not armed until the parent acts.
    final dialable = <PeerPairing>[
      for (final peer in peers)
        if (!_joinBlocked(peer)) peer,
    ];
    if (dialable.isEmpty) return;
    final newest = await ref.read(localChangesReaderProvider).newestChangeUtc();
    if (newest == null) return;
    final stale = peers.any(
      (peer) => peer.lastSyncUtc == null || newest.isAfter(peer.lastSyncUtc!),
    );
    if (!stale) return;

    _running = true;
    try {
      final identity = await pairings.identity();
      for (final peer in dialable) {
        await _exchangeOnce(pairings, peer, identity);
      }
    } finally {
      _running = false;
      // The peer tile's « last synced » line just changed, if it changed.
      ref.invalidate(syncStatusProvider);
    }
  }

  /// True when the screen's session holds the radio, or is parked on a review
  /// the parent has not answered yet. `ref.exists` because the manual
  /// controller is autoDispose: reading it would instantiate (and instantly
  /// dispose) a controller that is not there.
  bool _manualSessionActive() {
    if (!ref.exists(syncSessionControllerProvider)) return false;
    final manual = ref.read(syncSessionControllerProvider.notifier);
    return manual.isBusy || manual.state is FlowPeerReady;
  }

  /// One peer, one session, start to finish. Silent by contract: every failure
  /// path returns without a word (D-AT4a).
  Future<void> _exchangeOnce(
    PairingRepository pairings,
    PeerPairing peer,
    LocalDeviceIdentity identity,
  ) async {
    final repository = ref.read(syncRepositoryProvider);
    final host = repository.shouldHost(peer, identity);
    SyncEndpoint? endpoint;
    if (!host) {
      // D-8: dial the stored endpoint when there is one; the multicast sweep
      // stays only as the fallback for pairings with no endpoint (legacy, made
      // on a multicast-capable network), where it is the status quo untouched.
      final stored = peer.endpoint;
      if (stored != null) {
        endpoint = SyncEndpoint(host: stored.host, port: stored.port);
      } else {
        final discovered = await repository.browsePeers();
        if (discovered.isEmpty) return;
        final peerAddress = discovered.first;
        endpoint = SyncEndpoint(
          host: peerAddress.host,
          port: peerAddress.port,
        );
      }
    }
    final export = await ref.read(exportRepositoryProvider.future);
    final SyncSession? session;
    if (host) {
      session = await repository.hostSync(peer, export.buildExportJson);
    } else {
      try {
        session =
            await repository.joinSync(peer, endpoint!, export.buildExportJson);
      } on Object {
        // §2: a dial that never started is a consecutive failure like any
        // other — the bound is what stops the silent retry.
        _noteJoinFailure(peer);
        return;
      }
    }
    if (session == null) return; // Feature switched off mid-flight.
    _session = session;
    var failed = false;
    try {
      // The session's own verdict feeds §2's counter: a session that ends in
      // failure is one consecutive failed join. `SessionFailed` has to come
      // through the drain (the old `takeWhile` dropped it on the floor) and
      // ends it — a failed session closes its stream.
      await for (final event in session.events) {
        if (event case SessionFailed()) {
          failed = true;
          break;
        }
        if (event case SessionFinished()) {
          break;
        }
        if (event
            case SessionPeerDocument(:final documentJson, :final sentAtUtc)) {
          // Stamped on arrival, like the manual flow: the exchange succeeded
          // from here; the merge is still the parent's decision (D-AT2a).
          await pairings.markSynced(peer.deviceId, DateTime.now().toUtc());
          ref.read(pendingPeerDocumentProvider.notifier).set(
                PendingPeerDocument(
                  documentJson: documentJson,
                  sentAtUtc: sentAtUtc,
                  peerLabel: peer.label,
                ),
              );
        }
      }
    } on Object {
      // D-AT4(a): a session that died is a missed sync, not an incident.
      failed = true;
    } finally {
      _session = null;
      await session.abort();
    }
    if (!host) {
      // §2 "stop dialing": one consecutive failure per failed join, and a join
      // that got through starts the count over — a flaky phone is a missed
      // sync, not a dead pairing. The host side listens; it does not dial, so
      // it does not count.
      if (failed) {
        _noteJoinFailure(peer);
      } else {
        _clearJoinFailure(peer.deviceId);
      }
    }
  }
}

/// Keep-alive: the change subscription must outlive screens. The lifecycle
/// widget in `main.dart` starts it at first frame; nothing disposes it until
/// the app does. The state is the §2 surfaced set the sync screen watches.
final autoSyncProvider = NotifierProvider<AutoSyncController,
    Map<String, DateTime>>(
  AutoSyncController.new,
);
