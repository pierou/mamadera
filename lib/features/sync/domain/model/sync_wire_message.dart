import 'dart:convert';

import '../model/sync_failure.dart';

/// The messages of the sync protocol, as one closed set.
///
/// Two families, and the difference is the security story:
///
/// * **before the key is confirmed** the frames go out in the clear, because
///   the exchange *is* how a key comes to exist. Those messages carry ephemeral
///   public material and a MAC — nothing else. Discovery already leaked that a
///   device exists (D-B1); these bytes leak no content and no key.
/// * **after the MAC verifies** every frame is sealed by the record layer, so
///   what follows is a document, a label, or a goodbye.
///
/// Parsing is total: an unknown `type`, a missing field or a wrong type becomes
/// a [SyncFailure], never a null that some caller has to guess about.
sealed class SyncWireMessage {
  const SyncWireMessage();

  /// The transport protocol version, carried in every hello.
  ///
  /// One number, checked before anything else is done with a peer. A peer that
  /// does not match says so and closes; there is no negotiated subset, because a
  /// negotiated subset of a handshake is how downgrade bugs are born.
  static const int protocolVersion = 1;

  Map<String, Object?> toJson();

  /// The encoded frame payload.
  String encode() => jsonEncode(toJson());

  static SyncWireMessage decode(String text) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (error) {
      throw SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: error.message,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'message is not an object',
      );
    }
    return SyncWireMessage.fromJson(decoded);
  }

  static SyncWireMessage fromJson(Map<String, dynamic> json) {
    const failure = SyncFailureReason.malformedMessage;
    return switch (json['type']) {
      'commit' => CommitMessage(
          commitmentBase64: _string(
            json['commitment'],
            failure,
            maxLength: 64,
          ),
        ),
      'hello' => HelloMessage(
          peerProtocolVersion: _int(json['protocolVersion'], failure),
          deviceId: _string(json['deviceId'], failure, maxLength: 64),
          label: _string(json['label'], failure, maxLength: 64),
          nonceBase64: _string(json['nonce'], failure, maxLength: 24),
          publicKeyBase64: _string(
            json['publicKey'],
            failure,
            maxLength: 132,
          ),
          // Version attestation. A peer that does not send these (an older build)
          // leaves them null, and the hello validation refuses a peer that cannot
          // attest the version it runs. Absent and wrong-typed both read as null:
          // the validation rejects a null appVersion either way, so the two cases
          // cannot diverge into different outcomes.
          appVersion: json['appVersion'] is String
              ? _string(json['appVersion'], failure, maxLength: 16)
              : null,
          buildNumber: json['buildNumber'] is int
              ? _int(json['buildNumber'], failure)
              : null,
          // Pairing-window nonce (QR pairing plan D-2). Absent reads as null —
          // a re-sync hello carries none and must pass the pairing-mode gate;
          // an over-length value is refused by the same ceiling rule as every
          // other string here.
          windowNonce: json['windowNonce'] is String
              ? _string(json['windowNonce'], failure, maxLength: 64)
              : null,
        ),
      'confirm' => ConfirmMessage(
          macBase64: _string(json['mac'], failure, maxLength: 64),
        ),
      'meta' => MetaMessage(
          deviceId: _string(json['deviceId'], failure, maxLength: 64),
          label: _string(json['label'], failure, maxLength: 64),
        ),
      'reject' => RejectionMessage(
          reason: RejectionCode.fromWire(
            _string(json['reason'], failure),
          ),
        ),
      'syncOffer' => SyncOfferMessage(
          documentBytes: _int(json['documentBytes'], failure),
          digestBase64: _string(json['sha256'], failure),
        ),
      'syncDocument' => SyncDocumentMessage(
          envelopeJson: _string(json['envelope'], failure),
        ),
      'done' => const DoneMessage(),
      _ => throw SyncFailure(
          failure,
          detail: 'unknown message type ${json['type']}',
        ),
    };
  }

  /// A string field, with a ceiling.
  ///
  /// Pre-confirmation frames come from a device that has proved nothing, and the
  /// session hands `label` to the pairing screen and the pairing store, and
  /// `deviceId` into the HKDF labels. An 8 MiB label inside a legal 8 MiB frame is
  /// therefore a stranger writing megabytes into secure storage and into a
  /// `ListTile`. Nothing legitimate is anywhere near these lengths: a device id is
  /// 36 characters, a label 64, a 16-byte nonce 24 in base64, and an uncompressed
  /// P-256 point 65, which is 88 in base64 (132 leaves room for a peer that pads
  /// its encoding rather than rejecting it outright).
  static String _string(
    Object? value,
    SyncFailureReason reason, {
    int maxLength = 65536,
  }) {
    if (value is! String) throw SyncFailure(reason, detail: 'string field');
    if (value.length > maxLength) {
      throw SyncFailure(reason, detail: 'string field too long');
    }
    return value;
  }

  static int _int(Object? value, SyncFailureReason reason) {
    if (value is! int) throw SyncFailure(reason, detail: 'integer field');
    return value;
  }
}

/// The opening frame: ephemeral key, nonce and identity, in the clear.
class HelloMessage extends SyncWireMessage {
  const HelloMessage({
    required this.peerProtocolVersion,
    required this.deviceId,
    required this.label,
    required this.nonceBase64,
    required this.publicKeyBase64,
    this.appVersion,
    this.buildNumber,
    this.windowNonce,
  });

  /// What the peer says it speaks. Compared against [SyncWireMessage
  /// .protocolVersion] before anything else is done with it.
  final int peerProtocolVersion;
  final String deviceId;
  final String label;

  /// 16 random bytes, fresh per session. Feeds the transcript, so it feeds every
  /// derived key: this is what makes a captured session key useless next time.
  final String nonceBase64;

  /// Ephemeral P-256 public point, uncompressed.
  final String publicKeyBase64;

  /// The app version this sender runs (e.g. '1.5.0'), or null if the sender is an
  /// older build that does not attest. The hello validation requires it to match
  /// the receiver's own app version; a peer that cannot attest is refused. Not
  /// part of the commitment (which binds id, nonce and key only), so editing it
  /// trips the version check rather than the commitment check.
  final String? appVersion;

  /// The sender's build number, or null if unattested. Carried for diagnosis
  /// only — never a parity gate, because store pipelines number builds
  /// differently (see `AppConfig.buildNumber`).
  final int? buildNumber;

  /// The pairing window's nonce, sent by the joiner in pairing mode only
  /// (QR pairing plan D-2).
  ///
  /// The host checks it against its current window's value, so a photographed
  /// or stale QR dies with "that code has expired" instead of a silent dead
  /// session. A re-sync hello carries none — null — and must pass: the gate is
  /// pairing-mode-scoped, so an unconditional check would break exactly the
  /// path the stable port exists for. Not part of the commitment (which binds
  /// id, nonce and key only), so editing it trips the window check rather than
  /// the commitment check.
  final String? windowNonce;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'hello',
        'protocolVersion': SyncWireMessage.protocolVersion,
        'deviceId': deviceId,
        'label': label,
        'nonce': nonceBase64,
        'publicKey': publicKeyBase64,
        'appVersion': appVersion,
        'buildNumber': buildNumber,
        'windowNonce': windowNonce,
      };
}

/// "Here is a hash of the hello I am about to send."
///
/// **This frame is why the six-digit code means anything.**
///
/// Without it, each side's hello — device id, nonce, ephemeral key, all of it
/// attacker-editable — lands in the open *before* either phone has committed to
/// its own contribution. An on-path attacker that relays A's hello, then chooses
/// **its own** id, nonce and key until the code it computes for B equals the code A
/// is already showing, makes both phones display the same six digits. That is not a
/// guess at 1 in 1 000 000 per session; it is 1 000 000 hashes, on a laptop sitting
/// on the same Wi-Fi, against a value the attacker is free to choose. The parents
/// see a match, tap confirm, and the pairing key they just "verified" belongs to the
/// attacker.
///
/// Commit-then-reveal closes it: `SHA-256` over the hello's own fields goes out
/// first, so both sides' contributions are fixed before either side knows the
/// other's. The attacker then has to find a hello hashing to a commitment it already
/// published — a second pre-image of SHA-256 — before it knows which code the
/// parents will compare. The consent screen's promise becomes true.
class CommitMessage extends SyncWireMessage {
  const CommitMessage({required this.commitmentBase64});

  /// `SHA-256` of the hello this sender is about to reveal. See
  /// The crypto file names the exact bytes, which are as load-bearing as the hash.
  final String commitmentBase64;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'commit',
        'commitment': commitmentBase64,
      };
}

/// "I hold the key your material implies."
class ConfirmMessage extends SyncWireMessage {
  const ConfirmMessage({required this.macBase64});

  final String macBase64;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'confirm',
        'mac': macBase64,
      };
}

/// Post-confirmation identity exchange (the label the parent chose).
class MetaMessage extends SyncWireMessage {
  const MetaMessage({required this.deviceId, required this.label});

  final String deviceId;
  final String label;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'meta',
        'deviceId': deviceId,
        'label': label,
      };
}

/// Why a peer closed the door.
enum RejectionCode {
  /// The listening side is not in pairing mode, and this device is not paired
  /// with it.
  notPairing,

  /// The peer has no pairing record for the identity this side claimed.
  unknownDevice,

  /// The protocol, format or version did not match.
  versionMismatch,

  /// The parent declined the pairing code on that side.
  codeDeclined,

  /// Too many attempts.
  rateLimited,

  /// The hello was not a hello this version can use: an identity that is not a
  /// device id, a commitment that does not match what was committed to.
  malformedHello,

  /// Anything else the peer would rather not itemise.
  unspecified;

  static RejectionCode fromWire(String value) =>
      RejectionCode.values.firstWhere(
        (code) => code.wireName == value,
        orElse: () => RejectionCode.unspecified,
      );

  String get wireName => name;
}

/// A peer's stated refusal. Distinct from a transport failure: the parent gets a
/// different sentence for "your other phone is not in pairing mode" than for
/// "the network dropped".
class RejectionMessage extends SyncWireMessage {
  const RejectionMessage({required this.reason});

  final RejectionCode reason;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'reject',
        'reason': reason.wireName,
      };
}

/// "A document of this size is coming." Lets the receiver know the transfer
/// started, and gives it a second, independent size check before the payload.
class SyncOfferMessage extends SyncWireMessage {
  const SyncOfferMessage({
    required this.documentBytes,
    required this.digestBase64,
  });

  final int documentBytes;

  /// SHA-256 of the plaintext document.
  ///
  /// Redundant with the AEAD tag on purpose: the envelope already proves
  /// integrity, so this digest exists only to answer "did the same document
  /// arrive twice in a row" — which is the one honest way to tell a parent
  /// "nothing new to sync" instead of reporting a silent zero-row merge.
  final String digestBase64;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'syncOffer',
        'documentBytes': documentBytes,
        'sha256': digestBase64,
      };
}

/// The wrapped document itself, as a `SyncEnvelope` JSON string.
class SyncDocumentMessage extends SyncWireMessage {
  const SyncDocumentMessage({required this.envelopeJson});

  final String envelopeJson;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'syncDocument',
        'envelope': envelopeJson,
      };
}

/// "I have what I am going to send you, and I am done sending."
class DoneMessage extends SyncWireMessage {
  const DoneMessage();

  @override
  Map<String, Object?> toJson() => <String, Object?>{'type': 'done'};
}
