/// The QR pairing round-trip (PLAN-sync-qr-pairing §5): the host encodes, the
/// joiner's decoder reads the code's matrix, and the parser hands back the
/// scanned endpoint. The matrix is the one qr_flutter renders — `QrCode` and
/// `QrImage` come from the `qr` package qr_flutter itself draws from — so a
/// round-trip through them is a round-trip through the rendered code.
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/qr_payload.dart';
import 'package:mamadera/features/sync/presentation/qr_scan_source.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Module scale in pixels and the quiet zone in modules, as a rendered code
/// carries them: big enough for the binarizer, white enough at the edges.
const int _moduleScale = 8;
const int _quietZoneModules = 4;

/// Fixture endpoint the round-trip must survive: an RFC1918 host, the stable
/// sync port, and a base64url window nonce under the parser's ceiling.
const String _host = '192.168.1.23';
const int _port = 42892;
const String _windowNonce = 'uB3Tq2aZ9dKxLmNs7vR1wYc4eFgH6iJ0';

void main() {
  group('QR pairing round-trip: host encode → joiner decode', () {
    test('encodeQrPayload writes the D-2 format exactly', () {
      final payload = encodeQrPayload(
        host: _host,
        port: _port,
        windowNonce: _windowNonce,
      );

      expect(payload, 'mamadera-sync://1/$_host/$_port?t=$_windowNonce');
    });

    test('the rendered matrix decodes back to the scanned endpoint', () {
      final payload = encodeQrPayload(
        host: _host,
        port: _port,
        windowNonce: _windowNonce,
      );

      final qrImage = QrImage(
        QrCode.fromData(
          data: payload,
          errorCorrectLevel: QrErrorCorrectLevel.L,
        ),
      );
      final side = _sideOf(qrImage);
      final decoded =
          decodeQrFramePixels(_rasterize(qrImage), side, side);
      expect(decoded, payload);

      final endpoint = parseQrPayload(decoded!);
      expect(endpoint.host, _host);
      expect(endpoint.port, _port);
      expect(endpoint.windowNonce, _windowNonce);
    });

    test('a frame with nothing readable decodes to null, not a throw', () {
      final side = 32;
      final blank = Int32List(side * side);
      for (var i = 0; i < blank.length; i++) {
        blank[i] = 0xFFFFFFFF;
      }

      expect(decodeQrFramePixels(blank, side, side), isNull);
    });
  });
}

/// The rasterised side in pixels: modules plus quiet zone, scaled.
int _sideOf(QrImage qrImage) =>
    (qrImage.moduleCount + _quietZoneModules * 2) * _moduleScale;

/// Rasterises the QR matrix the way a rendered code looks: dark modules black,
/// light ones white, a white quiet zone around, [_moduleScale] pixels per
/// module — in the ARGB order the zxing2 decoder reads.
Int32List _rasterize(QrImage qrImage) {
  final side = _sideOf(qrImage);
  final pixels = Int32List(side * side);
  for (var row = 0; row < side; row++) {
    for (var col = 0; col < side; col++) {
      final moduleRow = row ~/ _moduleScale - _quietZoneModules;
      final moduleCol = col ~/ _moduleScale - _quietZoneModules;
      final dark = moduleRow >= 0 &&
          moduleRow < qrImage.moduleCount &&
          moduleCol >= 0 &&
          moduleCol < qrImage.moduleCount &&
          qrImage.isDark(moduleRow, moduleCol);
      pixels[row * side + col] = dark ? 0xFF000000 : 0xFFFFFFFF;
    }
  }
  return pixels;
}