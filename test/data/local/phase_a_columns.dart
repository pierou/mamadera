/// The columns **v15** adds, per table — one list for the three tests that have
/// to agree about it.
///
/// * `migration_v14_to_v15_test.dart` asserts a migrated v14 file gained exactly
///   these;
/// * `schema_parity_test.dart` tolerates the sentinel `DEFAULT` a migrated file
///   keeps **forever** on these columns and nowhere else (D18);
/// * `real_file_migration_v11_to_v12_test.dart` drops them again to fabricate a
///   file that genuinely is v11.
///
/// Keyed by table, values in `ALTER TABLE` order — which is the order a migrated
/// file appends them, and `schema_parity_test` compares column **order**.
const Map<String, List<String>> phaseAColumnsByTable = {
  'baby_profiles': ['updated_at'],
  'tracking_events': ['uuid', 'updated_at', 'deleted_at'],
  'reminder_dismissals': ['updated_at'],
  'reminder_settings': ['updated_at'],
  'custom_reminders': ['uuid', 'updated_at', 'deleted_at'],
  'measurements': ['uuid', 'updated_at', 'deleted_at'],
  'reminder_completions': ['uuid'],
};

/// The UNIQUE indexes on the v15 `uuid` columns (`_phaseACreateUuidIndexes`).
///
/// Needed by any test that *removes* a v15 column: SQLite refuses
/// `ALTER TABLE … DROP COLUMN` on an indexed column, so the index has to go
/// first.
const List<String> phaseAUuidIndexes = [
  'idx_tracking_events_uuid',
  'idx_measurements_uuid',
  'idx_custom_reminders_uuid',
  'idx_reminder_completions_uuid',
];

/// Defaults that may exist on a **migrated** file and must not exist on a fresh
/// one, keyed `table.column`, valued the `dflt_value` SQLite reports as
/// `schema_parity_test` normalises it (upper-cased, quotes and spaces stripped).
///
/// This is **D18**'s allowlist, and every entry has the same origin: an
/// `ALTER TABLE … ADD COLUMN … NOT NULL DEFAULT <x>` that SQLite required in
/// order to touch a populated table at all (the bare `NOT NULL` form is refused),
/// and whose default cannot be removed afterwards without rebuilding the table —
/// the irreversible, B31-class move this release rules out. The `DEFAULT` is
/// scaffolding, not data: no application write path can inherit it, because the
/// Dart columns deliberately carry none, so `Companion.insert` does not compile
/// unless the column is named (D12).
/// Kept exhaustive and per-table on purpose. A tolerance keyed by column name
/// alone would also forgive a future `DEFAULT` on a *different* table's column of
/// the same name, which is precisely the kind of widening that happens by
/// accident.
const Map<String, String> scaffoldingDefaults = {
  // v12 — the unit of `quantity`. Shipped unnoticed from v12 to v15: the parity
  // test compared only the five v11 tables and `tracking_events` was deliberately
  // absent from that scope, so nobody had ever looked.
  'tracking_events.unit': 'ML',
  // v15 — the Phase A sentinels (`phaseAUuidTables` get all three columns).
  'tracking_events.uuid': '',
  'tracking_events.updated_at': '0',
  'measurements.uuid': '',
  'measurements.updated_at': '0',
  'custom_reminders.uuid': '',
  'custom_reminders.updated_at': '0',
  'reminder_completions.uuid': '',
  'reminder_settings.updated_at': '0',
  'reminder_dismissals.updated_at': '0',
  'baby_profiles.updated_at': '0',
};

/// The Phase A columns of [table], empty when the table has none.
List<String> phaseAColumnsOf(String table) =>
    phaseAColumnsByTable[table] ?? const <String>[];
