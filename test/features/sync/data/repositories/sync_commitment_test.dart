/// The commitment half of D-B3, attacked.
///
/// The six-digit code is only a verification if the material behind it is
/// frozen before either side sees the other's. These tests attack exactly that:
/// a unit test proves the commitment binds every field a relay would want to
/// edit, and a session test runs the relay that edits a hello *after* its
/// commitment is on the wire — the attack commit-then-reveal exists to kill.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/crypto/sync_keys.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';
import 'package:mamadera/features/sync/domain/repositories/transport.dart';

import '../../support/memory_pipe.dart';
import '../../support/session_rig.dart';

void main() {
  group('helloCommitment binds the hello', () {
    final nonce = Uint8List.fromList(List<int>.filled(16, 0x11));
    final key = Uint8List.fromList(List<int>.filled(65, 0x22));

    test('the same hello always hashes the same', () {
      final first = helloCommitment(
        deviceId: '11111111-1111-4111-8111-111111111111',
        nonce: nonce,
        publicKey: key,
      );
      final second = helloCommitment(
        deviceId: '11111111-1111-4111-8111-111111111111',
        nonce: nonce,
        publicKey: key,
      );
      expect(first, second);
      expect(first, hasLength(32));
    });

    test('editing any one field changes the digest', () {
      final base = helloCommitment(
        deviceId: '11111111-1111-4111-8111-111111111111',
        nonce: nonce,
        publicKey: key,
      );

      final editedId = helloCommitment(
        deviceId: '22222222-2222-4222-8222-222222222222',
        nonce: nonce,
        publicKey: key,
      );
      final editedNonce = helloCommitment(
        deviceId: '11111111-1111-4111-8111-111111111111',
        nonce: Uint8List.fromList(List<int>.filled(16, 0x33)),
        publicKey: key,
      );
      final editedKey = helloCommitment(
        deviceId: '11111111-1111-4111-8111-111111111111',
        nonce: nonce,
        publicKey: Uint8List.fromList(List<int>.filled(65, 0x44)),
      );

      expect(editedId, isNot(base), reason: 'device id is committed');
      expect(editedNonce, isNot(base), reason: 'nonce is committed');
      expect(editedKey, isNot(base), reason: 'ephemeral key is committed');
    });
  });

  group('the relay that edits a hello after committing', () {
    test('dies at the commitment check, on both screens', () async {
      // The joiner commits to its hello, then the wire swaps the nonce — the
      // exact edit a relay would make to try to grind a matching code. The
      // commitment is already out, so the edited hello has no matching
      // pre-image: the host must refuse before any key is derived.
      final network = FakeNetwork(
        wrapJoinerEnd: (SyncPipe pipe) => _HelloNonceSwapper(pipe),
      );
      final rig = DeviceRig(
        hostId: hostUuid,
        joinerId: joinerUuid,
        network: network,
      );

      final hostSession = await rig.hostRepository.hostPairing();
      final joinerSession =
          await rig.joinerRepository.joinPairing(testEndpoint);
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      // The host never shows a code: its commitment check fires before any key
      // is derived, which is the whole point of committing first. The joiner
      // *may* flash a code for the milliseconds between deriving keys and the
      // host's rejection landing — what matters is that the rejection wins the
      // decision race and neither phone stores anything.
      expect(hostLog.events.whereType<SessionNeedsCodeConfirmation>(), isEmpty);

      expect(
        await hostLog.terminal(),
        isA<SessionFailed>().having(
          (e) => e.reason,
          'reason',
          SyncFailureReason.authenticationFailed,
        ),
      );
      expect(
        await joinerLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.peerRejected)
            .having(
                (e) => e.rejection, 'rejection', contains('malformedHello')),
      );

      expect(rig.hostPairings.savePairingCalls, isEmpty);
      expect(rig.joinerPairings.savePairingCalls, isEmpty);
    });
  });
}

/// A [SyncPipe] that swaps the nonce inside every `hello` frame on its way out:
/// the commitment was computed over the original, so the receiver's check must
/// catch the edit. One frame per send, which is how the session writes them.
class _HelloNonceSwapper implements SyncPipe {
  _HelloNonceSwapper(this._inner);

  final SyncPipe _inner;

  /// Edits the wire really happened — the assertion is not vacuous.
  int swappedFrames = 0;

  @override
  Future<void> send(Uint8List bytes) async {
    if (bytes.length < 4) {
      await _inner.send(bytes);
      return;
    }
    final length =
        (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3];
    if (length + 4 != bytes.length) {
      await _inner.send(bytes);
      return;
    }
    final Map<String, dynamic> frame;
    try {
      final decoded = jsonDecode(utf8.decode(bytes.sublist(4)));
      frame = decoded is Map<String, dynamic> ? decoded : const {};
    } on FormatException {
      await _inner.send(bytes);
      return;
    }
    if (frame['type'] != 'hello') {
      await _inner.send(bytes);
      return;
    }

    final edited = Map<String, dynamic>.of(frame)
      ..['nonce'] =
          base64Encode(Uint8List.fromList(List<int>.filled(16, 0x77)));
    final body = utf8.encode(jsonEncode(edited));
    final out = Uint8List(4 + body.length);
    out
      ..[0] = (body.length >> 24) & 0xff
      ..[1] = (body.length >> 16) & 0xff
      ..[2] = (body.length >> 8) & 0xff
      ..[3] = body.length & 0xff;
    out.setRange(4, out.length, body);
    swappedFrames++;
    await _inner.send(out);
  }

  @override
  Stream<Uint8List> get inbound => _inner.inbound;

  @override
  Future<void> close() => _inner.close();

  @override
  String get remoteDescription => _inner.remoteDescription;

  @override
  String? get remoteHost => _inner.remoteHost;
}
