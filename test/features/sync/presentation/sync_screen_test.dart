/// The sync screen's privacy surface, at the widget level: what the parent sees
/// before the feature is on, and the two paths the consent screen promises —
/// nothing listens while it is off, and turning it off forgets the devices.
///
/// The repository-level guard (`sync_repository_guard_test.dart`) proves the
/// *code* cannot transmit while the feature is off; these tests prove the
/// *screen* cannot even reach it: the consent view is the only thing an
/// unactivated parent can interact with.
library;

import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/providers/database_provider.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:mamadera/features/sync/domain/model/discovered_peer.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/domain/model/sync_failure.dart';
import 'package:mamadera/features/sync/presentation/providers/sync_providers.dart';
import 'package:mamadera/features/sync/presentation/screens/sync_screen.dart';
import 'package:mamadera/l10n/app_localizations.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../support/memory_pipe.dart';

/// An in-memory database so the screen's provider graph has something real
/// behind it, as the dialog tests do.
late AppDatabase _database;

/// A manual controller parked on §2's `authenticationFailed`, carrying the
/// pairing the session was about — the state the screen's revoke action reads.
class _AuthFailedController extends SyncSessionController {
  _AuthFailedController(this.peerId);

  final String peerId;

  @override
  SyncFlowState build() => FlowFailed(
        reason: SyncFailureReason.authenticationFailed,
        peerDeviceId: peerId,
      );
}

void main() {
  setUp(() {
    _database = AppDatabase(LazyDatabase(NativeDatabase.memory));
    addTearDown(_database.close);
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required FakePairingRepository pairings,
    required FakeDiscovery discovery,
    required FakeNetwork network,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => _database),
          pairingRepositoryProvider.overrideWith((ref) => pairings),
          peerDiscoveryProvider.overrideWith((ref) => discovery),
          syncRepositoryProvider.overrideWith(
            (ref) => SyncRepositoryImpl(
              pairings: pairings,
              discovery: discovery,
              transport: network,
              random: Random(7),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SyncScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('while sync is off, only the consent is reachable',
      (tester) async {
    final pairings = FakePairingRepository(
      identity: const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
      enabled: false,
    );
    final discovery = FakeDiscovery();
    final network = FakeNetwork();

    await pumpScreen(
      tester,
      pairings: pairings,
      discovery: discovery,
      network: network,
    );

    // The consent question is on screen, in the parent's words. The list is
    // long enough that the button starts below the fold: scroll to it, as a
    // parent's thumb would.
    expect(find.text('Synchronisation par réseau local'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Activer la synchronisation d\'appareils'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
        find.text('Activer la synchronisation d\'appareils'), findsOneWidget);

    // The pairing UI is not merely disabled — it is absent. There is no button
    // to press into a socket.
    expect(find.text('Attendre l\'autre téléphone'), findsNothing);
    expect(find.text('Rechercher sur le réseau'), findsNothing);

    // The QR tile and the camera entry point are absent too (QR pairing plan
    // D-6): while sync is off there is no pairing window to render and no scan
    // to start.
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Scanner le code de l\'autre téléphone'), findsNothing);

    // And the transport saw nothing: no bind, no dial, no beacon, no sweep.
    expect(network.listenCalls, 0);
    expect(network.connectCalls, 0);
    expect(discovery.advertiseCalls, 0);
    expect(discovery.sweepCalls, 0);
  });

  testWidgets(
      'activating reveals the device sections and still listens to nothing',
      (tester) async {
    final pairings = FakePairingRepository(
      identity: const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
      enabled: false,
    );
    final discovery = FakeDiscovery();
    final network = FakeNetwork();

    await pumpScreen(
      tester,
      pairings: pairings,
      discovery: discovery,
      network: network,
    );

    await tester.scrollUntilVisible(
      find.text('Activer la synchronisation d\'appareils'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Activer la synchronisation d\'appareils'));
    await tester.pumpAndSettle();

    expect(pairings.enabled, isTrue);
    expect(find.text('Ce téléphone'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Aucun appareil appairé pour l\'instant.'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
        find.text('Aucun appareil appairé pour l\'instant.'), findsOneWidget);

    // Activation writes a flag. It does not bind a port, advertise a beacon or
    // sweep the network: the first packet waits for the first button press.
    expect(network.listenCalls, 0);
    expect(discovery.advertiseCalls, 0);
    expect(discovery.sweepCalls, 0);
  });

  testWidgets('the revoke path forgets the device, with a confirmation first',
      (tester) async {
    const peerId = '22222222-2222-4222-8222-222222222222';
    final pairings = FakePairingRepository(
      identity: const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
    );
    await pairings.savePairing(
      PeerPairing(
        deviceId: peerId,
        label: 'Téléphone de Papa',
        syncKeyBase64: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=',
        pairedAtUtc: DateTime.utc(2026, 12, 6),
      ),
    );
    final discovery = FakeDiscovery();
    final network = FakeNetwork();

    await pumpScreen(
      tester,
      pairings: pairings,
      discovery: discovery,
      network: network,
    );

    // The paired device is listed.
    await tester.scrollUntilVisible(
      find.text('Téléphone de Papa'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Téléphone de Papa'), findsOneWidget);

    // Revoking asks first — forgetting a device is not a misclick away.
    await tester.tap(find.byTooltip('Oublier cet appareil'));
    await tester.pumpAndSettle();
    expect(find.text('Oublier Téléphone de Papa ?'), findsOneWidget);
    expect(pairings.revokePairingCalls, isEmpty);

    await tester.tap(find.text('Oublier').last);
    await tester.pumpAndSettle();

    expect(pairings.revokePairingCalls, [peerId]);
    expect(find.text('Téléphone de Papa'), findsNothing);
    expect(
        find.text('Aucun appareil appairé pour l\'instant.'), findsOneWidget);
  });

  testWidgets(
      'authenticationFailed on a re-sync offers to remove the pairing (§2)',
      (tester) async {
    const peerId = '33333333-3333-4333-8333-333333333333';
    final pairings = FakePairingRepository(
      identity: const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
    );
    await pairings.savePairing(
      PeerPairing(
        deviceId: peerId,
        label: 'Téléphone de Papa',
        syncKeyBase64: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=',
        pairedAtUtc: DateTime.utc(2026, 12, 6),
      ),
    );
    final discovery = FakeDiscovery();
    final network = FakeNetwork();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => _database),
          pairingRepositoryProvider.overrideWith((ref) => pairings),
          peerDiscoveryProvider.overrideWith((ref) => discovery),
          syncRepositoryProvider.overrideWith(
            (ref) => SyncRepositoryImpl(
              pairings: pairings,
              discovery: discovery,
              transport: network,
              random: Random(7),
            ),
          ),
          // The manual controller parked on the §2 failure: the peer's key no
          // longer matches — it revoked or reset.
          syncSessionControllerProvider.overrideWith(
            () => _AuthFailedController(peerId),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SyncScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The static sentence alone is no longer the whole answer: the way out is
    // offered beside it, and it names the right pairing (§2's revocation half).
    expect(
      find.text('L\'appairage n\'a pas été confirmé. Rien n\'a été partagé.'),
      findsOneWidget,
    );
    expect(find.text('Supprimer cet appairage'), findsOneWidget);

    // Removing asks first — like every revoke, not a misclick away.
    await tester.tap(find.text('Supprimer cet appairage'));
    await tester.pumpAndSettle();
    expect(find.text('Oublier Téléphone de Papa ?'), findsOneWidget);
    expect(
        find.textContaining('ne reconnaît plus cet appairage'), findsOneWidget);
    expect(pairings.revokePairingCalls, isEmpty);

    await tester.tap(find.text('Oublier').last);
    await tester.pumpAndSettle();

    expect(pairings.revokePairingCalls, [peerId]);
    expect(find.text('Téléphone de Papa'), findsNothing);
    // The outcome panel is done once the parent has acted on it.
    expect(find.text('Supprimer cet appairage'), findsNothing);
  });

  testWidgets('the search lists what discovery found, and nothing dialled yet',
      (tester) async {
    final pairings = FakePairingRepository(
      identity: const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
    );
    final discovery = FakeDiscovery(
      sweepResult: [
        DiscoveredPeer(
          token: 'abcd',
          host: '192.168.1.50',
          port: 41234,
          seenAtUtc: DateTime.utc(2026, 12, 7),
        ),
      ],
    );
    final network = FakeNetwork();

    await pumpScreen(
      tester,
      pairings: pairings,
      discovery: discovery,
      network: network,
    );

    final searchButton = find.text('Rechercher sur le réseau');
    await tester.scrollUntilVisible(
      searchButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // The automatic-sync tile (Phase B.5) sits above this button now, so the
    // scroll stop can leave it half off-screen; a tap on a half-visible
    // widget misses its hit test. Guarantee full visibility first.
    await tester.ensureVisible(searchButton);
    await tester.pumpAndSettle();
    await tester.tap(searchButton);
    await tester.pumpAndSettle();

    expect(discovery.sweepCalls, 1);
    // The discovered device is listed with its address…
    expect(find.text('192.168.1.50, port 41234'), findsOneWidget);
    expect(find.text('Appairer'), findsOneWidget);
    // …and listing it dialled nothing: a sweep is a listen, not a connect.
    expect(network.connectCalls, 0);
    expect(network.listenCalls, 0);
  });
}
