# AGENTS.md — mamadera

AI agent instructions for the [mamadera](README.md) Flutter project. Read this file before making any changes to understand architecture, conventions, and privacy mandates.

## 🎯 Project Summary

Privacy-first newborn tracking app (feedings, sleep, diapers, health routines). **Offline-only, zero telemetry: data never leaves the device without explicit user consent. The one sanctioned network exit is LAN peer-to-peer sync, opt-in per device pair, encrypted end-to-end with a pairing-shared key (owner decision 2026-12-06, BACKLOG B3); everything else stays on-device.** iOS & Android targets; web/desktop only if explicitly requested.

See [README.md](README.md) for full feature list and architecture overview.

## 🔒 Privacy-First Mandates (NON NEGOTIABLE)

| Rule | Detail |
|------|--------|
| 🚫 **No analytics/telemetry** | Never suggest or add cloud crash reporting, analytics SDKs, or tracking services |
| 🚫 **No third-party data leakage** | No dependencies with hidden trackers; audit deps for privacy before adding |
| ✅ **Local-only storage** | All data stays on device. The one sanctioned exit is the manual JSON export (Menu → confirm → OS share sheet); since the B3 amendment (owner, 2026-12-06) the second sanctioned exit is opt-in LAN peer-to-peer sync, encrypted with a pairing-shared key, off by default — and since the B.5 amendment (owner, 2026-12-08, `docs/PLAN-sync-auto.md`) a **second opt-in switch** allows automatic *exchange* while both phones are in use (never in the background), with every merge still waiting for the parent's confirmation — no other network transport exists anywhere in the app. Full data deletion via database reset |
| ✅ **Minimal permissions** | None by default. Camera/storage only for explicit features + clear consent flow |
| ✅ **Encryption at rest** | Sensitive fields (notes, weight, allergies) encrypted with `flutter_secure_storage` before DB insert |
| ✅ **GDPR/CCPA/COPPA ready** | No data collection = compliance out-of-the-box. Privacy policy bundled in-app |

When suggesting features: always propose local/offline solutions first. If cloud is relevant, explicitly call out privacy implications and offer a local alternative.

## 🧱 Tech Stack

| Category | Package |
|----------|---------|
| Framework | Flutter 3.x / Dart 3.x (null-safe, records, pattern matching, sealed classes) |
| State Management | `flutter_riverpod` 3.x — `Notifier` + `AsyncNotifier` only. No mixin-based state mgmt, no legacy `StateNotifier` |
| Routing | `go_router` |
| Local DB | `drift` (SQLite), DDL source of truth: [`lib/data/local/app_db.dart`](lib/data/local/app_db.dart) (schema.sql is a generated reference) |
| Encryption | `flutter_secure_storage` + AES-GCM via `encrypt` package |
| Models | `freezed` + `json_annotation` + `build_runner` codegen |
| Lints | `flutter_lints` (recommended) + custom strict rules in [`analysis_options.yaml`](analysis_options.yaml) |

## 🏗️ Architecture: Feature-First Clean Architecture

```
lib/
├── main.dart                              # Entry point, encryption init, ProviderScope root
├── core/                                  # Cross-cutting concerns (shared by all features)
│   ├── services/                          # Core infrastructure (EncryptionService etc.)
│   ├── providers/                         # Global Riverpod providers (DB + encryption singletons)
│   └── theme.dart                         # App-wide theming
├── data/local/                            # Database layer (Drift ORM, factory functions)
│   ├── app_db.dart                        # Drift table classes (source of truth)
│   ├── schema.sql                         # Generated DDL reference from app_db.dart
│   └── database.dart                      # Database service singleton + migrations
├── shared/domain/entities/                # Global domain models and enums (e.g. TrackingType)
└── features/<module>/                     # Feature modules with internal Clean Architecture layers
    ├── domain/repositories/               # Abstract repository interface (pure Dart, no Flutter deps)
    ├── data/repositories/                 # Concrete implementation (injects DB + encryption)
    └── presentation/                      # UI screens, widgets, Riverpod providers & notifiers
```

### Key Architecture Rules

- **Domain layer**: pure logic, zero framework dependencies. Define `abstract class` repository interfaces here.
- **Data layer**: implement domain repositories. Inject `AppDatabase` + `EncryptionService`. Handle encryption/decryption before DB ops.
- **Presentation layer**: widgets + Riverpod notifiers that depend on repository providers only (never directly on DB).

### Repository Pattern Example

```dart
// features/home/domain/repositories/tracking_repository.dart
abstract class TrackingRepository {
  Future<List<TrackingEvent>> getEvents({DateTime? after, DateTime? before});
  Future<int> insertEvent(TrackingEvent event);
}

// features/home/data/repositories/tracking_repository_impl.dart
class TrackingRepositoryImpl implements TrackingRepository {
  final AppDatabase db;
  final EncryptionService encryption;
  // ... inject via constructor or provider
}
```

## 💻 Coding Conventions

### Dart/Flutter Style

- `final` / `const` everywhere possible
- Widgets > ~25 lines → extract to reusable sub-widgets
- Prefer `sealed class` for states/events (exhaustive switching)
- Naming: `camelCase` vars/functions, `PascalCase` classes/widgets, `snake_case` files/dirs
- Comments: `///` Dartdoc for all public members; comment business logic, skip trivial code
- Avoid magic strings/numbers → use `const` or `enum`
- Logging: `logger` package only — **never** `print()` (lint rule enforces this)
- Patch notes (`assets/patch_notes/*.json`): fr/es bullet items must use the **noun form** of the change ("Mise à jour de…", "Ajout d'une…", "Correction de la…" / "Actualización de…", "Adición de un…", "Corrección de la…") — never infinitives. `en` uses natural phrasing (e.g., "Update … to use …").

### State Management (Riverpod)

- Local mutable state → `Notifier` (`NotifierProvider`)
- Async operations with loading/error states → `AsyncNotifier` (`AsyncNotifierProvider`)
- Keep-alive providers cache a value for the whole session: anything that disposes the underlying resource (e.g. closing the database on reset) MUST `ref.invalidate` that provider and its dependents, or the app keeps serving a dead object
- Override providers in tests using `ProviderContainer(overrides: [...])`
- No global DI container (`get_it`) unless a single global singleton is genuinely needed

### Database (Drift)

- Dart class source of truth: [`lib/data/local/app_db.dart`](lib/data/local/app_db.dart) (schema.sql is generated)
- Versioned migrations — always update migration logic when schema changes
- Encrypt sensitive columns before insert; decrypt on read in the repository layer
- A new table must also be added to the export in `lib/features/export/` (unfiltered read, notes decrypted only through `tracking_event_mapper`, counts kept in sync) — an export that silently omits a table is a broken backup
- …and to the import in `lib/features/import/` (section validation, row contract, insert inside the restore transaction): a table exported but not imported turns a *restore* into data loss, so the two features move together
- Any field added to or removed from the export document must bump `exportFormatVersion` in `ExportRepositoryImpl` **and** the supported version in `ImportRepositoryImpl`. The importer also refuses a document whose `databaseSchemaVersion` exceeds `AppDatabase.schemaVersion` — that guard only catches what a forgotten version bump would otherwise drop silently

## 🌍 Language: the tree is English, French is the product (added 2026-11-01)

English wherever code is read: **comments, test and `group()` descriptions, commit subjects,
docs**. FR/ES live only where they are the product — `lib/l10n/*.arb` and the generated
localizations, `assets/patch_notes/{fr,es}.json`, `assets/terms/terms_{fr,es}.md`, the `store/**`
and `fastlane/**` FR/ES deliverables — and as direct quotes of on-screen strings inside English
prose (in « » or backticks). A French test name is a French string in CI output and in agent
search: English. Fixture values (`miam`, `pâteux`, baby names) are what the app renders, not
prose — they stay. Rule of thumb: an English-only reader must never need French to read, run, or
debug the tree. Measured history: `docs/AUDIT-2026-11-01-language.md`, BACKLOG B10 (closed
2026-11-01) / B19 / B20.

## 🛠️ Build & Test Commands

All commands available via [`Makefile`](Makefile):

| Command | Description |
|---------|-------------|
| `make codegen` | Run `build_runner` for freezed/drift/json_serializable models |
| `make pub-get` | Install dependencies |
| `make lint` | Run `flutter analyze --fatal-infos --fatal-warnings` |
| `make test` | Run all tests with coverage (`--coverage`) |
| `make check-coverage` | Verify ≥ 80% line coverage (uses `lcov`) |
| `make ci` | Full pipeline: pub-get → lint → test → coverage check → store-check |
| `make store-package` | Build `store/v<version>/` from `store/source/en/` (no network) |
| `make store-prose` | Same + TranslateGemma fr/es, raw output archived under `machine/` |
| `make store-check` | Consoles' character limits, note consistency, screenshot inventory |
| `make store-shots` VERSION=1.2.2 | Recapture Play screenshots for fr/es/en (emulator) |
| `make emu-up` [AVD=Small_Phone] | Boot an AVD **headless** (`-gpu swiftshader_indirect`) for a non-interactive leg |
| `make emu-down` | Kill every emulator and **verify** `adb devices` is empty — run it when a pass ends |
| `make build-android` | Build release APK |
| `make clean` | Clean build artifacts |
| `make audit-trivy` | Security scan dependencies with Trivy (HIGH/CRITICAL) |
| `make audit-gitleaks` | Detect leaked secrets in git history with Gitleaks |

### CI Pipeline (GitHub Actions)

1. `flutter analyze --fatal-infos --fatal-warnings` — no warnings allowed
2. `flutter test ... --coverage` — tests with coverage collection
3. Coverage threshold: ≥ 80% for `domain/` and `data/` layers

### Codegen

After adding/modifying `freezed`, `json_serializable`, or `drift` models, run:
```bash
make codegen
```
Then run `make lint` to verify no unresolved imports remain.

## 🧪 Testing Strategy

| Layer | Test Type | Location |
|-------|-----------|----------|
| `domain/` | Unit tests (pure logic, no mocks needed) | `test/features/<module>/domain/` |
| `data/` | Unit tests with mocked DB + encryption service | `test/data/` |
| `presentation/` | Widget tests with ProviderContainer overrides | `test/presentation/`, `test/features/*/presentation/` |

- Use round numbers for synthetic data (10, 100) — keep fixtures simple and verifiable
- Mock repositories strictly; do not duplicate business logic in test helpers

## 🌍 Open Source & Contribution

- **License**: MIT ([LICENSE](.github/LICENSE))
- Required files: [`CONTRIBUTING.md`](.github/CONTRIBUTING.md), [`CODE_OF_CONDUCT.md`](.github/CODE_OF_CONDUCT.md), [`SECURITY.md`](.github/SECURITY.md)
- Commit messages: [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `chore:`, `security:`)

## 🔀 Branch flow: never commit directly to `develop` (added 2026-11-01)

Work happens on a **branch named for the feature or the version**, then `develop` takes it by PR,
then `develop` → `main` by PR. `develop` is an integration branch: it is what CI publishes from and
what the next branch is cut from, so a commit made directly on it has no review, no PR record, and
no place to be dropped if the version slips.

```
release/v1.3.0  or  feat/<item>  or  docs/<topic>  or  fix/<topic>
        │  PR → develop        (this is where review happens)
        ▼
     develop
        │  PR → main           (release cut: tag, store packages, F-Droid metadata)
        ▼
       main
```

- Branch off the **current `develop` tip** for anything destined for the next release
  (`git switch -c release/v1.3.1` after `git switch develop && git pull --ff-only`).
- One PR per concern: a tooling fix that is useful without the release gets its own branch
  (`fix/asc-campaign-locale`), not a commit inside the release branch.
- Never `git commit` with `develop` checked out; never `git push` to `develop` or `main` directly.
- If work did land on `develop` and is unpushed, fix it locally — `git branch <name>` at the wrong
  tip, then `git reset --hard origin/develop` on `develop` — do not rewrite pushed history.
- `.github/CONTRIBUTING.md:37` tells external contributors to branch from `main`; that is the
  OSS-facing instruction for forks. **It is not the maintainer flow above**, and tags/releases are
  cut from `develop` through `main`.

## 🧪 Release Gate: emulator pass before EVERY PR (non negotiable, added 2026-10-03)

**Every PR is preceded by an emulator pass.** No exceptions for "small" changes, no exceptions for
"docs only" once code is in the branch. Unit tests cannot execute a SQLite migration, cannot render a
layout on a 4,7-inch screen, and cannot open the share sheet — the three things most likely to be
broken by a release.

The pass, in order:

1. **Migration path, on a device that has old data.** Install the previously released build first,
   seed events, then install the new build over it and confirm the migration ran and the old data is
   still *visible and correct*. A fresh install creates the schema directly and therefore proves
   nothing about upgrading. Never ship an irreversible migration (`REKEY`, table rebuild) that has
   only been seen on a fresh database.
2. **Screenshots of every touched screen** on the smallest target (`Small_Phone`) and a normal one —
   `xcrun simctl io <udid> screenshot out.png`, then look at the file. Overflow is silent in tests
   that bump their own viewport; it is not silent on a real screen.
3. **The manual entry path**: record a feeding, a sleep, a measurement, then export and inspect the
   JSON. An export that silently omits a section is a broken backup and no test catches it if the
   fixture only contains what the test writes.

4. **The store package** (`make store-check`, no device needed): the publish deliverable is
   built, not hand-written — `python3 scripts/build_store_package.py [--translate]` assembles
   `store/v<version>/` from `store/source/en/`, and
   `scripts/build_store_package.py --translate` produces the French and Spanish prose with
   **TranslateGemma** (`tg-translate`, box). Raw model output is archived under
   `store/v<version>/machine/<locale>/` and then term-aligned to `lib/l10n/app_<locale>.arb`;
   brand names, subtitles and ASO keywords are **never** machine-translated (they are per-locale
   editorial values in `store/source/<locale>/`). Two reasons this is scripted rather than
   remembered, both learned in v1.2.1: a hand-written French listing promised « tétées » while
   the app's own button says **Nourriture**, and the model rendered "nothing is ever uploaded"
   as « rien n'est jamais **téléchargé** » — which in French means *downloaded*, a weaker claim
   in the one sentence that carries the privacy promise. Over-length fields are fixed by
   shortening `store/source/en/`, never by trimming the translation.
   Box has one model slot: do not run `make store-prose` while a `box-*` subagent is queued.
   **Screenshot filenames carry the locale** — `fr-home.png`, `es-history.png`, not `home.png`.
   The capture directories are overwritten by every run and hold whichever language ran last with
   no marker at all, and a French screenshot dropped into the English listing is indistinguishable
   from a correct one in the console, in a zip, and to a reviewer. The folder is not the record:
   the filename is. `store/v<x>/check.py` fails the package on a bare name;
   `/usr/bin/python3 screenshots/android/verify_android.py --locale=fr` verifies an upload set.

5. **Tear the emulators down when the pass ends: `make emu-down`.** CI already does this
   (`if: always()`); a manual pass never did. Measured 2026-11-19, two AVDs left up after a gate
   pass held **15.7 GB** (`footprint` phys_footprint 8.0 + 7.7 GB) on a 96 GB machine whose oMLX
   ceiling is pinned at 92 GB — and `ps` RSS showed 0.6 GB each, so `ps`/Activity Monitor
   understate Hypervisor.framework guest RAM ~13×. Beyond the RAM, a leftover AVD poisons the next
   run: the AVD is single-instance and CI's boot leg dies on `error: more than one device/emulator`
   (run 43129603795). Never size an emulator from RSS; use `footprint -p <pid>`.

Available targets: `flutter emulators` (Android: `Pixel_10_Pro`, `Small_Phone`, `ci_test`) and
`xcrun simctl list devices available` (iOS). Record in the PR description which pass was run, on
which simulator, and what was seen — an unrecorded pass is a pass that didn't happen.

## 📊 Research archive — read before touching mission, locales, APK size, or clinical content

[`docs/research/`](docs/research/) holds the 2026-10-05 evidence base for the "take mamadera where
neonatal mortality is highest" question, and [`docs/PLAN-francophone-neonatal.md`](docs/PLAN-francophone-neonatal.md)
is the decision document derived from it. It cost shared-box GPU time and search quota — **do not
re-derive it.** Load-bearing findings:

- **French covers 368 485 neonatal deaths/yr = 16.2% of the global total** (14.8% on the conservative
  core). `app_fr.arb` is a strategic asset, not one of three symmetric translation files.
- **OWID's neonatal column is a PERCENT — multiply by 10** for NMR per 1 000. The World Bank API and
  WHO GHO Athena both return HTML error shells from this Mac; use OWID's flat CSV.
- **The app ships a daily Vitamin D reminder; WHO 2022 Rec 36 says vitamin D is research-only.**
  Open clinical discrepancy in a default reminder list.
- **No digital intervention has ever demonstrated a neonatal mortality effect** (ImTeCHO flat, CLIP
  negative, PROMPTS null on danger-sign care-seeking, Cochrane uncertain) ⇒ **never market this app as
  mortality-reducing.**
- `NOT FOUND` markers in those files are results, not blanks. Do not launder second-hand GSMA
  numbers into primary citations, and do not reconstruct the IMNCI triage colours — they were never read.

## 🤖 AI Interaction Guidelines

1. Propose local/offline solutions first; flag privacy implications for any cloud suggestion
2. Respect Dart 3 conventions and feature-first Clean Architecture strictly
3. Generate production-ready code: error handling, loading states, edge cases covered
4. When modifying code, list impacted files and suggest corresponding tests to add/update
5. Never delete code without explicit justification and functional replacement
6. Apply YAGNI/KISS — keep implementations simple and direct
