/// The pairing host's QR card (QR pairing plan D-3, D-6): the code the joiner
/// scans, and — beside it, in large text — the address the parents compare.
///
/// The address is the endpoint authentication (D-6): the six-digit SAS proves
/// the key, but only the parents' eyes prove they reached the right device, so
/// the address is rendered as large as the code beside it. Several candidate
/// addresses (D-4) mean a picker, never a guess; none means the phone says so
/// and never claims a network it does not have.
///
/// Own file: `sync_screen.dart` sits at the size ratchet, and the QR rendering
/// is a whole card of its own.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../../../../core/theme.dart';
import '../../domain/qr_payload.dart';
import '../providers/sync_providers.dart';

/// The QR side, in logical pixels: big enough to scan at arm's length on a
/// Small_Phone, small enough to leave room for the address beside it (D-6).
const double _qrSide = 180;

/// Renders the pairing window's QR and the address beside it, off
/// [FlowListening] — the nonce, the bound port and the candidate addresses the
/// session carries.
class PairingQrPanel extends ConsumerStatefulWidget {
  const PairingQrPanel({required this.flow, super.key});

  /// The listening state the session reported (D-3).
  final FlowListening flow;

  @override
  ConsumerState<PairingQrPanel> createState() => _PairingQrPanelState();
}

class _PairingQrPanelState extends ConsumerState<PairingQrPanel> {
  /// The candidate the picker selected, when there were several (D-4).
  String? _selectedAddress;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final theme = Theme.of(context);
    final addresses = widget.flow.addresses;

    if (addresses.isEmpty) {
      // NoAddress (D-4): say so, and never claim a network the phone lacks.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.syncQrNoAddress,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppTheme.spacingMd),
          TextButton(
            onPressed: () =>
                ref.read(syncSessionControllerProvider.notifier).stop(),
            child: Text(l.cancel),
          ),
        ],
      );
    }

    final selected = _resolvedAddress(addresses);
    final payload = encodeQrPayload(
      host: selected,
      port: widget.flow.port,
      windowNonce: widget.flow.nonce,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (addresses.length > 1) ...[
          // D-4: several candidates remain — a picker, never a guess.
          Text(l.syncQrPickAddress, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppTheme.spacingSm),
          DropdownButton<String>(
            value: selected,
            onChanged: (value) {
              if (value != null) setState(() => _selectedAddress = value);
            },
            items: [
              for (final address in addresses)
                DropdownMenuItem(value: address, child: Text(address)),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMd),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingSm),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppTheme.spacingSm),
              ),
              child: QrImageView(
                data: payload,
                version: QrVersions.auto,
                size: _qrSide,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(width: AppTheme.spacingLg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The address the parents compare against the joiner's
                  // screen (D-6) — large text, beside the code.
                  Text(
                    selected,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  Text(
                    l.syncScanCompareAddress,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        TextButton(
          onPressed: () =>
              ref.read(syncSessionControllerProvider.notifier).stop(),
          child: Text(l.cancel),
        ),
      ],
    );
  }

  /// The picker's selection if it is still a candidate, else the first one.
  String _resolvedAddress(List<String> addresses) {
    final selected = _selectedAddress;
    if (selected != null && addresses.contains(selected)) return selected;
    return addresses.first;
  }
}
