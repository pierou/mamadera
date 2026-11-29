/// The local side of a merge, reduced to exactly what the plan decides on.
///
/// [LocalRows] is the read-only projection of the local database that
/// `computeMerge` (see `compute_merge.dart`) consumes: for every mergeable
/// table, the identity and the state of each local row — never the content,
/// except where the tie rule needs to see a divergence
/// (`PLAN-v1.5.0.md` D3).
///
/// Two deliberate absences:
///
/// * **`app_settings`** — never merged, device-level (D5);
/// * **`baby_profiles.is_active`** — which baby this phone shows is not an
///   edit of the baby, so it cannot be merged without letting a file overwrite
///   the local phone's own picker (D10).
///
/// The model is pure Dart: no drift, no Flutter. The data layer
/// (`ImportRepositoryImpl`) reads it once at the start of the merge
/// transaction, and the domain tests build it by hand — the merge is decided
/// on this projection, so the projection is the test surface.
library;

/// A local row of one of the three uuid-identified tables
/// (`tracking_events`, `measurements`, `custom_reminders`).
///
/// [babyId] is `null` for an orphan event/measurement (the column is
/// nullable there), `''` for a shared custom reminder, and a profile id
/// otherwise. The plan compares it against its re-parented target to detect
/// a moved row (the one tie divergence it can see, D3).
class LocalUuidRow {
  const LocalUuidRow({
    required this.uuid,
    required this.updatedAt,
    this.babyId,
    this.deletedAt,
    this.localId,
  });

  /// Stable identity, minted at insert (or replayed from a document, D9).
  final String uuid;

  /// The row's autoincrement id. Only the D17 re-keying needs it (a satellite
  /// of a reminder that already exists locally must look its local twin up
  /// under the *re-keyed* item id, which is the local id, not the file id),
  /// so the data layer fills it for `custom_reminders` and may leave it
  /// `null` everywhere else.
  final int? localId;

  /// The row's LWW position: epoch milliseconds. A tombstone write stamps
  /// `updated_at` and `deleted_at` with the same instant, so this is the
  /// comparison value whether the row is alive or not.
  final int updatedAt;

  /// Owning profile, or `null`/`''` as above.
  final String? babyId;

  /// When set, the row is tombstoned (soft-deleted, D4).
  final int? deletedAt;

  bool get isTombstoned => deletedAt != null;
}

/// A local `baby_profiles` row. [name] and [birthDateEpochMs] are the two
/// mergeable data fields (D10); `is_active` is on purpose not here.
class LocalProfileRow {
  const LocalProfileRow({
    required this.id,
    required this.name,
    required this.updatedAt,
    this.birthDateEpochMs,
  });

  final String id;
  final String name;
  final int? birthDateEpochMs;

  /// The rename/birth-date stamp (never the active flip, D10).
  final int updatedAt;
}

/// A local row of one of the two composite-primary-key tables
/// (`reminder_settings`, `reminder_dismissals`): identity is
/// `(baby_id, item_id)`, so the plan only ever needs its LWW position.
///
/// No content: a tie on these tables is counted as a duplicate, not a
/// conflict — the plan cannot see whether the rows differ, and counting an
/// invisible tie as a conflict would turn an idempotent re-import into a
/// screen full of "conflicts kept local" (`compute_merge.dart`, tie rule).
class LocalCompositeRow {
  const LocalCompositeRow({
    required this.babyId,
    required this.itemId,
    required this.updatedAt,
  });

  final String babyId;
  final String itemId;
  final int updatedAt;
}

/// The seven tables a merge writes. `app_settings` is not one of them (D5).
enum MergeTable {
  babyProfiles,
  trackingEvents,
  measurements,
  customReminders,
  reminderSettings,
  reminderDismissals,
  reminderCompletions,
}

/// The whole local side of one merge, read once.
///
/// Empty maps (not `null`) mean "table exists, has no rows" — a merge against
/// an all-empty [LocalRows] is a plain restore by other means, and the UI
/// does not even offer it in merge mode (§7.1: merge is offered only when the
/// local database is non-empty).
class LocalRows {
  const LocalRows({
    this.events = const {},
    this.measurements = const {},
    this.customReminders = const {},
    this.completionUuids = const {},
    this.completionKeys = const {},
    this.reminderSettings = const {},
    this.reminderDismissals = const {},
    this.profiles = const {},
  });

  /// `tracking_events`, keyed by uuid.
  final Map<String, LocalUuidRow> events;

  /// `measurements`, keyed by uuid.
  final Map<String, LocalUuidRow> measurements;

  /// `custom_reminders`, keyed by uuid.
  final Map<String, LocalUuidRow> customReminders;

  /// `reminder_completions` uuids already in the local journal: a format-6
  /// file row whose uuid is here is a duplicate (the journal is append-only,
  /// §5.4 — there is no update or tombstone for a completion).
  final Set<String> completionUuids;

  /// Identity keys of the local journal rows, for the one case a file row has
  /// no uuid to dedupe on: legacy (format ≤ 5) completions, whose only
  /// identity is (baby, item, time) — see [completionKey].
  final Set<String> completionKeys;

  /// `reminder_settings`, keyed by [compositeKey].
  final Map<String, LocalCompositeRow> reminderSettings;

  /// `reminder_dismissals`, keyed by [compositeKey].
  final Map<String, LocalCompositeRow> reminderDismissals;

  /// `baby_profiles`, keyed by id.
  final Map<String, LocalProfileRow> profiles;

  /// Whether the local database holds anything at all. The import dialog
  /// offers the merge mode only when this is true (§7.1).
  bool get isNotEmpty =>
      events.isNotEmpty ||
      measurements.isNotEmpty ||
      customReminders.isNotEmpty ||
      completionUuids.isNotEmpty ||
      reminderSettings.isNotEmpty ||
      reminderDismissals.isNotEmpty ||
      profiles.isNotEmpty;

  /// The identity of a journal row without a uuid: owning baby, item, and
  /// completion time at the table's own resolution — [completedAt] is a
  /// `dateTime()` column, i.e. epoch **seconds** on disk, so the key must use
  /// seconds or the local side (built from the table) and the file side (built
  /// from the parsed seconds) can never meet.
  static String completionKey(
    String babyId,
    String itemId,
    DateTime completedAt,
  ) =>
      '$babyId|$itemId|${completedAt.millisecondsSinceEpoch ~/ 1000}';

  /// The identity of a composite-pk row: `babyId` is `''` for shared rows and
  /// profile ids contain no `|`, and [itemId] is a preset code or
  /// `custom_<digits>` — so the concatenation is unambiguous.
  static String compositeKey(String babyId, String itemId) =>
      '$babyId|$itemId';
}

/// The custom reminder id encoded in a satellite [itemId], when [itemId] is a
/// `custom_<digits>` key (D17); `null` for preset items.
///
/// The exporter only ever writes `custom_<autoincrement id>`, so a `custom_`
/// prefix with a non-numeric tail is malformed input; it reads as `null` here
/// and as an *unmapped* satellite in the plan (skipped, D16) — the two paths
/// agree on "this is not a resolvable reminder reference".
int? customReminderIdOf(String itemId) =>
    itemId.startsWith('custom_')
        ? int.tryParse(itemId.substring('custom_'.length))
        : null;
