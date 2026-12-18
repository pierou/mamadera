/// In-memory doubles for the sync transport tests.
///
/// Everything here stands in for a network the tests must never touch: a
/// linked pair of [SyncPipe]s, a [SyncTransport] that hands them out, a
/// [PeerDiscovery] that counts instead of beaming, and a [PairingRepository]
/// over maps. No `dart:io`, no sockets, no timers of their own — the session
/// state machine under test owns the timeouts, not these fakes.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:mamadera/features/sync/domain/model/discovered_peer.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/repositories/pairing_repository.dart';
import 'package:mamadera/features/sync/domain/repositories/transport.dart';

/// Fixture remote addresses the memory pair reports as each other's remote host.
/// Real sync stores IPv4 literals; these stand in for them so a test can assert
/// the host learned the joiner's address locally (D-8) without a network stack.
const String memoryHostAddress = '10.0.0.1';
const String memoryJoinerAddress = '10.0.0.2';

/// Two [SyncPipe]s wired to each other.
///
/// `send()` on one end arrives on the other end's `inbound` stream as one
/// chunk. A real socket splits frames arbitrarily, but frame reassembly has
/// its own tests (`record_layer_test.dart`); the tests that need split or
/// mangled delivery wrap these pipes with [ByteAtATimePipe] or
/// [CorruptingPipe].
class MemoryPipePair {
  MemoryPipePair._(this.a, this.b);

  /// Creates a linked pair of pipes.
  factory MemoryPipePair.create() {
    final a = MemoryPipe._unlinked();
    final b = MemoryPipe._unlinked();
    a._linkTo(b);
    b._linkTo(a);
    // The host end (a) sees the joiner as its peer, and the joiner end (b) sees
    // the host as its peer, so a test can assert the host learned the joiner's
    // address locally (D-8).
    a._remoteHost = memoryJoinerAddress;
    b._remoteHost = memoryHostAddress;
    return MemoryPipePair._(a, b);
  }

  /// One end of the pair.
  final SyncPipe a;

  /// The other end of the pair.
  final SyncPipe b;
}

/// One end of a [MemoryPipePair]: sends arrive whole on the peer's `inbound`.
class MemoryPipe implements SyncPipe {
  MemoryPipe._unlinked();

  late final MemoryPipe _peer;
  final StreamController<Uint8List> _inbound = StreamController<Uint8List>();
  bool _closed = false;

  /// The peer's address as this end sees it, set by [MemoryPipePair.create] so
  /// a test can assert the host learned the joiner's address locally (D-8).
  String? _remoteHost;

  void _linkTo(MemoryPipe peer) {
    _peer = peer;
  }

  @override
  Future<void> send(Uint8List bytes) async {
    if (_closed || _peer._inbound.isClosed) {
      throw const SyncFailure(
        SyncFailureReason.transportFailed,
        detail: 'pipe closed',
      );
    }
    _peer._inbound.add(Uint8List.fromList(bytes));
  }

  @override
  Stream<Uint8List> get inbound => _inbound.stream;

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    // A real close ends the peer's reads too: the FIN travels both ways, and
    // a session waiting for a frame must see the stream end, not hang.
    //
    // The close futures are deliberately NOT awaited: `StreamController.close()`
    // only completes once a listener has attached at least once, and the
    // peer's end may never have subscribed (its frames were buffered). The
    // state flip is synchronous (`isClosed` is true immediately), and a live
    // subscription still receives what was buffered plus the done event.
    unawaited(_inbound.close());
    if (!_peer._closed && !_peer._inbound.isClosed) {
      unawaited(_peer._inbound.close());
    }
  }

  @override
  String get remoteDescription => 'memory-pipe';

  @override
  String? get remoteHost => _remoteHost;
}

/// A [SyncTransport] that hands out [MemoryPipePair] ends instead of sockets.
///
/// [listen] hands out the host end (a [SyncListener] whose `nextPeer()`
/// resolves with it), [connect] hands out the joining end. Either side may go
/// first: a pair whose other end has not been claimed yet waits in a queue for
/// it, so repeated listen/connect rounds each get their own linked pair. Each
/// call is counted, which is what the privacy-guard test asserts on ("zero
/// listens while the feature is off").
///
/// [wrapHostEnd] and [wrapJoinerEnd] decorate one end's pipe on its way out —
/// that is how the tampering and byte-splitting tests inject their wrappers
/// without the session knowing.
class FakeNetwork implements SyncTransport {
  FakeNetwork({
    SyncPipe Function(SyncPipe)? wrapHostEnd,
    SyncPipe Function(SyncPipe)? wrapJoinerEnd,
  })  : _wrapHostEnd = wrapHostEnd,
        _wrapJoinerEnd = wrapJoinerEnd;

  final SyncPipe Function(SyncPipe)? _wrapHostEnd;
  final SyncPipe Function(SyncPipe)? _wrapJoinerEnd;

  /// How many times [listen] was called.
  int listenCalls = 0;

  /// How many times [connect] was called.
  int connectCalls = 0;

  /// Pairs whose joining end has not been claimed yet (a listener went first).
  final List<MemoryPipePair> _joiningEndsWaiting = <MemoryPipePair>[];

  /// Pairs whose host end has not been claimed yet (a connector went first).
  final List<MemoryPipePair> _hostEndsWaiting = <MemoryPipePair>[];

  @override
  Future<SyncListener> listen() async {
    listenCalls++;
    final MemoryPipePair pair;
    if (_hostEndsWaiting.isNotEmpty) {
      // A connector went first and its pair is waiting for its host end.
      pair = _hostEndsWaiting.removeAt(0);
    } else {
      pair = MemoryPipePair.create();
      // The joining end is free for a later connect(); the host end goes out.
      _joiningEndsWaiting.add(pair);
    }
    return _FakeListener(_apply(_wrapHostEnd, pair.a));
  }

  @override
  Future<SyncPipe> connect(
    String host,
    int port, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    connectCalls++;
    final MemoryPipePair pair;
    if (_joiningEndsWaiting.isNotEmpty) {
      // A listener went first and its pair is waiting for its joining end.
      pair = _joiningEndsWaiting.removeAt(0);
    } else {
      pair = MemoryPipePair.create();
      // The host end is free for a later listen(); the joining end goes out.
      _hostEndsWaiting.add(pair);
    }
    return _apply(_wrapJoinerEnd, pair.b);
  }

  static SyncPipe _apply(SyncPipe Function(SyncPipe)? wrap, SyncPipe pipe) =>
      wrap == null ? pipe : wrap(pipe);
}

/// The listener half of a [FakeNetwork]: one pipe, handed out once.
class _FakeListener implements SyncListener {
  _FakeListener(this._pipe);

  final SyncPipe _pipe;
  bool _closed = false;

  @override
  int get port => _fakePort;

  @override
  Future<SyncPipe> nextPeer() async {
    if (_closed) {
      throw const SyncFailure(
        SyncFailureReason.cancelled,
        detail: 'listener closed',
      );
    }
    return _pipe;
  }

  @override
  Future<void> close() async {
    _closed = true;
  }
}

/// Never bound, never routed: [FakeNetwork.connect] ignores host and port.
const int _fakePort = 42000;

/// A [PeerDiscovery] that counts instead of beaming.
///
/// [advertise] records the call and returns a stop closure that records its
/// own calls; [sweep] returns whatever [sweepResult] holds. The counters are
/// what the privacy-guard test asserts on, and the stop closure is what the
/// session's teardown calls.
class FakeDiscovery implements PeerDiscovery {
  FakeDiscovery({this.sweepResult = const <DiscoveredPeer>[]});

  /// The peers [sweep] lists. Settable so a test can answer a sweep.
  List<DiscoveredPeer> sweepResult;

  /// How many times [advertise] was called.
  int advertiseCalls = 0;

  /// How many times [sweep] was called.
  int sweepCalls = 0;

  /// How many times a returned beacon-stop closure was called.
  int stopCalls = 0;

  @override
  Future<BeaconStopper?> advertise({required int tcpPort}) async {
    advertiseCalls++;
    return () async {
      stopCalls++;
    };
  }

  @override
  Future<List<DiscoveredPeer>> sweep({
    Duration window = const Duration(seconds: 6),
  }) async {
    sweepCalls++;
    return sweepResult;
  }
}

/// A [PairingRepository] over in-memory maps.
///
/// The consent switch is the settable [enabled] flag — the privacy guard reads
/// it through `isSyncEnabled()`, and the guard test flips it. Every
/// [savePairing] and [revokePairing] is recorded, so a test can assert that a
/// declined pairing stored nothing on either device.
class FakePairingRepository implements PairingRepository {
  FakePairingRepository({
    required LocalDeviceIdentity identity,
    this.enabled = true,
    this.autoEnabled = false,
  }) : _identity = identity;

  /// The consent switch, as [isSyncEnabled] reports it.
  bool enabled;

  /// The automatic-exchange switch, as [isAutoSyncEnabled] reports it
  /// (Phase B.5, D-AT3). Off by default, like the real store.
  bool autoEnabled;

  /// Every [markSynced] argument, in order: the « last synced » stamp is a
  /// test observable, not just screen text.
  final List<(String, DateTime)> markSyncedCalls = <(String, DateTime)>[];

  /// Every [savePairing] argument, in order.
  final List<PeerPairing> savePairingCalls = <PeerPairing>[];

  /// Every [revokePairing] device id, in order.
  final List<String> revokePairingCalls = <String>[];

  final List<PeerPairing> _stored = <PeerPairing>[];
  LocalDeviceIdentity _identity;

  @override
  Future<bool> isSyncEnabled() async => enabled;

  @override
  Future<void> setSyncEnabled({required bool enabled}) async {
    this.enabled = enabled;
  }

  @override
  Future<bool> isAutoSyncEnabled() async => autoEnabled;

  @override
  Future<void> setAutoSyncEnabled({required bool enabled}) async {
    autoEnabled = enabled;
  }

  @override
  Future<LocalDeviceIdentity> identity() async => _identity;

  @override
  Future<void> setDeviceLabel(String label) async {
    _identity = _identity.copyWith(label: label);
  }

  @override
  Future<List<PeerPairing>> pairings() async => List<PeerPairing>.of(_stored);

  @override
  Future<PeerPairing?> pairingFor(String deviceId) async {
    for (final pairing in _stored) {
      if (pairing.deviceId == deviceId) return pairing;
    }
    return null;
  }

  @override
  Future<void> savePairing(PeerPairing pairing) async {
    savePairingCalls.add(pairing);
    _stored
      ..removeWhere((existing) => existing.deviceId == pairing.deviceId)
      ..add(pairing);
  }

  @override
  Future<void> revokePairing(String deviceId) async {
    revokePairingCalls.add(deviceId);
    _stored.removeWhere((pairing) => pairing.deviceId == deviceId);
  }

  @override
  Future<void> removeAllPairings() async {
    _stored.clear();
  }

  @override
  Future<void> markSynced(String deviceId, DateTime syncedAtUtc) async {
    markSyncedCalls.add((deviceId, syncedAtUtc));
    for (var i = 0; i < _stored.length; i++) {
      if (_stored[i].deviceId == deviceId) {
        _stored[i] = _stored[i].copyWith(lastSyncUtc: syncedAtUtc);
      }
    }
  }
}

/// A [SyncPipe] that delivers every send one byte at a time.
///
/// A real socket splits frames wherever the OS feels like it; the session's
/// frame assembler must survive the worst case — one byte per chunk — or a
/// pairing on a flaky network stalls mid-handshake. [bytesSent] counts what
/// went out, so a test can prove the split delivery actually happened.
class ByteAtATimePipe implements SyncPipe {
  ByteAtATimePipe(this._inner);

  final SyncPipe _inner;

  /// Bytes handed to the inner pipe, one per chunk.
  int bytesSent = 0;

  @override
  Future<void> send(Uint8List bytes) async {
    for (final byte in bytes) {
      await _inner.send(Uint8List.fromList(<int>[byte]));
      bytesSent++;
    }
  }

  @override
  Stream<Uint8List> get inbound => _inner.inbound;

  @override
  Future<void> close() => _inner.close();

  @override
  String get remoteDescription => _inner.remoteDescription;

  @override
  String? get remoteHost => _inner.remoteHost;
}

/// A [SyncPipe] that flips one byte in every sealed frame on its way out.
///
/// Four frames travel in the clear before the record layer starts: the commitment,
/// the hello it commits to, the confirm MAC, and the meta exchange. From the fifth
/// on, frames are AEAD-sealed, so flipping a byte there must land as
/// [SyncFailureReason.authenticationFailed] on the peer, never as delivered content.
/// The flip hits the last byte (inside the AEAD tag) with `^ 0xff`, which is a
/// guaranteed change.
class CorruptingPipe implements SyncPipe {
  CorruptingPipe(this._inner);

  final SyncPipe _inner;

  /// Frames whose bytes were flipped.
  int corruptedFrames = 0;

  int _framesSent = 0;

  /// commit, hello, confirm go out in the clear; the meta exchange is already
  /// sealed (the record layer is installed at the end of the handshake), so the
  /// fourth frame on the wire is the first the opener must authenticate.
  static const int _firstSealedFrame = 3;

  @override
  Future<void> send(Uint8List bytes) async {
    final frame = _framesSent++;
    if (frame < _firstSealedFrame) {
      await _inner.send(bytes);
      return;
    }
    final mangled = Uint8List.fromList(bytes);
    mangled[mangled.length - 1] = mangled[mangled.length - 1] ^ 0xff;
    corruptedFrames++;
    await _inner.send(mangled);
  }

  @override
  Stream<Uint8List> get inbound => _inner.inbound;

  @override
  Future<void> close() => _inner.close();

  @override
  String get remoteDescription => _inner.remoteDescription;

  @override
  String? get remoteHost => _inner.remoteHost;
}
