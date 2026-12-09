import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../providers/auto_sync_providers.dart';
import '../providers/sync_providers.dart';

/// The Phase B.5 switch (D-AT3): automatic exchange, in the sync settings,
/// beside the master consent — never a mode of it.
///
/// Off by default, and the flag is force-cleared when the master consent goes
/// off ([disableAndReset] does that). The subtitle carries the honest promise:
/// automatic *exchange* while both phones are in use; the merge is still a
/// human decision (D-AT2a).
class AutoSyncSwitchTile extends ConsumerWidget {
  const AutoSyncSwitchTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final auto = ref.watch(autoSyncEnabledProvider);

    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l.syncAutoTitle),
      subtitle: Text(
        l.syncAutoSubtitle,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      // Until the flag is readable the switch shows off and refuses: the safe
      // direction, same as every unreadable flag in this feature.
      value: auto.value ?? false,
      onChanged: auto.hasValue ? (value) => _toggle(ref, value) : null,
    );
  }

  Future<void> _toggle(WidgetRef ref, bool enabled) async {
    await ref
        .read(pairingRepositoryProvider)
        .setAutoSyncEnabled(enabled: enabled);
    ref.invalidate(autoSyncEnabledProvider);
    // Arm (or disarm) the debounce on the tap, not on the next app start.
    await ref.read(autoSyncProvider.notifier).applyAutoFlag(enabled: enabled);
  }
}
