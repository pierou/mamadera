/// One paired device: its name, when it last came through, and the two things a
/// parent can do with it.
///
/// Own file: `sync_screen.dart` sits at the size ratchet, and the tile carries a
/// peer's whole ceremony — dialling the stored endpoint, the legacy sweep, and
/// both confirmations.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../../../../core/theme.dart';
import '../../../../core/widgets/show_feedback.dart';
import '../../domain/model/peer_pairing.dart';
import '../../domain/repositories/sync_repository.dart';
import '../providers/sync_providers.dart';

class SyncPeerTile extends ConsumerWidget {
  const SyncPeerTile({
    required this.peer,
    required this.busy,
    this.blockedAt,
    super.key,
  });

  final PeerPairing peer;
  final bool busy;

  /// When auto-sync stopped dialling this peer (§2), as the `pairedAtUtc` of
  /// the record it was blocked against. A re-pair mints a new stamp, which is
  /// what un-blocks the tile — the comparison happens here so the banner
  /// clears without waiting for the next auto-sync arm.
  final DateTime? blockedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final theme = Theme.of(context);
    final blocked = blockedAt != null && blockedAt == peer.pairedAtUtc;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.devices_rounded),
      title: Text(peer.label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            peer.lastSyncUtc == null
                ? l.syncPeerNeverSynced
                : l.syncPeerLastSynced(_format(context, peer.lastSyncUtc!)),
            style: theme.textTheme.bodySmall,
          ),
          // §2: the peer stopped answering; auto-sync stopped dialling it and
          // the way out is the parent's — re-pair or remove (the button below).
          if (blocked)
            Padding(
              padding: const EdgeInsets.only(top: AppTheme.spacingXs),
              child: Text(
                l.syncPeerUnreachable,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l.syncPeerRevoke,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: busy ? null : () => _revoke(context, ref),
          ),
          FilledButton.tonal(
            onPressed: busy ? null : () => _sync(context, ref),
            child: Text(l.syncPeerSync),
          ),
        ],
      ),
    );
  }

  /// Day/month/year and 24-hour time, built here rather than through
  /// `DateLocalization`: that helper exists for event rows, and a pairing stamp
  /// does not warrant coupling this screen to it.
  static String _format(BuildContext context, DateTime utc) {
    final local = utc.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    final date = '${two(local.day)}/${two(local.month)}/${local.year}';
    final time = '${two(local.hour)}:${two(local.minute)}';
    return context.l.syncTimestamp(date, time);
  }

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final pairings = ref.read(pairingRepositoryProvider);
    final identity = await pairings.identity();
    final repository = ref.read(syncRepositoryProvider);
    final controller = ref.read(syncSessionControllerProvider.notifier);

    // Which side listens is decided from the two device ids, so both phones compute
    // the same answer and neither waits for the other in vain.
    final host = repository.shouldHost(peer, identity);
    if (host) {
      await controller.startSync(peer: peer, host: true);
      return;
    }

    // D-8: dial the stored endpoint when there is one. The multicast sweep stays
    // only as the fallback for pairings with no endpoint (legacy, made on a
    // multicast-capable network) — there it is the status quo, untouched.
    final stored = peer.endpoint;
    if (stored != null) {
      await controller.startSync(
        peer: peer,
        host: false,
        endpoint: SyncEndpoint(host: stored.host, port: stored.port),
      );
      return;
    }

    final endpoints = await controller.browse();
    if (endpoints.isEmpty) {
      if (context.mounted) showError(context, l.syncNoPeersFound);
      return;
    }
    final endpoint = endpoints.first;
    await controller.startSync(
      peer: peer,
      host: false,
      endpoint: SyncEndpoint(host: endpoint.host, port: endpoint.port),
    );
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.syncPeerRevokeTitle(peer.label)),
        content: Text(l.syncPeerRevokeBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.syncPeerRevokeConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(pairingRepositoryProvider).revokePairing(peer.deviceId);
    ref.invalidate(syncStatusProvider);
    if (context.mounted) showFeedback(context, l.syncPeerRevokeDone);
  }
}
