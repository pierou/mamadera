/// The QR payload's parse/reject contract, pinned at D-2 and D-5.
///
/// Everything here is refused at parse time, before any network contact: a
/// foreign or malformed code never reaches a socket, and an endpoint the D-5
/// gate would refuse at dial time is refused here instead.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/qr_payload.dart';

const String _valid = 'mamadera-sync://1/192.168.1.10/42892?t=window-abc';

void main() {
  group('QR payload parse', () {
    test('a valid payload yields host, port and window nonce', () {
      final parsed = parseQrPayload(_valid);
      expect(parsed.host, '192.168.1.10');
      expect(parsed.port, 42892);
      expect(parsed.windowNonce, 'window-abc');
    });

    test('a foreign scheme is rejected before any network contact', () {
      expect(
        () => parseQrPayload('https://example.com/pair'),
        throwsA(isA<SyncFailure>().having((failure) => failure.reason, 'reason',
            SyncFailureReason.malformedMessage)),
      );
    });

    test('a wrong version is rejected as unsupported, never parsed on', () {
      expect(
        () => parseQrPayload('mamadera-sync://2/192.168.1.10/42892?t=abc'),
        throwsA(isA<SyncFailure>().having((failure) => failure.reason, 'reason',
            SyncFailureReason.unsupportedVersion)),
      );
    });

    test(
        'a missing segment, a non-numeric port and a missing nonce are malformed',
        () {
      for (final payload in <String>[
        'mamadera-sync://1/192.168.1.10', // no port
        'mamadera-sync://1/192.168.1.10/42892', // no nonce
        'mamadera-sync://1/192.168.1.10/42892?t=', // empty nonce
        'mamadera-sync://1/192.168.1.10/notaport?t=abc',
      ]) {
        expect(
          () => parseQrPayload(payload),
          throwsA(isA<SyncFailure>().having((failure) => failure.reason,
              'reason', SyncFailureReason.malformedMessage)),
          reason: payload,
        );
      }
    });

    test('an over-length nonce is refused, not truncated', () {
      expect(
        () => parseQrPayload(
            'mamadera-sync://1/192.168.1.10/42892?t=${'x' * 65}'),
        throwsA(isA<SyncFailure>().having((failure) => failure.reason, 'reason',
            SyncFailureReason.malformedMessage)),
      );
    });
  });

  group('QR payload endpoint gate (D-5)', () {
    test('public, cellular, link-local, loopback and CGNAT hosts are refused',
        () {
      for (final host in <String>[
        '8.8.8.8',
        '172.52.240.5', // iOS cellular
        '169.254.7.9',
        '127.0.0.1',
        '100.64.0.1', // CGNAT
      ]) {
        expect(
          () => parseQrPayload('mamadera-sync://1/$host/42892?t=abc'),
          throwsA(isA<SyncFailure>().having((failure) => failure.reason,
              'reason', SyncFailureReason.endpointRefused)),
          reason: host,
        );
      }
    });

    test('a hostname is refused without any DNS resolution', () {
      expect(
        () => parseQrPayload('mamadera-sync://1/phone.local/42892?t=abc'),
        throwsA(isA<SyncFailure>().having((failure) => failure.reason, 'reason',
            SyncFailureReason.endpointRefused)),
      );
    });

    test('port bounds are enforced at parse time', () {
      for (final port in <String>['0', '65536', '-1']) {
        expect(
          () => parseQrPayload('mamadera-sync://1/192.168.1.10/$port?t=abc'),
          throwsA(isA<SyncFailure>().having((failure) => failure.reason,
              'reason', SyncFailureReason.endpointRefused)),
          reason: port,
        );
      }
    });

    test('RFC1918 hosts and in-range ports pass the gate', () {
      for (final host in <String>[
        '10.0.0.5',
        '172.16.0.5',
        '172.31.255.5',
        '192.168.0.5'
      ]) {
        validateSyncEndpoint(host, 42892);
      }
    });

    test('the gate refuses this phone own address at dial time', () {
      expect(
        () => validateSyncEndpoint('192.168.1.10', 42892,
            ownAddress: '192.168.1.10'),
        throwsA(isA<SyncFailure>().having((failure) => failure.reason, 'reason',
            SyncFailureReason.endpointRefused)),
      );
      // And accepts it when the address is not its own.
      validateSyncEndpoint('192.168.1.10', 42892, ownAddress: '192.168.1.11');
    });
  });
}
