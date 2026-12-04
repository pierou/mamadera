part of 'import_repository_impl.dart';

// ── Field extraction ─────────────────────────────────────────────────────
//
// Explicit helpers rather than `as` casts everywhere: the analyzer runs with
// strict-casts/strict-raw-types, and every rejection must name its section so
// the parent gets "the file is malformed" and not a Dart type message.

String _requiredString(Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value is! String || value.isEmpty) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return value;
}

String? _optionalString(Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value == null) return null;
  if (value is! String) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return value;
}

int _requiredInt(Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value is! int) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return value;
}

int? _optionalPositiveInt(
    Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value == null) return null;
  if (value is! int || value < 1) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return value;
}

/// An optional whole number (`null` when the key is absent).
///
/// Not the same as [_optionalPositiveInt]: some optional integers are legitimately
/// zero — `end_age_months: 0` means "ends on the birthdate" (D-R5), and a helper
/// that silently rejected 0 would turn a real choice into a rejected backup.
int? _optionalInt(Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value == null) return null;
  if (value is! int) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return value;
}

/// An optional boolean (`null` when the key is absent, which is every file older
/// than the column). A non-boolean is refused: coercing `"yes"`/`1`/`0` would let
/// a hand-edited file decide what "removed" means.
bool? _optionalBool(Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value == null) return null;
  if (value is! bool) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return value;
}

double? _optionalFiniteDouble(
    Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value == null) return null;
  if (value is! num) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  final converted = value.toDouble();
  if (!converted.isFinite) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return converted;
}

bool _boolWithTrueDefault(
    Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value == null) return true;
  if (value is! bool) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return value;
}

/// Instant stored as epoch SECONDS, with the ISO twin as fallback.
DateTime _seconds(
    Map<String, dynamic> row, String epochKey, String isoKey, String section) {
  final epoch = row[epochKey];
  if (epoch is int) {
    return _checkRange(
        DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true),
        section);
  }
  if (epoch == null) {
    final iso = row[isoKey];
    if (iso is String) {
      final parsed = DateTime.tryParse(iso);
      if (parsed != null) return _checkRange(parsed, section);
    }
  }
  throw ImportFormatException(ImportRejectionReason.invalidRow,
      section: section);
}

/// Instant stored as epoch MILLISECONDS (`baby_profiles.birth_date`), with the
/// ISO twin as fallback.
int _milliseconds(
    Map<String, dynamic> row, String epochKey, String isoKey, String section) {
  final epoch = row[epochKey];
  if (epoch is int) {
    _checkRange(
        DateTime.fromMillisecondsSinceEpoch(epoch, isUtc: true), section);
    return epoch;
  }
  if (epoch == null) {
    final iso = row[isoKey];
    if (iso is String) {
      final parsed = DateTime.tryParse(iso);
      if (parsed != null) {
        _checkRange(parsed, section);
        return parsed.millisecondsSinceEpoch;
      }
    }
  }
  throw ImportFormatException(ImportRejectionReason.invalidRow,
      section: section);
}

/// Rejects instants outside 1990-2100: a wrong unit (milliseconds where seconds
/// were expected, a hand-edited value) lands there, and restoring it would put
/// a baby event in 1970 with nothing raised to notice.
DateTime _checkRange(DateTime moment, String section) {
  final utc = moment.toUtc();
  if (utc.isBefore(_plausibleMin) || !utc.isBefore(_plausibleMax)) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return moment;
}

/// Optional row identity (format 6, D9/D15): the strict gate from
/// `core/services/uuid.dart`.
///
/// Absent is the legacy path — every format ≤ 5 row, where the restore
/// generates an identity at insert. Present means the file claims to carry
/// one, and a claim is checked: `isUuid` refuses the migration sentinel `''`
/// (a database-side poison value that a file must never contain), uppercase
/// (this app only ever writes lowercase), and every non-v4 shape. A malformed
/// identity is a bug on the exporting device or a hand-edit, and re-keying it
/// silently is how a restore duplicates a row — so the file is refused.
String? _optionalUuid(Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value == null) return null;
  if (value is! String || !isUuid(value)) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  return value;
}

/// Optional epoch-MILLISECONDS instant (format 6): absent is the legacy path,
/// present must be a plausible millisecond value.
///
/// The range check reuses [_checkRange] on purpose: the sentinel `0` is a
/// database-side poison value (a stamp that escapes it loses every D3
/// comparison to the file, silently), and `0` fails the 1990 lower bound just
/// like any other out-of-range number. There is deliberately no ISO fallback —
/// a stamp is machine state, not a moment the parent can read, and an exporter
/// that wrote one in ISO form is not an exporter.
int? _optionalEpochMillis(
    Map<String, dynamic> row, String key, String section) {
  final value = row[key];
  if (value == null) return null;
  if (value is! int) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
  _checkRange(DateTime.fromMillisecondsSinceEpoch(value, isUtc: true), section);
  return value;
}

void _requireUnique(Object id, Set<Object> seen, String section) {
  if (!seen.add(id)) {
    throw ImportFormatException(ImportRejectionReason.invalidRow,
        section: section);
  }
}

/// Deterministic `(birthDate, id)` ordering, the same one
/// `AppDatabase.getActiveBabyProfile` uses to pick the active profile.
ImportedBabyProfile _firstByBirthDateThenId(
    List<ImportedBabyProfile> profiles) {
  var first = profiles.first;
  for (final candidate in profiles) {
    final earlier = candidate.birthDateEpochMs < first.birthDateEpochMs ||
        (candidate.birthDateEpochMs == first.birthDateEpochMs &&
            candidate.id.compareTo(first.id) < 0);
    if (earlier) first = candidate;
  }
  return first;
}
