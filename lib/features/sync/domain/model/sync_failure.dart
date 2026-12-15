/// Why a sync cryptographic operation refused to continue.
///
/// A closed set on purpose, mirroring `ImportRejectionReason`: the UI translates
/// the enum, and nothing ever puts message text, key material or peer content on
/// screen. The reason codes are also what the log is allowed to carry.
enum SyncFailureReason {
  /// A peer message could not be parsed, or a length did not add up.
  malformedMessage,

  /// A peer public key was not a usable P-256 point (bad length, infinity, or
  /// not on the curve).
  malformedPublicKey,

  /// The AEAD tag did not verify: wrong key, tampered bytes, or a frame from a
  /// different session. This is the one reason that means *attack or key drift*,
  /// and it must never be treated as a retry.
  authenticationFailed,

  /// Frames arrived out of order, repeated, or with a skipped sequence number.
  replayRejected,

  /// The peer spoke a protocol, envelope or sync format this build does not
  /// implement.
  unsupportedVersion,

  /// A payload exceeded the declared ceiling.
  payloadTooLarge,

  /// The peer refused or closed the session for a reason it stated.
  peerRejected,

  /// Discovery, connect, read or write failed at the socket level.
  transportFailed,

  /// The scanned or stored endpoint was refused before any connect: not an
  /// IPv4 literal, not on a private LAN range (RFC1918), this phone's own
  /// address, or a port outside 1–65535 (QR pairing plan D-5). The screen
  /// frames it as "not on the same Wi-Fi network" and offers a re-scan —
  /// never "try again near the other phone": a stale IP is a re-pairing,
  /// not a retry.
  endpointRefused,

  /// The parent said the pairing codes did not match. Not an error: the
  /// verification worked.
  codeDeclined,

  /// The pairing or sync window closed without a peer arriving. Different from
  /// [cancelled] because the parent did nothing: the screen says "start again",
  /// not "cancelled", and a parent who reads the second message while the phone
  /// sat waiting for three minutes thinks their own hands caused it.
  pairingExpired,

  /// The hello carried a window nonce that is not the host's current window
  /// (QR pairing plan D-2): a photographed or stale QR. The screen says "that
  /// code has expired" and offers a re-scan, rather than a silent dead session.
  windowNonceExpired,

  /// Too many pairing attempts in the rolling minute: the session refused to
  /// put another code in front of the parent. Not an attack detection — see
  /// `PairingThrottle` — just a refusal to be a nuisance target.
  rateLimited,

  /// The user cancelled.
  cancelled,
}

/// A sync-layer failure carrying a translatable reason and nothing else.
///
/// No key bytes, no peer text, no socket address: the message is the reason
/// enum, and the details stay in the log where the logger can hold them.
class SyncFailure implements Exception {
  const SyncFailure(this.reason, {this.detail});

  final SyncFailureReason reason;

  /// Log-only detail (an exception type, a frame length). Never shown, and
  /// never carrying peer content.
  final String? detail;

  @override
  String toString() =>
      'SyncFailure(${reason.name}${detail == null ? '' : ': $detail'})';
}
