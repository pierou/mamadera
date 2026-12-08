import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'hkdf.dart';

/// Everything two devices derive from one agreed ephemeral secret.
///
/// One derivation serves both flows, which is why the protocol has one handshake
/// instead of two:
///
/// * **pairing** — `ikm` is the ephemeral ECDH secret alone. Nothing had ever
///   been shared, so the human compares [shortCode] on both screens; the
///   [confirmMac] then proves the peer holds what that code was computed from.
/// * **a later sync** — `ikm` is the ephemeral ECDH secret **concatenated with
///   the stored pairing key**. No code is shown again (there is nothing new to
///   verify); the [confirmMac] is the whole authentication, and a device without
///   the stored key cannot compute it.
///
/// Every key below comes out of HKDF with a distinct label and with the
/// transcript as salt — so one changed byte anywhere in the handshake (a relayed
/// hello, a swapped key, a version neither side expected) changes every derived
/// value, and both phones land on "the codes do not match" instead of quietly
/// agreeing on something different.
class SyncKeySet {
  SyncKeySet._({
    required this.transcript,
    required this.myDeviceId,
    required this.peerDeviceId,
    required this.pairingKey,
    required this.confirmKey,
    required this.shortCode,
    required Uint8List recordOutKey,
    required Uint8List recordOutNoncePrefix,
    required Uint8List recordInKey,
    required Uint8List recordInNoncePrefix,
    required Uint8List documentOut,
    required Uint8List documentIn,
  })  : _recordOutKey = recordOutKey,
        _recordOutNoncePrefix = recordOutNoncePrefix,
        _recordInKey = recordInKey,
        _recordInNoncePrefix = recordInNoncePrefix,
        _documentOutKey = documentOut,
        _documentInKey = documentIn;

  /// Derives the whole set from the agreed secret and the handshake transcript.
  factory SyncKeySet.derive({
    required Uint8List ikm,
    required SessionTranscript transcript,
  }) {
    final salt = transcript.hash;
    final myId = transcript.myDeviceId;
    final peerId = transcript.peerDeviceId;

    final confirmKey = hkdfDeriveLabel(
      ikm: ikm,
      salt: salt,
      label: '$_labelPrefix|confirm',
    );
    final records = _directional(
      ikm: ikm,
      salt: salt,
      label: 'record',
      myDeviceId: myId,
      peerDeviceId: peerId,
    );
    final nonces = _directional(
      ikm: ikm,
      salt: salt,
      label: 'record-nonce',
      myDeviceId: myId,
      peerDeviceId: peerId,
      length: 4,
    );
    final documents = _directional(
      ikm: ikm,
      salt: salt,
      label: 'document',
      myDeviceId: myId,
      peerDeviceId: peerId,
    );

    return SyncKeySet._(
      transcript: transcript,
      myDeviceId: myId,
      peerDeviceId: peerId,
      pairingKey: hkdfDeriveLabel(
        ikm: ikm,
        salt: salt,
        label: '$_labelPrefix|pairing',
      ),
      confirmKey: confirmKey,
      shortCode: _shortCode(hmacSha256Text(confirmKey, '$_labelPrefix|sas')),
      recordOutKey: records.out,
      recordOutNoncePrefix: nonces.out,
      recordInKey: records.inbound,
      recordInNoncePrefix: nonces.inbound,
      documentOut: documents.out,
      documentIn: documents.inbound,
    );
  }

  static const String _labelPrefix = 'mamadera-sync-v1';

  /// The handshake this set is bound to.
  final SessionTranscript transcript;

  /// The two identities bound into [confirmMac].
  final String myDeviceId;
  final String peerDeviceId;

  /// The key a **pairing** stores and every later session authenticates with.
  ///
  /// Stored only when the session was a pairing; a sync session derives it,
  /// uses it for nothing, and drops it with the rest — the ephemeral half makes
  /// it single-use.
  final Uint8List pairingKey;

  /// Key the short code and the [confirmMac] come from. Never stored, never
  /// sent.
  final Uint8List confirmKey;

  /// Six digits derived from the agreed material, shown on **both** screens.
  ///
  /// It verifies; it does not protect. The ceremony's security rests on the
  /// parent comparing the two numbers, which is why the consent screen says so
  /// in one sentence (D-B3).
  final String shortCode;

  final Uint8List _recordOutKey;
  final Uint8List _recordOutNoncePrefix;
  final Uint8List _recordInKey;
  final Uint8List _recordInNoncePrefix;
  final Uint8List _documentOutKey;
  final Uint8List _documentInKey;

  /// Key and nonce prefix for the frames this device sends.
  ({Uint8List key, Uint8List noncePrefix}) get recordOut =>
      (key: _recordOutKey, noncePrefix: _recordOutNoncePrefix);

  /// Key and nonce prefix for the frames this device receives.
  ({Uint8List key, Uint8List noncePrefix}) get recordIn =>
      (key: _recordInKey, noncePrefix: _recordInNoncePrefix);

  /// Key a document envelope is sealed with, this direction only.
  Uint8List get documentOutKey => _documentOutKey;

  /// Key a peer's document envelope must open with, this direction only.
  Uint8List get documentInKey => _documentInKey;

  /// Proof that this device holds the agreed material *and* is the device its
  /// own hello claimed.
  ///
  /// Sent in the clear on purpose: the MAC is the authentication, and a wrong
  /// key yields a wrong MAC rather than a leak.
  Uint8List confirmMac() =>
      hmacSha256Text(confirmKey, '$_labelPrefix|confirm|$peerDeviceId');

  /// Verifies the peer's proof. Constant-time, because this is a forge-or-not
  /// check on bytes an attacker chose.
  bool verifyPeerMac(Uint8List mac) => constantTimeEquals(
        hmacSha256Text(confirmKey, '$_labelPrefix|confirm|$myDeviceId'),
        mac,
      );

  /// Zeroes the key material this object holds.
  ///
  /// Best effort, and honest about being best effort: Dart's collector may have
  /// copied a buffer elsewhere, which is why the plaintext document's lifetime is
  /// kept short in the session as well rather than trusted to this call.
  void destroy() {
    for (final buffer in <Uint8List>[
      pairingKey,
      confirmKey,
      _recordOutKey,
      _recordInKey,
      _documentOutKey,
      _documentInKey,
    ]) {
      buffer.fillRange(0, buffer.length, 0);
    }
  }

  /// Both directions of one label in one pass: `out` is what this device uses
  /// when sending, `inbound` is the same label as the *peer* computes it when
  /// sending to us. Both sides can compute both, which is what makes the
  /// protocol symmetric.
  static ({Uint8List out, Uint8List inbound}) _directional({
    required Uint8List ikm,
    required Uint8List salt,
    required String label,
    required String myDeviceId,
    required String peerDeviceId,
    int length = hkdfHashLength,
  }) =>
      (
        out: hkdfDeriveLabel(
          ikm: ikm,
          salt: salt,
          label: '$_labelPrefix|$label|$myDeviceId>$peerDeviceId',
          length: length,
        ),
        inbound: hkdfDeriveLabel(
          ikm: ikm,
          salt: salt,
          label: '$_labelPrefix|$label|$peerDeviceId>$myDeviceId',
          length: length,
        ),
      );

  /// 1 000 000 possible codes (~19.93 bits), from the agreed material.
  ///
  /// RFC 6238's dynamic truncation reduced into the six-digit space. The code is
  /// a *verifier*, and its security is the commitment, not the space: each side
  /// publishes `SHA-256` of its hello **before** the hello travels (see
  /// `helloCommitment`), so an on-path attacker cannot choose material until
  /// after the code is frozen — finding a matching hello means finding a second
  /// pre-image of SHA-256, not grinding 10^6 candidates. That is the whole of
  /// D-B3's security argument, and the reason the UI asks for a comparison
  /// instead of a typing.
  static String _shortCode(Uint8List mac) {
    final offset = mac[mac.length - 1] & 0x03;
    final word = ((mac[offset] & 0x7f) << 24) |
        ((mac[offset + 1] & 0xff) << 16) |
        ((mac[offset + 2] & 0xff) << 8) |
        (mac[offset + 3] & 0xff);
    return (word % 1000000).toString().padLeft(6, '0');
  }
}

/// The bytes both sides hash into the transcript.
///
/// Canonical form: each device contributes `id|nonce|ephemeralKey`, the two
/// groups are sorted, and the protocol label prefixes them. Sorting instead of
/// "whoever dialled first" means a device never has to remember its role —
/// advertiser versus connector does not enter the key material at all, so the
/// same pairing derives the same keys whichever side phones home.
/// SHA-256 of a hello, sent **before** the hello itself.
///
/// This is what makes the short code a verification instead of a checksum. The
/// transcript is built from fields the peer chose — device id, nonce, ephemeral key —
/// and a code computed from material an on-path attacker may still pick after seeing
/// ours is a code the attacker can search for. Hashing and publishing our own hello
/// first fixes both sides' contributions before either is revealed, so finding a
/// hello that matches a published commitment means finding a second pre-image of
/// SHA-256.
///
/// The exact string is a protocol constant: changing it breaks every pairing, and
/// both sides must build it from the same fields in the same order. Base64 is part of
/// that contract, because the hello carries its nonce and key base64-encoded.
Uint8List helloCommitment({
  required String deviceId,
  required Uint8List nonce,
  required Uint8List publicKey,
}) =>
    Uint8List.fromList(
      sha256
          .convert(
            utf8.encode(
              'mamadera-sync-commit-v1|$deviceId|'
              '${base64Encode(nonce)}|${base64Encode(publicKey)}',
            ),
          )
          .bytes,
    );

class SessionTranscript {
  const SessionTranscript({
    required this.myDeviceId,
    required this.myNonce,
    required this.myEphemeralPublicKey,
    required this.peerDeviceId,
    required this.peerNonce,
    required this.peerEphemeralPublicKey,
  });

  final String myDeviceId;
  final Uint8List myNonce;
  final Uint8List myEphemeralPublicKey;
  final String peerDeviceId;
  final Uint8List peerNonce;
  final Uint8List peerEphemeralPublicKey;

  /// SHA-256 of the canonical transcript: the HKDF salt of every derived key.
  ///
  /// The two groups are **sorted**, which is what makes the hash the same on
  /// both phones whichever side dialled. Without the sort this getter is a
  /// role-dependent digest, the two devices derive different keys, and the
  /// pairing fails at the confirmation MAC with a message about the code not
  /// matching — which is `sync_keys_test.dart`'s "whichever side dialled" case.
  Uint8List get hash {
    final groups = <String>[
      _group(myDeviceId, myNonce, myEphemeralPublicKey),
      _group(peerDeviceId, peerNonce, peerEphemeralPublicKey),
    ]..sort();

    return Uint8List.fromList(
      sha256
          .convert(
            utf8.encode('mamadera-sync-transcript-v1\n${groups.join('\n')}'),
          )
          .bytes,
    );
  }

  static String _group(String id, Uint8List nonce, Uint8List ephemeral) =>
      '$id|${base64Encode(nonce)}|${base64Encode(ephemeral)}';
}

/// Constant-time byte comparison.
///
/// Next to the transcript because both exist for one reason: a comparison an
/// attacker can time is a comparison an attacker can search.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}
