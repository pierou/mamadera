# PLAN — Phase B: LAN peer-to-peer sync (opt-in, shared key)

Status: **drafted 2026-12-06 — decisions OPEN, to be resolved by the owner before any code** ·
Opened against `release/v1.5.0` @ `e18ec2f` (1.5.0+18, schema v15, export format 6).
Mandate: **the B3 gate is open** — owner signature 2026-12-06 (`AGENTS.md` summary + Local-only row,
README Explicit exit/entry rows, `docs/BACKLOG.md` B3 status). The owner's three design calls of that
day are recorded here as **D-B1, D-B3, D-B5** and are decided; the transport stack, the wire format,
the merge trigger and the release placement are **not**, and are the point of the next session.
Upstream design: [`docs/ROADMAP-reminders-and-sync.md`](ROADMAP-reminders-and-sync.md) §6 Phase B —
"Bonjour discovery + local-network permission + pairing that exchanges a shared key … a deliberate
amendment to the mandate … needs a consent screen a parent cannot miss, plus a re-check of the F-Droid
build story." Phase A shipped first and needed no mandate change (no network); Phase B is transport
only on top of it.

---

## 0. Verified state (release/v1.5.0, 2026-12-06)

The facts this design rests on, all read from the tree on the day the gate opened:

1. **The merge core is transport-agnostic and already shipped.** `computeMerge()`
   (`lib/features/import/domain/merge/compute_merge.dart:94`) takes `(LocalRows local, ParsedExport
   file, Map<String,String> profileAliases)` and returns a pure `MergePlan` — no Flutter, no IO, no DB.
   `MergeRepository` (`lib/features/import/domain/repositories/merge_repository.dart:112`) applies it.
   **Phase B does not write merge logic.** It feeds the same core from a socket instead of a file.
2. **The merge is identity-based, not semantic.** Union by row UUID, latest `updated_at` wins, tie →
   local wins and is counted (`compute_merge.dart` Rules 1–6). Phase A §1 leftovers are still open and
   stay out of Phase B: semantic dedup, profile-deletion propagation, `app_settings` merging,
   automatic merging.
3. **Notes are the only encrypted field, and they are AES-GCM under a per-device master key.**
   `EncryptionService` (`lib/core/services/encryption_service.dart`) generates a 32-byte key into
   `flutter_secure_storage` (Keychain / Keystore) with an in-memory fallback on desktop. Encryption is
   applied at the repository layer on `notes` only (`tracking_repository_impl.dart`,
   `measurement_repository_impl.dart`, `history_repository_impl.dart`, import restore inserts).
4. **The export document DECRYPTS notes to plaintext JSON** — `export_repository.dart` dartdoc:
   "notes come out DECRYPTED: a backup the recipient (the user) cannot read is no backup". Eight tables
   are counted (`ExportCounts`), no key, no preferences, no device identifier ever appears.
   **This is the load-bearing fact for D-B2**: the document that Phase A shares is plaintext by design,
   so a LAN transport cannot reuse it as-is without either carrying plaintext or re-encrypting.
5. **There is no network surface anywhere today.** `pubspec.yaml` has no socket, mDNS, multicast or
   crypto-transport dependency. `ios/Runner/Info.plist` carries **no** `NSLocalNetworkUsageDescription`
   and no `NSBonjourServices`. `android/app/src/main/AndroidManifest.xml` carries only
   `POST_NOTIFICATIONS` and `USE_EXACT_ALARM` — no local-network or nearby-devices permission.
6. **No sync UI exists.** Screens are home, history, growth, menu, feedback, info, terms, patch notes,
   reminder settings (`lib/features/*/presentation/screens/`). There is no Options/Settings screen:
   the closest thing is `reminder_settings_screen.dart`, and the menu tile that opens it is
   `menu_screen.dart:111-119`. The consent screen has no home yet — it is new UI, not a new section
   of an existing one.
7. **Permissions precedent exists.** `flutter_local_notifications` is requested only when the user
   opts in (`pubspec.yaml` comment, item 12). Phase B's permissions follow the same rule: never
   requested at launch, only at the moment the feature is switched on.
8. **Schema and format are at their newest steps**: drift v15, `exportFormatVersion` 6, importer
   `_supportedFormatVersion` 6, and the importer refuses a document whose `databaseSchemaVersion`
   exceeds `AppDatabase.schemaVersion`. Any Phase B payload is a NEW format, not a change to 6.

---

## 1. Scope

**In:** opt-in LAN peer discovery; a pairing ceremony that exchanges a shared key; an encrypted
payload transport; a consent screen in Options at activation; pairing management (see, revoke,
re-pair); delivery of a peer's document into the existing merge path.

**Out, deliberately:**
- **Any server, relay, internet path or cloud** — Phase C, parked (ROADMAP §6, re-decidable not closed).
- **Automatic/background sync.** Off by default and never automatic was the owner's phrasing of the
  mandate amendment; a background listener is a different promise and needs its own decision.
- **Semantic merge upgrades** (dedup, `app_settings` merge, profile-deletion propagation) — Phase A §1.
- **Multi-peer / group sync.** One pair at a time is the smallest honest thing; N peers multiply the
  key and revocation story for no parent need.
- **F-Droid build story** — deferred by the owner 2026-12-06 as its own decision (D-B5).

---

## 2. Decisions

### D-B1 — Shared key exchanged at pairing (DECIDED, owner 2026-12-06)
The wire carries ciphertext only. A random 256-bit key is generated on one device, exchanged during
the pairing ceremony, and used to AES-GCM-wrap the sync payload. The at-rest master key
(`mamadera_master_key`, Keychain/Keystore) never leaves the device.

Consequences the owner accepted when signing (recorded so nobody re-litigates them silently):
- The **pairing ceremony is the security boundary.** mDNS discovery is cleartext by necessity — that
  is how devices find each other — so discovery leaks *existence*, never content. If the pairing
  channel can be MITM'd, the shared key can be MITM'd: verification (D-B3) is not polish, it is the
  thing that makes the key worth anything.
- **Endpoint trust is not solved.** Anyone holding a paired, unlocked phone reads everything, wire or
  no wire. Same limit as today's keystore model; sync widens the blast radius from one device to two.
- **Key lifecycle becomes ours** (D-B4): reset or reinstall on one device orphans the key → re-pair or
  silent split-brain until a behaviour is chosen.
- **Hand-rolled crypto.** No Flutter LAN-sync package exists; this is mDNS + socket + cipher glue
  (candidate stack in D-B6), each line reviewed as privacy surface.

### D-B2 — Wire format: a NEW envelope, never export format 6 (OPEN)
Format 6 decrypts notes (fact 4). Three options, and the choice changes what "sync" means:
- **(a) Ciphertext-only envelope.** Wrap the *encrypted* row values as stored. Notes never decrypt
  on the wire and never re-encrypt on arrival — but the payload is no longer a readable backup, so
  sync and export become two different documents and the merge needs a second parser.
- **(b) Decrypt-then-wrap.** Build format 6 in memory, encrypt the whole document with the shared key.
  One parser, the merge core untouched, and the plaintext exists in memory only — the same claim the
  importer already makes ("its plaintext notes live only in memory", README Explicit entry).
- **(c) Plaintext on the LAN.** Rejected by D-B1.

Recommendation: **(b)** — it reuses the shipped merge path and the shipped privacy claim, and the
memory-only plaintext is already the house position. Needs the owner's yes.

### D-B3 — Pairing verification: short code or fingerprint (OPEN)
The ceremony needs a way for a parent to tell "this is my other phone" from "this is the neighbour".
Candidates: 6-digit code shown on one device and typed on the other; or a fingerprint (first bytes of
a hash of the exchanged public material) read aloud; or QR. Whatever is chosen must survive a
distrusted-network scenario and be describable in one sentence in the consent screen.

### D-B4 — Key lifecycle: expiry, rotation, revocation, re-pair (OPEN)
Decide: does a pairing expire (and after how long), can it be rotated without re-entering data, what
happens to the peer list when a device is factory-reset, and does a revoked peer keep its rows.
Smallest honest answer is probably: no expiry, manual revoke, re-pair replaces the key, and a reset
device simply re-pairs from scratch.

### D-B5 — F-Droid story (DEFERRED by owner 2026-12-06 — its decision, not this plan's)
The wait has a consequence worth writing down while it is cheap: **the moment LAN code lands on
`develop`, the reproducible build publishes it to F-Droid users** while the store listings stay
deferred. So either the code waits on a branch until the story is decided, or the story is "same app,
new permission" in the MR. Flagged, not decided.

### D-B6 — Transport stack (OPEN)
Nothing in the tree today (fact 5). Candidates, to be weighed against maintenance and the F-Droid
review surface: `network_info_plus` + a raw `Socket`/`SecureSocket`; `nsd`/`network_info_plus` for
mDNS; `crypto`/`cryptography` for the AEAD. The plan should name one and say why, then stop.

### D-B7 — Release placement and version (OPEN)
Phase B is not a schema step (no new table is strictly required — see D-B8), so it is not forced into
its own schema release. Candidates: ride the next content release, or its own. Version unassigned.

### D-B8 — Does the peer table need a schema step? (OPEN)
Pairings (peer id, public material, label, last-seen, revoked) and the shared key need a home.
`flutter_secure_storage` holds the key; a drift table would hold the peer list and would be exported
by `ExportCounts` unless deliberately excluded — **a peer list inside a backup file is a new privacy
question** (it leaks that two devices ever met). Recommendation: keep pairings out of the export
document entirely, and decide table-vs-secure-storage on that basis.

---

## 3. The consent screen (owner direction 2026-12-06: in Options, at activation)

There is no Options screen (fact 6), so this is new UI. The owner's phrasing: the consent belongs
**in Options, when activating the sync** — i.e. the feature is off, the screen explains what turning
it on means, and nothing is discovered or transmitted until the parent presses the switch.

Non-negotiables carried from ROADMAP §6 and the mandate:
- The screen states, in the parent's words: what leaves the device, to whom (a device on the same
  network they choose), that it is off by default, and that turning it off stops it.
- Permissions (`NSLocalNetworkUsageDescription` / Android local-network or nearby-devices) are
  requested **at that moment only** — the `flutter_local_notifications` precedent (fact 7).
- The screen is reachable again to revoke (D-B4) and to see who is paired.
- fr/en/es product strings from day one; `assets/patch_notes` and the store package follow the
  release, not the branch.

---

## 4. Test matrix (sketch — to be finished when D-B2/B6 land)

- Unit: pairing key derivation, AEAD round trip, tamper detection (wrong key → reject, not silent).
- Unit: merge fed from a peer payload produces the same `MergePlan` as the same document fed from a
  file — **the equivalence test is the one that proves Phase B added no merge behaviour.**
- Widget: consent screen gating (nothing transmits before activation), revoke path, empty peer list.
- Integration: two emulators on one network — discover, pair, sync, verify row equality; then
  kill-one-device-mid-transfer and assert the transaction is all-or-nothing.
- Privacy regression: assert no socket is opened while the feature is off; assert the peer list never
  appears in an export document (D-B8).

---

## 5. Release gate (AGENTS.md, non-negotiable)

Same as every release: emulator pass before the PR — migration path on a device that has old data,
screenshots of every touched screen on `Small_Phone` and a normal one, the manual entry path,
`make store-check`, `make emu-down` at the end. Phase B touches the consent screen and pairing UI, so
both are captured; the merge itself is already gated by 1.5.0's legs (`f526d93`, `c013dba`).

---

## 6. Do not

- Do not open a socket, add a dependency or write a spike before D-B2, D-B3, D-B6 and D-B7 are
  resolved. The gate is open; the plan is not.
- Do not put the peer list or the shared key in an export document (D-B8).
- Do not add background or automatic sync (out of scope, §1).
- Do not reuse export format 6 as the wire format (D-B2 — it is a plaintext document by design).
- Do not let the F-Droid wait become a silent one: the code landing on `develop` publishes it (D-B5).

---

## 7. Work breakdown (sizing, to be refined once D-B2/B6 are chosen)

| # | Item | Size | Blocked by |
|---|---|---|---|
| B1 | Resolve D-B2, D-B3, D-B4, D-B6, D-B7, D-B8 with the owner | S | — |
| B2 | Consent screen + Options home, fr/en/es, permission request at activation | M | B1 |
| B3 | Pairing ceremony (discovery, verification, key exchange, storage) | L | B1 |
| B4 | Encrypted transport + peer payload into `computeMerge` | M | B2, B3 |
| B5 | Pairing management UI (list, revoke, re-pair) | M | B3 |
| B6 | Test matrix §4, including the file-vs-peer merge equivalence test | M | B4 |
| B7 | Emulator pass: two devices, pair, sync, kill mid-transfer | M | B6 |
| B8 | F-Droid story (owner) + store package for the release that carries it | S | B7, D-B5 |