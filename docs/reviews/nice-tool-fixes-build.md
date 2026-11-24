# Nice tools batch: build report

Result: 3 commits built. Two cards were already done. The code of the telemetry cards exists. I closed 2 small gaps and left 2 items open.

Owner id: `nice-tools`. Date: 2026-11-24. No Studio use. No change to `DataService`, `ShopService` or `ProcessReceipt`.

## Changes

| Item | Card ids | Commit | Result |
| --- | --- | --- | --- |
| 1. `CollisionFidelity` in the second pass of the venue restore | LS7 follow-up (`docs/reviews/launch-ls7-backup.md`, "The drift") | a3330f7 | Built. Not run in Studio |
| 2a. Camera-type warning on the console allowlist | 6afbd1af | 38d3658 (earlier today) | Already done. No new work |
| 2b. Rehearsal reports from the playtest datamodels, long lines split | 6afbd1b2 | 46927e9 (earlier today) | Already done. No new work |
| 3. Mountain Racers driver bot | card from `docs/reviews/launch-ls2-ls4-studio.md` (6af5dc8e is the finish card) | 9979245 | Built. Not run in Studio |
| 4. Telemetry check | 6af8c395, 6afa36bf, 6af8c396 | 69686b3 | 2 small gaps closed. Table below |

### 1. Venue backup
- `scripts/studio/venue-backup.luau`: the restore keeps each `CollisionFidelity` value apart. It sets the value after `VenueRestored` is in `Workspace`, reads it back, and counts a value that did not stay as one failure.
- The restore message adds `CollisionFidelity set: N of M`. `N` must equal `M`.
- `scripts/studio/README.md` has a new section "Change of 2026-11-24" with the new round trip check.
- No spec. The encoder needs the engine (`Instance`, `AssetService`), so Lune cannot run it. A Studio session must prove the fix: restore, then `"hash"` against `"hash", "VenueRestored"` must give the same fingerprint.

### 2. Rehearsal tool cards
- 6afbd1af: `tests/adapters/console-allowlist.json` has the entry for "The execute_luau changed camera type. Resetting from" (Warning only). Spec: `tests/specs/adapters.spec.luau` line 254. 666 checks pass.
- 6afbd1b2: `tools/rbxtest/studio/rehearsal_core.luau` splits long lines (`Core.splitLine`) and ends a Client answer with a `PART` line. `tests/adapters/rig_common.luau` `Rig.run` does the same. `.claude/skills/studio-rehearsal/SKILL.md` says how to file it (`python scripts/rig/run.py ingest <file>`). Spec: `tests/specs/rbxtest_studio.spec.luau`, 141 checks pass.
- The PO can move both cards to Done.

### 3. Mountain Racers driver bot
- New file `scripts/studio/racer-driver.luau`. It runs in the Client datamodel of a playtest. It has the modes `start`, `read`, `stop` and `plan`.
- It plans a clean run from the race seed with the real `Sim` (the lookahead bot of `racers.spec`). It sends the plan through the real `MatchInput` remote. It stays 20 ticks ahead of the clock. The server accepts 60.
- The server decides the finish and the payout, as for a human. The car on the client screen does not follow the bot. The result card and MODE `read` show the finish.
- Studio only: the file refuses to run when `RunService:IsStudio()` is false. It is not in `src/`. It does not use `DevCommands`. `tests/specs/devcommands_gate.spec.luau` stays green (18 checks).
- New spec `tests/specs/racerdriver.spec.luau` (32 checks): the plan finishes seeds 1, 2, 3 and 4321 with 0 crashes. A paced run against the real server module gives the plan's finish tick and 0 crashes. The server accepts every send.
- `scripts/studio/README.md` has a new table row.

## Telemetry cards: acceptance against code and specs

Source of the criteria: `docs/cards/live-telemetry.md`. Code: commit 175e25f (P1) and 184c154 (P2). Specs run: `telemetryrules` (92), `telemetry.scenario` (57), `telemetryreport.scenario` (52), `analytics` (194), all green.

| Criterion | Met | Evidence |
| --- | --- | --- |
| P1: `Enabled = false` logs nothing and sets no `Telemetry` attribute | Yes | `telemetry.scenario`: "no SessionEnd", "no PerfPing", "no Telemetry attribute"; `telemetryrules.spec`: "Enabled ships off" |
| P1: run index `run1`, `run2`, `run3plus`, per game, reset per session | Yes | `telemetryrules.spec`: first to fourth Snake, "another game starts at run1", "a new session resets"; scenario "run words in order" |
| P1: `SessionEnd` once on leave, `unknown` device, games bucket | Yes | scenario: "one SessionEnd", "device unknown in P1", "with g0", "three games is g2to4"; spec: 1 game, 5 games |
| P1: `PerfPing` only for sampled players, once a window, server context | Yes | scenario: "Bea is not sampled: no ping", "not twice in one window", "the game type is the context" |
| P1: deterministic sampling, 1 percent selects 0.5 to 1.5 percent of 100,000 ids, id never logged | Yes | `telemetryrules.spec` lines 15 to 24; scenario "the event holds no id" |
| P1 and P2: whitelisted words only, at most 100 event names, at most 8,000 combinations | Yes | `analytics.spec` lines 226 to 227; scenario "a listed word is used", "an unlisted word is the lobby" |
| P2: device class from touch, keyboard, ten-foot and size. Server never trusts a class string | Yes | spec: phone, tablet, desktop, console rows; report scenario "class from the booleans and sizes", "a class word from the client is dropped" |
| P2: drops (unsampled, second device report, MinGap, cap, MaxKeys, nested, NaN, infinity, string, `low > fps`, unknown key), counted on the server | Yes | spec rows for each shape; report scenario "a second device report is dropped", "a report inside MinGapSeconds is dropped", "accepted reports stop at the cap", "an unsampled client is dropped twice". Counts: `DevCommands telemetry` returns `drops` and `accepted` |
| P2: out-of-range numbers are clamped and still logged | Yes | spec "sizes are clamped", "a huge report is clamped"; scenario "a huge report is clamped and logged", "memory is clamped" |
| P2: unsampled client never fires, a sampled client fires once a window, cost is one Heartbeat handler and one memory read | Was missing, now yes | New `tests/specs/telemetrycollector.spec.luau` (15 checks) reads the collector source: flag and level gates come before any send or connection, 2 `FireServer` calls, 1 `Heartbeat` handler, 1 memory read inside the window loop. A real client run is not done |
| P1 and P2: no ticket, payout, quest or match result changes with telemetry on | Yes | `telemetry.scenario`: "the winner has the same tickets", "the outcome is the same"; report scenario "tickets are the same" |
| P2: Daniel signs `docs/review-policy-telemetry.md` before `ClientReports` is on | No (by design) | `Config.Telemetry.ClientReports` ships off (`telemetryrules.spec` "ClientReports ships off"). The file `docs/review-policy-telemetry.md` does not exist. The draft is `docs/reviews/policy-telemetry-p2-draft.md` |
| Fix the event count in `docs/design.md` (card 6af8c395) | Was missing, now yes | The text said 24. `AnalyticsEvents.CUSTOM_EVENTS` holds 27. `docs/design.md` now lists all 27 |

Per card:
- 6af8c395 (P1 server only, flag off): met. Names differ from the card text: the specs are `telemetryrules.spec` and `telemetry.scenario`, not `telemetry.spec`.
- 6afa36bf (the cloud P1 session that made no branch): met. The code exists in 175e25f. The card says "specs in analytics.spec.luau". The P1 specs are in `telemetryrules.spec`, `telemetry.scenario` and an extension of `analytics.spec`.
- 6af8c396 (P2, Risk high): built and reviewed by Opus (`docs/reviews/telemetry-p2-code.md`). The flag stays off. Two items stay open and are not mine.

## Open items for the PO

1. Card `Daniel: sign the telemetry policy review`. The file `docs/review-policy-telemetry.md` does not exist. The draft exists. The card pack tick "Fixes re-reviewed" is not set.
2. Card for the `MatchDevice` event (P2). It is in the card spec and not built (`docs/reviews/telemetry-p2-code.md`, line 94).
3. Telemetry has never run in the engine and its events have never arrived. Verification waits for publish and about 24 hours.

## Unverified

- The `CollisionFidelity` fix: only a Studio round trip proves it (README, "Change of 2026-11-24").
- The driver bot: it has never run in a Studio playtest. The first run must confirm that `Net.event("MatchState")` gives `startAt` and that the MatchResult card shows a finish. Arm the bot before the player sits down.
- Planning takes about 2 seconds under Lune. In Studio the plan yields every 40 decisions. The time in Studio is not measured.

## Commit notes

- The commit hook failed once for a spec of another agent (`SnackDrop`, `golden-shots.json`). I waited and committed again after the other agent fixed it. I did not touch those files.

## Fix of 2026-11-24 (PO 2 message): the collision list was never filled

- Fault: in a3330f7 the `collision` list was declared and read in pass 2, but nothing filled it. My edit script replaced the fill block in silence when the text did not match. Studio batch 2 showed the same fingerprint and 50 differences.
- Fix: pass 1 now adds each MeshPart `CollisionFidelity` value to the list and does not assign it. Pass 2 sets it after the part has a parent and the venue is in the workspace, then reads it back.
- A list that stays empty now counts as a failure: the restore counts the records with this property apart (`records: R`) and adds the difference to `failed`.
- New spec `tests/specs/venuebackup.spec.luau` reads the source and fails when the fill site is missing, comes after the parent line, or the apply loop is missing.
- Unverified: the next Studio batch must show `CollisionFidelity set: 50 of 50` or more in the message and equal fingerprints.

## Fix 2 of 2026-11-24 (PO 2 message, batch 3): the export left out the Box value

- Fault: the export drops a value that equals a fresh instance. A fresh `MeshPart` reads `Box`, so the 50 `Box` parts had no `CollisionFidelity` in the file. The restore then used `Default`.
- Fix: a new pure rule `keepProp` in `scripts/studio/venue-backup.luau`. It keeps `CollisionFidelity` for every `MeshPart`, also when the value equals the default. `Size` and `CFrame` stay always kept.
- Spec: `tests/specs/venuebackup.spec.luau` runs `keepProp` and fails when a `Box` part (equal to a fresh part) loses its value.
- Unverified: the next Studio batch must export again. The export then holds 1056 `CollisionFidelity` values, and the restore message must show `CollisionFidelity set: 1056 of 1056 (records: 1056)`. The older backup files still lack the 50 values.
