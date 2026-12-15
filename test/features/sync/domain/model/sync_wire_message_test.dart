/// The hello wire format, pinned at its version-attestation fields.
///
/// The hello validation relies on one contract: a peer that does not send
/// `appVersion`/`buildNumber` parses them as null, and a null `appVersion` is
/// refused. These tests pin "absent reads as null" and "present round-trips", so
/// the validation's strictness cannot silently become permissive.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_wire_message.dart';

const String _deviceId = '11111111-1111-4111-8111-111111111111';
final String _nonce = base64Encode(List<int>.filled(16, 1));
final String _publicKey = base64Encode(List<int>.filled(65, 7));

void main() {
  group('hello version attestation', () {
    test('a hello that attests round-trips through the wire', () {
      final hello = HelloMessage(
        peerProtocolVersion: SyncWireMessage.protocolVersion,
        deviceId: _deviceId,
        label: 'Host',
        nonceBase64: _nonce,
        publicKeyBase64: _publicKey,
        appVersion: '1.5.0',
        buildNumber: 18,
      );
      final decoded = SyncWireMessage.decode(hello.encode()) as HelloMessage;
      expect(decoded.appVersion, '1.5.0');
      expect(decoded.buildNumber, 18);
      expect(decoded.peerProtocolVersion, SyncWireMessage.protocolVersion);
      expect(decoded.deviceId, _deviceId);
    });

    test('a hello from an older build parses with null attestation', () {
      final legacy = <String, Object?>{
        'type': 'hello',
        'protocolVersion': SyncWireMessage.protocolVersion,
        'deviceId': _deviceId,
        'label': 'Host',
        'nonce': _nonce,
        'publicKey': _publicKey,
        // no appVersion, no buildNumber: an older build
      };
      final decoded =
          SyncWireMessage.decode(jsonEncode(legacy)) as HelloMessage;
      expect(decoded.appVersion, isNull);
      expect(decoded.buildNumber, isNull);
      expect(decoded.peerProtocolVersion, SyncWireMessage.protocolVersion);
    });

    test('a wrong-typed attestation reads as null, not a crash', () {
      final bad = <String, Object?>{
        'type': 'hello',
        'protocolVersion': SyncWireMessage.protocolVersion,
        'deviceId': _deviceId,
        'label': 'Host',
        'nonce': _nonce,
        'publicKey': _publicKey,
        'appVersion': 150, // not a string
        'buildNumber': '18', // not an int
      };
      final decoded = SyncWireMessage.decode(jsonEncode(bad)) as HelloMessage;
      expect(decoded.appVersion, isNull);
      expect(decoded.buildNumber, isNull);
    });
  });

  group('hello window nonce (QR pairing D-2)', () {
    test('a window nonce round-trips through the wire', () {
      final hello = HelloMessage(
        peerProtocolVersion: SyncWireMessage.protocolVersion,
        deviceId: _deviceId,
        label: 'Host',
        nonceBase64: _nonce,
        publicKeyBase64: _publicKey,
        appVersion: '1.5.0',
        buildNumber: 18,
        windowNonce: 'window-abc123',
      );
      final decoded = SyncWireMessage.decode(hello.encode()) as HelloMessage;
      expect(decoded.windowNonce, 'window-abc123');
    });

    test('a re-sync hello with no window nonce parses as null', () {
      // The pairing-mode gate must not break re-sync: a re-sync hello carries
      // no nonce, and absent must read as null rather than refusing the peer.
      final hello = HelloMessage(
        peerProtocolVersion: SyncWireMessage.protocolVersion,
        deviceId: _deviceId,
        label: 'Host',
        nonceBase64: _nonce,
        publicKeyBase64: _publicKey,
        appVersion: '1.5.0',
        buildNumber: 18,
      );
      final decoded = SyncWireMessage.decode(hello.encode()) as HelloMessage;
      expect(decoded.windowNonce, isNull);
    });

    test('an over-length window nonce is refused, not truncated', () {
      final bad = <String, Object?>{
        'type': 'hello',
        'protocolVersion': SyncWireMessage.protocolVersion,
        'deviceId': _deviceId,
        'label': 'Host',
        'nonce': _nonce,
        'publicKey': _publicKey,
        'windowNonce': 'x' * 65,
      };
      expect(
        () => SyncWireMessage.decode(jsonEncode(bad)),
        throwsA(isA<SyncFailure>().having((failure) => failure.reason, 'reason',
            SyncFailureReason.malformedMessage)),
      );
    });

    test('a wrong-typed window nonce reads as null, not a crash', () {
      final bad = <String, Object?>{
        'type': 'hello',
        'protocolVersion': SyncWireMessage.protocolVersion,
        'deviceId': _deviceId,
        'label': 'Host',
        'nonce': _nonce,
        'publicKey': _publicKey,
        'windowNonce': 123, // not a string
      };
      final decoded = SyncWireMessage.decode(jsonEncode(bad)) as HelloMessage;
      expect(decoded.windowNonce, isNull);
    });
  });
}
