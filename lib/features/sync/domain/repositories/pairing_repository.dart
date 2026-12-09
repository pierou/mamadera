import '../model/peer_pairing.dart';

/// Where the pairing state lives.
///
/// The contract that decides D-B8 is in the *choice of implementation*, not in
/// this file: pairings and the device identity are stored in
/// `flutter_secure_storage`, never in a drift table. A table would be readable
/// by any code that holds the database, and — the load-bearing part —
/// `ExportRepository` reads *every* table with unfiltered reads, so a peer list
/// in the database would be inside the backup file by construction and would
/// leak that two devices ever met. In secure storage it is structurally
/// impossible, which is worth more than a rule to remember.
///
/// [setSyncEnabled] is the consent switch (PLAN-sync-phase-b §3). It gates the
/// feature at the transport: while it is false nothing advertises, browses,
/// listens or connects, and there is a test that says so
/// (`test/features/sync/data/repositories/sync_repository_guard_test.dart`).
abstract class PairingRepository {
  /// Whether the parent has switched LAN sync on, on **this** device.
  ///
  /// Per device, and deliberately outside the exported document: consent that
  /// travels to a peer is not that device's consent.
  Future<bool> isSyncEnabled();

  /// Records the consent decision.
  ///
  /// Named rather than positional: a bare `true` at a call site is exactly the
  /// kind of argument that flips a privacy switch by accident. Turning it off does not revoke pairings — it
  /// stops the transport. Revoking is its own, explicit action.
  Future<void> setSyncEnabled({required bool enabled});

  /// Whether the parent has switched on automatic exchange (Phase B.5, plan
  /// `docs/PLAN-sync-auto.md` D-AT3): sessions the app starts by itself, while
  /// it is in the foreground, behind the master consent above.
  ///
  /// A second switch, never a mode of the first: the master consent is the
  /// mandate line, and the auto flag is a convenience inside it. Off by
  /// default, and force-cleared whenever the master consent goes off — a
  /// switch that keeps state after its feature is off is a switch that lies.
  Future<bool> isAutoSyncEnabled();

  /// Records the automatic-exchange decision.
  Future<void> setAutoSyncEnabled({required bool enabled});

  /// This device's identity, minted on first use.
  Future<LocalDeviceIdentity> identity();

  /// Renames this device, as the other phone will see it.
  Future<void> setDeviceLabel(String label);

  /// Every live pairing. One pair at a time is the design (PLAN-sync-phase-b
  /// §1); the list exists so the UI can show and revoke, not to invite a crowd.
  Future<List<PeerPairing>> pairings();

  /// The pairing for [deviceId], or null.
  Future<PeerPairing?> pairingFor(String deviceId);

  /// Stores or replaces the pairing for one device.
  Future<void> savePairing(PeerPairing pairing);

  /// Forgets one device. Its rows stay: revoking who may talk to you is not a
  /// delete, and D-B4 says so (a revoked peer keeps its rows).
  Future<void> revokePairing(String deviceId);

  /// Forgets every device. Used by "delete all pairings" and by the database
  /// reset, which must not leave a key behind that nothing can reach any more.
  Future<void> removeAllPairings();

  /// Stamps a completed sync onto the pairing, for the screen's last line.
  Future<void> markSynced(String deviceId, DateTime syncedAtUtc);
}
