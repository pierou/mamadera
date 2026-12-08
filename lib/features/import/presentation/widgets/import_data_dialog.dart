import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations_extension.dart';
import '../../../../core/widgets/dialog_buttons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/repositories/import_repository.dart';
import '../../domain/repositories/merge_repository.dart';
import '../providers/import_providers.dart';

/// A dropdown value that is no local profile id: "import this file baby as a
/// new baby" (§7.2). A constant the database can never produce — profile ids
/// are the file's own ids (which we would have matched already) or minted on
/// the spot, and this one lives in the widget, not the database.
const String _importAsNew = '__import_as_new__';

/// Stages of the import flow, driven by user action — never by a timer.
enum _ImportPhase {
  /// Destructive warning, before any file is touched.
  warning,

  /// The mode choice: merge (union, when the local database is non-empty) or
  /// restore (replace). The dialog offers it only when there is something to
  /// merge with (§7.1).
  mode,

  /// The profile mapping: the parent names which file baby is which local
  /// baby, or a new one. Skipped when nothing is unmapped (§7.2).
  mapping,

  /// A file is being read and parsed, or a merge is being applied.
  busy,

  /// Restore contents shown; the second, informed confirmation.
  summary,

  /// Terminal state: success or the reason nothing was done.
  result,
}

/// Reads the backup the parent chose, or returns null when nothing was chosen.
///
/// A seam, not an abstraction for its own sake: production passes nothing and
/// gets the OS picker; a widget test passes a closure and never has to drive a
/// native dialog that no headless runner can reach.
typedef BackupReader = Future<String?> Function();

/// Import dialog, both modes (§7 of PLAN-sync-phase-a).
///
/// Phases: warning → (OS picker, then pure parse) → **mode** — merge when the
/// local database is non-empty, restore summary otherwise → for a merge:
/// **mapping** (only when the file has a baby no stored alias or local id
/// covers) → result. Cancelling before the last button leaves the database
/// untouched: the parse is pure, the merge is one transaction, and nothing
/// before it writes.
///
/// The plugin call lives here, in the widget: the controller only ever
/// receives a JSON string, so it needs no platform fake in tests.
class ImportDataDialog extends ConsumerStatefulWidget {
  const ImportDataDialog({
    super.key,
    this.readBackup,
    this.peerDocumentJson,
  });

  /// Overrides how the file is obtained (tests). Null uses the OS picker.
  final BackupReader? readBackup;

  /// A document already in hand — the one a paired device just sent over the
  /// local network (B3). Set it and the dialog skips both the OS picker and the
  /// destructive warning, and reviews the document through **this** dialog's
  /// own merge path: same counts screen, same mapping screen, same single
  /// transaction, same invalidation.
  ///
  /// Two consequences, both deliberate:
  ///
  /// * a peer document is never offered as a *restore*. The replace mode would
  ///   let one phone on the Wi-Fi wipe another's history with a single sync,
  ///   which is not what pairing consent means;
  /// * an empty local database still takes the restore summary, which is the
  ///   §7.1 rule this dialog already applies to files.
  ///
  /// This is also why there is no second merge UI for sync: a peer document and
  /// a file document reach [ImportController.inspectFile] as the same JSON
  /// string, so a fix to the merge review cannot miss one of the two paths.
  final String? peerDocumentJson;

  @override
  ConsumerState<ImportDataDialog> createState() => _ImportDataDialogState();
}

class _ImportDataDialogState extends ConsumerState<ImportDataDialog> {
  _ImportPhase _phase = _ImportPhase.warning;
  ImportCounts? _counts;
  ImportOutcome? _result;

  /// The mapping-step data for the pending file, set once after a successful
  /// inspection when the local database is non-empty.
  MergeMappingData? _mergeData;

  /// The mapping screen's working selections: file profile id → local profile
  /// id, or [_importAsNew]. Pre-filled from the stored and suggested aliases.
  final Map<String, String> _selections = {};

  @override
  void initState() {
    super.initState();
    final supplied = widget.peerDocumentJson;
    if (supplied == null) return;
    // After the first frame: the inspection reads providers, and a provider read
    // during initState is a build-time side effect waiting to happen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _inspectSupplied(supplied);
    });
  }

  /// The peer-document entry: no picker, no mode choice, merge only.
  Future<void> _inspectSupplied(String json) async {
    setState(() => _phase = _ImportPhase.busy);
    final outcome =
        await ref.read(importControllerProvider.notifier).inspectFile(json);
    if (!mounted) return;
    switch (outcome) {
      case ImportSummaryReady(:final counts):
        final mergeData =
            await ref.read(importControllerProvider.notifier).prepareMerge();
        if (!mounted) return;
        if (mergeData != null && mergeData.localNonEmpty) {
          setState(() {
            _counts = counts;
            _mergeData = mergeData;
          });
          // Straight to the mapping question, or straight to the merge when the
          // aliases already answer it — the same rule `_chooseMode` applies.
          _chooseMode(merge: true);
        } else {
          // Nothing to merge into: the shipped empty-database rule, unchanged.
          setState(() {
            _counts = counts;
            _mergeData = null;
            _phase = _ImportPhase.summary;
          });
        }
      case ImportRejected():
      case ImportFailed():
        _showResult(outcome);
      case ImportIdle():
      case ImportSuccess():
      case MergeSuccess():
        _showResult(const ImportFailed());
    }
  }

  Future<void> _chooseFile() async {
    setState(() => _phase = _ImportPhase.busy);
    final String json;
    try {
      final read = await (widget.readBackup ?? _readPickedBackup)();
      if (read == null) {
        // Cancelled in the OS picker: nothing was read, nothing changed.
        if (mounted) setState(() => _phase = _ImportPhase.warning);
        return;
      }
      json = read;
    } on ImportFormatException catch (error) {
      // A size limit or an unreadable file is a reason with a translation, not
      // a crash and not a Dart message on screen.
      _showResult(ImportRejected(reason: error.reason));
      return;
    } catch (error) {
      // MissingPluginException, a revoked URI permission, a file moved away
      // while the picker was open — all one honest outcome.
      _showResult(
          const ImportRejected(reason: ImportRejectionReason.unreadableFile));
      return;
    }
    final outcome =
        await ref.read(importControllerProvider.notifier).inspectFile(json);
    if (!mounted) return;
    switch (outcome) {
      case ImportSummaryReady(:final counts):
        // The parse succeeded; decide which modes the parent is offered.
        final mergeData =
            await ref.read(importControllerProvider.notifier).prepareMerge();
        if (!mounted) return;
        // §7.1: a merge needs a non-empty local database; into an empty one
        // it would be a restore wearing a different name, so the mode choice
        // is skipped and the restore summary shown — the pre-1.5 flow.
        if (mergeData != null && mergeData.localNonEmpty) {
          setState(() {
            _counts = counts;
            _mergeData = mergeData;
            _phase = _ImportPhase.mode;
          });
        } else {
          setState(() {
            _counts = counts;
            _mergeData = null;
            _phase = _ImportPhase.summary;
          });
        }
      case ImportRejected():
      case ImportFailed():
        _showResult(outcome);
      case ImportIdle():
      case ImportSuccess():
      case MergeSuccess():
        // Unreachable from an inspection; kept exhaustive so a new outcome
        // forces this dialog to decide what it means.
        _showResult(const ImportFailed());
    }
  }

  /// Reads the picked file into memory, or returns null when nothing was picked.
  ///
  /// Never writes anything to disk: `readAsBytes` (not `path`, which is null for
  /// a `content://` pick anyway) keeps the plaintext in memory only, and the
  /// plugin's own `saveFile`/`clearTemporaryFiles` APIs are never called.
  Future<String?> _readPickedBackup() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null) return null;

    // Reject a video or a photo before spending seconds reading it.
    final reportedLength = picked.lengthSync() ?? await picked.length();
    enforceBackupSizeLimit(knownLength: reportedLength);

    final bytes = await picked.readAsBytes();
    enforceBackupSizeLimit(knownLength: null, actualBytes: bytes.lengthInBytes);
    return _decodeUtf8(bytes);
  }

  /// Decodes the file, or rejects it as not-a-backup when it is not text.
  String _decodeUtf8(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      throw const ImportFormatException(ImportRejectionReason.invalidJson);
    }
  }

  // ── The mode choice ──────────────────────────────────────────────────

  void _chooseMode({required bool merge}) {
    final data = _mergeData;
    if (data == null) return;
    if (!merge) {
      // Restore: the pre-1.5 informed confirmation, on the real counts.
      setState(() => _phase = _ImportPhase.summary);
      return;
    }
    final unmapped = data.unmappedProfiles;
    if (unmapped.isEmpty) {
      // §7.2: stored aliases and local-id matches already cover the file —
      // the mapping screen would show nothing, so the merge runs directly.
      _startMerge(const {});
      return;
    }
    _selections
      ..clear()
      ..addEntries([
        for (final profile in unmapped)
          MapEntry(
              profile.id, data.suggestedAliases[profile.id] ?? _importAsNew),
      ]);
    setState(() => _phase = _ImportPhase.mapping);
  }

  // ── The merge application ────────────────────────────────────────────

  Future<void> _confirmRestore() async {
    setState(() => _phase = _ImportPhase.busy);
    final outcome =
        await ref.read(importControllerProvider.notifier).applyRestore();
    if (!mounted) return;
    switch (outcome) {
      case ImportSuccess():
      case ImportFailed():
        _showResult(outcome);
      case MergeSuccess():
      case ImportIdle():
      case ImportRejected():
      case ImportSummaryReady():
        // Nothing was pending, or the document turned out unusable: go back to
        // the mode choice (or the warning if there was no choice) rather than
        // claiming a restore happened.
        _dismissToMode();
    }
  }

  /// Starts the merge with [selections] (file id → local id, or [_importAsNew]
  /// for "import as a new baby"). The [_importAsNew] entries are dropped here,
  /// not passed to the repository: the plan's rule 1 already maps an
  /// unaliased file id to itself, which is exactly "a new baby with the file's
  /// id".
  Future<void> _startMerge(Map<String, String> selections) async {
    setState(() => _phase = _ImportPhase.busy);
    final aliases = {
      for (final entry in selections.entries)
        if (entry.value != _importAsNew) entry.key: entry.value,
    };
    final outcome =
        await ref.read(importControllerProvider.notifier).applyMerge(aliases);
    if (!mounted) return;
    switch (outcome) {
      case MergeSuccess():
      case ImportFailed():
        _showResult(outcome);
      case ImportIdle():
      case ImportRejected():
      case ImportSummaryReady():
      case ImportSuccess():
        // Nothing was pending — back to the mode choice, never a fake result.
        _dismissToMode();
    }
  }

  void _showResult(ImportOutcome outcome) {
    if (!mounted) return;
    setState(() {
      _result = outcome;
      _phase = _ImportPhase.result;
    });
  }

  /// Back out of the mode or mapping choice: drop the pending document so a
  /// later open of the dialog cannot apply a stale decision, and close.
  void _cancelToMenu() {
    ref.read(importControllerProvider.notifier).cancel();
    Navigator.of(context).pop();
  }

  /// Back out of a failed restore/merge: the pending document survives (the
  /// transaction rolled back, nothing was spent), so the parent can choose a
  /// different mode rather than re-picking the file.
  void _dismissToMode() {
    if (!mounted) return;
    setState(() {
      _result = null;
      _phase = _mergeData == null ? _ImportPhase.warning : _ImportPhase.mode;
    });
  }

  /// Backing out of the restore summary must drop the pending document, so a
  /// later open of the dialog cannot apply a stale confirmation.
  void _cancelAtSummary() {
    ref.read(importControllerProvider.notifier).cancel();
    Navigator.of(context).pop();
  }

  // ── The screens ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return switch (_phase) {
      _ImportPhase.busy => _buildBusy(l),
      _ImportPhase.warning => _buildWarning(l),
      _ImportPhase.mode => _buildMode(l),
      _ImportPhase.mapping => _buildMapping(l),
      _ImportPhase.summary => _buildSummary(l),
      _ImportPhase.result => _buildResult(l),
    };
  }

  Widget _buildBusy(AppLocalizations l) => AlertDialog(
        title: Text(l.importDataTitle),
        content: const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );

  Widget _buildWarning(AppLocalizations l) => AlertDialog(
        title: Text(l.importDataTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.importDataDescription),
            const SizedBox(height: 16),
            Text(l.importDataWarning),
          ],
        ),
        actions: [
          DialogActionButtons(
            onCancelPressed: _cancelToMenu,
            onConfirmPressed: _chooseFile,
            cancelLabel: l.cancel,
            confirmLabel: l.importDataConfirm,
          ),
        ],
      );

  /// §7.1 — the two modes, side by side, each saying exactly what it will do.
  /// The destructive one is not first by accident: merge is the default
  /// button because it is the only one that cannot lose data.
  Widget _buildMode(AppLocalizations l) => AlertDialog(
        title: Text(l.importModeTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _modeTile(
              title: l.importModeMerge,
              help: l.importModeMergeHelp,
              selected: true,
              onTap: () => _chooseMode(merge: true),
            ),
            const SizedBox(height: 8),
            _modeTile(
              title: l.importModeRestore,
              help: l.importModeRestoreHelp,
              selected: false,
              onTap: () => _chooseMode(merge: false),
            ),
            const SizedBox(height: 16),
          ],
        ),
        actions: [
          DialogActionButtons(
            onCancelPressed: _cancelToMenu,
            onConfirmPressed: () => _chooseMode(merge: true),
            cancelLabel: l.cancel,
            confirmLabel: l.importModeMerge,
          ),
        ],
      );

  Widget _modeTile({
    required String title,
    required String help,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ListTile(
      title: Text(title),
      subtitle: Text(help, style: const TextStyle(fontSize: 13)),
      leading:
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off),
      onTap: onTap,
    );
  }

  /// §7.2 — one row per unmapped file baby, a choice of the local babies or
  /// "a new baby". The stored aliases never show here: they are applied
  /// silently, which is what "confirmed before" means (D2).
  Widget _buildMapping(AppLocalizations l) {
    final data = _mergeData;
    if (data == null) return _buildMode(l);
    return AlertDialog(
      title: Text(l.importMappingTitle),
      // The number of unmapped babies is unbounded: a scroll is the only
      // honest layout, so the dialog grows with the family instead of
      // overflowing silently on the fourth child (§7.2, the small screen).
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final profile in data.unmappedProfiles) ...[
                    Text(l.importMappingQuestion(profile.name)),
                    const SizedBox(height: 4),
                    _MappingDropdown(
                      value: _selections[profile.id] ?? _importAsNew,
                      options: [
                        for (final local in data.localProfiles)
                          DropdownMenuItem<String>(
                            value: local.id,
                            child: Text(
                              local.isActive
                                  ? '${local.name} ${l.importMappingActiveTag}'
                                  : local.name,
                            ),
                          ),
                        DropdownMenuItem<String>(
                          value: _importAsNew,
                          child: Text(l.importMappingNewBaby),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _selections[profile.id] = value);
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        DialogActionButtons(
          onCancelPressed: _cancelToMenu,
          onConfirmPressed: () => _startMerge(Map.of(_selections)),
          cancelLabel: l.cancel,
          confirmLabel: l.importMappingApply,
        ),
      ],
    );
  }

  Widget _buildSummary(AppLocalizations l) {
    final counts = _counts;
    // A restore is only ever confirmed once the counts are known; without them
    // there is nothing to consent to, so fall back to the warning phase.
    if (counts == null) {
      return _buildWarning(l);
    }
    // Events with no profile restore fine but stay invisible until a profile
    // exists — say so now, while cancelling is still possible.
    final orphanRisk = counts.babyProfiles == 0 && counts.trackingEvents > 0;
    return AlertDialog(
      title: Text(l.importDataTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.importDataSummary(
            counts.babyProfiles,
            counts.trackingEvents,
            counts.customReminders,
          )),
          if (orphanRisk) ...[
            const SizedBox(height: 16),
            Text(l.importDataNoProfile),
          ],
        ],
      ),
      actions: [
        DialogActionButtons(
          onCancelPressed: _cancelAtSummary,
          onConfirmPressed: _confirmRestore,
          cancelLabel: l.cancel,
          confirmLabel: l.importDataProceed,
        ),
      ],
    );
  }

  Widget _buildResult(AppLocalizations l) {
    final result = _result;
    final (title, message) = switch (result) {
      ImportSuccess(:final counts) => (
          l.importDataTitle,
          Text(l.importDataSuccess(counts.babyProfiles, counts.trackingEvents))
        ),
      MergeSuccess(:final outcome) => _mergeResultText(l, outcome),
      ImportRejected(:final reason) => (
          l.importDataTitle,
          Text(_rejectionMessage(l, reason))
        ),
      ImportFailed() || ImportIdle() || ImportSummaryReady() => (
          l.importDataTitle,
          Text(l.importDataErrorFailed)
        ),
      null => (l.importDataTitle, Text(l.importDataErrorFailed)),
    };
    return AlertDialog(
      title: Text(title),
      content: message,
      actions: [
        DialogConfirmButton(
          onPressed: () => Navigator.of(context).pop(),
          label: l.closeButton,
        ),
      ],
    );
  }

  /// The merge result screen (§7.3): aggregate numbers only — rows written
  /// (inserts and updates; a tombstone is an update, a restore is an update,
  /// so the two counters say everything) and profiles accounted for — plus
  /// the D9 one line when the file carried uuidless rows: the other phone
  /// should receive one export of this one, once, so the next files
  /// recognize each other.
  (String, Widget) _mergeResultText(AppLocalizations l, MergeOutcome outcome) {
    final counters = outcome.counters;
    final rows = counters.rowsInserted + counters.rowsUpdated;
    final profiles = counters.profilesImported + counters.profilesMapped;
    if (!outcome.legacyRows) {
      return (
        l.importMergeResultTitle,
        Text(l.importMergeResult(rows, profiles))
      );
    }
    return (
      l.importMergeResultTitle,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.importMergeResult(rows, profiles)),
          const SizedBox(height: 16),
          Text(l.importMergeLegacyNote),
        ],
      ),
    );
  }

  /// One translated line per rejection reason.
  ///
  /// Several reasons share a line on purpose (a malformed row and a missing
  /// section are both "this is not a valid backup"); the enum value still
  /// distinguishes them in the log. Nothing here is built from file content.
  String _rejectionMessage(AppLocalizations l, ImportRejectionReason reason) =>
      switch (reason) {
        ImportRejectionReason.invalidJson ||
        ImportRejectionReason.missingTable ||
        ImportRejectionReason.countsMismatch ||
        ImportRejectionReason.invalidRow ||
        ImportRejectionReason.fileTooLarge =>
          l.importDataErrorInvalidFile,
        ImportRejectionReason.notAMamaderaFile => l.importDataErrorNotMamadera,
        ImportRejectionReason.newerFormatVersion =>
          l.importDataErrorNewerVersion,
        ImportRejectionReason.newerSchemaVersion =>
          l.importDataErrorNewerSchema,
        ImportRejectionReason.emptyFile => l.importDataErrorEmpty,
        ImportRejectionReason.unreadableFile => l.importDataErrorUnreadable,
      };
}

/// The mapping screen's dropdown, isolated because an `AlertDialog` content
/// column that grows beyond the screen would otherwise overflow silently —
/// the longest name and the biggest local list are what make it tall, and a
/// scroll is the only honest layout for an unknown number of babies.
class _MappingDropdown extends StatelessWidget {
  const _MappingDropdown({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String value;
  final List<DropdownMenuItem<String>> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<String>(
      value: value,
      isExpanded: true,
      items: options,
      onChanged: onChanged,
    );
  }
}
