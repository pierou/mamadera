/// The stable-port bind and its ephemeral fallback (QR pairing plan D-8).
///
/// The fallback is exercised by occupying the stable port the way a collision
/// would: the listener must still come up, on a different port number, because
/// the QR carries the actually-bound port either way.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/data/transport/socket_transport.dart';
import 'package:mamadera/features/sync/domain/model/sync_limits.dart';

void main() {
  group('SocketSyncTransport.listen', () {
    test('binds the stable sync port', () async {
      final listener = await const SocketSyncTransport().listen();
      addTearDown(listener.close);
      expect(listener.port, SyncLimits.syncPort);
    });

    test('falls back to an ephemeral port when the stable port is taken',
        () async {
      final blocker = await ServerSocket.bind(
        InternetAddress.anyIPv4,
        SyncLimits.syncPort,
        shared: false,
      );
      addTearDown(blocker.close);

      final listener = await const SocketSyncTransport().listen();
      addTearDown(listener.close);
      expect(listener.port, isNot(SyncLimits.syncPort));
      expect(listener.port, greaterThan(0));
    });
  });
}
