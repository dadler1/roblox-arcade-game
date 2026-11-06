## Code review: arcade-hud-juice, commit 9e164b7 (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked (client presentation only)
Quality lessons applied: 2026-11-04 "games share one art system" and the retro direction (no UICorner/UIStroke, one text size), 2026-11-02 overlap audit (gap rules), performance bar (instance counts).

**Verdict** - fix first (0 Blocker, 2 Major, 3 Minor). Server authority path is untouched.

**Checks** - `scripts/check.sh --summary`: 108059 checks, 0 failed, 126 spec files, all passed. `lune run tests/run replaycontract`: 77 checks, 0 failed.

### (1) Authority path
`git diff 9e164b7~1 9e164b7 --stat -- src/server src/shared/Sim src/shared/Net.luau` is empty. The only shared files touched are `ArcadeLayout`, `ArcadePalette`, `ArcadeScenery`, `GameFxRules` (new pure presentation modules), `Config` (new `ArcadeHud` table). No remote, payout, seed or replay change. Met.

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/client/ArcadeShell.luau `intro` (countdown `task.spawn`, `stopChase`, `finish`); src/client/GameFx.luau `chase` | `stopChase()` is only called from `finish()`. The countdown loop does `if not layer:IsDescendantOf(game) then return end` and returns without calling `finish`, so a shell destroyed during the intro (player taps Leave twice, match ends, player leaves) never stops the chase loop. `chase`'s `while alive` loop keeps waking every 0.4 s forever (it only skips the writes). | Leave during "3, 2, 1" on each of 7 games: one orphan loop per abandoned intro, accumulating over a session. On the `digits == false` path `finish` still runs `onDone` after `destroy()`, so the game's start callback fires on a dead shell. | Keep `stopChase` on `self`, call it in `ArcadeShell:destroy`; in the countdown early-return call `stopChase()`; guard `onDone` with the layer-alive check. |
| Major | src/client/ArcadeStage.luau:44-60 with src/shared/ArcadeScenery.luau:53-150 | One `ImageLabel` per tile, and the tile ops cover the whole screen (`x=0,y=0,w=sw,h=sh`) although the lit field covers 70-90 percent of it. A scratch count (screen 1375x974, 24 px tiles, my assumption) gives about 2000-3000 labels per screen for Snake, Snack Drop, Basket Toss, Run and Escape, Racers, Bagel Tennis (BrickBuddies about 4400 by the same count; its bricks may be wider). No spec bounds the count (`arcadescreens` checks bounds and sprites only). Phone 750x323 is about 400-700. | A tablet or desktop at 1375x974 builds thousands of instances on each match start (hitch) and holds them all round; a mid phone at a larger window pays the same. Most are hidden under the field. | Skip or clip tile cells that lie entirely under the field (the stage only shows around it), or draw each tile region as one `ImageLabel` with `ScaleType.Tile` and `TileSize`; add a count ceiling to `arcadescreens` using `ArcadeStage.build`'s return value. Confirm the real count in Studio. |
| Minor | tests/specs/arcadelayout.spec.luau | Mutating `Config.ArcadeHud.Bar` 39 to 36 on a scratch copy passes both `arcadelayout` and `arcadescreens`: the strip height (13 AP) is not pinned. | A strip silently shrinks and clips its icons and digits. | Add a check that `Bar == 13 * AP` and that stat slots fit it. |
| Minor | src/client/GameFx.luau `nudge` | A second call while the first is pending: the first `task.delay` restores `home` and clears the attribute early, cutting the second nudge short. Position is always restored correctly. | Fast double hits give a 1-frame nudge. Cosmetic. | Track a token like `_leave` does. |
| Minor | docs/cards/arcade-hud-juice.md | Acceptance criteria are all unchecked; Status says built. Hand-off is honest (lists unverified items) but three criteria and the Test plan rows are still `todo`. | n/a | Update after the ui-reviewer pass. |

### (2) Conventions
All new files start `--!nonstrict`, tabs, `UI.make`/`GameHud` for UI. `grep` finds no `UICorner`, `UIStroke`, `UI.corner`, `TweenService` (only `GameFx`, the sanctioned file, uses it, unchanged), `rbxassetid`, `math.random`, or non-ASCII in the new client/shared files or specs. Tunables are in `Config.ArcadeHud` (no inline text size; `arcadescreens` enforces it). `ResampleMode = Pixelated` is set in the one `pixelated()` helper used by `sprite` and `image9`. Met.

### (3) Lifecycle
Fine: `ArcadeShell.conn` (RenderStepped) is disconnected in `destroy`; the panel and all children are destroyed; per-button connections die with their instances; `GameFx.steps`, `pop`, `burst`, `word`, `nudge` and the `Leave` revert all check `IsDescendantOf(game)` before touching instances; `pop`/`word` parent to the panel so they die with it. The one leak is the chase loop (Major above).

### (4) Performance
Per frame: only `tick()`, which returns early without a turn ring and only rewrites the ring on change. Instance count is the Major above.

### (5) Spec strength (mutations on a scratch copy in the scratchpad, `src/` untouched)
| Mutation | Spec | Caught |
| --- | --- | --- |
| `Gap` 9 to 3 | arcadelayout | yes (BrickBuddies, Snake: smallest gap 6 px or more) |
| `TextSize` 24 to 22 | arcadescreens | yes ("one text size ... got 22") |
| `IntroBulbHz` 1.25 to 4 | arcadescreens, gameshellrules | yes (both) |
| `Bar` 39 to 36 | arcadelayout, arcadescreens | NO (Minor above) |
`ArcadeLayout`, `ArcadeScenery`, `GameFxRules` are pure and loaded under Lune, so they are testable.

### (6) Motion
`IntroBulbHz` 1.25 is under `MaxFlashHz` (spec checks, mutation proved). `chase` uses `GameFxRules.blinkPeriod`; under reduced motion it holds group 1 lit and starts no loop; `steps` jumps to the end; `nudge` is skipped. Pop/burst/word are single events, not repeating blinks. Met in code; reduced motion not run in Studio (pack admits it).

### Acceptance criteria
| Criterion | Status | Where |
| --- | --- | --- |
| Shell and HUD match the mockup on three devices | needs Studio | no compare image yet (pack Hand-off says so); `arcadelayout` covers geometry |
| Intro card: up to 3 pictograms and 8 words | met in code / needs Studio for look | `Config.ArcadeHud.Pictos = 3`, `ArcadeShell.intro` caps at `H.Pictos`; words from `GameCopy.pictos` |
| GameFx clamps: nothing above 3 Hz, reduced motion skips motion | met | `GameFx.chase/steps/nudge`, `arcadescreens` line 211, `gameshellrules` |

**Missing or untestable criteria**: no criterion covers instance budget (Major 2), cleanup on destroy mid-intro (Major 1), or R-0024 criteria 3 and 4 as wired: the Hand-off says `shell:score`, `streak`, `nearMiss` are not yet called by any game (G3 to G5), so "every scoring event has feedback" is not yet true; R-0024 (3) and (4) stay unverified.

**Missing tests**: a destroy-during-intro scenario (stub `task`) and an `ArcadeStage` instance-count ceiling.

**Test plan**: rows exist (mockup match L4 todo, 5-second intro L4 todo, clamps L1). `gameshellrules` and `gamelayout` exist and pass; the L4 rows belong to the Studio agents.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Stage instance count on large screens | needs Studio count | docs/cards/arcade-hud-juice.md | ArcadeStage count ceiling in `arcadescreens` plus a Studio instance count at 1375x974 |
| Intro chase loop leak | fix first | same | new destroy-mid-intro test |
| Judge round, ui-reviewer contact sheet, reduced-motion run | needs Studio | same | per pack Hand-off |

## Re-review (pass 1 of 2) of fix commit 2e91bc4
**Verdict** - pass. `scripts/check.sh --summary`: all checks passed (108286 checks, 127 spec files).

| Previous finding | Status | file:line |
| --- | --- | --- |
| Major: intro leaks the chase loop and `onDone` on a dead shell | fixed | `IntroRun` registers `stopChase` with `run:onEnd`; `ArcadeShell:destroy` calls `self.introRun:cancel()` (ArcadeShell.luau ~405); the countdown checks `run:alive()`; `cancel` never calls `onDone` (IntroRun.luau cancel) |
| Major: one ImageLabel per tile over the whole screen | fixed | `ArcadeScenery.plan` skips tiles under the opaque field (not for the see-through Bagel Tennis table) and `ArcadeStage.build` draws one `ScaleType.Tile` image per region plus `b` cells; `Config.ArcadeHud.StageBudget = 600`, enforced in `plan`. Spec checks count <= budget on 3 devices; real Studio count still unmeasured |
| Minor: strip height not pinned | fixed | arcadelayout.spec: `Bar == 13 * AP`, art heights equal Bar |
| Minor: nudge double call | fixed | GameFx.nudge token attribute `NudgeToken` |
| Minor: pack boxes | not checked off (docs only, depends on the ui-reviewer pass) |

**Mutations on a scratch copy (src untouched):**
- (a) remove cleanup run in `IntroRun:cancel` caught (3 failed in introrun); remove `self.introRun:cancel()` in `ArcadeShell` caught (1 failed). Note this second check is a source-string search, so it only proves the call text exists.
- (b) tile hiding off caught by arcadescreens ("no tile region lies wholly under the field", 3 failed); with the budget loop off as well it is still caught only by that check, so the budget ceiling is only exercised on the stock plan.
- (c) `Bar` 39 to 36 caught: arcadelayout 8 failed.

**IntroRun leak check:** `cleanups` is cleared before running; `onEnd` after finish runs at once; `finish` after `cancel` and `cancel` after `finish` are no-ops; a second `intro()` cancels the first run. The `task.delay` on the digits-off path calls `run:finish()`, a no-op after cancel. No leak found.

**New findings:** none.
