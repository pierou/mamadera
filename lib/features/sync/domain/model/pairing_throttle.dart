import 'sync_limits.dart';

/// A rolling-window counter of pairing attempts, the defence [SyncLimits]
/// documents but nothing enforced until now.
///
/// The threat it answers is not decryption — commit-then-reveal already killed
/// the code-grind — it is **nuisance**: an on-path attacker that connects to an
/// open pairing port over and over, putting a new six-digit code in front of the
/// parent every few seconds until one of them, tired or confused, taps the wrong
/// button. The window is per device and lives in memory only: closing the app
/// resets it, which is fine, because the window it protects is minutes long.
///
/// Not a security boundary and never documented as one. The boundary is the
/// human comparison (D-B3); this only makes the comparison a finite task.
class PairingThrottle {
  PairingThrottle({
    this.maxPerWindow = SyncLimits.maxPairingAttemptsPerMinute,
    this.window = const Duration(minutes: 1),
  });

  /// Attempts allowed inside [window] before [tryAcquire] starts refusing.
  final int maxPerWindow;

  /// The length of the rolling window.
  final Duration window;

  final List<DateTime> _stamps = <DateTime>[];

  /// Records an attempt and reports whether one is still allowed.
  ///
  /// Returns `false` — and records nothing — when the window is already full,
  /// so a refused attempt does not push the refusal further out.
  bool tryAcquire([DateTime? now]) {
    final moment = now ?? DateTime.now();
    _stamps.removeWhere((stamp) => moment.difference(stamp) > window);
    if (_stamps.length >= maxPerWindow) return false;
    _stamps.add(moment);
    return true;
  }

  /// Attempts recorded in the current window — for logs and tests, never for a
  /// decision the parent can see.
  int get recentAttempts => _stamps.length;
}
