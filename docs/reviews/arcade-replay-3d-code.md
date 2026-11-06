## Code review: arcade-replay-3d (G5, commit f85d09a) (review)
Lane: UI · Risk: high · Trends brief: current (last run 2026-11-01, review again by 2026-12-31)
Requirements: R-0024 (criteria 1 to 5), R-0028 (1, 2), R-0033 (1, 2, 4)

**Verdict:** fix first. There is no Blocker and there are 2 Majors. **Payout safety is proven for this diff** (see Risk checks): no line that sends, samples, tags or steps changed meaning, and the scratch-copy mutations below show the two specs catch each kind of break. The two Majors are an unverified handler-order dependency in Snack Drop's Leave key, which could forfeit on the first tap, and a Test plan that does not cover the pack's criteria or the required layers.

**Checks:** `scripts/check.sh --summary`: 108,997 checks, 0 failed, 131 spec files, all checks passed (whole working tree). Targeted runs all passed: `replaycontract` 77, `arcadescore3d` 82, `gamekit` 124, `billboard` 343, `arcadenear` 23, `arcadescreens` 393, `racers` 22 and `snackdrop` 12.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | src/client/Games/SnackDrop.luau:175-179 (with src/client/ArcadeShell.luau:164-183) | The game's own `leaveButton.Activated` handler decides whether to send `{ forfeit = true }` by reading `shell.leaveCap.held`. The shell's handler sets that flag on the same event. This only works if the shell's handler runs first. Roblox does not document the order of two connections to one signal: Immediate mode historically ran them last-connected-first, and the place's `SignalBehavior` is not pinned anywhere in the repo. The Lune spec (arcadescore3d.spec.luau:298-326) sets `held` by hand, so it cannot see the order. Leave was not tapped in Studio (the Studio round ended on the clock). | If the game's handler runs first, the first tap sees `held == false` and sends the forfeit at once. The server's `finish()` ends the paid round on one tap, with no "Sure?" confirm. A child brushing the Leave key loses the round. | Make the read order-proof: inside the handler, `task.defer(function() if not shell.leaveCap.held and not shell.leaveCap.hit.Active then leaveNow() end end)`, or have `ArcadeShell` expose an `onForfeit` hook that the game adds to. Keep the marker line `ctx.send({ forfeit = true })` as it is. Then do one Studio check: tap Leave once in Snack Drop and confirm the round continues. |
| Major | docs/cards/arcade-replay-3d.md:57-61 | The Test plan has two rows (AR-a final, AR-g), both still `todo`. It does not list the specs that carry the evidence (`arcadescore3d`, `billboard`, `arcadenear`, `arcadescreens`). It has no rows for R-0024 criteria 1 to 4 (contact sheet, five-second objective, feedback and reduced motion, overlaps with `gamelayout` / `overlap-audit` / `measure-ui`), R-0028 criterion 1 (`economy` spec) or R-0033 criteria 1, 2 and 4. A UI-lane card at Risk high needs L1 + L2 + an L4 device-matrix row and a re-run after fixes (`docs/testing.md:204-211`). The G4 review raised the same Major for arcade-replay-2d. | The verifier lane cannot tell which test proves which criterion. The L4 device rows (750x381, 401x778, 1375x1032) have no owner or status, so "built" can drift to "verified" without the contact sheet. | Rewrite the plan with one row per criterion (requirement id and number): layer, command, evidence path and status. Mark the L1 rows `pass` with the counts above, add the L4 rows for `ui-reviewer` and the engine round, and add the `economy` and `replaycontract` row for R-0028. |
| Minor | tests/specs/arcadescore3d.spec.luau:8, 435-460 | The Mountain Racers equality check compares only the end state (finish tick, x, d, speed, crashes, boosts). On a scratch copy, tagging each input after `Sim.step` instead of before it (one tick late on every change) still passed all 82 checks: a press and its release both shift by one tick, so the end state is unchanged. The header says the spec catches "a tick tag" move, which is not true for Racers. `replaycontract` does catch this (it fails on marker order), so payout safety holds. | A later edit that shifts the tag without touching a marker line, for example by computing `b` differently, could move steering by a tick near a rock. The crash then happens on one side and not the other, and nothing in Lune fails. | Record the client car's `{ tick, x, d }` at every send and assert that the server's car matches it after each `input` (`server.cars[1]` once `advance(upTo)` returns). Or add a bot lane change timed one tick before a rock. Fix the header claim. |
| Minor | src/client/Games/SnackDrop.luau:493, 544, 596 | The tab now advances the evaluator only to the last sample (`known`). That is the right fix for equality, but the stun is now seen up to one sample (0.1 s) plus a frame late. `stunned` stays false for that window and the catcher keeps walking (PlayerSpeed 16, so up to about 1.6 studs) after the ball or mower hit. Client and server still agree: the evaluator freezes the stun at its start, and the samples are shared. | The player sees the catcher slide on, then spin. It reads as a late hit. This is feel only; the score and payout are equal. | Accept and note it in the pack, or, during that window, draw the catcher at `evaluator:posAt(t)` once a stun's start is known. Do not change the sampling lines. |
| Minor | src/client/Games/SnackDrop.luau:172-174, 596 | Present before this ticket: on a Leave, the samples still in `pending` (up to 0.25 s) are never sent, because Main's forfeit arrives first. The tab counts events up to the last *taken* sample, and those include unsent ones. | The player leaves just after a catch. The tab showed it, but Results (the server) does not pay it. Results is authoritative, so no value is lost. | Optional: give the shell's forfeit hook a pre-forfeit callback so the game can flush `pending` first. This is a PO-approved contract edit, so log it with decision 7. |
| Minor | src/client/Games/MountainRacers.luau:479; src/client/GameHud.luau:255-263 | `setStat("progress")` runs every frame, and the `_track` setter has no change check: it writes the car's Position and 9 dash colours every time. | There are about 10 needless property writes a frame on a phone. This is small, but it is the per-frame pattern the G4 review asked to remove. | Return early in `_track`'s `set` when the pixel step is unchanged. |
| Minor | src/client/Games/MountainRacers.luau:608-624 | The half-screen touch steer skips only the two pads. A touch on the Leave key, or any other shell key, also holds a steer for as long as the finger is down. | The player presses Leave to arm it, and the car drifts left or right during the press. Only inputs are affected; the server replays them, so nothing can be exploited. | Also skip `shell.leaveCap.hit`'s rect in `overPad` (rename it `overKey`). |
| Minor | tests/specs/billboard.spec.luau:54-80 vs src/client/Games/SnackDrop.luau:182-196 | The spec that proves the arena fits below `safeTop` and clear of the keycap copies the game's region code instead of calling it. | Someone edits the region in SnackDrop.luau (for example `left = padRect.x`). The spec still checks its own copy and passes. | Move the region computation into a pure function (for example `Billboard.snackRegion(layout, tuning)`), call it from both places, and keep the spec on it. |

### Acceptance criteria

| Criterion | Status | Where |
|---|---|---|
| AR-a final: `gamekit` allow-list empty | met | gamekit.spec.luau:26 (`ALLOW = {}`), with the frozen BASELINE kept (:30-39). The spec still fails a game that misses a kit item: on a scratch copy, TweenService in SnackDrop, a raw `Color3.fromRGB` in MountainRacers and `UI.button(` in SnackDrop each made `gamekit` fail (1 of 125). |
| AR-g: `replaycontract` checksums and markers unchanged | met | 77/0. `git diff f85d09a~1 f85d09a -- src/shared/Sim src/server src/shared/Net* tests/specs/replaycontract.spec.luau` is empty. The Config diff only adds `Config.ArcadeHud.Tuning.MountainRacers` and `.SnackDrop` (not hashed, not read by Sim or the server). `GameLayout.MinPlay.SnackDrop` is client layout only. |
| AR-g: Results score = game's own score, one round each | met in Lune; needs Studio for the engine round | arcadescore3d: Snack Drop seeds 1 to 6 scored 50, 150, 130, 170, 220 and 130 (5 to 18 catches, golden catches included), with the tab = server = sum of pops. Racers seeds 1 to 3 finished with 1, 1 and 4 crashes and 0, 1 and 1 boosts, all equal to the server. Studio showed only a 10-point Snack Drop round and Racers practice runs. |
| R-0024 (1), (2), R-0033 (1), (2), (4): one arcade look, five-second objective, retro, pop | needs Studio | `ui-reviewer` contact sheet on 3 devices and the judge round (not run) |
| R-0024 (3): feedback per scoring event, near-miss where it suits, nothing above 3 Hz, reduced motion | met in code; needs Studio to see | Catch: `shell:score` + `streak` (SnackDrop:474-479). Crash, boost and finish: `flash` + Sfx (MountainRacers:410-424). The blinks run at `BlinkStep` 5, i.e. 2.5 Hz (SnackDrop:621, 655). Reduced motion skips the blinks, the speed lines and the hill drift (SnackDrop:621, 655; MountainRacers:482, 547). The stun spin (SnackDrop:507) ignores reduced motion, as before this ticket. |
| R-0024 (4): 0 overlaps, play minimums | partly met | The Snack Drop field is 708x309 at 750x323. The play region is x120..702 and y39..264 (field px), below safeTop 46 (screen) and right of the pad (27..132 screen). Portrait 401x720 gives y39..564, above the pad. `billboard` checks the fit on 3 devices. `overlap-audit` and `measure-ui` were not run (needs Studio). |
| R-0024 (5) / R-0028 (1): no payout, cap, score rule or points-per-ticket change | met | The hashes of `Config.Payouts.*`, `Config.SnackDrop`, `Config.MountainRacers`, both server modules and every Sim module are unchanged (`replaycontract`). |
| R-0028 (2): objective changes only as E cards | met | Nothing built. Snack Drop Frenzy is listed as a proposal only (pack:76 item 8). |

### Missing or untestable criteria
- Leave behaviour (one tap arms, two taps forfeit) has no criterion and no engine check. See the first Major.
- The dusk or night choice by seed parity, the mirrored mower (negative `Size.X`, SnackDrop:321) and the half-screen touch steer have no criterion. Each can only be seen in Studio or on a device.
- "Snack Drop stays full-bleed with the pad at an edge" (pack:65) is a design rule with no row in the Acceptance criteria. It is checked here (field 708x309, `shell.panel.Visible` is in arcadescreens' `never` list), but no criterion names it.

### Risk checks (Risk high)
- **Value safety:** no ticket, Flex, item or Robux path is touched. The payout inputs are the client's reports. On a scratch copy of `src/`, `tests/` and `tools/` (deleted afterwards):
  - **Racers:** the input tag moved after `Sim.step`, a send moved before the step loop and `Sim.new` removed. Each one fails `replaycontract`. Dropping the release reports (a non-marker line) fails `arcadescore3d` (16 checks). Halving the progress tab fails it (3).
  - **Snack Drop:** a sample taken before the move, the samples sent after `done` and the schedule seed changed each fail both specs. The old live-time evaluator bound (`known = t`, a non-marker line) fails `arcadescore3d` (8). Three broken HUD score sources also fail it: the tab as caught x 10 (3), the tab one catch short (6) and pops that ignore the golden snack (3).
  - **Survivors:** a uniform +0.05 s clock skew passes both specs. It is consistent, inside the server's `TIME_SLACK`, and pays the same, so it is not a payout defect. The Racers one-tick lag is caught only by `replaycontract` (Minor above).
- **Remote abuse:** there is no new or changed remote or payload. The second forfeit on a Leave (Main's plus the file's) is ignored by `SnackDrop:finish()`, which returns on `not self.alive` (server SnackDrop.luau:100-103).
- **Persistence:** none touched.
- **Receipts and purchases:** none touched. The PolicyService gate is unaffected.
- **Changed lines that touch input, tick, seed, score or send:**
  - Racers 441-461: the step loop matches the old file line for line. `nearCheck` runs only the pure reads `Sim.crashed` and `Sim.airborne` after a step (Racer.luau:67-77). Obstacles are sorted by d (checked on 200 seeds).
  - Snack Drop 546-584: the move, sample and send block matches the old file line for line. Lines 596-610 change only the evaluator's bound and when `hazardTarget` is first cached. Both now read only sampled path, which is what makes the tab equal the server.

### Lifecycle and mobile cost
- **Mountain Racers:** `destroy` disconnects RenderStepped, InputChanged, the pad, panel and InputEnded connections and unbinds `RacerKeys`. `celebrate`'s delayed bursts check `alive` and `field:IsDescendantOf(game)` (398-405).
- **Snack Drop:** `destroy` disconnects all connections and unbinds `SnackDropMove`. The viewport, parts, clone and sprites live under `shell.body`, which `ArcadeShell:destroy` removes with the panel (ArcadeShell.luau:102-112, 403-410). Snack Drop no longer touches `workspace.CurrentCamera`, so nothing needs restoring. It has no delayed callbacks.
- **Cost:** the Racers viewport holds the same road, kerb and grass segments as before. Rocks and pines are now pooled sprites instead of parts, so the part count falls. Statics are windowed to `RenderDepth` 190 ahead and 25 behind, and the sprite pool is bounded by the window. Snack Drop has about 45 floor and counter parts plus the clone and one shadow per falling item, destroyed on land, catch or miss (SnackDrop:498-501, 661-666). No pool or table grows across rounds: each mount builds fresh locals.

### Conventions
- `--!nonstrict` on all four new and changed Luau files. The changed files are ASCII only.
- No `UICorner`, `UIStroke`, `Color3.*`, TweenService or `TextSize` in either game. Colours come from `ArcadePalette` and sprites from `GameHud` / `GameAssets`.
- The new tunables are in `Config.ArcadeHud.Tuning`. File constants that remain: `SLOPE`, `SEGMENT`, `FOV`, `SAMPLE_EVERY` and `SEND_EVERY`. The last two are contract markers; the others were there before.
- The pure logic is in `shared/Billboard` and `shared/ArcadeNear`, each with a spec.
- The text-size ratchet rows for both games are 0 (arcadescreens).

### Missing tests
- Per-report Racers state equality (Minor above).
- Permanent copies of the replay mutations above in `tests/mutation/mutations.luau`, so they are re-proved on every contract change. The G4 review asked for this too, and it was not done.
- A Lune test of the real shell and game Leave handlers together. With the order-proof fix this becomes a plain unit check of the deferred read.

### Test plan
| Row | Layer | Exists | Passes |
|---|---|---|---|
| AR-a final: `lune run tests/run gamekit` | L1 | yes | yes (124/0; mutations caught) |
| AR-g: `replaycontract` | L1 | yes | yes (77/0) |
| AR-g: `racers`, `snackdrop` | L1 | yes | yes (22/0, 12/0) |
| AR-g: `arcadescore3d` (not listed in the plan) | L1/L2-style | yes | yes (82/0) |
| AR-g: one round each in Studio | L4 | partly (Snack Drop at 10 points; Racers practice only) | left to the Studio agents |
| R-0024 (1) to (4), R-0033: contact sheet, overlap and measure on 3 devices | L4 | no row | left to the Studio agents |

### Lessons and lenses applied
- **Quality lesson 2026-11-04** ("the NPCs freeze when I am far from them": level of detail may change update rate, never whether a visible thing moves). Racers' culling only skips sprites that are out of view, and the cars are always drawn. It passes.
- **Quality lesson 2026-11-01** (the top-games bar) and the **zone-aesthetic map**: not applicable at code level. These are in-game screens on `ArcadePalette`, not a venue zone. The look is `ui-reviewer`'s.
- **Design review lens** (code level only; the `frontend-design` skill is not available in this session):
  - Motion: the blinks are under 3 Hz and reduced motion is honoured, except the stun spin, which was there before.
  - Palette: tokens only.
  - Hierarchy and the full-bleed field: measured above.
  - Lenses that need pixels: left to `ui-reviewer`.
- **Trends:** current. None of the code-reviewer guidance applies (duels, pets, emitters, perks, analytics), so no trend changed what I checked.

### Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Make Snack Drop's Leave read order-proof; tap Leave once in the engine | Major; Studio never exercised Leave | docs/cards/arcade-replay-3d.md | Code fix + arcadescore3d case + one Studio tap |
| Rewrite the Test plan per criterion with the L4 device rows | Major | docs/cards/arcade-replay-3d.md | Re-review pass 2 |
| Per-report Racers equality and the spec header claim | Minor test gap | docs/cards/arcade-replay-3d.md | The mr-tag-after-step mutation fails `arcadescore3d` |
| Stun shown up to 0.1 s late; the progress track's per-frame writes; Leave-key touch steers; billboard spec copies the region code | Minors | docs/cards/arcade-replay-3d.md | Re-review pass 2 |
| Flush pending samples before a forfeit (present before this ticket) | Needs a PO-approved contract edit (decision 7) | docs/cards/arcade-replay-3d.md | PO decision |
| Replay mutations kept in `tests/mutation/mutations.luau` | Not built (G4 and G5) | docs/cards/arcade-replay-3d.md | `lune run tests/mutation/run replay` all caught |
| Engine round with 3 or more catches, a two-player race, the night stage, reduced motion, touch, contact sheet and judge round | Studio only | docs/cards/arcade-replay-3d.md (Hand-off items 2 to 5) | Studio and `ui-reviewer` evidence |

---

## Code review: arcade-replay-3d (fix commit 5620637 on f85d09a) (re-review pass 1 of 2)
Lane: UI · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict:** ready for this card. The 2 Majors and 4 of the 6 Minors are fixed. The other two Minors are left, with reasons, and both reasons hold (see below). The audit items are fixed. All three required proofs hold. There is 1 new Minor, which needs Studio to see. One thing outside this diff: the whole-tree `scripts/check.sh` run is red, because the suite took 90.0 s against a 90 s budget. This diff did not cause it: the one spec it changed got faster.

**Checks:**
- `scripts/check.sh --summary`: 109,041 checks, 0 failed. It still ends in "FAIL suite time budget exceeded: 90.0s > 90s".
- A lone `lune run tests/run` took 89.3 s. The slowest specs are fuzz.scenario 12.1 s, tickets.scenario 8.5 s and venuev2 5.3 s.
- `arcadescore3d` takes 2.0 s alone on this commit and 2.6 s on f85d09a (measured on a scratch copy), so this diff took time off the suite.
- The suite is sitting on its limit, and that is a suite-wide item (see Outstanding items).
- Targeted runs: `replaycontract` 77/0, `arcadescore3d` 99/0, `billboard` 352/0.

### Required proofs
1. **The contract is untouched.**
   - `git diff f85d09a 5620637 -- src/shared/Sim src/server tests/specs/replaycontract.spec.luau` is empty (0 lines), and `replaycontract` passes 77/0.
   - Racers: in the step loop (MountainRacers.luau:550-567), the bits, the `{ c.tick + 1, b }` tag, `Sim.step`, `ctx.send({ inputs = pending, upTo = c.tick })`, `Gen.generate(ctx.seed or 1)` (:177) and `Sim.new(track)` (:783) are all outside the diff's changed lines. The only changes nearby are that the RenderStepped closure became `local function step` and that `showWindow(c.d)` was added at :574, after the loop and the send.
   - Snack Drop: the move, sample and send block and `Sim.schedule(data.seed)` keep their text. `onState` now returns early unless `seed` and `startAt` are both present. Before, a missing `startAt` silently started with `startAt = nil`. The schedule is built from the same seed.
   - `finished` moved to the top of the mount (:172). The step closure binds the same local, because the old declaration was removed.
2. **The mutations fail their specs** (on a scratch copy, deleted afterwards).
   - No window (`lo, hi = 1, segCount`): `arcadescore3d` fails 2. Never destroying a segment that falls behind fails 2. `TrackAhead = 30` fails 1 (the "never fewer than 40 parts" check).
   - A synchronous Leave read (the `task.defer` removed) fails 1, on the game-first order. Removing the `forfeitSent = true` guard fails 2.
   - The old Minors are now caught: the Racers tag one tick late (`c.tick + 2`) fails 4 (the per-report sync), and `snackRegion` ignoring the pad fails `billboard` 2.
   - **Why the Leave fix cannot forfeit on one tap.** The shell's handler sets `held = true` on an "armed" press (ArcadeShell.luau:166-170). It does that synchronously, inside the same Activated dispatch. The game's handler only queues a deferred read (SnackDrop.luau:185-191), and that read runs after every handler of the event:
     - Immediate signal mode, either connection order: the deferred thread runs when the current resumption cycle ends, after both handlers have returned.
     - Deferred signal mode: both handlers are queued, and the game's `task.defer` is queued behind them.
     - So the read always sees `held == true` after an arming tap.
     - A tap inside the guard window leaves `held` true, so nothing is sent.
     - Only a "fire" press calls `revert()` (held = false). It also sets `Active = false` (:179-182), so the key cannot fire again.
     - The arming press bumps `token`, so the previous ConfirmSeconds `task.delay` cannot clear `held` before the deferred read.
     - If Main's forfeit destroys the screen first, `alive` is false and the file sends nothing (Main's own report stands).
   - The spec drives both orders (arcadescore3d.spec "Leave forfeits once ... with the shell's/game's handler first"). The builder's Studio check covers Snack Drop: Return on `LeaveHit`, one press kept the panel up and the second pair reached Results.
3. **The windowed track changes nothing the player can see in play.**
   - The segment parts live only in the ViewportFrame's WorldModel. Nothing raycasts or reads them: grep finds no `Raycast` or `GetPartsIn` in the file, and the Sim reads the `track` table only.
   - Logs, bumps, ramps and boosts are built 360 units ahead (`TrackAhead`), which is beyond the 190 at which rock, post and banner sprites appear (`RenderDepth`). Every obstacle part exists before the car is in sight of it.
   - The checkered line is built in `finishSeg` once the car is within about 360. The banner and posts are sprites placed from `statics`, as before.
   - Removal behind: a segment is destroyed once it falls about 60 behind the car. The longest piece, a wall, reaches 42 units forward of its bucket, so its far end is at least about 18 behind the car. The camera sits about 13 behind and looks forward.
   - The spec also shows the race still finishes and the server's car equals the client's after every report while the window runs.

### Previous findings
| Previous finding | Status | file:line |
|---|---|---|
| Major: Snack Drop Leave depends on handler order | fixed (deferred read, sent once, never after the clock; both orders in Lune; Snack Drop Studio check done) | src/client/Games/SnackDrop.luau:176-191; tests/specs/arcadescore3d.spec.luau "Leave forfeits once" |
| Major: Test plan | fixed: one row per criterion with layer, command, evidence and real status. The L4 rows are honest todos for ui-reviewer and Studio | docs/cards/arcade-replay-3d.md:57-80 |
| Minor: Racers equality checked the end state only | fixed: after every report the server's car equals the client's (tick, x, d); the tag mutation fails 4 checks; the header is corrected | tests/specs/arcadescore3d.spec.luau:466-482, 563-566 |
| Minor: stun shown up to 0.1 s late | not fixed, accepted in the pack (Hand-off (b)). **Right call:** it affects feel only, and score and payout are equal. Drawing the catcher at the stun point would snap it a second time when the stun ends. | src/client/Games/SnackDrop.luau (evaluator bound, unchanged) |
| Minor: pending samples not flushed before forfeit | not fixed, needs a contract edit (Hand-off (a)). **Right call:** a flush needs a new or moved `ctx.send` line, which changes the marker list `replaycontract` pins. Main's forfeit also fires inside the shell's handler before the game could run, so the fix needs a pre-forfeit hook in ArcadeShell. Results is authoritative, so no value is lost. Keep it as PO decision 7. | src/client/ArcadeShell.luau:178-183 |
| Minor: progress track writes every frame | fixed: progress quantised to 60 steps, every `setStat` is write-on-change, hills redraw only on a drift change, speed lines toggle Visible on change | src/client/Games/MountainRacers.luau:438-444, 591, 595, 662-667 |
| Minor: the Leave key's touch also steers | fixed: `overKey` also skips `shell.leaveButton` | src/client/Games/MountainRacers.luau:719-733 |
| Minor: billboard spec checked its own copy | fixed: `Billboard.snackRegion` is called by the game and the spec; the region mutation fails 2 | src/shared/Billboard.luau:49-72; src/client/Games/SnackDrop.luau:194; tests/specs/billboard.spec.luau:66 |

### Roblox audit items
| Item | Status | file:line |
|---|---|---|
| Snack Drop Leave order (task.defer) | fixed | SnackDrop.luau:185-191 |
| Studio tap of Leave in both games | Snack Drop done (keyboard Return on `LeaveHit`, which fires the same Activated). **Racers not done** (seat still in its join countdown). Racers has no Leave handler of its own, only the shell's, so the risk is low. | pack Hand-off (1) |
| Pack Test plan | fixed | pack:57-80 |
| Racers builds the whole track up front | fixed: a 20-unit segment window, 60 behind and 360 ahead, in Config. Lune: 1,307 parts for the whole road, 71 to 147 during a race. Studio: 134 | MountainRacers.luau:183-340; Config.luau:1112-1113 |
| Part-count spec | exists, and fails with the window removed | arcadescore3d.spec "only the road near the car exists as parts" |
| The Racers Leave key also steers | fixed | MountainRacers.luau:719-737 |
| Per-frame property writes | fixed in both games (the sprite pool writes on change, sprite sizes are cached, stats write on change). `GameHud.setSprite` does not touch Size (GameHud.luau:77-84), so the cached `seen.w/h` stay true | MountainRacers.luau:376-425; SnackDrop.luau:300-375 |
| Snack Drop stun lateness | accepted (above) | n/a |
| billboard.spec copy | fixed | above |
| Nil checks for startAt and seed | fixed: Snack Drop waits with a warning (:777-781). Racers warns on a missing seed (:88-90) and still starts only on `startAt` (:782) | as listed |
| Forfeit sent once, with a flush | sent once: fixed (:178-183). Flush: left (contract edit), correctly | above |
| Mouse drag inset | fixed: the press and its updates both read `InputObject.Position`, which is in the same space as `AbsolutePosition` on the `Game` ScreenGui (IgnoreGuiInset is false by default; Main.client.luau:311) | SnackDrop.luau:406-436, 454-460 |
| Nil pads | fixed: `if movePad then`, `readStick` checks `movePad`, `snackRegion` checks `layout.pads`, `bindPad(nil)` is a no-op | SnackDrop.luau:411; Billboard.luau:55; MountainRacers.luau:704-705 |
| WindowFocusReleased resets | fixed in both. In Racers, a key still down when focus returns is ignored on release (`keyDown` cleared) and counted again on the next press; `math.max(0, …)` keeps the counts from going negative. Snack Drop has a Lune case | SnackDrop.luau:449-453; MountainRacers.luau:755-762 |
| alive flag, walkTrack and BindAction cleanup | fixed: Snack Drop `alive` is checked in `step` and in the deferred Leave read; `walkTrack:Stop()` runs on destroy; both games bind their action and connect RenderStepped last | SnackDrop.luau:172, 768-772, 795-800; MountainRacers.luau:769-778, 805-812 |
| Missing seed warning | fixed (Racers :89, Snack Drop :780) | as listed |

### New findings
| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor (needs Studio) | src/client/Games/MountainRacers.luau:322-340; Config.luau:1112 | Before this fix, the road, the grass and the walls ran to the horizon. They now stop 360 units ahead. The road drops 0.12 per unit (`SLOPE`), so the edge sits about 8 degrees below the horizon. That is inside the 70-degree FOV, about 30 px under the horizon on a 323 px field. Segments also appear at that edge as the car advances. Quality lesson 2026-11-04 says level of detail must not change what the player sees. | On a straight stretch the player may see the grass bands end in a hard line, with a 20-unit block appearing every few frames at the far edge. The pack notes 134 parts in Studio, but there is no screenshot of the far edge after the fix. | Look at one Racers frame on a straight and on a bend in Studio. If the edge or the appearing blocks show, raise `TrackAhead` (parts grow linearly, about 7 per 20 units) or fade the last two segments toward the stage's ground colour. |

### Missing or untestable criteria
- The Leave tap in Racers is only covered by the shell's own handler. No Lune case or Studio tap covers it.
- How far ahead the road can be seen (the new Minor) has no criterion, and only a screenshot can check it.

### Risk checks (Risk high)
- **Value safety:** no ticket, Flex, item or Robux path changed. The payout inputs (the send, tag, step and seed lines) did not move: proof 1, plus the tag mutation now caught by `arcadescore3d`.
- **Remote abuse:** no new remote or payload. The file's forfeit is now sent at most once per mount (:178-183). The server ignores a second forfeit anyway.
- **Persistence, receipts and purchases:** not touched.

### Test plan
| Row | Layer | Exists | Passes |
|---|---|---|---|
| gamekit (allow-list empty) | L1 | yes | yes (in the full suite) |
| replaycontract | L1 | yes | yes (77/0) |
| arcadescore3d (equality every report, Leave in both orders, focus loss, part count) | L1/L2-style | yes | yes (99/0) |
| billboard (region is the game's own) | L1 | yes | yes (352/0) |
| economy, racers, snackdrop, arcadescreens, arcadenear | L1 | yes | yes (in the full suite, 0 failed) |
| L4 rows (3 devices, contact sheet, judge round, reduced motion, overlap and measure, engine round with 3 or more catches, two-player race, Racers Leave tap) | L4 | rows present, todo | left to the Studio agents |

### Lessons and lenses applied
- **Quality lesson 2026-11-04 (level of detail):** applied to the track window. The obstacles are safe. The far-edge horizon gives the new Minor, which needs Studio.
- **Design review lens:** this diff changes no pixels except where the road ends (above). The `frontend-design` skill is not available in this session.
- **Trends:** current. None of the code-reviewer guidance applies, so no trend changed what I checked.

### Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| The suite time budget is 90.0 s against a 90 s limit, so `check.sh` is red on the whole tree | Shared suite cost (fuzz.scenario 12.1 s, tickets.scenario 8.5 s); not this card, whose spec got 0.6 s faster | n/a (suite-wide; owner: whoever holds `tests/`) | `scripts/check.sh --summary` green with headroom |
| Racers road edge 360 ahead, seen in Studio | new Minor, needs Studio | docs/cards/arcade-replay-3d.md | One screenshot on a straight and on a bend |
| Racers Leave tap in Studio | the seat was in its join countdown | docs/cards/arcade-replay-3d.md | One tap keeps the race going; a second pair reaches Results |
| Flush pending samples before a forfeit | needs a PO-approved contract edit and a shell pre-forfeit hook | docs/cards/arcade-replay-3d.md (decision 7) | PO decision |
| L4 device rows, contact sheet, judge round, engine round with 3 or more catches, two-player race, night stage, reduced motion, touch | Studio only | docs/cards/arcade-replay-3d.md | ui-reviewer and Studio evidence |
| Replay mutations kept in `tests/mutation/mutations.luau` | still not built (G4, G5) | docs/cards/arcade-replay-3d.md | `lune run tests/mutation/run replay` all caught |
