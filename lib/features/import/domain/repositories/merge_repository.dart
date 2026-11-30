/// Merge mode of the import: union a backup document with the local database
/// instead of replacing it (`PLAN-sync-phase-a.md` §5, M7).
///
/// The contract mirrors the ImportRepository on purpose — the two modes share
/// the parse step and diverge at the write step:
///
/// * prepareMapping is read-only: it projects the local state and assembles
///   everything the profile-mapping step renders (§7.2), so the parent decides
///   *which baby is which* before any write is planned.
/// * merge is the only method that writes: it computes the pure plan
///   (computeMerge) from the confirmed mapping and applies it inside ONE
///   transaction — all or nothing, like ImportRepository.restore.
///
/// The plan, not this file, decides what survives (D3, D4, D10, D16, D17):
/// the repository is the transaction that executes it, plus the two things a
/// pure function cannot do — mint the uuids of legacy rows (D9) and repair the
/// active profile (B31, called not copied).
library;

import '../merge/merge_plan.dart';
import 'import_repository.dart';

/// A local baby profile, as the mapping step offers it to the parent.
///
/// [name] and [birthDateEpochMs] are the two fields the suggestion matches on
/// (`suggestLocalProfileId`); [isActive] is display-only — the mapping never
/// reads or writes the active flag (D10).
class LocalProfileChoice {
  const LocalProfileChoice({
    required this.id,
    required this.name,
    required this.isActive,
    required this.birthDateEpochMs,
  });

  final String id;
  final String name;
  final bool isActive;

  /// Epoch ms; `null` for a profile whose birth date was never set (the
  /// column is nullable, the file always carries one).
  final int? birthDateEpochMs;
}

/// Everything the mapping step renders, plus the gate that decides whether
/// the merge mode is offered at all.
///
/// Built by [MergeRepository.prepareMapping] from one read of the local
/// database — the same read the merge will take again inside the transaction,
/// so the parent consents on exactly the state that gets merged.
class MergeMappingData {
  const MergeMappingData({
    required this.localNonEmpty,
    required this.fileProfiles,
    required this.localProfiles,
    required this.storedAliases,
    required this.suggestedAliases,
  });

  /// True when the local database holds anything mergeable. The import
  /// dialog offers the mode choice only when this is true (§7.1): a merge
  /// into an empty database is a restore by other means, and the parent is
  /// not asked to choose between two names for the same operation.
  final bool localNonEmpty;

  /// The file's profiles, in file order — the rows the mapping screen lists.
  final List<ImportedBabyProfile> fileProfiles;

  /// The local profiles, for the choice lists.
  final List<LocalProfileChoice> localProfiles;

  /// Mappings the parent already confirmed on this device (D2), as persisted
  /// in `profile_aliases`: file profile id → local profile id. Shown, not
  /// re-asked (§7.2).
  final Map<String, String> storedAliases;

  /// The pre-selection for every file profile the mapping step will still
  /// ask about: the file id itself when it is already a local id (the same
  /// baby, trivially), otherwise the exact (name, birth date) twin —
  /// `suggestLocalProfileId`, the plan's own same-baby rule offered as one
  /// tap. Absent key = no suggestion, the screen defaults to "import as a new
  /// baby".
  final Map<String, String> suggestedAliases;

  /// The file profiles the parent still has to decide on: no stored alias
  /// and a file id that is not already a local id. Empty = the mapping step
  /// is skipped and the merge runs straight from the mode choice (§7.2).
  List<ImportedBabyProfile> get unmappedProfiles => fileProfiles
      .where((profile) =>
          !storedAliases.containsKey(profile.id) &&
          !localProfiles.any((local) => local.id == profile.id))
      .toList();
}

/// The result of an applied merge — what the result screen shows (§7.3).
class MergeOutcome {
  const MergeOutcome({required this.counters, required this.legacyRows});

  /// The counters of the applied plan; the screen's aggregate numbers come
  /// from here (counts only, never content).
  final MergeCounters counters;

  /// True when the file carried rows without row identity (format ≤ 5, or a
  /// format-6 document with a uuidless row): those rows were minted fresh
  /// locally (D9) and can no longer be deduplicated on the *other* phone —
  /// hence the screen's one line: the other phone should receive one export
  /// of this one, once.
  final bool legacyRows;
}

/// The merge (sync) import: see the library doc for the two-step contract.
abstract class MergeRepository {
  /// Projects the local state and assembles the mapping-step data. Performs
  /// no write; throws nothing the local database can throw.
  Future<MergeMappingData> prepareMapping(ParsedExport file);

  /// Computes the plan from [file] and the confirmed [aliases] (file profile
  /// id → local profile id, for every file profile the parent mapped to an
  /// existing local baby) and applies it in a single transaction:
  ///
  /// 1. profile inserts (`is_active = 0`, D10) and (name, birth date) edits;
  /// 2. the uuid tables (events, measurements, reminders) — whole-row writes
  ///    by the plan's outcome, legacy rows minting their uuid here (D9);
  /// 3. the satellites (settings, dismissals, completions) — the D17 re-key
  ///    of `custom_<id>` items runs here, resolved against the local ids the
  ///    step 2 inserts just wrote;
  /// 4. [aliases] persisted in `profile_aliases`;
  /// 5. the active-profile repair — the B31 self-heal, **called** from this
  ///    transaction so the merge can never leave a device without an active
  ///    baby.
  ///
  /// Returns the counters of the applied plan. A second call with the same
  /// [file] and [aliases] writes nothing (idempotency, §8 — it is a test,
  /// not a hope).
  Future<MergeOutcome> merge(ParsedExport file, Map<String, String> aliases);
}
