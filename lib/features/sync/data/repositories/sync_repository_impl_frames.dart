part of 'sync_repository_impl.dart';

// ── Frame receive ────────────────────────────────────────────────────────
//
// Lifted out of `_SocketSyncSession` so both stay inside the budgets (lizard
// length 150, the 800-line ratchet) — the same move `_hello.dart` made for the
// hello checks. Same library: the functions reach the session's private frame
// state by instance, and the buffering rules — classification fixed at arrival,
// a bounded queue, a failure that is sticky until the session ends — are one
// security argument, so they travel together, comments and all.

void _startReading(_SocketSyncSession session, SyncPipe pipe) {
  session._inboundSubscription = pipe.inbound.listen(
    (Uint8List chunk) => _onChunk(session, chunk),
    onError: (Object error) {
      _wake(
        session,
        SyncFailure(
          SyncFailureReason.transportFailed,
          detail: 'read ${error.runtimeType}',
        ),
      );
    },
    onDone: () => _wake(
      session,
      const SyncFailure(
        SyncFailureReason.transportFailed,
        detail: 'peer closed',
      ),
    ),
    cancelOnError: false,
  );
}

void _onChunk(_SocketSyncSession session, Uint8List chunk) {
  final List<Uint8List> bodies;
  try {
    bodies = session._assembler.add(chunk);
  } on SyncFailure catch (failure) {
    _wake(session, failure);
    return;
  }
  for (final body in bodies) {
    session._arrivalCount++;
    final sealed = session._arrivalCount > _SocketSyncSession._preConfirmFrames;
    session._pendingBodies.add(_PendingFrame(body: body, sealed: sealed));
    // Only cleartext frames can carry a rejection: after the confirm exchange
    // there is no such thing as an unauthenticated "no" any more.
    if (!sealed) _noticeRejection(session, body);
    // The queue is bounded because, before the confirm exchange, its producer
    // has proved nothing: a stranger must not be able to grow this phone's
    // memory while the parent reads a code. A real session never exceeds a
    // handful.
    if (session._pendingBodies.length > _SocketSyncSession._maxPendingFrames) {
      _wake(
          session,
          const SyncFailure(
            SyncFailureReason.payloadTooLarge,
            detail: 'too many buffered frames',
          ));
      return;
    }
  }
  _wake(session, null);
}

/// The next message, waiting for one if nothing is buffered.
///
/// Pre-confirmation frames are the cleartext ones the handshake needs in
/// order to exist; from the record layer onwards every frame has been opened
/// by [RecordOpener] before it reaches `_pendingBodies` (see [_onChunk]). A
/// peer's `reject` is turned into a failure here rather than returned as a
/// message the caller would then have to remember to check for.
Future<SyncWireMessage> _receive(_SocketSyncSession session) async {
  final sticky = session._stickyFailure;
  if (sticky != null) throw sticky;
  if (session._pendingBodies.isNotEmpty) {
    return _decode(session, session._pendingBodies.removeAt(0));
  }

  final waiter = Completer<_PendingFrame>();
  session._frameWaiter = waiter;
  // An explicit Timer, not `Future.timeout`: the timer a timeout installs is
  // not reachable, so a session the parent walked away from would keep
  // counting its 45 seconds after the socket was already closed.
  final watchdog = Timer(SyncLimits.frameTimeout, () {
    if (!waiter.isCompleted) {
      waiter.completeError(
        const SyncFailure(
          SyncFailureReason.transportFailed,
          detail: 'frame timeout',
        ),
      );
    }
  });
  session._frameWatchdog = watchdog;
  try {
    return _decode(session, await waiter.future);
  } finally {
    watchdog.cancel();
    session
      .._frameWatchdog = null
      .._frameWaiter = null;
  }
}

/// Records a peer rejection that landed while the code decision was open.
///
/// A parse attempt, not a second state machine: pre-confirmation frames are
/// cleartext by necessity (there is no key yet), so this costs a `jsonDecode`
/// of a frame that was going to be decoded anyway.
void _noticeRejection(_SocketSyncSession session, Uint8List body) {
  if (session._peerReject.isCompleted) return;
  try {
    final message = SyncWireMessage.decode(utf8.decode(body));
    if (message is RejectionMessage && !session._peerReject.isCompleted) {
      session._peerReject.complete(message.reason);
    }
  } on Object {
    // Not a message we can read: whatever it is, `_decode` will say so when
    // the state machine gets to it. A rejection peek never decides anything.
  }
}

SyncWireMessage _decode(_SocketSyncSession session, _PendingFrame frame) {
  final Uint8List plaintext;
  if (frame.sealed) {
    final opener = session._opener;
    if (opener == null) {
      // Unreachable in a correct session: a sealed frame is only buffered
      // after the opener exists, and it is only opened after that frame's
      // predecessors have been processed.
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'sealed frame before the record layer',
      );
    }
    plaintext = opener.open(frame.body);
  } else {
    plaintext = frame.body;
  }
  final message = SyncWireMessage.decode(utf8.decode(plaintext));
  if (message is RejectionMessage) {
    throw SyncFailure(
      SyncFailureReason.peerRejected,
      detail: message.reason.wireName,
    );
  }
  return message;
}

/// Wakes a waiting [_receive], either with the next buffered frame or with the
/// reason there will not be one. A failure that arrives with nobody waiting is
/// **kept**, not dropped: the next [_receive] throws it, so a frame injected
/// between two reads is as fatal as one injected during a read.
void _wake(_SocketSyncSession session, SyncFailure? failure) {
  if (failure != null) {
    session._stickyFailure ??= failure;
    final waiter = session._frameWaiter;
    if (waiter == null || waiter.isCompleted) return;
    waiter.completeError(failure);
    return;
  }
  final waiter = session._frameWaiter;
  if (waiter == null || waiter.isCompleted) return;
  if (session._pendingBodies.isEmpty) return;
  waiter.complete(session._pendingBodies.removeAt(0));
}

/// One received frame, with the cleartext/sealed classification fixed when it
/// arrived, not when it is read.
class _PendingFrame {
  const _PendingFrame({required this.body, required this.sealed});

  final Uint8List body;
  final bool sealed;
}
