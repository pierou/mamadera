import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';

import '../../../../core/services/app_logger.dart';
import '../../../../core/services/uuid.dart';
import '../../domain/model/peer_pairing.dart';
import '../../domain/repositories/pairing_repository.dart';

/// Pairings, the device identity and the consent switch, in
/// `flutter_secure_storage`.
///
/// That choice is the D-B8 decision and it is load-bearing, so it is stated in
/// the file name of the reason: **a pairing cannot appear in a backup because it
/// is not in the database.** `ExportRepositoryImpl` reads the eight drift tables
/// with unfiltered reads — that is what makes it a complete backup — so a
/// `sync_peers` table would have been inside the export document from the day it
/// was created, and a backup file would have been evidence of which two phones
/// had met.
///
/// The same reason puts the consent switch here rather than in the
/// `app_settings` table: `appSettings` **is** an exported section (format 4+),
/// and consent that travels to a peer is not that peer's consent.
///
/// Key material and the flag live in one JSON value per concern; the number of
/// pairings is one, so there is nothing to index and nothing to query.
class PairingRepositoryImpl implements PairingRepository {
  PairingRepositoryImpl(
      {FlutterSecureStorage? secureStorage, String? deviceLabel})
      : _storage = secureStorage ?? const FlutterSecureStorage(),
        _defaultLabel = deviceLabel;

  /// The sync master key is `mamadera_master_key`; these are its neighbours, and
  /// the naming keeps them in the same group when a developer lists the keys.
  static const String _pairingsKey = 'mamadera_sync_pairings';
  static const String _enabledKey = 'mamadera_sync_enabled';
  static const String _autoEnabledKey = 'mamadera_sync_auto_enabled';
  static const String _deviceIdKey = 'mamadera_sync_device_id';
  static const String _deviceLabelKey = 'mamadera_sync_device_label';

  static final Logger _logger = appLogger();

  final FlutterSecureStorage _storage;

  /// Platform hint for the first-run device label ("iPhone", "Android").
  final String? _defaultLabel;

  @override
  Future<bool> isSyncEnabled() async {
    try {
      return await _storage.read(key: _enabledKey) == 'true';
    } on Object catch (error) {
      // A storage that throws reads as "off", which is the safe direction: the
      // feature stays closed rather than running on a state we cannot read.
      _logger.d('sync: consent flag unreadable ($error) — treated as off');
      return false;
    }
  }

  @override
  Future<void> setSyncEnabled({required bool enabled}) =>
      _storage.write(key: _enabledKey, value: enabled ? 'true' : 'false');

  @override
  Future<bool> isAutoSyncEnabled() async {
    try {
      return await _storage.read(key: _autoEnabledKey) == 'true';
    } on Object catch (error) {
      // Same failure mode as the master consent: unreadable reads as off.
      _logger.d('sync: auto-sync flag unreadable ($error) — treated as off');
      return false;
    }
  }

  @override
  Future<void> setAutoSyncEnabled({required bool enabled}) =>
      _storage.write(key: _autoEnabledKey, value: enabled ? 'true' : 'false');

  @override
  Future<LocalDeviceIdentity> identity() async {
    final stored = await _storage.read(key: _deviceIdKey);
    // `isUuid` rather than "non-empty": a half-written value must not become a
    // permanent device identity that every peer then caches.
    final deviceId = stored != null && isUuid(stored) ? stored : newUuid();
    if (stored != deviceId) {
      await _storage.write(key: _deviceIdKey, value: deviceId);
    }

    final storedLabel = await _storage.read(key: _deviceLabelKey);
    return LocalDeviceIdentity(
      deviceId: deviceId,
      label: (storedLabel == null || storedLabel.isEmpty)
          ? (_defaultLabel == null ? 'Mamadera' : 'Mamadera · $_defaultLabel')
          : storedLabel,
    );
  }

  @override
  Future<void> setDeviceLabel(String label) {
    final trimmed = label.trim();
    return _storage.write(key: _deviceLabelKey, value: trimmed);
  }

  @override
  Future<List<PeerPairing>> pairings() async {
    final raw = await _storage.read(key: _pairingsKey);
    if (raw == null || raw.isEmpty) return const <PeerPairing>[];

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (error) {
      _logger.d('sync: pairing store unreadable (${error.message}) — ignored');
      return const <PeerPairing>[];
    }
    if (decoded is! List) return const <PeerPairing>[];

    // One unreadable record drops itself; it does not take the others with it.
    return decoded
        .map(PeerPairing.fromMap)
        .whereType<PeerPairing>()
        .toList(growable: false);
  }

  @override
  Future<PeerPairing?> pairingFor(String deviceId) async {
    final all = await pairings();
    for (final pairing in all) {
      if (pairing.deviceId == deviceId) return pairing;
    }
    return null;
  }

  @override
  Future<void> savePairing(PeerPairing pairing) async {
    // Merge, not replace: a re-pair over the legacy multicast path carries no
    // endpoint and must not wipe a QR-stored one (QR pairing plan D-8). The
    // stored endpoint survives unless the incoming pairing brings its own.
    final existing = await pairingFor(pairing.deviceId);
    final merged = existing != null && pairing.endpoint == null
        ? pairing.copyWith(endpoint: existing.endpoint)
        : pairing;
    final others = (await pairings())
        .where((other) => other.deviceId != pairing.deviceId)
        .toList();
    await _writeAll(<PeerPairing>[...others, merged]);
  }

  @override
  Future<void> revokePairing(String deviceId) async {
    final remaining = (await pairings())
        .where((pairing) => pairing.deviceId != deviceId)
        .toList();
    await _writeAll(remaining);
    _logger.d('sync: pairing revoked');
  }

  @override
  Future<void> removeAllPairings() async {
    await _storage.delete(key: _pairingsKey);
  }

  @override
  Future<void> markSynced(String deviceId, DateTime syncedAtUtc) async {
    final all = await pairings();
    // copyWith carries the endpoint through unchanged: the first successful
    // sync must not drop a QR-stored endpoint (QR pairing plan D-8).
    final updated = <PeerPairing>[
      for (final pairing in all)
        if (pairing.deviceId == deviceId)
          pairing.copyWith(lastSyncUtc: syncedAtUtc)
        else
          pairing,
    ];
    await _writeAll(updated);
  }

  Future<void> _writeAll(List<PeerPairing> all) => _storage.write(
        key: _pairingsKey,
        value: jsonEncode(<Object?>[
          for (final pairing in all) pairing.toMap(),
        ]),
      );
}
