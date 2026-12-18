/// The build-parity half of the hello: a peer must attest the app version this
/// phone runs, or it is refused before any key is derived.
///
/// The commitment binds id, nonce and key only — not the version fields — so
/// editing `appVersion` on the wire does not trip the commitment check; it trips
/// the version check that runs after it. These tests attack exactly that: a peer
/// that attests a different version, and a peer that attests nothing (an older
/// build), must both be refused with nothing stored on either phone.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';
import 'package:mamadera/features/sync/domain/repositories/transport.dart';

import '../../support/memory_pipe.dart';
import '../../support/session_rig.dart';

void main() {
  group('a peer that attests a different app version', () {
    test('is refused on both screens, storing nothing', () async {
      final network = FakeNetwork(
        wrapJoinerEnd: (SyncPipe pipe) =>
            _HelloAppVersionTamper(pipe, newVersion: '9.9.9'),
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

      // The host refuses at the version check, before deriving any key or putting
      // a code in front of the parent — so it never shows a code.
      expect(hostLog.events.whereType<SessionNeedsCodeConfirmation>(), isEmpty);

      expect(
        await hostLog.terminal(),
        isA<SessionFailed>().having(
          (e) => e.reason,
          'reason',
          SyncFailureReason.unsupportedVersion,
        ),
      );
      // The joiner's own hello was fine, so it may flash a code in the window
      // before the host's rejection lands; what matters is that the rejection wins
      // and neither phone stores a pairing.
      expect(
        await joinerLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.peerRejected)
            .having(
                (e) => e.rejection, 'rejection', contains('versionMismatch')),
      );

      expect(rig.hostPairings.savePairingCalls, isEmpty);
      expect(rig.joinerPairings.savePairingCalls, isEmpty);
    });
  });

  group('a peer that attests nothing (an older build)', () {
    test('is refused on both screens, storing nothing', () async {
      // newVersion null removes the field: a hello from a build that predates
      // attestation. The version check must treat "absent" exactly like "wrong".
      final network = FakeNetwork(
        wrapJoinerEnd: (SyncPipe pipe) =>
            _HelloAppVersionTamper(pipe, newVersion: null),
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

      expect(
        await hostLog.terminal(),
        isA<SessionFailed>().having(
          (e) => e.reason,
          'reason',
          SyncFailureReason.unsupportedVersion,
        ),
      );
      expect(
        await joinerLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.peerRejected)
            .having(
                (e) => e.rejection, 'rejection', contains('versionMismatch')),
      );

      expect(rig.hostPairings.savePairingCalls, isEmpty);
      expect(rig.joinerPairings.savePairingCalls, isEmpty);
    });
  });
}

/// A [SyncPipe] that rewrites the `appVersion` inside every `hello` frame on its
/// way out: set to [newVersion], or removed when null (an older build that does
/// not attest). The commitment is computed over id, nonce and key only, so the
/// receiver's commitment check still passes and the edit is caught by the version
/// check that runs after it. One frame per send, which is how the session writes.
class _HelloAppVersionTamper implements SyncPipe {
  _HelloAppVersionTamper(this._inner, {required this.newVersion});

  final SyncPipe _inner;
  final String? newVersion;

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

    final edited = Map<String, dynamic>.of(frame);
    if (newVersion == null) {
      edited
        ..remove('appVersion')
        ..remove('buildNumber');
    } else {
      edited['appVersion'] = newVersion;
    }
    final body = utf8.encode(jsonEncode(edited));
    final out = Uint8List(4 + body.length);
    out
      ..[0] = (body.length >> 24) & 0xff
      ..[1] = (body.length >> 16) & 0xff
      ..[2] = (body.length >> 8) & 0xff
      ..[3] = body.length & 0xff;
    out.setRange(4, out.length, body);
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
