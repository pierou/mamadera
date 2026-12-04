/// Import domain layer — pure Dart, no Flutter/Drift dependencies.
///
/// This is the mirror image of `features/export/domain`: the export document is
/// the ONE sanctioned copy of the data that ever leaves the device, so the
/// importer's contract is "accept exactly what the exporter writes, and nothing
/// else". Anything outside that contract is rejected as a whole file — a
/// backup that restores half is worse than no restore at all.
library;

import '../../../../shared/domain/entities/quantity_unit.dart';

/// Number of rows of each table held by a parsed backup file.
///
/// Used for the confirmation summary (the user must see what they are about to
/// swap their data for) and for the success message. Never logged with content.
class ImportCounts {
  const ImportCounts({
    required this.babyProfiles,
    required this.trackingEvents,
    required this.customReminders,
    required this.reminderSettings,
    required this.reminderDismissals,
    required this.measurements,
    required this.reminderCompletions,
    required this.appSettings,
  });

  /// Number of rows in `baby_profiles`.
  final int babyProfiles;

  /// Number of rows in `tracking_events`.
  final int trackingEvents;

  /// Number of rows in `custom_reminders`.
  final int customReminders;

  /// Number of rows in `reminder_settings`.
  final int reminderSettings;

  /// Number of rows in `reminder_dismissals`.
  final int reminderDismissals;

  /// Number of rows in `measurements` (M4).
  final int measurements;

  /// Number of rows in `reminder_completions` (M4).
  final int reminderCompletions;

  /// Number of rows in `app_settings` (format 4, item 12).
  final int appSettings;
}

/// A `baby_profiles` row as read from a backup document.
///
/// [birthDateEpochMs] keeps the app-level storage convention verbatim (epoch
/// MILLISECONDS in a plain integer column) so the restore is a copy, not a
/// re-interpretation.
class ImportedBabyProfile {
  const ImportedBabyProfile({
    required this.id,
    required this.name,
    required this.birthDateEpochMs,
    required this.isActive,
    this.updatedAt,
  });

  /// Stable profile identifier, preserved from the file.
  final String id;

  /// Display name, as the parent typed it.
  final String name;

  /// Birth date in epoch milliseconds.
  final int birthDateEpochMs;

  /// Whether this profile was the active one when the file was written.
  final bool isActive;

  /// LWW stamp from the file (format 6, epoch ms); `null` on every older
  /// format, where the restore mints its own.
  final int? updatedAt;
}

/// A `tracking_events` row as read from a backup document.
///
/// [notes] is PLAINTEXT here: the export decrypts notes (a backup the owner
/// cannot read is no backup), and the importer re-encrypts on insert. Nothing
/// between the parser and the insert may write this value to a log or to disk.
class ImportedTrackingEvent {
  const ImportedTrackingEvent({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.duration,
    required this.subtype,
    required this.notes,
    required this.wasteType,
    required this.color,
    required this.texture,
    required this.babyId,
    required this.quantity,

    /// Unit of [quantity]. Never absent in the parsed model: a format-1 or
    /// format-2 document carries no `unit`, and the parser backfills it with
    /// the unit the parent saw on screen, so the restore below never has to
    /// guess.
    required this.unit,
    this.uuid,
    this.updatedAt,
    this.deletedAt,
  });

  /// Event identifier, preserved from the file (explicit rowid on insert).
  final int id;

  /// Stable cross-device identity from the file (format 6). `null` on every
  /// older format — the legacy path (D9): the restore generates one at insert,
  /// and that generated identity is what subsequent merges will rank by.
  final String? uuid;

  /// LWW stamp from the file (format 6, epoch ms); `null` on older formats,
  /// where the restore mints its own.
  final int? updatedAt;

  /// Tombstone instant (format 6, epoch ms). `null` = alive — which is also
  /// the only value an older format can have, since it predates soft delete.
  /// A restore that dropped the tombstone would resurrect a row the source
  /// phone deliberately deleted.
  final int? deletedAt;

  /// Stored type code (`miam` | `caca` | `dodo` | `sante`), validated against
  /// `db_const.allTypeValues` by the parser.
  final String type;

  /// Event instant; the file's epoch seconds (or ISO fallback) already resolved.
  final DateTime timestamp;

  /// Duration in minutes, when present.
  final double? duration;

  /// Unit of [quantity], as validated (format 3) or backfilled (formats 1-2)
  /// by the parser.
  final QuantityUnit unit;

  /// Typed subtype, passed through un-interpreted (see the parser dartdoc).
  final String? subtype;

  /// Plaintext note, to be re-encrypted before it reaches the database.
  final String? notes;

  /// Diaper waste type, passed through.
  final String? wasteType;

  /// Colour code (or pipe-delimited pair), passed through.
  final String? color;

  /// Stool texture code, passed through.
  final String? texture;

  /// Owning profile id, or null. May reference a profile absent from the file
  /// (orphan): kept, exactly as the export kept it.
  final String? babyId;

  /// Quantity (ml for feeding, minutes for sleep), when present.
  final double? quantity;
}

/// A `custom_reminders` row as read from a backup document.
class ImportedCustomReminder {
  const ImportedCustomReminder({
    required this.id,
    required this.label,
    required this.subtypeValue,
    required this.frequency,
    required this.intervalDays,
    required this.frequencyDate,
    required this.babyId,
    required this.completionSource,
    this.uuid,
    this.updatedAt,
    this.deletedAt,
  });

  /// Reminder identifier, preserved so the `custom_<id>` keys in
  /// `reminder_settings` keep pointing at the right reminder.
  final int id;

  /// Stable cross-device identity from the file (format 6); `null` on older
  /// formats, generated at insert (D9).
  final String? uuid;

  /// LWW stamp from the file (format 6, epoch ms); `null` on older formats.
  final int? updatedAt;

  /// Tombstone instant (format 6, epoch ms); `null` = alive.
  final int? deletedAt;

  /// Parent-typed name, never translated.
  final String label;

  /// `HealthSubtype` value: the care whose absence makes the reminder due.
  ///
  /// `null` = reminder **detached** from any care (D2): only the parent's
  /// "Fait" can be completed using a tap. Format-1 files always contain a value.
  final String? subtypeValue;

  /// Stored frequency code (`daily` | `weekly` | `monthly` | `every_n_days` |
  /// `one_time`).
  final String frequency;

  /// Roll length in days, only meaningful for `every_n_days`.
  final int? intervalDays;

  /// The occurrence day (`'yyyy-MM-dd'`), only meaningful for `one_time` (B33).
  ///
  /// Absent in every file before v14: no reminder was ever a one-shot, so
  /// `null` for an older file is not a loss. Present for `one_time` — the parser
  /// refuses the pairing `one_time` without a real date, which is the same
  /// write-strict rule the picker follows (D-R5, D-R8).
  final String? frequencyDate;

  /// `''` = reminder shared by every baby (sentinel, never null); format-1
  /// files omit the field and read as shared.
  final String babyId;

  /// As carried by the file (`from_events` | `manual`), validated by the
  /// parser. The restore derives the stored value from [subtypeValue] —
  /// same rule as every other writer — so an incoherent file value cannot
  /// install itself through a restore.
  final String completionSource;
}

/// A `reminder_settings` row as read from a backup document.
class ImportedReminderSetting {
  const ImportedReminderSetting({
    required this.babyId,
    required this.itemId,
    required this.enabled,
    this.timeOfDay,
    this.label,
    this.frequency,
    this.intervalDays,
    this.frequencyDate,
    this.endDate,
    this.endAgeMonths,
    this.removed = false,
    this.updatedAt,
  });

  /// `''` = shared by every baby (sentinel); format-1 files omit the field
  /// and read as shared.
  final String babyId;

  /// Preset key (`miam`, `caca`, …) or `custom_<id>`.
  final String itemId;

  /// Whether the parent left this reminder switched on.
  final bool enabled;

  /// The reminder's own notification hour, `'HH:mm'` (format 5, B30).
  ///
  /// `null` — or the key being absent, which is every file before format 5 —
  /// means **inherit the installation-wide hour**. A present value is validated
  /// by the parser: the importer refuses an hour that does not exist rather than
  /// restoring a schedule nobody asked for (write-strict, the split
  /// `notification_time.dart` documents).
  final String? timeOfDay;

  // ── The rest of the row (B33, format 5) ────────────────────────────────
  //
  // Every key is optional: a file written before format 5 has none of them, and
  // "absent" there is not a loss — no reminder had a nickname, an override, an end
  // or a removal state to lose. A *present* value is validated, and a row that
  // contradicts itself (an end on a one-shot, an occurrence date on a daily) is
  // refused rather than resolved by a rule the file's author never chose.

  /// Preset label override (D-R6), the parent's wording.
  final String? label;

  /// Frequency override, a stored code (B33).
  final String? frequency;

  /// `interval_days` for an `every_n_days` override.
  final int? intervalDays;

  /// `frequency_date` for a `one_time` override, `'yyyy-MM-dd'`.
  final String? frequencyDate;

  /// `end_date`, `'yyyy-MM-dd'` (D-R5 form 2).
  final String? endDate;

  /// `end_age_months`, whole months 0-180 (D-R5 form 3).
  final int? endAgeMonths;

  /// The removed state (D-R2/D-R4): hidden and unscheduled, still restorable.
  final bool removed;

  /// LWW stamp from the file (format 6, epoch ms); `null` on older formats.
  final int? updatedAt;
}

/// A `reminder_dismissals` row as read from a backup document.
class ImportedReminderDismissal {
  const ImportedReminderDismissal({
    required this.babyId,
    required this.itemId,
    required this.dismissedAt,
    this.updatedAt,
  });

  /// `''` = shared by every baby (sentinel); format-1 files omit the field
  /// and read as shared.
  final String babyId;

  /// Reminder key this dismissal belongs to.
  final String itemId;

  /// When the parent dismissed it.
  final DateTime dismissedAt;

  /// LWW stamp from the file (format 6, epoch ms); `null` on older formats.
  final int? updatedAt;
}

/// A `measurements` row as read from a backup document.
///
/// [value] is PLAINTEXT here: the export decrypts it (a backup the owner
/// cannot read is no backup), and the importer re-encrypts it with a fresh IV
/// on insert — exactly as [ImportedTrackingEvent.notes]. Nothing between the
/// parser and the insert may write this value to a log or to disk.
class ImportedMeasurement {
  const ImportedMeasurement({
    required this.id,
    required this.babyId,
    required this.kind,
    required this.value,
    required this.unit,
    required this.recordedAt,
    required this.notes,
    this.uuid,
    this.updatedAt,
    this.deletedAt,
  });

  /// Row identifier, preserved from the file (explicit rowid on insert).
  final int id;

  /// Stable cross-device identity from the file (format 6); `null` on older
  /// formats, generated at insert (D9).
  final String? uuid;

  /// LWW stamp from the file (format 6, epoch ms); `null` on older formats.
  final int? updatedAt;

  /// Tombstone instant (format 6, epoch ms); `null` = alive.
  final int? deletedAt;

  /// Owning profile id, or null (orphan, kept as the export kept it).
  final String? babyId;

  /// `poids` | `taille` | `temperature`, validated against
  /// `db_const.allMeasureKindValues` by the parser.
  final String kind;

  /// The number itself, in the base unit, as the parent typed it; a
  /// non-empty numeric string, re-encrypted before it reaches the database.
  final String value;

  /// `g` | `cm` | `degC`.
  final String unit;

  /// When the measurement was taken.
  final DateTime recordedAt;

  /// Plaintext note, to be re-encrypted before it reaches the database.
  final String? notes;
}

/// A `reminder_completions` row as read from a backup document.
///
/// The journal is append-only and carries no row id in the document: on
/// restore the rows are re-inserted with fresh auto-increment ids, which is
/// harmless — a completion only ever indicates "last completed at."
class ImportedReminderCompletion {
  const ImportedReminderCompletion({
    required this.babyId,
    required this.itemId,
    required this.completedAt,
    this.uuid,
  });

  /// `''` = shared by every baby (sentinel, never null); format-1 files do
  /// not have this section at all.
  final String babyId;

  /// Row identity from the file (format 6); `null` on older formats, where the
  /// restore mints one. The journal's auto-increment `id` never travels in the
  /// document — only this does.
  final String? uuid;

  /// Reminder key (`custom_<id>` for a detached reminder).
  final String itemId;

  /// When the parent tapped "OK."
  final DateTime completedAt;
}

/// One restored row of `app_settings` (format 4, item 12).
///
/// Both fields are already validated against the closed set of keys this build
/// knows and the value format each key accepts — the section carries no
/// timestamps and nothing encrypted at rest, so it is the one section that is
/// plain text end to end.
class ImportedAppSetting {
  const ImportedAppSetting({required this.key, required this.value});

  /// Setting key, e.g. `notifications_opt_in`.
  final String key;

  /// Stored value: `'0'`/`'1'` for a flag, `'HH:mm'` for the time of day.
  final String value;
}

/// A validated backup document: eight typed row lists, nothing else.
///
/// Produced by [ImportRepository.parseExport] and consumed by
/// [ImportRepository.restore]. Deliberately contains only primitives,
/// [DateTime]s and strings so it can cross an isolate boundary.
class ParsedExport {
  const ParsedExport({
    required this.formatVersion,
    required this.babyProfiles,
    required this.trackingEvents,
    required this.customReminders,
    required this.reminderSettings,
    required this.reminderDismissals,
    this.measurements = const [],
    this.reminderCompletions = const [],
    this.appSettings = const [],
  });

  /// The document's `exportFormatVersion`, kept because the restore is not a
  /// pure replay: a file written before format 5 predates the per-item hour and
  /// the v14 vitamin D seed, and an absent row meant **"on"** back then. The
  /// restore translates that meaning instead of losing it (see
  /// `ImportRepositoryImpl.restore`, which re-seeds for those files only).
  final int formatVersion;

  /// Profiles to restore.
  final List<ImportedBabyProfile> babyProfiles;

  /// Events to restore (orphans included).
  final List<ImportedTrackingEvent> trackingEvents;

  /// Parent-invented reminders to restore.
  final List<ImportedCustomReminder> customReminders;

  /// On/off switches to restore.
  final List<ImportedReminderSetting> reminderSettings;

  /// Dismissals to restore.
  final List<ImportedReminderDismissal> reminderDismissals;

  /// Growth measurements to restore (format-2 files only).
  final List<ImportedMeasurement> measurements;

  /// Manual reminder completions to restore (format-2 files only).
  final List<ImportedReminderCompletion> reminderCompletions;

  /// App-level preferences to restore (format-4 files only).
  ///
  /// Optional by design: a format-3 backup simply has no such section, and the
  /// app then falls back to the stored defaults (opt-in off, 09:00) — the
  /// same way it did before item 12 existed.
  final List<ImportedAppSetting> appSettings;

  /// Row counts for the confirmation summary and the success message.
  ImportCounts get counts => ImportCounts(
        babyProfiles: babyProfiles.length,
        trackingEvents: trackingEvents.length,
        customReminders: customReminders.length,
        reminderSettings: reminderSettings.length,
        reminderDismissals: reminderDismissals.length,
        measurements: measurements.length,
        reminderCompletions: reminderCompletions.length,
        appSettings: appSettings.length,
      );

  /// True when the file holds nothing worth restoring.
  ///
  /// Mirrors the export's own definition of empty (`ExportCounts.isEmpty`):
  /// reminder rows alone do not make a useful backup, but a file whose only
  /// The content, whether it's a weight measurement or a "fact" entry, must remain editable or modifiable. Otherwise...
  /// export would hand the parent a backup this build refuses to read back.
  /// Restoring a file like that would only erase the current database.
  bool get hasNoRestorableData =>
      babyProfiles.isEmpty &&
      trackingEvents.isEmpty &&
      measurements.isEmpty &&
      reminderCompletions.isEmpty;

  /// True when the file holds at least one baby profile.
  ///
  /// A file with events but no profile is restorable and legal, but leaves the
  /// app without an active baby — the UI must warn before applying it.
  bool get hasBabyProfiles => babyProfiles.isNotEmpty;
}

/// Why a file was rejected.
///
/// A CLOSED set, deliberately: each value maps to exactly one ARB key, so no
/// exception text, file name, path or `content://` URI can ever reach the
/// screen (or a screenshot). Adding a reason means adding a translation, which
/// is the point.
enum ImportRejectionReason {
  /// Not JSON at all, or not a JSON object.
  invalidJson,

  /// Valid JSON, but not a document this app wrote.
  notAMamaderaFile,

  /// `exportFormatVersion` is newer than this importer understands.
  newerFormatVersion,

  /// `databaseSchemaVersion` is newer than the installed schema: the document
  /// may carry fields this build would silently drop on restore.
  newerSchemaVersion,

  /// A table section is missing or is not an array.
  missingTable,

  /// `counts` disagrees with the payload lengths: the file cannot be trusted.
  countsMismatch,

  /// The file is well formed but holds nothing worth restoring.
  emptyFile,

  /// A row violates the contract (unknown type, duplicate id, bad timestamp…).
  invalidRow,

  /// The picked file is far bigger than any backup this app writes: the parent
  /// almost certainly picked the wrong file, so it is refused before it is read.
  fileTooLarge,

  /// The picked file could not be read at all (permission revoked, moved away).
  unreadableFile,
}

/// Thrown by [ImportRepository.parseExport] for any rejected file.
///
/// Carries only [reason] and the name of the offending [section] (a table key,
/// never a row's content), so it is safe to log.
class ImportFormatException implements Exception {
  const ImportFormatException(this.reason, {this.section});

  /// Why the file was rejected; decides the message shown to the parent.
  final ImportRejectionReason reason;

  /// Table key the problem was found in, when known (`trackingEvents`, …).
  final String? section;

  @override
  String toString() => 'ImportFormatException(${reason.name}'
      '${section == null ? '' : ', section: $section'})';
}

/// Largest backup file this app is willing to read, in bytes.
///
/// A full backup of years of entries is well under 1 MB; 5 MB is therefore not
/// a feature limit but a guard against picking a random large file (a photo,
/// a video) and waiting for it to be decoded before saying no.
const int maxBackupBytes = 5 * 1024 * 1024;

/// Rejects a picked file that is far too big to be a backup.
///
/// Pure and separate from the picker so the gate itself is testable: pass the
/// length the platform reported (`null` when it reported none) and, if the file
/// was already read, its actual byte count. Throws [ImportFormatException] with
/// [ImportRejectionReason.fileTooLarge]; it never sees file content.
void enforceBackupSizeLimit({
  required int? knownLength,
  int actualBytes = 0,
}) {
  final size = knownLength ?? actualBytes;
  if (size > maxBackupBytes) {
    throw const ImportFormatException(ImportRejectionReason.fileTooLarge);
  }
}

/// Contract for restoring the local database from an export document.
///
/// Two steps, and the split is the whole safety story:
/// - [parseExport] is pure and destructive-free. It validates the §3 contract
///   of the plan and throws [ImportFormatException] with a specific reason.
///   A failure here leaves the database untouched, by construction.
/// - [restore] is the only method that writes. It replaces the content of all
///   seven tables inside ONE transaction, so a mid-way failure rolls back to
///   the exact pre-restore state.
abstract class ImportRepository {
  /// Parses and validates [json], returning the rows to restore.
  ///
  /// Performs no database access and no file IO. Throws
  /// [ImportFormatException] for any violation; the parsed rows are still
  /// plaintext notes at this point and must not be persisted anywhere.
  Future<ParsedExport> parseExport(String json);

  /// Replaces the entire content of the seven tables with [parsed].
  ///
  /// Runs in a single transaction: delete all rows, re-insert with the ids from
  /// the file, notes re-encrypted with a fresh IV. Returns the counts actually
  /// written.
  Future<ImportCounts> restore(ParsedExport parsed);
}
