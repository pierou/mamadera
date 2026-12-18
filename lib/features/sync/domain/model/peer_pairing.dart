import 'dart:convert';

/// One paired device, including the shared key.
///
/// **This object is secret material.** `syncKeyBase64` is the pairing key that
/// decrypts everything the two devices exchange, so a `PeerPairing` belongs in
/// `flutter_secure_storage` and nowhere else. Two consequences are enforced
/// elsewhere and asserted in tests:
///
/// * it never enters the export document (D-B8 — a backup that showed who you
///   pair with would leak that two devices ever met), and
/// * [toString] does not print the key, because this class will end up in a log
///   line the moment somebody adds a debug print.
/// Where a paired peer listens: an IPv4 host and a TCP port, as the last
/// pairing that saw it did.
///
/// Nullable on [PeerPairing] on purpose — a pairing made over the legacy
/// multicast path carries no address, and the re-sync dialer falls back to the
/// beacon sweep for those (QR pairing plan D-8). A stored endpoint that cannot
/// be read, or whose port is out of range, loads as null rather than dropping
/// the whole pairing: the record stays usable, just without an endpoint to
/// dial.
class PeerEndpoint {
  const PeerEndpoint({required this.host, required this.port});

  /// IPv4 literal, as the QR payload's host half — never a hostname, because
  /// DNS is not part of the sync path.
  final String host;

  /// The TCP port, 1–65535.
  final int port;

  Map<String, Object?> toMap() => <String, Object?>{'host': host, 'port': port};

  /// Reads a stored endpoint, or returns null for anything unusable — a legacy
  /// record has no `endpoint` key at all, and a corrupt one must not take the
  /// pairing down with it.
  static PeerEndpoint? fromMap(Object? stored) {
    if (stored is! Map) return null;
    final host = stored['host'];
    final port = stored['port'];
    if (host is! String || host.isEmpty || port is! int) return null;
    if (port < 1 || port > 65535) return null;
    return PeerEndpoint(host: host, port: port);
  }

  @override
  String toString() => 'PeerEndpoint($host:$port)';
}

class PeerPairing {
  const PeerPairing({
    required this.deviceId,
    required this.label,
    required this.syncKeyBase64,
    required this.pairedAtUtc,
    this.lastSyncUtc,
    this.endpoint,
  });

  /// The peer's stable per-install identity. Not a MAC, not an IP: those change
  /// and both are traceable identifiers.
  final String deviceId;

  /// What the parent named this device ("Kitchen phone").
  final String label;

  /// The shared pairing key. Never sent, never logged, never exported.
  final String syncKeyBase64;

  final DateTime pairedAtUtc;

  /// When a sync with this peer last completed. Display only — the merge never
  /// reads it, because the merge is timestamp-driven per row, not per pairing.
  final DateTime? lastSyncUtc;

  /// Where this peer listens, as the last pairing that saw it did. Null for a
  /// pairing made over the legacy multicast path, which carries no address —
  /// the re-sync dialer dials [endpoint] directly when there is one and falls
  /// back to the beacon sweep when there is not (QR pairing plan D-8).
  final PeerEndpoint? endpoint;

  /// [clearEndpoint] exists because [endpoint] is nullable: passing null means
  /// "keep what is stored", and clearing needs its own switch. `markSynced`
  /// goes through here, so without this the first successful sync would drop a
  /// QR-stored endpoint and re-open exactly the gap D-8 closes.
  PeerPairing copyWith({
    DateTime? lastSyncUtc,
    PeerEndpoint? endpoint,
    bool clearEndpoint = false,
  }) =>
      PeerPairing(
        deviceId: deviceId,
        label: label,
        syncKeyBase64: syncKeyBase64,
        pairedAtUtc: pairedAtUtc,
        lastSyncUtc: lastSyncUtc ?? this.lastSyncUtc,
        endpoint: clearEndpoint ? null : (endpoint ?? this.endpoint),
      );

  Map<String, Object?> toMap() => <String, Object?>{
        'deviceId': deviceId,
        'label': label,
        'syncKeyBase64': syncKeyBase64,
        'pairedAtUtc': pairedAtUtc.toIso8601String(),
        if (lastSyncUtc != null) 'lastSyncUtc': lastSyncUtc!.toIso8601String(),
        // Omitted when null, so a record written by this build stays readable
        // by one that predates the endpoint, and vice versa.
        if (endpoint != null) 'endpoint': endpoint!.toMap(),
      };

  /// Reads a stored pairing, or returns null for a record this build cannot
  /// use (a corrupt field, a future schema). Null means "drop it", which is
  /// what the store does with an unreadable pairing rather than failing the
  /// whole read.
  static PeerPairing? fromMap(Object? stored) {
    if (stored is! Map) return null;
    final deviceId = stored['deviceId'];
    final label = stored['label'];
    final key = stored['syncKeyBase64'];
    final pairedAt = stored['pairedAtUtc'];
    if (deviceId is! String ||
        label is! String ||
        key is! String ||
        pairedAt is! String ||
        deviceId.isEmpty ||
        key.isEmpty) {
      return null;
    }

    final pairedAtUtc = DateTime.tryParse(pairedAt);
    if (pairedAtUtc == null) return null;
    final lastSync = stored['lastSyncUtc'];

    return PeerPairing(
      deviceId: deviceId,
      label: label,
      syncKeyBase64: key,
      pairedAtUtc: pairedAtUtc,
      lastSyncUtc: lastSync is String ? DateTime.tryParse(lastSync) : null,
      // A legacy record has no `endpoint` key; it reads as null and still
      // loads — the pairing stays usable, just without an endpoint to dial.
      endpoint: PeerEndpoint.fromMap(stored['endpoint']),
    );
  }

  /// Decodes the key. Throws [FormatException] on a stored value that is not
  /// base64, which the store treats as a corrupt record.
  List<int> get syncKeyBytes => base64Decode(syncKeyBase64);

  @override
  String toString() => 'PeerPairing($deviceId, $label, paired: '
      '${pairedAtUtc.toIso8601String()})';
}

/// This installation's identity, as the pairing ceremony shows it.
///
/// [deviceId] is a random UUID minted on first use and stored with the pairings
/// — never derived from hardware, so a reinstall simply looks like a new device
/// (which is exactly what D-B4 says a factory reset does).
class LocalDeviceIdentity {
  const LocalDeviceIdentity({required this.deviceId, required this.label});

  final String deviceId;
  final String label;

  LocalDeviceIdentity copyWith({String? label}) => LocalDeviceIdentity(
        deviceId: deviceId,
        label: label ?? this.label,
      );
}
