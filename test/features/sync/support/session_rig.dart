/// The shared rig for the sync session tests: two devices over one
/// [FakeNetwork], event logging with short timeouts, and a full pairing
/// ceremony helper.
///
/// Extracted from `sync_session_test.dart` so the rate-limit, commitment and
/// document-equivalence tests drive the same machinery instead of a second
/// copy of it that could drift.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:mamadera/features/sync/domain/model/pairing_throttle.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';
import 'package:mamadera/features/sync/domain/repositories/sync_repository.dart';

import 'memory_pipe.dart';

const SyncEndpoint testEndpoint =
    SyncEndpoint(host: 'memory.peer', port: 42000);

const String hostDocument =
    '{"exportFormatVersion":6,"baby":{"name":"miam"},"trackingEvents":[]}';
const String joinerDocument =
    '{"exportFormatVersion":6,"baby":{"name":"pâteux"},"trackingEvents":[]}';

bool isCodePrompt(SyncSessionEvent event) =>
    event is SessionNeedsCodeConfirmation;

bool isPaired(SyncSessionEvent event) => event is SessionPaired;

PeerPairing testPairing(String deviceId) => PeerPairing(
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
const String hostUuid = '11111111-1111-4111-8111-111111111111';
const String joinerUuid = '22222222-2222-4222-8222-222222222222';
const String strangerUuid = '33333333-3333-4333-8333-333333333333';
const String sameUuid = '44444444-4444-4444-8444-444444444444';

class DeviceRig {
  DeviceRig({
    required String hostId,
    required String joinerId,
    FakeNetwork? network,
    FakePairingRepository? hostPairings,
    FakePairingRepository? joinerPairings,
    PairingThrottle? hostThrottle,
    PairingThrottle? joinerThrottle,
  })  : hostPairings = hostPairings ??
            FakePairingRepository(
              identity: LocalDeviceIdentity(deviceId: hostId, label: 'Host'),
            ),
        joinerPairings = joinerPairings ??
            FakePairingRepository(
              identity:
                  LocalDeviceIdentity(deviceId: joinerId, label: 'Joiner'),
            ),
        network = network ?? FakeNetwork() {
    hostRepository = SyncRepositoryImpl(
      pairings: this.hostPairings,
      discovery: FakeDiscovery(),
      transport: this.network,
      random: Random(7),
      pairingThrottle: hostThrottle,
    );
    joinerRepository = SyncRepositoryImpl(
      pairings: this.joinerPairings,
      discovery: FakeDiscovery(),
      transport: this.network,
      // Not the host's seed: both sides minting the same 16-byte nonce would make
      // the transcript less varied than any real pairing, and the nonce is what the
      // short code is bound to.
      random: Random(8),
      pairingThrottle: joinerThrottle,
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
Future<void> pairBoth(DeviceRig rig) async {
  final hostSession = await rig.hostRepository.hostPairing();
  final joinerSession = await rig.joinerRepository.joinPairing(testEndpoint);
  expect(hostSession, isNotNull);
  expect(joinerSession, isNotNull);

  final hostLog = rig.track(hostSession!);
  final joinerLog = rig.track(joinerSession!);

  final hostCode = await hostLog.waitFor(
    isCodePrompt,
    description: 'the code prompt',
  );
  final joinerCode = await joinerLog.waitFor(
    isCodePrompt,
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
typedef _Waiter = ({
  bool Function(SyncSessionEvent) predicate,
  Completer<SyncSessionEvent> completer,
});
