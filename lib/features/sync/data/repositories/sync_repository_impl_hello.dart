part of 'sync_repository_impl.dart';

// ── Peer hello validation ────────────────────────────────────────────────
//
// Lifted out of `_SocketSyncSession._handshake` so both stay inside the
// budgets (lizard length 150, the 800-line ratchet) — the same move the
// import feature made with `import_repository_restore_inserts.dart`. Same
// library: the function reaches the session's private members by instance,
// and the checks and the ordering between them are one security argument,
// so they travel together, comments and all.

/// Validates the revealed hello: it must be the one committed to, at the
/// protocol version this phone speaks, with a real peer id that is not this
/// phone's own. On any failure it tells the peer why in the peer's own
/// protocol and throws; only a hello that passes all of it is returned.
Future<HelloMessage> _verifyPeerHello(
  _SocketSyncSession session,
  Object revealed, {
  required String committedBase64,
}) async {
  if (revealed is! HelloMessage) {
    throw const SyncFailure(
      SyncFailureReason.malformedMessage,
      detail: 'expected hello',
    );
  }

  // The hello must be the one that was committed to — checked before anything is
  // derived from it, and before its self-chosen label or id is shown or stored.
  // A mismatch means the bytes changed between the commitment and the reveal, or
  // that the commitment was never a commitment to anything.
  if (!session._commitmentMatches(committedBase64, revealed)) {
    await session._sendSafely(
      const RejectionMessage(reason: RejectionCode.malformedHello),
    );
    throw const SyncFailure(
      SyncFailureReason.authenticationFailed,
      detail: 'commitment mismatch',
    );
  }
  final hello = revealed;
  if (hello.peerProtocolVersion != SyncWireMessage.protocolVersion) {
    await session._sendSafely(
        const RejectionMessage(reason: RejectionCode.versionMismatch));
    throw SyncFailure(
      SyncFailureReason.unsupportedVersion,
      detail: 'peer protocol ${hello.peerProtocolVersion}',
    );
  }
  // Build parity: the peer must attest the app version this phone runs. A peer
  // that cannot attest (an older build predating this field) or attests a
  // different version is refused here — before any key is derived and before its
  // self-chosen label is stored — because a different build is a different sync
  // format, and syncing across it is how schema drift becomes data loss. The
  // build number is logged but never gated: store pipelines number builds
  // differently, so two phones on identical code can legitimately report
  // different ones (Play uses the pubspec number, App Store Connect its own).
  if (hello.appVersion != AppConfig.version) {
    await session._sendSafely(
        const RejectionMessage(reason: RejectionCode.versionMismatch));
    throw SyncFailure(
      SyncFailureReason.unsupportedVersion,
      detail: 'peer app ${hello.appVersion ?? "none"} '
          'build ${hello.buildNumber ?? "?"}',
    );
  }
  // A device id is a UUID, ours included, and it is the identity the pairing is
  // stored under. Accepting an arbitrary string here would let a stranger claim
  // the empty id (which `PeerPairing.fromMap` later drops, so the pairing
  // vanishes) or, worse, the *real* peer's id — and `savePairing` replaces
  // without asking, so a legitimate pairing would be quietly overwritten.
  if (!isUuid(hello.deviceId)) {
    await session._sendSafely(
      const RejectionMessage(reason: RejectionCode.malformedHello),
    );
    throw const SyncFailure(
      SyncFailureReason.malformedPublicKey,
      detail: 'peer id is not a uuid',
    );
  }
  session._peerLabel = hello.label;
  if (hello.deviceId == session._identity.deviceId) {
    // Two windows on the same install: a phone cannot pair with itself, and a
    // session that got this far would store a pairing keyed on its own id.
    throw const SyncFailure(
      SyncFailureReason.peerRejected,
      detail: 'same device id',
    );
  }
  // The D-2 window-nonce gate: pairing mode only, host side only. A joiner that
  // scanned a QR echoes the host's current-window nonce; a mismatch means the
  // code came from a stale or foreign window and dies here, instead of a silent
  // dead session. A null nonce passes: the legacy multicast pairing carries no
  // QR, and re-sync hellos carry none — the gate is pairing-mode-scoped, never
  // unconditional, so an unconditional check would break exactly the path the
  // stable port exists for.
  if (session._mode == _SessionMode.pairing && session._host) {
    final presented = hello.windowNonce;
    if (presented != null && presented != session._windowNonce) {
      await session._sendSafely(
        const RejectionMessage(reason: RejectionCode.unspecified),
      );
      throw const SyncFailure(
        SyncFailureReason.windowNonceExpired,
        detail: 'stale or foreign window nonce',
      );
    }
  }
  return hello;
}
