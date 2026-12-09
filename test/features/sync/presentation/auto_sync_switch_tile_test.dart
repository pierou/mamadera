/// The Phase B.5 switch at the widget level (D-AT3): it renders off until the
/// flag is readable, it writes the flag before anything else, and it arms the
/// debounce on the tap — the three things the tile is responsible for. The
/// controller behind it is faked so the test proves the wiring, not the
/// scheduler (which `auto_sync_controller_test.dart` owns).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/peer_pairing.dart';
import 'package:mamadera/features/sync/presentation/providers/auto_sync_providers.dart';
import 'package:mamadera/features/sync/presentation/providers/sync_providers.dart';
import 'package:mamadera/features/sync/presentation/widgets/auto_sync_switch_tile.dart';
import 'package:mamadera/l10n/app_localizations.dart';

import '../support/memory_pipe.dart';

class _RecordingAutoController extends AutoSyncController {
  final List<bool> applyAutoFlagCalls = <bool>[];

  @override
  Future<void> applyAutoFlag({required bool enabled}) async {
    applyAutoFlagCalls.add(enabled);
  }
}

void main() {
  late FakePairingRepository pairings;
  late _RecordingAutoController autoController;

  setUp(() {
    pairings = FakePairingRepository(
      identity: const LocalDeviceIdentity(
        deviceId: 'device-switch',
        label: 'Switch phone',
      ),
    );
    autoController = _RecordingAutoController();
  });

  Future<void> pumpTile(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pairingRepositoryProvider.overrideWith((ref) => pairings),
          autoSyncProvider.overrideWith(() => autoController),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AutoSyncSwitchTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders off by default, with the honest promise',
      (tester) async {
    await pumpTile(tester);

    expect(find.text('Automatic sync'), findsOneWidget);
    expect(find.textContaining('Never in the background'), findsOneWidget);
    final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(tile.value, isFalse);
  });

  testWidgets('tapping writes the flag and arms the debounce', (tester) async {
    await pumpTile(tester);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(pairings.autoEnabled, isTrue);
    expect(autoController.applyAutoFlagCalls, <bool>[true]);
    final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(tile.value, isTrue);
  });

  testWidgets('tapping off disarms without touching the master consent',
      (tester) async {
    pairings.autoEnabled = true;
    await pumpTile(tester);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(pairings.autoEnabled, isFalse);
    expect(pairings.enabled, isTrue); // The master consent is untouched.
    expect(autoController.applyAutoFlagCalls, <bool>[false]);
  });
}
