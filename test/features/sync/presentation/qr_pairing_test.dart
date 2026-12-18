/// The QR pairing UI (PLAN-sync-qr-pairing §5): the host renders the code and
/// the address beside it (D-3/D-6), and the joiner's scan never dials without
/// an explicit tap. The camera is a provider seam (`cameraScanProvider`), so no
/// test ever opens one; the address selection is injected, so no test enumerates
/// the real network stack.
library;

import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/providers/database_provider.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:mamadera/features/sync/domain/host_address_selection.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/presentation/providers/sync_providers.dart';
import 'package:mamadera/features/sync/presentation/qr_scan_source.dart';
import 'package:mamadera/features/sync/presentation/screens/sync_screen.dart';
import 'package:mamadera/l10n/app_localizations.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../support/memory_pipe.dart';

/// An in-memory database so the screen's provider graph has something real
/// behind it, as the dialog tests do.
late AppDatabase _database;

/// The fixture QR the joiner's camera seam hands back: an RFC1918 host, the
/// stable sync port, and a window nonce — the D-2 format, parsed for real.
const String _scannedPayload =
    'mamadera-sync://1/192.168.1.23/42892?t=uB3Tq2aZ9dKxLmNs7vR1wYc4eFgH6iJ0';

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
    HostInterfaceLister? interfaceLister,
    Future<CameraScanResult> Function()? scan,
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
              addressSelector: interfaceLister == null
                  ? null
                  : HostAddressSelector(interfaceLister: interfaceLister),
            ),
          ),
          if (scan != null) cameraScanProvider.overrideWith((ref) => scan),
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

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  /// Scrolls the list back to the top so the flow card — the first item — is
  /// built and on screen. `tapButton` scrolls down to the pairing buttons, and
  /// a short card (the no-address message) is culled at that offset; the tall
  /// QR card survives it, which is why only the short-card tests need this.
  Future<void> scrollTop(WidgetTester tester) async {
    final state = tester.state<ScrollableState>(find.byType(Scrollable).first);
    state.position.jumpTo(0);
    await tester.pumpAndSettle();
  }

  /// Ends a test by removing the screen. The session controller is
  /// `autoDispose`, so losing its last listener stops the session and cancels
  /// its timers — no pending-timer failure, and no need to reach the cancel
  /// button that sits at the top of a scrolled list.
  Future<void> disposeScreen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  group('host: the QR window', () {
    testWidgets('renders the code and the address beside it', (tester) async {
      final pairings = FakePairingRepository(
        identity:
            const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
      );
      final discovery = FakeDiscovery();
      final network = FakeNetwork();

      await pumpScreen(
        tester,
        pairings: pairings,
        discovery: discovery,
        network: network,
        interfaceLister: _listInterfacesWith(<NetworkInterface>[
          _interface('en0', <String>['192.168.1.23']),
        ]),
      );

      await tapButton(tester, 'Attendre l\'autre téléphone');

      // The code is rendered, and the address the parents compare (D-6) is
      // beside it, in large text.
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('192.168.1.23'), findsOneWidget);
      expect(
        find.textContaining('Vérifiez cette adresse avec celle affichée'),
        findsOneWidget,
      );
      expect(network.listenCalls, 1);

      await disposeScreen(tester);
    });

    testWidgets('several candidates mean a picker, never a guess',
        (tester) async {
      final pairings = FakePairingRepository(
        identity:
            const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
      );
      final discovery = FakeDiscovery();
      final network = FakeNetwork();

      await pumpScreen(
        tester,
        pairings: pairings,
        discovery: discovery,
        network: network,
        interfaceLister: _listInterfacesWith(<NetworkInterface>[
          _interface('en0', <String>['192.168.1.23']),
          _interface('wlan0', <String>['10.0.0.5']),
        ]),
      );

      await tapButton(tester, 'Attendre l\'autre téléphone');
      await scrollTop(tester);

      expect(find.textContaining('plusieurs adresses locales'), findsOneWidget);
      final dropdown = find.byType(DropdownButton<String>);
      expect(dropdown, findsOneWidget);
      // The first candidate is shown until the parent picks another.
      expect(tester.widget<DropdownButton<String>>(dropdown).value,
          '192.168.1.23');

      // Picking the second address re-selects the code around it.
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('10.0.0.5').last);
      await tester.pumpAndSettle();
      expect(tester.widget<DropdownButton<String>>(dropdown).value, '10.0.0.5');

      await disposeScreen(tester);
    });

    testWidgets('no usable address: the phone says so, never claims a network',
        (tester) async {
      final pairings = FakePairingRepository(
        identity:
            const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
      );
      final discovery = FakeDiscovery();
      final network = FakeNetwork();

      await pumpScreen(
        tester,
        pairings: pairings,
        discovery: discovery,
        network: network,
        interfaceLister: _listInterfacesWith(<NetworkInterface>[]),
      );

      await tapButton(tester, 'Attendre l\'autre téléphone');
      await scrollTop(tester);

      expect(find.textContaining('n\'a pas d\'adresse de réseau local'),
          findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);

      await disposeScreen(tester);
    });
  });

  group('joiner: scan, consent, explicit tap', () {
    testWidgets('scan → consent → parsed address → tap dials with the nonce',
        (tester) async {
      final pairings = FakePairingRepository(
        identity:
            const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
      );
      final discovery = FakeDiscovery();
      final network = FakeNetwork();

      await pumpScreen(
        tester,
        pairings: pairings,
        discovery: discovery,
        network: network,
        scan: () async => const CameraScanPayload(payload: _scannedPayload),
      );

      // The entry point opens the scan sheet; the sheet's own button (same
      // label, topmost now) is what asks for the camera.
      await tapButton(tester, 'Scanner le code de l\'autre téléphone');
      await tester.tap(find.text('Scanner le code de l\'autre téléphone').last);
      await tester.pumpAndSettle();

      // The consent explanation comes before the camera, every time.
      expect(find.text('Accès caméra pour scanner le code'), findsOneWidget);
      expect(network.connectCalls, 0);

      await tester.tap(find.text('Ouvrir la caméra'));
      await tester.pumpAndSettle();

      // The parsed address is on screen, and nothing has dialled yet (D-6).
      expect(find.text('192.168.1.23'), findsOneWidget);
      expect(find.textContaining('Vérifiez cette adresse avec celle affichée'),
          findsOneWidget);
      expect(network.connectCalls, 0);

      // The explicit tap is the only thing that dials — and nothing is stored
      // before the six-digit code is confirmed on both phones (the SAS gate).
      await tester.tap(find.text('Se connecter à cet appareil'));
      await tester.pumpAndSettle();
      expect(network.connectCalls, 1);
      expect(pairings.savePairingCalls, isEmpty);

      await disposeScreen(tester);
    });

    testWidgets('the denied camera path says so and offers no dial',
        (tester) async {
      final pairings = FakePairingRepository(
        identity:
            const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
      );
      final discovery = FakeDiscovery();
      final network = FakeNetwork();

      await pumpScreen(
        tester,
        pairings: pairings,
        discovery: discovery,
        network: network,
        scan: () async => const CameraScanDenied(),
      );

      await tapButton(tester, 'Scanner le code de l\'autre téléphone');
      await tester.tap(find.text('Scanner le code de l\'autre téléphone').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ouvrir la caméra'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('n\'a pas pu ouvrir la caméra'),
        findsOneWidget,
      );
      expect(network.connectCalls, 0);
      expect(find.text('Se connecter à cet appareil'), findsNothing);

      await disposeScreen(tester);
    });

    testWidgets('a foreign code is refused as "not a Mamadera code"',
        (tester) async {
      final pairings = FakePairingRepository(
        identity:
            const LocalDeviceIdentity(deviceId: 'device-a', label: 'Host'),
      );
      final discovery = FakeDiscovery();
      final network = FakeNetwork();

      await pumpScreen(
        tester,
        pairings: pairings,
        discovery: discovery,
        network: network,
        scan: () async =>
            const CameraScanPayload(payload: 'https://example.com/not-a-code'),
      );

      await tapButton(tester, 'Scanner le code de l\'autre téléphone');
      await tester.tap(find.text('Scanner le code de l\'autre téléphone').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ouvrir la caméra'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Ce n\'est pas un code Mamadera'),
          findsOneWidget);
      expect(find.text('Repasser le code'), findsOneWidget);
      expect(network.connectCalls, 0);

      await disposeScreen(tester);
    });
  });
}

/// A [NetworkInterface] fixture: the two members the selection reads, with
/// anything else failing loudly through `noSuchMethod` — the same pattern
/// `host_address_selection_test.dart` uses, because `NetworkInterface` has no
/// public constructor.
class _FakeNetworkInterface implements NetworkInterface {
  _FakeNetworkInterface(this.name, this.addresses);

  @override
  final String name;

  @override
  final List<InternetAddress> addresses;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

NetworkInterface _interface(String name, List<String> addresses) =>
    _FakeNetworkInterface(
      name,
      addresses
          .map((address) =>
              InternetAddress(address, type: InternetAddressType.IPv4))
          .toList(),
    );

HostInterfaceLister _listInterfacesWith(List<NetworkInterface> interfaces) => ({
      InternetAddressType type = InternetAddressType.any,
      bool includeLoopback = false,
      bool includeLinkLocal = false,
    }) async {
      return interfaces;
    };
