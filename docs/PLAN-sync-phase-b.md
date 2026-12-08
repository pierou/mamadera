# PLAN — Phase B: LAN peer-to-peer sync (opt-in, shared key)

Status: **IMPLEMENTED on `feat/lan-sync` (2026-12-07) — every decision below is RESOLVED; the
owner approved the recommended bundle the same day ("go"), and D-B5 came back to scope ("put back in
fdroid")** · Opened against `release/v1.5.0` @ `e18ec2f` (1.5.0+18, schema v15, export format 6).
The implementation record for each decision sits under its heading; what is *not* done is the
release gate (§5): the emulator pass and the F-Droid MR update.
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
- **F-Droid build story** — ~~deferred~~ **back in scope, owner 2026-12-07** (D-B5, resolved).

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

### D-B2 — Wire format: a NEW envelope, never export format 6 (RESOLVED — (b), owner 2026-12-07)

**Implemented as (b).** `SyncEnvelope` (`lib/features/sync/domain/crypto/sync_envelope.dart`) builds
format 6 in memory, seals the whole document with AES-256-GCM under the pairing-derived document key,
and the joiner opens it *before* the document reaches `parseExport` — one parser, the merge core
untouched, plaintext in memory only, exactly the claim the importer already makes. Every header field
(version, sender id, timestamp, byte count) is inside the AAD: `sync_envelope_test.dart` edits each
one and asserts the envelope refuses to open.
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

### D-B3 — Pairing verification: short code or fingerprint (RESOLVED — displayed SAS + commitment)

**Implemented: a six-digit code displayed on both phones and confirmed by both parents — never typed.**
A typed code would look exactly like the attack it exists to detect, and 3 a.m. is the design's own
target moment. Two things make the comparison worth anything, and the first review pass found the
second one missing:

1. **The code is bound to the session.** `SyncKeySet.shortCode` is an HMAC of the transcript
   (both device ids, both nonces, both ephemeral points), so a relay cannot present the same code to
   two different sessions.
2. **Commit-then-reveal.** The original design revealed each hello in the clear *before* either side
   had committed to it, which let an on-path attacker grind its own nonce until the code it computed
   for B equalled the code A was already showing — 10^6 hashes on a laptop, not one guess in a
   million, and both parents would see a match. Now each side publishes
   `SHA-256(commit ‖ id ‖ nonce ‖ pubkey)` **first** (`helloCommitment`, `sync_keys.dart`); finding a
   hello that matches a published commitment means finding a second pre-image of SHA-256. The consent
   screen's sentence ("that is what stops a stranger's phone from slipping in between you") is now
   paid for. `sync_commitment_test.dart` attacks exactly this and asserts both screens die before a
   code is shown.
The ceremony needs a way for a parent to tell "this is my other phone" from "this is the neighbour".
Candidates: 6-digit code shown on one device and typed on the other; or a fingerprint (first bytes of
a hash of the exchanged public material) read aloud; or QR. Whatever is chosen must survive a
distrusted-network scenario and be describable in one sentence in the consent screen.

### D-B4 — Key lifecycle: expiry, rotation, revocation, re-pair (RESOLVED — the smallest honest answer)

No expiry. Manual revoke (the screen asks « Oublier {label} ? » first). Re-pair replaces the key —
`savePairing` overwrites, which is the documented behaviour, not a leak: with D-B3's commitment an
attacker cannot reach `savePairing` claiming an id without breaking SHA-256. A factory-reset device
simply re-pairs from scratch; the orphaned key on the other phone stays until that parent revokes it.
**Turning the feature off forgets every pairing at once** (`disableAndReset`): a switch that left
pairing keys behind would keep a device able to authenticate to a network it opted out of, and a
parent turning this off is usually doing it for a reason involving a device they no longer control.
Decide: does a pairing expire (and after how long), can it be rotated without re-entering data, what
happens to the peer list when a device is factory-reset, and does a revoked peer keep its rows.
Smallest honest answer is probably: no expiry, manual revoke, re-pair replaces the key, and a reset
device simply re-pairs from scratch.

### D-B5 — F-Droid story (RESOLVED — back in scope, owner 2026-12-07: "put back in fdroid")
The deferral of 2026-12-06 is lifted. F-Droid stays a distribution channel, so the story is the
second one the plan flagged: **"same app, new permission" in the MR.** The consequence it warned
about is now the plan: the moment this lands on `develop`, the reproducible build publishes it, so
the v1.5.0 MR (`docs/fdroiddata/README.md`, currently !53740 at v1.4.0/build 17) carries the new
permissions — `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`,
`CHANGE_WIFI_MULTICAST_STATE` — with the consent story pointed at the in-app screen, and
`changelogs/18.txt` (all three locales) names the feature. Reproducibility is untouched: no new
dependency, no build-script change, `pubspec.lock` adds nothing (`crypto` and `pointycastle` were
already in the tree).

### D-B6 — Transport stack (RESOLVED — zero new dependencies)

**No new package.** Discovery is a private UDP announce-and-sweep on a port this app owns
(`beacon_discovery.dart`, D-B10): the beacon carries `{wire, version, per-window token, tcp port}` —
no device id, no label, no app version — so a passive listener on the network learns that *a*
Mamadera is somewhere, and nothing else. The socket is `dart:io` TCP with `NodeSocket`/
`SO_REUSEADDR` as the transport needs; the AEAD is `pointycastle`'s GCMBlockCipher (already a
dependency through `encrypt`); HKDF-SHA256 is implemented from the RFC 5869 vectors
(`hkdf_test.dart` pins them and cross-checks against pointycastle's own Hkdf). Rejected alternatives:
`nsd`/mDNS (native code, an F-Droid review surface, and `NSBonjourServices` would have to be
declared for a service the app does not register), `network_info_plus` (interface enumeration is
available from `dart:io`). Android's idle-mode multicast drop is handled by the platform's own
reference-counted `WIFI_MULTICAST_LOCK` through a four-line method channel
(`android_multicast_lock.dart`), held only for the discovery window.
Nothing in the tree today (fact 5). Candidates, to be weighed against maintenance and the F-Droid
review surface: `network_info_plus` + a raw `Socket`/`SecureSocket`; `nsd`/`network_info_plus` for
mDNS; `crypto`/`cryptography` for the AEAD. The plan should name one and say why, then stop.

### D-B7 — Release placement and version (RESOLVED — 1.5.0, owner 2026-12-07)
Phase B rides **1.5.0** ("for the 1.5.0"), the release the merge work already landed in. It is not a
schema step (D-B8), so no migration rides with it. Consequences accepted with the placement: the
store descriptions and the patch notes stop saying "the only way data leaves the device is the JSON
export" — amended in `store/source/en/`, `fastlane/metadata/android/*/full_description.txt` and
`assets/patch_notes/*/1.5.0`, and the fr/es store prose regenerates with `make store-prose` at the
release cut, never by hand on the branch.

### D-B8 — Does the peer table need a schema step? (RESOLVED — no; secure storage, and a test pins it)

**No drift table.** Pairings (device id, label, sync key, last-synced), the device identity and the
consent flag live in `flutter_secure_storage` (`pairing_repository_impl.dart`). The plan's own
reasoning decided it: a peer list inside a backup file leaks that two devices ever met, and a
pairing *key* inside an export file is a different object from a baby's notes — it is the thing that
lets a stranger read every future one. `peer_list_never_exported_test.dart` pins the boundary from
both sides: the export document's sections are exactly the known set, the schema holds no table a
peer list could live in, and a canary pairing does not change the export by one byte.

### D-B9 — What forward secrecy this design actually has (RECORDED 2026-12-07, after review)

The first review pass caught the code claiming more than it had: a docstring pointed at a "D-B9"
that did not exist, and the forward-secrecy sentence it pointed to was half true. Recorded here,
because the claim belongs in a decision document and not in a comment:

- **Recorded *sync* sessions survive the loss of the pairing key.** Each sync folds a fresh ephemeral
  P-256 secret into the key material together with the stored key, so an attacker holding only the
  stored key cannot open a recorded session — the ephemeral scalar is gone from every phone that was
  in it.
- **A recorded *pairing* session is the exception, and the exception is asymmetric:** pairing mints
  the long-term key from material that session exchanged, so a recorded pairing session plus *either*
  party's ephemeral scalar retroactively endangers the pairing key and every session after it.
  Neither half alone is enough. This is inherent to a symmetric-credential design without static-DH
  signatures, and it is why the pairing window is three minutes and the throttle exists — not a
  reason to pretend the key is invulnerable.
- **"Never stored" is not "never retained."** PointyCastle's scalars are `BigInt`s; Dart cannot
  erase them. `EphemeralKeyPair.destroy` and the session's zeroing of the ECDH secret and IKM are
  best effort, stated as such in the code — heap recovery is the residual risk, and it is the same
  residual risk the at-rest master key already carries.
- **The code's security is the commitment, not the 10^6 space** (see D-B3). A 20-bit SAS with no
  commitment is a grindable nuisance; with commit-then-reveal it is a second-pre-image problem.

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

## 4. Test matrix (every line implemented 2026-12-07 — file names are the record)

- Unit: pairing key derivation, AEAD round trip, tamper detection (wrong key → reject, not silent).
  → `test/features/sync/domain/crypto/` (hkdf RFC 5869 vectors, sync_keys incl. "whichever side
  dialled", record_layer replay/skip/truncate/flip, sync_envelope every header field inside the tag,
  commitment binding).
- Unit: merge fed from a peer payload produces the same `MergePlan` as the same document fed from a
  file — **the equivalence test is the one that proves Phase B added no merge behaviour.**
  → `peer_document_equivalence_test.dart`: session rig delivers the document byte-identical, both
  doors go through `parseExport`, `computeMerge` plans compared structurally.
- Widget: consent screen gating (nothing transmits before activation), revoke path, empty peer list.
  → `sync_screen_test.dart`: the pairing UI is *absent*, not disabled, while off; the transport sees
  zero calls; activation binds nothing; revoke asks first and forgets; the search lists without
  dialling.
- Integration: two emulators on one network — discover, pair, sync, verify row equality; then
  kill-one-device-mid-transfer and assert the transaction is all-or-nothing.
  → **NOT DONE — the §5 release gate.** The in-memory session tests cover the state machine (incl.
  tampered frames and mid-transfer death); the emulator pass is the part that needs two devices.
- Privacy regression: assert no socket is opened while the feature is off; assert the peer list never
  appears in an export document (D-B8).
  → `sync_repository_guard_test.dart` (asserts on transport call *counters*, not just null returns)
  and `peer_list_never_exported_test.dart` (sections, schema, canary).
- Added after review, not in the original sketch: `sync_rate_limit_test.dart` (the rolling minute,
  through the real state machine), `sync_commitment_test.dart` (the relay that edits a hello after
  committing), `pairing_throttle_test.dart`, `sync_limits_test.dart` (the two ceilings pinned to
  each other).

---

## 5. Release gate (AGENTS.md, non-negotiable)

Same as every release: emulator pass before the PR — migration path on a device that has old data,
screenshots of every touched screen on `Small_Phone` and a normal one, the manual entry path,
`make store-check`, `make emu-down` at the end. Phase B touches the consent screen and pairing UI, so
both are captured; the merge itself is already gated by 1.5.0's legs (`f526d93`, `c013dba`).

### Gate pass of 2026-12-07 — `feat/lan-sync` @ `84f1059`, `Small_Phone` (720×1280)

- **Migration path: not applicable, verified.** The feature adds no table (D-B8):
  `git diff release/v1.5.0..feat/lan-sync -- lib/data/local/` is empty and the schema stays v15.
  The test device held old data (two profiles, events since 29/11) and lost none of it.
- **Screens, all on the smallest target, no overflow:** the menu tile renders in the Danger Zone
  between *Restore from a backup* and *Reset Database*; the consent screen shows all five points,
  the off-note, the enable button and cancel; activation flips the view; the enabled view shows the
  device id truncated to eight characters, the empty-peer line and the two pairing buttons;
  *Search the network* ran a real sweep (logcat: `sync: sweep found 0 device(s)`) and flipped to
  *Search again* with the honest empty-state message.
- **Two-device pairing: not runnable on emulators, recorded as a gap.** Each AVD sits behind its own
  NAT (`10.0.2.15`); the announce beacon does not cross between them, and the joiner dials only a
  discovered endpoint — there is no manual entry, by design. The protocol layer is covered by the 78
  sync tests, including the in-memory rig and the commitment attack; the two-phone ceremony needs two
  real phones and must happen before the v1.5.0 **tag**, not before the PR.
- **Manual entry path:** the feature adds none (pairing is taps; the merge review reuses the shipped
  Phase A dialog). The Phase A manual path was gated at `f526d93` / `c013dba`.
- **`make store-check` was red after the privacy-claim amendment** — the v1.5.0 package predated the
  source edit. Regenerated with `make store-package` (no network), green. The fr/es descriptions stay
  the machine archive until the release cut's `make store-prose` (D-B7): a translation of the old
  sentence must not be hand-patched on the branch.
- **`make emu-down` run; `adb devices` empty afterwards.**

---

## 6. Do not

- ~~Do not open a socket, add a dependency or write a spike before D-B2, D-B3, D-B6 and D-B7 are
  resolved. The gate is open; the plan is not.~~ **Resolved 2026-12-07: all four decided, the
  bundle approved, the socket open behind a consent gate — and the guard test
  (`sync_repository_guard_test.dart`) fails the build if anything transmits while the feature is
  off.**
- Do not put the peer list or the shared key in an export document (D-B8 — pinned by
  `peer_list_never_exported_test.dart`).
- Do not add background or automatic sync (out of scope, §1 — the auto-dispose controller is the
  enforcement: leaving the screen stops the session, so nothing listens unattended).
- Do not reuse export format 6 as the wire format (D-B2 — it is a plaintext document by design;
  the envelope wraps it, never replaces the parser).
- Do not let the F-Droid story become a silent one: the code landing on `develop` publishes it
  (D-B5 — resolved: back in scope, and the v1.5.0 MR carries the permissions note).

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