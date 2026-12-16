/// The scan source's failure mapping (QR pairing plan review): the camera seam
/// must never dead-sheet the scan button. A permission refusal is a denial;
/// everything else a captured frame can do — an unreadable file (IO family),
/// bytes `dart:ui` cannot decode as an image — is a cancel, so the panel stays
/// on the scan button and the parent can simply retry.
///
/// The camera is mocked at its method channel (`plugins.flutter.io/image_picker`,
/// the one `image_picker`'s default platform implementation speaks): the seam
/// returns a path or throws, exactly like the platform code would.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/presentation/qr_scan_source.dart';

/// The channel `MethodChannelImagePicker` speaks — the same one the app's real
/// camera call travels on, so the mock sits where the platform code would.
const MethodChannel _imagePickerChannel =
    MethodChannel('plugins.flutter.io/image_picker');

void main() {
  // Plain `test()` bodies still need the binding: the messenger mock and
  // `dart:ui`'s codec both live behind it.
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_imagePickerChannel, null);
  });

  test('a frame dart:ui cannot decode is a cancel, not a dead sheet', () async {
    final dir = await Directory.systemTemp.createTemp('qr_scan_source_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/bad_frame.bin');
    // Not an image at all: the decoder gets garbage bytes, whatever the engine
    // does with them, and the scan button must survive it.
    await file.writeAsBytes(Uint8List.fromList(List<int>.filled(64, 7)));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_imagePickerChannel, (MethodCall call) async {
      return file.path;
    });

    final result = await scanPairingQr();

    expect(result, isA<CameraScanCancelled>());
  });

  test('a frame that cannot be read is a cancel, not a crash', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_imagePickerChannel, (MethodCall call) async {
      return '/nonexistent/frame.bin';
    });

    final result = await scanPairingQr();

    expect(result, isA<CameraScanCancelled>());
  });

  test('a platform exception is still a camera denial', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_imagePickerChannel,
            (MethodCall call) async {
      throw PlatformException(code: 'camera', message: 'refused');
    });

    final result = await scanPairingQr();

    expect(result, isA<CameraScanDenied>());
  });

  test('backing out of the camera is a cancel', () async {
    // The platform returns null when the user backs out: no frame at all.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_imagePickerChannel, (MethodCall call) async {
      return null;
    });

    final result = await scanPairingQr();

    expect(result, isA<CameraScanCancelled>());
  });
}