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
      'hello' => HelloMessage(
          peerProtocolVersion: _int(json['protocolVersion'], failure),
          deviceId: _string(json['deviceId'], failure),
          label: _string(json['label'], failure),
          nonceBase64: _string(json['nonce'], failure),
          publicKeyBase64: _string(json['publicKey'], failure),
        ),
      'confirm' => ConfirmMessage(
          macBase64: _string(json['mac'], failure),
        ),
      'meta' => MetaMessage(
          deviceId: _string(json['deviceId'], failure),
          label: _string(json['label'], failure),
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

  static String _string(Object? value, SyncFailureReason reason) {
    if (value is! String) throw SyncFailure(reason, detail: 'string field');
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

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'hello',
        'protocolVersion': SyncWireMessage.protocolVersion,
        'deviceId': deviceId,
        'label': label,
        'nonce': nonceBase64,
        'publicKey': publicKeyBase64,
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

  /// Anything else the peer would rather not itemise.
  unspecified;

  static RejectionCode fromWire(String value) => RejectionCode.values.firstWhere(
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
