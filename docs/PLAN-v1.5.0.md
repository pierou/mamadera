# PLAN — mamadera v1.5.0 (`1.5.0+18`, drift schema v15, export format 6)

Status: **in progress** on `release/v1.5.0`, cut from `origin/develop` @ `d203144` (2026-11-29).
Executes `docs/PLAN-sync-phase-a.md` (Phase A: two-phone merge over the share sheet), whose §0–§12
remain the design source of truth — **cite that file, do not re-derive it**. This file adds only what
the two code audits (`docs/SYNC-AUDIT-v150.md`) forced: **D10–D17**, the milestone order, and two
corrections to the plan's own claims about Drift.

## 0. Gate that precedes everything

`PLAN-sync-phase-a.md` **D8**: one big schema step per release, verified in the field between, and
*"not in the same release as B30/B33"*. v1.5.0's migration gate assumes **v14 → v15 is the field
path**, so:

- the branch may be built, reviewed and opened as a PR **now**;
- it must **not merge into `develop`** until v1.4.0 (`1.4.0+17`, schema v14) is published on all three
  stores and the v14 migration has been seen upgrading real data. As of 2026-11-29 v1.4.0 is tagged
  with the Play upload still pending, so this is an open gate, not a formality.

Hard rules inherited from v1.4.0 §0 and unchanged here: **no new dependency** (Phase A's charter says
the same: D7 builds UUIDs in-house), **one schema step and one export format** (v14→v15, 5→6, once,
no column deferred to a "1.5.1"), `make ci` green at the last milestone, and the AGENTS.md emulator
gate before the PR. `scripts/check_architecture.py` caps a file at **800 lines** (`MAX_FILE_LINES`) —
the importer is already at 712, so its Phase A additions are `part` files and the merge core is its
own new file. **`app_db.dart` needed the same treatment** (M2, 2026-11-29): it stood at 788 lines,
twelve under the cap, and the Phase A step is ~530 lines of migration and guard. The migration ladder,
the five v15 steps and the no-sentinel assertion now live in
`lib/data/local/app_db_migration.dart` (`part of app_db.dart`, applied through a private mixin on
`_$AppDatabase`), which keeps `app_db.dart` at 671 lines and the oversized-file ratchet at zero
instead of widening `scripts/architecture_baseline.json` to admit one.

`lib/data/local/schema.sql` is a **hand-maintained** reference (BACKLOG B26; its own "do not edit"
header is a lie guarded only by `schema_sql_replay_test.dart`). Every column added in `app_db.dart`
gets its line in `schema.sql` **in the same commit**, and the replay test gains the new tables in its
parity list.

## 1. Milestones

Order is `PLAN-sync-phase-a.md` §11. Each milestone ends green and is committed separately.

| M | WBS | Deliverable | Size |
|---|---|---|---|
| M1 | 1 | `lib/core/services/uuid.dart` — RFC 4122 v4 from `Random.secure()`, + format/version/variant/collision tests | S |
| M2 | 2 | schema **v15**: 3 columns ×3 tables, 1 ×3 tables, `profile_aliases`, backfill, **assert-no-sentinel** migration test, `schema.sql`, indexes on both paths | M |
| M3 | 3 | write path: stamp + tombstone at all 30 sites of `SYNC-AUDIT-v150.md` §1, + the missing `MeasurementRepository.update/deleteById` tests | M |
| M4 | 4 | read path: the `getAll*` / `getAlive*` split and every filter of §2 — **the long pole** | L |
| M5 | 5 | export **format 6** + importer acceptance of 1…6 with uuid-on-insert (D9/D15), strict uuid-shape refusal | M |
| M6 | 6 | `computeMerge` pure plan + its test matrix (§8 domain row) | M |
| M7 | 7 | merge transaction + `profile_aliases` + the **called-not-copied** active-profile repair + D17 re-keying | M |
| M8 | 8 | UI: mode choice, profile-mapping step, result screen, l10n fr/en/es | M |
| M9 | 9 | the AGENTS.md gate: v14→v15 on seeded data, the two-emulator merge round trip, the third-import-zero-writes idempotency proof, `make ci`, store package | M wall-clock |

**Status (2026-11-30, this branch).** M1 through M8 are landed and green: analyze clean,
1833 tests, coverage 87 %, architecture clean with the oversized-file ratchet at zero,
complexity at baseline, `make gate` (end-to-end CI mirror) exit 0. M9 is done except the PR:
Gate leg 1 (migration on a device with old data) and Gate leg 2 (the two-emulator merge round
trip plus the third-import zero-writes proof) are recorded below.
`migration_v14_to_v15_test.dart` is the assert-no-sentinel proof M2 asked for — including one test that
poisons a row and expects the migration's own guard to throw, because an assertion nobody has seen fire
is a comment with a query attached. M2 also forced **D18** and the `app_db_migration.dart` split above.

M3 landed the write side: every insert and update of the seven tables, the restore path and the D14 dev
driver route through `lib/data/local/row_stamp.dart` (that is what forced the compile-level changes
across the repositories, the importer and the gate scripts), and D10's non-stamping
`setActiveProfileFlag` exists so a picker tap cannot outrank a rename.

**M4 landed the read side and the tombstones together** (`059d600`), which is the order the audit
forced: a tombstone may not be written before its filter exists, because `getEvents()`,
`getAllMeasurements()` and `getAllCustomReminders()` were unfiltered `select()`s — converting
`deleteEvent` first would have left a deleted event **rendering in the history screen**, a worse defect
than the one the tombstone fixes. So sites 4, 7 and 10 moved to M4 and landed with the `getAll*` /
`getAlive*` split (D11):

- **tombstones** — `deleteEvent`, `MeasurementRepositoryImpl.deleteById`, `deleteCustomReminder` write
  `deleted_at` (the three `deleted*` companions of `row_stamp.dart` now have callers); the satellite
  deletes of a custom reminder stay hard (plan §6.1);
- **filtered reads** — `getEvents`, `getFeedingEvents`, `getAllEventsOrdered`, `getEventsByType`,
  `getLastEventTimestamp`, `getEventsByBabyId`, the reminders `getCustomReminders` read, and the two
  highest-risk reads of `SYNC-AUDIT-v150.md` §2.1: `getLastCompleted` (a tombstone settling a
  reminder would arm “already done” forever) and `latestOfKind`/`allForBaby` via the new
  `getAliveMeasurements`;
- **the export surface stays unfiltered** — `getAllTrackingEvents`, `getAllMeasurements` and
  `getAllCustomReminders` are documented as the export and merge surface; a backup that dropped deleted
  rows could not tell the other phone what to delete;
- **the D12 hole gets its test** — `row_stamp_guard_test.dart` opens a genuine v14 file (fixture
  extracted to `v14_fixture.dart`, shared with the migration test), drives every public write method of
  the four repositories, and re-reads the raw table with `assertNoPhaseASentinel` instead of trusting the
  call graph: on a migrated file a plain companion is accepted by SQLite, which is exactly why the
  compile-level protection of a fresh database is not a proof. The coverage hole of audit §1.3 — no
  DB-level test for `MeasurementRepository.update`/`deleteById` — is closed in
  `measurement_repository_impl_test.dart`.

`SYNC-AUDIT-v150.md` §1 and §2 are now ticked site by site.

Two deviations from "committed separately", recorded rather than hidden. M2 and the M3 conversion are in
**one commit** (`0770ad0`): they cannot be split without inventing intermediate states that never existed
— with D12's no-Dart-default rule in place, the schema step does not compile until every insert names the
new columns, so a commit containing only one of the two is a commit that does not build. And the three
tombstone conversions sit in M4's commit rather than M3's, for the filter-order reason above.

**M5 landed** (`269448f`): the export writes **format 6** — `uuid` + `updatedAtEpochMillis` on the
four rows that can exist on two phones, `deletedAtEpochMillis` on the three tombstonable sections, the
stamp alone on settings, dismissals and profiles, and a tombstoned row stays in the document because it
*is* the delete propagation. The importer accepts 1…6 with a strict gate: a `uuid` that is present but
malformed rejects the file, a row without one (any format ≤ 5) takes one minted at insert (D9), and
document stamps replay at insert so a restore never re-derives the identity or state it was handed (D15).
That replay is what forced the row-stamp choke points from "always stamp" to "mint-when-absent", and
`insertBabyProfile` onto its own insert-only helper — the v14→v15 migration reuses
`stampedProfileRow` for edits, and the D12 hole that split exposes is the one `row_stamp_guard_test`
already guards. Suite: 1757 tests, coverage 87 %, `make gate` green end to end (analyze, architecture
at zero, store-check, trivy, gitleaks).

**M6 landed** (`ff2be41`): `computeMerge(local, file, profileAliases) → MergePlan`, a pure
function — no database, no clock, no randomness. Rules 1–7 as specced in §8: re-parenting (D10),
identity by uuid, LWW on epoch stamps, tombstones travelling as rows (D4), satellites re-keyed
through the reminder uuid (D17) with unmapped/legacy satellites skipped inert (D16), profiles
(mapped = a name/birthDate edit on LWW win, unmapped = inserted inactive; the active profile is
never merged — M7 repairs it), `app_settings` dropped (D5). A tie is a **conflict** only when the
plan can see the divergence (different liveness, a moved baby, profile content); an invisible tie
is a duplicate, which is what makes the idempotency proof read as zero writes. One rule the spec
did not state: the importer enforces autoincrement-id uniqueness, not uuid uniqueness, so a
document that repeats a uuid (or a legacy (baby, item, time) journal key) plans one row — first
occurrence wins. The plan hands M7 the `customSatelliteUuids` map for re-keying satellites of
reminders the transaction itself inserts. 49 domain tests decide the rules before the transaction
exists; `computeMerge` was split over four private helpers (`_mergeUuidTable`,
`_mergeCompositeTable`, `_mergeCompletions`, `_mergeProfiles`) to hold the lizard length cap —
the behaviour is one orchestrator either way.

**M7+M8 landed** (`8dd4d3d`): the transaction and the dialog. `MergeRepositoryImpl` keeps the
two-step contract — `prepareMapping` is read-only, `merge` is one `database.transaction`: the
confirmed mapping lands in `profile_aliases` first, then the plan's ops, then the active-profile
repair — **called**, not copied (audit site 30), which is what keeps B31's unstamped-write
invariant single-sourced. D17's re-keying runs both ways the plan predicted: satellites of
reminders that already exist locally are rewritten through `LocalUuidRow.localId`, satellites of
inserted reminders through the plan's `customSatelliteUuids` map; D16's unmapped satellites are
skipped, not orphaned; unmapped file babies are inserted inactive (D10); the `legacyRows` flag
travels from the parse to the outcome so the result screen can say its one D9 line. The dialog
gains the mode choice (replace / merge — offered only when the local database is non-empty), the
mapping step (one row per unmapped file baby, local babies tagged active, "a new baby"
preselected, the list scroll-safe for the fourth child, §7.2), and the merge result screen
(aggregate counts only, never content). l10n fr/en/es. 24 seam tests prove what the pure plan
cannot: the right cells land, re-encrypted and re-keyed, all-or-nothing; a second merge of the
same file writes nothing; the dialog is covered end to end including the mapping flow.

**Gate leg 1 — migration on a device with old data — verified 2026-11-30 on `Small_Phone`.**
v1.4.0 debug build installed first, a v14 file seeded through raw SQLite (five events, one custom
reminder with its satellites, one baby), then this branch's build installed over it: `user_version`
14 → 15, all seven tables backfilled (uuid + `updated_at`), `profile_aliases` created, indexes present,
`assertNoPhaseASentinel` passes on launch, and the old data renders in Home, History and the export.
The tombstone leg was exercised end-to-end on the device: a UI delete stamps `deleted_at` (ms), clears
the tile, keeps the row in the database **and** in the unfiltered format-5 export. A manual weight
entry went through the new schema (encrypted value, stamped uuid, `updated_at`).

Two unit gotchas surfaced while seeding (not app bugs — recorded so the next pass does not repeat the
hour lost chasing a phantom "year 58882"): drift's `dateTime()` column stores **epoch seconds**
(`mapping.dart`: `fromMillisecondsSinceEpoch(sec * 1000)`), while `birth_date` is plain `integer()`
in **epoch milliseconds**; `tracking_events.duration` is **minutes** per the schema comment. And the
measurement sheet's Save stays disabled until the parent touches the value (`_hasInput`) — by design.

**Gate leg 2 — the two-emulator merge round trip — verified 2026-11-30 on `Small_Phone` (A: the
migrated v14 data, baby “Lina”) and `Pixel_10_Pro` (B: fresh install, baby “Leo”).** Both run this
branch's build; the pass ran on the two smallest/normal targets and was torn down with `make emu-down`
(verified `adb devices` empty) when it ended.

1. **B's export, inspected before import** (the AGENTS.md manual-entry leg): format **6**, schema **15**,
   `counts` section, every event and measurement carrying `uuid` + `updatedAtEpochMillis`, profiles
   carrying `birthDateEpochMs` + `updatedAtEpochMillis`. The `id`s are the stable epoch-ms strings,
   which is what makes the round trip idempotent.
2. **Import into A (local non-empty)**: the dialog offers the mode choice; merge was chosen. The
   mapping screen listed the one unmapped file baby — “Leo (from the file) — who are they here?” —
   defaulted to *a new baby* (no local name+birth-date match, which is correct: Lina ≠ Leo). Result:
   **“6 row(s) written, 1 profile(s) from the file.”** A's database after: Lina still the only active
   baby, Leo imported **inactive** under the file's id (D10), events 5 Lina + 2 legacy null-baby +
   2 Leo = 9, measurements 3.
3. **A's union export**: 2 profiles — **Leo exported inactive, Lina active** (the `is_active` state
   round-trips through format 6 as data, and the merge still refuses to make either one active on the
   other device), 9 events, 3 measurements, Lina's custom reminder with its satellites intact.
4. **Reverse import into B**: the mapping screen listed **only Lina** — Leo was auto-recognized because
   the file's Leo id *is* B's local Leo id (id identity, §7.2: a file id that is already a local id is
   never listed, never re-inserted, never aliased). Result: **“10 row(s) written, 2 profile(s) from
   the file.”** B's database after: Leo still the only active baby, row byte-identical (name, birth
   date, id, `is_active`); Lina imported inactive with her **four alive events** — the fifth, a `caca`
   diaper tombstoned on A before the export, **did not resurrect on B**: the tombstone traveled (D4) and
   a tombstone with no local row to hit is a skip, not an insert. The uuid-identical rows (2 Leo
   events, 2 null-baby events, 2 measurements) wrote nothing.
5. **Third import — the zero-writes proof**: B's *original* export re-imported into the already-merged
   A. No unmapped file babies → the mapping step is **skipped entirely** (§7.2) and the merge runs
   straight from the mode choice. Result: **“0 row(s) written, 1 profile(s) from the file.”** A's
   tables afterwards are row-for-row identical (profiles, events, measurements, `profile_aliases` all
   unchanged) — the profile count is the reconciled-but-untouched Leo, not a write.

Result-screen wording, noted for the record: *“N profile(s) from the file”* counts the file's profiles
that were **reconciled** (imported or recognized in place), not only inserts — Leo, recognized by id,
counts without a write. Rows are always actual writes.

Two observations from the pass, neither a v1.5.0 blocker: (a) on a fresh device the quick-entry tiles
accept events **before any baby profile exists** — the rows land with `baby_id = NULL` (the column is
nullable by design); the onboarding sheet is dismissable and nothing gates the tiles on it. Whether
v1.4.0 behaves identically was not checked; flagged as a follow-up. (b) Pass mechanics, not app
behavior: files `adb push`ed to `/sdcard/Download` do not appear in the document picker until the
media scanner picks them up **and** the picker is pull-refreshed.

Screenshots (Small_Phone 720×1280 + Pixel_10_Pro 1080×1920): mode, mapping, merge result and the
zero-writes rerun — pass-record images, not store assets, so they live outside the store capture
dirs (whose locale-prefixed naming rule does not apply to them) under `/tmp/m9-shots/`
(`smallphone-01-mode.png`, …, `pixel10pro-02-mapping.png`).

## 2. Decisions D10–D17 (forced by the audits, resolved here)

### D10 — `is_active` is device-local: never stamped, never merged

`baby_profiles.is_active` says *which baby this phone is showing*. Every baby-scoped read and write in
the app is scoped by it (`getActiveBabyProfile` → `activeBabyProvider`), which makes it installation
state of exactly the class D5 excludes from the merge — not baby data.

Merging it is not merely impolite, it loses data. If `is_active` rode the LWW row update and
`setActiveProfile` stamped `updated_at`, then: parent renames the baby on phone A at 10:00, parent
taps the other baby's name on phone B at 11:00 → B's row is "newer" → the merge overwrites **A's new
name** with B's old one. A tap on the baby picker would silently undo a rename on the other phone.

Therefore: `setActiveProfile` (`baby_profile_repository_impl.dart:158,165`) and
`healActiveProfileIfLost` (`app_db.dart:668`) **do not stamp** `updated_at`; the merge updates only
`name` and `birth_date` on a mapped profile and **leaves the local `is_active` alone**; a profile
inserted from a file arrives `is_active = 0`, and the existing repair (D-plan rule 5,
`_promoteActiveProfile` logic *called*) guarantees a device never ends up without an active baby.

### D11 — `getAll*` is the raw surface; UI/logic read filtered reads

Three reads are dual-use: `getAllMeasurements`, `getAllCustomReminders`, `getAllBabyProfiles` each
serve export (which must keep returning tombstoned rows — a tombstone that cannot be exported cannot
propagate) and a UI or cascade path (which must not). Editing those method bodies would break the
backup, so the convention is written down:

> `getAll*` returns **every row including tombstones** — the export and merge surface. UI and logic
> read `getAlive*` variants or methods that filter. Never add a `deleted_at` filter to a `getAll*`.

`getAllCustomReminders` keeps its second consumer as a hard consumer: the baby-delete cascade must see
tombstoned reminders too, or their `custom_<id>` satellite rows outlive the baby (audit §2 row 18).

### D12 — Sentinel columns carry **no Drift-side default**; the correction to `PLAN-sync-phase-a.md` §3

The plan says the Dart declarations must carry `.withDefault(const Constant(''))` "or drift's own
schema verification disagrees with the SQL above". **That claim is wrong and the default is actively
harmful**: with a Dart default, `Companion.insert` makes `uuid` optional, so a caller that forgets it
compiles and writes the poison value — the exact failure the plan spends a paragraph on.

Verified on drift 2.33.0: the runtime compares no column defaults (`dflt_value` appears nowhere in
`drift/lib/src/runtime/`), this repo declares no custom `SchemaManager`, and `unit` already ships
this shape — `text()()` with no Dart default against `ALTER TABLE … ADD COLUMN unit TEXT NOT NULL
DEFAULT 'ml'` (`app_db.dart:432`), through three releases. `schema_parity_test` compares "name, type,
NOT NULL, primary key" and says out loud that `BOOLEAN DEFAULT 1 NOT NULL` and `BOOLEAN NOT NULL
DEFAULT 1` are the same structure.

So: `uuid`/`updatedAt` are `NOT NULL` with **no Dart default** (the compiler then forces every insert
to name them — the guard is the type system, not a test), and the `DEFAULT ''` / `DEFAULT 0` exists
only in the `ALTER TABLE` statements, where SQLite requires it to touch a populated table at all. The
migration backfill removes every sentinel and the migration test asserts that none survives.

### D13 — the new UNIQUE indexes are declared **twice**

The file's own v11 comment records the trap: indexes created only in `onUpgrade` leave fresh
installs without them, "a barely perceptible gap in the test, but visible when scrolling on a phone".
So each UNIQUE index on `uuid` is declared on the table class (`customIndexes`, so `createAll()`
makes it on a fresh install) **and** created in `onUpgrade` **after** the backfill — before it, two
un-backfilled `''` rows make the index creation itself fail (plan §3 step 3).

### D14 — the store-screenshot dev driver stamps too

`lib/asc_driver_main.dart:91,100,112,129,141` inserts profiles and events directly into its seed
database and lives under `lib/` (it is compiled into the app binary). With D12 its inserts stop
compiling until they name the new columns — which is the point; it gets stamped like any other writer
rather than being exempted.

### D15 — restore (replace mode) generates uuids at insert; its wipes stay wipes

D9 says uuid-on-insert for *either* import mode, so the seven insert blocks of `restore()` stamp —
otherwise a restore produces a database whose rows cannot take part in a later merge, and a parent who
restored and then merged would double every row. Replace mode's wipe semantics are unchanged
(plan §10 "no changes to replace mode"): replace means replace, tombstones included.

### D16 — the raw `custom_<id>` satellite deletes stay hard and stay unstamped

`reminders_repository_impl.dart:742-754` and `reminder_sync_notifier.dart:167` delete
`reminder_settings` / `reminder_dismissals` / `reminder_completions` rows whose custom reminder is
being removed. Those rows are **inert** — nothing renders or schedules from a `custom_<id>` key whose
reminder is gone — so propagating a three-table cascade through a file (D6-class blast radius) buys
nothing. Consequence accepted: a merge may re-import an inert satellite row from an older file. It
renders nothing and schedules nothing.

### D17 — the merge **re-keys** `custom_<id>` satellite rows through the reminder's uuid

The bug the audits found and the plan does not cover. `reminder_settings.item_id` for a custom
reminder is `custom_<local id>` (`app_db.dart` `CustomReminders`, `reminders_repository_impl.dart`).
Local ids are autoincrement and stay local (D1), so when a merge inserts a custom reminder the file
knew as id 3 and this device numbers 7:

- the file's satellite rows are keyed `custom_3`, the local reminder reads `custom_7` → the parent's
  switch, label, frequency and end for that reminder **silently do not travel**; and
- if this device already has its own custom reminder numbered 3, the file's `custom_3` row lands on
  **that** reminder → one reminder's settings are applied to a different reminder. Corruption, not
  loss.

Fix, inside the merge, using only data the document already carries: build
`fileCustomId → uuid` from the file's `customReminders` section and `uuid → localId` from the local
table, then re-key every `custom_<fileId>` item_id in `reminderSettings`, `reminderDismissals` and
`reminderCompletions` to `custom_<localId>` before applying. A satellite whose reminder is absent from
the file has no mapping and is **skipped** (it is inert, D16). The re-key map is part of the merge plan
and is asserted in the domain tests: this is the one rule whose failure looks like "the merge worked".

### D18 — a migrated file keeps its `ALTER TABLE` default forever; parity tolerates **that value, on that column, in that direction only**

`schema_parity_test` compares a fresh install against a migrated one, encoded column by column,
`dflt_value` included. v15 made that comparison unsatisfiable: `ALTER TABLE … ADD COLUMN … NOT NULL
DEFAULT <sentinel>` is the only form SQLite accepts on a populated table, and it writes that default
into `sqlite_schema` **permanently** — removing it means rebuilding the table, the irreversible
B31-class move this release rules out. So a migrated file reports `updated_at … DEFAULT 0` forever
while a fresh install reports no default at all.

The resolution is not to stop comparing defaults (that is how the v11 index gap reached phones) but to
name the one difference that is scaffolding rather than structure:

* the **fresh** side carries **no** default on any column of `scaffoldingDefaults` — D12's
  poison-value guard, and the side a future change must never move;
* the **migrated** side may differ *only* by the value listed for that exact `table.column`, never by
  one a later write could silently inherit as data.

**What it surfaced on its first run:** `tracking_events.unit` has reported `DEFAULT 'ML'` on migrated
files and no default on fresh ones since **v12** — four releases, unnoticed, because `_v11Tables`
deliberately excluded `tracking_events` (a pre-existing `TIMESTAMP`/`INTEGER` naming difference there
would drown the signal). Same origin, same inertness, never compared. It is in the allowlist with its
provenance, and the comparison now covers all seven tables.

**Consequence for M6+:** a later schema step must add its `ALTER`-scaffolded columns to
`test/data/local/phase_a_columns.dart`, or parity fails — intended: the alternative is a tolerance
nobody has to think about.

## 3. What is deliberately not in this release

Phase B (LAN) — the mandate gate is **open** (owner signature 2026-12-06, BACKLOG B3 amended:
opt-in LAN peer-to-peer, shared key at pairing); version unassigned, plan drafted 2026-12-06 in
`docs/PLAN-sync-phase-b.md` with six decisions open for the owner. Phase C — parked.
Semantic dedup, profile-deletion propagation, `app_settings` merging, automatic merging (plan §1).
B8 (growth tab + chart) → proposed v1.6.0. B34 (French typography) → v1.6.0, and **not** a 1.4.1
while fdroid MR !53740 is in review.
