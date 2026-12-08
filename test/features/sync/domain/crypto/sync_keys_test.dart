import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/crypto/ephemeral_agreement.dart';
import 'package:mamadera/features/sync/domain/crypto/sync_keys.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';

void main() {
  group('ephemeral ECDH over P-256', () {
    test('two devices agree on the secret', () {
      final a = generateEphemeralKeyPair();
      final b = generateEphemeralKeyPair();

      final fromA = ephemeralSharedSecret(mine: a, peerPublicKey: b.publicKey);
      final fromB = ephemeralSharedSecret(mine: b, peerPublicKey: a.publicKey);

      expect(fromA, fromB);
      expect(fromA.length, 32);
    });

    test('the public key is an uncompressed P-256 point', () {
      final key = generateEphemeralKeyPair();

      expect(key.publicKey.length, ephemeralPublicKeyBytes);
      expect(key.publicKey.first, 0x04);
    });

    test('two generations are different keys (ephemeral means ephemeral)', () {
      expect(
        generateEphemeralKeyPair().publicKey,
        isNot(generateEphemeralKeyPair().publicKey),
      );
    });

    test('a wrong-length public key is refused, not padded', () {
      final mine = generateEphemeralKeyPair();

      expect(
        () => ephemeralSharedSecret(mine: mine, peerPublicKey: Uint8List(64)),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.malformedPublicKey,
          ),
        ),
      );
    });

    test('a point that is not on the curve is refused', () {
      // A real 65-byte uncompressed-shaped point with a garbage Y coordinate.
      // `decodePoint` accepts the *encoding*; the curve equation is the check
      // that must not, and the library does not make it.
      final mine = generateEphemeralKeyPair();
      final peer = generateEphemeralKeyPair().publicKey;
      final notOnCurve = Uint8List.fromList(peer)..[64] = peer[64] ^ 0x01;

      expect(
        () => ephemeralSharedSecret(mine: mine, peerPublicKey: notOnCurve),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.malformedPublicKey,
          ),
        ),
      );
    });

    test('a compressed point is refused rather than silently accepted', () {
      final mine = generateEphemeralKeyPair();
      final compressed = Uint8List(33)..[0] = 0x02;

      expect(
        () => ephemeralSharedSecret(mine: mine, peerPublicKey: compressed),
        throwsA(isA<SyncFailure>()),
      );
    });
  });

  group('SyncKeySet', () {
    test('both sides derive the same set, whichever side dialled', () {
      final a = generateEphemeralKeyPair();
      final b = generateEphemeralKeyPair();
      final nonceA = _fill(16, 0x11);
      final nonceB = _fill(16, 0x22);

      final secretA =
          ephemeralSharedSecret(mine: a, peerPublicKey: b.publicKey);
      final secretB =
          ephemeralSharedSecret(mine: b, peerPublicKey: a.publicKey);

      final keysA = SyncKeySet.derive(
        ikm: secretA,
        transcript: SessionTranscript(
          myDeviceId: 'device-a',
          myNonce: nonceA,
          myEphemeralPublicKey: a.publicKey,
          peerDeviceId: 'device-b',
          peerNonce: nonceB,
          peerEphemeralPublicKey: b.publicKey,
        ),
      );
      final keysB = SyncKeySet.derive(
        ikm: secretB,
        transcript: SessionTranscript(
          myDeviceId: 'device-b',
          myNonce: nonceB,
          myEphemeralPublicKey: b.publicKey,
          peerDeviceId: 'device-a',
          peerNonce: nonceA,
          peerEphemeralPublicKey: a.publicKey,
        ),
      );

      // What one side sends as, the other side opens as.
      expect(keysA.recordOut.key, keysB.recordIn.key);
      expect(keysA.recordOut.noncePrefix, keysB.recordIn.noncePrefix);
      expect(keysA.recordIn.key, keysB.recordOut.key);
      expect(keysA.documentOutKey, keysB.documentInKey);
      expect(keysA.pairingKey, keysB.pairingKey);
      expect(keysA.shortCode, keysB.shortCode);
      expect(keysA.confirmMac(), isNot(keysB.confirmMac()));
      expect(keysB.verifyPeerMac(keysA.confirmMac()), isTrue);
      expect(keysA.verifyPeerMac(keysB.confirmMac()), isTrue);
    });

    test('a relayed hello changes every key, including the code', () {
      // The same two ephemeral key pairs, the same secret — only the peer nonce
      // differs, which is exactly what a relay editing a hello achieves.
      final mine = generateEphemeralKeyPair();
      final theirs = generateEphemeralKeyPair();
      final honest = _keysBetween(mine, theirs, 'a', 'b');
      final tampered = _keysBetween(
        mine,
        theirs,
        'a',
        'b',
        peerNonceSeed: 0x99,
      );

      expect(honest.shortCode, isNot(tampered.shortCode));
      expect(honest.pairingKey, isNot(tampered.pairingKey));
      expect(honest.recordOut.key, isNot(tampered.recordOut.key));
    });

    test('a different pairing key means a different session key', () {
      // The sync flow: ikm = ecdh || stored key. Two devices that do not share
      // the pairing key cannot agree on anything, which is the whole
      // authentication of a later session.
      final a = generateEphemeralKeyPair();
      final b = generateEphemeralKeyPair();
      final secret = ephemeralSharedSecret(mine: a, peerPublicKey: b.publicKey);
      final transcript = SessionTranscript(
        myDeviceId: 'a',
        myNonce: _fill(16, 1),
        myEphemeralPublicKey: a.publicKey,
        peerDeviceId: 'b',
        peerNonce: _fill(16, 2),
        peerEphemeralPublicKey: b.publicKey,
      );

      final withKey = SyncKeySet.derive(
        ikm: Uint8List.fromList(<int>[...secret, ..._fill(32, 0xaa)]),
        transcript: transcript,
      );
      final withoutKey = SyncKeySet.derive(ikm: secret, transcript: transcript);

      expect(withKey.confirmMac(), isNot(withoutKey.confirmMac()));
      expect(withoutKey.verifyPeerMac(withKey.confirmMac()), isFalse);
    });

    test('the short code is six digits', () {
      expect(
        _keysBetween(
          generateEphemeralKeyPair(),
          generateEphemeralKeyPair(),
          'a',
          'b',
        ).shortCode,
        matches(RegExp(r'^\d{6}$')),
      );
    });

    test('destroy zeroes the stored pairing key', () {
      final keys = _keysBetween(
        generateEphemeralKeyPair(),
        generateEphemeralKeyPair(),
        'a',
        'b',
      );
      expect(keys.pairingKey.any((byte) => byte != 0), isTrue);

      keys.destroy();

      expect(keys.pairingKey.every((byte) => byte == 0), isTrue);
    });
  });

  group('constantTimeEquals', () {
    test('equal, unequal and different-length', () {
      expect(constantTimeEquals(<int>[1, 2, 3], <int>[1, 2, 3]), isTrue);
      expect(constantTimeEquals(<int>[1, 2, 3], <int>[1, 2, 4]), isFalse);
      expect(constantTimeEquals(<int>[1, 2, 3], <int>[1, 2]), isFalse);
    });
  });
}

SyncKeySet _keysBetween(
  EphemeralKeyPair mine,
  EphemeralKeyPair theirs,
  String myId,
  String peerId, {
  int peerNonceSeed = 0x22,
}) {
  return SyncKeySet.derive(
    ikm: ephemeralSharedSecret(mine: mine, peerPublicKey: theirs.publicKey),
    transcript: SessionTranscript(
      myDeviceId: myId,
      myNonce: _fill(16, 0x11),
      myEphemeralPublicKey: mine.publicKey,
      peerDeviceId: peerId,
      peerNonce: _fill(16, peerNonceSeed),
      peerEphemeralPublicKey: theirs.publicKey,
    ),
  );
}

Uint8List _fill(int length, int value) =>
    Uint8List(length)..fillRange(0, length, value);
