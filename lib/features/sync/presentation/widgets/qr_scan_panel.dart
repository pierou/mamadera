/// The pairing joiner's scan flow (QR pairing plan D-6): consent → camera →
/// decode → parsed address → explicit tap.
///
/// A scanned image must never be a remote-triggered outbound connect: the
/// parsed address is shown, the parents compare it with the host's screen, and
/// only an explicit tap starts [SyncSessionController.startPairing] — with the
/// scanned window nonce echoed back so the host can prove the code belongs to
/// its current window (D-2).
///
/// Own file: `sync_screen.dart` sits at the size ratchet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../../../../core/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/model/sync_failure.dart';
import '../../domain/qr_payload.dart';
import '../../domain/repositories/sync_repository.dart';
import '../providers/sync_providers.dart';
import '../qr_scan_source.dart';

/// Where the scan flow is, as the panel renders it.
sealed class ScanStage {
  const ScanStage();
}

/// Nothing captured yet; the scan button is the way in.
class ScanStageIdle extends ScanStage {
  const ScanStageIdle();
}

/// The camera could not be opened — permission refused or no camera.
class ScanStageDenied extends ScanStage {
  const ScanStageDenied();
}

/// A code was read, but [parseQrPayload] refused it. [reason] decides the
/// sentence: "that is not a Mamadera code", "not on the same Wi-Fi network".
class ScanStageRejected extends ScanStage {
  const ScanStageRejected({required this.reason});

  final SyncFailureReason reason;
}

/// A code was read and parsed; the address is on screen and the only button
/// that dials is the explicit one (D-6).
class ScanStageScanned extends ScanStage {
  const ScanStageScanned({required this.endpoint});

  final ScannedEndpoint endpoint;
}

/// The joiner's camera entry point: one button, one consent, one frame.
class QrScanPanel extends ConsumerStatefulWidget {
  const QrScanPanel({super.key});

  @override
  ConsumerState<QrScanPanel> createState() => _QrScanPanelState();
}

class _QrScanPanelState extends ConsumerState<QrScanPanel> {
  ScanStage _stage = const ScanStageIdle();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingXl),
      child: switch (_stage) {
        ScanStageIdle() => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: _scan,
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: Text(l.syncScanButton),
                ),
              ],
            ),
        ScanStageDenied() => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.syncScanCameraDenied,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppTheme.spacingMd),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.close),
                ),
              ],
            ),
        ScanStageRejected(:final reason) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _rejectionMessage(l, reason),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppTheme.spacingMd),
                FilledButton.icon(
                  onPressed: _scan,
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: Text(l.syncScanRescan),
                ),
                const SizedBox(height: AppTheme.spacingSm),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.cancel),
                ),
              ],
            ),
        ScanStageScanned(:final endpoint) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The parsed address, in the same large text the host shows —
                // the parents compare the two before the tap (D-6).
                Text(
                  endpoint.host,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppTheme.spacingSm),
                Text(
                  l.syncScanCompareAddress,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                FilledButton(
                  onPressed: _join,
                  child: Text(l.syncScanConnect),
                ),
                const SizedBox(height: AppTheme.spacingSm),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.cancel),
                ),
              ],
            ),
      },
    );
  }

  /// Consent first, then one camera frame, then the parse. The consent
  /// explanation precedes every camera use — the app holds no camera state
  /// between scans, and the system camera is the one-shot capture activity.
  Future<void> _scan() async {
    final l = context.l;
    final consent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.syncScanConsentTitle),
        content: Text(l.syncScanConsentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.syncScanConsentContinue),
          ),
        ],
      ),
    );
    if (consent != true || !mounted) return;

    final result = await ref.read(cameraScanProvider)();
    if (!mounted) return;
    switch (result) {
      case CameraScanCancelled():
        // Backed out, or nothing readable: stay on the scan button.
        break;
      case CameraScanDenied():
        setState(() => _stage = const ScanStageDenied());
      case CameraScanPayload(:final payload):
        try {
          final endpoint = parseQrPayload(payload);
          setState(() => _stage = ScanStageScanned(endpoint: endpoint));
        } on SyncFailure catch (failure) {
          setState(() => _stage = ScanStageRejected(reason: failure.reason));
        }
    }
  }

  /// The explicit tap (D-6): only here does anything dial, and the scanned
  /// window nonce rides along so the host can prove the code is current.
  Future<void> _join() async {
    final stage = _stage;
    if (stage is! ScanStageScanned) return;
    final endpoint = stage.endpoint;
    await ref.read(syncSessionControllerProvider.notifier).startPairing(
          host: false,
          endpoint: SyncEndpoint(host: endpoint.host, port: endpoint.port),
          windowNonce: endpoint.windowNonce,
        );
    if (mounted) Navigator.of(context).pop();
  }

  /// One sentence per refusal the parser can raise. The parse-time reasons are
  /// the three the parser throws; the rest of the enum maps to the sentences
  /// that already exist, so the switch stays exhaustive.
  static String _rejectionMessage(AppLocalizations l, SyncFailureReason reason) =>
      switch (reason) {
        SyncFailureReason.malformedMessage => l.syncScanNotMamadera,
        SyncFailureReason.endpointRefused => l.syncFailedEndpointRefused,
        SyncFailureReason.windowNonceExpired => l.syncFailedWindowNonceExpired,
        SyncFailureReason.unsupportedVersion => l.syncFailedVersion,
        SyncFailureReason.codeDeclined => l.syncFailedCodeDeclined,
        SyncFailureReason.peerRejected => l.syncFailedPeerRejected,
        SyncFailureReason.authenticationFailed => l.syncFailedAuthentication,
        SyncFailureReason.malformedPublicKey => l.syncFailedAuthentication,
        SyncFailureReason.replayRejected => l.syncFailedReplay,
        SyncFailureReason.pairingExpired => l.syncFailedExpired,
        SyncFailureReason.payloadTooLarge => l.syncFailedTooLarge,
        SyncFailureReason.transportFailed => l.syncFailedTransport,
        SyncFailureReason.rateLimited => l.syncFailedRateLimited,
        SyncFailureReason.cancelled => l.syncFailedCancelled,
      };
}