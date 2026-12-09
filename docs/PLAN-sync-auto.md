# PLAN — Phase B.5: the merge trigger — opt-in automatic sync

Status: **APPROVED and IMPLEMENTED on `feat/auto-sync` (2026-12-08).** D-AT1, D-AT2, D-AT4
resolved by owner signature 2026-12-08 (recommendations as written); D-AT3 decided the same day.
One correction recorded below (fact 1) while verifying the tree for the build — and one more found
*by* the build: a drift custom statement's watch does not re-run at all unless the dependency set
is declared (`readsFrom`); the reader declares it and the test pins it.

Opened 2026-12-08, on `develop` @ `b0c3ac1` (post-#109), one day after Phase B merged.

---

## 0. The question this answers

Today a sync happens exactly one way: a parent opens Menu → Sync and presses the button
(`sync_screen.dart` `_sync()`). The exchange is encrypted and idempotent, but the *trigger* is
always a human. The question — "does it sync on every event?" — has a two-part answer this plan
must keep honest:

1. **Platform truth:** neither iOS nor Android lets this app hold a LAN socket in the background.
   Sockets die on suspend; iOS local-network access is a foreground permission story; Android Doze
   kills the multicast listener. **True background sync does not exist for this app without a push
   server — and a push server is Phase C, parked, and would contradict the mandate.** Any plan that
   claims otherwise is lying to a parent about what "automatic" means.
2. **What is achievable:** *opportunistic* sync — when both phones have the app open (or one
   resumes into an open session window), are on the same Wi-Fi, and the owner has opted in. A
   feeding logged on phone A reaches phone B within seconds-to-minutes *while both are in use*,
   and anything missed catches up on the next app open. That is the whole honest promise.

## 1. Verified state (read 2026-12-08, do not re-derive)

1. **The session is transport-complete and idempotent.** The merge is LWW-union and re-running it
   writes zero rows (`PLAN-sync-phase-a.md` §merge: "idempotent re-run = 0 writes"), so
   over-triggering is safe in outcomes. **Correction 2026-12-08 (build session):** `SessionNothingNew`
   exists in the state machine (`sync_session.dart:87`) but **no code path emits it** — the session
   always exchanges the whole document. Over-triggering is therefore not cheap: the staleness gate
   (§D-AT6) must query the database, it cannot lean on the session to say "nothing to do".
2. **`PeerPairing.lastSyncUtc` is stamped on document arrival, not on merge**
   (`sync_providers.dart:321-324`, deliberate: "whether the parent then merges the document is
   their decision, not part of the transfer"). Any staleness gate built on it must know this.
3. **The arrived document lives only in the controller's memory** (`FlowPeerReady.documentJson`).
   If the app dies before the parent reviews, the document is gone from this phone — the rows are
   safe on the peer, but the review queue is not persistent. Pre-existing Phase B behaviour; this
   plan must not make it worse, and §D-AT6 records the interaction.
4. **The consent switch already lives in secure storage, owned by the pairing repository:**
   `mamadera_sync_enabled` (`pairing_repository_impl.dart:37`), off on unreadable, one JSON value
   per concern. A second flag belongs beside it, same store, same owner.
5. **The app has exactly one lifecycle observer** — `ReminderLifecycleSyncWidget`
   (`reminder_lifecycle_sync.dart`, verified there 2026-10-26), wrapping the tree, syncing on every
   `resumed`. A resume-triggered auto-sync either extends that pattern or adds a second observer
   widget in the sync feature; it must not fork the reminder one (architecture ratchet:
   cross-feature presentation imports are counted).
6. **Deterministic host selection already exists** (`repository.shouldHost(peer, identity)`): both
   phones compute the same answer from the two device ids. Auto-sync needs no new negotiation —
   the side that should host dials, the other browses.
7. **Insert points are single chokepoints per feature**: `TrackingRepositoryImpl.insertEvent`
   (`tracking_repository_impl.dart:59`), plus the measurement and history repositories. A feeding
   burst is *several* `insertEvent` calls in minutes (start/stop, multi-side), which is the argument
   for debouncing rather than a session per insert.
8. **No schema or export-format change is needed.** The flag is secure storage, not a table: drift
   stays v15, export format stays 6, no migration, no importer version bump. This is a
   presentation + data-layer-feature plan, not a schema plan.

## 2. Decisions

### D-AT1 — Trigger shape (RESOLVED — (b)+(c), owner 2026-12-08)

- **(a) Session per insert.** Rejected: a feeding burst is several inserts; each session is an
  mDNS browse + handshake + full-document exchange. Idempotent, but churny and battery-noisy for
  zero gain over (b).
- **(b) Debounced opportunistic sync (RECOMMENDED).** A local change (any insert in tracking,
  measurement, or history repositories) arms a timer — one minute of quiet, then: if auto is on, a
  paired peer exists, and the peer is reachable, run one session. Re-armed by every further insert;
  max one attempt per arm.
- **(c) Catch-up on app open/resume (RECOMMENDED, with b).** On cold start and every `resumed`, if
  the staleness gate (§D-AT6) says this phone has rows newer than the last exchange, attempt one
  session. This is what makes "automatic" true for the common case — the other parent opens the app
  in the evening and the day's feedings are already there.
- **(d) Never.** The status quo. Recorded so the option stays visible.

(b)+(c) is the recommendation: per-event *feels* like (a) to a parent watching two phones, without
the per-event cost.

### D-AT2 — Does auto-sync also auto-merge? (RESOLVED — (a), owner 2026-12-08)

- **(a) Transport auto, review manual (RECOMMENDED).** The session runs unattended; the arrived
  document raises the same shipped review dialog the button-triggered flow ends in — when the
  parent is looking at the phone. The human checkpoint on the database survives; the privacy
  contract ("data lands on a device only after a human says so") is untouched.
- **(b) Full auto-merge.** LWW-union applied silently. Removes the checkpoint that makes the
  feature defensible, and turns every peer bug into silent data movement on two family phones.
  Not recommended at this stage; if ever decided, it is its own mandate line and its own plan.

Under (a), "automatic" must be worded carefully in every surface: automatic *exchange*,
manual *merge*.

### D-AT3 — The switch: where it lives (DECIDED — owner 2026-12-08)

The auto-sync toggle lives **in the sync settings** — the Options → Sync section where the master
consent already lives — not buried elsewhere, not per-peer. Owner's words: *"that switch should be
in those settings too."*

Shape:

- Second flag beside the master one in `flutter_secure_storage`, same owner, same one-JSON-per-
  concern rule: `mamadera_sync_auto_enabled`, **off by default**, treated as off when unreadable
  (the master flag's own failure mode, `pairing_repository_impl.dart:51-55`).
- Visible only while sync is enabled; disappears (and the flag is force-cleared) when the master
  consent goes off — same rule as `disableAndReset`: a switch that keeps state after its feature is
  off is a switch that lies.
- A `SwitchListTile` in the sync screen's enabled state, under the pairing list, labelled to say
  what it does and when: automatic exchange *while both phones are in use*, on the same Wi-Fi;
  never in the background. FR/ES/EN l10n keys.
- One switch for the feature, not per peer: Phase B is one pair at a time (§Out), so per-peer auto
  has no referent yet.

### D-AT4 — Failure and quiet policy (RESOLVED — (a), owner 2026-12-08)

- **(a) Silent (RECOMMENDED).** Auto sessions fail without interruption: no toast, no dialog, no
  badge on failure. The peer tile keeps showing « last synced »; the next arm retries. A parent
  chasing a sleeping phone should not get a crash-report-shaped UX.
- **(b) Persistent error badge.** Surfaces problems faster; trains parents to ignore badges.
- Manual (button) sessions keep today's behaviour exactly — all error surfaces stay where they are.

### D-AT5 — Lifecycle wiring (mechanical, follows D-AT1c)

New `ConsumerStatefulWidget` observer in the sync presentation layer (same shape as
`ReminderLifecycleSyncWidget`, own feature so the ratchet's layer rules stay clean), added to the
tree in `main.dart` beside it. On `resumed` + first frame: run the staleness gate, attempt one
session if it passes. The debounce timer (D-AT1b) lives in a sync-feature `Notifier`, armed from
the repository insert path via a repository-level callback or provider — decided at implementation
time against the ratchet (data layer must not import presentation; the scheduler is presentation
and the repositories notify through an injected hook).

### D-AT6 — Staleness gate and the unmerged-document interaction (mechanical constraint)

Trigger only when: auto flag on ∧ master consent on ∧ ≥1 pairing ∧ the sync feature's session
controller is idle ∧ local rows exist with `updated_at` > `lastSyncUtc` for that peer.

Recorded consequence of verified fact 2+3: if a document arrived but the parent never merged it,
`lastSyncUtc` has already advanced — auto-sync will **not** re-fetch it, and the unmerged document
is gone on app restart. That is today's behaviour with the button too (the review dialog is
in-memory only); auto-sync must not pretend to fix it. If the owner wants durable review queues,
that is a Phase A import concern, a separate decision — flagged here so nobody discovers it by
accident in review.

### D-AT7 — Mandate and docs (follows D-AT1/2, owner signature required at approval)

- `AGENTS.md` Local-only row: "never automatic" → amended to "automatic exchange is opt-in behind
  a second switch, off by default; merge stays manual" (wording per D-AT2a).
- `README.md` Explicit exit/entry rows: same amendment, parent-language.
- `docs/BACKLOG.md` B3: status note.
- `docs/ROADMAP-reminders-and-sync.md` §6: Phase B.5 line.
- Consent screen text: unchanged if D-AT2(a) — the ceremony parent saw at pairing already covers
  what auto does. If D-AT2(b) were ever chosen, the consent screen is re-written from scratch.

## 3. Out of scope

- **True background sync** — no honest implementation exists (§0.1). Not "later"; not without a
  server, which is Phase C, parked.
- **Multi-peer auto-sync** — one pair at a time is Phase B's shape; revisit with the feature.
- **Semantic merge upgrades, durable review queue** — Phase A §1.
- **Schema/export changes** — none (§1.8).

## 4. Test matrix (what "done" looks like)

| Layer | Test | Pins |
|---|---|---|
| data | flag store test | auto flag default off; unreadable ⇒ off; master off force-clears it |
| presentation | debounce notifier test | burst of inserts ⇒ one attempt; quiet ⇒ one attempt; re-arm |
| presentation | staleness gate test | no pairing / idle-busy / nothing-newer ⇒ no session; newer rows ⇒ one |
| presentation | widget test | switch hidden when sync disabled; FR/ES/EN labels render |
| session | rig test (reuses `memory_pipe.dart` / `session_rig.dart`) | auto-triggered exchange reaches the review queue with the document, nothing written without it |
| privacy | extend `peer_list_never_exported_test.dart` | the new flag never enters the export document |
| emulator gate | release gate as always | manual entry path: log a feeding on phone A (two AVDs or device+emulator), open phone B, watch it arrive *without touching the sync button*; then kill B before review, reopen, confirm the §D-AT6 behaviour matches what this plan records |

No migration test needed (§1.8). Coverage floor and all CI gates as always.

## 5. Release placement

Smallest honest cut: the flag + scheduler + gate behind D-AT1(b)/(c), D-AT2(a), D-AT4(a), all off
by default — a release whose default behaviour is byte-identical to today, with the feature a parent
can find and turn on. Lands after Phase B's own release gate (§5 of that plan: emulator pass,
F-Droid MR), on its own branch off `develop` per the branch flow.