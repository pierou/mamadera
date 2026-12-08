import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../model/sync_failure.dart';
import '../model/sync_limits.dart';

/// The record layer: one AEAD-sealed frame at a time, in one direction.
///
/// Wire format of a frame:
///
/// ```text
/// ┌──────────────── 4 bytes ────────────────┬─ 12 B nonce ─┬─ ciphertext ─┬─ 16 B tag ─┬─
/// │        body length (big-endian)         │  prefix|seq  │              │            │
/// └─────────────────────────────────────────┴──────────────┴──────────────┴────────────┴─
/// ```
///
/// Three properties the protocol depends on, all of them local to this file:
///
/// * **The sequence number is inside the tag.** It is the nonce's second half
///   and it is additional authenticated data, so a frame cannot be replayed,
///   reordered, or moved to another session without the tag failing. The
///   receiver demands the next number exactly — a gap is a
///   [SyncFailureReason.replayRejected], not a retry.
/// * **The keys are per direction** (`SyncKeySet.recordOut` / `recordIn`), so a
///   frame can never be reflected back at its sender.
/// * **Nothing is ever decrypted before the length is checked** against
///   [SyncLimits.maxFrameBytes], so an oversized frame is a refusal that read
///   four bytes, not an allocation.
class RecordSealer {
  RecordSealer({required Uint8List key, required Uint8List noncePrefix})
      : _key = key,
        _noncePrefix = noncePrefix;

  final Uint8List _key;
  final Uint8List _noncePrefix;
  int _sequence = 0;

  /// Frames sent so far — also the next sequence number.
  int get sequence => _sequence;

  /// Seals [plaintext] into one frame, length prefix included.
  ///
  /// The nonce travels in the frame even though both sides can derive it: a
  /// receiver that *compares* the nonce it derived with the one it was sent
  /// detects a desynchronised or reflected stream at the frame boundary, with
  /// [SyncFailureReason.replayRejected], instead of mistaking it for a wrong key.
  Uint8List seal(Uint8List plaintext) {
    final sequence = _sequence;
    _sequence = sequence + 1;

    final nonce = _nonce(_noncePrefix, sequence);
    final ciphertext = _aesGcm(
      forEncryption: true,
      key: _key,
      nonce: nonce,
      additionalData: _additionalData(sequence),
      input: plaintext,
    );

    final bodyLength = nonce.length + ciphertext.length;
    final frame = Uint8List(4 + bodyLength);
    _writeLength(frame, bodyLength);
    frame
      ..setRange(4, 4 + nonce.length, nonce)
      ..setRange(4 + nonce.length, frame.length, ciphertext);
    return frame;
  }
}

/// The receiving half of [RecordSealer]. See that class for the format.
class RecordOpener {
  RecordOpener({required Uint8List key, required Uint8List noncePrefix})
      : _key = key,
        _noncePrefix = noncePrefix;

  final Uint8List _key;
  final Uint8List _noncePrefix;
  int _expected = 0;

  /// The next sequence number this side must see.
  int get expectedSequence => _expected;

  /// Opens one frame body (the bytes after the length prefix).
  ///
  /// Throws [SyncFailure] with [SyncFailureReason.replayRejected] on a skipped
  /// or repeated number and [SyncFailureReason.authenticationFailed] when the
  /// tag does not verify — which covers the wrong pairing key as much as a
  /// tampered byte, and is why the UI says "this pairing needs re-pairing"
  /// rather than retrying (D-B4).
  Uint8List open(Uint8List body) {
    if (body.length < 12 + 16) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'frame shorter than nonce + tag',
      );
    }

    final sequence = _expected;
    final nonce = Uint8List.sublistView(body, 0, 12);
    final expected = _nonce(_noncePrefix, sequence);
    if (!_sameBytes(nonce, expected)) {
      throw SyncFailure(
        SyncFailureReason.replayRejected,
        detail: 'nonce says $sequence expected',
      );
    }

    try {
      final plaintext = _aesGcm(
        forEncryption: false,
        key: _key,
        nonce: nonce,
        additionalData: _additionalData(sequence),
        input: Uint8List.sublistView(body, 12),
      );
      _expected = sequence + 1;
      return plaintext;
    } on InvalidCipherTextException catch (error) {
      throw SyncFailure(
        SyncFailureReason.authenticationFailed,
        detail: error.message,
      );
    }
  }
}

/// Turns a socket's arbitrary byte chunks into frame bodies.
///
/// The socket gives bytes when the OS feels like it; the protocol needs whole
/// frames. This holds the remainder between reads and refuses to buffer past
/// [SyncLimits.maxFrameBytes].
class FrameAssembler {
  final BytesBuilder _buffer = BytesBuilder(copy: true);

  /// Wraps a frame body in the same 4-byte big-endian length prefix [add]
  /// strips, so a sender and a receiver can never disagree about where a frame
  /// starts. The cleartext handshake frames need this too: the receiver runs
  /// every byte through the assembler **before** it knows which kind of frame it
  /// is holding, and a prefixless `{"type":…` parses as a length of two billion.
  static Uint8List prefix(Uint8List body) {
    final frame = Uint8List(4 + body.length);
    _writeLength(frame, body.length);
    frame.setRange(4, frame.length, body);
    return frame;
  }

  /// Feeds [chunk] in and returns every frame body that became complete.
  List<Uint8List> add(Uint8List chunk) {
    if (_buffer.length + chunk.length > 4 + SyncLimits.maxFrameBytes) {
      _buffer.clear();
      throw const SyncFailure(
        SyncFailureReason.payloadTooLarge,
        detail: 'stream over the frame ceiling',
      );
    }
    _buffer.add(chunk);

    final bytes = _buffer.toBytes();
    final bodies = <Uint8List>[];
    var offset = 0;
    while (bytes.length - offset >= 4) {
      final length = _readLength(bytes, offset);
      if (length > SyncLimits.maxFrameBytes) {
        _buffer.clear();
        throw const SyncFailure(
          SyncFailureReason.payloadTooLarge,
          detail: 'frame length over the ceiling',
        );
      }
      if (bytes.length - offset - 4 < length) break;
      bodies.add(Uint8List.sublistView(bytes, offset + 4, offset + 4 + length));
      offset += 4 + length;
    }

    _buffer.clear();
    if (offset < bytes.length) {
      _buffer.add(Uint8List.sublistView(bytes, offset));
    }
    return bodies;
  }
}

/// AES-256-GCM with a 128-bit tag, the one cipher call of the transport.
///
/// PointyCastle's `process` does the whole buffer in one go and throws
/// [InvalidCipherTextException] when the tag does not verify on the way out, so
/// there is no path where plaintext from a failing decryption is returned.
Uint8List _aesGcm({
  required bool forEncryption,
  required Uint8List key,
  required Uint8List nonce,
  required Uint8List additionalData,
  required Uint8List input,
}) {
  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      forEncryption,
      AEADParameters(KeyParameter(key), 128, nonce, additionalData),
    );
  return cipher.process(input);
}

/// `prefix(4) || sequence(8)`. Unique per key as long as one session does not
/// send 18 quintillion frames, and the session key itself changes every session.
Uint8List _nonce(Uint8List prefix, int sequence) {
  final nonce = Uint8List(12)..setRange(0, 4, prefix);
  for (var i = 0; i < 8; i++) {
    nonce[11 - i] = (sequence >> (8 * i)) & 0xff;
  }
  return nonce;
}

Uint8List _additionalData(int sequence) =>
    Uint8List.fromList(utf8.encode('mamadera-record-v1|$sequence'));

void _writeLength(Uint8List target, int length) {
  target
    ..[0] = (length >> 24) & 0xff
    ..[1] = (length >> 16) & 0xff
    ..[2] = (length >> 8) & 0xff
    ..[3] = length & 0xff;
}

int _readLength(Uint8List bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}
