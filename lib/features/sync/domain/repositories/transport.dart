import 'dart:typed_data';

import '../model/discovered_peer.dart';

/// The byte pipe a sync session runs over.
///
/// Deliberately not a `Socket`: the session is written against this, and the
/// test suite runs it over an in-memory pipe pair
/// (`test/features/sync/support/memory_pipe.dart`). Every property that matters
/// about the real socket — that frames arrive split, that the peer can vanish
/// mid-write, that a close is asynchronous — is reproducible without a network
/// stack, and those are exactly the cases that break sync code.
abstract class SyncPipe {
  /// Sends [bytes] to the peer. Implementations write whole writes or throw.
  Future<void> send(Uint8List bytes);

  /// Arbitrary chunks as they arrive. Frame assembly is the session's job
  /// (`FrameAssembler`), not the pipe's.
  Stream<Uint8List> get inbound;

  /// Closes the pipe. Idempotent.
  Future<void> close();

  /// Log-only description of the far end. Never shown on screen, and never
  /// derived from anything the peer claims.
  String get remoteDescription;

  /// The far end's IPv4 address, as the accepted socket reported it.
  ///
  /// The host side uses this to learn the joiner's address locally at pairing
  /// completion (QR pairing plan D-8) — never from anything the peer claims on
  /// the wire, so no wire field carries it. Null when the pipe has no address
  /// to report.
  String? get remoteHost;
}

/// A listening socket that hands out pipes as peers connect.
abstract class SyncListener {
  /// The port actually bound: the stable sync port when that bind succeeded,
  /// an ephemeral one when it did not. The QR and the beacon both carry this
  /// number, so the caller never has to guess which happened.
  int get port;

  /// Resolves with the next peer's pipe, or errors when the listener closes.
  Future<SyncPipe> nextPeer();

  Future<void> close();
}

/// Socket-level transport, so the session never touches `dart:io`.
abstract class SyncTransport {
  /// Listens on the stable sync port, falling back to an ephemeral port when
  /// that bind fails.
  Future<SyncListener> listen();

  /// Connects to a peer. [timeout] bounds the handshake, not the session.
  Future<SyncPipe> connect(
    String host,
    int port, {
    Duration timeout = const Duration(seconds: 8),
  });
}

/// Stops the beacon returned by `PeerDiscovery.advertise`.
///
/// A function rather than a one-member interface: the architecture gate counts
/// single-member abstractions as a smell, and here it would be right — there is
/// nothing to query, only something to switch off.
typedef BeaconStopper = Future<void> Function();

/// Announce-and-sweep peer discovery.
///
/// The design (D-B10) is a private UDP beacon rather than DNS-SD/Bonjour, and
/// the reason is in the transport's own history: `multicast_dns` — the only
/// maintained Dart mDNS client — can ask, but cannot answer ("TODO: Support
/// queries coming in for published entries"). An app that can only ask is a
/// device nobody can find. A beacon also leaks *less*: no service name, no
/// stable device id, no label — an ephemeral token and a port, repeated every
/// `SyncLimits.beaconInterval` while a window is open.
abstract class PeerDiscovery {
  /// Beams "a device here is open to pairing" for as long as the handle lives.
  ///
  /// [tcpPort] is the already-bound listener's port. Returns null when the
  /// platform refused to open a multicast socket, which the screen turns into
  /// the manual-address path instead of a dead end.
  Future<BeaconStopper?> advertise({required int tcpPort});

  /// One sweep: everything that beamed within [window].
  ///
  /// Deduplicated by token, and stale entries (older than
  /// `SyncLimits.beaconLifetime`) are dropped rather than listed.
  Future<List<DiscoveredPeer>> sweep({
    Duration window = const Duration(seconds: 6),
  });
}
