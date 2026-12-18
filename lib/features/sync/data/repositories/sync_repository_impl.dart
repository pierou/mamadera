import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:logger/logger.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/services/uuid.dart';
import '../../domain/crypto/ephemeral_agreement.dart';
import '../../domain/crypto/record_layer.dart';
import '../../domain/crypto/sync_envelope.dart';
import '../../domain/crypto/sync_keys.dart';
import '../../domain/host_address_selection.dart';
import '../../domain/model/discovered_peer.dart';
import '../../domain/model/pairing_throttle.dart';
import '../../domain/model/peer_pairing.dart';
import '../../domain/model/sync_failure.dart';
import '../../domain/model/sync_limits.dart';
import '../../domain/model/sync_session.dart';
import '../../domain/model/sync_wire_message.dart';
import '../../domain/repositories/pairing_repository.dart';
import '../../domain/repositories/sync_repository.dart';
import '../../domain/repositories/transport.dart';
import '../transport/socket_transport.dart';

part 'sync_repository_impl_session.dart';
part 'sync_repository_impl_hello.dart';
part 'sync_repository_impl_frames.dart';

/// Discovery and sockets, wired to the pairing store.
///
/// The three rules this class exists to enforce:
///
/// 1. **Nothing runs while the feature is off.** Every entry point asks
///    [PairingRepository.isSyncEnabled] first and returns `null` — no socket is
///    bound, no beacon is sent, no group is joined. That is the privacy
///    regression test's subject
///    (`test/features/sync/data/repositories/sync_repository_guard_test.dart`).
/// 2. **The local document is built after the peer has proven itself**, never
///    when a connection opens. Otherwise any device on the network could make
///    this phone read its own database by saying hello.
/// 3. **A session ends with a string or with a reason**, never with a database
///    write. The merge belongs to `ImportController` and `MergeRepository`.
class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl({
    required this.pairings,
    required this.discovery,
    SyncTransport transport = const SocketSyncTransport(),
    Random? random,
    PairingThrottle? pairingThrottle,
    HostAddressSelector? addressSelector,
  })  : _transport = transport,
        _random = random ?? Random.secure(),
        _pairingThrottle = pairingThrottle ?? PairingThrottle(),
        _addressSelector = addressSelector ?? HostAddressSelector();

  final PairingRepository pairings;
  final PeerDiscovery discovery;
  final SyncTransport _transport;
  final Random _random;

  /// Shared by every pairing session of this device: the rolling minute that
  /// makes a nuisance flood a finite task (see `PairingThrottle`). One per
  /// repository, so it survives session churn inside one app run.
  final PairingThrottle _pairingThrottle;

  /// Which local addresses a pairing QR carries (D-4). Injectable so a test can
  /// hand it fixture interfaces instead of the real network stack.
  final HostAddressSelector _addressSelector;

  static final Logger _logger = appLogger();

  @override
  bool shouldHost(PeerPairing peer, LocalDeviceIdentity identity) =>
      identity.deviceId.compareTo(peer.deviceId) < 0;

  @override
  Future<List<DiscoveredPeer>> browsePeers({
    Duration window = const Duration(seconds: 6),
  }) async {
    if (!await pairings.isSyncEnabled()) return const <DiscoveredPeer>[];
    final peers = await discovery.sweep(window: window);
    _logger.d('sync: sweep found ${peers.length} device(s)');
    return peers;
  }

  @override
  Future<SyncSession?> hostPairing() async {
    if (!await pairings.isSyncEnabled()) return null;
    // Address selection runs inside the guard and before the bind: a phone with
    // no usable address still opens its window (the screen says so, D-4), but a
    // selection that throws must not leave a listener bound with no session to
    // close it.
    final hostAddresses = await _selectedAddresses();
    final listener = await _transport.listen();
    final advertised = await discovery.advertise(tcpPort: listener.port);
    return _startSession(
      mode: _SessionMode.pairing,
      host: true,
      pipeFuture: listener.nextPeer(),
      listener: listener,
      discoveryHandle: advertised,
      pairing: null,
      buildDocument: null,
      windowNonce: _mintWindowNonce(),
      hostAddresses: hostAddresses,
    );
  }

  @override
  Future<SyncSession?> joinPairing(SyncEndpoint endpoint,
      {String? windowNonce}) async {
    if (!await pairings.isSyncEnabled()) return null;
    return _startSession(
      mode: _SessionMode.pairing,
      host: false,
      pipeFuture: _transport.connect(endpoint.host, endpoint.port),
      listener: null,
      discoveryHandle: null,
      pairing: null,
      buildDocument: null,
      windowNonce: windowNonce,
      dialEndpoint: endpoint,
    );
  }

  @override
  Future<SyncSession?> hostSync(
    PeerPairing peer,
    DocumentBuilder buildDocument,
  ) async {
    if (!await pairings.isSyncEnabled()) return null;
    final listener = await _transport.listen();
    final advertised = await discovery.advertise(tcpPort: listener.port);
    return _startSession(
      mode: _SessionMode.sync,
      host: true,
      pipeFuture: listener.nextPeer(),
      listener: listener,
      discoveryHandle: advertised,
      pairing: peer,
      buildDocument: buildDocument,
    );
  }

  @override
  Future<SyncSession?> joinSync(
    PeerPairing peer,
    SyncEndpoint endpoint,
    DocumentBuilder buildDocument,
  ) async {
    if (!await pairings.isSyncEnabled()) return null;
    return _startSession(
      mode: _SessionMode.sync,
      host: false,
      pipeFuture: _transport.connect(endpoint.host, endpoint.port),
      listener: null,
      discoveryHandle: null,
      pairing: peer,
      buildDocument: buildDocument,
    );
  }

  Future<SyncSession> _startSession({
    required _SessionMode mode,
    required bool host,
    required Future<SyncPipe> pipeFuture,
    required SyncListener? listener,
    required BeaconStopper? discoveryHandle,
    required PeerPairing? pairing,
    required DocumentBuilder? buildDocument,
    String? windowNonce,
    List<String> hostAddresses = const <String>[],
    SyncEndpoint? dialEndpoint,
  }) async {
    final identity = await pairings.identity();
    final session = _SocketSyncSession(
      identity: identity,
      mode: mode,
      host: host,
      pipeFuture: pipeFuture,
      listener: listener,
      discoveryStop: discoveryHandle,
      pairing: pairing,
      buildDocument: buildDocument,
      pairings: pairings,
      random: _random,
      pairingThrottle: _pairingThrottle,
      windowNonce: windowNonce,
      hostAddresses: hostAddresses,
      dialEndpoint: dialEndpoint,
    )..start();
    return session;
  }

  /// Mints a fresh pairing-window nonce (D-2): 16 random bytes, base64url so the
  /// QR's `t=` query parameter stays URL-safe. 24 characters with padding, well
  /// under the hello field's 64-character ceiling (`qrNonceMaxLength`).
  String _mintWindowNonce() => base64Url.encode(
        List<int>.generate(_windowNonceBytes, (_) => _random.nextInt(256)),
      );

  /// The candidate addresses a pairing QR would carry (D-4): RFC1918 IPv4
  /// literals, empty when none is usable. Runs inside the enabled guard, so a
  /// switched-off phone enumerates nothing.
  Future<List<String>> _selectedAddresses() async {
    final selection = await _addressSelector.select();
    return switch (selection) {
      SingleAddress(:final candidate) => <String>[candidate.address],
      AmbiguousAddresses(:final candidates) => <String>[
          for (final candidate in candidates) candidate.address,
        ],
      NoAddress() => const <String>[],
    };
  }

  /// Window-nonce size in bytes (D-2).
  static const int _windowNonceBytes = 16;
}

/// Which half of the ceremony this is.
enum _SessionMode { pairing, sync }
