import 'peer_pairing.dart';
import 'sync_failure.dart';

/// What the transport is doing, as the screen sees it.
///
/// A session is a state machine the UI only *observes* and *confirms*: it never
/// drives timings, and nothing here can write to the database. The two moments
/// a parent acts are `SessionNeedsCodeConfirmation` (compare the two
/// numbers) and the merge confirmation, which lives in the import controller,
/// not here.
sealed class SyncSessionEvent {
  const SyncSessionEvent();
}

/// The session began. [host] is true when this side is listening.
class SessionStarted extends SyncSessionEvent {
  const SessionStarted({required this.host});

  final bool host;
}

/// Listening, nobody has connected yet.
class SessionWaitingForPeer extends SyncSessionEvent {
  const SessionWaitingForPeer();
}

/// The pairing host is listening with its QR window open (QR pairing plan D-3).
///
/// Carries everything the QR will encode — the window nonce, the port actually
/// bound, the candidate addresses and when the window closes — so the screen can
/// render the code and the address the parents compare (D-6). This slice only
/// emits and carries it; the QR rendering itself is a later slice (D-7).
class SessionListening extends SyncSessionEvent {
  const SessionListening({
    required this.nonce,
    required this.port,
    required this.addresses,
    required this.expiresAtUtc,
  });

  /// The host's current window nonce — the QR's `t=` parameter (D-2). The host
  /// verifies a joiner's hello against this value.
  final String nonce;

  /// The port the listener actually bound: the stable sync port, or the
  /// ephemeral fallback (D-8). The QR carries this number either way.
  final int port;

  /// Candidate IPv4 addresses for the QR (D-4); empty when none is usable.
  final List<String> addresses;

  /// When the pairing window closes.
  final DateTime expiresAtUtc;
}

/// A device connected and the handshake is done. [shortCode] is the six digits
/// this side computed; the parent's job is to see the same digits next to it.
class SessionNeedsCodeConfirmation extends SyncSessionEvent {
  const SessionNeedsCodeConfirmation({
    required this.shortCode,
    required this.peerLabel,
  });

  final String shortCode;

  /// The name the *peer* announced. Unverified until the code is confirmed —
  /// which is precisely why the screen shows it in the same breath as the code.
  final String peerLabel;
}

/// The codes matched on both sides and the pairing is stored.
class SessionPaired extends SyncSessionEvent {
  const SessionPaired({required this.pairing});

  final PeerPairing pairing;
}

/// The document is sealed and on its way out.
class SessionSendingDocument extends SyncSessionEvent {
  const SessionSendingDocument({required this.bytes});

  final int bytes;
}

/// The peer's document arrived and opened.
class SessionReceivingDocument extends SyncSessionEvent {
  const SessionReceivingDocument({required this.bytes});

  final int bytes;
}

/// The peer's document, plaintext, in memory.
///
/// Deliberately carried as an opaque string: the session does not know what a
/// `trackingEvents` section is, which is what lets the merge stay the shipped
/// one. Whoever receives this hands it to the same `parseExport` the share-sheet
/// path uses — see the equivalence test in `docs/PLAN-sync-phase-b.md` §4.
class SessionPeerDocument extends SyncSessionEvent {
  const SessionPeerDocument({
    required this.documentJson,
    required this.sentAtUtc,
    required this.digestBase64,
  });

  final String documentJson;
  final DateTime sentAtUtc;

  /// SHA-256 of the document, as the sender stated it. Lets the UI say "this is
  /// the same document as last time" instead of merging zeros and calling it a
  /// success.
  final String digestBase64;
}

/// Nothing new from the peer: its document is byte-identical to one already
/// offered on this pairing.
class SessionNothingNew extends SyncSessionEvent {
  const SessionNothingNew();
}

/// The session ended with what it achieved.
class SessionFinished extends SyncSessionEvent {
  const SessionFinished({required this.outcome});

  final SyncSessionOutcome outcome;
}

/// The session ended in a refusal. [reason] decides the translated sentence.
class SessionFailed extends SyncSessionEvent {
  const SessionFailed({required this.reason, this.rejection});

  final SyncFailureReason reason;

  /// The peer's own stated reason, when the failure came from a peer that said
  /// why (as opposed to a socket that dropped).
  final String? rejection;
}

/// What a completed session achieved, for the result line on screen.
enum SyncSessionOutcome {
  /// The pairing was created. No document crossed in a pairing session.
  paired,

  /// The peer's document was delivered for merge.
  documentDelivered,

  /// The peer had nothing new to send.
  nothingNew,
}

/// One pairing or sync conversation, from hello to goodbye.
///
/// Implementations own the socket, the record layer and the timeouts. They do
/// **not** own any database, any file, or the merge: the document leaves this
/// object as a string and everything after that is the shipped import path.
abstract class SyncSession {
  /// The observable state, in order.
  Stream<SyncSessionEvent> get events;

  /// True while the session may still be used.
  bool get isActive;

  /// The parent says: the code on this screen is the code on the other screen.
  ///
  /// Call it only after a `SessionNeedsCodeConfirmation` event. Until both
  /// devices have said it, the pairing is not stored — a pairing that one side
  /// has confirmed is no pairing at all, it is a half-open door.
  Future<void> confirmCode();

  /// The parent says: the codes do not match. Aborts, stores nothing, and says
  /// so — this is the verification working, not failing.
  Future<void> declineCode();

  /// Stops now. Closes the socket, drops the key material, writes nothing.
  Future<void> abort();
}
