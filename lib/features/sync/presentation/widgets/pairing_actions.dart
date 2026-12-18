/// The two ways to start a pairing, and — once the parent is the caller — the list
/// of phones the discovery window found.
///
/// Own file: `sync_screen.dart` sits at the size ratchet, and this widget owns
/// the search state and the scan sheet of its own.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../../../../core/theme.dart';
import '../../domain/model/discovered_peer.dart';
import '../../domain/repositories/sync_repository.dart';
import '../providers/sync_providers.dart';
import 'qr_scan_panel.dart';

class PairingActions extends ConsumerStatefulWidget {
  const PairingActions({required this.busy, super.key});

  final bool busy;

  @override
  ConsumerState<PairingActions> createState() => _PairingActionsState();
}

class _PairingActionsState extends ConsumerState<PairingActions> {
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
