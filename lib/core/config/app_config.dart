/// Application configuration constants.
class AppConfig {
  AppConfig._();

  /// The app's display version (e.g. '1.1.0').
  ///
  /// Must stay in sync with `version:` in `pubspec.yaml` (enforced in CI).
  /// Used to detect app updates for the patch-notes dialog and displayed
  /// on the About and feedback screens.
  static const String version = '1.5.0';

  /// The app's build number (e.g. 18) — the part after `+` in `pubspec.yaml`.
  ///
  /// Must stay in sync with the build part of `version:` in `pubspec.yaml`
  /// (enforced in CI, alongside [version]). Carried in the sync hello so a peer
  /// can attest which build it runs. **Not a parity gate**: store pipelines
  /// number builds differently (Play installs the pubspec number, App Store
  /// Connect assigns its own), so two phones on identical code can legitimately
  /// report different build numbers. The parity gate is [version].
  static const int buildNumber = 18;

  /// Contact email for bug reports and feature requests.
  static const String contactEmail = 'support@pvj.io';

  /// GitHub repository URL for issue tracking.
  static const String githubIssuesUrl =
      'https://github.com/pierou/mamadera/issues/new';
}
