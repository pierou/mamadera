# PLAN — QR pairing, full scope (the only unicast path)

> Re-scoped 2026-12-14, owner decision: **go full QR; the directed unicast sweep
> (former Candidate A) is dropped as "too much."** The plan now covers everything the QR
> scope needs, including the gap a QR-only feature previously left: a pairing made over QR
> must stay *usable* afterwards, not just stored.

## 0. The question

Two phones must pair **and keep syncing** on a network where multicast discovery does not
work, without router reconfiguration (owner rejected) and without any new network transport
(offline-only mandate).

## 1. Verified state (2026-12-14 — do not re-derive)

**Network, measured on the owner's "Ouifi" network.** A Python emulator beaconing exactly
like `beacon_discovery.dart` (UDP → `239.42.89.1:42891` every 1.5 s) from `192.168.1.10`
was invisible to both phones; the phones were invisible to each other and to the emulator.
Unicast ICMP ping Mac → `192.168.1.21` **answered** (lossy). ⇒ **unicast crosses, multicast
does not** (router drops it: IGMP snooping without querier/proxy, or client isolation).
A network condition, not an app bug. Note the limit: guest/hotel Wi-Fi often blocks
*client-to-client unicast too* — copy must say "works where unicast crosses", never
"pairs anywhere".

**Code facts (corrected by review):**

- **`PeerPairing` stores no address** (`peer_pairing.dart:15-40`): `deviceId, label,
  syncKeyBase64, pairedAtUtc, lastSyncUtc`. Persisted as one JSON blob in
  `flutter_secure_storage` (`pairing_repository_impl.dart:33-40`) — **outside the drift DB
  and therefore outside the export** (D-B8). Adding a field is a `toMap`/`fromMap` change.
- **The TCP port is ephemeral per session** — `socket_transport.dart:43-50` binds
  `anyIPv4, port 0`; the port travels only in the multicast beacon. (D-8 changes this
  for the stable-port case; the doc comments that call the port "ephemeral" —
  `socket_transport.dart` header, `transport.dart:31/42` — and the "only fixed port"
  claim at `sync_limits.dart:34` get fixed in this branch, and **42892 is a named
  constant in `sync_limits.dart`**, not a magic number.)
- **All re-dialing goes through multicast**: re-sync `sync_screen.dart:628-653`
  (`browsePeers()` at :643, then `SyncEndpoint`), auto-sync `auto_sync_providers.dart:172-186`
  (`browsePeers()`, **silent early return at :176 when empty**). On this router both
  paths find nobody ⇒ a stored pairing is undialable.
- **The six-digit SAS does not authenticate the endpoint you dial.** It is a
  short-authentication code over the session transcript (`sync_keys.dart:94`); it detects
  an on-path relay. A rogue host relaying to the real one produces *matching* codes on
  both screens. Endpoint trust is the parents' eyes: the address displayed after the scan
  must be the address displayed on the host's QR screen (D-6).
- **The host's listening port never reaches the UI** — `SyncSession` exposes
  `events/isActive/confirmCode/declineCode/abort`; `SessionStarted` carries `{host}`
  only (`sync_session.dart:126-145`). `startPairing(host: true)` has nowhere to put it.
- **No QR/camera capability**: zero `qr`/`barcode`/`scan`/`camera` deps
  (`pubspec.yaml`, `pubspec.lock`); `Info.plist:12` carries only
  `NSLocalNetworkUsageDescription`; four Android network permissions, no `CAMERA`.
- **Two doc comments are false today** and belong fixed in this branch:
  `sync_repository.dart:13-20` ("the manual fallback exists") and
  `beacon_discovery.dart:76-84` (same claim). `PLAN-sync-phase-b.md:293`: "no manual
  entry, by design" — that stands; the QR replaces the floor, it is not one.
- **1.5.0 is NOT released**: `pubspec.yaml` `1.5.0+18`, tags stop at `v1.4.0`. The F-Droid
  MR is pending with "no new dependency, four network permissions" — a scanner dep
  changes that line (D-7).
- **Version parity** (`sync_repository_impl_hello.dart:41-63`): a QR pairing across
  mismatched `appVersion`s fails `unsupportedVersion`, not anything QR-shaped (D-10).
- `sync_screen.dart` is 774 lines against the repo's size ratchet: **QR/scan UI goes in
  new files**, not more of `_PairingActions`.

## 2. Why the pairing survives (the gap this scope closes)

"Paired" must mean "can sync again", so the QR scope includes three coupled changes:

1. **Stable host port.** The host binds **`42892`** (next to discovery's 42891, both
   unprivileged, both unusual) instead of port 0. Rationale for the old port-0 choice
   (`socket_transport.dart` header: fixed port = collision + a firewall port) does not
   bite here: the listener exists only while a session is wanted, and a LAN neighbour
   picking 42892 is vanishingly unlikely. **If the bind fails, fall back to ephemeral**
   — the QR carries the *actual* port, so first pairing works either way. But an
   ephemeral port is meaningless next session, and it is **not** "a stale port D-5
   would refuse": D-5's gate checks IP ranges and port *bounds*, and an ephemeral
   port passes both — the failure would be a `transportFailed` connect, not a gate
   hit. So the rule is: **store the endpoint only when the stable port bound**; a
   fallback-port pairing keeps no persistent endpoint and uses the legacy sweep
   path for re-sync. The fallback is never an error: the UI always encodes and
   displays the actually-bound port, so a collision shows up as a different port
   number, not a fault.
2. **Endpoint stored per pairing — on BOTH records.** `PeerPairing` gains
   `endpoint: {host, port}` (nullable, `toMap`/`fromMap`, secure storage — D-B8
   intact). Why both sides, not joiner-only: the ceremony's host role is a user
   choice ("Wait" vs "Scan"), but the re-sync dialer is `shouldHost` — a static
   deviceId ordering (`sync_repository_impl.dart:69-70`) that agrees with the
   ceremony's choice only about half the time. In the mismatched half, the re-sync
   dialer is the phone that *hosted* the ceremony, and a joiner-only store would
   leave it with no endpoint to dial while the other side waits as host — a silent
   deadlock on exactly this network. The host learns the joiner's address
   **locally** from the accepted socket's `remoteAddress` (no wire field, no
   protocol change — `remoteDescription` being log-only is policy, not a barrier),
   so every record carries the peer's endpoint and whichever side `shouldHost`
   designates can always dial. **`copyWith` must gain `endpoint`/`clearEndpoint`**:
   today it takes only `lastSyncUtc` (`peer_pairing.dart:39`) and `markSynced`
   rewrites every pairing through it (`pairing_repository_impl.dart:162`) —
   left as-is, the first successful sync would silently drop the stored endpoint
   and re-open exactly this gap after one working sync. **`savePairing` must merge,
   not replace**: a re-pair over the legacy multicast path carries no endpoint and
   must not wipe a QR-stored one (`pairing_repository_impl.dart:143-150` replaces
   the record wholesale today).
3. **Direct dial on re-sync / auto-sync.** Joiner side: dial the stored endpoint
   (8 s timeout, existing `connect()`). No `browsePeers()` first. The multicast sweep is
   kept **only as a fallback** for pairings with no stored endpoint (legacy, made on a
   multicast-capable network) — and there it is the status quo, untouched.
   `markSynced` must preserve the endpoint (the `copyWith` fix, §2.2) — test matrix
   row: *a sync with a stored endpoint keeps it after `markSynced`*.

**Stale-endpoint recovery:** host's IP changed (DHCP, different Wi-Fi) → dial fails →
the UI offers to **re-run the pairing ceremony**: the host starts a fresh pairing
window and the joiner scans again. The QR is *not* always available — listener and QR
exist only inside a session (`sync_repository_impl_session.dart:119` fires
`pairingExpired` once at 3 min, `_dispose` closes the listener, and `sync_screen.dart`
has no window-restart loop). A permanent always-on QR would mean holding a listener
open beyond the pairing screen — a separate, explicit change, not assumed here.
Re-pairing is the recovery path that replaces any manual entry.

**Repeated failure and revocation:** a stored endpoint that keeps failing to connect
(host reset, reinstalled, moved networks) must not auto-sync retry forever in
silence — after a bounded number of consecutive failures the pairing surfaces
("the other device isn't answering — re-pair or remove") and stops dialing until
the user acts. `authenticationFailed` on a dial means the peer's key no longer
matches — it revoked or reset — so the UI offers to remove the local pairing
("the other device no longer recognizes this pairing") instead of looping on a
dead key. Revocation stays local-only (D-B4); the peer discovers it through this
failure, not a wire signal — and on a unicast network that discovery now happens
automatically, which is why the copy matters.

**Honest limits, stated in copy:** both phones on the same LAN with unicast between
them; both on Wi-Fi (cellular 172.52/21 endpoints are refused, D-5); the host app must
be open when the joiner dials (same as today — discovery beacons also required the host
app open).

## 3. Decisions

- **D-1 — Full QR; sweep dropped** (owner, 2026-12-14). The directed /24 unicast sweep
  was measured-wrong in the prior draft (the host never binds 42891 outside `sweep()`,
  so probes would hit a closed port) and its host-side repair was ruled "too much".
  QR is the only new path.
- **D-2 — QR payload + window nonce.** `mamadera-sync://1/<hostIPv4>/<port>?t=<nonce>` —
  the nonce is the host's per-window value. **This is the one permitted wire addition**:
  the joiner sends `windowNonce` in the hello; the host accepts only its current
  window's value, so a photographed/stale QR dies with "that code has expired", never
  a silent dead session. §4's "no wire change" clause is amended to name exactly this
  field, **scoped to pairing mode**: the host verifies the nonce only on
  pairing-mode hellos — a re-sync hello carries none (`windowNonce == null`) and must
  pass, or the unconditional gate would break precisely the path D-8 exists for.
  Wire hygiene per `sync_wire_message.dart:100-118`: bounded
  `_string(maxLength: …)` + over-length reject test; `SessionListening` carries the
  nonce (D-3). A non-Mamadera or malformed QR is rejected at parse, before any
  network contact ("that is not a Mamadera code"). Parser lives in
  `lib/features/sync/domain/` (pure Dart, ≥80% coverage gate applies).
- **D-3 — Host plumbing for the endpoint.** New session event/state
  `SessionListening(nonce, port, addresses, expiresAtUtc)` + `FlowListening` in the
  sealed class (`sync_providers.dart:93-170`); the controller exposes it. The nonce
  is in the event because it is in the QR (D-2). The host screen
  renders the QR **and the address in large text beside it** (the address is what the
  parents compare, D-6). QR is per-window, re-renders on window restart
  (`pairingWindowMinutes = 3`).
- **D-4 — Host address selection, decidable.** `NetworkInterface.list` (no route table;
  `network_info_plus` rejected, D-B6). Rule: **IPv4 only; keep only RFC1918
  (10/8, 172.16/12, 192.168/16)** — this excludes loopback, 169.254/16 and iOS
  cellular 172.52.240/21 (outside 172.16/12). Prefer `en0`/`wlan0`/`eth0`; several
  candidates remain → show a picker / multiple QRs. Never say "Wi-Fi" in copy that
  cannot be proven.
- **D-5 — Endpoint validation, explicit gate + new failure reason.** Joiner validates
  the scanned/stored endpoint before dialing: IPv4 literal only (`InternetAddress`
  throws on hostnames — verified, so no DNS egress), RFC1918 only, refuse own address,
  port 1–65535. A refused value raises a **new `SyncFailureReason`** (with `en/fr/es`
  copy at `sync_screen.dart:340-380`; the reason forces the exhaustive switch at
  `:368` — counted in §6), not today's "interrupted transfer, try again near the
  other phone" — the wrong instruction for a stale IP. Note the gate also excludes
  169.254/16 and CGNAT 100.64/10, which do occur on real home networks — copy says
  "on the same Wi-Fi network", never implies more.
- **D-6 — Never dial straight from a scan.** The joiner shows the parsed address +
  explicit tap before `joinPairing` (a scanned image must not be a remote-triggered
  outbound connect). The parents compare that address with the host's displayed
  address — **this is the endpoint authentication**; the SAS remains the key
  authentication. QR tile + camera unreachable while `isSyncEnabled()` is false; the
  guard test (`sync_repository_guard_test.dart`, transport counters) covers the new
  entry point.
- **D-7 — F-Droid decides the scanner.** `docs/fdroiddata/README.md` (D-B5: F-Droid in
  scope; the v1.5.0 MR says "no new dependency, four network permissions").
  `mobile_scanner` pulls Google ML Kit (proprietary prebuilt) → `NonFreeDep` question
  + `CAMERA` (first *dangerous* runtime permission) against AGENTS.md "Minimal
  permissions: None by default". **Decision criteria (owner picks; the plan does not
  pre-commit):** (a) if the F-Droid channel matters, `mobile_scanner`'s ML Kit blobs
  are a `NonFreeDep` — a hand-rolled decoder keeps the MR's "no new dependency" line
  but is a real correctness surface (detection + Reed-Solomon under the ≥80% domain
  gate) for a fixed, small payload; (b) CAMERA is the app's first *dangerous*
  permission and changes the posture for every user, not just sync users — decoding
  a user-picked image of the QR (gallery pick, no runtime camera permission) avoids
  that entirely at some UX cost; (c) effort. Sequence after the pick: F-Droid
  answer, then `NSCameraUsageDescription`, `uses-feature … required="false"`, Apple
  privacy questionnaire, fastlane/changelog. `make audit-trivy` covers none of it.
- **D-8 — Pairing survival: stable port + stored endpoint** (this plan's core fix —
  see §2). Without it the feature would ship "pairs once, then never".
- **D-9 — No manual entry.** QR (scan or, on a device without camera use, the large
  displayed address + … no — the joiner must scan; the displayed address is for
  comparison, not typing) is the only path; the false doc comments (§1) are fixed to
  say exactly that.
- **D-10 — Version parity gate unchanged.** Cross-version QR pairing fails
  `unsupportedVersion` (PR #113). State it in §6 support copy.

## 4. Out of scope

- Router fixing; mDNS/DNS-SD (D-B6); any cloud coordination; the sweep.
- Wire/commitment changes **except the single additive hello field `windowNonce`**
  (D-2) — the commitment still binds id/nonce/key; version parity still rides outside
  it (PR #113).
- Auto-sync *rules* (Phase B.5, separate switch): D-8 **repairs** its joiner-side
  address resolution (dial stored endpoint instead of `browsePeers()` first); the
  exchange rules are untouched.

## 5. Test matrix

- **Unit:** QR parse/reject (malformed, wrong version, non-IPv4, public/172.52/
  link-local ranges, own address, port bounds); window-nonce (stale inert, foreign
  inert, round-trip through hello); address selection (RFC1918 filter, loopback/
  169.254/172.52 excluded, interface preference, picker on ambiguity);
  `PeerPairing` with/without endpoint (`fromMap` on legacy records — **a pairing with
  no endpoint must still load**, migration-safe); stable-port bind + ephemeral
  fallback.
- **Widget:** host renders QR + address + countdown; a *new* ceremony re-renders
  (there is no automatic window-restart loop — §2.3);
  joiner scan → parsed address shown → explicit tap → `joinPairing`; SAS still gates
  the store; camera stops after decode; camera-denied path; stale-IP failure →
  "re-scan" offer; QR tile unreachable while sync off (guard test).
- **Data:** re-sync dials the stored endpoint **without** calling `browsePeers()`
  (counter); legacy pairing (no endpoint) still sweeps; auto-sync joiner side same
  (no silent no-op when an endpoint exists); **`markSynced` preserves a stored
  endpoint** (`copyWith` regression); re-sync hello with `windowNonce == null` passes
  the host gate (pairing-mode scoping, D-2); **endpoint stored on both records** and
  the re-sync dialer (per `shouldHost`, whoever hosted the ceremony) finds one to
  dial; **re-pair over the legacy path preserves a QR-stored endpoint** (`savePairing`
  merge); repeated dial failure stops auto-sync dialing and surfaces;
  `authenticationFailed` offers local removal.
- **The gate pass this exists for:** two real phones (iOS + Android) on the
  multicast-blocked network pair over QR **and complete a second sync afterwards
  without re-scanning**, then a third after the host's IP is changed → re-scan
  recovers.
- **Privacy:** dep audit green; camera consent flow; nothing leaves the device except
  the sanctioned sync exit; no real LAN IPs in store screenshots.
- **Regression:** multicast networks still pair via discovery (sweep path untouched).
- **Housekeeping:** migration leg N/A (no schema change; secure-storage field
  addition); Small_Phone screenshots of consent/QR/scan; `make store-check`;
  `make emu-down`.

## 6. Release placement & deliverables

Branch off current `develop` tip (includes PR #113) → PR → develop; no direct commits
(AGENTS.md). 1.5.0 is unreleased (§1): landing this **before** the F-Droid MR changes
its "no new dependency, four network permissions" line iff a scanner is added (D-7) —
sequence D-7 first, then write the MR. Deliverables beyond patch notes: ~18 new `lib/l10n/*.arb` strings ×3 locales
(noun form fr/es — **two** new `SyncFailureReason`s force the exhaustive switch at
`sync_screen.dart:368`: the D-5 endpoint gate and the D-2 nonce-expired rejection),
the bounded `windowNonce` wire field + over-length test, `NSCameraUsageDescription`,
AndroidManifest permission + uses-feature, fastlane changelogs, Apple privacy
labels, fdroiddata Builds note, patch notes (only if it ships in 1.5.0 — the B.5/1.5.0
question is still open with the owner).

**Release gate (non negotiable, per AGENTS.md):** the two-real-phone pass in §5 is a
pre-tag gate for 1.5.0, not a test row — QR pairing on the multicast-blocked network,
a second sync without re-scanning, and recovery after an IP change must all be seen
on device before the tag.

## 7. Known risks

1. **Scanner dep vs F-Droid** — D-7's first gate; a hand-rolled decoder is a fallback
   that keeps the MR line intact at real cost.
2. **Stable port collision** — vanishingly unlikely; the ephemeral fallback (§2.1)
   keeps first pairing working; a collision costs one re-pairing, not a failure.
3. **Stale stored IP** — DHCP rotation; the dial fails loudly (`transportFailed`,
   not the D-5 gate — a stale RFC1918 IP passes the gate) and the UI offers re-scan
   (§2.3). Copy must frame re-scan as routine, not error.
4. **Endpoint trust is human** — the SAS never authenticated the endpoint (never
   will); D-6's side-by-side address comparison is the control. The window nonce
   (D-2) additionally kills photographed QRs.
5. **Camera-left-open / denied UX** — stop after decode; denied path; consent flow.
6. **Cellular hosts** — refused by D-5; a QR from a cellular phone is a loud "not on
   the same Wi-Fi" failure, not a silent dial.
7. **Ceremony role vs re-sync role** — the ceremony host is a user choice; the
   re-sync dialer is `shouldHost` (static deviceId ordering). Both records carry the
   peer's endpoint (§2.2), so either role works. A reinstall re-mints the deviceId
   and orphans the peer's record (iOS Keychain may even survive the uninstall);
   recovery is re-running the ceremony (§2.3) — the joiner cannot wake the host
   remotely on a multicast-blocked network, and the plan never claims it can.
8. **`sync_screen.dart` size ratchet** — new files only.
9. **Version parity** — cross-version QR pairing fails `unsupportedVersion` (D-10);
   both phones must be on the same 1.5.0+18-class build for the test pair.
10. **`PairingThrottle` (8/min)** — re-scan retries are the normal failure response;
    copy must not be accusatory.
11. **Scope honesty** — unicast-only networks (guest/hotel) are still out; copy says
    "works where unicast crosses".
