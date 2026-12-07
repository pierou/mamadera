import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/crypto/hkdf.dart';
import 'package:pointycastle/export.dart' as pc;

void main() {
  group('hkdfDerive — RFC 5869 §A.1 vectors', () {
    test('test case 1', () {
      final out = hkdfDerive(
        ikm: _fill(22, 0x0b),
        salt: _hex('000102030405060708090a0b0c'),
        info: _hex('f0f1f2f3f4f5f6f7f8f9'),
        length: 42,
      );

      expect(
        _hexOf(out),
        '3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf'
        '34007208d5b887185865',
      );
    });

    test('test case 2 (longer inputs, 82-byte output)', () {
      final out = hkdfDerive(
        ikm: _range(0x00, 0x4f),
        salt: _range(0x60, 0xaf),
        info: _range(0xb0, 0xff),
        length: 82,
      );

      expect(
        _hexOf(out),
        'b11e398dc80327a1c8e7f78c596a49344f012eda2d4efad8a050cc4c19afa97c'
        '59045a99cac7827271cb41c65e590e09da3275600c2f09b8367793a9aca3db71'
        'cc30c58179ec3e87c14c01d5c1f3434f1d87',
      );
    });

    test('test case 3 (empty salt and info)', () {
      final out = hkdfDerive(
        ikm: _fill(22, 0x0b),
        salt: const <int>[],
        info: const <int>[],
        length: 42,
      );

      expect(
        _hexOf(out),
        '8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d'
        '9d201395faa4b61a96c8',
      );
    });
  });

  group('hkdfDerive', () {
    test('agrees with pointycastle on the same inputs', () {
      final ikm = _fill(40, 0x5a);
      final salt = _hex('0102030405060708090a0b0c0d0e0f10');
      const label = 'mamadera-sync-v1|record|a>b';

      expect(
        hkdfDeriveLabel(ikm: ikm, salt: salt, label: label),
        _pointycastleHkdf(ikm, salt, utf8.encode(label), 32),
      );
    });

    test('the label is load-bearing: same material, two labels, two keys', () {
      final ikm = _fill(32, 0x11);
      final salt = _hex('22' * 32);

      expect(
        hkdfDeriveLabel(ikm: ikm, salt: salt, label: 'mamadera-sync-v1|record'),
        isNot(
          hkdfDeriveLabel(
            ikm: ikm,
            salt: salt,
            label: 'mamadera-sync-v1|confirm',
          ),
        ),
      );
    });

    test('the salt binds: same material and label, different transcript', () {
      final ikm = _fill(32, 0x11);

      expect(
        hkdfDeriveLabel(ikm: ikm, salt: _hex('aa' * 32), label: 'label'),
        isNot(hkdfDeriveLabel(ikm: ikm, salt: _hex('bb' * 32), label: 'label')),
      );
    });

    test('refuses lengths and inputs the RFC does not define', () {
      expect(
        () => hkdfDerive(
          ikm: _fill(32, 1),
          salt: _hex('aa'),
          info: _hex('bb'),
          length: hkdfMaxOutputLength + 1,
        ),
        throwsArgumentError,
      );
      expect(
        () => hkdfDerive(
          ikm: Uint8List(0),
          salt: _hex('aa'),
          info: _hex('bb'),
        ),
        throwsArgumentError,
      );
    });
  });

  group('hmacSha256', () {
    test('RFC 4231 case 2', () {
      expect(
        _hexOf(
          hmacSha256(
            Uint8List.fromList(utf8.encode('Jefe')),
            utf8.encode('what do ya want for nothing?'),
          ),
        ),
        '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843',
      );
    });

    test('the text helper is the utf-8 form of the byte helper', () {
      final key = Uint8List.fromList(utf8.encode('Jefe'));
      expect(
        hmacSha256Text(key, 'what do ya want for nothing?'),
        hmacSha256(key, utf8.encode('what do ya want for nothing?')),
      );
    });
  });
}

Uint8List _fill(int length, int value) =>
    Uint8List(length)..fillRange(0, length, value);

/// The RFC's `0x00 … 0xff` style inputs, as an inclusive byte range.
Uint8List _range(int from, int to) =>
    Uint8List.fromList(<int>[for (var i = from; i <= to; i++) i]);

Uint8List _hex(String value) => Uint8List.fromList(<int>[
      for (var i = 0; i < value.length; i += 2)
        int.parse(value.substring(i, i + 2), radix: 16),
    ]);

String _hexOf(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

Uint8List _pointycastleHkdf(
  Uint8List ikm,
  List<int> salt,
  List<int> info,
  int length,
) {
  final derivator = pc.HKDFKeyDerivator(pc.SHA256Digest())
    ..init(
      pc.HkdfParameters(
        ikm,
        length,
        Uint8List.fromList(salt),
        Uint8List.fromList(info),
      ),
    );
  final out = Uint8List(length);
  derivator.deriveKey(null, 0, out, 0);
  return out;
}
