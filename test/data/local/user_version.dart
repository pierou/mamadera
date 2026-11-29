import 'package:drift/drift.dart';

/// The schema version a database file actually carries, read **from the file**.
///
/// Why this helper exists instead of `expect(db.schemaVersion, 14)`: Drift's
/// `schemaVersion` getter returns what the *Dart class* declares, never what the
/// file holds. `expect(db.schemaVersion, 14)` was therefore true even for a file
/// the migration chain had left on v13 — it only ever failed as a literal, when
/// someone bumped the schema and twelve such lines turned red at once (v15,
/// 2026-11-29). `PRAGMA user_version` is the file's own answer, and comparing it
/// to [db_const.currentSchemaVersion] asserts the thing actually worth asserting:
/// **the migration chain ran to its end** — which is exactly what a missing
/// `if (from < 15)` step would break.
Future<int> userVersionOf(GeneratedDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle())
        .read<int>('user_version');
