import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../../../../core/providers/active_baby_provider.dart';
import '../../../../core/providers/any_baby_exists_provider.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/theme.dart';
import '../../../../features/baby/presentation/providers/baby_profile_providers.dart';
import '../../../../features/export/presentation/widgets/export_data_dialog.dart';
import '../../../../features/growth/presentation/providers/measurement_providers.dart';
import '../../../../features/history/presentation/providers/history_notifier.dart';
import '../../../../features/history/presentation/providers/history_repository_provider.dart';
import '../../../../features/home/presentation/providers/last_event_by_type_provider.dart';
import '../../../../features/home/presentation/providers/repository_provider.dart';
import '../../../../features/import/presentation/widgets/import_data_dialog.dart';
import '../../../../features/reminders/presentation/providers/reminder_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/menu_repository_provider.dart';
import '../widgets/baby_profile_section.dart';

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localeAsync = ref.watch(localeProvider);
    final currentLanguage = localeAsync.when(
      data: (pref) => pref.languageCode,
      loading: () => 'fr',
      error: (_, __) => 'fr',
    );

    final themeAsync = ref.watch(themeProvider);
    final currentThemeMode = themeAsync.when(
      data: (pref) => pref.mode,
      loading: () => 'system',
      error: (_, __) => 'system',
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.menuTitle),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingXl),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baby Profile Section
              const BabyProfileSection(),

              // Language Section
              const SizedBox(height: AppTheme.spacingXxl),
              Text(
                context.l.languageSectionTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              _buildLanguageTile(context, ref, 'fr', currentLanguage,
                  context.l.languageFrench),
              _buildLanguageTile(context, ref, 'en', currentLanguage,
                  context.l.languageEnglish),
              _buildLanguageTile(context, ref, 'es', currentLanguage,
                  context.l.languageSpanish),

              // Theme Section
              const SizedBox(height: AppTheme.spacingXxl),
              Text(
                context.l.themeSectionTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              _buildThemeTile(
                  context,
                  ref,
                  'system',
                  currentThemeMode,
                  Icons.brightness_auto_outlined,
                  Icons.brightness_1,
                  context.l.themeSystem),
              _buildThemeTile(
                  context,
                  ref,
                  'light',
                  currentThemeMode,
                  Icons.light_mode_outlined,
                  Icons.light_mode,
                  context.l.themeLight),
              _buildThemeTile(
                  context,
                  ref,
                  'dark',
                  currentThemeMode,
                  Icons.dark_mode_outlined,
                  Icons.dark_mode,
                  context.l.themeDark),

              // Reminders Section
              const SizedBox(height: AppTheme.spacingXxl),
              Text(
                context.l.reminderSettingsTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              ListTile(
                leading: const Icon(Icons.event_available_outlined),
                title: Text(context.l.reminderSettingsTile),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/reminder-settings'),
              ),

              // Growth Section
              const SizedBox(height: AppTheme.spacingXxl),
              Text(
                context.l.growthMenuTile,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              ListTile(
                leading: const Icon(Icons.straighten),
                title: Text(context.l.growthMenuTile),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/growth'),
              ),

              // Terms Section
              const SizedBox(height: AppTheme.spacingXxl),
              Text(
                context.l.termsTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(context.l.termsTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/terms-view'),
              ),

              // About Section
              const SizedBox(height: AppTheme.spacingXxl),
              Text(
                context.l.aboutSectionTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(context.l.aboutButtonTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/info'),
              ),

              // Support Section
              const SizedBox(height: AppTheme.spacingXxl),
              Text(
                context.l.supportSectionTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              ListTile(
                leading: const Icon(Icons.feedback_outlined),
                title: Text(context.l.feedbackButtonTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/feedback'),
              ),

              // Danger Zone
              const SizedBox(height: AppTheme.spacingXXXl),
              Text(
                context.l.dangerZoneTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              ListTile(
                leading: const Icon(Icons.upload_outlined),
                title: Text(context.l.exportDataTitle),
                subtitle: Text(context.l.exportDataDescription),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => const ExportDataDialog(),
                ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              _buildDangerTile(
                context: context,
                icon: Icons.settings_backup_restore,
                title: context.l.importDataTitle,
                description: context.l.importDataDescription,
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => const ImportDataDialog(),
                ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              // B3: the LAN entry point, a tile like any other — because the
              // consent question is asked **inside** the screen. The menu is not
              // the place a network feature turns itself on, and it is not the
              // place a parent first learns what that feature does.
              ListTile(
                leading: const Icon(Icons.devices_other_outlined),
                title: Text(context.l.menuTileSync),
                subtitle: Text(context.l.menuTileSyncHelp),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/sync'),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              _buildResetDatabaseTile(context, ref),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageTile(
    BuildContext context,
    WidgetRef ref,
    String code,
    String currentCode,
    String label,
  ) {
    final isSelected = code == currentCode;
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(isSelected ? Icons.language : Icons.language_outlined),
      title: Text(label),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: colorScheme.primary)
          : null,
      onTap: () async {
        await ref.read(localeProvider.notifier).setLocale(code);
        // B11: the tree is still built in the old locale here — the rebuild in
        // the target locale happens on the next frame, after this line. Resolve
        // the confirmation in the target locale directly; reading `context.l`
        // is exactly the bug.
        if (!context.mounted) return;
        final target = lookupAppLocalizations(Locale(code));
        _showSnackBar(context, target.languageChanged);
      },
    );
  }

  Widget _buildThemeTile(
    BuildContext context,
    WidgetRef ref,
    String mode,
    String currentMode,
    IconData outlinedIcon,
    IconData filledIcon,
    String label,
  ) {
    final isSelected = mode == currentMode;
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(isSelected ? filledIcon : outlinedIcon),
      title: Text(label),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: colorScheme.primary)
          : null,
      onTap: () async {
        await ref.read(themeProvider.notifier).setMode(mode);
        if (context.mounted) _showSnackBar(context, context.l.themeChanged);
      },
    );
  }

  Widget _buildResetDatabaseTile(BuildContext context, WidgetRef ref) =>
      _buildDangerTile(
        context: context,
        icon: Icons.warning_amber_rounded,
        title: context.l.resetDatabaseButton,
        description: context.l.resetDatabaseWarningDetail,
        onTap: () => _showResetDatabaseDialog(context, ref),
      );

  /// One tile in the danger zone: bordered in error colours, because both
  /// actions it offers replace or erase everything on the device.
  Widget _buildDangerTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: _dangerZoneDecoration(colorScheme),
          child: Row(
            children: [
              Icon(icon, color: colorScheme.error),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.error),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _dangerZoneDecoration(ColorScheme colorScheme) => BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.2),
        border: Border.all(color: colorScheme.errorContainer, width: 1.5),
        borderRadius: BorderRadius.circular(8),
      );

  Future<void> _showResetDatabaseDialog(
      BuildContext context, WidgetRef ref) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmTitle = context.l.resetDatabaseConfirm;
    final confirmContent = context.l.resetDatabaseWarningDetail;
    final confirmLabel = context.l.resetDatabaseButton;
    final cancelLabel = context.l.cancel;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(confirmTitle),
        content: Text(confirmContent),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(cancelLabel)),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: colorScheme.error),
              child: Text(confirmLabel)),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _performReset(context, ref);
    }
  }

  Future<void> _performReset(BuildContext context, WidgetRef ref) async {
    final successLabel = context.l.resetDatabaseSuccess;
    final errorLabel = context.l.resetDatabaseError;
    try {
      await ref.read(menuRepositoryProvider).resetDatabase();
      // Invalidation is MANDATORY, not cosmetic: resetDatabase() closes the
      // SQLite connection and deletes the file, but databaseProvider is a
      // keep-alive (non autoDispose) FutureProvider — without invalidating it,
      // Riverpod would keep handing out the *closed* database for the rest of
      // the session and every later query would throw "database is not open".
      // The whole dependent chain is discarded so a fresh database is built on
      // the next read and no screen can show pre-reset data.
      ref
        ..invalidate(databaseProvider)
        ..invalidate(trackingRepositoryProvider)
        ..invalidate(historyRepositoryProvider)
        ..invalidate(babyProfileRepositoryProvider)
        ..invalidate(remindersRepositoryProvider)
        ..invalidate(babyProfileProvider)
        ..invalidate(menuRepositoryProvider)
        ..invalidate(measurementRepositoryProvider)
        ..invalidate(measurementNotifierProvider)
        ..invalidate(activeBabyProvider)
        ..invalidate(babyProfileListProvider)
        ..invalidate(anyBabyExistsProvider)
        ..invalidate(historyNotifierProvider)
        ..invalidate(lastEventByTypeProvider)
        ..invalidate(reminderNotifierProvider);
      if (context.mounted) _showSnackBar(context, successLabel);
    } catch (e) {
      if (context.mounted) {
        _showSnackBar(context, errorLabel(e.toString()), isError: true);
      }
    }
  }

  void _showSnackBar(BuildContext context, String message,
      {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
