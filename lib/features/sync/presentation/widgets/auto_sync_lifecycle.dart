import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router.dart';
import '../../../import/presentation/widgets/import_data_dialog.dart';
import '../providers/auto_sync_providers.dart';

/// The app-lifetime hooks for automatic exchange (Phase B.5): the lifecycle
/// half calls [AutoSyncController.catchUp] on first frame and on every
/// `resumed` (D-AT1c), and the review half offers the shipped import dialog
/// when an automatic session dropped a document in the queue (D-AT2a).
///
/// Mounted in `main.dart` beside the reminder lifecycle widget. It adds no UI
/// of its own; the dialog it shows is the same [ImportDataDialog] the sync
/// screen's review panel opens — the merge UI is written once, on purpose.
class AutoSyncLifecycleWidget extends ConsumerStatefulWidget {
  const AutoSyncLifecycleWidget({required this.child, super.key});

  /// The app tree; this widget wraps it and renders nothing.
  final Widget child;

  @override
  ConsumerState<AutoSyncLifecycleWidget> createState() =>
      _AutoSyncLifecycleWidgetState();
}

class _AutoSyncLifecycleWidgetState
    extends ConsumerState<AutoSyncLifecycleWidget> with WidgetsBindingObserver {
  /// Guards against stacking two review dialogs: the queue holds one document
  /// at a time, and a second arm must not open a second sheet on top.
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // First frame: the provider tree is built, the database future may not be.
    // `start()` and `catchUp()` both gate themselves, so an early call is a
    // no-op rather than a crash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(autoSyncProvider.notifier).start());
      unawaited(ref.read(autoSyncProvider.notifier).catchUp());
      _offerPendingReview();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(autoSyncProvider.notifier).catchUp());
      _offerPendingReview();
    }
  }

  /// Shows the review dialog if a document is waiting and no sheet is open.
  ///
  /// The dialog is anchored to the shell navigator, not to this widget's own
  /// context: this widget sits above `MaterialApp`, where no navigator is
  /// reachable — the shell's key is the one every screen's dialogs use.
  void _offerPendingReview() {
    final pending = ref.read(pendingPeerDocumentProvider);
    if (pending == null || _dialogOpen) return;
    final context = shellNavigatorKey.currentContext;
    if (context == null) return;
    _dialogOpen = true;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            ImportDataDialog(peerDocumentJson: pending.documentJson),
      ).whenComplete(() {
        _dialogOpen = false;
        ref.read(pendingPeerDocumentProvider.notifier).clear();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    // A document can also arrive while this widget is already on screen
    // (the debounced arm fires without any lifecycle event), so the queue is
    // watched, not just polled at resume.
    ref.listen<PendingPeerDocument?>(
      pendingPeerDocumentProvider,
      (_, __) => _offerPendingReview(),
    );
    // The manual screen's controller is deliberately NOT watched here: a watch
    // would keep the autoDispose controller — and any session inside it — alive
    // past the screen that owns it. `AutoSyncController._manualSessionActive`
    // reads it through `ref.exists` instead, which never keeps it alive.
    return widget.child;
  }
}
