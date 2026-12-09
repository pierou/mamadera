# BACKLOG — known debt, deliberately not paid

Things we know are wrong, cheap-ish to fix, and chose not to fix in the release at hand.
Each entry says **why it was deferred** and **what makes it urgent**, so the next person can
re-decide instead of re-discovering. Nothing here is hidden; nothing here is approved silently.

> **Resolved, shipped and decided items are archived in [`BACKLOG-RESOLVED.md`](BACKLOG-RESOLVED.md)**
> (append-only history). **MOVED 2026-10-20:** **B2** (coarse + fine slider pair — shipped v1.2.1,
> reverted 2026-10-13) and **B5** (out-of-range input swallowed without a message — resolved v1.2.1), bodies
> moved verbatim, numbers preserved. **B1** and **B7** stay here: B1 keeps its full evidence under a
> corrected status line; B7's remaining part (the `HistoryFilter.measurements` chip, re-requested by
> the owner 2026-10-17) shipped in v1.4.0, so the ticket is closed.

> **Status reconciliation, 2026-11-29** (against `develop` @ `d203144`, Flutter tree unchanged since
> the `v1.4.0` tag). Every ticket carrying an `open`-flavoured status line was re-checked **against
> the code**, not against its own status line, because v1.4.0's definition of done —
> `docs/PLAN-v1.4.0.md` §8, "the backlog statuses updated in the release PR: B6/B30/B33/B15/B22/B9/
> B13/B16/B17/B26/B27/B29/B7 closed-or-shipped, B23/B25 status lines corrected" — was not carried by
> that release's PR. **22 status lines corrected**: shipped → B6, B7, B9, B13, B15, B16, B22, B23,
> B25, B26, B27, B29, B30, B33 (14) · partial, with the remainder named → B4, B17 (2) · still open,
> figures refreshed from a re-count → B8, B19, B20, B21, B32, B34 (6). Ticket bodies are untouched: each is a
> decision record and stays verbatim. Where a status line and the code disagreed, the code won and
> the file:line is written into the status line.

---

## B1 — `tracking_events.quantity` has no unit column

**Status:** ~~open~~ **resolved in v1.2.1** — the `unit` column landed (`tracking_events.unit TEXT NULL`,
`lib/data/local/app_db.dart:44`; `measurements.unit` at `:119`), schema v12 (`app_db.dart:151`), commit
`6133af9` tagged `v1.2.1` — see [`docs/release-notes/v1.2.1.md`](release-notes/v1.2.1.md). Body kept as
the decision record · **Severity:** medium · **Cost:** one migration (schema v12) + export format bump
**Found:** 2026-10-03, while adding the `solid` feeding subtype for v1.2.0
**Files:** `lib/data/local/app_db.dart:28`, `lib/features/history/presentation/widgets/history_tile.dart:134`,
`lib/features/home/presentation/widgets/feeding_tracking_dialog.dart:121`,
`lib/features/history/presentation/widgets/edit_event_dialog.dart:243`

### The debt
`tracking_events.quantity` is a `REAL` with no unit. Its meaning is **inferred from the row's
type and subtype**:

| type | subtype | quantity means |
|------|---------|----------------|
| `miam` | `natural` | millilitres (expressed milk) |
| `miam` | `artificial` | millilitres of formula |
| `miam` | `solid` ← new in v1.2.0 | **grams** |
| `dodo` | — | minutes |

`FeedingEvent` has **no duration field** — `quantity` is the only number, and it has always held
millilitres for both milk subtypes. Anyone tempted to relabel `natural` as "minutes at the breast"
is inventing a semantic the stored data never had, and would display every existing expressed-milk
record as a breastfeeding duration. `feeding_tracking_dialog_test.dart`'s *"natural keeps millilitres"*
test exists because a plan asserted minutes, an implementation obeyed, and nothing else checked.

Three call sites hardcode `'ml'` for feeding and derive nothing from the subtype
(`history_tile.dart:134` does `feeding: (_) => 'ml'`). The unit is a property of the *event*, but
it lives in the *code that renders the event*.

### Why it was accepted
This was already true before v1.2.0 — minutes vs ml was the same inference. Adding `solid` extends
existing debt rather than creating it, and the alternative was a schema migration landing days before
the v10→v11 re-key had been run on a single real device. Two irreversible migrations in one release,
both unverified on hardware, is how you lose a user's data.

### What makes it urgent
1. **The day a meal is logged in ml and g at once** — a bottle *and* pureed food at one sitting — the
   model cannot express it. One row per event, one number, one inferred unit: the second food's
   quantity becomes ambiguous or the meal has to be split into two events with no link between them.
2. **Any future import of a foreign format** (another app's export, a spreadsheet restore) cannot be
   validated: an out-of-range value is only detectable if you know what unit you're checking against.
3. **Rendered output is wrong for `solid`** unless every display site was updated in lockstep. A missed
   site prints "40 ml" for 40 g of pureed food. That is a wrong health number on screen, in an app whose
   entire promise is correct health numbers. Four sites hardcoded `'ml'` for all feeding and had to be
   found and fixed in v1.2.0 — the fourth was not in the plan's list.
4. `measurements` (v1.2.0) *does* carry a `unit` column (`app_db.dart:102`). The schema now contradicts
   itself: one table states its unit, the other assumes it.

### Decision (owner, 2026-10-03): fix it in v1.2.1, and breastfeeding becomes MINUTES
Per-subtype units are now the product contract, not an accident of inference:

| subtype | unit | who chooses |
|---------|------|-------------|
| `natural` | **`ml` or `min` — chosen by the parent** | the parent, at input time (toggle) |
| `artificial` | `ml` | fixed |
| `solid` | `g` | fixed |
| `dodo` | `min` | fixed |

Amendment owner 2026-10-03 (second): the breast is fixed **neither** to minutes **nor** to ml. The parent
chooses. Nursing counts in minutes, pumping counts in ml, and the same mother does both
the same day — freezing the subtype would have removed one of the two usages, which is no small thing for
a pumping parent. The toggle only shows for `natural`; the other subtypes stay frozen,
because only one unit has meaning there.

### Backfill at migration v12 — explicit rule
**All existing `natural` rows get `'ml'`**, because that is what the interface
was showing: a parent who entered 20 saw « 20 ml », so the data *meant* to be 20 ml. No
arithmetic conversion, no inference: we name the unit the user saw. A row whose
unit was guessed as minutes would be fabrication.

Accepted consequence: at the breast, `ml` and `min` coexist in the same column and the same subtype.
Any aggregate must filter on `unit` — adding minutes to millilitres is not an
approximation, it is nonsense. Verified: nothing sums feeding volume today.

That makes the `unit` column a **prerequisite**, not a cleanup: without it, `quantity` would hold
minutes and millilitres under one subtype name with nothing distinguishing them.

### The backfill trap, stated before anyone writes the migration
Rows written before v1.2.1 under `natural` contain **millilitres** — entered through an `ml` picker,
labelled `ml`, on builds already shipped. There is no way to recover whether a given historical
`natural` row of `20` meant 20 ml or 20 minutes, so **do not convert them**. They backfill to `'ml'`
and stay `'ml'`, truthfully. Consequences, all of them intended:

- `natural` rows carry two units across time, distinguished only by `unit`. Any query, chart or
  "last fed" logic that ignores `unit` will mix volumes and durations. Verify there is no such query
  before shipping — today there is none, nothing sums feeding volume (checked 2026-10-03).
- ~~Expressed milk loses its input field~~ — **resolved** by the ml/min toggle on `natural`
  (amendment above): no fourth subtype, the breast accepts both units.
- Duration of a feed becomes available per row, which is what a paediatrician asking "how long does
  she feed?" actually wants. That is the gain paying for all of the above.

### The fix
Schema v12: `ALTER TABLE tracking_events ADD COLUMN unit TEXT`. Backfill honestly, per row:
`sleep`→`min`; `miam`+`artificial`→`ml`; `miam`+`solid`→`g`; **`miam`+`natural`→`ml` for every row
that already exists** (that is what they mean), and `'min'` only for rows written by v1.2.1 and later.
Default for new rows comes from the subtype at insert time, so no code path can write a unit-less row.
Then make every read path render from `unit` and delete the hardcoded `'ml'` literals. Export format 3,
importer accepts 2 and 3, and a format-2 backup's feeding rows backfill to `'ml'` — never `'min'`.
Same discipline as v11: explicit column list in any `INSERT … SELECT`, export stability test extended
to cover `unit`, and an emulator migration pass with pre-existing v11 data before the PR (AGENTS.md).

**Ordering:** v1.2.0 (schema v11) ships and is verified on a device first. v1.2.1 carries v12. Two
unverified irreversible migrations in one release is how a re-key goes wrong with no rollback.

### Do not
Do not "fix" this by widening reminder matching to `type == miam`. Reminders match `subtype`
exactly (`reminders_repository_impl.dart:58`) — that is why `Solide` (pureed food) does **not** silence a milk
reminder. That exactness is behaviour, not oversight.

---

## B3 — v1.3.0 sync requires a written change to the privacy mandate

**Status:** **IMPLEMENTED on `feat/lan-sync` (2026-12-07), release gate pending.** The gate opened
with the owner's signature 2026-12-06 (mandate amendment in `AGENTS.md` + README Explicit rows);
the owner then approved the recommended design bundle the same day the implementation started
("go") and put F-Droid back in scope ("put back in fdroid", 2026-12-07 → D-B5 resolved: same app,
new permission, in the v1.5.0 MR). What exists: opt-in LAN sync off by default with a consent
screen in Options at activation; pairing that exchanges a shared key, verified by a six-digit code
displayed on both phones behind a SHA-256 commitment (D-B3/D-B9 in `docs/PLAN-sync-phase-b.md`);
AES-256-GCM transport feeding the **shipped** merge path — a peer document is reviewed in the same
`ImportDataDialog` as a file and can never reach the replace mode; pairings in secure storage,
never in drift or the export (pinned by test); 78 sync tests including the §4 equivalence proof.
What is left: the §5 emulator pass (two devices), the store-package regeneration at the release
cut, and the F-Droid MR update. **Phase B.5** (the merge trigger — opt-in automatic exchange behind
a second switch, owner signatures 2026-12-08, plan in `docs/PLAN-sync-auto.md`) amended the mandate
wording a second time: automatic *exchange* while both phones are in use, never in the background,
and every merge still waits for the parent. The
owner's design calls of 2026-12-06: **shared key exchanged at pairing** (ciphertext on the wire),
**consent screen in Options at activation**. Phase A (manual merge over
the share sheet) shipped in 1.5.0 and needed no mandate change at all (no network), which is precisely
why it was unblocked first; Phase C (cloud/relay — including the internet-reach / E2E-over-relay variant
discussed 2026-11-14) is **out of scope for now**
(re-decidable, not closed) · **Severity:** structural (Phase B)
**Files:** `docs/ROADMAP-reminders-and-sync.md` §6 + §7 decision 5, `README.md` privacy promises

The gate was: the app's core promise, *no network transport exists anywhere*, contradicts LAN peer
sync — not a feature decision but a promise decision, and only the owner can rewrite the promise. The
owner rewrote it on 2026-12-06 (see the AGENTS.md amendment above and the status line), so code,
dependencies and spikes are permitted from here; see `AGENTS.md`
"Privacy-First Mandates (NON NEGOTIABLE)".

---

## B4 — Insufficient contrast: the yellow (day) and the brown (night)

**Status:** open, v1.3.1 — **fixed 2026-11-03 on `release/v1.3.1` by the structural alternative**
(labels pinned to the guaranteed-contrast text, tints kept) · **re-measured on device
2026-11-03 from the v1.3.1 store frames — all 8 button×theme pairs pass** (miam light
**1.15→14.89:1**, sante light **1.89→13.46:1**, caca dark **1.43→12.00:1**, dodo dark
4.57→9.54:1, dodo light 2.07→passes; method: `scripts/wcag_sample.py` on sips crops of
`store/v1.3.1/screenshots/play/fr/fr-home.png` and the ASC dark frame) ·
**measured 2026-11-01: 4 of 8 button×theme pairs fail AA**, not the 2 this ticket
names · **Priority:** real accessibility · **Cost:** paid — no identity colour changed
— **updated 2026-11-03:** the `+N`-pill part of the scope is removed by **B23** (the pills no
longer exist, so there is nothing left to fix their contrast); the button labels, the quantity
readout and the segmented toggles remain
— **re-checked 2026-11-29, residual only:** the label pin is in place and holds —
`track_button.dart:177` paints the label `theme.colorScheme.onSurface`, with the accent kept only in
background, border, icon and shadow. What is genuinely left: the secondary « last tracked » line
paints hardcoded `Colors.white70` / `Colors.black54` (`track_button.dart:196-200`) instead of a
`colorScheme` role, so it is the one line on that card whose contrast is not guaranteed by the
theme; and the accent-tinted home icons remain an owner palette call, not a contrast fix (recorded
below). **Status: open, residual.**
**Found:** 2026-10-04, by eye on Android (light) and iOS (dark) captures

### The problem, seen and not guessed
- **Light mode:** the « Feeding » button is pale yellow on a pale yellow background — barely
readable.
- **Dark mode:** the « Couche » button is dark brown on a dark background — barely readable.
Both are **already in production** (the theme did not change on this branch). This is not a matter
of taste, it is a parent reading the screen one-handed, half asleep, at 3 h, on a dimmed screen.

### Measured, 2026-11-01 — the ticket understates it

Computed from the palette (`lib/core/theme.dart:35-38`) composited through
`lib/features/home/presentation/widgets/track_button.dart:173-214`: the label is painted with the
**accent itself** (`:210`) on a card made of the same accent at 8 % / 2 % over the scaffold colour.
The structural fix below is therefore already proven elsewhere: the selected feeding chip, painted
`onSecondary` (white) on `miam` at 20 %, measured **1.05:1** and **15.29:1** after pinning the
label to `onSurface`.

| Button label | light | dark | verdict |
|---|---|---|---|
| `miam` Feeding | **1.17:1** | 8.64:1 | fails in light |
| `sante` Health | **2.04:1** | 5.08:1 | fails in light |
| `dodo` Sleep | **2.28:1** | 4.57:1 | fails in light |
| `caca` Diaper | 7.56:1 | **1.43:1** | fails in dark |

The failure is visible in the project's own release evidence:
`docs/release-evidence/v1.3.0/pixel_10_pro/06-home-nora-after-migration.png` — "Feeding" and
"Weight" are pale yellow on pale cream and nearly disappear, and the M8 gate **passed with that on
screen**.

**Item 1 is now paid — sampled from a device capture, 2026-11-01.** From
`docs/release-evidence/v1.3.0/small_phone/25-home-v121-before-upgrade.png` (Small_Phone, 720×1280,
French, light mode): label = darkest pixel in the glyph box, card = median of an empty patch of the
same card.

| Label | pixel-sampled | computed above | note |
|---|---|---|---|
| Nourriture (`miam`) | **1.15:1** | 1.17:1 | label samples as `rgb(255,224,130)` on `rgb(246,241,225)` |
| Santé (`sante`) | **1.89:1** | 2.04:1 | |
| Dodo (`dodo`) | **2.07:1** | 2.28:1 | |
| Couche (`caca`) | 6.47:1 (passes) | 7.56:1 | the control: a passing pair measures clearly above 3:1, so the method is sound |

The computed table was right within ~10 %, and `22-home-v130-after-upgrade-b4-wash.png` is
pixel-identical in these regions — the wash ships in v1.3.0 exactly as it shipped in v1.2.1.
The quantity readout is the same defect in another place: « 3 min » in
`20-edit-dialog-v130-fr-chips.png` is the accent painted as text on white.

**And one more instance, measured in the store artefact (2026-11-01).** The recaptured
`store/v1.3.0/screenshots/play/fr/fr-feeding_dialog.png` puts the **unit segmented control** in the
same dialog: selected « Minutes » is white on `rgb(183,231,255)` = **1.32:1**. Same frame, the
selected feeding chip that this release fixed measures **1.01:1 → 15.88:1**, so the tool agrees
with the fix. B4's scope is therefore: identity buttons, `+N` pills, quantity readout, **and the
segmented toggles**.

Measurements are repeatable, not folklore: **`scripts/wcag_sample.py`** (added 2026-11-01, stdlib
only — it decodes PNG itself because there is no PIL here and `sips` cannot read a pixel).
`scripts/wcag_sample.py <png> --find blue,yellow,green,bluetxt,brown` auto-locates the accent
widgets and prints the pair + the AA verdict; explicit boxes take `--extreme light|dark` when the
text colour is known.

### Candidates, with the ratio to measure — not to guess
WCAG AA rule: **4,5:1** for normal text, **3:1** for large text (≥ 24 px / bold ≥ 18,7 px).
Button titles are large, but the pills (« Vit. D ») and the values (« 3 510 g ») are not
— so it is 4,5:1 that must be targeted on the labels of these buttons.

| role | problem | candidate to test |
|---|---|---|
| `miam` (yellow, light) | too pale on a light background | dark amber `#B26A00`, or saturated yellow `#E0A400` **with dark brown text** on top |
| `couche` (brown, dark) | too dark on a dark background | terracotta `#C97B5A`, or clay `#D08B6A` |
| segmented control, selected segment (`Minutes`, `Millilitres`) | **1.32:1**, white on `rgb(183,231,255)`, measured in the Play frame | a text colour on the tint, or a dark label on the light tint — same structural fix |
| structural alternative | — | keep the tints, but make the **label** a guaranteed-contrast text colour (dark on light background, light on dark background), and reserve the tint for the background and the icon |

The structural alternative is probably the right one: it keeps the visual identity (the four
colours that distinguish care/feeding/nappy/sleep) without asking a pastel tint to carry
the readability of the text.

### The fix (implemented 2026-11-03, `release/v1.3.1`)
The structural alternative, not a new palette — no identity colour moved:

1. **Track-button label** (`track_button.dart`): painted with
   `colorScheme.onSurface` instead of the accent. The accent stays in the background
   gradient, the border, the shadow and the icon. The chip fix's measured pattern
   (1.05:1 → 15.29:1 after pinning) applied to the same defect.
2. **Quantity readout** (`quantity_picker_inline.dart`): the value text — and the hint
   state, which painted `primary` (sante green ≈ 2.4:1 on white, same class) — now take
   `onSurface`. The accent stays on the slider track/thumb and the stepper buttons.
3. **Segmented control** (`theme.dart`): `onSecondaryContainer` is now **explicit** in both
   schemes (light → `lightTextPrimary` ≈ 13.8:1 on the `B3E5FC` tint, dark →
   `darkTextPrimary`). Left to the `MaterialDynamicColors` derivation from the dodo
   `secondary`, it resolved to white on the pale tint — the measured 1.32:1.

Regressions: `track_button_test.dart` (label = onSurface, both themes),
`quantity_picker_inline_test.dart` (value = onSurface, both themes),
`theme_test.dart` (the two pins).

### To do before the v1.3.1 screenshots are final
1. ~~Measure the real ratio of the current pairs~~ **done 2026-11-01**, table above (device sample,
   `small_phone/00-note.txt` §4). Still owed: the same sample in **dark** mode, which so far exists
   only as a computation — **and now the post-fix sample in both themes**
   (`scripts/wcag_sample.py` on the 1.3.1 captures; the gate pass covers both themes).
2. ~~Choose one pair per theme~~ — superseded: the structural fix changes no pair's background,
   so there is nothing to choose; the verification is the re-measurement, item 1.
3. Do not change an identity colour lightly: these four tints are the app's
   wayfinding system, and an unmeasured colour change can break two others. **Honoured —
   the palette is untouched.**

### Left in the open (observed 2026-11-03, not in the fix)
The track-button **icon** is still the accent on its own accent-at-15 % disc — the miam icon in
light mode sits at roughly the same 1.15:1 as its former label. The ticket's structural proposal
explicitly reserves the icon for the tint, so it ships as-is; if the re-measurement or the owner
wants the icon readable too, that is a palette call (dark icon glyph on the tint), not a label
tweak. Same for the 16 px `secondary`-tinted icons in the history tiles (`history_tile.dart:223`,
`measurement_history_tile.dart:68`) — 2.65:1 for miam/dodo, below the 3:1 graphic rule.

**Resolved 2026-11-04 on `fix/contrast-measurement-history` (ships in 1.3.1, build 15):** the owner
chose the ink-glyph-on-tinted-disc strategy — `HistoryTileLeading` now renders the canonical
glyph in `onSurface` on a 20 % disc of the event's tracking-type accent (the same per-type
colour as the home buttons), and `measurement_history_tile.dart` drops its accent glyph for the
same treatment. Measured on the 20 % discs: light 11.5–15.3:1, dark 7.9–12.8:1 on all eight
accent×theme pairs, against the 3:1 graphic rule. The measurement **button labels** (1.14:1 for
the weight button in light mode) got the same `onSurface` pin as the track buttons — the
v1.3.1+13 readability line covered the four track buttons only. Still open, by the same owner
decision: the **home button icons** (`TrackButton`, `MeasurementButton` — accent glyph on a
15 % disc) stay accent-tinted as identity; making them readable is a palette call (dual
per-theme palette), not a contrast fix.

---

## B6 — The Vitamin D reminder is on by default; WHO 2022 (Rec 36): research only

**Status:** ~~open~~ **resolved in v1.4.0** — **decision A** (owner, 2026-10-06: no migration, new
default only) shipped as `enabledByDefault`. `ReminderItemPresets.vitaminD` carries
`enabledByDefault: false` (`lib/features/reminders/domain/entities/reminder_item.dart:94`) and the
"missing row ⇒ enabled" assumption is gone from every read site: `settings[item.id]?.enabled ??
item.enabledByDefault` (`reminder_providers.dart:100`), `setting?.enabled ?? item.enabledByDefault`
(`reminder_scheduler.dart:219`), the two settings switches (`reminder_settings_screen.dart:149,262`)
and the notifier's write fallbacks. Observed on device, not assumed: v1.4.0 M9 gate leg **test2** —
a baby created after the upgrade shows Vitamin D **OFF** on the settings screen. · **Cost:** paid
*(was: open, high priority (clinical))*
**Found:** 2026-10-05, research archive (`docs/research/2026-10-05-clinical-evidence.md`, Rec 36);
removal request to the backlog by the owner, 2026-10-06.
**Files:** `lib/features/reminders/domain/entities/reminder_item.dart:51` (preset `vitamine_d`),
`lib/features/reminders/presentation/providers/reminder_providers.dart:84` (`settings[item.id] ?? true`),
`lib/features/reminders/presentation/providers/reminder_settings_notifier.dart` (the doc comment
documents « clé absente = activé » ),
`lib/features/reminders/presentation/screens/reminder_settings_screen.dart` ,
`lib/features/reminders/presentation/widgets/reminder_row.dart`.

### The fact
The default reminder list includes a daily Vit. D pill (`ReminderItemPresets.vitaminD`,
`Daily()`, triggered by a health event of subtype `vitamine_d`). All presets are **enabled by
default**: the filter is `settings[item.id] ?? true`, and the notifier's doc comment says it explicitly <!-- lang:fr: verbatim doc comment, quoted below -->:
« Une clé absente signifie *jamais touché*, donc **activé** : » <!-- lang:fr: verbatim doc
comment -->
« l'extinction est une option de retrait, pas une adhésion. » <!-- lang:fr: verbatim doc comment
-->
« Un parent qui n'ouvre jamais cet écran continue de recevoir Vit. D, Vit. K, Yeux et Visage. »
<!-- lang:fr: verbatim doc comment -->

WHO 2022 *Caring for the newborn*, Rec 36: vitamin D supplementation of the newborn is
**research only** — not a recommendation (Rec 35 shows the model for vitamin A: context thresholds,
never a systematic supplement). The app therefore sends, every day, by default, a reminder for a
practice the reference guideline does not recommend — in an app whose reason for being is the
neonatal mortality areas (`docs/PLAN-francophone-neonatal.md`). It is the open clinical discrepancy documented in
the research archive: « This is a live clinical discrepancy in the current build, in the app's
own default
reminder list. »

### The fix (mechanics)
1. Add `enabledByDefault` (bool, default `true`) to `ReminderItem`; set it to `false` on `vitamine_d`.
2. The filter becomes `settings[item.id] ?? item.enabledByDefault` . The
« clé absente = activé » invariant
   stays intact for all the other items — the opt-out model is preserved, only the Vit. D becomes opt-in.
3. `reminder_settings_screen.dart` / `reminder_row.dart` must render the switch's initial state from the same
   fallback — verify that no « activé par défaut » is re-coded in the widget.
4. Tracking stays: `HealthSubtype.vitamineD` (`tracking_enums.dart:290`) remains in
   `health_subtype_dialog.dart`. A parent with a prescription keeps logging vitamin D, and the reminder stays
    re-enableable in « Réglages » → « Rappels » (Settings → Reminders). We change the
    **default**, not the **function**.
5. l10n: add a short justification on the settings row (« Non recommandé en routine — OMS 2022, Rec 36 ») in fr/en/es, so that the off-by-default state does not look like a bug.

### Decision point (owner) — existing installations
A parent installed before this change has « Vit. D = jamais touché » = **on**. Two options:
- **A. New default only** (no migration): existing ones keep receiving the reminder until
  manual turning off; new babies/installations start off.
- **B. Migration** seeding `reminder_settings(baby_id, 'vitamine_d', enabled: false)` for all existing
  scopes (profiles + carry-over `''`): all installations flip at upgrade.

Recommendation: **A** + a patch note explaining the change. B silently removes a visible reminder
without consent — exactly the sin that B1's backfill rule refuses for data (« on nomme l'unité que l'utilisateur a vue »).

**Decision (owner, 2026-10-06): A.** New default only, no migration. Existing installations
keep the reminder until manual turning off; new babies/installations start off.
Patch note explaining the change (without marketing it as « l'app suit l'OMS » — see « Do not »
).

### Do not
- Do not **remove** the vitamin D reminder or the `vitamine_d` health subtype.
« Recherche uniquement » is
   not « interdit » : in part of the target market (US practice, AAP: 400 IU/day) it is the
   standard. The
  removal is a different, much noisier decision.
- Do not invert the **global default** « clé absente » to « désactivé » : the opt-out carries
the Vit. K
  presets (after the first month), Yeux, Visage — all would become opt-in and a new parent's home screen
  would be empty of reminders.
- Do not present this change in store/patch notes as
« l'app suit désormais l'OMS sur les suppléments » : the rest of the default list (eyes, face,
Vit. K) is care hygiene,
  not a WHO-derived list. An over-generalisation is a clinical promise that the research
  archive forbids making.

---

## B7 — The History tab does not have *all* event types: measurements are absent from it

**Status:** **closed — shipped in v1.4.0** (verified on `develop` 2026-11-29:
`HistoryFilter.measurements` at `lib/shared/domain/entities/tracking_enums.dart:368`, in the pill row
at `history_screen.dart:30,238`, rendered by `MeasurementHistoryTile`). The remaining part — the
dedicated `HistoryFilter.measurements` chip — was **implemented as v1.4.0 M6**. `HistoryFilter.measurements` added (last in
`values`, so it sits after the tracking types instead of among them), `fromString` resolving the
French spelling `mesures`, `labelKey: filterMeasurements` in fr/en/es, and the chip in the History
pill row (neutral accent: the ticket says measurements are neither a type nor an existing colour).
The filter reads `MeasurementRepository.allForBaby` alone — no read of `tracking_events`, no
written row, **no schema merge** (the ticket's "Do not": a single numeric column carrying
semantics is exactly B1's debt, and `tracking_events.quantity` is in the clear at rest). One trap
closed while passing through: `HistoryFilter.trackingType` answered `'measurements'` for the new
value, a string no `TrackingType` parses whose safe fallback would have listed **feedings under
« Mesures »** — it returns `null` now, meaning « not one type », documented as such. Tests: 4 enum
cases + « the measurements chip lists measurements and nothing else (B7) ». Nothing bumped in the
export format, as planned — a chip is a read question.
Original status: the timeline part is **shipped in v1.2.1** (verified in the code, 2026-10-17:
   `measurement_history_tile` in `history_screen`, `tracking_events` + `measurements` merge in
   `history_notifier`); what remains on this ticket, re-requested by the owner on 2026-10-17
    (« filtrer les événements de l'historique par mesures »): the dedicated
    `HistoryFilter.measurements` chip,
   explicitly **out of v1.2.1 scope** (the plan's « Out of scope » section: « no `HistoryFilter`
   value for growth ») → v1.3.0 candidate. · **Cost of the remaining part:** small
**Found:** owner request, 2026-10-06 (« l'onglet historique devrait avoir tous les types d'événements »),
   verified in the code — and cross-checked against the v1.2.1 plan on 2026-10-06; the
   chip filter request was re-opened on 2026-10-17, exact scope below.
**Files:** `lib/features/history/presentation/screens/history_screen.dart:20` (`_filters`:
all/miam/dodo/caca/sante), `lib/features/history/presentation/providers/history_notifier.dart:28-50` (only
consults `tracking_events`), `lib/features/history/data/repositories/history_repository_impl.dart`
(`getAllEventsOrdered`, `getEventsByType`), `lib/shared/domain/entities/tracking_enums.dart:320`
(`HistoryFilter`), `lib/data/local/app_db.dart:96` (table `measurements`, separate, encrypted values),
`lib/features/history/presentation/widgets/history_tile.dart`.

### The fact
« Historique » (History) promises all events; it only shows `tracking_events` (miam, dodo, caca,
sante).
Since v1.2.0, weight/height/temperature live in the **`measurements`** table — a separate table, encrypted
values, unit in its own column, its own repository (`MeasurementRepository.allForBaby`, scoped to the baby, already
sorted newest to oldest). The parent's « tous » (all) view is therefore silent on an entire
class
of events: measurements only appear on the Croissance (Growth) screen (itself hidden in the menu, see B8).
A parent who wants « tout ce qui s'est passé aujourd'hui » (everything that happened today) does
not see the weight logged this morning.

### To do
**Part v1.2.1 — SHIPPED (do not redefine, it is the plan's contract)**: unified timeline in **read-only** —
`history_notifier` merges `tracking_events` and `measurements` sorted by timestamp, each row
rendering its unit from its own `unit` column; modification/deletion addressed to the source
table (never to both); **no duplication** in `tracking_events` — the plan refuses it
explicitly: `quantity` there is **in the clear** at rest, duplicating would create an unencrypted
copy of the app's most sensitive data. Tile
« échec de déchiffrement → `growthValueUndecryptable`, jamais un nombre inventé ».
See the plan for the editing details (`measurement_sheet.dart` or
`edit_event_dialog.dart`).

**Remaining part (v1.3.0 if still wanted)**:
1. `HistoryFilter.measurements` (value `'mesures'`, l10n label fr/en/es) on top of the inclusion in
   `all` (the latter arrives with the v1.2.1 timeline); `HistoryFilter.fromString`: `'mesures'` before the
   fallback `all` (the safe fallback already in place).
2. The chip is inserted into `_filters` of `history_screen.dart` — position and icon at the plan (measurements
   are neither a `TrackingType` type nor an existing colour).
3. Nothing to bump in the export format: measurements are already exported/imported, the chip is a
   pure read question.

### Do not
- Do not migrate `measurements` **into** `tracking_events` to « unifier » the history. The two
tables have
  different contracts (`unit` column, encrypted value, `kind` enum, no subtype); B1's debt shows
  precisely what a single numeric column carrying semantics does. A **display**
  merge is enough; a schema merge is an irreversible migration with no gain.
- Do not add `reminder_completions` or `reminder_dismissals` to the history: they are
  service logs, not the baby's events.

---

## B34 — French copy is typographically inconsistent (apostrophe, `:` spacing, two undeclared placeholders)

**Status:** open, found during the v1.4.0 M7 l10n sweep (2026-11-18) · **Severity:** low (product
polish, one screen at a time) · **Cost:** small but it touches shipped copy, so it wants its own
release rather than a ride-along
**Re-counted 2026-11-29 — the body's figures are stale, use these:** `app_fr.arb` — 315 string values,
**36** carrying a straight `'`, **0** carrying `’`; `assets/patch_notes/fr.json` — 140 strings, **70**
with `'`, **0** with `’` (en 23/0, es 1/0). Space before `:` is missing in **three** of the four named
keys — `reminderLastDone` « Dernière fois: », `errorMessage` « Erreur: », `durationPrefix` « Durée: » —
because `quantityPrefix` already has it (« Quantité : »); so "two strings" in the body is a count, not a
list. `@durationPrefix` / `@quantityPrefix` placeholder blocks are absent in **all three** arbs, so the
untyped-`Object` getters are an en/es problem too, not a fr one.
**Sequencing (decided 2026-11-29):** not a 1.4.1 while F-Droid MR !53740 is under review — every
version bump costs a recipe push plus an MR re-pin on an MR that is already green-but-waiting.
Proposed home: **v1.6.0**, after the merge release.
**Found:** `app_fr.arb` audit, v1.4.0 M7.
**Files:** `lib/l10n/app_fr.arb`, `assets/patch_notes/fr.json`, `lib/l10n/app_localizations*.dart`,
`lib/features/history/presentation/widgets/history_tile.dart` (`durationPrefix`), `store/**` fr copy

### The fact
Three different spellings of the same apostrophe are live in the app at once: **32** `app_fr.arb`
values and **88** patch-note items use the straight `'` (`Utiliser l'heure`, `Ajout d'une note`),
while four keys introduced in v1.4.0 M4 used the typographic `’` (`Jusqu’au`, `s’arrête`,
`l’accueil`). M7 normalised those four **to the house convention** rather than the reverse, because
the majority and the reviewed patch notes both use `'` — but `'` is the wrong glyph for French
text, and the app is a French product first (`docs/PLAN-francophone-neonatal.md`).
Two related loose ends in the same audit: `reminderLastDone` (« Dernière fois: {date} »),
`errorMessage` and `durationPrefix` (« Durée: {minutes} min ») have **no space before the colon**,
which French typography requires; and `durationPrefix` / `quantityPrefix` carry placeholders with
**no `@…placeholders` metadata**, so their generated getters take `Object` instead of `String` —
a wrong-typed argument there compiles.

### To do
1. Decide the glyph once (proposal: `’` everywhere, i.e. correct French, with the patch notes and
   the 32 arb values following in the same change), then apply it mechanically and re-run
   `make l10n`.
2. Add the required space before `:` in the three strings (a narrow no-break space is the correct
   one on iOS/Android; a plain space is acceptable and is what the store copy already uses).
3. Declare the placeholders of `durationPrefix` and `quantityPrefix` in all three arbs so the
   generated getters are typed.
4. Check the screenshot pipeline afterwards: `Durée: 45 min` appears in captured store shots
   (`store/v*/screenshots`), so a glyph change re-stales the uploads — the reason this is its own
   release and not a v1.4.0 side effect.

### Do not
- Do not mix the two directions in one commit: half-normalising is worse than either convention.
- Do not re-shoot store screenshots for a glyph without saying so in the PR: the uploads are
  versioned assets, not build output.

---

## B8 — Measurements: no dedicated tab, no visualisation

**Status:** open (owner request, 2026-10-06: « un onglet de visualisation pour les mesures ») ·
**Cost:** small on the router side, medium on the chart side (dependency or `CustomPainter`)
**Re-checked 2026-11-29 — still open, and both halves:** `/growth` is still a `GoRoute` *outside* the
`ShellRoute` (`lib/core/router.dart:141-145`; the shell holds exactly 3 destinations, hence the 3-item
`BottomNavigationBar` at `:277-296`), and `GrowthScreen` renders value cards + tiles with **no chart**
(no `CustomPainter` under `lib/features/growth/`, no chart package in `pubspec.yaml`). Deferred out of
v1.4.0 and out of v1.5.0 (Phase A sync is its own schema release); proposed target **v1.6.0**, where
the chart-dependency question gets its own decision — no release since v1.3.0 has had to face a new
dependency, and this ticket is where that changes or explicitly does not.
**Files:** `lib/core/router.dart:23` (`AppRoute`: home/history/menu), `:137` (route `/growth`
**outside** the shell), `lib/features/menu/presentation/screens/menu_screen.dart:111` (`context.push('/growth')`),
`lib/features/growth/presentation/screens/growth_screen.dart` (3 last-value cards + flat list, no
chart).

### The fact
Croissance (Growth) is today a full-screen push from the Menu — two taps deep — and its
« visualisation » is three last-value cards above a flat list. There is **no**
chart: no weight curve over time, no trend. A parent who follows their
newborn's weight is looking at tiles, not a trajectory.

### To do
1. Move `GrowthScreen` into the `ShellRoute` as the **fourth tab** of the bottom navigation. Order:
   Home, History, Croissance, Menu (to validate at the plan — the Menu stays last, it is the service
   tab; four tabs is Material's comfort limit, we do not add a fifth).
2. `AppRoute` enum + `routeIndex` + `_routeIndexForPath` + nav label/icon (new l10n key or
   reuse of `growthScreenTitle`/`growthMenuTile` — check the three arbs).
3. The Menu's « Croissance » tile becomes redundant: remove it or keep it as a shortcut —
   decision at the plan. If kept, the tab and the tile lead to the same place (the push disappears,
   replaced by tab navigation).
4. The visualisation itself: **weight over time** curve (height optional). Two paths:
   - (a) home-grown `CustomPainter` — zero dependencies, faithful to the privacy charter, ~one day;
   - (b) pure Dart chart package (e.g. `fl_chart`) — **audit required**: `make audit-trivy` +
     dependency privacy review (AGENTS.md: no dependency without audit, zero network,
     zero telemetry).
   Decision at the plan; (a) has no reason to be refused.
5. **Temperature** does not go into the chart: temperature has no meaning as a trend (it is a
   state, not a trajectory). It stays card + list. The chart carries weight (and height).

### Do not
- Do not overlay **WHO percentiles** (growth curves). It is clinical content: the research
  archive is explicit — no digital intervention has ever demonstrated an effect on neonatal mortality,
  the app must not market itself as a clinical tool, and the archive refuses to reconstruct IMNCI
  triage colours from second-hand sources. A percentile overlay without clinical
  review would be the app's first **interpretation** of health data. If percentiles are
  ever wanted, it is first a research task (docs/research/), not a chart parameter.
- Do not create a **fifth** tab « tous les événements » (all events): B7 merges measurements
into
  Historique (History). The Croissance tab and the history's `measurements` filter are complementary —
  the tab for the **visualisation**, the history for the **chronological register** — not rivals.
- Do not touch export/import in this ticket: measurements already travel (`docs/import-database-plan.md`,
  export format). The tab changes the presentation, not the data contract.

---

## B9 — Baby selection at the top of the app: the app bar's name is inert

**Status:** ~~open~~ **resolved in v1.4.0 (M6.1)** — `showBabyPickerSheet` /
`BabyPickerSheet` (`lib/features/baby/presentation/widgets/baby_picker_sheet.dart:18`) is opened from
the Home `AppBar` title, which is now an `InkWell` (`home_screen.dart:367-369`); `add_baby_dialog.dart`
(`showAddBabyDialog`) was extracted out of `baby_profile_section.dart` so both entry points share one
dialog. Screen captured in the v1.4.0 M9 device pass (`m9-03`, the B9 switcher). · **Cost:** paid
**Found:** verification of 2026-10-06 — the active baby's name is shown as the title of the home
    app bar (`home_screen.dart:316-335`, « contexte, pas titre » ) and does nothing; switching
    baby
   requires Menu → « Profil bébés » (baby profiles).
**Files:** `lib/features/home/presentation/screens/home_screen.dart:316-335` (AppBar, title = name,
   inert), `lib/core/providers/active_baby_provider.dart:32` (`switchProfile(id)` already exists),
   `lib/features/menu/presentation/widgets/baby_profile_section.dart` (existing list UI, for
   visual consistency), `lib/features/baby/presentation/providers/baby_profile_providers.dart`.

### To do
1. Make the home AppBar title clickable (affordance `expand_more`), opening a bottom sheet:
   list of profiles (avatar + name + birth date), active profile checked, tap →
   `ref.read(activeBabyProvider.notifier).switchProfile(id)`, the sheet closes.
2. An « Ajouter un bébé » (Add a baby) row at the bottom of the sheet → the existing profile
creation flow (the one
   the Menu section uses), so the top entry is complete: we switch **and** we add without
   going back down into the Menu.
3. Single-baby case: decision at the plan — the sheet still opens (consistent, it is also where we
   add the second one) or the affordance disappears (less noise, inconsistent). Recommendation: the sheet
   always opens, it is the « famille » (family) entry point.

### Why it is cheap and safe
The reactive chain already exists: the reminders notifier `watch`es `activeBabyProvider`, the history reads
`.value`, the home header re-renders on switch (the `home_screen.dart:316` comment
documents precisely why it is a `watch` and not a `read`). Nothing to invalidate manually —
the global invalidation after database reset (`menu_screen.dart:350-357`) already covers the providers
concerned.

### Do not
- Do not move profile **management** (edit name/birth, delete) into the top sheet.
  The top is a **switcher**; management stays in Menu → « Profil bébés ». Two entry points for
  deletion, that is how an accidental « supprimer ce profil » (delete this profile) gets made.
- Do not write under the carry-over `''` during a transient switch: the same trap that
  `markDone`/`snooze` document in `reminder_notifier.dart` — resolution via
  `activeBabyProvider.future`, never `.value` on a transient read (the `''` rows were read
  for **all** babies with the v10 share).
- Do not show the baby's name **and** a family icon: one or the other. Two context
  carriers on the same bar, it is a double voice.

---

## B10 — Code comments are in French: ~1 750 lines to anglicise

**Status:** closed 2026-11-01 by the language sweep (`docs/AUDIT-2026-11-01-language.md`) — ships
   with v1.3.0; archive to BACKLOG-RESOLVED.md on ship ·
**Cost:** large, mechanical (~5–8 h) · **Risk:** low if the discipline is kept
**Counted:** 2026-10-06 — 945 lines of comments in `lib/` (56 files), 800 in `test/` (71 files),
   count on comment lines containing accented characters, generated files excluded.
**Recount 2026-11-01 — `lib/` is done.** 2 accented comment lines remain and both are legitimate:
   `lib/shared/domain/entities/tracking_event.dart:116` quotes the DB value `pâteux`, and
   `lib/shared/widgets/option_chip_row.dart:21` contains a `×`. What is left is the test tree:
   **17 lines in 5 files** under `test/`, **4 lines in 2 files** under `integration_test/`. The
   ~5–8 h estimate is stale; the CI guard proposed in step 4 is now cheaper than the sweep.
**Closed 2026-11-01 — comment prose is 0.** The residual 17 were mostly fixtures and quotes
   (Aimée/Béa names, FR UI strings inside English comments — legitimate); the last French prose,
   the comment block in `test/core/l10n/date_localization_test.dart`, is translated. Two escapes
   of the machine pass were also found and rewritten: the mangled `pickers_gate_rc2.dart` header
   (« toute la plage » had been rendered as "The entire beach") and two leftover `## Lancement`
   headings — audit §2.3. The surface this ticket never covered, the test **descriptions**
   (378 in 50 files), is now **B19**; the step-4 guard is **B20**. Original owner request,
   2026-10-06: « tous les commentaires de code en anglais ».

### The fact
The code carries `//` and `///` comments in French through `lib/` and `test/` (user-facing
strings are, for their part, intentionally trilingual — `lib/l10n/*.arb` — but the **comments**
are monolingual by repo convention: English). French comments make the code harder to
search for a second reader and for the next agent: « trouver l'invariant » (finding the
invariant) requires French
words, and agent search (RAG included) is calibrated on English.

### To do
1. Translate `lib/` (excluding generated), then `test/`, file by file. Purely mechanical task —
   **ideal for a fan-out** of `box-coder`/`fast-coder` (no design decision), but the diff review
   stays human: some comments carry invariants (D1/D2/D3, the `''` carry-over, B1's
    backfill rule, B5's « do not » — archived in `BACKLOG-RESOLVED.md` ) that must survive **as
    reasoning**, not as summary.
   A translation that erases a « why » is a failure, not a simplification.
2. Generated files (`*.freezed.dart`, drift's `.g.dart`) **copy** the source's doc comments —
   never edit them by hand; translate the source, re-run `make codegen`, they follow.
3. After the pass: `make lint` + `make test` (the tests must remain unchanged in behaviour —
   only the language of the comments moves).
4. Optional, to decide at the review: a CI guard (grep of accented comment lines
   `é è ê à â ç ù û ô î ï` in `lib/**/*.dart` and `test/**/*.dart`) to prevent the regression —
   to wire into the existing pipeline (`make ci`).

### Do not
- Do not translate the **user-facing strings**: `lib/l10n/*.arb` and the generated `app_localizations_*.dart`
  stay untouched. That is the product, not code.
- Do not **remove** comments to « simplifier »: the AGENTS.md rule — no removal
  without justification and functional replacement. A lost « why » (B1's backfill trap
  is the example) is a loss of data of another type.
- Do not do this pass **in the same PR** as B6–B9: the diff would muddy the functional changes and
  the invariants review. A separate sweep PR, and preferably **before** any other work — everything
  we touch afterwards will be written in English and the debt will stop growing.
- Do not « translate » by summarising: a six-line comment must stay six lines. The translation
that
  loses a nuance of carry-over or invariant is worse than the original French.

---

## B11 — The language-change notification shows in the old language

**Status:** open → **fixed 2026-11-03 on `release/v1.3.1`** (exactly the fix section below,
plus a `runAsync` wrap the tap needed for the fake-async test zone; the three-direction tests
are in `menu_screen_test.dart`) · **Cost:** paid (owner request, 2026-10-06:
« la notification de changement de langue doit être dans la langue cible »)
**Found:** verification of 2026-10-06 in `menu_screen.dart:217-218`.
**Files:** `lib/features/menu/presentation/screens/menu_screen.dart:211-220` (the tap of the language
   tile), `lib/l10n/app_localizations.dart:1711` (`lookupAppLocalizations(Locale)` — the fix
    mechanism, already public), the `languageChanged` keys in the three arbs (fr:
    « Langue changée » , en:
   « Language changed », es: « Idioma cambiado »).

### The fact
```dart
onTap: () async {
  await ref.read(localeProvider.notifier).setLocale(code);
  if (context.mounted) _showSnackBar(context, context.l.languageChanged);
},
```
After the switch, the widget tree is **still** built in the old locale — the
rebuild in the new one happens on the next frame, after the snackbar has read the string. A
parent who goes fr → en sees **« Langue changée »**: the confirmation arrives in the language
they just
left. The one string whose job is to say « you are now in English » is itself
still in French.

### The fix
Resolve the string in the **target locale**, not the current one — `lookupAppLocalizations` is public
and synchronous:
```dart
onTap: () async {
  await ref.read(localeProvider.notifier).setLocale(code);
  if (!context.mounted) return;
  final target = lookupAppLocalizations(Locale(code));
  _showSnackBar(context, target.languageChanged);
},
```
`Locale(code)` is always supported (the three codes of the screen are `fr`/`en`/`es`; `lookupAppLocalizations`
covers all of them, a language added tomorrow adds itself to `supportedLoces` and to the switch — the fix follows
with no extra code).

### Tests
- fr → en: snackbar « Language changed » ; fr → es: « Idioma cambiado » ; en → fr:
« Langue changée » .
  The three directions, not only that of the reporter.
- Existing widget test of the menu to extend: override `localeProvider`, tap the tile, pump, wait for the
  **target's** string (not the old one's). The assertion on the old string is the bug — never
  re-write it.

### Do not
- Do not « fix » by **deferring** the snackbar until the rebuild (`addPostFrameCallback` then
  reading `context.l`): that couples the message to the timing of a frame and shows the wrong string if the
  rebuild is delayed. Reading the target locale directly is the only deterministic fix.
- Do not remove the notification: it is the only confirmation of the change (the whole screen, for its part,
  updates on the next frame and the parent does not notice it) — fix it, don't kill it.

---

## B12 — Due reminders are at the bottom of the home: they should be at the top

**Status:** closed by owner decision, 2026-11-03 — **will not do**: the list stays below the
grid (« it's nice as it is »); the track-button pills that motivated moving it up are removed
instead — see **B23**. The « Do not » clause below (the pills stay, « a feature removal without
request ») is superseded by that owner request. Body kept as the decision record ·
(owner request, 2026-10-06: « les rappels devraient être en haut de l'écran d'accueil ») ·
**Cost:** trivial — a reordering of the `Column`
**Found:** verification of 2026-10-06 — the due reminders list is the **third** child of the
   home `Column`, under the 2×2 tracking grid **and** under the row of growth buttons.
**Files:** `lib/features/home/presentation/screens/home_screen.dart:344-396` (the `Column`:
   `GridView.count` → `MeasurementButtonRow` → `HomeRemindersSection`),
   `lib/features/reminders/presentation/widgets/home_reminders_section.dart:19` (the doc comment says
   explicitly « sous les boutons de soin »).

### The fact
On the home, the current order is: (1) the 2×2 grid of tracking buttons
(`miam`/`santé`/`caca`/`dodo`), (2) the three measurement buttons
(weight/height/temperature), (3) the due reminders list of the active baby
(`HomeRemindersSection`). The reminders — the action of the day, « Vit. K à faire », « Yeux à nettoyer » — are therefore the **last** block of the screen: on a small phone, with two or
three due reminders, one has to scroll to see them. And yet it is the most urgent
information: a parent who opens the app in the morning first looks for « qu'est-ce qu'il reste à faire ? »
(what is left to do?), not « comment est-ce que j'enregistre ? » (how do I log?). The « +N » counter on the buttons' pills (`track_button.dart`) points to this list at
the bottom while the finger is at the top — the eye does a useless round trip.

### To do
1. In the `Column` of `home_screen.dart`, move `HomeRemindersSection` to the **first**
   child: due reminders → 2×2 grid → measurement buttons. It is a cut/paste of two widgets, no
   change to data, to provider, nor to behaviour tests.
2. Update the doc comment of `home_reminders_section.dart` (« sous les boutons de soin » →
   « au-dessus de la grille ») and the inline comment of `home_screen.dart:393`
   (« remplace la lecture du `+N` des pastilles, sans toucher à la grille ») — both are wrong after the
   reordering. (In English if B10 went first; otherwise in French, B10 will translate them.)
3. Empty state: `HomeRemindersSection` today renders the centred row
   « Rien à faire pour l'instant. » (`reminderListEmpty`) when no reminder is due. At the top of the screen, this row
   would take the first place **most of the time** (it is the normal state of a calm day).
   Decision at the plan: **hide the section when empty** (recommended — the silence is
   the information: nothing to do, we move to the buttons) or keep the discreet row. If hidden,
   the list appears/disappears through the day: verify that the layout jump does
   not disturb (the `SingleChildScrollView` absorbs it, but confirm on `Small_Phone`).

### Why it is trivial but not free
- The reordering is safe for tests: `home_screen_test.dart` and
  `home_baby_name_test.dart` assert the **presence** of the widgets (`findsOneWidget`,
  `findsNWidgets`), not their order — they pass unchanged. `home_reminders_section_test.dart`
  tests the widget alone, not its position.
- AGENTS.md is clear: unit tests do not render a layout on a 4.7-inch screen.
  The emulator pass (release gate) is **mandatory**: screenshots on `Small_Phone` + a
  normal device, with and without due reminders, **and** with the name in the app bar (B9) to verify
  that the top of the screen does not go crazy when the two tickets land.
- No migration, no export change, no provider: `reminderNotifierProvider`
  is watched by the widget whatever its position in the `Column`.

### Do not
- Do not touch the « +N » **pills** of the `TrackButton`s: they stay, they are the per-
  type indicator on the button; the top list is the detailed view. Removing them on the pretext that the list is
  now visible would be a feature removal without request — and B4 documents that
  these pills have a contrast problem to fix, not a redundancy.
- Do not reorder the **grid** itself (`miam`/`santé`/`caca`/`dodo`) nor the measurement buttons in this
  ticket: the request is « les rappels en haut », not « refaire l'accueil ». An extra
  reordering in the same diff is scope creep that complicates the review and the emulator
  pass.
- Do not hide the empty section **and** move the list to the top in the same PR without the
  `Small_Phone` capture: the layout jump on the first reminder resolved of the day (the list disappears, the
  grid comes back up) is exactly the kind of thing invisible in unit tests and annoying in
  real use — to validate by eye, not to guess.

---

## B13 — Sleep: the same minute is written in `quantity` AND in `duration`

**Status:** **shipped in v1.4.0** (M6, option A; re-verified on `develop` 2026-11-29) — `SleepEvent` no longer has a
`quantity` field at all, so no write path can refill the column: the home track path passes
`duration` only, the insert leaves the column absent, the **edit clears it** (`Value(null)`) so a
touched row stops holding the same minutes twice, and the edit dialog's duration picker writes
`duration` alone (it used to set both). **Zero migration**, as planned: legacy rows keep their
mirror, unread, and are read through `duration`; nothing was converted ("nommer, pas déduire").
Pinned by `tracking_repository_impl_test.dart` (« a nap writes its minutes once, in duration »).
Original: open, **post-v1.2.1** (the *display* part is already paid for in rc.2; the *model* part
was deferred) · **Cost:** small (write path + entity + tests); **zero migration**
if we do not clean up the existing rows
**Found:** 2026-10-13, at the rc.2 emulator pass — the owner saw « Quantité: 45 min » and
« Durée: 0 min » side by side on a nap.
**Files:** `lib/features/home/presentation/screens/home_screen.dart:204-208` (the `dodo` track
passes `duration: selection.minutes` **and** `quantity: selection.minutes`),
`lib/features/home/presentation/providers/track_notifier.dart:70-76` (`TrackingEvent.sleep`),
`lib/shared/domain/entities/tracking_event.dart:33` (`SleepEvent`: `duration` required + `quantity`
optional), `lib/data/local/app_db.dart` (columns `duration` and `quantity`, both `REAL NULL`),
`lib/features/history/presentation/widgets/history_tile.dart`.

### The fact
For a nap, the app logs **the same number of minutes in two columns**: `duration`
(the natural field of sleep, present since the beginning) and `quantity` (the generic field of
quantity, which v1.2.1 started filling for sleep so that
« la frise rende depuis la donnée comme toute autre ligne » — B1). The two columns exist for other reasons:
`quantity` serves the feed volume (ml/g), `duration` serves sleep. But for `dodo`, both
contain the same value.

The history tile was rendering **both**: `Quantité: 45 min` (from `quantity` + `unit`) and
`Durée: 45 min` (from `duration`). The same number, two labels. The owner first saw
`45` and `0` because the migration test database had `quantity=45` and `duration` absent (→ 0) —
but even with both at 45, the tile repeated the value.

### What rc.2 paid for (display only, not the model)
`history_tile.dart` no longer renders the `Quantité` row for a `SleepEvent`: a nap shows
**`Durée: X min`** only, the natural label of a dodo. The visible defect is fixed and tested
(`history_tile_test.dart`, « Sommeil : une seule ligne de valeur » group). The data model,
for its part, still writes both columns.

### The future fix — choose **one** canonical column for sleep
Goal: a nap carries its value **once**, in the field that makes sense.

- **Option A (recommended): sleep keeps `duration`, we stop writing `quantity`.**
  `home_screen.dart` passes `quantity: null` for `dodo`. `duration` is the semantic field of
  sleep; `quantity` stays the property of feeds (ml/g). **No migration**: new
  rows have `quantity=NULL`, old rows keep their two columns (identical, harmless)
  and are read via `duration`. Verify before touching: that no **read** path depends
  on `sleep.quantity` (the export already exports it, nullable; aggregates — B1 says nothing sums,
  to confirm for sleep duration).
- **Option B: sleep keeps `quantity` + `unit`, we stop writing `duration`.**
  Heavier: re-label the tile's label (today « Durée ») or accept « Quantité »
  for a dodo, and `duration` stays in the columns for existing rows. Less semantic.

### Why it is not in rc.2
rc.2 is the cursors removal + the date on two rows; adding the model point would add
nothing to the product (the visible defect is already fixed) but would open a **model decision** (entity
+ write path + possible cleanup of existing rows + export) at the worst time — the week
of a ship, on a base whose v11→v12 migration was just validated. It is a model debt,
not a display bug: it waits for a separate change, with its own review.

### Do not
- Do not **remove the column** `quantity` or `duration` from the schema: `quantity` is carried by the
  feeds (ml/g), `duration` has existed since v1. A column removal is an
  irreversible migration with no gain (B7 says the same thing for `measurements`).
- Do not **convert** a value: the two columns are equal, there is nothing to arithmeticise —
  the same rule as B1's backfill (« nommer, pas déduire »).
- Do not make this change **silently** in a sweep PR: it is a data
  semantics decision, it deserves its own ticket (this one) and its own review, even if the diff
  is small.

---

## B14 — "Custom reminders should make notifications"

**Status:** ~~open~~ **closed by the owner, 2026-10-30** — mechanism shipped in `1.3.0+12`;
the owner is running the real-device verification the same evening. Body kept as the decision
record: the per-custom-time design below stays an unbuilt idea, written down so it is not
re-derived. If the device pass shows silence (OEM banner settings are a real suspect), reopen
with the device model — the simulator/emulator gate evidence stands either way · **Cost:**
nil as shipped; medium (schema + export bump) if per-reminder times are ever wanted
**Found:** owner request 2026-10-30; state verified in `develop` (1.3.0+12) the same evening.
**Files:** `lib/features/reminders/domain/services/reminder_scheduler.dart:241-257`
(`_itemsForScope` — presets then customs), `:113-121` (enabled filter — a custom with no
`reminder_settings` row is scheduled),
`lib/features/reminders/presentation/providers/reminder_sync_notifier.dart:130-160`
(`_careLabel` — a custom's free-text label passes through untranslated),
`lib/features/reminders/presentation/providers/custom_reminders_notifier.dart:82` (create/edit →
`syncNow()` hook).

### The fact
**In `develop` (v1.3.0+12, merged via PR #50, not yet released), custom reminders *do* make
system notifications.** `_itemsForScope` appends every custom of the scope after the four presets;
the enabled filter skips only an explicit `false` row, so a freshly created custom is scheduled by
the very next `syncNow()`; the notification body carries the parent's label verbatim. Device-proof:
the M8 gate shows exactly the two seeded customs firing — « Nora : c'est l'heure de Bain. »,
« Léa : c'est l'heure de Portage. » (`docs/release-evidence/v1.3.0/iphone_17/`, app terminated,
10 delivered). **On the released build (v1.2.1) there are no system notifications at all** — that
release predates item 12 entirely. If the request comes from a phone running v1.2.1, shipping
v1.3.0 closes it.

### The gap that genuinely remains (the likely intent — confirm with the owner)
Every notification — presets *and* customs — fires at the **one global time**
(`notification_time_of_day`). A custom like « crème nombril, toutes les 8 h » rings at 09:00
whatever the routine says; and a custom created after that hour is silent until tomorrow's tick
(correct per D3, but it *feels* broken at the moment of creation). If the request means **a
notification time of its own per custom reminder**, it is a model change, not a schedule tweak:
- `custom_reminders` gains a nullable time column (schema v14) — `null` = inherit the global hour;
- export format **v5** + importer acceptance in the same change (AGENTS.md: the two features move
  together), `parseNotificationTime` as the single validator (the importer already reuses it);
- the plan key must fold the per-item time (content-aware diff, `_PlanEntry`) or an edited time
  leaves a stale schedule behind;
- form sheet: an optional time row on the custom-reminder form, fr/en/es l10n.

### To do
1. After v1.3.0 ships: verify on the owner's real device (real OEM banners differ from the
   simulator's — this behaviour has *device* evidence only from the gate's emulator/simulator).
2. Ask the owner whether « make notifications » meant *at all* (closed by shipping) or *their own
   time* (the model change above — then it is a planned milestone, not a patch).

### Do not
- Do not add a per-custom time column before the owner confirms that is the intent — one migration
  per guessed requirement is how schema debt compounds (B1's record).
- Do not deliver anything via network transport (FCM/APNs-remote) to « make notifications
  reliable »: local scheduling only, charter non-negotiable.
- Do not treat « no notification the hour it was created » as a bug to fix by firing at creation
  time: D3 catch-up already decides when a just-created reminder is genuinely due; double-firing
  at creation + at the tick is the nag the plan's diff model exists to prevent.

---

## B17 — Creation must be felt under the finger: a haptic contract

**Status:** **partially implemented on `release/v1.4.0` (M6)** — the helper now fires
`HapticFeedback.selectionClick()` (was `lightImpact`) so there is **one magnitude for every
creation**, and the silent path is filled: custom-reminder create/edit ends in `showFeedback`
with new keys `reminderCustomAdded` / `reminderCustomUpdated` (fr/en/es), which gives the snackbar
the ticket argued for and the haptic by construction. Pinned by the settings-screen creation test,
which asserts the platform was asked for `HapticFeedbackType.selectionClick`. **Deferred, on
purpose:** Done/Snooze haptics (ticket item 2 says measure on device first — emulators do not
vibrate, so no test can decide it) and `TrackButton` press-feedback (ticket's own "Do not": it
changes the feel of every home tap and needs its own sign-off). **Owed: item 4**, a named handset
in the PR record.
**Re-checked 2026-11-29 — the remainder is exactly those two deferrals, not unknown gaps:** the only
`HapticFeedback` call in `lib/` is `showFeedback`'s `selectionClick`
(`lib/core/widgets/show_feedback.dart:23`); reminder Done/Snooze (`reminder_notifier.dart:156,176`,
wired from `reminder_row.dart:118,124`) and `TrackButton.onTapDown` (`track_button.dart:81`, visual
scale only) still ask for none. Note for whoever picks this up: there are **no OS notification action
buttons** anywhere — Done/Snooze exist on screen, so "haptics on the notification action" has no code
to attach to yet.
Original: open (owner request, 2026-10-30: « Haptic feedback on creation ») · **Cost:** small —
one helper already exists; the gap is coverage and one magnitude decision · **Risk:** low, additive
**Found:** owner request 2026-10-30; coverage verified in `develop` the same evening.
**Files:** `lib/core/widgets/show_feedback.dart:14` (the **only** `HapticFeedback` call in `lib/`
— `lightImpact()` fired when the success snackbar appears; `:25` documents the standing decision
*no haptics for errors*), `lib/features/home/presentation/screens/home_screen.dart:213-306` (the
four event-creation paths all end in `showFeedback` → haptic ✓),
`lib/features/growth/presentation/widgets/measurement_button.dart:155` (measurement save pops a
value → `showFeedback` ✓), `lib/features/menu/presentation/widgets/baby_profile_section.dart:296`
(baby added ✓), `lib/features/reminders/presentation/` (**zero** `showFeedback`/`HapticFeedback`
mentions — verified: custom-reminder creation and the reminder pill's Done/Snooze are
visually-only), `lib/features/home/presentation/widgets/track_button.dart` (0 — no press-time
tactile at all).

### The fact
Haptics exist exactly once in the app: `lightImpact()` as a side effect of the success snackbar.
Coverage is therefore *incidental, not a contract*: events, measurements and babies land with a
snackbar and so inherit a haptic; **custom-reminder creation** — and reminder Done/Snooze taps —
complete silently to the finger. And the 2×2 tracking grid gives no touch confirmation either
(Flutter buttons do not vibrate by themselves). What the parent asked for — creation felt as it
happens — is half-true by accident.

Two distinct moments are conflated in the request, and the ticket separates them:
- **confirm-on-insert** (the ticket's core): one tactile tick when the record actually lands;
- **press feedback** (explicit option, plan decision): a touch tick when the track button goes
down, before any insert — Material's button-haptic pattern; it changes the feel of every tap on
the home screen and must not be folded in silently.

### To do
1. Write the contract down: *every successful insert of a record gives exactly one haptic at
   commit* — events ✓, measurements ✓, baby ✓ exist; **custom-reminder creation: fill the gap**
   (form sheet success path → the existing `showFeedback` or a bare `HapticFeedback` call —
   decision at the plan: a snackbar there is arguably wanted anyway, « « Crème » ajouté » ).
2. Reminder pill **Done/Snooze**: decide deliberately — they are controls tapped several times a
   day; a subtle tick on Done (a completion is a creation, `reminder_completions`) is defensible,
   Snooze maybe nothing. Measure on device before shipping either.
3. Magnitude: `lightImpact` on a 3 a.m. one-handed hold may be imperceptible; try
   `mediumImpact` for creation confirmations — one line in the helper, felt everywhere, so it is
   a decision not a tweak.
4. **Real-device verification only**: emulators and simulators do not vibrate — no screenshot
   proves a haptic. The PR record must name the device felt, per the AGENTS.md gate rule.

### Do not
- Do not add haptics for **errors** — the decision is written in `show_feedback.dart:25` and
  survives this ticket.
- Do not add the `VIBRATE` permission: Flutter's `HapticFeedback` needs none, none is in the
  manifest today, and minimal-permissions is charter, not taste.
- Do not haptic every wheel tick, keystroke or sheet drag — creation means the insert; per-frame
  feedback is battery noise on the smallest devices.
- Do not bundle press-feedback (§option) with confirm-on-insert in one unannounced diff — it
  changes the feel of every home tap and deserves its own sign-off.

---

## B15 — Validation of a reminder or notification should create the action

**Status:** **shipped in v1.4.0** (M5; re-verified on `develop` 2026-11-29: `notification_payload.dart`,
`providers/notification_tap_handler.dart:63`, consumed at `home_screen.dart:132`) — payload = `babyId` + stable `item.id`
(`ReminderNotificationPayload`, never the plan index), carried on every scheduled entry and on the
catch-up nudge; D-R9 shipped as deep-link-not-auto-create (detached → `markDone` scoped to the
payload's baby; treatment-linked → `HealthSubtypeDialog` with `initialSubtype`, parent confirms).
**A cross-baby tap selects that baby** (owner decision 2026-11-17) before settling or asking for the
care sheet — « tap ⇒ Home » means « tap ⇒ that baby's Home »; the profileless `''` scope stays
Home-only because there is no profile to select. Device pass **done 2026-11-18** (M9 final leg, a
second baby on the device: a tap carrying the other baby's payload selects that baby).
Original: open (owner request, 2026-10-30: « Create action from reminder or notification
validation ») · **Cost:** medium (payload + response handler + one decision about D2) · **Risk:**
low, additive — nothing existing changes semantics
**Found:** owner request 2026-10-30; verified same evening — **today the tap is inert**.
**Files:** `lib/features/reminders/domain/services/reminder_scheduler.dart` (submits title/body,
no payload), `lib/features/reminders/data/services/flutter_local_notification_service.dart`,
`lib/features/reminders/presentation/providers/reminder_notifier.dart:153-166` (`markDone`),
`lib/main.dart` (no response handler anywhere — verified: zero hits for
`onDidReceiveNotificationResponse`/`getNotificationAppLaunchDetails` in `lib/`).

### The fact
A 3 a.m. parent who taps « Vitamine D — c'est l'heure » from the banner gets: the app, open,
home screen, nothing recorded. Two deliberate v1.3.0 choices add up to that dead end:
1. Scheduled notifications carry **no payload** (the scheduler was scoped to title/body — the
   identity of the firing item is not delivered), and **no response handler exists anywhere**
   (nothing to receive a tap even if the payload were there).
2. `markDone` on a treatment-linked item creates **no record** (D2: only the real health event
   settles it, by design — the pill button just re-evaluates). Only detached customs get a
   `reminder_completions` row.
So « validate from the notification » has no path at all: tap cannot confirm what tap cannot
identify, and confirming a preset is defined as *not* creating anything.

### To do
1. **Payload at schedule time**: `babyId` + the stable `item.id` (`vitamine_d`, `custom_7` —
   never the plan-index/OS id, which is a derived cache and reshuffles with the plan, D2/D5).
   Both values are already plaintext elsewhere (the body carries the name); the payload stays
   local — notifications never leave the device.
2. **Response handler** in the service + `main.dart`: foreground
   (`onDidReceiveNotificationResponse`) and Android background
   (`onDidReceiveNotificationResponse` + background handler; iOS category actions) — verify the
   cold-start semantics of `flutter_local_notifications` 22.x per platform before choosing what
   a tap-on-killed-app does; do not assume it fires.
3. **The action it creates — one decision, then the same path everywhere:**
   - detached/manual custom → `markDone` (`reminder_completions` row) — the semantics already exist;
   - treatment-linked item → open the app **on the matching health sub-type sheet, pre-filled**
     (parent taps the confirm that is already the product's one honest way to record the care) —
     or create the health event directly. Recommendation at the plan: **deep-link, not
     auto-create** — an auto-created event would make the app author health records the parent
     never entered through the care flow, and a mistap on a banner becomes a record in the
     paediatrician's export.
4. Either way, after validation: the current notification is settled until the next due (D3
   dismissal/completion discipline) — no re-fire tonight.
5. Scope discipline unchanged: `await ref.read(activeBabyProvider.future)`, never a transient
   `.value` (the `''` carry-over trap).

### Do not
- Do not treat a bare notification **tap** as completion of a treatment reminder — tap is
  attention, validation is a press on an explicit « Done » / the health sheet's confirm.
- Do not put the plan index or OS notification id in the payload; identity = `babyId` + `item.id`.
- No new permission, no network, no remote push — same charter as B14.
- Do not touch `sync()`'s diff model: the payload rides the existing submission path.

---

## B16 — No note when creating a feeding

**Status:** **shipped in v1.4.0** (M6; re-verified on `develop` 2026-11-29) — one optional `TextField` at the bottom of
`feeding_tracking_dialog.dart` (`ValueKey('feeding-note-field')`), carried out in the sheet's
result map and passed to `track(notes:)`. Empty and whitespace-only both leave the result key
**`null`**, so the row stores an absence and not an empty string. **No new l10n key**: the label
and hint reuse `editNotesLabel` / `editNotesHint`, so the concept is worded identically here and
in Historique. Export/import untouched — `notes` was already in the contract, no version bump, as
planned. **Item 2 paid 2026-11-18 in the v1.4.0 M9 device pass**: the note field was captured on
`Small_Phone` with the keyboard up (the sheet is taller than an 800×600 viewport, so the confirm
button scrolls — precisely the thing unit tests cannot see; the M9 record lists it as the "B16 note
with the keyboard up" frame).
Original: open (owner request, 2026-10-30: « Write note on food creation ») · **Cost:** small —
one optional field in one dialog; the storage, encryption and export paths already exist
**Found:** owner request 2026-10-30; verified same evening.
**Files:** `lib/features/home/presentation/widgets/feeding_tracking_dialog.dart` (zero note
mentions), `lib/features/home/presentation/providers/track_notifier.dart:34` (`track()` already
accepts `notes`), `lib/features/home/data/repositories/tracking_repository_impl.dart:66` (encrypts
`notes` before insert), `lib/data/local/app_db.dart:24` (`notes TEXT NULL`, encrypted at rest),
`lib/features/history/presentation/widgets/edit_event_dialog.dart` (today's only feeding-note
editor), `lib/features/home/presentation/screens/home_screen.dart:167-263` (the four `track()`
call sites — none passes `notes`).

### The fact
The note **already exists end to end** — column, encryption at insert, decryption through
`tracking_event_mapper` on export, rendering on the history tile — except at the one moment it is
worth anything: **creation**. None of the four creation dialogs exposes it (verified: 0 note
mentions in the feeding, health, waste and duration dialogs), so the parent who wants « refused
the left breast, fussy » must remember, later, to find the row in Historique and open the edit
dialog. At 3 a.m. the note is lost, and the app's whole note feature is reachable only from the
history screen. The request names food specifically; the same gap exists for the other three
types — **this ticket is feeding only** (the owner asked for feeding).

### To do
1. One optional field in `feeding_tracking_dialog.dart` — collapsed or single-line, disabled
   parent-side default is fine (empty field must insert `NULL`, not `''`); pass it through
   `track(notes: …)`; encryption is the repository's job (already is) — never encrypt in the UI.
2. `Small_Phone` release-gate screenshots, both themes: keyboard inside a dialog is exactly the
   layout overflow unit tests cannot see (AGENTS.md gate rule 2).
3. l10n: one placeholder key in the three arbs (fr « Note (facultatif) » style, term-aligned with
   the edit dialog's existing note label — reuse it if one exists).
4. Tests: empty note → `NULL` row; note round-trips through `track()` → history tile renders it;
   feeding note survives export/import (the `notes` column is already in the format-4 contract —
   **no version bump**).

### Do not
- Do not bump the export format: `notes` is already exported (decrypted, via the mapper) for every
  event type; creation-time input changes the entry point, not the contract.
- Do not silently widen the ticket to sleep/waste/health in the same PR without the owner asking;
  if they do want all four, it is the same diff four times and a bigger emulator pass.
- Do not render the feeding note anywhere it was not rendered before (history tile only) — the
  privacy surface of the note does not grow.

---

## B18 — The baby's age is hardcoded English, and the month arithmetic is wrong

**Status:** open → **fixed 2026-11-03 on `release/v1.3.1`** per the verified mapping below —
anniversary arithmetic via a clamped `_addMonths`, the three prepared keys wired, no new ARB
strings; regressions in `baby_profile_section_test.dart` (5 jours / 2 mois / 1 ans / the
31-January anniversary boundary). The store-artefact consequence (12 files with « 3 months
old » in every locale) is paid by the **B24 recapture**: the 1.3.1 ASC/Play frames are
recaptured with the fixed line, and v1.3.0's stored sets are superseded, not patched
· **Severity:** visible-in-French defect (not cosmetic: it is the one line in the Menu that
switches language with the rest of the screen and doesn't)
· **Cost:** paid — ~25 lines, no migration, no export bump, no new ARB keys
**Found:** 2026-11-01, on the Small_Phone device pass (`v1.2.1+11 → v1.3.0+12`), French UI

### The defect, seen on hardware

Menu → the baby card subtitle reads **« Nora — 0 days old »** with the whole rest of the screen in
French. Not a guess: `uiautomator` reports the same in `content-desc`
(`docs/release-evidence/v1.3.0/small_phone/00-note.txt` §5, screenshot 22).

**It is also in the store artefacts.** The seeded fixture baby reads « Léa — **3 months old** » in
the menu screenshot of *every* listing locale — English in Spanish, at all four App Store sizes and
in Play. That is 12 uploadable files carrying an untranslated string (verified pixel-level in
`store/v1.3.0/screenshots/asc/es/1284x2778/es-menu.png`, 2026-11-01), which is why this ticket is a
v1.3.1 candidate rather than polish.

### Why it happens

`lib/features/menu/presentation/widgets/baby_profile_section.dart:491-504` (`_formatBirthdate`,
called from `:106`) builds the string from literals:

```dart
return '$days ${days == 1 ? 'day' : 'days'} old';     // :498
return '$months ${months == 1 ? 'month' : 'months'} old';
return '$age ${age == 1 ? 'year' : 'years'} old';
```

Meanwhile `daysOld` / `monthsOld` / `yearsOld` are defined in **all three** ARBs
(`app_en.arb:439/441/443`, `app_fr.arb` and `app_es.arb` at the same lines: « jours », « mois »,
« ans » / « días », « meses », « años ») and are referenced by **nothing** in `lib/` — only by the
generated delegates. The strings were prepared for this line in an earlier release and never wired.

### The second defect in the same six lines

Months are `now.month - birthDate.month` and years `now.year - birthDate.year`, both ignoring the
day of month: a baby born 31 January reads as **2 months old on 1 March**, and a baby born
1 December reads as 1 year old on 30 November. Age for a newborn app must be anniversary-based.

### How to fix it (verified mapping, don't re-derive)

The ARB values are asymmetric **on purpose** and the interpolation still works in all three
locales, because `en` carries the whole phrase while `fr`/`es` carry the unit noun:
`'$n ${locale.daysOld}'` → "5 days old" / « 5 jours » / "5 días". So: anniversary arithmetic
(month/year rolled back when `now.day < birth.day` or the month hasn't completed), then
`'$n ${locale.daysOld|monthsOld|yearsOld}'`.

### Do not
- Do not add new ARB keys — these three exist and are unused.
- Do not touch `measurements`/`tracking_events` display code: this is the Menu baby card only
  (`_formatBirthdate` has exactly one caller, `:106`).
- Numbering note: **B18 is simply the next free number.** B14-B17 landed with PR #52 (merged
  2026-10-30) while this branch was in flight; the first draft of this ticket, written before that
  merge, claimed B14 was unopened and B15-B17 were roadmap placeholders. It was wrong, and the
  conflict resolved into the upstream numbering.

---

## B19 — Test descriptions are in French: 378 `test()`/`group()` names to anglicise

**Status:** open (found 2026-11-01 by `docs/AUDIT-2026-11-01-language.md`, the surface B10 never
covered) · **Cost:** 2–4 h, mechanical, fan-out eligible · **Risk:** low if the diff discipline holds
**Counted:** 2026-11-01 — 378 first-argument strings of `test(`/`testWidgets(`/`group(` carrying
accented French, in 50 files (worst: `history_tile_test.dart` 23, `encryption_service_test.dart`
20, `edit_event_dialog_test.dart` 19). Reproduce with the scanner snippet in the audit appendix.
**Re-counted 2026-11-29** with a deliberately wider net (an accent **or** one of
`est|dans|avec|quand|ne|plus|sans`): **506 of 2 180** descriptions (23 %), in 52 of 157 files — per
kind `test` 269/1 145, `testWidgets` 182/642, `group` 55/393; heaviest directories
`test/shared/domain/entities` 56, `test/features/history/presentation/widgets` 52,
`test/features/home/presentation/widgets` 43, `test/presentation/providers` 39,
`test/core/services` 24. The two figures measure different nets (the newer one catches unaccented
French), so the job is between 378 and 506 renames — a fan-out brief should carry both counts and the
scanner, never a single number.

### The fact
B10 translated comment prose; the test **names** were never in scope, so they still print French
in `flutter test` output — exactly the surface B10's rationale cites for anglicisation (agent
search, RAG, a second reader). The names are the only French an English-only CI viewer sees.

### To do
1. Translate the first-argument string only. A name keeps its whole claim — no summarising
   (B10 rule). `flutter test` green before and after; the diff contains no expectation line.
2. Fan-out eligible — packs per directory (`box-coder`/`fast-coder`), diff review stays human.
3. A name quoting an on-screen French string keeps the quote French inside an English name —
   `'filterSante → "Santé"'` is already the correct form.

### Do not
- Do not touch fixture values (`miam`, `pâteux`, `Bébé Test`, baby names) or expected strings —
  they are what the app renders, not prose.
- Do not fold this into a functional PR (the rule that kept B10 reviewable).

---

## B20 — CI language guard: accent + word-list check on comment lines (B10 step 4)

**Status:** open (extracted when B10 closed, 2026-11-01) · **Cost:** ~1 h · **Risk:** low
**Precedent:** rollout like format-check (dfcf9b8) — advisory locally, hard in CI.
**Re-checked 2026-11-29 — still absent from CI, and the scanner already exists:** `ci.yml` runs 4 jobs
(`security-audit`, `lint-test`, `build-android/ios`, `integration-tests`) with no step touching comment
lines, while `scripts/fr_comments.py` (B10's tool, `ACCENTS = set("àâäéèêëîïôöùûüçœæ…")`) sits in the
tree referenced only from docs — no Makefile target, no CI step. This ticket is one wiring commit, not
a script.

### To do
1. Script + Makefile target + `ci.yml` step: comment lines (`//`, `///`, `#`) containing accented
   French in `lib/ test/ integration_test/ scripts/`, generated files (`*.g.dart`,
   `*.freezed.dart`, `lib/l10n/`) excluded.
2. The check must also carry a **small accent-free French word list** (`sieste`, `plage`,
   `lungueur`-class misses): the rc.2 gate header proved a pass can leave accent-free French
   *and* mangled English (audit §2.3) — accents alone are necessary, not sufficient.
3. Explicit allowlist with one reason per line: `lib/shared/domain/entities/tracking_event.dart:116`
   (quotes the DB value `pâteux`), `lib/shared/widgets/option_chip_row.dart:21` (a `×`), FR UI
   quotes in gate comments (`entry_sheet_gate_rc4.dart`).
4. Wire into the `make gate` mirror so local and CI cannot drift (AUDIT-2026-10-21 lesson).

---

## B21 — In-app patch notes 1.0.0 are developer jargon in all three locales

**Status:** open (found 2026-11-01 by audit §3.2) · **Cost:** ~1 h · **Risk:** low, content only
**Re-checked 2026-11-29:** the `1.0.0` block is **25 bullets in all three locales**, all commit-message
prose. Verbatim EN samples: "Update FeedingSubtype enum and migrate database values", "Implement
anyBabyExistsProvider to manage baby profile existence state", "Add ReminderPill widget tests and
enhance TrackButton tests"; fr/es carry the identifiers untranslated (« Implémentation de
anyBabyExistsProvider… », « …itemId dans la table ReminderDismissals »). Each locale's `items` array
also ends with a trailing `""` — harmless (`patch_notes_screen.dart:175` filters empty entries), but it
cumbers the file while it is being rewritten anyway.

### The fact
`assets/patch_notes/*.json` `1.0.0` is a commit-message digest that the What's New screen shows
to parents and that `make store-package` renders into the store whats-new, in all three locales:
« Mise à jour de l'enumération FeedingSubtype… », "Implementation of anyBabyExistsProvider…",
"Actualización del enumerado FeedingSubtype…". The fr/es are faithful; the EN source was never
written for a parent. `1.0.1`–`1.3.0` read as user prose in all three locales (verified 2026-11-01).

### To do
Rewrite `1.0.0` (and tidy `1.0.1`) EN in parent language first — it is the source — then re-derive
fr/es in the noun form AGENTS.md mandates, human-read, and `make store-package` follows. Factual
claims stay intact; the entry is history the app shows, so wording may change, events may not.

---

## B23 — The track-button reminder pills overflow and duplicate the home reminders list

**Status:** ~~open, v1.3.1 scope~~ **resolved in v1.3.1** (verified 2026-11-29: no pill widget exists
anywhere under `lib/` — no `*pill*.dart` at all — and `track_button.dart:26-29` carries the remark
recording the removal) · **Cost:** paid — display only, no data, no schema, no export change
**Found:** owner report 2026-11-03, after custom reminders shipped in v1.3.0 (B14) — the pills
now carry free-text custom labels, not just the four short preset names

### The fact
Since the item-12 work, the 2×2 grid buttons render every pending reminder of their type as a
`ReminderPill` sticker (`lib/features/home/presentation/widgets/track_button.dart`): the
localized preset label or the **free-text custom label** (« Crème nombril », « Portage »), capped
at three visible plus a `+N` overflow pill (`_maxVisiblePills`). Two problems, both visible on
devices:

1. **Space.** The pills wrap in a `Wrap` inside a fixed-height button (230 px) sharing the column
   with the label; long custom labels wrap into extra lines, the label's `Expanded` flex shrinks
   (`hasPending ? 2 : 3`) and the stickers overrun the neighbouring cell. The code's own doc
   comment on `_maxVisiblePills` records the end state it was designed around: the `Wrap`
   « consumes the space allocated for the label » and « the button press becomes random ».
2. **Redundancy.** The very same pending reminders are listed in `HomeRemindersSection` directly
   below the grid (D1). The `home_screen.dart` comment already says the list « replaces the
   reading of +N » — yet both shipped, so a parent reads every due reminder twice: once as a
   sticker they have to decode at the top, once as a list below.

### Decision (owner, 2026-11-03)
Remove the pills from `TrackButton`. The list below is the single place pending reminders are read
on the home screen. The **« last tracked » line** (« 2h ago », from `ReminderStatus.lastEventAt`)
is **not** a reminder — it is event history, nothing below shows it, and it **stays**. This
decision also closes B12 (the list stays where it is) and cuts the `+N`-pill part of B4's scope.

### To do
1. `track_button.dart`: delete the pills branch, `_pillLabelFor`, `_visiblePills`,
   `_maxVisiblePills`, the `pillLabelBuilder` wiring and the `hasPending` flex adjustment (the
   label flex is then always `icon != null ? 3 : 4`). Keep the `reminders` parameter —
   `_lastTrackedLabel` reads `lastEventAt` from it.
2. Delete `reminder_pill.dart` (its only consumer) and `reminder_pill_test.dart`; strip the pill
   groups from `track_button_test.dart` and replace them with the regressions that matter now:
   no sticker text renders for a non-empty list, the last-tracked line renders from
   `lastEventAt`, and ten pending reminders with long labels do not overflow.
3. Emulator pass per the gate: `Small_Phone`, home with 0, 1 and 4+ pending reminders including a
   long custom label — the label keeps its one-line `FittedBox`, nothing overruns the cell.

### Known follow-up (not in this ticket)
`_lastTrackedLabel` hardcodes its relative formats in English — `'< 1 min'`, `'45min ago'`,
`'2h 3m ago'` — and only `yesterday` / `daysAgo` are localized. With the pills gone this line is
more visible in a French UI; it needs three arb keys × three locales. Small, but it is a product
string decision, not a deletion — separate ticket.

### Do not
- Do not remove the **last-tracked** line (« 2h ago ») in this ticket: it is event history, not
  reminders, and nothing below the grid shows it.
- Do not touch `HomeRemindersSection`, the reminder notifier or the scheduler: the pills were
  display-only, the data path is unchanged.
- Do not re-add a per-type **count** indicator « for information »: that is the reading B23 retires;
  the list below is the counter. If the owner wants a count back, it is a new request, not a
  regression of this one.

---

## B24 — The stored App Store screenshot set uses a device lineup ASC no longer accepts

**Status:** **fixed 2026-11-03 on `release/v1.3.1`** · **Cost:** paid — the accepted set is now
`1206x2622` / `2622x1206` / `1179x2556` / `2556x1179` (iPhone 17 / 17e) in `campaign_asc.sh`,
`postprocess.sh` and `store_check.py`; the v1.3.1 package carries a fresh per-locale set —
3 locales × 7 screens × 4 slots, cross-locale pixel-difference asserted by the campaign,
`check.py` reports **PACKAGE OK** (2026-11-03) · **Risk:** low — assets only, no app code, no
schema
**Found:** 2026-11-03, owner, from the App Store Connect requirements panel while preparing the
v1.3.0 submission

### The fact
The ASC panel states (quoted verbatim, owner 2026-11-03):

> Les tailles compatibles pour les aperçus d'app sont les suivantes : 1920 × 886px et 886 × 1920px.
> Les tailles compatibles pour les captures d'écran d'app sont les suivantes : 2556 × 1179px,
> 1179 × 2556px, 2622 × 1206px et 1206 × 2622px.

i.e. app previews 1920×886 / 886×1920, screenshots 2556×1179, 1179×2556, 2622×1206, 1206×2622.

Our capture pipeline is pinned to the previous iPhone lineup:
`screenshots/ios/asc/campaign_asc.sh:34` → `SIZES="1242x2688 2688x1242 1284x2778 2778x1284"`.
The stored frame sets — `store/v1.3.0/screenshots/ios/asc/{fr,es,en}/` (7 screens × 4 sizes each,
recaptured 2026-11-01, md5-verified across locales) — are entirely at those old sizes. **None of
the four stored sizes appears in the panel's accepted list**, so the next App Store upload fails
validation as-is. The Play set (1280×2856, `store/v1.3.0/capture.sh`) is a different console and
is unaffected.

### To do
1. Map the four accepted screenshot sizes to the current iOS simulator device types
   (`xcrun simctl list devices available`) and update `SIZES` in `campaign_asc.sh` — keep the
   landscape pair for each portrait size, as today.
2. Recapture all three locales × seven screens at the new sizes, with the cross-locale md5 check
   the pipeline already enforces (a capture failure must be visible, not resampled).
3. Update the stored sets, `store/v1.3.x/check.py` size expectations and
   `screenshots/ios/asc/README.md` in the same commit as the frames.
4. Promo/header assets under `store/` (`asc_header_3840x1646*`, `asc_header_5244x2950*`,
   `appstore_promo_*`): check which sizes the current panel requires for marketing graphics and
   record the decision here — do not rescale silently.
5. App previews: we ship none. The quoted preview sizes (1920×886 / 886×1920) are recorded only
   for the day a video is produced.

### Do not
- Do not **rescale** the existing frames to the accepted pixel sizes: fake resolution is what the
  md5/locale discipline exists to catch.
- Do not touch the Play Store set or the Android capture pipeline from this ticket.

---

## B25 — The track-button « last tracked » line ships three hardcoded English formats

**Status:** shipped in v1.3.1, **open only for the owner's sign-off of the rendered strings** ·
**Severity:** visible-in-French defect, same class as B11/B18 · **Cost:** paid — the line reuses
existing keys, no new ARB strings · **Risk:** low — display only
**Re-checked 2026-11-29:** the line is localized end to end (`track_button.dart:44-67` — the
`lastTracked` prefix, the existing duration keys, `_lowerFirst(l.yesterday)`). One deliberate literal
survives and belongs in that same sign-off: `'${l.lastTracked}< 1 min'` (`:52`), kept identical in all
three locales as a compact unit. Defensible, but it is the one unlocalized string on the line, so it
should be a recorded decision rather than a future audit finding.
**Found:** 2026-11-03, during the B11/B18 pass on the v1.3.1 branch — it is B23's own
"known follow-up", which anticipated exactly this ticket ("it needs three arb keys × three
locales … a product string decision, not a deletion — separate ticket")

### The fact
`lib/features/home/presentation/widgets/track_button.dart`, `_lastTrackedLabel`, shipped in
v1.3.0 (tag `v1.3.0`, lines 51-53 of the file) builds the home button's « last tracked » line
from literals:

```dart
if (diff.inMinutes < 1) return '< 1 min';
if (diff.inHours < 1) return '${diff.inMinutes}min ago';      // « 45min ago » in a French UI
if (diff.inDays < 1) return '${diff.inHours}h ${diff.inMinutes % 60}m ago';
```

Only `yesterday` / `daysAgo` were localized. With B23 removing the pills (this line becomes the
buttons' only dynamic text below the label), the English fragments are now the most visible
string on the French home screen. The prepared-but-unwired `lastTracked` key
(« Dernière activité: » / "Última actividad: " / "Last tracked: ", in all three ARBs, referenced
by nothing in `lib/`) is the same prepared-for-this-line pattern as B18's `daysOld` trio.

### The fix (implemented, 2026-11-03)
No new ARB keys — the line is reassembled from what already exists, so the string set stays
under owner review rather than growing: `lastTracked` prefix + `durationFormatMinutes`
("45 min") + `durationFormatHoursMinutes` (en "2h 5m", fr/es "2h5m") + `yesterday` lower-cased
mid-line (« hier ») + `daysAgo` + the bare date. `'< 1 min>'` is kept verbatim — the same
compact unit notation the app already uses in French and Spanish (`"{minutes} min"`).

### Owner decision point (before the 1.3.1 home screenshots are final)
The ticket B23 anticipated called for **three new keys** (« il y a 45 min »-style relative
phrasings). The implemented fix instead reads as **prefix + duration**: « Dernière activité:
45 min ». Both are legitimate product strings; the device pass shows the implemented one —
if the relative phrasing is preferred, that is three new keys × three locales, a small
follow-up, and the line's rendering site is a single method.

---

## B22 — Tapping a reminder notification restores the previous screen; it should land on Home

**Status:** **shipped in v1.4.0** (M5; re-verified on `develop` 2026-11-29) — the callback is registered in `init()` and
forwards the payload to an injected handler wired at `localNotificationServiceProvider`; the handler
(`NotificationTapHandler`) goes Home before it reads the payload, and the `notify` destination is
asserted in `notification_tap_handler_test.dart`. **The five-case device pass ran 2026-11-18** (M9
final leg, `Small_Phone`, opt-in ON with due reminders): foreground tap lands on Home with the row
present, from recents and from cold start the app reopens on Home, and the tap auto-cancels — four of
the five cases, plus B15's cross-baby tap. **What is still owed:** the icon-launch case was never
separately recorded, and no integration test executes the lifecycle paths (only the payload round trip
is automated, `gate_v140_post_upgrade.dart:452-559`), so a regression on the alive/suspended paths is
still caught by hand and not by CI.
Original: open (owner report, 2026-11-02; first version of this ticket had the request inverted —
correction note below) · **Cost:** ~2 h incl. the release-gate pass · **Risk:** low — Dart-side
callback only, no native change, no schema
**Files:** `lib/features/reminders/data/services/flutter_local_notification_service.dart:43-71`
(`init()` calls `_plugin.initialize(settings: …)` **without** the tap callback),
`lib/features/reminders/presentation/providers/reminder_sync_notifier.dart:32` (where
`FlutterLocalNotificationService()` is built — the seam for injecting the handler),
`lib/core/router.dart:64-84` (the splash redirect — the cold path that already lands on Home;
**do not touch**), `android/app/src/main/AndroidManifest.xml` (`singleTop` + `taskAffinity=""` —
why the alive path restores the previous screen)

### The fact
Observed on both platforms (owner, 2026-11-02): the app was left on the reminder settings screen;
tapping a reminder notification brought the app back to **settings** — on Android *and* iOS.
Expected: **Home**.

Root cause: there is no Dart tap handler at all. `init()` passes only `settings:` to the plugin's
`initialize` — no `onDidReceiveNotificationResponse`, no other callback — so the tap falls through
to the OS default, which is *restore the app where it was*:

- **Android, alive** (foreground or in recents): the content intent is the standard launch intent +
  `SELECT_NOTIFICATION` action; with `launchMode="singleTop"` + `taskAffinity=""`, the tap reaches
  `onNewIntent` on the existing activity and the previous UI is shown as-is. Verified 2026-11-02
  against 22.3.3: the plugin's `sendNotificationPayloadMessage` already calls the
  `didReceiveNotificationResponse` channel method — it goes nowhere because no Dart callback is
  registered.
- **iOS, alive** (foreground or suspended): the engine's `FlutterAppDelegate` (conforms to
  `FlutterAppLifeCycleProvider` <`UNUserNotificationCenterDelegate`>, verified in the current
  engine headers) forwards the tap to the plugin, which registers itself with
  `addApplicationDelegate` in `registerWithRegistrar` (verified against 22.3.3); the plugin's
  `userNotificationCenter:didReceiveNotificationResponse:` invokes the same channel method.
  **No `AppDelegate.swift` change is needed** — the manual `UNUserNotificationCenter.current().delegate = self`
  from the plugin README is the legacy setup for non-`FlutterAppDelegate` apps.
- **Cold launch (app killed)** already lands on Home: the splash redirect (`_redirect`,
  `router.dart:64`) returns `AppRoute.home.path`, and the plugin's tap callbacks do not fire on a
  launch by design (launches are read via `getNotificationAppLaunchDetails` — not needed here).

The v1.3.0 plan's D7 said « default tap = open app at root » — that only ever held for the cold
path; the alive path has silently restored the previous screen since. Owner intent, now explicit:
**tap ⇒ Home, on both platforms.**

### Correction note (2026-11-02, same day)
The first version of this ticket was written for the request « bring the app to where it was open,
not on the home » — based on the misperception that the tap landed on Home. In fact the tap was
*restoring the previous screen* (settings) on both platforms; the cold path already landed on Home.
The requirement is the **inverse** of the first version: tap ⇒ **always Home**. Everything in the
first version's plan (persist the last tab, move `init()` into `main()`, read
`getNotificationAppLaunchDetails`) is therefore not needed, and is recorded here so it is not
resurrected during implementation.

### To do
1. Register `onDidReceiveNotificationResponse` in `FlutterLocalNotificationService.init()` to
   navigate Home: `router.go(AppRoute.home.path)`. **The seam:** the data-layer service must not
   import `core/router.dart`, so inject the handler — add a `void Function()? onNotificationTapped`
   to the service (constructor field, mirroring the existing `plugin` parameter) and pass
   `() => router.go(AppRoute.home.path)` at the construction site (`localNotificationServiceProvider`,
   `reminder_sync_notifier.dart:32` — presentation layer, where importing the router is allowed).
   A tap while the app sits on a non-shell route (`/reminder-settings`, `/info`, …) replaces it
   with Home — that is the point of a fixed destination; the terms gate is already passed by the
   time any notification can exist (opt-in ⇒ the app is in use).
2. **Do not** register `onDidReceiveBackgroundNotificationResponse`: it only fires for notification
   *actions* that do not show the UI (a background isolate, `@pragma('vm:entry-point')`). The app
   has no actions and this ticket adds none.
3. No payload: `scheduleAt` already passes none, and Home is a fixed destination — nothing to encode.
4. Tests: (a) service test with the existing `FakePlugin`/recording pattern — `init` stores the
   callback, a simulated tap invokes the injected handler exactly once; (b) provider test that the
   injected handler routes to `/home`.
5. **Release gate, both platforms** (the owner has the repro — this is the regression check): leave
   the app on the reminder settings screen, fire a notification (wait for the due window / catch-up,
   or temporarily schedule a test one), then tap ⇒ **Home** with (a) the app foregrounded,
   (b) the app in recents / suspended. Then: (c) kill the app, tap ⇒ Home (no regression),
   (d) launch from the icon ⇒ Home, (e) the notification dismisses on tap (autoCancel default).

### Do not
- **Do not persist the last tab, move `init()` into `main()`, or read `getNotificationAppLaunchDetails`**
  — all of that was the first version's plan and is void under the correction note above.
- **Do not change the splash redirect** in `router.dart`: the cold path is already correct, and the
  tap callback must not double-handle it.
- **Do not touch `AppDelegate.swift` or the Android manifest**: the engine's `FlutterAppDelegate`
  already wires the iOS notification delegate, and Android's `singleTop` / `taskAffinity=""` are
  what make the tap reach the running engine at all.
- **Do not add a payload or deep link to a reminder screen in this ticket** — tap-as-action is
  B15's territory and needs its own payload design.
- **Do not amend D7 in the plan document** (v1.3.0 decision record); this ticket is the recorded
  supersession — link it from the PR description.

---

## B26 — `schema.sql` is not replayable: `measurements` ends its column list with a trailing comma

**Status:** ~~open~~ **resolved in v1.4.0** — `lib/data/local/schema.sql` replays into an empty
database with **no parse error and all 8 tables** (re-run 2026-11-29), and
`test/data/local/schema_sql_replay_test.dart` supplies the "replay guard" half from CI. The gate that
discovered this now seeds old-build databases by replaying the file, which is exactly what the v1.5.0
Phase A migration gate will do. · **Severity:** low · **Cost:** paid
**Found:** 2026-11-08, during the v1.3.1 release gate — seeding an old-build database by
replaying `lib/data/local/schema.sql` into an empty `sqlite3` died with
`Parse error near line 88: near ")"` and `measurements` was never created
**Files:** `lib/data/local/schema.sql:95` (the `notes` column — the **last** column of the
`measurements` table, written `notes TEXT,` with a trailing comma), `lib/data/local/app_db.dart`
(source of truth for the real schema, which is correct)

### The fact
Replaying the reference DDL (`sqlite3 seed.db < lib/data/local/schema.sql`) creates seven of the
eight tables and then stops. `CREATE TABLE measurements` spans lines 88–96; its final column is
`notes TEXT,` (line 95) — a **trailing comma** before the closing paren on line 96, which SQLite
rejects. The error is reported at the `);` as "near line 88" (the statement's start), which
points the reader at the statement as a whole; the trailing
`-- encrypted, same pipeline as tracking events` comment on line 95 is **innocent** (a comment
after a non-final column parses fine — verified in isolation). Every other table in the file
closes correctly.

`schema.sql` is a hand-maintained reference: the header says "do not edit directly" but nothing
regenerates it — no `Makefile` target, no script (only `scripts/fr_comments.py` touches it, and
it rewrites comments, never DDL). So the file has simply never been replayed; the gate seeding
was its first consumer, which is why a schema-v13 file carried the defect this long. The live app
is unaffected — Drift builds the real schema from `app_db.dart`, and the gate confirmed the
+14→+15 migration and a byte-faithful export→restore round trip against the real database.

### To do
1. Delete the comma at `schema.sql:95` (`notes       TEXT,` → `notes       TEXT`), keeping the
   column alignment.
2. Prove it: `rm -f /tmp/s.db && sqlite3 /tmp/s.db < lib/data/local/schema.sql` must exit 0, and
   `sqlite_master` must then list all eight tables including `measurements`.
3. Keep it honest: a small `test/data/` unit that replays `schema.sql` into a temporary database
   and asserts the table set matches `AppDatabase`'s schema — cheap insurance against the next
   hand-edited reference drifting from the DDL again.

### Do not
- **Do not "fix" the comment** — it parses fine; the comma is the whole defect.
- **Do not work around it in seed scripts** by hand-`CREATE`ing `measurements`: the fix is one
  character in the reference, and a working replay is what every future gate seed wants.
- **Do not touch `app_db.dart`** — the real schema is correct; this is a defect of the reference
  file only.

---

## B27 — Mounting Home straight after a restore schedules a provider refresh during build

**Status:** ~~open~~ **resolved in v1.4.0 (M6, `17410a3`)** — `_invalidateRestoredState` now **flushes**
once it has invalidated: it reads back `activeBabyProvider`, `babyProfileListProvider`,
`anyBabyExistsProvider`, `reminderNotifierProvider` and `lastEventByTypeProvider` at the end of the
method (`lib/features/import/presentation/providers/import_providers.dart:178-217`), so the refresh
happens there and not inside Home's first build. `integration_test/gate_v131_restore_onboarding.dart:238`
asserts a **hard zero** — the tolerance is gone. **Residual, and it matters for v1.5.0:**
`gate_v131_upgrade.dart:373` still uses the tolerant `suppressKnownProviderFlush()` /
`greaterThanOrEqualTo(0)` form, and the merge flow will mount Home the same way a restore does —
tighten that second gate file with the merge work. · **Severity:** medium, was: an unhandled framework
error on the restore path; invisible in release, red screen in debug · **Cost:** paid
**Found:** 2026-11-09, by `integration_test/gate_v131_restore_onboarding.dart` (written for the
onboarding-sheet bug). It fires **with and without** that fix, and it is tolerated and counted
there (`[GATE] B27 recorded`) rather than fixed, so this branch stays one concern.
**Files:** `lib/features/import/presentation/providers/import_providers.dart:172`
(`_invalidateRestoredState`), `lib/features/home/presentation/screens/home_screen.dart:333`
(`_HomeContent.build` → `ref.watch(reminderNotifierProvider)`),
`lib/features/reminders/presentation/providers/reminder_notifier.dart` (`build()` watches
`activeBabyProvider` and `remindersServiceProvider.future`)

### The fact

```
══╡ EXCEPTION CAUGHT BY RIVERPOD ╞═════════════════════════════════════════
setState() or markNeedsBuild() called during build.
The widget on which setState() or markNeedsBuild() was called was:
  UncontrolledProviderScope
The widget which was currently being built when the offending call was made was:
  _HomeContent
```

Sequence, on a device, every time:

1. The parent is on the Menu tab when the restore commits. `HomeScreen` is **not** mounted —
   the shell renders `body: child` (no `IndexedStack`, `router.dart:255`), so leaving Home
   disposed it and its subscriptions with it.
2. `_invalidateRestoredState()` marks ten providers dirty. Nothing is watching the
   reminder chain from the Menu, so they stay dirty: invalidation does not rebuild what has
   no listener.
3. The parent taps Home. `_HomeContent.build` runs `ref.watch(reminderNotifierProvider)`,
   whose first flush rebuilds `activeBabyProvider` **synchronously inside that build**; the
   rebuild notifies, `reminderNotifierProvider` invalidates itself,
   `ProviderScheduler.scheduleProviderRefresh` calls `setState` on the provider scope, and
   the framework is mid-build.

`flutter run` in debug shows the exception and a red frame; a release build reports it to the
error handler and recovers on the next frame, which is why nobody has seen it. It is still an
unhandled error on the one path a parent uses when their backup was refused, and on a slower
device the frame that threw may well be a frame the parent sees.

### To do
1. Flush what the shell will need while the Menu is still mounted: alongside the
   `invalidate` calls, `ref.read` (or `.refresh()`) the *notifiers* Home watches — at least
   `reminderNotifierProvider`, `activeBabyProvider` and `babyProfileListProvider`. Reading
   creates the element, so the cascade resolves against the screen that is on screen instead
   of against Home's first build. Verify with the gate below that the count goes to zero.
2. Keep the ordering promise in prose where the invalidation lives: `_invalidateRestoredState`
   currently documents why it must *not* touch `databaseProvider`; it should also say that a
   bare `invalidate` defers the rebuild to whoever listens next.
3. Device pass: run `integration_test/gate_v131_restore_onboarding.dart` and require
   `[GATE] B27 occurrences during this leg: 0`, then remove the tolerance
   (`suppressKnownProviderFlush`) so the gate fails on it from then on.

### Do not
- **Do not defer Home's own `ref.watch`** behind a post-frame callback or a `Future.delayed`:
  that hides the symptom in the widget that reported it and leaves the same landmine under
  History and any other screen that mounts after a restore.
- **Do not invalidate `databaseProvider`** to make the cascade "clean" — `import_providers`
  documents why (a second connection and a second background isolate per restore).
- **Do not fold this into the onboarding-sheet fix.** They share a path, not a cause.

---

## B28 — The « last tracked » line only appears under a button whose reminder is currently due

**Status:** ~~open~~ **resolved in 1.3.1** by PR #80 (`feat/last-tracked-from-events`), owner's
call on 2026-11-09: *option 1* — « it should be getLastEvent, reminders are at the bottom of the
screen », shipped in this version · **Severity:** visible-in-French, contradicts B23's recorded
decision · **Cost:** one cached per-type read — paid
**Found:** 2026-11-09, reported by the owner: on the home grid the line shows under *Health*
only · **Files:** `lib/features/home/presentation/widgets/track_button.dart:37`
(`_lastTrackedLabel`), `lib/features/home/presentation/screens/home_screen.dart:383`
(`reminders: statusMap[TrackingType.miam]`), `lib/features/reminders/domain/services/reminders_service.dart:39`
(`checkDue`)
**Body kept as the decision record**, including the part that turned out to matter most: the
method named in this ticket, `getLastEventByTypeAndSubtype`, is **not baby-scoped**, and shipping
it verbatim would have shown one baby's history under the other's grid. What shipped is
`AppDatabase.getLastEventTimestamp(type, {babyId})`, scoped the way
`RemindersRepositoryImpl.getLastCompleted` scopes.

### The fact

B23's decision (2026-11-03) says the line « *is not a reminder — it is event history, nothing
below shows it, and it stays* ». It does not stay, and it was never event history. The line is
built from `widget.reminders`, which is the per-type slice of `reminderNotifierProvider`, and
`RemindersService.checkDue` returns **only the items that are due right now** (`!item.frequency
.isDue(now, lastCompleted)` → `continue`, and a recent dismissal also drops the item). So:

- a type with **no currently-due reminder** has an empty list → `_lastTrackedLabel` returns
  `null` → **no line at all**, even though the type has plenty of events;
- `miam`/`dodo`/`caca` reminders are settled by the events themselves
  (`completion_source = from_events`), so logging a feeding makes its reminder not-due and
  takes the line away with it;
- the health routines are ticked by hand, so they stay due far longer — which is why **Health
  is the only button that shows the line** in ordinary use, exactly as reported.

The data the decision assumed is available: `TrackingRepository.getLastEventByTypeAndSubtype`
(`lib/features/home/domain/repositories/tracking_repository.dart:15`) answers "when was this
type last tracked?" without consulting reminders at all.

### The two readings that were on the table (option 1 won)
1. **Make it the history line B23 believed it was** — feed the line from a per-type last-event
   read, independent of `checkDue`. Then every button shows its own « Dernière activité: »
   whenever that type has any event, and B25's localisation work carries over unchanged.
2. **Or accept the coupling** and correct B23's record: the line is a *reminder* affordance,
   present only while a type is due. Cheaper, but it leaves a home screen whose only dynamic
   text appears on one of four buttons for no reason the parent can infer.

### What shipped (PR #80)
1. `lastEventByTypeProvider` (`Map<TrackingType, DateTime>`, absent key = no line), one `LIMIT 1`
   read per type; invalidated by every write that can change an answer (`TrackNotifier`,
   `HistoryNotifier` edit/delete, the restore, the reset) — nothing watches the event table.
2. `Small_Phone` pass with 0, 1 and 4 lines (`integration_test/gate_v131_last_tracked_lines.dart`);
   the four-line capture is the layout record. **A normal-size target was not separately run** —
   the grid is one cell per type at both sizes and the small one is the binding constraint.
3. `TrackButton` no longer accepts reminder state at all, so the pills' data path cannot come back.
4. **Not done, deliberately:** the relative-duration strings are untouched. Now that the line is
   common, `3h 0m` (en) and `2h5` (fr/es, from `"{hours}h{minutes}"`) are visible everywhere; both
   belong to B25's owner decision and changing them moves the shipped home screenshots.

### Do not
- **Do not read `lastEventAt` from reminder statuses** and call it history — that is the
  current defect.
- **Do not add a per-type count or badge** while touching this: B23's « Do not » still stands.

---

## B29 — The history filter pills are not the home track-button design

**Status:** **shipped in v1.4.0** (M6) — `_HistoryFilterChip` in
`history_screen.dart`: 2px border in the type accent (0.6 → 0.9 when selected), flat tinted fill
carrying the selection (0.06 → 0.28, the gradient of the grid cannot live inside a `FilterChip`),
`shapeCardRadius`, accent shadow instead of the grey elevation drop. `all` stays neutral because it
has no accent at home either — inventing one was not on offer. Chips are still chips: B29's own
"Do not" (no `TrackButton`, those are toggles) respected; the home buttons were not touched.
Test: « the filter pills speak the home track-button language (B29) ». **Item 3 paid 2026-11-18 in
M9's device pass** — the six-pill row and the « Mesures » chip were captured on `Small_Phone` in the
M9 frame set (the row scrolls horizontally, as recorded here).
Original: open · **Severity:** low (visual consistency) · **Cost:** one style block on one screen
**Found:** 2026-11-11, requested by the owner: the history pills have to be the same design as
the home buttons — « darker border »
**Files:** `lib/features/history/presentation/screens/history_screen.dart:212` (the unstyled
`FilterChip` row); the reference design is `lib/features/home/presentation/widgets/track_button.dart:140`
(2px accent border, tinted background, soft shadow, `shapeCardRadius`); the per-type colors
already exist in `lib/core/theme.dart` (`AppTheme.miam`, `.dodo`, `.caca`, `.sante`)

### The fact
The history tab filters the timeline by tracking type with a row of stock Material `FilterChip`s
(all, miam, dodo, caca, sante) with **no custom styling** — default outline, default selected
color. The home grid buttons for the very same types are a custom decoration: 2px border in the
type's accent color, tinted background, soft shadow. Two controls on the same axis (filtering by
tracking type) rendered in two different design languages. The request is to bring the history
pills over to the home-button language, the darker border being the visible difference.

### To do
1. Restyle the chips in `history_screen.dart` in the track-button language: 2px border in the
type's accent color (the same `AppTheme` colors the home grid uses), tinted background, the same
border radius. `all` has no type accent on home — it stays neutral.
2. Keep the toggle semantics readable: the home buttons have no selected state to copy, so the
chip's *fill* carries selected/unselected and the *border* carries the type color.
3. `test/features/history/presentation/screens/history_screen_test.dart` locates the filter
chips — keep it green. Gate pass: the row already scrolls horizontally, so confirm no overflow
on `Small_Phone` and screenshot the history tab (smallest target + normal).

### Do not
- **Do not replace the chips with `TrackButton` widgets.** The chips are toggles; `TrackButton`
is a button, and B28 closed its data path deliberately (« can no longer receive reminder state
at all »).
- **Do not touch the home track buttons** — they are the reference, and they shipped inside the
v1.3.1 store screenshots (recaptured 2026-11-11, PR #81); changing their look re-stales the
uploads.

---

## B30 — Per-reminder notification hour: set it on the reminder itself, in the settings list

**Status:** **shipped in v1.4.0** — implemented as v1.4.0 **M2** (schema v14
column `reminder_settings.time`, per-item hour resolved in the scheduler's plan loop,
`ReminderHourControl` on preset rows and custom rows, export/import format 5, l10n fr/en/es).
Owner request 2026-11-12 (« set the reminder hour of notification directly on the reminder in
the settings »); the §7 asymmetry the ticket named (a UI hour the scheduler never read) could
not exist, because nothing wrote the column before this. · **Severity:** product gap · **Cost:**
medium — schema v14 + export format v5 + per-item time in the scheduler loop + two UI surfaces +
l10n · **Risk:** low — additive; the global hour stays the fallback
**Found:** 2026-11-12, owner request. Mechanics verified in `develop` (1.3.1+15) the same evening.
**Files:** `lib/features/reminders/presentation/screens/reminder_settings_screen.dart` (preset rows
are bare `SwitchListTile`s; the only time control is the global `reminderNotificationsTimeLabel`
row in `_SystemNotificationsSection`),
`lib/features/reminders/domain/services/reminder_scheduler.dart` (`sync()` takes one
`preferredHour`/`preferredMinute` pair for **every** item; the `_PlanEntry` diff on
`(at, title, body)`), `lib/features/reminders/domain/services/reminder_scheduling.dart`
(`nextDueAt(..., preferredHour, preferredMinute, ...)` — the time of day is applied per item in
`_naturalCandidate`), `lib/features/reminders/presentation/providers/reminder_sync_notifier.dart`
(`_run()` reads the single `settingsKeyNotificationTime`; `NotificationSettingsNotifier.setTime`),
`lib/features/reminders/data/repositories/reminders_repository_impl.dart`
(`getEnabledByItemId` — the per-(baby, item) read the scheduler already does),
`lib/data/local/app_db.dart:58` (`reminder_settings`: `baby_id` + `item_id` + `enabled`, no time),
`lib/features/export/data/repositories/export_repository_impl.dart:56` (`_exportFormatVersion = 4`),
`lib/features/import/data/repositories/import_repository_impl.dart:32` (`_supportedFormatVersion = 4`),
`lib/features/reminders/domain/services/notification_time.dart` (the shared `HH:mm` codec +
validator).

### The fact
Every notification — the four presets **and** all customs — fires at the **one global hour**
(`notification_time_of_day`, default `09:00`), editable only in the « System notifications »
section. A parent who wants « crème nombril » at 08:00 and vitamin K at 21:00 cannot express it:
the presets' rows are bare switches with no hour affordance at all, and the customs share the
global hour. **B14 already recorded this exact gap** for customs — « a model change, not a
schedule tweak » — and parked it pending owner confirmation. The owner has now confirmed the
intent, and the request goes one step further than B14's per-custom design: the hour belongs on
**the reminder itself, for every row** of Settings → Reminders. B14's « Do not add a per-custom
time column before the owner confirms that is the intent » is hereby satisfied — by a request that
is per-reminder, not per-custom.

### Shape (decide at the plan)
1. **Storage:** extend the `reminder_settings` row — the per-(baby, item) settings the switches
   already read and write — with `time TEXT NULL` (schema v14, one `ALTER TABLE … ADD COLUMN`,
   reversible). `NULL` = inherit the global hour, which keeps the global row meaningful as « the
   default hour » instead of turning it into dead weight. Presets (`eye_cleaning`) and customs
   (`custom_7`) land in the same table under the keys the switches already use — no new table, no
   second store. Alternative considered and set aside: a nullable time column on
   `custom_reminders` plus a separate preset-time store — it splits one setting across two schemas
   and reproduces B14's half-measure.
2. **Export format v5** + importer acceptance of v5 in the same change (AGENTS.md: the two
   features move together). The time rides the `reminder_settings` section as a nullable `time` per
   row; `isValidNotificationTime` (already the single shared validator, reused by the importer for
   the global hour) validates it — the importer **refuses** a malformed stored hour exactly as it
   refuses a malformed global one, while the app's read side falls back to the global hour (the
   same read-lax/write-strict split `parseNotificationTime` documents).
3. **Scheduler:** `sync()` keeps its signature but resolves the hour **per item** inside the item
   loop instead of passing one pair to `nextDueAt`: the enabled-map read (`getEnabledByItemId`)
   becomes the settings map (enabled + optional time) — one query per scope, not N. `nextDueAt`
   itself is unchanged; each item simply feeds its own preferred hour. **The diff needs no new
   key:** a changed hour moves `at`, and `at` is already the first term of the `_PlanEntry`
   comparison — an edited hour re-submits by id exactly like a baby rename (B14's « stale schedule
   left behind » concern is already covered, verified in `reminder_scheduler.dart`'s step-5 loop).
4. **UI:** every preset row and every `CustomReminderTile` gains the hour — a subtitle or trailing
   affordance showing the effective hour (its own when set, the global one marked as inherited when
   not) → `showTimePicker` → persist the `reminder_settings` row → `syncNow()` (the same hook the
   switches already use). Setting « inherit » again writes `NULL`. The global row stays: it is the
   default for everything unset and the only control on a profileless install.
5. **l10n fr/en/es:** the row subtitle in both states, the picker's title. No brand/ASO strings.
6. **Catch-up follows automatically and is the point:** an item whose *own* hour has already passed
   today is due-now (D3's 60-second nudge). A per-reminder 08:00 on a device whose global is 09:00
   opens that item's catch-up window an hour earlier — verify with `reminder_scheduling_test.dart`
   (the DST and catch-up suites exist; add per-item-hour rows).

### Do not
- Do not ship B14's per-**custom**-only variant as an intermediate step: the request is per-reminder
  on the settings list, and the storage shape is identical either way — the halfway version costs a
  migration to undo.
- Do not store the hour on the `ReminderItem` entity: the presets are `static const`, and the hour
  is per-(baby, item) **data**, not item identity (the same reason the enabled flag lives in
  `reminder_settings`, not on the item).
- Do not touch plan-indexing or the catch-up id bands: a changed hour re-submits by id, exactly
  like a rename.
- No network delivery of schedule changes (charter), no per-item permission.

---

## B31 — Some iOS parents don't see eye/face cleaning in the settings, but get their notifications

**Status:** closed 2026-11-14 by the B31 self-heal (`fix/b31-active-profile`) — ships with v1.3.2;
archive to BACKLOG-RESOLVED.md on ship · **bug** (user report, 2026-11-12: « Some iOS users don't
see the Eye cleaning and face cleaning in the settings, but get the notifications ») · **Severity:**
high — the affected parents receive notifications they **cannot manage**: the rows to switch them
off do not exist, and the switches that do exist write to the wrong scope · **Cost:** small–medium —
one read-boundary repair + making the delete flow atomic + tests · **Risk:** low — additive
self-heal; the only write is restoring the flag the app is supposed to maintain
**Found:** 2026-11-12, user report. Mechanics verified in `develop` (1.3.1+15) the same evening.
**Files:** `lib/features/reminders/domain/entities/reminder_item.dart:147-150`
(`reminderItemsFor` — the profileless fallback is **Vitamin D + Vitamin K only**),
`lib/features/reminders/presentation/providers/reminder_providers.dart` (`dynamicRemindersProvider`
= that fallback whenever `activeBabyProvider` resolves to null),
`lib/features/reminders/domain/services/reminder_scheduler.dart:241-257` (`_itemsForScope` — the
**full** preset set for **every** baby, D6),
`lib/data/local/app_db.dart:494-507` (`getActiveBabyProfile` — filters `is_active = true`, no
repair when the set is empty),
`lib/features/menu/presentation/widgets/baby_profile_section.dart:455-480` (delete flow:
`deleteProfile` commits, **then** `switchProfile(remaining.first)` as separate statements),
`lib/features/baby/data/repositories/baby_profile_repository_impl.dart:139-165`
(`setActiveProfile` — deactivate-all + activate-target in one transaction),
`lib/features/import/data/repositories/import_repository_impl.dart:723-731`
(`_promoteActiveProfile` — the **only** existing repair, on the import path only).

### The fact — two surfaces source their item lists differently, and only one degrades
Settings → Reminders lists `reminderItemsFor(activeBaby)`; the OS scheduler lists
`reminderItemsFor` per baby, for **every** baby (D6). When `activeBabyProvider` resolves to
**null** on a device that **has** baby profiles — i.e. profiles exist but **no row has
`is_active = true`**:

- the settings screen renders the profileless fallback — **Vitamin D and Vitamin K only** — so
  « Nettoyage yeux » and « Nettoyage visage » are absent from the list. Same for the home banners
  (same provider chain): a corroborating sign to check with the reporter.
- the scheduler sees the profiles, takes the per-baby scopes (not the profileless one), and
  schedules **all four presets for each baby** — so the eye/face notifications **fire**, with the
  baby's name in the body (« Nora : c'est l'heure de … »).
- the two switches that *do* show read and write the `''` profileless scope
  (`reminder_settings` with `baby_id = ''`): a parent who turns off Vitamin D keeps receiving the
  named baby's Vitamin D notification. The screen lies in both directions.
- the state is **self-perpetuating**: nothing re-promotes an active profile at startup (only the
  importer does), so the parents are stuck until they delete and recreate the baby — an operation
  the UI offers, and which is *worse* (deleting the profile deletes its events).

« Some iOS users » fits the loss mechanism below: it needs the app killed between two committed
statements, and iOS suspends and reaps backgrounded apps far more aggressively than Android.

### How a device ends up with profiles but no active one
Exactly one `is_active = true` row is the invariant. The writers:

1. onboarding insert — `isActive: true`. Safe.
2. add-from-menu insert — `isActive: false`, current active untouched. Safe.
3. `setActiveProfile` — deactivate-all + activate-target in **one** transaction. Safe.
4. **delete flow (`baby_profile_section.dart:455-480`): `deleteProfile` commits (removing the
   active row when the deleted baby was the active one), and the re-activation
   (`switchProfile(allProfiles.first.id)`) runs afterwards as separate statements. If the app dies
   in the gap, the committed state is: profiles present, **zero** active rows. This is the prime
   suspect: delete the active baby, lock the phone, iOS reaps the suspended process.

It is the only path to the broken state that is not transactional. A hand-edited DB or a restore
cannot produce it unrepaired: `_promoteActiveProfile` exists precisely for a restore that lands
with no active row.

### Fixed — 2026-11-14 (branch `fix/b31-active-profile`, ships v1.3.2)
The fix follows the plan above, items 2–5; item 1 (confirming on a reported device) stayed
unreachable — no telemetry is allowed to carry it (charter) — but it no longer matters:
the state self-repairs on first read after the fix, so the next launch of an affected device
restores the four rows before the parent sees anything.

- **Read-boundary self-heal** — `AppDatabase.healActiveProfileIfLost()` (`lib/data/local/app_db.dart`):
  profiles present, none active ⇒ promote the oldest by `(birth_date, id)` (the exact ordering of
  the import repair `_promoteActiveProfile`), persist the flag, log a warning, return the row as
  now-active. `getActiveBabyProfile()` calls it on the empty-active-set path, so **every** consumer
  (settings screen, scheduler, home header) sees the repaired row — one promotion, no startup hook.
  Empty table still returns `null` untouched (the profileless fallback stays the intended minimal set).
- **Gap closed at the source** — the repository's `deleteProfile`
  (`lib/features/baby/data/repositories/baby_profile_repository_impl.dart`) runs the promotion
  **inside the delete transaction**, after the cascade deletes. The committed state after a delete
  of the active baby is always exactly one active row; the menu's separate post-delete
  `switchProfile` statement is removed (`lib/features/menu/presentation/widgets/baby_profile_section.dart`)
  — the UI now relies on the repository, and the snackbar order is unchanged.
- **Tests** — repository: no-active-row + N profiles ⇒ deterministic survivor persisted;
  tie on `birth_date` ⇒ `id` breaks it; empty table ⇒ `null` without write; delete-time promotion
  in-transaction. Scheduler/settings agreement: a broken state resolves both surfaces to the same
  per-baby scope. Widget: deleting the active baby leaves the survivor active. Integration gate
  `integration_test/gate_b31_active_profile_selfheal.dart` seeds the broken state (two profiles,
  zero active), launches the app, and asserts the menu lists both babies with the survivor active,
  the settings screen shows the **four** per-baby presets (not the two-row profileless fallback),
  and the delete flow persists the single active row.
- **Release gate (recorded per AGENTS.md):** gate green on `Small_Phone` and `Pixel_10_Pro`
  emulators (Android), screenshots of the menu and the reminder settings in the PR.
  On the Pixel pass the app was launched against the seeded broken state and the heal was observed
  live: home header resolved to the oldest baby and her per-baby reminders (Vitamin K on the birth
  day of the month) before any user interaction.

### To do (superseded by the fix above; kept as the record of what was specified)
1. **Confirm on a reported device first** (cheap, and it decides the fix): ask the parent whether
   the notification body carries the baby's name. With a name ⇒ profiles exist ⇒ the `is_active`
   loss is confirmed and the fix below applies. Without a name ⇒ the scope is profileless, in
   which case the current code **cannot** fire eye/face notifications — that would mean an older
   build, and the ticket is a version question. No telemetry can carry this (charter); the report
   path is human.
2. **Self-heal at the read boundary:** when `getActiveBabyProfile` finds profiles but no active
   row, promote the first by (birth_date, id) — the exact ordering the importer already uses —
   persist the flag, and log it. Do it in the DB/repository layer so **every** consumer (settings
   screen, scheduler, home header, B9's future switcher) sees the repaired row, not one provider.
   A startup repair in `main.dart` is the alternative; the read-boundary version is preferred
   because it also covers the first read after the kill, with no separate hook.
3. **Close the gap at the source:** fold the re-activation into the delete path — `deleteProfile`
   grows a « promote this survivor » parameter in the **same** transaction, or the delete flow's
   `switchProfile` moves inside the delete transaction. The snackbar/feedback order in the UI does
   not change.
4. **Tests:** (a) repository: no-active-row + N profiles ⇒ the read returns the deterministic
   survivor and the flag is persisted; (b) scheduler/settings agreement: a device in the broken
   state schedules per-baby presets, and after the repair both surfaces agree on scope and items;
   (c) delete flow simulated with the app killed between the two statements (don't await the
   switch) leaves exactly one active row.
5. **Release gate:** install a build with the old gap, create two babies, delete the active one,
   kill the process in the gap (breakpoint or `kill -9` on the emulator), relaunch ⇒ the settings
   screen shows **four** rows scoped to the remaining baby, and the next sync rewrites the OS plan
   under the right scope. Screenshots on `Small_Phone` + a normal device, recorded in the PR.

### Do not
- Do not « fix » the symptom by making the settings screen list **all** babies' items (deduped)
  when the active profile is null: that hides the flag loss, leaves the switches writing to the
  `''` scope, and creates a third item source the scheduler can disagree with — the whole point of
  `reminderItemsFor` is that the UI and the OS schedule derive from one list.
- Do not change D6 (every baby is scheduled): multi-baby coverage is the design; the defect is the
  lost flag, not the broadcast.
- Do not add a schema-version « repair» migration: this is a **data state**, not a schema state —
  a migration fires once and the state can recur (which is what the read-boundary repair is for).
- Do not touch the profileless fallback itself: on a genuine fresh install (no profiles at all),
  Vitamin D + Vitamin K is the intended minimal set (and B6's opt-in work lives in that same
  territory).

---

## B32 — The prose release-note archive stops at v1.2.1: decide whether the convention is alive

**Status:** open · **Severity:** low (records, not code) · **Cost:** ~20 min per missing version, or
five minutes to retire the directory
**Re-checked 2026-11-29 — the gap is now four stable releases:** `docs/release-notes/` holds 9 files
and stops at v1.2.1; the stable tags with **no** prose note are **v1.3.0, v1.3.1, v1.3.2 and v1.4.0**
(the 14 `-rc.*` tags never had one either, which is itself an answer to the question this ticket asks).
**Found:** 2026-11-13, while wrapping up the v1.3.1 store submissions. **Files:** `docs/release-notes/`
(newest file `v1.2.1.md`, directory last touched 2026-10-21)

### The fact
Nothing in the tree documents v1.3.0 or v1.3.1 in prose. What exists for those two releases is
mechanical or clipped:

- the **GitHub release bodies** — `gh release view v1.3.1 --json body` is 3 365 characters of
  auto-generated « What's Changed », a PR list with no editorial voice and no numbers;
- the **store copy** — `store/v<x>/release-notes/apple-whatsnew-<locale>.txt` and
  `fastlane/metadata/android/<locale>/changelogs/<code>.txt`, both inside console character limits
  and written for parents, not for whoever debugs this in a year;
- the **patch notes** — `assets/patch_notes/<locale>.json`, which is what the app renders, same
  audience.

`docs/release-notes/v1.2.1.md` is the last file in the house style that actually records the
engineering facts: store build numbering and why it moved, the schema step and whether it was a
re-key, what the gate proved. Those are exactly the facts this week had to be **re-derived** from
`docs/fdroiddata/README.md` and `git log` (why 1.3.1 is `+15` and not `+14` is written down there
only because the F-Droid recipe had to justify a versionCode to a stranger).

### To do
Decide, then make the tree say it:
1. **Alive** → write `v1.3.0.md` and `v1.3.1.md` in the v1.2.1 voice (scope by item id, build
   numbers, schema version and migration shape, what the device gate ran on which simulator, what
   went to which store and when). Then it is an archive and worth its weight.
2. **Retired** → put that in writing: a two-line `docs/release-notes/README.md` saying the directory
   is the archive for ≤ v1.2.1 and that the release prose since then is the GitHub release body +
   `store/v<x>/release-notes/`, with the engineering facts living in `docs/BACKLOG.md` and the
   evidence folders. Cheap, and it stops the next reader rediscovering a « gap ».

### Do not
- Do not copy the generated « What's Changed » list into a `.md` and call it a release note — that
  duplicates a page GitHub already rebuilds from the PRs and adds a second thing to keep current.
- Do not paste console `whatsnew` text here either: it is a constrained marketing artifact and the
  archive is not its source.

---

## B33 — Vitamin K must be a one-shot (one month after birthdate); every reminder must be
editable/removable like a custom one

**Status:** **shipped in v1.4.0 — parts 1, 2 and 3** (re-verified on `develop` 2026-11-29: `OneTime`
at `reminder_scheduling.dart:47`; Vitamin K built as `oneTime(date: addMonthsClamped(birthDate, 1))` at
`reminder_item.dart:149-154`; `reminder_end.dart` + `ReminderEndPicker` wired into the preset and custom
edit menus) — part 3 implemented as
v1.4.0 **M4** (`effectiveItemsForScope` is the one place the overrides are applied, with the
four column-scoped writers `setItemLabel`/`setItemFrequency`/`setItemEnd`/`setItemRemoved`;
preset rows carry the custom tile's edit/remove menu; the preset edit sheet and
`ReminderEndPicker` are the writers D-R5 needed, for presets **and** customs; the Removed
section restores with one tap; export v5 carries the whole row, the importer refuses a row
that ends twice or paces a one-shot with an occurrence date on a `daily`). Part 1 implemented
as v1.4.0 **M3**
(`OneTime` frequency + `one_time` code + `custom_reminders.frequency_date` in schema v14;
Vitamin K is now a single occurrence at birthdate + 1 month with B18's clamped anniversary;
catch-up rather than expiry (D-R7); `nextDueAt` answers "can no longer be due" and the plan
diff cancels the notification; the end model's *semantics* — `reminderEndFor`,
`isPastSeriesEnd` — are in, inclusive end date and age resolved at read time). **Part 3
(preset overrides, removal, the edit/end pickers) is M4**, now landed — until it, nothing could
write `end_date` or `end_age_months`. Owner request 2026-11-14 · *scope confirmed the same
day — all
three "end" forms (one time / until a date / until an age) per `docs/PLAN-v1.4.0.md` D-R5; catch-up
over expiry (D-R7); the profileless fallback keeps its cadence (D-R10); removed presets are
re-addable from a Removed section (D-R4)* · **Severity:** product gap + clinical content in the
default list — today the Vitamin K reminder **repeats monthly for the baby's whole life** until the
parent turns the switch off by hand · **Cost:** medium-large — three coupled parts (a new frequency
variant, a per-(baby, item) override store, UI parity with the custom tiles); the schema and export
bumps overlap with **B30** · **Risk:** low-medium — additive, but it touches the single-source
invariant (B31's lesson) and the settings-row state machine (B6's decision)
**Found:** owner request 2026-11-14: « vitamin K should be a one timer, a month after birthdate. That
implies to be able to program an end to a reminder. And all reminders should be like custom ones,
editable/removable »
**Related:** **B6** (vitamin D opt-in default — same settings-row state machine, separate decision),
**B30** (per-reminder hour — same `reminder_settings` row extension, same schema v14 + export v5)

### Part 1 — Vitamin K is currently monthly-for-life

`lib/features/reminders/domain/entities/reminder_item.dart`:

- `ReminderItemPresets.vitaminK` = `CustomInterval(days: 30)` (static 30-day rolling cycle);
- `buildForBaby` swaps the frequency for `Monthly(dayOfMonth: profile.birthDate.day)` — i.e. **the
  same day of every month, forever**;
- the profileless fallback (`reminderItemsFor`) keeps the static 30-day cycle.

`Monthly.isDue` (`reminder_frequency.dart`) fires from the configured day of **every calendar month
after the last completion**, and a never-completed item is always due. Nothing terminates the series:
no end date, no occurrence cap, no expiry. A parent who recorded the vitamin K dose in month 2 is
still reminded in month 12, month 36 — until they find the switch in Settings.

The target state (owner): **one reminder, due one month after the baby's birthdate, settled forever
once completed.** The cadence itself is the owner's product call — this ticket implements the
mechanism and that cadence, it does not re-derive the clinical schedule.

### Part 2 — the capability gap: there is no way to end a reminder

`ReminderFrequency` is a sealed class with exactly four variants — `Daily`, `Weekly(dayOfWeek)`,
`Monthly(dayOfMonth)`, `CustomInterval(days)` — and none carries a date or an end. The absence is
deliberate and documented at the picker: `custom_reminder_form_sheet.dart:36-38` caps the interval at
365 days with the comment « after one year, the parent wants a specific date. **Not a reminder.** »
So "one month after birthdate" is currently unexpressible for everyone, not just for Vitamin K.

What a one-shot needs, end to end:

1. A new variant (shape at the plan: `OneTime(DateTime date)` — the date, not a relative "N months
   after X"; the *relative* rule lives where the baby is known, i.e. `buildForBaby`, which already
   computes the baby-specific item).
2. `isDue`: never completed → the catch-up decision below; completed → **never due again** (a
   one-shot has no next occurrence).
3. The scheduler (`reminder_scheduling.dart` `nextDueAt`, `reminder_scheduler.dart`): a one-shot
   schedules **one** OS notification, and — the half most likely to be forgotten — the `_PlanEntry`
   diff must **remove** it from the OS plan when it is completed (or expired, per the decision below).
   B14 documents the re-submit path (a changed hour moves `at`); removal is its symmetric and is the
   actual work.
4. A frequency label in `reminder_frequency_label.dart` (fr/en/es) that reads a date, not a rhythm —
   « le 15 déc. »-class string, reusing the existing date-localization helpers.
5. Tests: `reminder_frequency_test.dart` (the `isDue` suite), `reminder_scheduling_test.dart`,
   `reminder_scheduler_test.dart` (plan removal after completion — the regression this ticket most
   needs).

**Where the date comes from, Vitamin K specifically:** `buildForBaby` computes
`OneTime(date: birthDate + 1 month)` with the **clamped anniversary rule already written for B18**
(`_addMonths` in `baby_profile_section.dart` — Jan 31 + 1 month = Feb 28/29). Do not invent a second
month-addition. The profileless fallback has no birthdate, hence no date: decision point (below) —
keep the static 30-day cycle, or drop Vitamin K from the fallback set (that territory belongs to
B6's decision A, plan them together).

**Decision point (owner/plan) — a one-shot whose date has already passed:** a parent who opens the
app in month 6 without ever having recorded the vitamin K dose:
- (a) **due-now catch-up** (the D3 model, as today for periodic items): it stays due until completed
  or dismissed — the reminder "chases" a missed dose;
- (b) **expiry**: N days after the date it is permanently not-due (and the OS entry is removed) —
  "program an end" in its strongest sense.
The owner's words name (a)'s opposite: a one-shot *ends*. But (b) silently abandons a missed dose —
in an app whose point is the care routine. Recommend (a) with (b) as a plan option; record the choice.

### Part 3 — "all reminders like custom ones": preset rows have no edit, no remove

The parity gap, as rendered on `develop` (1.3.2+16):

| | Presets | Customs |
|---|---|---|
| Row widget | bare `SwitchListTile` (`reminder_settings_screen.dart:107-116`: title + frequency subtitle + switch) | `CustomReminderTile` — switch **plus** a popup menu, `CustomReminderAction { edit, delete }` (`:141-152`) |
| Edit | none — the item is `static const` (label, frequency, tracking type, care subtype all fixed in code) | `CustomReminderFormSheet`: label, rhythm, interval, care subtype |
| Remove | none — the only off is the switch (`enabled=false`, still visible) | `CustomRemindersNotifier.remove`: deletes the `custom_reminders` row **and its settings row**, invalidates `reminderSettingsProvider` |

Preset ids are stable keys — the doc comment on `ReminderItem.id` says so explicitly (they index
`reminder_settings` and `reminder_dismissals`, « must never change ») — so a preset cannot be edited
or removed "for real": its overrides and its removal must live in **data**, and the natural home is
the per-(baby, item) row the switches already read and write (`reminder_settings`: `baby_id` +
`item_id` + `enabled` — `app_db.dart:60-70`; created at the v8 migration `:248-255` as
`(item_id PRIMARY KEY, enabled)` and **rebuilt to the composite `(baby_id, item_id)` pk at v11**
`:284-299`, which is the shape this ticket extends).

**Storage (plan with B30, one migration):** the row grows nullable override columns alongside B30's
`time` — at minimum `label TEXT NULL` and a frequency encoding reusing the existing codec
(`reminders_repository_impl.dart:273` `_encodeFrequency` → `(code, intervalDays)`, the same columns
`custom_reminders` carries), **plus the removal state** (a `removed` flag or a three-valued state —
shape at the plan). Effective item = preset overridden by its row; `NULL` everywhere = today's
behaviour, so existing installs are untouched.

**Single-source invariant (the B31 lesson, stated once more):** `dynamicRemindersProvider` (the
settings screen, the home list) and the scheduler's `_itemsForScope` (the OS plan) must consume the
**same overridden items** — the override function must sit below both, settings map read included.
Today that holds for **item existence only**: `reminderItemsFor` (`reminder_item.dart:124-126`) is
genuinely called by both sides (`reminder_providers.dart:46-52` and `reminder_scheduler.dart:241-242`).
It does **not** hold for the *enabled* filter, which is duplicated across **four sites in two
different idioms**: `settings[item.id] ?? true` at `reminder_providers.dart:87`,
`reminder_settings_screen.dart:112` and `:147`, and `if (enabled[item.id] == false) continue;` at
`reminder_scheduler.dart:121` — that last one invisible to a grep for `?? true`. The four are
*equivalent today by coincidence*: a missing key is neither `true` nor `false`, so both idioms mean
"on". B6's per-item default breaks the coincidence the moment it lands on fewer than all four sites.
Two item lists that can disagree about a label or a frequency is precisely the defect class B31
shipped and had to self-heal — and this is the same defect already sitting in the table this ticket
proposes to extend, found by reading the read paths instead of the write path.

**Removal is a third state, not `enabled=false`:**

- today `false` means "off but visible and re-enableable" — that is the state B6's decision A needs
  to *show* (a vitamin D off by default must be visible, or a parent cannot find it to switch on);
- "removable" in the owner's request means the row disappears from the list, as a custom's delete
  does;
- therefore the settings row needs a distinct removed/hidden state. Consequences to decide at the
  plan: (i) removal is per-(baby, item) — a second baby sees the preset fresh, which is consistent
  with D6's per-baby scoping; (ii) **how is a removed preset re-added?** — a hidden section on the
  settings screen, or never (re-add = delete & recreate the baby, which B31's delete-flow repair
  makes safe but destructive); (iii) a removed item's OS notifications must be dropped by the same
  plan diff as Part 1's one-shot removal (one mechanism, two callers).

**Export/import (AGENTS.md: the two features move together):** `reminder_settings` already travels
in the backup (v1.3.0: "Notification preferences now live inside the backup"), so the new columns
ride the **export format v5** that B30 already plans — one bump, one importer acceptance, the
importer validates an override frequency with the same tolerant decoder it will use for B30's hour,
and a restored removed-row keeps the row gone.

**UI parity:** preset rows become the custom-tile pattern (switch + `edit`/`remove` menu,
`custom_reminder_tile.dart` is the reference). The edit sheet reuses the form sheet's label +
frequency fields — **not** the care-subtype field: a preset's subtype is what makes D2's
completion-by-event work, and re-pointing `vitamine_k` at another event would decouple the reminder
from the dose that settles it (recommend: not editable; record the call). The frequency field for a
preset edit is where the generic "program an end" surfaces: picking a one-shot for *any* reminder is
Part 2's capability applied by the owner, not just for Vitamin K.

### To do

1. **Part 1 — one-shot, Vitamin K.** New `OneTime` variant + `isDue` (completed → never again) +
   `nextDueAt` + **plan removal** on completion + date label (fr/en/es). `buildForBaby`:
   `OneTime(birthDate + 1 month)` with the B18 clamped rule. The two open decisions are resolved in
   `docs/PLAN-v1.4.0.md`: catch-up over expiry (D-R7) and the profileless fallback keeps its
   `CustomInterval(days: 30)` (D-R10) — write the variant's semantics to those.
2. **Part 2 — the generic "end".** *Scope — owner decision 2026-11-14: all three forms*, delivered
   per `docs/PLAN-v1.4.0.md` D-R5: **one time** (`OneTime` + `frequency_date`), **until a date**
   (`end_date`, inclusive end), **until an age** (`end_age_months`, whole months 0–180, resolved at
   read time against the birthdate so a corrected birthdate moves the end). The carrier is the
   reminder (a derived `endsAt` resolved by the effective-item function), **not** a per-rhythm
   `untilDate` modifier — the sealed `ReminderFrequency` grows only `OneTime`. Mutual exclusivity
   (one-shot / end-date / end-age) is write-strict at the picker and the importer. A past end at
   write time is accepted with a warning (D-R5).
3. **Part 3 — preset overrides + removal, planned with B30.** One schema step (v14): B30's `time` +
   `label` + frequency encoding (+ the D-R5 columns `frequency_date`, `end_date`,
   `end_age_months`) + removed state on `reminder_settings` — eight new columns, the plan's exact
   DDL. One export format (v5) with importer acceptance. One override function consumed by the
   provider **and** the scheduler.
   Preset rows get the custom tile's edit/remove menu. The re-add decision (hidden section?) is a
   plan call with the owner.
4. l10n fr/en/es: the one-shot frequency label, the preset edit sheet, the removed/hidden affordance,
   the vitamin K row subtitle (it no longer says "monthly" after Part 1). Patch notes: vitamin K is
   now a one-shot (noun form, fr/es), without re-deriving the clinical rationale in the store copy.
5. Release-gate pass: the OS-plan removal is the part no widget test can see — seed a completed
   one-shot and a removed preset, inspect the scheduled notifications on both platforms, record it.

### Do not

- Do not change any preset **id**: stable key of `reminder_settings`/`reminder_dismissals`, and B31's
  single-sourcing stands on it.
- Do not "remove" a preset by dropping it from `reminderItemsFor` based on stored state: that is two
  item sources again — removal is a state **on the settings row**, consumed by both the provider and
  the scheduler.
- Do not reuse `enabled=false` as the removal state: B6's opt-in depends on "off but visible"
  staying a visible, re-enableable state.
- Do not split B30's and B33's storage work into two schema v14s in one release: one migration, one
  export v5, one plan.
- Do not invent a second month-addition: the B18 clamped anniversary arithmetic already exists.
- Do not make the one-shot's completion itself write a tracking event, or a tracking event write the
  completion: Vitamin K stays `completionFromEvents` (the recorded dose settles it, exactly as
  today) — the one-shot changes the **cadence**, not D2.
- Do not touch B6's decision (vitamin D opt-in, decision A) in this ticket: same surface, separate
  decision — but plan the settings-row state machine (absent / off / removed, plus per-item default)
  once, for both.
- Do not implement B6's per-item default in the provider alone. The "absent row means on" default is
  read at **four sites in two idioms** (Part 3's invariant section lists them); a partial change is
  green in CI and wrong on the device, because the OS notification plan is computed at
  `reminder_scheduler.dart:121` and not by any provider. If a new baby's vitamin D shows off in the
  app while its notification still fires, that is this gotcha, not a scheduling bug.
---

## B35 — The end-age stepper is four unlabeled buttons; B30's hour is not in the edit panel; the history glyphs mix filled and outlined

**Status:** §1 and §3 resolved on `fix/v1.4.0-ui-legibility` (2026-11-21, owner report against the
released 1.4.0 build: « the buttons to add year, month have no indication » / « the modification of
history filters is ok, but for each line, the icon needed to be outlined too ») · §2 reopened by the
same owner on 2026-11-24 (« I'M TALKING ABOUT CUSTOM NOTIFICATIONS ») — the hour belonged in the
**custom** panel too; closed on `fix/custom-hour-panel-b35` (PR #99) ·
**Cost:** small · **Priority:** medium (one accessibility defect, one reachability defect)

### 1 — The "end at an age" stepper (D-R5) was four unlabeled buttons

`reminder_end_picker.dart` drew four identical `IconButton`s in one `Row` — `− + − +` — with the
current value printed on the line *below* them. The only thing distinguishing a year step from a
month step was `Tooltip(message: '${years}y −')`: a Tooltip does not exist under a finger, the four
strings were hardcoded English inside a widget that ships in fr and es, and a screen reader read
"2y −". Two of the four buttons moved the answer by twelve months.

Restyled to the idiom the app already owns (`duration_picker_dialog.dart:199-215`,
`quantity_picker_inline.dart:399-411`): one labelled row per unit, the value **between** the two
buttons that change it, `remove_circle_outline`/`add_circle_outline`, and a spoken label of
`Années · Incrémenter` (an `IconButton` reads its tooltip aloud, so the unit is in the a11y name).
New arb keys `reminderEndYearsLabel`, `reminderEndMonthsLabel` (fr+en+es in one commit);
`increment`/`decrement` already existed.

**`ReminderEndPicker` had no widget test at all** — neither `test/` nor `integration_test/` mentioned
`_AgeStepper`, which is why this shipped. `reminder_end_picker_test.dart` (6 tests) pins the unit
labels in fr *and* en, that the years row writes twelve months where the months row writes one, the
0 and 180 bounds, and that the English tooltips are gone.

### 2 — B30's hour was on the row but not in the panel that edits the reminder

The preset edit sheet offered a name, a rhythm and an end — and not the hour. `resolveReminderHour()`
and `pickReminderHour()` moved out of `reminder_settings_screen.dart` (they were private there) into
`reminder_hour_control.dart`, because two surfaces must not own two answers to "what hour does this
reminder use". The sheet writes through the two writers that already own
`reminder_settings.time` (`setItemTime` / `clearItemTime`, both column-scoped upserts) — no new
writer, and the row keeps its own hour line: the affordance was copied, not moved.
The write is immediate, like the row's; the sheet's *Annuler* does not roll it back, because the OS
picker has its own confirm/cancel. The custom-reminder form sheet was at first **not** given the
control: it returns a draft and creates the very row the hour would be written to, so an immediate
write there would break its "nothing is stored until Confirm" contract — and that is why the owner
came back on 2026-11-24 (« I'M TALKING ABOUT CUSTOM NOTIFICATIONS »): the panel that edits a custom
reminder still had no hour. The requirement wins; the contract stands. The hour now travels **in the
draft** (`timeOfDay` + `timeChanged`) and the screen writes it after the reminder exists, on
`setEndById`'s second-write shape, through a new id-addressed `setTimeById` that `setTime` itself
now delegates to — one writer for the column, and an untouched panel rewrites nothing.
Covered by `the edit sheet of a preset reminder carries its hour (B30)` — the preset sheet had zero
tests before (`showPresetReminderEditSheet` appeared in no test file) — and, for the custom path
(2026-11-24, PR #99), by `the edit panel of a custom reminder carries its hour (B35)`,
`the hour picked in the custom edit panel is stored on confirm (B35)` and the sheet-level
`a confirm without touching it rewrites nothing`; also asserted on the device, inside the open
panel, on `Small_Phone` (`/tmp/b35_pose3_custom_sheet.png`).

### 3 — Solid glyphs in one screen, outlined in another

`TrackingType.icon` is a mixed set (`lunch_dining`, `favorite`, `nightlight` filled;
`water_drop_outlined` outlined), so the history list drew solid glyphs in a tinted disc while the
filter pills wore no glyph at all. Added `TrackingTypeListIcon.listIcon` and
`HistoryFilterIcon.pillIcon`, both outlined; the home grid stays on the filled set, because B29
measured those buttons into the live store screenshots.

**Two traps, both measured on device rather than reasoned about:**

- `Icons.favorite_outlined` (codepoint `0xf04b`) renders as a **solid** heart in the Material font
  this Flutter ships — seen on `Small_Phone` after the change was built and installed, while
  `lunch_dining_outlined` and `nightlight_outlined` rendered correctly outlined. An `_outlined` name
  is not a promise about the glyph. `favorite_border` (`0xe25c`) is the outline and is what the
  mapping uses.
- A `FilterChip` paints its checkmark **over** its avatar when selected: the same screenshot showed
  the tick drawn on top of the burger. `showCheckmark: false`; selection stays where B29 put it (the
  fill, under the accent border), and a test asserts a selected pill still carries its glyph.

**Deliberate exception:** the diaper row keeps its filled drop, because inside the drop family
*filled versus outlined is the pipi/caca distinction* (`water_drop_outlined` versus `water_drop`) —
outlining that line would draw the pipi glyph for a caca. `pipi and caca are never the same glyph`
asserts it, so the exception cannot rot into an accident. « Tous » and « Mesures » wear no glyph for
the reason B7 already gives for their missing accent: they are not one type.

**Verified on `Small_Phone` (720×1280), 2026-11-21:** the stepper in French (two years + three
months → « 27 mois » and « Jusqu'à 27 mois — 20/01/2029 », the past-end warning clearing as the value
moved), the hour line inside the edit sheet writing `À 09:00` onto the row behind it while another
reminder went on inheriting `À 09:00 (par défaut)`, the outlined heart/burger/crescent/ruler beside
the still-filled home buttons, and both themes.
