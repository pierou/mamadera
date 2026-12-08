import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/crypto/sync_envelope.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_limits.dart';

/// The two claims D-B2 (b) rests on: the document comes back **unchanged**, and
/// the header cannot be **edited** without the envelope refusing to open.
void main() {
  const document = '''
{
  "exportFormatVersion": 6,
  "generator": "mamadera",
  "counts": {"babyProfiles": 1, "trackingEvents": 2},
  "babyProfiles": [{"id": "abc", "name": "Nour", "notes": "note chiffrée à la main"}],
  "trackingEvents": []
}
''';
  final key = Uint8List(32)..fillRange(0, 32, 0x31);
  final otherKey = Uint8List(32)..fillRange(0, 32, 0x32);
  final nonce = Uint8List(12)..fillRange(0, 12, 0x07);
  const sender = '11111111-2222-4222-8222-333333333333';

  String sealed({
    Uint8List? withKey,
    String? text,
    DateTime? sentAtUtc,
  }) =>
      SyncEnvelope.seal(
        document: text ?? document,
        key: withKey ?? key,
        senderDeviceId: sender,
        nonce: nonce,
        sentAtUtc: sentAtUtc ?? DateTime.utc(2026, 12, 7, 9, 30),
      ).encode();

  SyncEnvelope open(
    String envelope, {
    Uint8List? withKey,
    String? expectSender,
  }) =>
      SyncEnvelope.open(
        envelopeJson: envelope,
        key: withKey ?? key,
        expectedSenderDeviceId: expectSender ?? sender,
      );

  group('round trip', () {
    test('the document comes back byte for byte', () {
      expect(open(sealed()).document, document);
    });

    test('the sender and timestamp survive, and are the sealed ones', () {
      final sentAt = DateTime.utc(2026, 12, 7, 9, 30);
      final opened = open(sealed(sentAtUtc: sentAt));

      expect(opened.senderDeviceId, sender);
      expect(opened.sentAt, sentAt);
    });

    test('utf-8 content survives (a note in French is not ASCII)', () {
      const withAccents = '{"notes": "tétée de 12 h 30, pâteux"}';

      expect(open(sealed(text: withAccents)).document, withAccents);
    });

    test('two seals of the same document differ (fresh nonce, not a hash)', () {
      final second = SyncEnvelope.seal(
        document: document,
        key: key,
        senderDeviceId: sender,
        nonce: Uint8List(12)..fillRange(0, 12, 0x08),
      ).encode();

      expect(sealed(), isNot(second));
      expect(open(second).document, document);
    });
  });

  group('refusals', () {
    test('the wrong pairing key does not open it', () {
      expect(
        () => open(sealed(), withKey: otherKey),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.authenticationFailed,
          ),
        ),
      );
    });

    test('every editable header field is inside the tag', () {
      for (final field in <String>[
        'senderDeviceId',
        'sentAt',
        'documentBytes',
        'syncFormatVersion',
        'payload',
      ]) {
        final tampered = _editField(sealed(), field);

        expect(
          () => open(tampered),
          throwsA(isA<SyncFailure>()),
          reason: '$field must not be editable in transit',
        );
      }
    });

    test('a sender that is not the paired device is refused', () {
      expect(
        () => open(sealed(), expectSender: 'other-device'),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.authenticationFailed,
          ),
        ),
      );
    });

    test('an envelope from another protocol version is refused by name', () {
      final otherVersion = jsonEncode(
        <String, Object?>{
          ...jsonDecode(sealed()) as Map<String, dynamic>,
          'envelopeVersion': 99,
        },
      );

      expect(
        () => open(otherVersion),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.unsupportedVersion,
          ),
        ),
      );
    });

    test('a document over the ceiling is refused on the way in', () {
      expect(
        () => SyncEnvelope.seal(
          document: 'x' * (SyncLimits.maxDocumentBytes + 1),
          key: key,
          senderDeviceId: sender,
          nonce: nonce,
        ),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.payloadTooLarge,
          ),
        ),
      );
    });

    test('a nonce of the wrong length is refused before any crypto runs', () {
      expect(
        () => SyncEnvelope.seal(
          document: document,
          key: key,
          senderDeviceId: sender,
          nonce: Uint8List(8),
        ),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.malformedMessage,
          ),
        ),
      );
    });

    test('a body that is not JSON, and one that is not an object', () {
      for (final body in <String>['not json', '[]', '"a string"']) {
        expect(
          () => open(body),
          throwsA(
            isA<SyncFailure>().having(
              (failure) => failure.reason,
              'reason',
              SyncFailureReason.malformedMessage,
            ),
          ),
          reason: body,
        );
      }
    });

    test('a missing or wrong-typed field is malformed, not a crash', () {
      final missing = jsonEncode(
        (<String, Object?>{...jsonDecode(sealed()) as Map<String, dynamic>}
          ..remove('nonce')),
      );

      expect(
        () => open(missing),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.malformedMessage,
          ),
        ),
      );
    });
  });
}

/// Rewrites one field, the way an on-path attacker would: a legal JSON edit that
/// must break the tag rather than the parse.
String _editField(String envelope, String field) {
  final map = Map<String, dynamic>.from(jsonDecode(envelope) as Map);
  final value = map[field];
  map[field] = switch (value) {
    final int number => number + 1,
    final String text => '${text}x',
    _ => 'tampered',
  };
  return jsonEncode(map);
}
