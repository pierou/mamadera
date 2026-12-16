import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../../../../core/theme.dart';
import '../../../../core/widgets/show_feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../import/presentation/widgets/import_data_dialog.dart';
import '../../domain/model/discovered_peer.dart';
import '../../domain/model/peer_pairing.dart';
import '../../domain/model/sync_failure.dart';
import '../../domain/model/sync_session.dart';
import '../../domain/repositories/sync_repository.dart';
import '../providers/auto_sync_providers.dart';
import '../providers/sync_providers.dart';
import '../widgets/auto_sync_switch_tile.dart';
import '../widgets/pairing_qr_panel.dart';
import '../widgets/qr_scan_panel.dart';

/// Options → Sync devices: the consent screen, the paired devices, and the whole
/// pairing and transfer ceremony (B3).
///
/// Three things about this screen are load-bearing, and are the reason it looks
/// busier than a settings page:
///
/// * **The feature is off when this screen is opened**, until the parent says yes
///   to the consent card. Before that word there is no socket, no beacon, no
///   listener — the repository returns `null` for every entry point, and the guard
///   test fails the build if that ever stops being true.
/// * **The code is shown, not entered.** The parent reads six digits on two phones
///   and answers a yes/no question; there is nothing to type at 3 a.m., and a
///   mistyped code would look like an attack.
/// * **Nothing is merged by the session.** A received document goes to the same
///   [ImportDataDialog] a file goes to. This screen never writes to the database.
class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.syncScreenTitle),
        centerTitle: true,
      ),
      body: status.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          // Never the raw exception on screen (the app's confidentiality policy):
          // this screen can fail on secure storage, whose messages name the
          // keystore and the key alias.
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingXl),
            child: Text(
              context.l.syncStorageUnavailable,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
        data: (data) =>
            data.enabled ? _EnabledView(status: data) : const _ConsentView(),
      ),
    );
  }
}

/// The consent screen: what the feature is about to make possible, in words, before
/// the first packet of anything.
class _ConsentView extends ConsumerWidget {
  const _ConsentView();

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

/// Everything after consent: this device, the paired devices, pairing, transfers.
class _EnabledView extends ConsumerWidget {
  const _EnabledView({required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final theme = Theme.of(context);
    final flow = ref.watch(syncSessionControllerProvider);
    // §2's surfaced set: peers auto-sync has stopped dialling. The tile shows
    // « the other device isn't answering » on those, until the parent acts.
    final blockedPeers = ref.watch(autoSyncProvider);

    return ListView(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      children: [
        if (flow is! FlowIdle) _FlowCard(flow: flow),
        _SectionHeader(
          title: l.syncThisDeviceTitle,
          description: l.syncThisDeviceDescription,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.smartphone_rounded),
          title: Text(status.identity.label),
          subtitle: Text(
            // First four pairs of the id: enough to tell two installs apart in a
            // bug report, short enough for the tile, and a value that means
            // nothing to anyone who is not holding this phone.
            l.syncThisDeviceHelp(status.identity.deviceId.substring(0, 8)),
            style: theme.textTheme.bodySmall,
          ),
          trailing: TextButton(
            onPressed: () => _rename(context, ref),
            child: Text(l.syncRenameAction),
          ),
        ),
        _SectionHeader(
          title: l.syncPairedTitle,
          description: l.syncPairedDescription,
        ),
        if (status.peers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
            child: Text(
              l.syncPairedEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final peer in status.peers)
            _PeerTile(
              peer: peer,
              busy: _flowIsBusy(flow),
              blockedAt: blockedPeers[peer.deviceId],
            ),
        // Phase B.5: the automatic-exchange switch (D-AT3), beside the pairings
        // it acts on. Own file so this screen stays a list of sections.
        const AutoSyncSwitchTile(),
        const SizedBox(height: AppTheme.spacingLg),
        _SectionHeader(
          title: l.syncPairNewTitle,
          description: l.syncPairNewDescription,
        ),
        _PairingActions(busy: _flowIsBusy(flow)),
        const SizedBox(height: AppTheme.spacingXxl),
        TextButton.icon(
          onPressed: () => _turnOff(context, ref),
          icon: const Icon(Icons.link_off_rounded, size: 18),
          label: Text(l.syncTurnOffAction),
        ),
        const SizedBox(height: AppTheme.spacingXl),
      ],
    );
  }

  bool _flowIsBusy(SyncFlowState flow) =>
      flow is FlowStarting ||
      flow is FlowListening ||
      flow is FlowWaitingForPeer ||
      flow is FlowNeedsCode ||
      flow is FlowExchanging;

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final controller = TextEditingController(text: status.identity.label);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.syncRenameTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(hintText: l.syncRenameHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(l.syncRenameConfirm),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(pairingRepositoryProvider).setDeviceLabel(name);
    ref.invalidate(syncStatusProvider);
  }

  Future<void> _turnOff(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.syncTurnOffTitle),
        content: Text(l.syncTurnOffBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.syncTurnOffConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(syncSessionControllerProvider.notifier).stop();
    await disableAndReset(ref);
    if (context.mounted) showFeedback(context, l.syncTurnOffDone);
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppTheme.spacingXxl,
        bottom: AppTheme.spacingSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingXs),
          Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The one card that says what the session is doing right now.
class _FlowCard extends ConsumerWidget {
  const _FlowCard({required this.flow});

  final SyncFlowState flow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final flow = this.flow;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: switch (flow) {
          FlowStarting(:final hosting) => _Busy(
              label: hosting ? l.syncWaitingForPeer : l.syncConnecting,
            ),
          FlowWaitingForPeer() => _Busy(label: l.syncWaitingForPeer),
          // The QR and the address beside it (QR pairing plan D-3/D-6): the
          // window's code, rendered from the state the session carries.
          FlowListening() => PairingQrPanel(flow: flow),
          FlowNeedsCode(:final shortCode, :final peerLabel) => _CodePanel(
              shortCode: shortCode,
              peerLabel: peerLabel.isEmpty ? l.syncUnknownDevice : peerLabel,
            ),
          FlowExchanging(:final sentBytes, :final receivedBytes) => _Busy(
              label: receivedBytes != null
                  ? l.syncReceivingBytes(_humanBytes(receivedBytes))
                  : (sentBytes != null
                      ? l.syncSendingBytes(_humanBytes(sentBytes))
                      : l.syncExchanging),
            ),
          FlowPeerReady(:final documentJson) =>
            _ReviewPanel(documentJson: documentJson),
          FlowDone(:final outcome) => _ResultPanel(
              message: outcome == SyncSessionOutcome.paired
                  ? l.syncDonePaired
                  : (outcome == SyncSessionOutcome.nothingNew
                      ? l.syncDoneNothingNew
                      : l.syncDoneMerged),
              isError: false,
            ),
          FlowFailed(:final reason, :final peerDeviceId) => _ResultPanel(
              message: _failureMessage(l, reason),
              isError: true,
              // §2's revocation half: the peer's key no longer matches — it
              // revoked or reset — so the way out is removing the local
              // pairing, not looping on a dead key.
              revokablePeerDeviceId: reason == SyncFailureReason.authenticationFailed
                  ? peerDeviceId
                  : null,
            ),
          FlowIdle() => const SizedBox.shrink(),
        },
      ),
    );
  }

  /// One sentence per reason, in the parent's language.
  ///
  /// The session's `rejection` detail is deliberately **not** shown: it is a wire
  /// token (`unknownDevice`, `versionMismatch`) meant for the log, and a French
  /// screen ending in `unknownDevice` teaches a parent nothing they can act on.
  static String _failureMessage(AppLocalizations l, SyncFailureReason reason) =>
      switch (reason) {
        SyncFailureReason.codeDeclined => l.syncFailedCodeDeclined,
        SyncFailureReason.peerRejected => l.syncFailedPeerRejected,
        SyncFailureReason.authenticationFailed => l.syncFailedAuthentication,
        SyncFailureReason.malformedPublicKey => l.syncFailedAuthentication,
        SyncFailureReason.replayRejected => l.syncFailedReplay,
        SyncFailureReason.pairingExpired => l.syncFailedExpired,
        SyncFailureReason.windowNonceExpired => l.syncFailedWindowNonceExpired,
        SyncFailureReason.unsupportedVersion => l.syncFailedVersion,
        SyncFailureReason.payloadTooLarge => l.syncFailedTooLarge,
        SyncFailureReason.malformedMessage => l.syncFailedMalformed,
        SyncFailureReason.transportFailed => l.syncFailedTransport,
        SyncFailureReason.endpointRefused => l.syncFailedEndpointRefused,
        SyncFailureReason.rateLimited => l.syncFailedRateLimited,
        SyncFailureReason.cancelled => l.syncFailedCancelled,
      };
}

class _Busy extends ConsumerWidget {
  const _Busy({required this.label});

  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return Column(
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: AppTheme.spacingMd),
        Text(label, textAlign: TextAlign.center),
        const SizedBox(height: AppTheme.spacingSm),
        TextButton(
          onPressed: () =>
              ref.read(syncSessionControllerProvider.notifier).stop(),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}

/// The six digits, the peer's own name for itself, and the one question.
///
/// The code is **displayed on both phones and answered, never typed**: a mistyped
/// code would look exactly like an attack, and this screen has a better use for a
/// parent's attention at 3 a.m. The confirm button is what stores a pairing —
/// before it, the session holds nothing but the transcript of a conversation with a
/// stranger.
class _CodePanel extends ConsumerWidget {
  const _CodePanel({required this.shortCode, required this.peerLabel});

  final String shortCode;
  final String peerLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final theme = Theme.of(context);
    final grouped = '${shortCode.substring(0, 3)} ${shortCode.substring(3)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The question never leans on the peer's name: it arrives in the clear,
        // before any key exists, and a relay copies the real phone's name
        // verbatim. The name is shown below, and labelled as a claim.
        Text(
          l.syncCodeQuestion(l.syncUnknownDevice),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppTheme.spacingMd),
        Text(
          grouped,
          textAlign: TextAlign.center,
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 6,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: AppTheme.spacingSm),
        Text(
          l.syncCodeUnverifiedName(peerLabel),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppTheme.spacingSm),
        Text(
          l.syncCodeHelp,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppTheme.spacingLg),
        FilledButton(
          onPressed: () =>
              ref.read(syncSessionControllerProvider.notifier).confirmCode(),
          child: Text(l.syncCodeMatch),
        ),
        const SizedBox(height: AppTheme.spacingSm),
        OutlinedButton(
          onPressed: () =>
              ref.read(syncSessionControllerProvider.notifier).declineCode(),
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
          ),
          child: Text(l.syncCodeNoMatch),
        ),
      ],
    );
  }
}

/// The handoff: the peer's document is in memory, and the only button here opens
/// the **shipped** import review. No merge UI is written twice.
class _ReviewPanel extends ConsumerWidget {
  const _ReviewPanel({required this.documentJson});

  final String documentJson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.inbox_rounded, color: theme.colorScheme.primary),
        const SizedBox(height: AppTheme.spacingMd),
        Text(
          l.syncPeerReady,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppTheme.spacingSm),
        Text(
          l.syncPeerReadyHelp,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppTheme.spacingLg),
        FilledButton.icon(
          onPressed: () async {
            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => ImportDataDialog(peerDocumentJson: documentJson),
            );
            ref.read(syncSessionControllerProvider.notifier).acknowledge();
          },
          icon: const Icon(Icons.merge_rounded),
          label: Text(l.syncReviewButton),
        ),
        const SizedBox(height: AppTheme.spacingSm),
        TextButton(
          onPressed: () =>
              ref.read(syncSessionControllerProvider.notifier).stop(),
          child: Text(l.syncDiscardButton),
        ),
      ],
    );
  }
}

/// A terminal outcome, in one sentence, with the way back.
class _ResultPanel extends ConsumerWidget {
  const _ResultPanel({
    required this.message,
    required this.isError,
    this.revokablePeerDeviceId,
  });

  final String message;
  final bool isError;

  /// The pairing this failure is about, when removing it is the way out (§2):
  /// set only for `authenticationFailed` — the peer revoked or reset, and a
  /// dead key is not a retry.
  final String? revokablePeerDeviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final theme = Theme.of(context);
    final revokableDeviceId = revokablePeerDeviceId;

    return Column(
      children: [
        Icon(
          isError
              ? Icons.error_outline_rounded
              : Icons.check_circle_outline_rounded,
          color: isError ? theme.colorScheme.error : theme.colorScheme.primary,
        ),
        const SizedBox(height: AppTheme.spacingMd),
        Text(message, textAlign: TextAlign.center),
        if (revokableDeviceId != null) ...[
          const SizedBox(height: AppTheme.spacingSm),
          OutlinedButton(
            onPressed: () => _revokePairing(context, ref, revokableDeviceId),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            child: Text(l.syncAuthRemoveAction),
          ),
        ],
        const SizedBox(height: AppTheme.spacingMd),
        TextButton(
          onPressed: () =>
              ref.read(syncSessionControllerProvider.notifier).acknowledge(),
          child: Text(l.close),
        ),
      ],
    );
  }

  /// §2's revocation half: the other device no longer recognizes this
  /// pairing, so the local record is removed — with a confirmation first,
  /// like every revoke. Revocation stays local-only (D-B4); the peer
  /// discovers it through the failure, not a wire signal.
  Future<void> _revokePairing(
    BuildContext context,
    WidgetRef ref,
    String deviceId,
  ) async {
    final l = context.l;
    final status = await ref.read(syncStatusProvider.future);
    if (!context.mounted) return;
    final peers =
        status.peers.where((peer) => peer.deviceId == deviceId).toList();
    final label = peers.isEmpty ? l.syncUnknownDevice : peers.first.label;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.syncPeerRevokeTitle(label)),
        content: Text(l.syncAuthRevokedHint),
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
    await ref.read(pairingRepositoryProvider).revokePairing(deviceId);
    ref.invalidate(syncStatusProvider);
    ref.read(syncSessionControllerProvider.notifier).acknowledge();
    if (context.mounted) showFeedback(context, l.syncPeerRevokeDone);
  }
}

/// One paired device: its name, when it last came through, and the two things a
/// parent can do with it.
/// Kilobytes, because « sending 148392 » is not a sentence a parent can read.
String _humanBytes(int bytes) =>
    bytes < 1024 ? '$bytes o' : '${(bytes / 1024).ceil()} Ko';

class _PeerTile extends ConsumerWidget {
  const _PeerTile({
    required this.peer,
    required this.busy,
    this.blockedAt,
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

/// The two ways to start a pairing, and — once the parent is the caller — the list
/// of phones the discovery window found.
class _PairingActions extends ConsumerStatefulWidget {
  const _PairingActions({required this.busy});

  final bool busy;

  @override
  ConsumerState<_PairingActions> createState() => _PairingActionsState();
}

class _PairingActionsState extends ConsumerState<_PairingActions> {
  bool _searching = false;
  List<DiscoveredPeer> _found = const <DiscoveredPeer>[];
  bool _searched = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final theme = Theme.of(context);
    final busy = widget.busy || _searching;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.syncPairInstruction,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppTheme.spacingMd),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () => ref
                  .read(syncSessionControllerProvider.notifier)
                  .startPairing(host: true),
          icon: const Icon(Icons.hourglass_empty_rounded),
          label: Text(l.syncPairWait),
        ),
        const SizedBox(height: AppTheme.spacingSm),
        // The joiner's camera entry point (QR pairing plan D-6): consent, one
        // frame, the parsed address, and an explicit tap before anything dials.
        FilledButton.tonalIcon(
          onPressed: busy ? null : () => _showScanSheet(context),
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: Text(l.syncScanButton),
        ),
        const SizedBox(height: AppTheme.spacingSm),
        FilledButton.icon(
          onPressed: busy ? null : _search,
          icon: const Icon(Icons.radar_rounded),
          label: Text(_searched ? l.syncPairRescan : l.syncPairSearch),
        ),
        if (_searched && _found.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppTheme.spacingMd),
            child: Text(
              l.syncNoPeersFound,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final peer in _found)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.wifi_rounded),
            title: Text(peer.host),
            subtitle: Text(
              l.syncPeerAddress(peer.host, peer.port),
              style: theme.textTheme.bodySmall,
            ),
            trailing: FilledButton.tonal(
              onPressed: busy
                  ? null
                  : () => ref
                      .read(syncSessionControllerProvider.notifier)
                      .startPairing(
                        host: false,
                        endpoint:
                            SyncEndpoint(host: peer.host, port: peer.port),
                      ),
              child: Text(l.syncPairWithThisDevice),
            ),
          ),
      ],
    );
  }

  Future<void> _search() async {
    setState(() => _searching = true);
    final found =
        await ref.read(syncSessionControllerProvider.notifier).browse();
    if (!mounted) return;
    setState(() {
      _found = found;
      _searched = true;
      _searching = false;
    });
  }

  /// The scan flow lives in its own sheet: the screen keeps its size ratchet,
  /// and the sheet owns the consent → decode → explicit-tap sequence.
  Future<void> _showScanSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const QrScanPanel(),
    );
  }
}
