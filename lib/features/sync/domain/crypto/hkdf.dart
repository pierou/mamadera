/// HKDF-SHA256, RFC 5869 §2.2, over the `crypto` package's HMAC.
///
/// Written out here rather than pulled from a key-derivation helper because the
/// whole sync design hangs on one property: **every derived key is bound to a
/// label**. The `info` parameter is that label, and every call site in this
/// feature passes a distinct one, so a key can never be used where another key
/// was meant (`hkdf_test.dart`'s `key confusion` case says so in a name).
///
/// The implementation is the RFC's four lines — extract, then expand with the
/// `T(0) = ""`, `T(i) = HMAC(PRK, T(i-1) || info || i)` recurrence — pinned to
/// the RFC's own vectors (A.1) and cross-checked against `pointycastle`'s
/// `HKDFKeyDerivator` on the same inputs.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// SHA-256 output size, i.e. the RFC's `HashLen`.
const int hkdfHashLength = 32;

/// RFC 5869 §2.2: `L <= 255 * HashLen`.
const int hkdfMaxOutputLength = 255 * hkdfHashLength;

/// Extract-and-expand.
///
/// [salt] is the per-context binding value (the handshake transcript, here); an
/// empty one is the RFC's zero-filled salt — legal, and never used by this
/// feature, which always passes a real one.
/// [info] is the label; it must be distinct per purpose.
Uint8List hkdfDerive({
  required Uint8List ikm,
  required List<int> salt,
  required List<int> info,
  int length = hkdfHashLength,
}) {
  if (length <= 0 || length > hkdfMaxOutputLength) {
    throw ArgumentError.value(
      length,
      'length',
      'HKDF output must be between 1 and $hkdfMaxOutputLength bytes',
    );
  }
  if (ikm.isEmpty) {
    throw ArgumentError.value(ikm, 'ikm', 'HKDF input key material is empty');
  }

  final saltBytes = Uint8List.fromList(salt);
  final infoBytes = Uint8List.fromList(info);
  final prk = _hmac(
    saltBytes.isEmpty ? Uint8List(hkdfHashLength) : saltBytes,
    ikm,
  );

  final output = BytesBuilder(copy: false);
  var block = Uint8List(0);
  for (var counter = 1; output.length < length; counter++) {
    final input = BytesBuilder(copy: false)
      ..add(block)
      ..add(infoBytes)
      ..addByte(counter);
    block = _hmac(prk, input.toBytes());
    output.add(block);
  }

  return Uint8List.sublistView(output.toBytes(), 0, length);
}

/// [hkdfDerive] with a text label — which is what every key in this feature uses.
///
/// Split from the primitive so the RFC vectors can be tested against raw bytes
/// while the protocol gets an API that cannot be handed a mis-encoded label.
Uint8List hkdfDeriveLabel({
  required Uint8List ikm,
  required List<int> salt,
  required String label,
  int length = hkdfHashLength,
}) =>
    hkdfDerive(
      ikm: ikm,
      salt: salt,
      info: utf8.encode(label),
      length: length,
    );

/// HMAC-SHA256 over text: the short authentication code and the confirmation
/// proof both hash a label, and this keeps the encoding in one place.
Uint8List hmacSha256Text(Uint8List key, String text) =>
    _hmac(key, Uint8List.fromList(utf8.encode(text)));

/// HMAC-SHA256 over bytes.
Uint8List hmacSha256(Uint8List key, List<int> data) =>
    _hmac(key, Uint8List.fromList(data));

Uint8List _hmac(Uint8List key, Uint8List data) =>
    Uint8List.fromList(Hmac(sha256, key).convert(data).bytes);
