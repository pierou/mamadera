/// The pairing joiner's camera capture and QR decode (QR pairing plan D-6/D-7).
///
/// One tap = one frame: `image_picker` opens the system camera, the frame comes
/// back as encoded image bytes, `dart:ui` hands them over as raw pixels, and
/// zxing2 — a pure-Dart port of ZXing, BSD-3 — decodes the QR. Nothing is
/// saved and nothing is sent: the decoded string goes straight to
/// `parseQrPayload` in the scan panel, and the camera is the system's one-shot
/// capture activity, closed the moment the frame is returned.
///
/// The camera is unreachable while the feature is off: the scan entry point
/// only exists on the enabled sync screen, and the repository guard covers the
/// dial this flow can start.
///
/// See also:
///   * `docs/PLAN-sync-qr-pairing.md` D-6 (never dial straight from a scan)
///     and D-7 (the scanner decision: image_picker + zxing2 + qr_flutter, all
///     free, no ML Kit).
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zxing2/qrcode.dart';

/// What one camera attempt produced, as the scan panel reacts to it.
sealed class CameraScanResult {
  const CameraScanResult();
}

/// A frame was captured and a QR was read from it.
class CameraScanPayload extends CameraScanResult {
  const CameraScanPayload({required this.payload});

  /// The decoded QR string, exactly as the code carries it.
  final String payload;
}

/// The user backed out of the camera, or the frame held no readable code.
class CameraScanCancelled extends CameraScanResult {
  const CameraScanCancelled();
}

/// The camera could not be opened — permission refused or no camera available.
class CameraScanDenied extends CameraScanResult {
  const CameraScanDenied();
}

/// The real camera seam: one system-camera capture, decoded, closed.
///
/// `pickImage` is a one-shot capture — the camera activity ends when the frame
/// is returned, so there is no camera left open after the decode. A permission
/// refusal surfaces as a [PlatformException] and becomes [CameraScanDenied].
///
/// Everything else that can go wrong with a captured frame — `XFile.readAsBytes()`
/// on a file that vanished (the IO family), `ui.instantiateImageCodec` on a bad
/// frame (a StateError) — is a bad capture, not a camera problem: it becomes
/// [CameraScanCancelled], so the panel stays on the scan button and the parent
/// can simply retry. A bad frame must never dead-sheet the scan button.
Future<CameraScanResult> scanPairingQr() async {
  try {
    final file = await ImagePicker().pickImage(source: ImageSource.camera);
    if (file == null) return const CameraScanCancelled();
    final payload = await decodeQrFrameBytes(await file.readAsBytes());
    return payload == null
        ? const CameraScanCancelled()
        : CameraScanPayload(payload: payload);
  } on PlatformException {
    return const CameraScanDenied();
  } on Object {
    return const CameraScanCancelled();
  }
}

/// Decodes one captured frame's encoded bytes (whatever the camera returned)
/// into a QR payload string, or null when no code is readable.
Future<String?> decodeQrFrameBytes(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (data == null) return null;
  return decodeQrFramePixels(_toArgb(data), image.width, image.height);
}

/// The pure core: decodes a QR from raw ARGB pixels (0xAARRGGBB per pixel, the
/// order [RGBLuminanceSource] reads), or null when nothing readable is there.
/// No dart:ui, no file — the round-trip test rasterises a QR matrix and hands
/// it over directly.
String? decodeQrFramePixels(Int32List argbPixels, int width, int height) {
  try {
    final source = RGBLuminanceSource(width, height, argbPixels);
    final bitmap = BinaryBitmap(HybridBinarizer(source));
    return QRCodeReader().decode(bitmap).text;
  } on ReaderException {
    return null;
  }
}

/// Raw RGBA bytes (as `dart:ui` returns them) into the ARGB ints
/// [RGBLuminanceSource] expects. Alpha is opaque in a camera frame; the
/// decoder reads only the RGB channels anyway.
Int32List _toArgb(ByteData data) {
  final rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final argb = Int32List(rgba.length ~/ 4);
  for (var i = 0; i < argb.length; i++) {
    argb[i] = (rgba[i * 4 + 3] << 24) |
        (rgba[i * 4] << 16) |
        (rgba[i * 4 + 1] << 8) |
        rgba[i * 4 + 2];
  }
  return argb;
}

/// The camera-scan seam the scan panel calls: one tap, one frame, one result.
///
/// Overridden in tests so no test run ever opens a camera.
final cameraScanProvider = Provider<Future<CameraScanResult> Function()>((ref) {
  return scanPairingQr;
});
