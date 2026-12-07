/// Ephemeral ECDH over P-256 — the one asymmetric operation of the sync design.
///
/// Why ECDH at all, when the pairing ends in a symmetric key (D-B1): a symmetric
/// key that has to *become* shared across a network an attacker can watch needs
/// something to be verified against, and a 6-digit code cannot authenticate a key
/// on its own — an on-path attacker relays the commitments, learns the code when
/// the parent types it, and recomputes. With an ephemeral exchange the 6-digit
/// code becomes a Short Authentication String *derived from the agreed material*,
/// which nobody on the path can make match on both phones without being seen.
/// That is what makes D-B3 worth shipping.
///
/// Ephemeral means **per session, never stored**. A later sync folds the
/// ephemeral secret together with the stored pairing key, so stealing the pairing
/// key afterwards does not decrypt a recorded *sync* session.
///
/// The pairing session is the exception, and the exception is asymmetric in a way
/// worth stating exactly (D-B9 in `docs/PLAN-sync-phase-b.md`): a recorded
/// **pairing** session, plus *either* party's ephemeral scalar, mints the
/// long-term pairing key, because the pairing key is derived from material the
/// pairing session itself exchanged. Neither half alone is enough. So the claim
/// this file makes is: recorded sync sessions survive the loss of the pairing
/// key; a recorded pairing session survives the loss of *one* ephemeral scalar,
/// not of both.
///
/// `pointycastle` carries no Curve25519, so the curve is P-256 (`secp256r1`,
/// a.k.a. `prime256v1`) — already in the dependency tree through `encrypt`, which
/// is how this feature ships with no new third-party code at all.
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../model/sync_failure.dart';

/// The single curve of the protocol, named through its own class rather than
/// through the algorithm registry: a curve that silently resolves to whatever
/// the registry happens to have registered today is not a curve choice.
///
/// In this library's naming, `ECCurve_secp256r1` *is* the domain parameters
/// object (curve, base point, order), so it is held as `ECDomainParameters` and
/// the curve itself is reached through `.curve`.
final ECDomainParameters _domain = ECCurve_secp256r1();

ECCurve get _curve => _domain.curve;

/// Uncompressed point length for P-256: `0x04 || X || Y`.
const int ephemeralPublicKeyBytes = 65;

/// Generates a fresh P-256 key pair for one session.
EphemeralKeyPair generateEphemeralKeyPair() {
  final random = FortunaRandom()..seed(KeyParameter(_entropy(32)));
  final generator = ECKeyGenerator()
    ..init(ParametersWithRandom(ECKeyGeneratorParameters(_domain), random));
  final pair = generator.generateKeyPair();
  return EphemeralKeyPair._(
    pair.privateKey as ECPrivateKey,
    pair.publicKey as ECPublicKey,
  );
}

/// The peer's shared secret: `ECDH(mine, peer)`, as 32 big-endian bytes.
///
/// The peer point is **validated before use**, which the library does not do for
/// you: `ECCurve_base.decodePoint` checks the encoding length and nothing else.
/// P-256 has cofactor 1, so there are no small-order points to fall into, but a
/// point on a *different* curve over the same field is the classic scalar-leak
/// invitation. The ephemeral scalar being single-use is a reason to be relaxed,
/// not a reason to skip the check.
Uint8List ephemeralSharedSecret({
  required EphemeralKeyPair mine,
  required Uint8List peerPublicKey,
}) {
  if (peerPublicKey.length != ephemeralPublicKeyBytes ||
      peerPublicKey[0] != 0x04) {
    throw const SyncFailure(
      SyncFailureReason.malformedPublicKey,
      detail: 'uncompressed P-256 point expected',
    );
  }

  final ECPoint? point;
  try {
    point = _curve.decodePoint(peerPublicKey);
  } on Object catch (error) {
    throw SyncFailure(
      SyncFailureReason.malformedPublicKey,
      detail: error.runtimeType.toString(),
    );
  }

  if (point == null || point.isInfinity || !_isOnCurve(point)) {
    throw const SyncFailure(
      SyncFailureReason.malformedPublicKey,
      detail: 'point not on curve',
    );
  }

  final agreement = ECDHBasicAgreement()..init(mine.privateKey);
  final x = agreement.calculateAgreement(ECPublicKey(point, _domain));
  return _bigIntTo32Bytes(x);
}

/// `y² ≡ x³ + a·x + b (mod q)` — the check `decodePoint` does not make.
///
/// Written with the curve's own field elements rather than with BigInts, so the
/// reduction modulo q is the library's and not a prime I copied into this file.
bool _isOnCurve(ECPoint point) {
  final x = point.x;
  final y = point.y;
  final a = point.curve.a;
  final b = point.curve.b;
  if (x == null || y == null || a == null || b == null) return false;

  final left = y * y;
  final right = (x * x + a) * x + b;

  final leftValue = left.toBigInteger();
  return leftValue != null && leftValue == right.toBigInteger();
}

Uint8List _entropy(int bytes) {
  final source = Random.secure();
  return Uint8List.fromList(
    [for (var i = 0; i < bytes; i++) source.nextInt(256)],
  );
}

/// Fixed-width big-endian, because a shared secret is a 32-byte string and not a
/// number: a leading zero byte must not shorten every key derived from it.
Uint8List _bigIntTo32Bytes(BigInt value) {
  final out = Uint8List(32);
  var word = value;
  final mask = BigInt.from(255);
  for (var i = 31; i >= 0; i--) {
    out[i] = (word & mask).toInt();
    word = word >> 8;
  }
  return out;
}

/// One session's ephemeral P-256 key pair. Never persisted, never logged.
class EphemeralKeyPair {
  EphemeralKeyPair._(this._privateKey, this._publicKey);

  /// Nullable so [destroy] can drop the reference: `BigInt` has no zeroing
  /// operation in Dart, so "erase the scalar" is not on offer — the honest
  /// claim is that the session stops being able to reach it, exactly as
  /// `SyncKeySet.destroy` is honest about what it zeroes and what it leaves to
  /// the collector.
  ECPrivateKey? _privateKey;
  final ECPublicKey _publicKey;

  /// The wire form: uncompressed point, 65 bytes.
  Uint8List get publicKey => _publicKey.Q!.getEncoded(false);

  /// Best-effort end-of-session cleanup: drops the reference to the scalar.
  /// Calling it twice is a no-op; using the pair afterwards throws, because a
  /// silently-null private key would make ECDH produce a *wrong* secret rather
  /// than fail.
  void destroy() {
    _privateKey = null;
  }

  ECPrivateKey get privateKey {
    final key = _privateKey;
    if (key == null) {
      throw const SyncFailure(
        SyncFailureReason.transportFailed,
        detail: 'ephemeral key destroyed',
      );
    }
    return key;
  }
}
