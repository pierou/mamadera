# SYNC AUDIT — every write site and every read site (v1.5.0, Phase A)

Generated 2026-11-29 on `release/v1.5.0` @ `d203144` (== `origin/develop`, `lib/` identical to the
`v1.4.0` tag) by two sweeps run on two machines: the write-path sweep on the LAN box, the read-path
sweep on this Mac. **This file is the checklist `docs/PLAN-sync-phase-a.md` §6 demands be "committed
to the PR, not to memory"** — the B31 lesson. Milestones M3 (write path) and M4 (read path) tick the
`☐` boxes; a milestone is not done while a box is unticked.

**Status 2026-12-01: all 61 boxes ticked.** M3 landed with M2 in `0770ad0` (stamps at every
insert/update, the restore path, the D14 driver, D10's non-stamping flag, D5/D6/D16 exclusions
recorded per row) and M4 in `059d600` (the three tombstones, the §2 filters, the D11 split,
`row_stamp_guard_test.dart`, the `MeasurementRepository.update/deleteById` tests of §1.3).
The `file:line` references stay pre-change, as noted above.

Read this file before touching any repository. `file:line` refer to the state **before** the change.

Column key: **U** = must carry `uuid`, **T** = must stamp `updated_at`, **D** = hard delete becomes a
tombstone. Decisions referenced (D10–D17) are in `docs/PLAN-v1.5.0.md` §2.

---

## 1. Write sites (`PLAN-sync-phase-a.md` §6.1)

All writes go through 8 repository impls + `AppDatabase` + the migration block + one dev driver.
Drift API everywhere; the raw-SQL writes are the six `customStatement` deletes listed in §1.2.

| | # | file:line | method | table(s) | kind | U | T | D |
|---|---|---|---|---|---|---|---|---|
| ☑ | 1 | `tracking_repository_impl.dart:133` → `app_db.dart:540` | `insertEvent` | tracking_events | insert | ✅ | ✅ | — |
| ☑ | 2 | `history_repository_impl.dart:121` → `app_db.dart:587` | `updateEvent` | tracking_events | update | — | ✅ | — |
| ☑ | 3 | `app_db.dart:604` | `updateNotesForEvent` (no production caller) | tracking_events | update | — | ✅ | — |
| ☑ | 4 | `history_repository_impl.dart:126` → `app_db.dart:593` | `deleteEvent` | tracking_events | hard delete | — | ✅ | ✅ |
| ☑ | 5 | `measurement_repository_impl.dart:46` | `add` | measurements | insert | ✅ | ✅ | — |
| ☑ | 6 | `measurement_repository_impl.dart:140` | `update` | measurements | update | — | ✅ | — |
| ☑ | 7 | `measurement_repository_impl.dart:152` | `deleteById` | measurements | hard delete | — | ✅ | ✅ |
| ☑ | 8 | `reminders_repository_impl.dart:643` | `insertCustomReminder` | custom_reminders | insert | ✅ | ✅ | — |
| ☑ | 9 | `reminders_repository_impl.dart:693` | `updateCustomReminder` | custom_reminders | update | — | ✅ | — |
| ☑ | 10 | `reminders_repository_impl.dart:728-762` | `deleteCustomReminder` | custom_reminders (+3 satellites) | hard delete | — | ✅ | ✅ CR only — the three `custom_<id>` satellite deletes **stay hard** (plan §6.1) |
| ☑ | 11 | `reminders_repository_impl.dart:144-150` | `recordCompletion` | reminder_completions | insert | ✅ | — | — |
| ☑ | 12 | `reminders_repository_impl.dart:174-183` | `dismissReminder` (DELETE+INSERT in one txn) | reminder_dismissals | upsert | — | ✅ | — |
| ☑ | 13 | `reminders_repository_impl.dart:250-259` | `setEnabled` (`onConflict DoUpdate`) | reminder_settings | upsert | — | ✅ | — |
| ☑ | 14 | `reminders_repository_impl.dart:294-303` | `setItemTime` | reminder_settings | upsert | — | ✅ | — |
| ☑ | 15 | `reminders_repository_impl.dart:324-327` | `clearItemTime` (update-only, never inserts) | reminder_settings | update | — | ✅ | — |
| ☑ | 16 | `reminders_repository_impl.dart:385` | `setItemLabel` → `_upsertOwnColumns` | reminder_settings | upsert | — | ✅ | — |
| ☑ | 17 | `reminders_repository_impl.dart:437` + `:453` | `setItemFrequency` (insert + a 2nd UPDATE clearing the end) | reminder_settings | upsert | — | ✅ both | — |
| ☑ | 18 | `reminders_repository_impl.dart:504` | `setItemEnd` | reminder_settings | upsert | — | ✅ | — |
| ☑ | 19 | `reminders_repository_impl.dart:539` | `setItemRemoved` | reminder_settings | upsert | — | ✅ | — |
| ☑ | 20 | `baby_profile_repository_impl.dart:52` → `app_db.dart:679` | `insertProfile` | baby_profiles | insert | — | ✅ | — (no uuid, D1) |
| ☑ | 21 | `baby_profile_repository_impl.dart:73` → `app_db.dart:682` | `updateProfile` (rename / birthdate) | baby_profiles | update | — | ✅ | — |
| ☑ | 22 | `baby_profile_repository_impl.dart:158,165` | `setActiveProfile` (N deactivates + 1 activate) | baby_profiles | update ×(N+1) | — | ❌ **no** — D10 | — |
| ☑ | 23 | `app_db.dart:656-677` (UPDATE `:668`) | `healActiveProfileIfLost` (B31 self-heal) | baby_profiles | update | — | ❌ **no** — D10 | — |
| ☑ | 24 | `baby_profile_repository_impl.dart:106-124` (9 DB calls) | `deleteProfile` cascade | all 7 others + baby_profiles | hard delete cascade | — | — | ❌ stays hard (D6) |
| ☑ | 25 | `app_settings_repository_impl.dart:32-39` | `set` | app_settings | upsert | excluded **D5** | | |
| ☑ | 26 | `app_settings_repository_impl.dart:47-51` | `deleteAll` — **no production caller** | app_settings | hard delete | excluded **D5** | | |
| ☑ | 27 | `import_repository_impl.dart:558-711` + `import_repository_restore_inserts.dart` | `restore` (8 wipes `:565-574`, then inserts BP `:577`, TE `:586`, CR `:614`, RS `:622`, RD `:644`, M `:654`, RC/AS via the part file, active-promote `:708`) | all 8 | replace | ✅ **yes, D9/D15** on the 7 insert blocks | ✅ | wipes stay wipes |
| ☑ | 28 | `database.dart:32-42` + `menu_repository_impl.dart:70-79` | `resetDatabase` (physical file unlink) | all | wipe | ❌ stays hard (**D4**, the only hard delete left) | | |
| ☑ | 29 | migration block, row-writing statements (see §1.2) | `onUpgrade` | various | migration | the v15 backfill is the answer, plan §3 | | |
| ☑ | 30 | `asc_driver_main.dart:91,100,112,129,141` | store-screenshot dev driver, direct inserts into its seed DB | baby_profiles, tracking_events | insert | ✅ **yes, D14** — it compiles into the app binary and drift will require the columns | | |

### 1.1 Call sites (who calls the public write methods)

Single-caller unless noted — a multi-caller method is one stamp, several doors.

| Method | Callers |
|---|---|
| `insertEvent` | `track_notifier.dart:97` |
| `updateEvent` / `deleteEvent` | `history_notifier.dart:153` / `:168` ← `history_screen.dart:64` / `:83` |
| `MeasurementRepository.add` | `measurement_sheet.dart:113` |
| `MeasurementRepository.update` / `deleteById` | `history_notifier.dart:181` / `:192` ← `history_screen.dart:122` / `:135` |
| `insertCustomReminder` / `updateCustomReminder` / `deleteCustomReminder` | `custom_reminders_notifier.dart:37` / `:50` / `:63` |
| `recordCompletion` / `dismissReminder` | `reminder_notifier.dart:167` / `:182` |
| `setEnabled` | `reminder_settings_notifier.dart:56` **+** `reminder_settings_screen.dart:152,265` |
| `setItemTime` | `reminder_settings_notifier.dart:106` |
| `clearItemTime` | `reminder_settings_notifier.dart:99` **and** `:129` |
| `setItemLabel` / `setItemFrequency` / `setItemEnd` / `setItemRemoved` | `reminder_settings_notifier.dart:155` / `:180` / `:222` / `:272` |
| `AppSettingsRepository.set` | `reminder_sync_notifier.dart:105,256,269,278` (excluded D5) |
| `AppSettingsRepository.deleteAll` | **none** (dead code, `app_settings_repository.dart:20`) |
| `insertProfile` | `onboarding_dialog.dart:216` **+** `add_baby_dialog.dart:114` |
| `updateProfile` | `baby_profile_section.dart:272` |
| `deleteProfile` | `baby_profile_section.dart:337` |
| `setActiveProfile` | `active_baby_provider.dart:38` |
| `ImportRepository.restore` | `import_providers.dart:110` |
| `MenuRepository.resetDatabase` | `menu_screen.dart:377` |
| `healActiveProfileIfLost` | internal: `getActiveBabyProfile` (`app_db.dart:636`) + the delete txn (`:124`) |

Export is read-only. No `writeBatch` / `rawInsert` / `insertAll` anywhere in `lib/`.

### 1.2 Raw SQL that writes rows (`customStatement`)

| Site | Statement | Note |
|---|---|---|
| `reminder_sync_notifier.dart:167` | `DELETE FROM reminder_settings WHERE item_id LIKE 'custom_%'` | **a notifier writing raw SQL** — inert rows (their custom reminder is gone), stays hard, unstamped (D16) |
| `reminders_repository_impl.dart:742-754` | `DELETE FROM reminder_settings / reminder_dismissals / reminder_completions WHERE item_id IN (?)` | satellite cleanup, stays hard (§6.1) |
| `import_repository_impl.dart:628-630` | `DELETE FROM reminder_settings / reminder_dismissals WHERE item_id IN (?)` | restore path |
| `app_db.dart:286,289,299,301` | v4→5, v6→7 subtype rewrites | historical |
| `app_db.dart:356,371,389,397` | v10→v11 table rebuilds + `sqlite_sequence` | historical |
| `app_db.dart:432,439,441,467-468` | v12 `unit` column + backfills + `baby_id` reassignment | historical |
| `app_db.dart:533` | v14 `vitaminDSeedInsert` (`db_constants.dart:151`) | **not purely historical**: the restore re-runs this statement for documents older than export format 5, so it is a live *settings row insert* — and v15 made naming `updated_at` mandatory there. Fixed by `vitaminDSeedInsertStamped` (`import_repository_restore_inserts.dart`); the migration keeps the unstamped form because at `from < 14` the column does not exist yet. Caught by 67 red tests, not by this audit — a row this file's §1 should have carried. |

### 1.3 Tests that assert a row is physically gone

Good news, verified row by row: **all seven assert disappearance through a read that keeps filtering
tombstones out, so none flips on its own.** The work is *additive*: assert the tombstone row exists in
the raw table and the raw row count is unchanged.

1. `test/data/local/app_db_test.dart:258-278` — `deleteEvent` → `getEvents()` empty
2. `test/data/local/app_db_test.dart:327-338` — `deleteBabyProfile` → profiles empty (stays hard, D6)
3. `test/data/local/database_test.dart:60-84` — CRUD, asserts the return value only
4. `test/features/baby/data/repositories/baby_profile_repository_impl_test.dart:248-256` — profile gone
5. `…baby_profile_repository_impl_test.dart:284-320` — events gone with the profile (hard cascade, D6)
6. `…baby_profile_repository_impl_test.dart:321-510` — scoped M/CR/RS/RD/RC rows gone (D6)
7. `…reminders_repository_impl_test.dart:690-705`, `:726-744` — satellites + CR empty after delete

Mock/fake-level (`_events.remove` in a fake, no DB): `history_repository_test.dart:340-400`,
`history_notifier_test.dart:457-475`, `update_delete_test.dart` ×2, `history_screen_test.dart:640`,
`measurement_refresh_test.dart`, `measurement_sheet_test.dart` — the contract "gone from the list"
still holds, they filter nothing and own no rows.

**Coverage hole found on the way:** there was **no DB-level test at all** for
`MeasurementRepository.update` or `deleteById` — `measurement_repository_impl_test.dart` covered `add`
and reads. A tombstone transition on the one table with no delete test is how a silent
data-loss bug ships. **Closed in M4**: the `update and deleteById (D4/D11)` group asserts the restamped
row, the surviving tombstone, and the filtered reads leaving it behind.

---

## 2. Read sites (`PLAN-sync-phase-a.md` §6.2)

Structural fact that shapes the whole milestone: **there are zero drift `watch()` streams in `lib/`**
— every read is a one-shot `get()`/`getSingleOrNull()`, and UI freshness is Riverpod invalidation
(`last_event_by_type_provider.dart:22-26` documents the policy). So tombstone writes need no new
stream handling, but they must ride the **same** invalidation points as today's deletes.

The second structural fact: three `getAll*` methods are **dual-use** — the same method serves export
(which must keep returning tombstoned rows) and a UI/logic path (which must not). That is why §6.2 is
not "add a WHERE to eight methods"; the convention chosen is **D11**:

> `getAll*` = every row including tombstones — the export and merge surface, documented as such.
> UI and logic read `getAlive*` variants or filtered methods. Never add a filter to a `getAll*`.

| | # | file:line | method / provider | serves | filter `deleted_at`? | risk if not |
|---|---|---|---|---|---|---|
| ☑ | 1 | `app_db.dart:575-583` | `getLastEventTimestamp` (`ORDER BY timestamp DESC LIMIT 1`) | home grid (`lastEventByTypeProvider` → `home_screen.dart:345`) | **YES — highest risk** | a tombstone wins `LIMIT 1` → "last tracked" from a deleted event |
| ☑ | 2 | `reminders_repository_impl.dart:63-75` | `getLastCompleted` (type+subtype+scope, `LIMIT 1`) | **reminder settling**: `reminders_service.dart:55`, `reminder_scheduler._lastCompleted`→`_buildPlan:170,215`, `reminder_notifier._checkDue:100` | **YES — highest risk** | a deleted event **settles a reminder forever** (B31-class silent failure) |
| ☑ | 3 | `reminders_repository_impl.dart:99-103` | `getLastManualCompletion` (`MAX(completed_at)`) | same three | no column (append-only, plan §3) | safe today; if a completion-delete UI ever appears it takes D4 |
| ☑ | 4 | `reminders_repository_impl.dart:122-126` | `getLastDismissal` (`LIMIT 1`) | `reminders_service.dart:47`, `reminder_scheduler.dart:221` | no column | unaffected |
| ☑ | 5 | `reminders_repository_impl.dart:201-203` | `getSettingsByItemId` | settings screen, `_buildPlan:201`, `enabledRemindersProvider:88`, `notification_tap_handler.dart:92` | no column | resolves through `effectiveItemsForScope` as today |
| ☑ | 6 | `reminders_repository_impl.dart:489-491` | read inside `setItemEnd` | write-path validation | no column | merge writes will pass through it too |
| ☑ | 7 | `reminders_repository_impl.dart:617-620` | `getCustomReminders` (`baby_id IN scopes`) | settings UI, home (`customReminderItemsProvider:63`), `_itemsForScope:156`, tap handler | **YES** | a deleted custom reminder keeps rendering **and keeps an OS notification slot armed** |
| ☑ | 8 | `app_db.dart:538` | `getEvents()` | tests only (dead in `lib/`) | YES if kept | keep + filter, do not delete (its tests are the raw-table assertions of §1.3) |
| ☑ | 9 | `app_db.dart:544-548` | `getFeedingEvents()` | tests only (dead in `lib/`) | YES if kept | same |
| ☑ | 10 | `app_db.dart:551-554` | `getAllEventsOrdered()` | history "all" (`history_repository_impl.dart:26`), home (`tracking_repository_impl.dart:31`) | **YES** | deleted events render in the timeline |
| ☑ | 11 | `app_db.dart:557-561` | `getEventsByType` | history + home | **YES** | history chips show deleted events |
| ☑ | 12 | `app_db.dart:734-738` | `getEventsByBabyId` | history scoped | **YES** | same |
| ☑ | 13 | `tracking_repository_impl.dart:144-163` | `getLastEventByTypeAndSubtype` (whole list + Dart `.first`) | health "last" line | via #11 | first-winner becomes a tombstone if #11 is unfiltered |
| ☑ | 14 | `tracking_repository_impl.dart:170-172` | `getLastEventAt` → #1 | home grid (`last_event_by_type_provider.dart:39`) | via #1 | see #1 |
| ☑ | 15 | `app_db.dart:600-601` | `getAllTrackingEvents()` | **export** (`:69`) | **NO — by design** | tombstones must leave in the backup |
| ☑ | 16 | `app_db.dart:757` | `getAllMeasurements()` | **export** (`:73,192`) **AND** growth UI (`measurement_repository_impl.dart:65`) | **SPLIT — D11** | filtering here breaks the backup; not filtering renders deleted measurements |
| ☑ | 17 | `measurement_repository_impl.dart:63-76`, `:103-107` | `_rows` → `latestOfKind` / `allForBaby` (Dart filter + sort + `.first`) | growth screen (`measurement_providers.dart:40-47` → `growth_screen.dart:107`), sheet prefill (`measurement_sheet.dart:84`), history (`history_notifier.dart:76,104`) | **YES** | a deleted measurement becomes the "latest" number; B8's chart builds on this filter |
| ☑ | 18 | `app_db.dart:752-753` | `getAllCustomReminders()` | **export** (`:70,189`) **AND** the delete cascade (`baby_profile_repository_impl.dart:139`) | **SPLIT — D11**; the cascade must still see **all** rows | a filtered cascade orphans the `custom_<id>` satellites of a tombstoned reminder |
| ☑ | 19 | `app_db.dart:611-614` | `getAllBabyProfiles()` | export, `babyProfileListProvider`, `anyBabyExistsProvider`, scope list (`reminder_sync_notifier.dart:118`), `updateProfile` re-read, `setActiveProfile` | **no column** (D6 keeps profile delete hard) | listed so nobody tombstones profiles by accident: five consumers would resurrect them |
| ☑ | 20 | `app_db.dart:627-636` | `getActiveBabyProfile()` (`is_active=1`) | `activeBabyProvider` — **scopes every baby-scoped read and write in the app** | no column | stays correct while profile delete is hard; D10 keeps `is_active` local |
| ☑ | 21 | `app_db.dart:656-672` | `healActiveProfileIfLost` | B31 self-heal | **must stay unfiltered** | the heal has to see every surviving row |
| ☑ | 22 | `baby_profile_repository_impl.dart:22,33` | `getAllProfiles` / `getActiveProfile` | pass-throughs of #19/#20 | no column | — |
| ☑ | 23 | `app_db.dart:744-745` | `getAllReminderSettings()` | export only | no column | — |
| ☑ | 24 | `app_db.dart:748-749` | `getAllReminderDismissals()` | export only | no column | — |
| ☑ | 25 | `app_db.dart:761-762` | `getAllReminderCompletions()` | export only | no column | — |
| ☑ | 26 | `app_db.dart:770-771` | `getAllAppSettings()` | export + settings | excluded **D5** | — |
| ☑ | 27 | `export_repository_impl.dart:68-75` + `:187-194` | `buildExportJson` + `counts` (8 unfiltered reads, `.length`) | export + the "nothing to export" gate (`export_providers.dart:86-87`) | **NO — explicit** (`:65-66` comment) | counts exceed visible rows; accepted (plan §4). The gate staying open on an all-tombstone DB is **wanted**: those tombstones must propagate |
| ☑ | 28 | `app_db.dart:453,458,357,372,390,397` | migration `COUNT(*)` / rebuild `SELECT`s / `MAX(id)` | migration | **stay unfiltered** | one-shot, pre-tombstone-world |
| ☑ | 29 | `db_constants.dart:41-45` | `vitaminDSeedInsert`'s `SELECT … NOT EXISTS` | migration seed | no filter — but **it inserts**, see §1.2 | the read verdict stands; the insert side needed `updated_at` |
| ☑ | 30 | `import_repository_impl.dart:697-711` | `_promoteActiveProfile` | import | no DB read (document rows only) | the merge must **call** this, not copy it (plan rule 5) |
| ☑ | 31 | `import_repository_impl.dart:238-258` | counts validator | import validation | n/a | document-vs-document, self-consistent with tombstones |

### 2.1 Highest-risk reads, ranked (a tombstone changes the *answer*, not just the list)

1. `reminders_repository_impl.dart:63-75` `getLastCompleted` — DB `LIMIT 1` → **silently disarms a
   notification forever**. Worst-case failure in the whole feature.
2. `app_db.dart:575-583` `getLastEventTimestamp` — DB `LIMIT 1` → the home grid's "last tracked".
3. `measurement_repository_impl.dart:103-107` `latestOfKind` — Dart sort + `.first` over an unfiltered
   table → the prefill and the growth card.
4. `tracking_repository_impl.dart:144-163` — same shape, Dart side.
5. `getAllMeasurements` / `getAllCustomReminders` dual-use (#16/#18) — the split is the fix.

### 2.2 Pure functions whose **caller** must filter

`effectiveItemsForScope` + `isRemoved` (`effective_reminders.dart:38,49`; callers
`reminder_scheduler.dart:207`, `reminder_providers.dart:94`, `notification_tap_handler.dart:94`,
`reminder_settings_screen.dart:73,80`) · `nextDueAt` / `duePeriodStart`
(`reminder_scheduling.dart:28,89`) · `reminderEndFor` (`reminder_end.dart`) ·
`decodeFrequency` (`reminder_frequency_codec.dart`) · `mapToEntity` (`tracking_event_mapper`).
None queries the database, so no filter is possible inside them — filtering the repository reads above
is what protects them.

### 2.3 Tests whose expectations a filter changes

`test/data/local/app_db_test.dart:70,130,174,200,299,319,336,374,398,426,449,468-489` ·
`test/data/repositories/tracking_repository_impl_test.dart:157,191,206,240,262,287,300,314,325,339,363,387,405,431` ·
`test/features/home/data/tracking_repository_impl_test.dart` ·
`test/features/home/domain/tracking_repository_test.dart` ·
`test/features/history/data/repositories/history_repository_impl_test.dart` ·
`test/features/growth/data/repositories/measurement_repository_impl_test.dart` ·
`test/features/growth/presentation/widgets/measurement_sheet_test.dart`, `measurement_refresh_test.dart` ·
`test/features/reminders/data/repositories/reminders_repository_impl_test.dart`,
`reminders_settings_writers_test.dart` ·
`test/features/reminders/domain/reminder_scheduler_test.dart`, `reminders_service_test.dart` ·
`test/features/baby/data/repositories/baby_profile_repository_impl_test.dart` ·
`test/features/export/data/repositories/export_repository_impl_test.dart`, `export_controller_test.dart` ·
`test/features/import/…/import_repository_impl_test.dart` ·
`test/presentation/providers/history_notifier_test.dart` ·
`test/features/home/presentation/screens/home_screen_test.dart` ·
`test/features/reminders/presentation/providers/reminder_providers_test.dart`,
`reminder_toggle_reactivity_test.dart`, `reminder_sync_notifier_test.dart` ·
fakes: `mock_reminders_repository.dart`, `no_poll_reminders_notifier.dart`.

### 2.4 Residual found in the audits that is NOT tombstone work

- `gate_v131_upgrade.dart:373` still tolerates the provider-flush error
  (`suppressKnownProviderFlush()` / `greaterThanOrEqualTo(0)`) while
  `gate_v131_restore_onboarding.dart:238` asserts a hard zero. The merge mounts Home exactly as a
  restore does → tighten this file **in this release** (BACKLOG B27 residual).
- `AppSettingsRepositoryImpl.deleteAll` is dead code with a domain declaration; leaving it standing
  next to a merge feature invites someone to wire it. Note, do not delete, in this release.
- `app_db.dart:538/544` (`getEvents`, `getFeedingEvents`) are dead outside tests. Filtered here,
  deletion is a separate decision.
