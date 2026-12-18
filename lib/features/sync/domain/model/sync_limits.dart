/// The size ceilings of the sync transport, in one place.
///
/// Each one exists to turn "the peer sent something enormous" into a refusal
/// with a reason, before the bytes can be allocated or parsed.
abstract final class SyncLimits {
  /// Largest frame the transport will assemble, in bytes.
  ///
  /// Sized as `maxBackupBytes` plus the envelope's own overhead: the document
  /// inside is base64 ciphertext (`4/3` of its plaintext) inside a JSON object.
  /// A frame over this is dropped unread, which is the point — the allocation
  /// ceiling is what protects a phone, not the parser behind it.
  static const int maxFrameBytes = 8 * 1024 * 1024;

  /// Largest document this feature will wrap or unwrap, in bytes.
  ///
  /// **The same ceiling the file path enforces** (`maxBackupBytes` in
  /// `ImportRepository`): a peer payload that skipped it would reach
  /// `parseExport` through a door the share-sheet path closes. The peer
  /// document is checked against it where it is opened (the session refuses an
  /// envelope whose declared size exceeds it), and
  /// `test/features/sync/domain/model/sync_limits_test.dart` pins the two
  /// constants to each other, so neither can drift alone.
  static const int maxDocumentBytes = 5 * 1024 * 1024;

  /// How long a pairing window stays open without a peer, in minutes.
  ///
  /// A device advertises and accepts pairings only while the parent is sitting
  /// on the pairing screen with the window open. Three minutes is long enough
  /// to read a code across a room and short enough that walking away closes it.
  static const int pairingWindowMinutes = 3;

  /// UDP port of the discovery beacon.
  ///
  /// One of the two fixed ports in the protocol — the other is [syncPort], the
  /// TCP listener next to it. Both are unprivileged and unusual, so nothing
  /// here needs a registry assignment — and nothing here is port 5353, because
  /// this feature does not speak DNS-SD (see D-B6/D-B10 in
  /// `docs/PLAN-sync-phase-b.md`).
  static const int beaconPort = 42891;

  /// The stable TCP port the sync listener binds (QR pairing plan D-8).
  ///
  /// Next door to the beacon's 42891. The listener exists only while a session
  /// is wanted, so a neighbour picking the same port is vanishingly unlikely —
  /// and the transport falls back to an ephemeral port when the bind fails, so
  /// a collision costs a different port number in the QR, never a failed
  /// pairing. The QR carries the actually-bound port either way, so pairing
  /// over QR works on the stable port and on the fallback alike.
  static const int syncPort = 42892;

  /// Multicast group the beacon is sent to.
  ///
  /// Admin-local scope (239.0.0.0/8, RFC 2365), not the mDNS group — this
  /// feature does not speak DNS-SD and must not sit on 224.0.0.251 pretending
  /// to. The number mirrors the port for the same reason every other name here
  /// does: one grep finds both halves.
  static const String beaconMulticastGroup = '239.42.89.1';

  /// How often an advertising device repeats its beacon.
  static const Duration beaconInterval = Duration(milliseconds: 1500);

  /// How long a beacon stays on the discovered list without a repeat.
  ///
  /// Three intervals plus slack: a dropped datagram must not make a peer
  /// flicker off the list while a parent is reading it.
  static const Duration beaconLifetime = Duration(seconds: 5);

  /// How long a **sync** window stays open without a peer, in minutes.
  ///
  /// Shorter than the pairing window on purpose: a sync needs no reading of a
  /// code across the room, so a window that nobody walked up to is a screen that
  /// was left on.
  static const Duration syncWindow = Duration(minutes: 2);

  /// How long a session waits for a peer's next frame before calling it dead.
  ///
  /// Long enough for a document build on a slow phone (the export reads eight
  /// tables and AES-decrypts every note), short enough that a dead socket does
  /// not leave a spinner on screen overnight.
  static const Duration frameTimeout = Duration(seconds: 45);

  /// Pairing attempts accepted in a rolling minute while a window is open.
  ///
  /// The 6-digit code is ~20 bits. A substitution attempt has to be *accepted by
  /// a parent* to succeed, so the real defence is the human; this counter exists
  /// so a scripted flood is visible in the UI as "too many pairing attempts"
  /// instead of an endless stream of dialogs.
  static const int maxPairingAttemptsPerMinute = 8;
}
