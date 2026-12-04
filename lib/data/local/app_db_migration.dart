part of 'app_db.dart';

// ── Schema migration (onCreate / onUpgrade) and the v15 Phase A step ──────
//
// A `part` file for two reasons, both from `PLAN-v1.5.0.md` §0:
//
// * `scripts/check_architecture.py` caps a file at 800 lines, and `app_db.dart`
//   stood at 788 before v15 — the Phase A step alone would have blown the cap by
//   more than half its own size, so the ratchet had to be met by splitting, not by
//   widening `scripts/architecture_baseline.json`;
// * this is the one part of the database whose failure is irreversible on someone's
//   phone. It reads as one continuous narrative — the version ladder, then the five
//   v15 steps, then the guard — rather than interleaved with the thirty query
//   methods that have nothing to do with upgrading.
//
// Same library as `app_db.dart`: same imports, same private scope, no new boundary
// to reason about. `AppDatabase.assertNoPhaseASentinel` lives here for the same
// reason it lives in `AppDatabase`: it is the migration's own assertion, reachable
// without a migration so `migration_v14_to_v15_test.dart` can prove it throws.

/// Tables that gain `uuid` + `updated_at` + `deleted_at` in schema v15, in the
/// order their columns are declared (the v15 migration iterates this list).
///
/// Listed once because three code paths must agree on it — the `ALTER`s, the
/// backfill and the assertion that the backfill finished — and a table silently
/// missing from one of them is a table whose rows cannot take part in a merge.
const List<String> _phaseAUuidTables = <String>[
  'tracking_events',
  'measurements',
  'custom_reminders',
];

/// Tables whose identity is already their primary key: they need a write stamp
/// and nothing else (`PLAN-sync-phase-a.md` §3).
const List<String> _phaseAStampOnlyTables = <String>[
  'reminder_settings',
  'reminder_dismissals',
  'baby_profiles',
];

/// The v15 no-sentinel assertion, **reachable without a migration**.
///
/// Public for `test/data/local/migration_v14_to_v15_test.dart`: an assertion
/// that can never be seen to fire is indistinguishable from a log line, and the
/// only way to prove it throws is to hand it a database that still carries a
/// sentinel — which the migration itself cannot produce on purpose. Same
/// reason `_promoteActiveProfile` is callable rather than inlined (B31).
Future<void> assertNoPhaseASentinel(DatabaseConnectionUser database) async {
  for (final table in _phaseAUuidTables) {
    await _assertNoSentinel(database, table, 'uuid',
        Variable.withString(db_const.phaseAUuidSentinel));
    await _assertNoSentinel(database, table, 'updated_at',
        Variable.withInt(db_const.phaseAStampSentinel));
  }
  await _assertNoSentinel(database, 'reminder_completions', 'uuid',
      Variable.withString(db_const.phaseAUuidSentinel));
  for (final table in _phaseAStampOnlyTables) {
    await _assertNoSentinel(database, table, 'updated_at',
        Variable.withInt(db_const.phaseAStampSentinel));
  }
}

/// One `count(*)` guard: throws if any row of [table] still carries [column] =
/// [sentinel].
Future<void> _assertNoSentinel(
  DatabaseConnectionUser database,
  String table,
  String column,
  Variable<Object> sentinel,
) async {
  final result = await database.customSelect(
    'SELECT COUNT(*) AS n FROM $table WHERE $column = ?',
    variables: [sentinel],
  ).getSingle();
  final left = result.read<int>('n');
  if (left != 0) {
    throw StateError(
      'v15 Phase A backfill incomplete: $left row(s) of $table still carry '
      '$column = ${sentinel.value}. Refusing to report the migration as done — '
      'a row without a uuid or a stamp loses data silently in the first merge.',
    );
  }
}

/// The schema migration of [AppDatabase] (applied through `with` on the class): the version ladder from v7 to v15,
/// and the five steps of the v15 Phase A column, split out of `app_db.dart`
/// (see the file header). A mixin rather than free functions because its steps
/// read the tables of the database they migrate (`m.createTable(profileAliases)`),
/// which is exactly what a mixin `on` that database can do without a parameter.
mixin _AppDatabaseMigration on _$AppDatabase {
  /// SQL indexes are automatically created during the database initialization process.
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          // Create indexes after the tables.
          await m.database.customStatement(
              'CREATE INDEX IF NOT EXISTS idx_tracking_events_type ON tracking_events(type)');
          await m.database.customStatement(
              'CREATE INDEX IF NOT EXISTS idx_tracking_events_timestamp_type ON tracking_events(timestamp DESC, type)');
          // Index v11: Without them, new installations would only have...
          // two historical indexes, while the migrated databases have four—one.
          // A barely perceptible gap in the test, but visible when scrolling on a phone.
          await m.database.customStatement(
              'CREATE INDEX IF NOT EXISTS idx_measurements_baby_kind_recorded ON measurements(baby_id, kind, recorded_at DESC)');
          await m.database.customStatement(
              'CREATE INDEX IF NOT EXISTS idx_reminder_completions_baby_item ON reminder_completions(baby_id, item_id, completed_at DESC)');
          // Phase A (v15): the uuid UNIQUE indexes, from the same helper the v15
          // migration calls — one spelling of four statements that two code paths
          // must agree on (`PLAN-v1.5.0.md` D13). This file's own v11 comment
          // records what happens when only one path creates them, and here the gap
          // would not even be cosmetic: the UNIQUE index is the constraint that
          // makes a duplicated row identity impossible.
          await _phaseACreateUuidIndexes(m);
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // v2 → v3 : ajout de la table reminder_dismissals
          if (from < 3) {
            await m.createTable(reminderDismissals);
            // Recreate the indexes if they are missing (safely, using the "IF NOT EXISTS" clause).
            await m.database.customStatement(
                'CREATE INDEX IF NOT EXISTS idx_tracking_events_type ON tracking_events(type)');
            await m.database.customStatement(
                'CREATE INDEX IF NOT EXISTS idx_tracking_events_timestamp_type ON tracking_events(timestamp DESC, type)');
          }
          // v3 → v4 : ajout de baby_profiles + baby_id nullable sur tracking_events (backward compatible)
          if (from < 4) {
            await m.createTable(babyProfiles);
            await m.database.customStatement(
                'ALTER TABLE tracking_events ADD COLUMN baby_id TEXT');
          }
          // v4 → v5: Added a subtype column and migrated legacy data (health subtypes within wasteType).
          if (from < 5) {
            await m.database.customStatement(
                'ALTER TABLE tracking_events ADD COLUMN subtype TEXT');
            // Migrate health events: copy the `wasteType` field to `subtype` and then delete the `wasteType` field.
            await m.database.customStatement(
                "UPDATE tracking_events SET subtype = waste_type, waste_type = NULL WHERE type = 'sante'");
            // Migrate the feeding events: set the default subtype to 'breast' (the 'bottle' subtype was never being saved).
            await m.database.customStatement(
                "UPDATE tracking_events SET subtype = 'sein' WHERE type = 'miam' AND subtype IS NULL");
          }
          // v5 → v6 : ajout de la colonne quantity (volume ml feeding / minutes sleep)
          if (from < 6) {
            await m.database.customStatement(
                'ALTER TABLE tracking_events ADD COLUMN quantity REAL');
          }
          // v6 → v7 : migration des valeurs de subtype feeding (sein/bib → natural/artificial)
          if (from < 7) {
            await m.database.customStatement(
                "UPDATE tracking_events SET subtype = 'natural' WHERE type = 'miam' AND (subtype IS NULL OR subtype IN ('sein', 'naturel'))");
            await m.database.customStatement(
                "UPDATE tracking_events SET subtype = 'artificial' WHERE type = 'miam' AND subtype IN ('bib', 'artificiel')");
          }
          // v7 → v8: Create the `reminder_settings` if it doesn't already exist.
          // The table was declared in the @DriftDatabase but was never actually created.
          // `onUpgrade`: Any database created before version 7 (versions 3 through 6) would be upgraded to version 8.
          // without the table, and any reading/writing of reminder settings.
          // It failed with the error "no such table: reminder_settings".
          // IF NOT EXISTS: For new installations (onCreate → createAll).
          // already possess.
          if (from < 8) {
            await m.database.customStatement(
              'CREATE TABLE IF NOT EXISTS reminder_settings ('
              'item_id TEXT NOT NULL PRIMARY KEY,'
              'enabled BOOLEAN NOT NULL'
              ')',
            );
          }
          // v8 → v9: Added the "texture" column (consistency of stools).
          // Set to NULL for all layers that have already been saved: this ensures that...
          // It's impossible to determine the texture of a banknote that has already been marked.
          if (from < 9) {
            await m.database.customStatement(
                'ALTER TABLE tracking_events ADD COLUMN texture TEXT');
          }
          // v9 → v10: Personalized reminders table. The `m.createTable` function is being reintroduced.
          // The DDL for the "Drift" table (auto_increment); new installations for it.
          // already receive data in `onCreate` → `createAll`.
          if (from < 10) {
            await m.createTable(customReminders);
          }

          // v10 → v11 : trois mouvements, un seul passage.
          // (a) `reminder_settings` and `reminder_dismissals` are reset by the baby:
          // A reminder that is disabled for one user is no longer disabled for the other (item M).
          //  (b) `custom_reminders` gagne `baby_id` + `completion_source` et surtout
          // `subtype_value` is nullable, which `ALTER TABLE` cannot handle: the...
          //      table est reconstruite.
          //  (c) deux tables neuves : `measurements` et `reminder_completions`.
          // Composite primary keys declare `baby_id NOT NULL`: SQLite allows this.
          // NULL values are allowed in a composite key, and duplicates are permitted (verified in SQLite 3.51).
          // This would result in two "shared" lines for the same reminder. The sentinel.
          // `''` means "all babies."
          // The IDs for `custom_reminders` are explicitly copied: the key.
          // d'extinction `custom_<id>` de `reminder_settings` s'y rapporte, changer un id
          // It would disable a random reminder.
          if (from < 11) {
            // (a) settings
            await m.database.customStatement('''
              CREATE TABLE reminder_settings_new (
                baby_id TEXT    NOT NULL DEFAULT '',
                item_id TEXT    NOT NULL,
                enabled BOOLEAN NOT NULL,
                PRIMARY KEY (baby_id, item_id)
              )''');
            await m.database.customStatement(
                'INSERT INTO reminder_settings_new (baby_id, item_id, enabled) '
                "SELECT '', item_id, enabled FROM reminder_settings");
            await m.database.customStatement('DROP TABLE reminder_settings');
            await m.database.customStatement(
                'ALTER TABLE reminder_settings_new RENAME TO reminder_settings');

            // (a) dismissals
            await m.database.customStatement('''
              CREATE TABLE reminder_dismissals_new (
                baby_id      TEXT    NOT NULL DEFAULT '',
                item_id      TEXT    NOT NULL,
                dismissed_at TIMESTAMP NOT NULL,
                PRIMARY KEY (baby_id, item_id)
              )''');
            await m.database.customStatement(
                'INSERT INTO reminder_dismissals_new (baby_id, item_id, dismissed_at) '
                "SELECT '', item_id, dismissed_at FROM reminder_dismissals");
            await m.database.customStatement('DROP TABLE reminder_dismissals');
            await m.database.customStatement(
                'ALTER TABLE reminder_dismissals_new RENAME TO reminder_dismissals');

            // (b) custom reminders — rebuilt for the nullable subtype_value
            await m.database.customStatement('''
              CREATE TABLE custom_reminders_new (
                id               INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                baby_id          TEXT    NOT NULL DEFAULT '',
                label            TEXT    NOT NULL,
                subtype_value    TEXT,
                frequency        TEXT    NOT NULL,
                interval_days    INTEGER,
                completion_source TEXT   NOT NULL DEFAULT 'from_events'
              )''');
            await m.database.customStatement(
                'INSERT INTO custom_reminders_new (id, baby_id, label, subtype_value, frequency, interval_days) '
                "SELECT id, '', label, subtype_value, frequency, interval_days FROM custom_reminders");
            await m.database.customStatement('DROP TABLE custom_reminders');
            await m.database.customStatement(
                'ALTER TABLE custom_reminders_new RENAME TO custom_reminders');
            // Safety net: An AUTOINCREMENT field that has been renamed can restart from 1 and potentially cause conflicts.
            // With a copied ID. The migration test catches it; the line prevents it.
            await m.database.customStatement(
                'UPDATE sqlite_sequence SET seq = (SELECT COALESCE(MAX(id), 0) FROM custom_reminders) '
                "WHERE name = 'custom_reminders'");

            // (c) new tables (drift emits the DDL from the classes above)
            await m.createTable(measurements);
            await m.createTable(reminderCompletions);

            await m.database.customStatement(
                'CREATE INDEX IF NOT EXISTS idx_measurements_baby_kind_recorded '
                'ON measurements(baby_id, kind, recorded_at DESC)');
            await m.database.customStatement(
                'CREATE INDEX IF NOT EXISTS idx_reminder_completions_baby_item '
                'ON reminder_completions(baby_id, item_id, completed_at DESC)');
          }

          // v11 → v12:  Added a `unit` designation to each quantity listed (BACKLOG B1).
          //
          // The meaning of `quantity` was **inferred** from the type and subtype; the...
          // the day when `natural` legitimately refers to milliliters (expressed breast milk) or...
          // minutes (timed feedings), inference is no longer sufficient: a...
          // line, two units, with nothing to distinguish them. The unit becomes a...
          // Data from the line.
          //
          // The "backfill" refers to **the unit that the parent saw on the screen**, and never anything else.
          // A guessed intention: a parent who noticed a child holding their breasts read.
          // "20 ml," so the line represents 20 ml. Convert a line.
          // `natural` could invent a measurement in minutes that has never existed before.
          // calculation. There's no arithmetic involved in this section – that's the rule, not an option.
          // oubli.
          //
          // `ALTER TABLE … ADD COLUMN … NOT NULL DEFAULT` is additive and legal
          // on SQLite, even on a populated table. However, a migration is still required, which...
          // downgrade: unable to undo; hence, the use of an emulator on a...
          // device that already contains data from version 11 (AGENTS.md).
          if (from < 12) {
            await m.database.customStatement(
                "ALTER TABLE tracking_events ADD COLUMN unit TEXT NOT NULL DEFAULT 'ml'");
            // The backfill covers every combination where `quantity` is
            // non-null: `dodo` → minutes, `miam` + `solid` → grams, and the
            // remaining rows keep the ALTER's default (`ml`). `sante` and
            // `caca` rows have NULL quantity, so two UPDATEs suffice.
            await m.database.customStatement(
                "UPDATE tracking_events SET unit = 'min' WHERE type = 'dodo'");
            await m.database
                .customStatement("UPDATE tracking_events SET unit = 'g' "
                    "WHERE type = 'miam' AND subtype = 'solid'");

            // Reassign the `''` ("installation without profile") sentinel rows
            // to the single baby where ownership is unambiguous (fix for the
            // v1.2.0 cross-baby leak). On a one-baby install, the pre-isolation
            // state was unambiguously that baby's — keeping it in the
            // profileless scope would save nothing and reassigning it to
            // someone else would destroy it. With zero or multiple babies the
            // ownership cannot be told: the rows stay under `''`, profileless
            // and invisible (decision of 2026-10-04).
            final babies = await m.database
                .customSelect('SELECT COUNT(*) AS n FROM baby_profiles')
                .getSingle();
            final babyCount = babies.read<int>('n');
            if (babyCount == 1) {
              final baby = await m.database
                  .customSelect('SELECT id FROM baby_profiles')
                  .getSingle();
              final babyId = baby.read<String>('id');
              for (final table in [
                'reminder_settings',
                'reminder_dismissals',
                'reminder_completions',
                'custom_reminders',
              ]) {
                await m.database.customStatement(
                  'UPDATE $table SET baby_id = ? WHERE baby_id = ?',
                  [babyId, db_const.sharedBabyId],
                );
              }
            }
          }

          // v12 → v13: `app_settings` table (roadmap item 12) — app-level
          // notification preferences (opt-in flag + preferred time of day).
          // Purely additive: one CREATE TABLE, no rekey, no data movement,
          // no sentinel (the table has no baby dimension).
          if (from < 13) {
            await m.createTable(appSettings);
          }

          // v13 → v14: per-(baby, item) overrides + per-reminder hour + removal
          // (BACKLOG B30 / B33, PLAN-v1.4.0 D-R2/D-R3), then the B6 seed (D-R1).
          //
          // Purely additive — eight `ALTER TABLE … ADD COLUMN`, the v12
          // precedent — no table rebuild and no rekey (a rebuild would be
          // B31-class irreversible and nothing here needs one). Every column is
          // NULL by default except `removed`, which needs its DEFAULT for the
          // NOT NULL to be legal on a populated table at all.
          //
          // The ALTER order is the [ReminderSettings] declaration order: the
          // schema-parity test compares PRAGMA column lists *in order* between
          // a fresh install and a migrated one, so a reshuffled ALTER would
          // report a difference that is only cosmetic.
          if (from < 14) {
            await m.database.customStatement(
                'ALTER TABLE reminder_settings ADD COLUMN time TEXT');
            await m.database.customStatement(
                'ALTER TABLE reminder_settings ADD COLUMN label TEXT');
            await m.database.customStatement(
                'ALTER TABLE reminder_settings ADD COLUMN frequency TEXT');
            await m.database.customStatement(
                'ALTER TABLE reminder_settings ADD COLUMN interval_days INTEGER');
            await m.database.customStatement(
                'ALTER TABLE reminder_settings ADD COLUMN frequency_date TEXT');
            await m.database.customStatement(
                'ALTER TABLE reminder_settings ADD COLUMN end_date TEXT');
            await m.database.customStatement(
                'ALTER TABLE reminder_settings ADD COLUMN end_age_months INTEGER');
            await m.database.customStatement(
                'ALTER TABLE reminder_settings ADD COLUMN removed INTEGER NOT NULL DEFAULT 0');

            // B33 Part 1 (M3): a custom reminder's one-shot occurrence day, in the
            // same v14 batch. Same shape as `interval_days` beside it — the
            // frequency's parameter stored with the frequency — and the reason it
            // could not wait for a later version: the codec has to be lossless
            // from the first day a `one_time` row can exist, and a column that is
            // not exported is a restore hole (AGENTS.md).
            await m.database.customStatement(
                'ALTER TABLE custom_reminders ADD COLUMN frequency_date TEXT');

            // B6 (D-R1): the Vitamin D reminder is no longer on by default for
            // a *new* baby, which silently turns it OFF for an existing parent
            // whose row is absent — "absent" used to mean "on". So every scope
            // that predates v14 gets an explicit `enabled = 1` row: their
            // behaviour stays byte-identical, and the choice becomes visible
            // and flippable (owner decision A: "until manual turning off").
            //
            // INSERT-only, guarded by NOT EXISTS: an existing row — in
            // particular a parent who already turned it off (`enabled = 0`) —
            // is never updated. The seed writes 1 or nothing, never 0.
            await m.database.customStatement(db_const.vitaminDSeedInsert);
          }

          // v14 → v15: Phase A row identity, write stamps and tombstones
          // (BACKLOG B3 Phase A, `PLAN-sync-phase-a.md` §3, `PLAN-v1.5.0.md`
          // D12/D13). **Irreversible** — a generated uuid cannot be un-generated
          // — so this migration is gated by the AGENTS.md emulator pass on a
          // device that already holds v14 data, exactly as the v12 re-key was.
          //
          // Five steps, and the order *is* the content:
          //  1. `ALTER TABLE` with the sentinel `DEFAULT`. SQLite refuses the bare
          //     `NOT NULL` form on a populated table (`Cannot add a NOT NULL column
          //     with default value NULL`, verified against sqlite 3.54 in the plan),
          //     and there is no way to add the constraint later without a table
          //     rebuild — the B31-class move this release rules out.
          //  2. the new `profile_aliases` table, where `NOT NULL` needs no default.
          //  3. the backfill: one uuid per existing row from the tested generator,
          //     every row stamped with **one** instant, so all pre-Phase-A rows are
          //     equally old to a merge and none of them wins a clash by accident.
          //  4. the UNIQUE indexes — after step 3, never before: while two
          //     sentinel `''` rows exist, creating the index fails outright.
          //  5. the assertion that no sentinel survived. `''` and `0` are poison
          //     values: a row that escapes step 3 loses every later comparison to a
          //     file silently, so this throws instead of logging (plan §3 step 4).
          if (from < 15) {
            await _phaseAAddColumns(m);
            await m.createTable(profileAliases);
            await _phaseABackfill(m);
            await _phaseACreateUuidIndexes(m);
            await _phaseAAssertNoSentinel(m);
          }
        },
      );

  /// v15 step 1 — the Phase A columns, exactly in the order they are declared on
  /// the table classes, because `ALTER TABLE` appends and `schema_parity_test`
  /// compares PRAGMA column lists **in order** between a fresh install and a
  /// migrated one (the v14 comment above records the same trap).
  ///
  /// Every NOT NULL column carries the sentinel default; `deleted_at` is nullable
  /// and needs none. The sentinel is removed by [_phaseABackfill] and asserted away
  /// by [_phaseAAssertNoSentinel] — it is scaffolding, not data. Each `ALTER` goes
  /// through [_addColumnIfMissing], which is what makes this step survivable for a
  /// database whose tables were created by an earlier step of the same migration.
  Future<void> _phaseAAddColumns(Migrator m) async {
    for (final table in _phaseAUuidTables) {
      await _addColumnIfMissing(m, table, 'uuid',
          "uuid TEXT NOT NULL DEFAULT '${db_const.phaseAUuidSentinel}'");
      await _addColumnIfMissing(
          m,
          table,
          'updated_at',
          'updated_at INTEGER NOT NULL DEFAULT '
              '${db_const.phaseAStampSentinel}');
      await _addColumnIfMissing(m, table, 'deleted_at', 'deleted_at INTEGER');
    }

    // The append-only journal takes identity only: no edit, no delete, so no
    // stamp and no tombstone (plan §3).
    await _addColumnIfMissing(m, 'reminder_completions', 'uuid',
        "uuid TEXT NOT NULL DEFAULT '${db_const.phaseAUuidSentinel}'");

    // These three already have their identity in the primary key, so a stamp is
    // all a merge needs to resolve a clash.
    for (final table in _phaseAStampOnlyTables) {
      await _addColumnIfMissing(
          m,
          table,
          'updated_at',
          'updated_at INTEGER NOT NULL DEFAULT '
              '${db_const.phaseAStampSentinel}');
    }
  }

  /// `ALTER TABLE … ADD COLUMN`, **skipped when the column is already there**.
  ///
  /// Not defensive padding: the v15 test run found the failure this guards. Some of
  /// these tables are *created* by an earlier step of the same `onUpgrade` through
  /// `m.createTable`, which builds them from the **current** Drift definition — so a
  /// device on schema v10 reaching v15 runs `from < 11` → `createTable(measurements)`
  /// (which already has `uuid`), and the unguarded `from < 15` ALTER then died with
  /// `duplicate column name: uuid`. That is not a test artifact: it is an upgrade
  /// crash for every install older than the table, which is exactly the population a
  /// migration exists for. `measurements` and `reminder_completions` hit it; `baby`
  /// `_profiles` and `reminder_dismissals` hit it for pre-v4/v3 installs;
  /// `custom_reminders` and `reminder_settings` escaped only because the v11 step
  /// rebuilds them from raw SQL without the new columns — a luck the next schema step
  /// must not inherit. Recorded in `PLAN-v1.5.0.md` §3.
  ///
  /// `PRAGMA table_info` used as a table-valued function needs SQLite 3.16; the
  /// bundled native SQLite on both targets is far newer.
  Future<void> _addColumnIfMissing(
    Migrator m,
    String table,
    String column,
    String definition,
  ) async {
    final present = await m.database.customSelect(
      "SELECT 1 AS present FROM pragma_table_info('$table') WHERE name = ?",
      variables: [Variable.withString(column)],
    ).getSingleOrNull();
    if (present != null) return;
    await m.database
        .customStatement('ALTER TABLE $table ADD COLUMN $definition');
  }

  /// v15 step 3 — give every existing row the identity it never needed until two
  /// phones existed, and stamp it as of the migration.
  ///
  /// A Dart loop rather than a SQL expression on purpose: the uuid must come from
  /// the *tested* generator (`core/services/uuid.dart`, D7) — SQLite has no
  /// `uuid()` — and row counts here are a phone lifetime of rows, thousands at
  /// most, so the loop is not a performance question.
  ///
  /// One `instant` for the whole migration, deliberately: rows written before
  /// Phase A cannot be ordered against each other by a timestamp they never had,
  /// and inventing per-row times from `rowid` would claim a knowledge the database
  /// does not have. Equal stamps resolve every clash the same way — local wins
  /// (D3), which is the rule the plan chose for exactly that reason.
  Future<void> _phaseABackfill(Migrator m) async {
    final instant = DateTime.now().millisecondsSinceEpoch;

    for (final table in _phaseAUuidTables) {
      final rows = await m.database.customSelect(
        'SELECT id FROM $table WHERE uuid = ?',
        variables: [Variable.withString(db_const.phaseAUuidSentinel)],
      ).get();
      for (final row in rows) {
        await m.database.customStatement(
          'UPDATE $table SET uuid = ?, updated_at = ? WHERE id = ?',
          [newUuid(), instant, row.read<int>('id')],
        );
      }
    }

    final completions = await m.database.customSelect(
      'SELECT id FROM reminder_completions WHERE uuid = ?',
      variables: [Variable.withString(db_const.phaseAUuidSentinel)],
    ).get();
    for (final row in completions) {
      await m.database.customStatement(
        'UPDATE reminder_completions SET uuid = ? WHERE id = ?',
        [newUuid(), row.read<int>('id')],
      );
    }

    for (final table in _phaseAStampOnlyTables) {
      await m.database.customStatement(
        'UPDATE $table SET updated_at = ? WHERE updated_at = ?',
        [instant, db_const.phaseAStampSentinel],
      );
    }
  }

  /// The uuid UNIQUE indexes.
  ///
  /// Called from **both** `onCreate` and the v15 `onUpgrade` step (D13) — this
  /// file's own v11 comment records the cost of the other way, indexes that only
  /// migrated databases ever had. In the migration the call site matters: it runs
  /// **after** the backfill, because while two sentinel `''` rows exist the
  /// creation fails outright. `IF NOT EXISTS` keeps a re-run of a half-applied
  /// migration from failing on the duplicate.
  Future<void> _phaseACreateUuidIndexes(Migrator m) async {
    for (final table in _phaseAUuidTables) {
      await m.database.customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_${table}_uuid '
        'ON $table(uuid)',
      );
    }
    await m.database.customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_reminder_completions_uuid '
      'ON reminder_completions(uuid)',
    );
  }

  /// v15 step 5 — the migration refuses to claim success while a poison value is
  /// still in the database.
  ///
  /// Not a log line, and deliberately so. A row left at `uuid = ''` has no
  /// identity, so a merge cannot find it again: the parent's other phone imports
  /// it as a *new* event and the history doubles. A row left at `updated_at = 0`
  /// loses every comparison to a file, so the parent's own newest edits lose a
  /// clash they did not know was happening. Both failures are silent, both are
  /// data, and neither is worth shipping quietly: a device that fails here fails
  /// loudly at the upgrade and reaches a developer.
  ///
  /// The same assertions are a migration test (`migration_v14_to_v15_test.dart`),
  /// which is what makes them safe to keep as an exception rather than a warning.
  Future<void> _phaseAAssertNoSentinel(Migrator m) =>
      assertNoPhaseASentinel(m.database);
}
