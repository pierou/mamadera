import '../model/discovered_peer.dart';
import '../model/peer_pairing.dart';
import '../model/sync_session.dart';

/// Builds the document to send.
///
/// Supplied by the caller and awaited only when the session is about to send,
/// so a session that never reaches the send step never reads the database. The
/// implementation is the shipped `ExportRepository.buildExportJson()` — this
/// feature does not build a document of its own.
typedef DocumentBuilder = Future<String> Function();

/// Where to connect when the answer did not come from discovery.
///
/// The manual fallback exists for two reasons, and the second is the honest one:
/// mDNS does not work everywhere. Guest networks and hotel Wi-Fi block multicast
/// *and* client-to-client unicast, and two Android emulators on one host cannot
/// see each other's multicast at all — which would make the release gate's
/// two-device pass impossible if discovery were the only way in.
class SyncEndpoint {
  const SyncEndpoint({required this.host, required this.port});

  final String host;
  final int port;

  @override
  String toString() => '$host:$port';
}

/// Discovery and the two session kinds.
///
/// Everything here is opt-in twice over: the feature must be enabled
/// (`PairingRepository.isSyncEnabled`) and a session must have been started —
/// by a tap on the sync screen, or, when the parent has also switched on the
/// second switch (`PairingRepository.isAutoSyncEnabled`, Phase B.5), by the
/// app itself while it is in the foreground. There is still no listener that
/// outlives the app's foreground: "never automatic" became "automatic only
/// behind a second switch, never in the background" (owner, 2026-12-08, plan
/// `docs/PLAN-sync-auto.md`).
abstract class SyncRepository {
  /// One discovery window: advertise ourselves, listen for whoever else is
  /// advertising, and return what answered.
  ///
  /// A window with a deadline rather than an open-ended browse, so a screen left
  /// on a nightstand is not a device left asking.
  Future<List<DiscoveredPeer>> browsePeers({
    Duration window = const Duration(seconds: 6),
  });

  /// Advertises, waits for a device to connect, and pairs with it.
  ///
  /// Returns null when the feature is off: an app that has not been switched on
  /// does not advertise, and says nothing rather than doing something.
  Future<SyncSession?> hostPairing();

  /// Connects to [endpoint] and pairs with whatever answers.
  ///
  /// [windowNonce] is the QR's window nonce (QR pairing plan D-2), echoed back
  /// in the pairing-mode hello so the host can prove the code belongs to its
  /// current window. Null for a pairing made over the legacy multicast path,
  /// which carries no QR — the host's gate is pairing-mode-scoped and lets a
  /// nonce-less hello through.
  Future<SyncSession?> joinPairing(SyncEndpoint endpoint,
      {String? windowNonce});

  /// The listening half of a sync with an already-paired device.
  ///
  /// `buildDocument` is called once, after the peer has proven it holds the
  /// pairing key — never before, so a stranger on the network cannot make this
  /// phone read its own database.
  Future<SyncSession?> hostSync(
      PeerPairing peer, DocumentBuilder buildDocument);

  /// The connecting half of a sync with an already-paired device.
  Future<SyncSession?> joinSync(
    PeerPairing peer,
    SyncEndpoint endpoint,
    DocumentBuilder buildDocument,
  );

  /// Which half runs where, when both parents pressed the same button.
  ///
  /// The smaller device id hosts, the other connects: deterministic, invisible
  /// to the parents, and it removes the "both phones phoning each other" case
  /// that a manual choice would eventually produce.
  bool shouldHost(PeerPairing peer, LocalDeviceIdentity identity);
}
