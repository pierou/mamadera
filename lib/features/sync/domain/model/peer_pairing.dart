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
class PeerPairing {
  const PeerPairing({
    required this.deviceId,
    required this.label,
    required this.syncKeyBase64,
    required this.pairedAtUtc,
    this.lastSyncUtc,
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

  PeerPairing copyWith({DateTime? lastSyncUtc}) => PeerPairing(
        deviceId: deviceId,
        label: label,
        syncKeyBase64: syncKeyBase64,
        pairedAtUtc: pairedAtUtc,
        lastSyncUtc: lastSyncUtc ?? this.lastSyncUtc,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        'deviceId': deviceId,
        'label': label,
        'syncKeyBase64': syncKeyBase64,
        'pairedAtUtc': pairedAtUtc.toIso8601String(),
        if (lastSyncUtc != null) 'lastSyncUtc': lastSyncUtc!.toIso8601String(),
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
