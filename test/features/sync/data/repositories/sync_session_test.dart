/// The session state machine over an in-memory socket pair: hello → ECDH →
/// code confirmation → MAC → meta → documents, driven twice (host side and
/// joiner side) through [FakeNetwork], asserting on the event streams.
///
/// Every test reaches a terminal event under a short timeout, so a stuck
/// session fails the test instead of hanging the suite (the pairing window is
/// three minutes and the frame timeout 45 s — far too long to wait on a bug).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';
import 'package:mamadera/features/sync/domain/repositories/sync_repository.dart';
import 'package:mamadera/features/sync/domain/repositories/transport.dart';

import '../../support/memory_pipe.dart';

void main() {
  group('pairing ceremony', () {
    test('pairing stores one pairing on each side and both codes match', () async {
      final rig = _DeviceRig(hostId: _hostUuid, joinerId: _joinerUuid);

      final hostSession = await rig.hostRepository.hostPairing();
      final joinerSession = await rig.joinerRepository.joinPairing(_endpoint);
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      final hostCode = await hostLog.waitFor(
        _isCodePrompt,
        description: 'the code prompt',
      );
      final joinerCode = await joinerLog.waitFor(
        _isCodePrompt,
        description: 'the code prompt',
      );

      // The two screens show the same six digits — that is the whole
      // verification the parent performs.
      expect(
        (hostCode as SessionNeedsCodeConfirmation).shortCode,
        (joinerCode as SessionNeedsCodeConfirmation).shortCode,
      );
      expect(hostCode.shortCode, matches(RegExp(r'^\d{6}$')));

      await hostSession.confirmCode();
      await joinerSession.confirmCode();

      expect(
        await hostLog.waitFor(_isPaired, description: 'SessionPaired'),
        isA<SessionPaired>(),
      );
      expect(
        await joinerLog.waitFor(_isPaired, description: 'SessionPaired'),
        isA<SessionPaired>(),
      );

      expect(
        await hostLog.terminal(),
        isA<SessionFinished>()
            .having((e) => e.outcome, 'outcome', SyncSessionOutcome.paired),
      );
      expect(
        await joinerLog.terminal(),
        isA<SessionFinished>()
            .having((e) => e.outcome, 'outcome', SyncSessionOutcome.paired),
      );

      // Exactly one savePairing per side, and the key agreement over the fake
      // wire: both sides stored the same pairing key.
      expect(rig.hostPairings.savePairingCalls, hasLength(1));
      expect(rig.joinerPairings.savePairingCalls, hasLength(1));

      final hostStored = await rig.hostPairings.pairingFor(_joinerUuid);
      final joinerStored = await rig.joinerPairings.pairingFor(_hostUuid);
      expect(hostStored, isNotNull);
      expect(joinerStored, isNotNull);
      expect(hostStored!.syncKeyBase64, joinerStored!.syncKeyBase64);
    });

    test('a parent who says the codes do not match stores nothing', () async {
      final rig = _DeviceRig(hostId: _hostUuid, joinerId: _joinerUuid);

      final hostSession = await rig.hostRepository.hostPairing();
      final joinerSession = await rig.joinerRepository.joinPairing(_endpoint);
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      await hostLog.waitFor(_isCodePrompt, description: 'the code prompt');
      await joinerLog.waitFor(_isCodePrompt, description: 'the code prompt');

      await joinerSession.declineCode();

      // The declining side fails with its own stated reason; the other side
      // fails because the peer refused. Neither is a crash.
      expect(
        await joinerLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.codeDeclined),
      );
      expect(await hostLog.terminal(), isA<SessionFailed>());

      // The verification working, not failing: nothing was stored anywhere.
      expect(await rig.hostPairings.pairings(), isEmpty);
      expect(await rig.joinerPairings.pairings(), isEmpty);
      expect(rig.hostPairings.savePairingCalls, isEmpty);
      expect(rig.joinerPairings.savePairingCalls, isEmpty);
    });

    test('the same device cannot pair with itself', () async {
      final rig = _DeviceRig(hostId: _sameUuid, joinerId: _sameUuid);

      final hostSession = await rig.hostRepository.hostPairing();
      final joinerSession = await rig.joinerRepository.joinPairing(_endpoint);
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      // The host sees its own device id in the peer's hello and refuses.
      expect(
        await hostLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.peerRejected),
      );
      expect(await joinerLog.terminal(), isA<SessionFailed>());

      expect(rig.hostPairings.savePairingCalls, isEmpty);
      expect(rig.joinerPairings.savePairingCalls, isEmpty);
    });

    test('frames split into single bytes still complete a pairing', () async {
      ByteAtATimePipe? hostWrapper;
      final network = FakeNetwork(
        wrapHostEnd: (SyncPipe pipe) {
          final wrapper = ByteAtATimePipe(pipe);
          hostWrapper = wrapper;
          return wrapper;
        },
        wrapJoinerEnd: (SyncPipe pipe) => ByteAtATimePipe(pipe),
      );
      final rig = _DeviceRig(
        hostId: _hostUuid,
        joinerId: _joinerUuid,
        network: network,
      );

      await _pairBoth(rig);

      // The split delivery really happened — the assertion is not vacuous.
      expect(hostWrapper!.bytesSent, greaterThan(0));
    });
  });

  group('sync session', () {
    test('a device that is not paired cannot start a sync', () async {
      final rig = _DeviceRig(hostId: _hostUuid, joinerId: _joinerUuid);
      // A pairing record for a device that is NOT the one connecting: the
      // host must refuse before the peer proves anything, and the local
      // database must never be read.
      await rig.hostPairings.savePairing(_pairing(_strangerUuid));

      var hostBuilds = 0;
      var joinerBuilds = 0;

      final hostSession = await rig.hostRepository.hostSync(
        _pairing(_strangerUuid),
        () async {
          hostBuilds++;
          return _hostDocument;
        },
      );
      final joinerSession = await rig.joinerRepository.joinSync(
        _pairing(_hostUuid),
        _endpoint,
        () async {
          joinerBuilds++;
          return _hostDocument;
        },
      );
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      expect(
        await hostLog.terminal(),
        isA<SessionFailed>()
            .having((e) => e.reason, 'reason', SyncFailureReason.peerRejected),
      );
      expect(await joinerLog.terminal(), isA<SessionFailed>());

      // The peer proves the key before this phone reads its database: the
      // document builder was never invoked, on either side.
      expect(hostBuilds, 0);
      expect(joinerBuilds, 0);
      expect(hostLog.events.whereType<SessionPeerDocument>(), isEmpty);
      expect(joinerLog.events.whereType<SessionPeerDocument>(), isEmpty);
    });

    test('a sync delivers the peer document intact and only after the MAC verifies', () async {
      final rig = _DeviceRig(hostId: _hostUuid, joinerId: _joinerUuid);
      await _pairBoth(rig);

      var hostBuilds = 0;
      var joinerBuilds = 0;

      final hostSession = await rig.hostRepository.hostSync(
        (await rig.hostPairings.pairingFor(_joinerUuid))!,
        () async {
          hostBuilds++;
          return _hostDocument;
        },
      );
      final joinerSession = await rig.joinerRepository.joinSync(
        (await rig.joinerPairings.pairingFor(_hostUuid))!,
        _endpoint,
        () async {
          joinerBuilds++;
          return _joinerDocument;
        },
      );
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      expect(
        await hostLog.terminal(),
        isA<SessionFinished>().having(
          (e) => e.outcome,
          'outcome',
          SyncSessionOutcome.documentDelivered,
        ),
      );
      expect(
        await joinerLog.terminal(),
        isA<SessionFinished>().having(
          (e) => e.outcome,
          'outcome',
          SyncSessionOutcome.documentDelivered,
        ),
      );

      // Each side received the other's document, byte-exact.
      final hostReceived = hostLog.events
          .whereType<SessionPeerDocument>()
          .single;
      expect(hostReceived.documentJson, _joinerDocument);
      final joinerReceived = joinerLog.events
          .whereType<SessionPeerDocument>()
          .single;
      expect(joinerReceived.documentJson, _hostDocument);

      // The send events carry the real byte counts, and each builder ran
      // exactly once — after the MAC had verified, which is what the
      // not-paired test above pins from the other side.
      final hostSending = hostLog.events
          .whereType<SessionSendingDocument>()
          .single;
      expect(hostSending.bytes, utf8.encode(_hostDocument).length);
      final joinerSending = joinerLog.events
          .whereType<SessionSendingDocument>()
          .single;
      expect(joinerSending.bytes, utf8.encode(_joinerDocument).length);
      expect(hostBuilds, 1);
      expect(joinerBuilds, 1);
    });

    test('a tampered frame stops the session', () async {
      // Pairing runs on a clean network; the sync under test runs on a network
      // whose joining end flips a byte in every sealed frame.
      final cleanNetwork = FakeNetwork();
      final pairingRig = _DeviceRig(
        hostId: _hostUuid,
        joinerId: _joinerUuid,
        network: cleanNetwork,
      );
      await _pairBoth(pairingRig);

      CorruptingPipe? corruptor;
      final corruptNetwork = FakeNetwork(
        wrapJoinerEnd: (SyncPipe pipe) {
          final wrapper = CorruptingPipe(pipe);
          corruptor = wrapper;
          return wrapper;
        },
      );
      final rig = _DeviceRig(
        hostId: _hostUuid,
        joinerId: _joinerUuid,
        network: corruptNetwork,
        hostPairings: pairingRig.hostPairings,
        joinerPairings: pairingRig.joinerPairings,
      );

      final hostSession = await rig.hostRepository.hostSync(
        (await rig.hostPairings.pairingFor(_joinerUuid))!,
        () async => _hostDocument,
      );
      final joinerSession = await rig.joinerRepository.joinSync(
        (await rig.joinerPairings.pairingFor(_hostUuid))!,
        _endpoint,
        () async => _joinerDocument,
      );
      expect(hostSession, isNotNull);
      expect(joinerSession, isNotNull);

      final hostLog = rig.track(hostSession!);
      final joinerLog = rig.track(joinerSession!);

      // The tampered frame lands as an authentication failure on the
      // receiver — not a crash, and not a delivered document.
      expect(
        await hostLog.terminal(),
        isA<SessionFailed>().having(
          (e) => e.reason,
          'reason',
          SyncFailureReason.authenticationFailed,
        ),
      );
      expect(await joinerLog.terminal(), isA<SessionFailed>());
      expect(hostLog.events.whereType<SessionPeerDocument>(), isEmpty);
      expect(joinerLog.events.whereType<SessionPeerDocument>(), isEmpty);
      expect(corruptor!.corruptedFrames, greaterThan(0));
    });
  });
}

const SyncEndpoint _endpoint = SyncEndpoint(host: 'memory.peer', port: 42000);

const String _hostDocument =
    '{"exportFormatVersion":6,"baby":{"name":"miam"},"trackingEvents":[]}';
const String _joinerDocument =
    '{"exportFormatVersion":6,"baby":{"name":"pâteux"},"trackingEvents":[]}';

bool _isCodePrompt(SyncSessionEvent event) =>
    event is SessionNeedsCodeConfirmation;

bool _isPaired(SyncSessionEvent event) => event is SessionPaired;

PeerPairing _pairing(String deviceId) => PeerPairing(
      deviceId: deviceId,
      label: 'Peer phone',
      syncKeyBase64: base64Encode(List<int>.filled(32, 7)),
      pairedAtUtc: DateTime.utc(2026, 12, 6),
    );

/// Two devices wired over one [FakeNetwork], with per-test teardown.
///
/// The pairing repositories can be shared between rigs (the tampering test
/// pairs on a clean network, then syncs on a corrupt one with the same stored
/// pairings).

/// Device ids as production issues them. The session rejects a peer id that is not
/// a UUID, so a fixture spelled `device-a` would be testing a branch no real device
/// can reach.
const String _hostUuid = '11111111-1111-4111-8111-111111111111';
const String _joinerUuid = '22222222-2222-4222-8222-222222222222';
const String _strangerUuid = '33333333-3333-4333-8333-333333333333';
const String _sameUuid = '44444444-4444-4444-8444-444444444444';

class _DeviceRig {
  _DeviceRig({
    required String hostId,
    required String joinerId,
    FakeNetwork? network,
    FakePairingRepository? hostPairings,
    FakePairingRepository? joinerPairings,
  })  : hostPairings = hostPairings ??
            FakePairingRepository(
              identity: LocalDeviceIdentity(deviceId: hostId, label: 'Host'),
            ),
        joinerPairings = joinerPairings ??
            FakePairingRepository(
              identity: LocalDeviceIdentity(deviceId: joinerId, label: 'Joiner'),
            ),
        network = network ?? FakeNetwork() {
    hostRepository = SyncRepositoryImpl(
      pairings: this.hostPairings,
      discovery: FakeDiscovery(),
      transport: this.network,
      random: Random(7),
    );
    joinerRepository = SyncRepositoryImpl(
      pairings: this.joinerPairings,
      discovery: FakeDiscovery(),
      transport: this.network,
      // Not the host's seed: both sides minting the same 16-byte nonce would make
      // the transcript less varied than any real pairing, and the nonce is what the
      // short code is bound to.
      random: Random(8),
    );
  }

  final FakePairingRepository hostPairings;
  final FakePairingRepository joinerPairings;
  final FakeNetwork network;
  late final SyncRepositoryImpl hostRepository;
  late final SyncRepositoryImpl joinerRepository;

  final List<SessionEventLog> _logs = <SessionEventLog>[];

  /// Attaches an event log to a session and registers teardown for both.
  SessionEventLog track(SyncSession session) {
    final log = SessionEventLog(session);
    _logs.add(log);
    addTearDown(() async {
      for (final tracked in _logs) {
        await tracked.dispose();
      }
      // Anything still alive (a session that never reached a terminal event)
      // is stopped here, so no listener or window timer outlives the test.
      await session.abort();
    });
    return log;
  }
}

/// Runs one full pairing through [rig] and returns once both sides finished.
///
/// Asserts the ceremony completed: same short code on both screens, both
/// sessions [SessionFinished] with `paired`, exactly one stored pairing per
/// side, and the same stored key on both — the pairing key agreement over the
/// fake wire.
Future<void> _pairBoth(_DeviceRig rig) async {
  final hostSession = await rig.hostRepository.hostPairing();
  final joinerSession = await rig.joinerRepository.joinPairing(_endpoint);
  expect(hostSession, isNotNull);
  expect(joinerSession, isNotNull);

  final hostLog = rig.track(hostSession!);
  final joinerLog = rig.track(joinerSession!);

  final hostCode = await hostLog.waitFor(
    _isCodePrompt,
    description: 'the code prompt',
  );
  final joinerCode = await joinerLog.waitFor(
    _isCodePrompt,
    description: 'the code prompt',
  );
  expect(
    (hostCode as SessionNeedsCodeConfirmation).shortCode,
    (joinerCode as SessionNeedsCodeConfirmation).shortCode,
  );

  await hostSession.confirmCode();
  await joinerSession.confirmCode();

  expect(
    await hostLog.terminal(),
    isA<SessionFinished>()
        .having((e) => e.outcome, 'outcome', SyncSessionOutcome.paired),
  );
  expect(
    await joinerLog.terminal(),
    isA<SessionFinished>()
        .having((e) => e.outcome, 'outcome', SyncSessionOutcome.paired),
  );

  expect(rig.hostPairings.savePairingCalls, hasLength(1));
  expect(rig.joinerPairings.savePairingCalls, hasLength(1));
  // Each side stored the pairing keyed by the peer's device id.
  final hostStored = await rig.hostPairings.pairingFor(
    rig.hostPairings.savePairingCalls.single.deviceId,
  );
  final joinerStored = await rig.joinerPairings.pairingFor(
    rig.joinerPairings.savePairingCalls.single.deviceId,
  );
  expect(hostStored, isNotNull);
  expect(joinerStored, isNotNull);
  expect(hostStored!.syncKeyBase64, joinerStored!.syncKeyBase64);
}

/// Collects one session's events so a test can wait for a specific one.
///
/// The session's stream is single-subscription and the controller buffers
/// events added before this attaches, so nothing is missed. Every wait carries
/// a short timeout, so a stuck session fails the test instead of hanging the
/// suite.
class SessionEventLog {
  SessionEventLog(SyncSession session) {
    _subscription = session.events.listen(_onEvent, onDone: _onStreamDone);
  }

  final List<SyncSessionEvent> _events = <SyncSessionEvent>[];
  final List<_Waiter> _waiters = <_Waiter>[];
  late final StreamSubscription<SyncSessionEvent> _subscription;
  bool _disposed = false;

  /// Everything seen so far, in order.
  List<SyncSessionEvent> get events =>
      List<SyncSessionEvent>.unmodifiable(_events);

  /// Completes with the first event — past or future — matching [predicate].
  Future<SyncSessionEvent> waitFor(
    bool Function(SyncSessionEvent) predicate, {
    required String description,
    Duration timeout = const Duration(seconds: 10),
  }) {
    for (final event in _events) {
      if (predicate(event)) return Future<SyncSessionEvent>.value(event);
    }
    final completer = Completer<SyncSessionEvent>();
    _waiters.add((predicate: predicate, completer: completer));
    return completer.future.timeout(
      timeout,
      onTimeout: () => throw StateError('no $description within $timeout'),
    );
  }

  /// The session's last event: [SessionFinished] or [SessionFailed].
  Future<SyncSessionEvent> terminal({
    Duration timeout = const Duration(seconds: 10),
  }) =>
      waitFor(
        (event) => event is SessionFinished || event is SessionFailed,
        description: 'a terminal event',
        timeout: timeout,
      );

  /// Cancels the subscription. Safe to call more than once.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _subscription.cancel();
  }

  void _onEvent(SyncSessionEvent event) {
    _events.add(event);
    final pending = <_Waiter>[];
    for (final waiter in _waiters) {
      if (!waiter.completer.isCompleted && waiter.predicate(event)) {
        waiter.completer.complete(event);
      } else {
        pending.add(waiter);
      }
    }
    _waiters
      ..clear()
      ..addAll(pending);
  }

  void _onStreamDone() {
    for (final waiter in _waiters) {
      if (!waiter.completer.isCompleted) {
        waiter.completer.completeError(
          StateError(
            'the event stream closed before the wait was satisfied; '
            'events seen: ${_events.map(_describeEvent).join(', ')}',
          ),
        );
      }
    }
    _waiters.clear();
  }
}

/// One line per event, for failure messages: the reason and the codes are
/// what tells a failed test which step the session died at.
String _describeEvent(SyncSessionEvent event) {
  if (event is SessionFailed) {
    return 'SessionFailed(${event.reason.name}:${event.rejection ?? ''})';
  }
  if (event is SessionFinished) {
    return 'SessionFinished(${event.outcome.name})';
  }
  if (event is SessionNeedsCodeConfirmation) {
    return 'NeedsCode(${event.shortCode})';
  }
  return event.runtimeType.toString();
}

/// One pending [SessionEventLog.waitFor]: the event it wants and where to put it.
typedef _Waiter =
    ({
      bool Function(SyncSessionEvent) predicate,
      Completer<SyncSessionEvent> completer,
    });