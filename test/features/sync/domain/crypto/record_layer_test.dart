import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/crypto/record_layer.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_limits.dart';

void main() {
  final key = Uint8List(32)..fillRange(0, 32, 0x4a);
  final prefix = Uint8List(4)..fillRange(0, 4, 0x7b);
  final otherKey = Uint8List(32)..fillRange(0, 32, 0x4b);

  ({RecordSealer sealer, RecordOpener opener}) pair({Uint8List? openWith}) => (
        sealer: RecordSealer(key: key, noncePrefix: prefix),
        opener: RecordOpener(
          key: openWith ?? key,
          noncePrefix: prefix,
        ),
      );

  group('record layer round trip', () {
    test('a frame opens to the plaintext, and the sequence advances', () {
      final channel = pair();

      final first = channel.sealer.seal(_bytes('first message'));
      final second = channel.sealer.seal(_bytes('second message'));

      expect(utf8.decode(channel.opener.open(_body(first))), 'first message');
      expect(utf8.decode(channel.opener.open(_body(second))), 'second message');
      expect(channel.sealer.sequence, 2);
      expect(channel.opener.expectedSequence, 2);
    });

    test('the length prefix is the body length, big-endian', () {
      final frame = pair().sealer.seal(Uint8List(300));
      final declared = (frame[0] << 24) |
          (frame[1] << 16) |
          (frame[2] << 8) |
          frame[3];

      expect(declared, frame.length - 4);
      expect(declared, greaterThan(300)); // nonce + tag ride inside
    });

    test('the same plaintext seals differently every frame (counter nonce)',
        () {
      final sealer = RecordSealer(key: key, noncePrefix: prefix);
      final plaintext = _bytes('the same words');

      expect(sealer.seal(plaintext), isNot(sealer.seal(plaintext)));
    });
  });

  group('record layer refusals', () {
    test('a flipped byte fails the tag instead of returning garbage', () {
      final channel = pair();
      final frame = Uint8List.fromList(channel.sealer.seal(_bytes('payload')));
      frame[frame.length - 1] ^= 0x01;

      expect(
        () => channel.opener.open(_body(frame)),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.authenticationFailed,
          ),
        ),
      );
    });

    test('a frame from another key is refused', () {
      final channel = pair(openWith: otherKey);
      final frame = channel.sealer.seal(_bytes('payload'));

      expect(
        () => channel.opener.open(_body(frame)),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.authenticationFailed,
          ),
        ),
      );
    });

    test('a replayed frame is refused', () {
      final channel = pair();
      final frame = _body(channel.sealer.seal(_bytes('once')));
      channel.opener.open(frame);

      expect(
        () => channel.opener.open(frame),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.replayRejected,
          ),
        ),
      );
    });

    test('a skipped sequence number is refused, not resynchronised', () {
      final channel = pair();
      channel.sealer.seal(_bytes('zero'));
      final second = _body(channel.sealer.seal(_bytes('one')));
      final third = _body(channel.sealer.seal(_bytes('two')));

      // The opener expected 0 and was handed 1: a lost frame is a hard stop, not
      // a resynchronisation, because "skip one and carry on" is a downgrade an
      // on-path attacker can use to drop exactly the frame it does not like.
      for (final frame in <Uint8List>[second, third]) {
        expect(
          () => channel.opener.open(frame),
          throwsA(
            isA<SyncFailure>().having(
              (failure) => failure.reason,
              'reason',
              SyncFailureReason.replayRejected,
            ),
          ),
        );
      }
      expect(channel.opener.expectedSequence, 0);
    });

    test('a truncated frame is malformed, not a decryption error', () {
      final channel = pair();
      final frame = _body(channel.sealer.seal(_bytes('payload')));

      expect(
        () => channel.opener.open(Uint8List.sublistView(frame, 0, 20)),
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

  group('FrameAssembler', () {
    test('reassembles frames split across reads', () {
      final sealer = RecordSealer(key: key, noncePrefix: prefix);
      final first = sealer.seal(_bytes('alpha'));
      final second = sealer.seal(_bytes('beta'));
      final stream = Uint8List.fromList(<int>[...first, ...second]);

      final assembler = FrameAssembler();
      final bodies = <Uint8List>[
        ...assembler.add(Uint8List.sublistView(stream, 0, 3)),
        ...assembler.add(Uint8List.sublistView(stream, 3, 11)),
        ...assembler.add(Uint8List.sublistView(stream, 11)),
      ];

      expect(bodies.length, 2);
      final opener = RecordOpener(key: key, noncePrefix: prefix);
      expect(utf8.decode(opener.open(bodies[0])), 'alpha');
      expect(utf8.decode(opener.open(bodies[1])), 'beta');
    });

    test('a declared length over the ceiling is refused before buffering', () {
      final assembler = FrameAssembler();
      final lie = Uint8List(8);
      lie[0] = 0x7f;
      lie[1] = 0xff;
      lie[2] = 0xff;
      lie[3] = 0xff;

      expect(
        () => assembler.add(lie),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.reason,
            'reason',
            SyncFailureReason.payloadTooLarge,
          ),
        ),
      );
    });

    test('a peer that dribbles past the ceiling is refused', () {
      final assembler = FrameAssembler();
      // A legal header declaring the largest frame we accept, then a peer that
      // never stops sending: the refusal must come from the ceiling, not from a
      // parser running out of patience.
      final header = Uint8List(4);
      header[1] = 0x80; // 8 MiB, exactly SyncLimits.maxFrameBytes
      assembler.add(header);

      final chunk = Uint8List(1024 * 1024)..[0] = 0x5a;
      final oversize = SyncLimits.maxFrameBytes ~/ chunk.length + 2;

      SyncFailure? failure;
      for (var i = 0; i < oversize; i++) {
        try {
          assembler.add(chunk);
        } on SyncFailure catch (error) {
          failure = error;
          break;
        }
      }

      expect(
        failure?.reason,
        SyncFailureReason.payloadTooLarge,
        reason: 'the assembler must refuse before it allocates',
      );
    });
  });
}

Uint8List _bytes(String text) => Uint8List.fromList(utf8.encode(text));

/// Drops the 4-byte length prefix, which is what the socket hands the opener.
Uint8List _body(Uint8List frame) => Uint8List.sublistView(frame, 4);
