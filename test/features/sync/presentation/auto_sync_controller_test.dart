/// The automatic-sync brain (Phase B.5): every gate in D-AT6, the debounce of
/// D-AT1(b), the silent-failure rule of D-AT4(a), and the one thing that must
/// never happen — a document written to the database without the review
/// dialog (D-AT2a). The fakes count every call, because "the gate said no"
/// has to be proven by the transport staying silent, exactly like
/// `sync_repository_guard_test.dart` proves it for the manual path.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/features/export/domain/repositories/export_repository.dart';
import 'package:mamadera/features/export/presentation/providers/export_providers.dart';
import 'package:mamadera/features/sync/data/local_changes_reader.dart';
import 'package:mamadera/features/sync/domain/model/discovered_peer.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/domain/model/sync_session.dart';
import 'package:mamadera/features/sync/domain/repositories/sync_repository.dart';
import 'package:mamadera/features/sync/presentation/providers/auto_sync_providers.dart';
import 'package:mamadera/features/sync/presentation/providers/sync_providers.dart';

import '../support/memory_pipe.dart';

const LocalDeviceIdentity _identity =
    LocalDeviceIdentity(deviceId: 'device-auto', label: 'Auto phone');

PeerPairing _peer({DateTime? lastSyncUtc}) => PeerPairing(
      deviceId: 'device-peer',
      label: 'Kitchen phone',
      syncKeyBase64: 'not-a-real-key',
      pairedAtUtc: DateTime.utc(2026, 12, 1),
      lastSyncUtc: lastSyncUtc,
    );

/// A pairing that carries a stored endpoint — the D-8 direct-dial subject.
PeerPairing _peerWithEndpoint() => PeerPairing(
      deviceId: 'device-peer',
      label: 'Kitchen phone',
      syncKeyBase64: 'not-a-real-key',
      pairedAtUtc: DateTime.utc(2026, 12, 1),
      endpoint: const PeerEndpoint(host: '192.168.1.50', port: 42892),
    );

class _FakeSession implements SyncSession {
  _FakeSession(this._events);

  final Stream<SyncSessionEvent> _events;
  bool aborted = false;

  @override
  Stream<SyncSessionEvent> get events => _events;

  @override
  bool get isActive => !aborted;

  @override
  Future<void> confirmCode() async {}

  @override
  Future<void> declineCode() async {}

  @override
  Future<void> abort() async => aborted = true;
}

class _FakeSyncRepository implements SyncRepository {
  _FakeSyncRepository({required this.sessionEvents});

  final List<SyncSessionEvent> sessionEvents;

  int hostSyncCalls = 0;
  int documentBuilds = 0;
  int browsePeersCalls = 0;
  int joinSyncCalls = 0;

  /// The endpoint the last [joinSync] dialled — the D-8 direct-dial assertion.
  SyncEndpoint? lastJoinSyncEndpoint;

  /// Settable so the joiner-side (dialing) tests can flip the ceremony role.
  bool hostResult = true;

  /// The peers [browsePeers] lists, for the legacy-sweep fallback test.
  List<DiscoveredPeer> sweepResult = const <DiscoveredPeer>[];

  @override
  Future<List<DiscoveredPeer>> browsePeers({
    Duration window = const Duration(seconds: 6),
  }) async {
    browsePeersCalls++;
    return sweepResult;
  }

  @override
  bool shouldHost(PeerPairing peer, LocalDeviceIdentity identity) => hostResult;

  @override
  Future<SyncSession?> hostSync(
    PeerPairing peer,
    DocumentBuilder buildDocument,
  ) async {
    hostSyncCalls++;
    await buildDocument();
    documentBuilds++;
    return _FakeSession(Stream.fromIterable(sessionEvents));
  }

  @override
  Future<SyncSession?> hostPairing() async => null;

  @override
  Future<SyncSession?> joinPairing(SyncEndpoint endpoint,
      {String? windowNonce}) async =>
      null;

  @override
  Future<SyncSession?> joinSync(
    PeerPairing peer,
    SyncEndpoint endpoint,
    DocumentBuilder buildDocument,
  ) async {
    joinSyncCalls++;
    lastJoinSyncEndpoint = endpoint;
    return null;
  }
}

class _FakeExport implements ExportRepository {
  @override
  Future<String> buildExportJson() async => '{"fake":"document"}';

  @override
  Future<ExportCounts> counts() => throw UnimplementedError();
}

class _FakeReader extends LocalChangesReader {
  _FakeReader({this.newest})
      // A future that never completes: both methods below are overridden, so
      // the database is never awaited — and unlike `Future.error`, an
      // unawaited error future would surface as an unhandled async error.
      : super(Completer<AppDatabase>().future);

  /// Mutable so one test can move the "nothing is newer" boundary after
  /// construction.
  DateTime? newest;

  final StreamController<DateTime?> _controller =
      StreamController<DateTime?>.broadcast();

  @override
  Future<DateTime?> newestChangeUtc() async => newest;

  @override
  Stream<DateTime?> changes() => _controller.stream;

  void push(DateTime? value) => _controller.add(value);
}

class _FastAutoSyncController extends AutoSyncController {
  _FastAutoSyncController() {
    debounceWindow = const Duration(milliseconds: 20);
  }
}

/// A manual controller parked mid-session: the auto brain must yield.
class _BusyManualController extends SyncSessionController {
  @override
  SyncFlowState build() => const FlowExchanging();
}

List<SyncSessionEvent> arrivedScript() => <SyncSessionEvent>[
      SessionPeerDocument(
        documentJson: '{"peer":"document"}',
        sentAtUtc: DateTime.now().toUtc(),
        digestBase64: 'ZmFrZS1kaWdlc3Q=',
      ),
      SessionFinished(outcome: SyncSessionOutcome.documentDelivered),
    ];

void main() {
  late FakePairingRepository pairings;
  late ProviderContainer container;

  setUp(() {
    pairings = FakePairingRepository(identity: _identity);
  });

  ProviderContainer buildContainer({
    List<SyncSessionEvent>? sessionEvents,
    _FakeReader? reader,
  }) {
    return ProviderContainer(
      overrides: [
        pairingRepositoryProvider.overrideWith((ref) => pairings),
        syncRepositoryProvider.overrideWith(
          (ref) => _FakeSyncRepository(
            sessionEvents: sessionEvents ?? arrivedScript(),
          ),
        ),
        localChangesReaderProvider.overrideWithValue(
          reader ?? _FakeReader(newest: DateTime.now().toUtc()),
        ),
        exportRepositoryProvider.overrideWith((ref) async => _FakeExport()),
      ],
    );
  }

  Future<void> pumpContainer({
    List<SyncSessionEvent>? sessionEvents,
    _FakeReader? reader,
  }) async {
    container = buildContainer(sessionEvents: sessionEvents, reader: reader);
    addTearDown(container.dispose);
  }

  test('nothing happens while the master consent is off', () async {
    await pumpContainer();
    pairings
      ..enabled = false
      ..autoEnabled = true;
    await container.read(pairingRepositoryProvider).savePairing(_peer());

    await container.read(autoSyncProvider.notifier).catchUp();

    expect(_repositoryCalls(container).hostSyncCalls, 0);
  });

  test('nothing happens while the auto switch is off', () async {
    await pumpContainer();
    pairings.autoEnabled = false;
    await container.read(pairingRepositoryProvider).savePairing(_peer());

    await container.read(autoSyncProvider.notifier).catchUp();

    expect(_repositoryCalls(container).hostSyncCalls, 0);
  });

  test('nothing happens without a pairing', () async {
    await pumpContainer();
    pairings.autoEnabled = true;

    await container.read(autoSyncProvider.notifier).catchUp();

    expect(_repositoryCalls(container).hostSyncCalls, 0);
  });

  test('nothing happens when nothing is newer than the last sync', () async {
    final lastSync = DateTime.now().toUtc();
    final reader = _FakeReader(
      newest: lastSync.subtract(const Duration(hours: 1)),
    );
    await pumpContainer(reader: reader);
    pairings.autoEnabled = true;
    await container
        .read(pairingRepositoryProvider)
        .savePairing(_peer(lastSyncUtc: lastSync));

    await container.read(autoSyncProvider.notifier).catchUp();

    expect(_repositoryCalls(container).hostSyncCalls, 0);
  });

  test('an exchange queues the document and stamps the pairing', () async {
    await pumpContainer();
    pairings.autoEnabled = true;
    await container.read(pairingRepositoryProvider).savePairing(_peer());

    await container.read(autoSyncProvider.notifier).catchUp();

    final repository = _repositoryCalls(container);
    expect(repository.hostSyncCalls, 1);
    expect(repository.documentBuilds, 1);
    expect(pairings.markSyncedCalls, hasLength(1));
    final pending = container.read(pendingPeerDocumentProvider);
    expect(pending, isNotNull);
    expect(pending!.documentJson, '{"peer":"document"}');
    // And nothing wrote to the database: the queue holds the document, the
    // review dialog is the only writer (D-AT2a).
  });

  test('a failed session is silent: no queue, no stamp, no throw', () async {
    await pumpContainer(
      sessionEvents: const <SyncSessionEvent>[
        SessionFailed(
          reason: SyncFailureReason.transportFailed,
          rejection: null,
        ),
      ],
    );
    pairings.autoEnabled = true;
    await container.read(pairingRepositoryProvider).savePairing(_peer());

    await container.read(autoSyncProvider.notifier).catchUp();

    expect(container.read(pendingPeerDocumentProvider), isNull);
    expect(pairings.markSyncedCalls, isEmpty);
  });

  test('a burst of writes arms exactly one attempt', () async {
    final reader = _FakeReader(newest: DateTime.now().toUtc());
    // Built inline: the fast-window controller is this test's own override,
    // and `Override` is not a name flutter_riverpod 3 exports, so the shared
    // helper cannot type it.
    container = ProviderContainer(
      overrides: [
        pairingRepositoryProvider.overrideWith((ref) => pairings),
        syncRepositoryProvider.overrideWith(
          (ref) => _FakeSyncRepository(sessionEvents: arrivedScript()),
        ),
        localChangesReaderProvider.overrideWithValue(reader),
        exportRepositoryProvider.overrideWith((ref) async => _FakeExport()),
        autoSyncProvider.overrideWith(_FastAutoSyncController.new),
      ],
    );
    addTearDown(container.dispose);
    pairings.autoEnabled = true;
    await container.read(pairingRepositoryProvider).savePairing(_peer());
    final controller = container.read(autoSyncProvider.notifier);

    await controller.applyAutoFlag(enabled: true);
    final now = DateTime.now();
    reader.push(now);
    reader.push(now);
    reader.push(now);
    // Longer than the fast window, shorter than a second double-fire could
    // hide in: one burst, one attempt.
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(_repositoryCalls(container).hostSyncCalls, 1);
    await controller.applyAutoFlag(enabled: false);
  });

  test('the auto brain yields while a manual session holds the radio',
      () async {
    container = ProviderContainer(
      overrides: [
        pairingRepositoryProvider.overrideWith((ref) => pairings),
        syncRepositoryProvider.overrideWith(
          (ref) => _FakeSyncRepository(sessionEvents: arrivedScript()),
        ),
        localChangesReaderProvider.overrideWithValue(
          _FakeReader(newest: DateTime.now().toUtc()),
        ),
        exportRepositoryProvider.overrideWith((ref) async => _FakeExport()),
        syncSessionControllerProvider
            .overrideWith(() => _BusyManualController()),
      ],
    );
    addTearDown(container.dispose);
    pairings.autoEnabled = true;
    await container.read(pairingRepositoryProvider).savePairing(_peer());
    // The screen being open is what makes the manual controller *exist*:
    // `ref.exists` answers false for a provider nobody watches, so a bare
    // read would not simulate the case. A subscription does, exactly like
    // the screen's `ref.watch` does.
    container.listen(syncSessionControllerProvider, (_, __) {});

    await container.read(autoSyncProvider.notifier).catchUp();

    expect(_repositoryCalls(container).hostSyncCalls, 0);
  });

  test('the joiner dials the stored endpoint and never sweeps (D-8)',
      () async {
    await pumpContainer();
    final repository = _repositoryCalls(container);
    repository.hostResult = false;
    pairings.autoEnabled = true;
    await container
        .read(pairingRepositoryProvider)
        .savePairing(_peerWithEndpoint());

    await container.read(autoSyncProvider.notifier).catchUp();

    expect(repository.joinSyncCalls, 1);
    // SyncEndpoint has no ==, so the dialled endpoint is asserted field by field.
    expect(repository.lastJoinSyncEndpoint!.host, '192.168.1.50');
    expect(repository.lastJoinSyncEndpoint!.port, 42892);
    // The sweep is the fallback for pairings with no endpoint, not a first move.
    expect(repository.browsePeersCalls, 0);
  });

  test('a pairing with no endpoint still sweeps (legacy fallback)',
      () async {
    await pumpContainer();
    final repository = _repositoryCalls(container);
    repository.hostResult = false;
    repository.sweepResult = <DiscoveredPeer>[
      DiscoveredPeer(
        token: 'tok',
        host: '192.168.1.77',
        port: 42892,
        seenAtUtc: DateTime.now().toUtc(),
      ),
    ];
    pairings.autoEnabled = true;
    await container.read(pairingRepositoryProvider).savePairing(_peer());

    await container.read(autoSyncProvider.notifier).catchUp();

    expect(repository.browsePeersCalls, 1);
    expect(repository.joinSyncCalls, 1);
    expect(repository.lastJoinSyncEndpoint!.host, '192.168.1.77');
    expect(repository.lastJoinSyncEndpoint!.port, 42892);
  });
}

/// The fake behind the container's syncRepositoryProvider — the container
/// builds it inline, so this reaches it back out for the call counters.
_FakeSyncRepository _repositoryCalls(ProviderContainer container) =>
    container.read(syncRepositoryProvider) as _FakeSyncRepository;
