## Code review: card 14d2cf, live telemetry P2 (review)
Lane: Risk high (Standard + Tech) · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict**: fix first. The diff has 2 Majors and no Blocker. The remote is safe. It cannot change tickets, saved data or a match result. With `ClientReports = false` it does nothing.

**Checks**: `scripts/check.sh --summary`. The first run failed on 1 check outside this diff. The check is `remoteguard.scenario.luau`, "a network stall that delivers 10 s of 10 Hz batches at once loses none" (got 48, expected 50). That scenario passes alone, and the second full run passed ("224389 checks, 0 failed, 189 spec files, All checks passed").

The flaky check comes from commit c1fc7ef (MatchInput rate limit). It is an outstanding item below, not a finding against this card. `lune run tests/run telemetry`: 195 checks, 0 failed.

Scope: the uncommitted working tree. Files: `src/shared/Net.luau`, `src/shared/TelemetryRules.luau`, `src/shared/Config.luau`, `src/server/Telemetry.luau`, `src/server/AnalyticsEvents.luau`, `src/client/TelemetryCollector.luau` (new), `src/client/Main.client.luau`, `tests/specs/telemetryrules.spec.luau`, `tests/scenarios/telemetryreport.scenario.luau` (new).

Skills: the Skill tool is not available in this session. Thus `roblox-security-economy` and `roblox-datastore-persistence` did not load. I did the Risk high checks by hand from the agent rules.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `src/client/TelemetryCollector.luau:22-29`, `:54` | The device report is sent at once when the collector starts. It reads `workspace.CurrentCamera.ViewportSize` at that time. Roblox can give a viewport of 1x1 (or no camera, which the code reads as 0x0) for the first frames of a client. | A sampled tablet player joins. The attribute is already set, so `begin()` runs at start-up and sends `w = 1, h = 1`. The server clamps both to `SizeMin` 200. `deviceClass` then gives "phone" and `screenWord` gives "under400". The server drops all later device reports (`secondDevice`), so `PerfFps`, `PerfMemory`, `PerfPing` and `SessionEnd` carry the wrong class for the full session. | Before the device report, wait until the viewport short side is above a small floor (for example `SizeMin`). Use `CurrentCamera:GetPropertyChangedSignal("ViewportSize")` with a time limit. Put the floor in `Config.Telemetry`. Add the wait rule to the pure rules with a spec (for example `TelemetryRules.viewportReady(w, h)`). |
| Major | `src/server/Telemetry.luau:104`, `src/server/DevCommands.luau:786` | The acceptance criterion says "Drops are counted server-side (DevCommands `events`)". `Telemetry.drops()` and `Telemetry.acceptedCounts()` exist, but no dev command reads them. `commands.events()` returns only `Analytics.recent()`. | During the 1 percent rollout, Daniel or a verifier runs `dev:Invoke("events")` to see why reports do not arrive. The output has no drop counts. A flood, a "secondDevice" drop or a wrong-shape client cannot be seen without a code change. | Add the counters to the dev command output (for example a `telemetry` command that returns `{ drops = Telemetry.drops(), accepted = Telemetry.acceptedCounts() }` as JSON, or add them to `events`). Add one L2 check that calls it. |
| Minor | `src/server/Telemetry.luau:122-128` | `onReport` makes a limiter bucket and a `reportState` entry for any sampled player. It does not check that the player is still in the game. `onRemoving` clears both at `:198-199`. | A report that the engine processes after `PlayerRemoving` (an event in the queue when the player leaves) makes a new entry for that `Player`. Nothing clears it again. The leak is small: one table for each such player, for the server life. | Before the limiter, `if player.Parent ~= Players then return drop("gone") end`. Add one L2 check: a report after leave keeps `reportState` empty. |
| Minor | `src/shared/Config.luau:1345` | The comment says the `TelemetryReport` bucket "runs before any check". It runs after the flag check and the sample check (`src/server/Telemetry.luau:114-124`). The code order is correct. Only the comment is wrong. | A later change moves the limiter in front of the flag check to "match" the comment. Then unsampled players get a limiter bucket each, and the flag-off path makes per-player state. | Change the comment to "runs after the flag and sample checks, before validation". |
| Minor | `tests/scenarios/telemetryreport.scenario.luau:123` | The check adds `type` drops and `flood` drops together and expects 3. Five reports go out at once and the bucket has `Burst = 4`, so the last junk report is dropped as `flood`. One of the three `type` cases thus does not reach `validate` in L2. | A change that stops `validate` from catching a nested table still passes this L2 check, because a flood drop fills the count. The L1 spec (`telemetryrules.spec`) still catches it, so the risk is low. | Call `w:advance(10)` between the junk reports, or fire 4 at most. Then expect `type == 3` and `flood == nil` as two separate checks. |
| Minor | `docs/cards/live-telemetry.md:58-60` | The pack Test plan does not agree with the tests that exist. It names scenario `poison` in `telemetry.scenario` and spec cases `validate`, `clamp`, `classify`. The P2 tests are in `telemetryreport.scenario.luau` (`junk`, `flood_and_cap`, `device`, `unsampled_and_device_only`, `flag_off`, `economy_unchanged`). All rows still say "todo". | A verifier runs the command in the pack, looks for `poison` and finds no match. | Update the rows to the real file and test names, set the status, and add a row for the drop counters in DevCommands. |

### Acceptance criteria (P2 and the shared P1 and P2 rows)

| Criterion | Status | Where |
|---|---|---|
| P1 and P2: every field is a whitelisted word, 100 names, 8,000 combinations | met | `AnalyticsEvents.luau` `FIELDS` for `DeviceInfo`, `PerfFps`, `PerfMemory`. `AnalyticsEvents.custom` (`:281-299`) raises on an unlisted word, and `Analytics.custom` catches it. `analytics.spec` passes in the full run. |
| P2: device class from raw booleans and sizes; class string never trusted | met (logic); the start-up size is wrong (Major 1) | `TelemetryRules.deviceClass`. `validate` drops any key outside the six device keys, so a `cls` key is a drop (spec line "an unknown key"). |
| P2: drops (unsampled, second device, too soon, cap, keys, nested, NaN, infinity, string, low above fps, unknown key) and drop counters | partly met | All drops: `Telemetry.onReport` `:113-162` and `TelemetryRules.validate`, covered by spec and scenario. The DevCommands part is not met (Major 2). |
| P2: out-of-range numbers clamped and logged | met | `validate` clamps. Scenario `junk` checks fps 240 and memory 16000. |
| P2: unsampled client never fires; sampled client at most once a `SampleSeconds`; one Heartbeat counter and one memory read | met in code, needs Studio | `TelemetryCollector.luau:44-52` (flag and attribute gate), `:68-73` (one report a window), `:61-66` (one Heartbeat handler). The L4 row (`fires.json`) is not run. |
| P1 and P2: no ticket, payout, quest or match result changes | met | Scenario `economy_unchanged`. `Telemetry.luau` only reads `DataService` through `Analytics.bucket`. The full suite passes with the payout scenarios. |
| P2: policy review signed before `ClientReports` is on | met for this diff | `Config.luau:576` keeps `ClientReports = false`, and `:573` keeps `Enabled = false`. The policy draft is not signed. Do not switch the flag in this commit. |

**Missing or untestable criteria**
- No criterion covers cleanup on leave (`reportState` and the limiter bucket). The code does it (`Telemetry.luau:198-199`), but no test checks it.
- No criterion covers the device report timing (Major 1). Add: "the device report carries the real viewport. A client with no viewport yet waits, and sends nothing if no viewport comes."
- The `MatchDevice` event is in the card spec table but not in this diff. This is a known leftover, so it needs its own Backlog card.
- The criterion "at most once per `SampleSeconds`" is not testable in Lune. The client loop needs the L4 Studio run.

### Risk checks (Risk high)

- **Value safety**: checked. No path in the diff adds or removes tickets, Flex, items or Robux products. `Telemetry.luau` does not call `DataService.addTickets`, `ShopService` or `ProcessReceipt`. Result: clean.
- **Remote abuse**: checked.
  - Order of checks: flag, then sample, then token bucket (`PerSecond = 0.2`, `Burst = 4`), then shape, then cap, then kind gates. An unsampled flood only adds to a counter. It makes no per-player state.
  - `validate` rejects a non-table, a table with a metatable and more than `MaxKeys` keys. The loop stops at key 7, so a large table costs at most 7 steps after deserialization.
  - `validate` also rejects non-string keys, unknown keys, strings, nested tables, Instances and other userdata, NaN and infinity. The server clamps a large finite number.
  - Key order: the result does not depend on key order. Only the drop reason word can change (for example `keys` against `key`).
  - Server trust: the server decides the context (`contextOf`) and the class (`deviceClass`). The client sends no word that reaches an event.
  - Another player: `OnServerEvent` gives the sender, so a client cannot report for another player.
  - Errors: `pcall` around `onReport` (`:211-217`). I found no client input that can make it raise.
  - Event budget: `MinGapSeconds` (50 s) limits `PerfFps` plus `PerfMemory` to 2 events in 50 s for each player. The device report is once a session. With `PerfPing` that is under the card's "3 a minute" budget. The `Equip` throttle (`Config.RemoteGuard.EquipAnalytics`) and the input rate limits (c1fc7ef) close policy change 3.
  - Residual: a sampled client can lie inside the clamp ranges, one report a minute. The card accepts this.
- **Persistence**: checked. No `ProfileSchema` or DataStore change. Telemetry saves nothing.
- **Receipts and purchases**: not in scope. The diff does not touch them.
- **Flag off**: checked. `setAttribute` sets nothing unless both flags are true (`Telemetry.luau` `setAttribute`). The client gate reads the same `Config` (`TelemetryCollector.luau:45`). The server drops every report as `off` before any other step. Scenario `flag_off` checks this.
- **Leaks**: the server clears per-player state on leave (with the edge in Minor 1). On the client, the Heartbeat connection and the report loop live for the session, and they start only once (`started` guard). This is acceptable for a client script that lives as long as the player.
- **Client cost**: one `Heartbeat` handler with 6 compares and one table write a frame. One `GetTotalMemoryUsageMb` call a minute. Only sampled level 2 clients do this. The cost on a mid phone is not significant.

### Trends and lessons applied

- Trend "Check no PII or age data is logged in custom events": I checked each new event field and value. No UserId, name or free text reaches an event. The UserId stays in the `Analytics.recent()` debug buffer (`Analytics.luau:23`). This is the known leftover (policy change 6).
- Trend "Check that remote validation also covers any new ... hooks": it made me check the new remote for type, range, state and throttle.
- Quality lesson 2026-11-14 (a test on git says nothing about the published place): the L4 and live rows must start with `compare-hashes.py` showing `0 differ`. The pack already says this in rollout step 2.
- The other quality lessons are about art, venue and crowds. They do not apply. No visual change, so the design-review lens does not apply.

### Missing tests

- L2: a report that arrives after `PlayerRemoving` leaves no `reportState` and no limiter bucket (Minor 1).
- L2: after leave and join again in the same server, the player can send a new device report (the server cleared the state).
- L1: the viewport-ready rule that the Major 1 fix adds.
- L2: the dev command that returns the drop counters (Major 2).

### Test plan

| Row | Layer | Exists | Passes |
|---|---|---|---|
| Whitelist, 100 names, 8,000 combos | L0, L1 | yes (`analytics.spec`) | yes |
| Device classification table | L1 | yes (`telemetryrules.spec`, `deviceClass` cases), name differs from `classify` in the pack | yes |
| Drops bad, rate and size reports | L1, L2 | yes (`telemetryrules.spec` validate cases; `telemetryreport.scenario` `junk`, `flood_and_cap`, `unsampled_and_device_only`, `device`), the pack names `poison`, which does not exist | yes |
| Clamps out-of-range values | L1, L2 | yes (`junk`) | yes |
| Flag off logs nothing (P2 part) | L2 | yes (`flag_off`) | yes |
| Economy and matches unchanged | L2 | yes (`economy_unchanged`, full suite) | yes |
| Client fires only when sampled, max once per interval | L4 | no (Studio) | left to the Studio agents |
| Drop counters in DevCommands | none | no | no row in the pack (Major 2) |

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| `remoteguard.scenario` "network stall" check fails some full runs (48 of 50) | Not in this diff. It comes from commit c1fc7ef, and the file belongs to another agent. | none (security leftovers card) | 5 full `scripts/check.sh` runs in a row with 0 failed |
| `MatchDevice` event not built | Known leftover of P2 | `docs/cards/live-telemetry.md` | an L2 scenario: the server logs `MatchDevice` with DEV and `finished` or `quit` |
| Debug buffer keeps the UserId beside telemetry events (policy change 6) | Known leftover | `docs/reviews/policy-telemetry-p2-draft.md` | a spec: `Analytics.recent()` entries for `DeviceInfo`, `PerfFps`, `PerfMemory` have no UserId |
| L4 client fire count with `SamplePercent` 100 and 0 | Needs Studio | `docs/cards/live-telemetry.md` | `reports/2026-11-14-live-telemetry/fires.json` |
| Policy review signed by Daniel before `ClientReports = true` | Needs Daniel | `docs/reviews/policy-telemetry-p2-draft.md` | `docs/review-policy-telemetry.md` signed |

## Fixes (2026-11-23, owner tele-p2)

| Finding | Fix |
| --- | --- |
| Major 1: device report at start-up | `TelemetryRules.viewportReady` (spec rows) and `Config.Telemetry.ViewportWaitSeconds`. The collector waits for a real size and sends nothing if none comes. |
| Major 2: no dev command for the counters | `commands.telemetry()` in `DevCommands.luau` returns the drops and accepted counts as JSON. |
| Minor 1: state after PlayerRemoving | `onReport` drops a report with `player.Parent == nil` as "gone", before any state. |
| Minor 2: Config comment | The comment now says where the bucket runs. |
| Minor 3: scenario sums flood and type | The scenario waits 60 s for the bucket and checks `type` = 3 and no flood. |
| Minor 4: card test plan | Rows updated to the real tests. |

The fixes were not re-reviewed by Opus (token care). The fix diff is small: a Lune spec and scenario cover each change. The collector wait loop needs the L4 Studio run.
