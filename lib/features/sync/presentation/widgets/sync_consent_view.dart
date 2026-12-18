/// The consent screen: what the feature is about to make possible, in words, before
/// the first packet of anything.
///
/// Own file: `sync_screen.dart` sits at the size ratchet, and the consent card
/// is the whole of what an unactivated parent can interact with.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../../../../core/theme.dart';
import '../../../../core/widgets/show_feedback.dart';
import '../providers/sync_providers.dart';

class SyncConsentView extends ConsumerWidget {
  const SyncConsentView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      children: [
        Icon(
          Icons.phone_android_rounded,
          size: 48,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: AppTheme.spacingMd),
        Text(
          l.syncConsentTitle,
          textAlign: TextAlign.center,
          style:
              theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppTheme.spacingLg),
        Text(l.syncConsentLead, style: theme.textTheme.bodyMedium),
        const SizedBox(height: AppTheme.spacingLg),
        for (final point in <(IconData, String)>[
          (Icons.wifi_rounded, l.syncConsentPointNetwork),
          (Icons.lock_rounded, l.syncConsentPointEncrypted),
          (Icons.touch_app_rounded, l.syncConsentPointManual),
          (Icons.help_rounded, l.syncConsentPointCode),
          (Icons.merge_rounded, l.syncConsentPointReview),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(point.$1, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: Text(point.$2, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppTheme.spacingSm),
        Text(
          l.syncConsentPointOff,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppTheme.spacingXl),
        FilledButton.icon(
          onPressed: () async {
            await enableSync(ref);
            if (context.mounted) showFeedback(context, l.syncEnabledToast);
          },
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(l.syncConsentEnable),
        ),
        const SizedBox(height: AppTheme.spacingSm),
        TextButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}
