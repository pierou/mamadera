/// Row identity for the two-phone merge (v1.5.0 Phase A, `PLAN-sync-phase-a.md` D7).
///
/// Phase A gives every row that can exist on two phones a stable cross-device
/// identity, because the local primary key cannot be one: `tracking_events.id`
/// is a local autoincrement, and two phones both tracking reach id 47 on their
/// own side (audit `SYNC-AUDIT-v150.md`, plan §0 fact 2). Identity therefore
/// travels in a `uuid` column generated **where the row is born**.
///
/// The values are **random v4, never derived from content** (D7): a deterministic
/// id would be a fingerprint of personal data (a hash of name plus birth date is
/// a stable identifier of a named infant), and a rename or a corrected birth
/// date would silently break identity. 122 bits from [Random.secure] cannot
/// collide meaningfully, and a random id leaks nothing about the row beside it.
///
/// Why this is twelve lines rather than the `uuid` package: Phase A's charter
/// allows no new dependency (plan §10), and `AGENTS.md` audits every dependency
/// for privacy before it is added. That review surface is not worth a function
/// with no state, no I/O and no configuration. It lives beside
/// `EncryptionService` because both exist for the same promise — a row that
/// leaves the device must not identify a person by what it contains.
library;

import 'dart:math';

/// The random source. One instance for the process: `Random.secure()` is a
/// CSPRNG handle, and constructing it per call would cost a syscall per row at
/// migration time (the v15 backfill generates one uuid per existing row).
final Random _rng = Random.secure();

/// Canonical lowercase spelling of an RFC 4122 **version 4** UUID, with the
/// version and variant nibbles already constrained — so a hand-edited document
/// cannot pass for a generated value.
final RegExp _uuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

/// Groups of the dashed textual form: 8-4-4-4-12 hexadecimal digits.
const List<int> _groups = <int>[8, 4, 4, 4, 12];

/// Returns a new random (v4) UUID, lowercase, 36 characters, dashed 8-4-4-4-12.
///
/// Callers that store one never re-derive it: [newUuid] is called once, at row
/// creation, and the value is then immutable for the life of the row (D1). The
/// migration backfill and the importer's legacy path (D9) are the only other
/// producers.
String newUuid() {
  final bytes = List<int>.generate(16, (_) => _rng.nextInt(256));

  // Version 4 in the high nibble of byte 6, RFC 4122 variant (`10x`) in the two
  // high bits of byte 8. Both are masked, not assigned: the low bits stay
  // random, which is where 122 of the 128 bits live.
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  final out = StringBuffer();
  var at = 0;
  for (var g = 0; g < _groups.length; g++) {
    if (g > 0) out.write('-');
    final end = at + _groups[g] ~/ 2;
    for (; at < end; at++) {
      out.write(bytes[at].toRadixString(16).padLeft(2, '0'));
    }
  }
  return out.toString();
}

/// Whether [value] is exactly the form [newUuid] produces.
///
/// The importer uses this as a **strict** gate (plan §4): a `uuid` field that is
/// present but malformed rejects the whole document rather than being
/// re-keyed, because silently replacing an identity is how a restore duplicates
/// a row. Strictness is deliberate and has three consequences, all intended:
/// uppercase is refused (this app only ever writes lowercase, so accepting it
/// would import a value this build would then rewrite), a `v1`/`v7` UUID is
/// refused (not this shape), and the migration sentinel `''` is refused — it is
/// a database-side marker that must never appear in a document (plan §3, "poison
/// values"). A *missing* field is not this failure: that is the legacy path (D9),
/// which generates an identity at insert.
bool isUuid(String value) => _uuidPattern.hasMatch(value);
