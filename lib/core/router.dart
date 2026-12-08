import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/providers/app_preferences_provider.dart';
import '../core/services/app_preferences_service.dart';
import '../features/growth/presentation/screens/growth_screen.dart';
import '../features/history/presentation/screens/history_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/menu/presentation/screens/feedback_screen.dart';
import '../features/menu/presentation/screens/info_screen.dart';
import '../features/menu/presentation/screens/menu_screen.dart';
import '../features/onboarding/presentation/screens/terms_screen.dart';
import '../features/onboarding/presentation/widgets/terms_acceptance_dialog.dart';
import '../features/patchnotes/presentation/widgets/patch_notes_dialog.dart';
import '../features/reminders/presentation/screens/reminder_settings_screen.dart';
import '../features/sync/presentation/screens/sync_screen.dart';
import '../l10n/app_localizations.dart';

/// Routes de l'application.
enum AppRoute {
  home('/home'),
  history('/history'),
  menu('/menu');

  const AppRoute(this.path);
  final String path;
}

/// Returns the index of a route for positional transitions.
int routeIndex(AppRoute route) => <AppRoute, int>{
      AppRoute.home: 0,
      AppRoute.history: 1,
      AppRoute.menu: 2,
    }[route]!;

/// Returns the index of a route based on its path.
int _routeIndexForPath(String path) {
  return <String, int>{
        AppRoute.home.path: 0,
        AppRoute.history.path: 1,
        AppRoute.menu.path: 2,
      }[path] ??
      0;
}

/// Initial route shown while launch state is loading.
///
/// On iOS/Android the native splash screen covers this window.
/// On desktop platforms (macOS, Windows, Linux) we show a blank white
/// screen so the user never sees home/history/menu before the redirect.
const _splashInitialLocation = '/_splash';

/// Navigator key for the ShellRoute.
///
/// Used by [AppShell] to access the correct navigator when dismissing
/// overlay routes (modal bottom sheets, dialogs) on tab switch.
final shellNavigatorKey = GlobalKey<NavigatorState>();

/// Redirect callback that prevents re-evaluating launch conditions on tab switches.
///
/// Only redirects when on the splash route. Once we navigate away from splash,
/// the redirect never fires again (prevents terms/patch-notes on tab switches).
String? _redirect(BuildContext context, GoRouterState state) {
  // Only evaluate launch conditions when on the splash route.
  // Once we navigate away, never redirect again.
  if (state.matchedLocation != _splashInitialLocation) {
    return null;
  }

  // Read preferences to determine the correct initial route.
  final container = ProviderScope.containerOf(context, listen: false);
  final prefs = container.read(appPreferencesProvider);
  return prefs.when(
    data: (AppPreferences p) {
      if (!p.termsAccepted) return '/terms';
      if (p.appVersion != AppConfig.version && p.patchNotesOptOut == false) {
        return '/patch-notes';
      }
      return AppRoute.home.path;
    },
    loading: () => null, // Stay on splash screen while loading
    error: (_, __) => AppRoute.home.path, // Fallback to home on error
  );
}

/// Using the `go_router` package with a `ShellRoute` for the bottom navigation.
final GoRouter router = GoRouter(
  initialLocation: _splashInitialLocation,
  debugLogDiagnostics: false,
  redirect: _redirect,
  routes: [
    // Splash stub (shown while launch state loads on desktop platforms)
    // The splash screen watches the provider and navigates when ready.
    GoRoute(
      path: _splashInitialLocation,
      name: 'splash',
      builder: (context, state) => const _SplashScreen(),
    ),
    // Terms route (outside shell, full-screen with accept button)
    GoRoute(
      path: '/terms',
      name: 'terms',
      builder: (context, state) => TermsAcceptanceDialog(
        onAccepted: () => context.go(AppRoute.home.path),
      ),
    ),
    // Terms view route (read-only, for re-viewing from Menu)
    GoRoute(
      path: '/terms-view',
      name: 'terms-view',
      builder: (context, state) => const TermsScreen(),
    ),
    // Patch notes route (outside shell, full-screen)
    GoRoute(
      path: '/patch-notes',
      name: 'patch-notes',
      builder: (context, state) => PatchNotesDialog(
        onDismiss: () => context.go(AppRoute.home.path),
      ),
    ),
    // Feedback route (outside shell)
    GoRoute(
      path: '/feedback',
      name: 'feedback',
      builder: (context, state) => const FeedbackScreen(),
    ),
    // Info/About route (outside shell)
    GoRoute(
      path: '/info',
      name: 'info',
      builder: (context, state) => const InfoScreen(),
    ),
    // Reminder opt-out route (outside shell)
    GoRoute(
      path: '/reminder-settings',
      name: 'reminder-settings',
      builder: (context, state) => const ReminderSettingsScreen(),
    ),
    // Growth route (outside shell, reached from the menu — item 1 de v1.2)
    GoRoute(
      path: '/sync',
      // B3: no guard beyond the ones the shell already applies. The screen itself
      // starts on the consent question, so arriving here by any route cannot
      // activate the network feature.
      builder: (context, state) => const SyncScreen(),
    ),
    GoRoute(
      path: '/growth',
      name: 'growth',
      builder: (context, state) => const GrowthScreen(),
    ),
    ShellRoute(
      navigatorKey: shellNavigatorKey,
      builder: (context, state, child) {
        return AppShell(
          navigatorKey: shellNavigatorKey,
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: AppRoute.home.path,
          name: 'home',
          pageBuilder: (context, state) =>
              const MaterialPage(child: HomeScreen()),
        ),
        GoRoute(
          path: AppRoute.history.path,
          name: 'history',
          pageBuilder: (context, state) =>
              const MaterialPage(child: HistoryScreen()),
        ),
        GoRoute(
          path: AppRoute.menu.path,
          name: 'menu',
          pageBuilder: (context, state) =>
              const MaterialPage(child: MenuScreen()),
        ),
      ],
    ),
  ],

  /// Error page when the requested route does not exist.
  ///
  /// Title and action are localised (fr/en/es). The raw exception is never
  /// rendered: it is technical text that would leak internals and cannot be
  /// translated, so users only ever see the generic localised message.
  errorBuilder: (context, state) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              l.routerPageNotFoundTitle,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              l.routerGenericError,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go(AppRoute.home.path),
              child: Text(l.routerBackToHome),
            ),
          ],
        ),
      ),
    );
  },
);

/// A shell widget that displays the bottom navigation bar and the content of the current route.
///
/// Detects tab switches and dismisses any open modal bottom sheets
/// (event creation/editing dialogs) that would otherwise persist across
/// navigation changes. Uses the [navigatorKey] to access the shell-level
/// navigator where overlays are pushed.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.navigatorKey, required this.child, super.key});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// Tracks the last matched location to detect tab switches in build().
  String? _previousLocation;

  @override
  Widget build(BuildContext context) {
    final state = GoRouterState.of(context);
    final currentLocation = state.matchedLocation;
    final currentIndex = _routeIndexForPath(currentLocation);

    // Detect route change and dismiss any open overlays (dialogs, bottom sheets).
    if (_previousLocation != null && currentLocation != _previousLocation) {
      _previousLocation = currentLocation;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        // Use the shell navigator key to access the correct navigator where
        // showModalBottomSheet and showDialog push their overlay routes.
        final navigator = Navigator.of(widget.navigatorKey.currentContext!);
        // Pop overlay routes (dialogs, bottom sheets). We pop up to 5 times
        // which is enough for nested dialogs but won't pop the shell route.
        for (var i = 0; i < 5; i++) {
          if (navigator.canPop()) navigator.pop();
        }
      });
    }
    _previousLocation ??= currentLocation;

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: _BottomNav(
        currentIndex: currentIndex,
        onTap: (index) {
          context.go(AppRoute.values[index].path);
        },
      ),
    );
  }
}

/// Bottom navigation widget.
class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      type: BottomNavigationBarType.fixed,
      items: [
        BottomNavigationBarItem(
          key: const ValueKey('home-tab'),
          icon: const Icon(Icons.home_outlined),
          activeIcon: const Icon(Icons.home),
          label: l.navHome,
        ),
        BottomNavigationBarItem(
          key: const ValueKey('history-tab'),
          icon: const Icon(Icons.history_outlined),
          activeIcon: const Icon(Icons.history),
          label: l.navHistory,
        ),
        BottomNavigationBarItem(
          key: const ValueKey('menu-tab'),
          icon: const Icon(Icons.settings_outlined),
          activeIcon: const Icon(Icons.settings),
          label: l.navMenu,
        ),
      ],
    );
  }
}

/// Minimal white splash screen shown on desktop platforms while launch state loads.
///
/// On iOS/Android the native splash screen covers this window, but on desktop
/// platforms (macOS, Windows, Linux) we need a placeholder to prevent showing
/// home/history/menu before the redirect callback resolves.
///
/// Watches [appPreferencesProvider] and navigates to the correct route
/// once preferences are loaded. This ensures the redirect works even when
/// the provider resolves asynchronously (e.g., in tests).
class _SplashScreen extends ConsumerWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);

    return prefs.when(
      data: (AppPreferences p) {
        // Navigate to the correct route once preferences are loaded.
        // Use addPostFrameCallback to avoid navigating during build.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!p.termsAccepted) {
            context.go('/terms');
          } else if (p.appVersion != AppConfig.version &&
              p.patchNotesOptOut == false) {
            context.go('/patch-notes');
          } else {
            context.go(AppRoute.home.path);
          }
        });

        return const Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
      loading: () => const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(),
        ),
      ),
      error: (_, __) {
        // Fallback to home on error.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          context.go(AppRoute.home.path);
        });

        return const Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
