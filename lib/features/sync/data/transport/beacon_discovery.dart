import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:logger/logger.dart';

import '../../../../core/services/app_logger.dart';
import '../../domain/model/discovered_peer.dart';
import '../../domain/model/sync_limits.dart';
import '../../domain/repositories/transport.dart';

/// Opens and releases the Android multicast lock.
///
/// Android will not deliver multicast or broadcast datagrams to an app in power
/// save unless the app holds a `WifiManager.MulticastLock`, and that API is
/// Java-only — so this is a four-line platform channel rather than a dependency
/// on one of the `multicast_lock` plugins on pub.dev. iOS and desktop have no
/// such concept, and get the no-op implementation.
abstract class MulticastLock {
  Future<void> acquire();

  Future<void> release();

  /// The no-op lock: everything works, nothing is acquired. Used on iOS and
  /// desktop, where there is no such thing to take.
  static MulticastLock none() => _NoopMulticastLock();
}

class _NoopMulticastLock implements MulticastLock {
  @override
  Future<void> acquire() async {}

  @override
  Future<void> release() async {}

  @override
  String toString() => 'MulticastLock(none)';
}

/// Enumerates interfaces. Same shape as `NetworkInterface.list`, for injection.
typedef NetworkInterfaceLister = Future<List<NetworkInterface>> Function({
  InternetAddressType type,
  bool includeLoopback,
  bool includeLinkLocal,
});

/// Binds a datagram socket. Injectable so a test can hand over a loopback pair
/// instead of touching the multicast group.
typedef DatagramSocketBinder = Future<RawDatagramSocket> Function(
  InternetAddress address,
  int port, {
  bool reuseAddress,
  bool reusePort,
  int ttl,
});

/// The announce-and-sweep discovery of D-B10.
///
/// Beacon payload — and read it as the whole privacy statement of discovery:
///
/// ```json
/// {"w":"mamadera-disc","v":1,"t":"<8 random bytes, per window>","p":41234}
/// ```
///
/// No device id. No label. No app version to fingerprint. A passive listener on
/// the network learns that some Mamadera device opened its pairing window, and
/// that the token changed if it does so again. Everything identifying goes
/// through the authenticated handshake instead, where it is encrypted and
/// covered by a MAC.
///
/// Both a multicast group address and the subnet broadcast address are used,
/// because home routers are inconsistent about which one they forward; a beacon
/// that reaches neither is caught by the manual-address fallback, which exists
/// for that case and for client-isolated guest Wi-Fi.
class BeaconDiscovery implements PeerDiscovery {
  BeaconDiscovery({
    MulticastLock? multicastLock,
    DatagramSocketBinder? socketBinder,
    NetworkInterfaceLister? interfaceLister,
  })  : _lock = multicastLock ?? MulticastLock.none(),
        _bind = socketBinder ?? _defaultBind,
        _interfaces = interfaceLister ?? NetworkInterface.list;

  static final Logger _logger = appLogger();

  final MulticastLock _lock;
  final DatagramSocketBinder _bind;
  final NetworkInterfaceLister _interfaces;

  @override
  Future<BeaconStopper?> advertise({required int tcpPort}) async {
    final token = _randomToken();
    final payload = Uint8List.fromList(
      utf8.encode(
        jsonEncode(<String, Object?>{
          'w': _wireType,
          'v': 1,
          't': token,
          'p': tcpPort,
        }),
      ),
    );

    final RawDatagramSocket socket;
    try {
      await _lock.acquire();
      socket = await _bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
        reusePort: true,
        ttl: 255,
      );
    } on Object catch (error) {
      // No multicast on this platform or interface. The caller shows the
      // manual-address path; this is not a failure the parent caused.
      _logger.d('discovery: beacon socket unavailable ($error)');
      await _lock.release();
      return null;
    }

    void beam() {
      for (final target in _beamTargets) {
        try {
          socket.send(payload, target, SyncLimits.beaconPort);
        } on Object catch (error) {
          // One unreachable address (IPv6 without a route, broadcast refused)
          // must not stop the other one.
          _logger.d('discovery: beam to ${target.address} skipped '
              '(${error.runtimeType})');
        }
      }
    }

    beam();
    final timer = Timer.periodic(SyncLimits.beaconInterval, (_) => beam());

    return () async {
      timer.cancel();
      socket.close();
      await _lock.release();
    };
  }

  @override
  Future<List<DiscoveredPeer>> sweep({
    Duration window = const Duration(seconds: 6),
  }) async {
    final found = <String, DiscoveredPeer>{};
    final RawDatagramSocket socket;
    try {
      await _lock.acquire();
      socket = await _bind(
        InternetAddress.anyIPv4,
        SyncLimits.beaconPort,
        reuseAddress: true,
        reusePort: true,
        ttl: 255,
      );
    } on Object catch (error) {
      _logger.d('discovery: sweep socket unavailable ($error)');
      await _lock.release();
      return const <DiscoveredPeer>[];
    }

    try {
      // Loopback stays on (it is the default, and stated because a test that
      // runs both halves on one host depends on it), and the hop count stays at
      // 1: a pairing beacon has no business leaving the local link.
      socket.multicastLoopback = true;
      final list = await _interfaces(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );
      for (final interface in list) {
        try {
          socket.joinMulticast(_multicastGroup, interface);
        } on Object catch (error) {
          _logger.d(
            'discovery: joinMulticast skipped on ${interface.name} '
            '(${error.runtimeType})',
          );
        }
      }
    } on Object catch (error) {
      _logger.d('discovery: interface enumeration failed ($error)');
    }

    final subscription = socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = socket.receive();
      if (datagram == null) return;
      final peer = parseBeacon(
        datagram.data,
        sourceAddress: datagram.address.address,
        seenAtUtc: DateTime.now().toUtc(),
      );
      if (peer != null) found[peer.token] = peer;
    });

    await Future<void>.delayed(window);

    await subscription.cancel();
    socket.close();
    await _lock.release();

    final cutoff = DateTime.now().toUtc().subtract(SyncLimits.beaconLifetime);
    final peers = found.values.where((peer) => peer.seenAtUtc.isAfter(cutoff));
    // Stable order for the list, so a row does not jump under a thumb.
    return peers.toList()
      ..sort((a, b) => a.token.compareTo(b.token));
  }

  /// Parses one beacon, or returns null for anything that is not ours.
  ///
  /// Port 42891 is not reserved: a neighbour's IoT beacon will arrive here, and
  /// the answer is to ignore it silently, not to log its payload.
  static DiscoveredPeer? parseBeacon(
    List<int> data, {
    required String sourceAddress,
    required DateTime seenAtUtc,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(data));
    } on Object {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['w'] != _wireType || decoded['v'] != 1) return null;
    final token = decoded['t'];
    final port = decoded['p'];
    if (token is! String || port is! int || port < 1 || port > 65535) {
      return null;
    }
    // The source address of the datagram is where a TCP connection goes: that
    // is the whole point of sweeping rather than reading a config.
    return DiscoveredPeer(
      token: token,
      host: sourceAddress,
      port: port,
      seenAtUtc: seenAtUtc,
    );
  }

  static const String _wireType = 'mamadera-disc';

  static final InternetAddress _multicastGroup =
      InternetAddress(SyncLimits.beaconMulticastGroup);

  static List<InternetAddress> get _beamTargets => <InternetAddress>[
        _multicastGroup,
        // Subnet broadcast, because home routers disagree about which of the two
        // they forward. One of them usually arrives.
        InternetAddress('255.255.255.255'),
      ];

  static String _randomToken() {
    final random = Random.secure();
    final bytes = Uint8List(8);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  static Future<RawDatagramSocket> _defaultBind(
    InternetAddress address,
    int port, {
    bool reuseAddress = false,
    bool reusePort = false,
    int ttl = 1,
  }) =>
      RawDatagramSocket.bind(
        address,
        port,
        reuseAddress: reuseAddress,
        reusePort: reusePort,
        ttl: ttl,
      );
}

