## Code review: live-telemetry P1 (uncommitted diff) (review)
Lane: Risk high (Standard + Tech) · Risk: high (P1 alone is normal: no remote) · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. There is 1 Major (a test plan gap). The code is safe: with the flag off, the server logs nothing and sets no attribute, and no event holds an id or free text.

**Checks**: `scripts/check.sh --summary`: 223588 checks, 0 failed, 185 spec files, all checks passed. `lune run tests/run telemetry`: 89 checks, 0 failed. `lune run tests/run analytics`: 173 checks, 0 failed.

Trend applied: "check that custom events log no PII or age data". Because of it, I read every field word list and the debug buffer.
Quality lessons: none of the rows apply (no visual change, so the design-review lens does not apply).
Skills: the Skill tool is not available in this session, so I did not load `roblox-security-economy` or `roblox-datastore-persistence`. The diff does not touch `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema` or a remote.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | docs/cards/live-telemetry.md (Test plan row "Economy and matches unchanged") | The P1 criterion "no ticket, payout, quest or match result changes with telemetry on" has no test. No payout or match scenario runs with `Config.Telemetry.Enabled = true`. | A later change makes `Telemetry.runWord` or a context reader fail when the flag is on. `startMatch` then stops part way through its roster loop, after `MatchStart` was sent. The suite stays green because every payout scenario runs with the flag off. | Add a scenario (or a loop over the existing payout and match scenarios) that sets `Enabled = true` and `SamplePercent = 100`, plays a solo and a two-seat match, and checks the same tickets and results as with the flag off. |
| Minor | src/server/StationService.luau:501 | `Telemetry.runWord(p, key)` is an argument, so it runs outside the pcall in `Analytics.custom`. | Today `runWord` cannot fail. A later edit that makes it fail breaks every match start while the flag is on: the remaining roster players get no `MatchStarted` and no `SeatWaited`. | Wrap it: `local ok, run = pcall(Telemetry.runWord, p, key)`, and use `if ok then run else nil`. |
| Minor | src/server/Telemetry.luau:33-37 | `runWord` adds a `runs[player]` entry for any player. Only `onRemoving` removes it. | If `startMatch` ever runs for a player whose `PlayerRemoving` already fired, the entry keeps the `Player` object until the server shuts down. | Return nil when `player.Parent == nil`, or create the counter only in `PlayerAdded`. |
| Minor | tests/scenarios/telemetry.scenario.luau:175 | `session_end` checks `"under20m"`, but `DataService.playSeconds` returns 0 when the profile is already gone, and 0 also gives `"under20m"`. | If DataService drops the profile before Telemetry reads it, the test still passes, so it cannot catch the order bug the card asks about. | Give Ann a profile with `playSeconds` over 1 hour before she leaves, and expect `"under5h"`. |
| Minor | tests/scenarios/telemetry.scenario.luau (ping_gap) | The `"mog"` context from `MogService` is not tested. The scenario does not boot `MogService`. | If someone renames `matchOf` or removes the reader, players in a battle show as `"lobby"` and no test fails. | Add one check with `MogService` booted and a battle started. Expect `"mog"`. |
| Nit | src/server/Main.server.luau:36, src/server/Telemetry.luau:102 | The comments say that the start order makes the playtime bucket available. Roblox does not guarantee the order in which connections run. The code is correct for a different reason: DataService waits 0.5 s (`task.wait(0.5)`, DataService.luau:505) before it clears `sessions[player]`. | None today. A later edit that removes that wait could break the bucket, and the comment points at the wrong cause. | Change the comments to name the 0.5 s wait in DataService as the reason. |
| Nit | src/server/Telemetry.luau:95-114 | With the flag off, `start` still connects `PlayerAdded` and `PlayerRemoving` and wakes once a minute. | Nothing is logged, so this is not a behaviour change. The cost is very small. | Optional: return early from `start` when the flag is off. A server reads Config only once, at start. |
| Nit | src/server/Telemetry.luau:107, src/shared/TelemetryRules.luau:99-101 | The loop waits `SampleSeconds`, and `due` needs `now - last >= SampleSeconds`. Both use `os.clock()`. | If the scheduler resumes a fraction of a millisecond early compared with `os.clock`, a player misses one window, so the gap is 120 s. | Accept a small tolerance, for example `gap - 1`. |
| Nit | src/server/StationService.luau:713-716 | The context is the game type for every player in `seatedAt`, also for a player who waits for a second player. Solo Mountain Racers is `"MountainRacers"` in `PerfPing`, but `"MountainRacersPractice"` in `MatchStarted`. | When you compare ping by game, the data mixes waiting time with play time. | Optional: use `analyticsKey`, and give `"mog"` only while a match runs. |
| Nit (existing code) | src/server/Analytics.luau:23 | `record` keeps `player.UserId` in the debug buffer for all events. The telemetry events now also go in this buffer. | The buffer stays in memory and is shown only by DevCommands. It is never sent. | No change needed for P1. Note it in the P2 policy review. |

### Acceptance criteria (P1 only; P2 rows are out of scope)

| Criterion | Result | Where |
|---|---|---|
| Flag off: no telemetry event, no `Telemetry` attribute | met | Telemetry.luau:32, 66, 84 return early. In P1 no code sets the attribute (`TelemetryRules.level` is not called yet). Scenario `flag_off`, two flag-off scenarios. |
| `MatchStarted` F2 run1/run2/run3plus per game, new session resets | met | TelemetryRules.luau:73-86, Telemetry.luau:31-41, StationService.luau:501. Spec `runIndex`, scenario `run_index`. |
| `SessionEnd` once on leave, minutes, DEV `unknown`, games bucket | met | Telemetry.luau:84-93. Scenario `session_end` (the bucket check is weak, see Minor). |
| `PerfPing` only sampled, at most once per `SampleSeconds`, server context | met | Telemetry.luau:64-80. Scenario `ping_gap` (`mog` is not tested, see Minor). |
| Deterministic sample, 1 percent gives 0.5 to 1.5 percent of 100,000 ids, the id is not logged | met | TelemetryRules.luau:25-30. Spec `sampled`. Only fixed words reach the fields. |
| Whitelisted words only, at most 100 names, at most 8,000 combinations | met | AnalyticsEvents.luau:56-68, 104-105. analytics.spec checks the words and the limits. Totals: 20 names. New combinations: MatchStarted 48 to 144, SessionEnd 80, PerfPing 280. |
| No ticket, payout, quest or match result change with telemetry on | not met (no test) | See the Major. Code reading finds no write path: Telemetry only reads `seatedAt`, `matchOf` and `Analytics.bucket`. |

**Missing or untestable criteria**
- Nothing covers `contextOf` when two readers both answer. The first reader wins, and StationService starts first.
- Live arrival in Creator Hub is L6 only (after publish and about 24 h).

**Risk checks**
- Value safety: the diff touches no ticket, Flex, item or Robux path. Telemetry reads no saved data and writes none. `Analytics.bucket` is the only read, and it is pcall-wrapped (Telemetry.luau:58-61).
- Remote abuse: P1 adds no remote. Nothing comes from the client. The context comes from server tables.
- Persistence: there is no `ProfileSchema` change. The leave order is safe because of the 0.5 s wait in DataService (see Nit).
- Receipts and purchases: not touched.
- Request budget: per server per minute, at most one `PerfPing` for each sampled player and one `SessionEnd` for each leave. `MatchStarted` only gets a field, not a new call. At 100 percent sampling with 20 players, that is about 20 extra calls a minute, against a limit of 120 + 20 x 20 = 520.
- Module cycles: none. Telemetry requires Analytics, AnalyticsEvents, Config and TelemetryRules. None of them requires StationService, MogService or Telemetry.
- pcall safety: `Analytics.custom` pcalls the build step and the send. `contextOf` pcalls each reader. The loop pcalls `pingAll`, and `pingAll` pcalls `GetNetworkPing`. The only call without a pcall is `runWord` in `startMatch` (Minor).

**Missing tests**
- A payout and match scenario with telemetry on (Major).
- The `"mog"` context.
- A playtime bucket above `under20m` at leave.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| Flag off logs nothing | L2 | yes (`flag_off`, two more flag-off scenarios) | yes |
| Run index per game per session | L1, L2 | yes | yes |
| SessionEnd once, right buckets | L2 | yes (weak bucket check) | yes |
| PerfPing sampled and gapped | L2 | yes | yes |
| Deterministic 1 percent sample | L1 | yes | yes |
| Whitelist, 100 names, 8,000 combos | L0, L1 | yes | yes |
| Economy and matches unchanged | L2 | no | n/a |
| P2 rows (classify, validate, clamp, client fires, policy) | L1, L2, L4 | P2, not in this diff | n/a |

The pack's Test plan Status column still says `todo` for every row, and the Status table "Built" row is empty. The builder fills these.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Payout and match scenario with `Telemetry.Enabled = true` | not written | docs/cards/live-telemetry.md | `lune run tests/run telemetry` shows the new scenario passing |
| `mog` context check and a real bucket check at leave | not written | docs/cards/live-telemetry.md | the same command |
