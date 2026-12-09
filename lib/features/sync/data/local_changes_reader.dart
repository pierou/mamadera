import 'package:drift/drift.dart' show Table, TableInfo;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/database_provider.dart';
import '../../../data/local/app_db.dart';

/// Reads the one thing the automatic-sync gate needs: *when did this phone last
/// change something a sync could carry?* (Phase B.5, `docs/PLAN-sync-auto.md`
/// D-AT6.)
///
/// The session cannot answer this itself: `SessionNothingNew` exists in the
/// state machine but nothing emits it (correction recorded in the plan, §0
/// fact 1), so a session always exchanges the whole document. Without this
/// reader every background write would arm a full export-and-handshake, which
/// is exactly the churn D-AT1(b)'s debounce exists to avoid.
///
/// The query is the union of the newest `updated_at` and newest `deleted_at`
/// across the seven syncable tables — a tombstone is a change like any other,
/// and the merge carries it (D4). One table is deliberately absent:
/// `reminder_completions` is an append-only journal with no `updated_at`
/// (app_db.dart, schema v15 note), so a completion alone does not arm a sync.
/// It rides along on the next change-driven one, and the merge dedups
/// completions by uuid, so nothing is lost — recorded here because a future
/// "why didn't it sync" bug report will start exactly there.
class LocalChangesReader {
  LocalChangesReader(this._db);

  final Future<AppDatabase> _db;

  static const String _newestSql = '''
    SELECT MAX(m) AS newest FROM (
      SELECT MAX(updated_at) AS m FROM baby_profiles
      UNION ALL SELECT MAX(updated_at) FROM tracking_events
      UNION ALL SELECT MAX(deleted_at) FROM tracking_events
      UNION ALL SELECT MAX(updated_at) FROM reminder_dismissals
      UNION ALL SELECT MAX(updated_at) FROM reminder_settings
      UNION ALL SELECT MAX(updated_at) FROM custom_reminders
      UNION ALL SELECT MAX(deleted_at) FROM custom_reminders
      UNION ALL SELECT MAX(updated_at) FROM measurements
      UNION ALL SELECT MAX(deleted_at) FROM measurements
    )
  ''';

  /// The union of syncable tables the watch depends on. Declared explicitly:
  /// a custom statement has no inferred dependencies, and without `readsFrom`
  /// its watch never re-runs (measured 2026-12-09: initial emission only).
  /// Writes that drift's generated APIs make to these tables are what the
  /// app's own inserts are — raw `customStatement` writes notify nothing, so
  /// the tests write through `into(...)` like the repositories do.
  static Set<TableInfo<Table, dynamic>> _syncedTables(AppDatabase db) =>
      <TableInfo<Table, dynamic>>{
        db.babyProfiles,
        db.trackingEvents,
        db.reminderDismissals,
        db.reminderSettings,
        db.customReminders,
        db.measurements,
      };

  /// The newest write timestamp in epoch milliseconds, or null when no
  /// syncable table has ever been written.
  Future<DateTime?> newestChangeUtc() async {
    final db = await _db;
    final row = await db.customSelect(_newestSql).getSingle();
    final newest = row.read<int?>('newest');
    return newest == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(newest, isUtc: true);
  }

  /// Emits after every committed write to a syncable table.
  ///
  /// The dependency set is declared ([_syncedTables]), so the watch re-runs
  /// when drift's generated APIs write to one of them — which is every write
  /// the app makes. Writes to tables outside the set (app_settings,
  /// profile_aliases) do not arm the timer at all: a notification-time change
  /// is not a change a peer would merge, and the exchange never fires for it.
  Stream<DateTime?> changes() async* {
    final db = await _db;
    yield* db
        .customSelect(_newestSql, readsFrom: _syncedTables(db))
        .watch()
        .map((rows) {
      final newest = rows.isEmpty ? null : rows.first.read<int?>('newest');
      return newest == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(newest, isUtc: true);
    });
  }
}

/// The reader, over the app's database. Defined here — in the sync feature's
/// data layer — because the ratchet counts `presentation → lib/data/**` and
/// the controller must not hold an `AppDatabase` in presentation code.
final localChangesReaderProvider = Provider<LocalChangesReader>((ref) {
  return LocalChangesReader(ref.watch(databaseProvider.future));
});
