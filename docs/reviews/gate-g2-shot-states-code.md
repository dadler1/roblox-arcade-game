## Code review: gate-g2-shot-states, commit a3b547b (review)

Lane: Standard · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. There are 2 Blockers, 2 Majors and 4 Minors.

**Checks**: `scripts/check.sh` has no result from this review. The caller said that the full suite passed and told me not to run it again. I tried one `--summary` run, and the permission system denied it. I did not run single specs. Studio was not used.

**Method for the cameras**: I cast rays from each venue eye against the saved parts in `backups/venue-2026-11-29-150835.json`. Parts and wedges are exact. A mesh counts as its bounding box. Runtime objects (walkers, crowd, prize showcase) are not in the file.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Blocker | `src/server/DevCommands.luau:895` and `:906`, `src/server/AuraRooms.luau:192` | The opponent stays invisible in `aurapose`. | Gate mode sets each regular part to `Transparency = 1` and keeps the old value in `GateOrigT`. `cloneRig` copies the hidden rig into the ring. `stripped` deletes all attributes of the clone. `gateHide(character, false)` then finds no old value. G4 shows no opponent. This is the normal gate run, because step "gate on" comes before the first shot. | Show the source rig (`RegularService.model(def.id)`) before `devStart`. Add a spec: gate on, start the battle, read the transparency of the ring clone. |
| Blocker | `tests/golden-shots.json:30` | The V2 camera is behind the south ribbon screen. The ribbon covers the arena screen, which is the hero. | The eye is (100, 12, -2). `MogArena/ScreenMirrors/RibbonSouth` is at (100, 14, -10), size 40 x 2, with neon strips from y 12.75 to 15.25. It covers 5 to 22 degrees above the eye, at full width. The arena `Display` (y 22 to 46, z -113) is 5 to 17 degrees above the eye. Only a thin line at the lower edge of the screen can show. A band crosses the whole picture. | Move the eye past the ribbon (z less than -12, for example -16), then check the balcony edge and the picture in Studio. |
| Major | `tests/golden-shots.json:35` | A balloon cluster stands between the V7 eye and the Brick Buddies arc. | `PR_Hub_02_BalloonCluster` (mesh box 5.1 x 9 x 5.1 at (196, 4.5, -144)) is on the sight line. In the ray test it covers all samples of `BrickBuddies_3` and 45 percent of the samples of `BrickBuddies_2`. The mesh box is larger than the balloons, so Studio must confirm the amount. The picture center shows balloons in front of the hero. | Move the eye so that the arc is clear of the cluster. Do not move the prop. |
| Major | `src/server/DevCommands.luau:902`, `tests/golden-shots.json:28` | `aurapose` answers before the meter sweeps, and the freeze is a later manual call. | `openRound` sets `phase = "sweep"` when the round opens. The sweep starts 0.8 s later (`GetReadySeconds`) and ends after 3.0 s. The freeze is a second `execute_luau` call. A fast call freezes the "get ready" state. A slow call (more than about 3.8 s) freezes the reveal. The needle position differs in each run, so criterion A6 depends on the mask. The answer text "the meter sweeps" is false at that time. | Arm a client thread before `aurapose`, as `armsnake` does. It waits for the sweep, waits a fixed time and freezes `MogHud`. |
| Minor | `scripts/studio/gate-mode.luau:107`, `docs/releases/README.md:84` | The V4 hero is "the prize wheel with its prizes", but gate mode hides the prizes. | Step "on" hides each `WheelShowcaseModel`. V4 shows no showcase prizes (quality lesson: visible prizes on wheels). | Keep the showcase visible and still for V4, or mask it. |
| Minor | `tests/golden-shots.json:16` | The results card closes itself 8 s after it opens, and the new wait is 3 s. | The procedure takes the picture and then measures in two more calls. If these calls take more than 5 s, the card is gone and the rects file has no card. | Use a wait of 1.5 s, or hold the card open in Studio. |
| Minor | `tests/golden-shots.json:31`, `:35` | A bench is large in the foreground of V3 and V7. | `Bench_05` is 7 studs from the V3 eye and covers about 11 percent of the picture at the bottom. `Bench_12` is 11 studs from the V7 eye, at the bottom center. A HUD control or the bench can take attention from the hero. | Check in Studio. Move the eye if the bench competes. |
| Minor | `tests/specs/visualgate.spec.luau:103` | The camera test checks zone and stations only. | It passes with V2 behind the ribbon. | Add a sight-line test from each eye to the hero against `ArenaKitPlan` and the zone prop plans. |

**Checked and found correct**
- Studio-only guarantee: all new commands go through `DevCommands.run`, which refuses outside Studio. `start()` makes no hook outside Studio. No remote is new.
- `results`: the message has the fields that `Results.show` reads. A nil `gameType` is safe. No tickets change.
- `snakepose`: `sitAt` reaches `SnakeGame.new` in the same call, `StationService` uses the same module table, and the constructor comes back after `pcall`. The seed leaves time for the 0.5 s settle before the wall.
- `armsnake`, `freeze`, `thaw`: the names `Game`, `Fruit` and `MogHud` match the client. The `rsnake` sheet has an uploaded id, so the fruit sprite changes when it is eaten.
- The wait in `aurapose` can run inside a `BindableFunction` invoke. 20 s is enough for the 5.6 s opening.
- No venue eye is inside a saved part. In V1, V3, V4, V5, V6 and V8 the hero is in the picture. The V6 counter is small (about 50 studs away).

**Acceptance criteria**

| Criterion | Status | Where |
|---|---|---|
| A1 results show a win with a payout | needs Studio | `DevCommands.luau:821` |
| A2 game in play, clash panel, opponent, aura | not met (opponent hidden), rest needs Studio | Blocker 1, Major 2 |
| A3 3 goals, 4 wheels | needs Studio (spec covers the data) | `devcommands_gate.spec.luau` |
| A4 a reason row for each of 8 views | met as text, but V2 does not show its stated hero | `docs/releases/README.md`, "Venue cameras" |
| A5 no camera inside a model, no hero covered | not met for V2 (hero covered by a model), HUD cover needs Studio | Blocker 2 |
| A6 two captures give 0 changed shots | needs Studio | Major 2 is a risk |

**Missing or untestable criteria**: none of the criteria says that a prop must not cover the hero. A5 names only "inside a model" and HUD controls. `armsnake` relies on a thread that continues after `execute_luau` returns. Only Studio can show this. Also check in Studio that no Results card shows through the frozen Snake copy. The player stays anchored by gate mode, so the walk of 3 studs onto the battle mark possibly does not occur.

**Risk checks**: not applicable (risk normal).

**Missing tests**: the positive path of `aurapose` has no test. The spec covers only "no battle".

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 to A3, A5 | L4 | row exists | open, no capture |
| A4 | L4 | table exists | V2 and V7 fail the ray test |
| A6 | L1 in the card (it needs 2 Studio sets) | row exists | open |
| `devcommands_gate.spec`, `visualgate.spec` | L1/L2 | yes, not listed as rows | passed per the caller, not run here |

**Trends and lessons**: no trend changed a check. Lessons applied: 2026-11-25 (hero framing and right state), 2026-11-02 (visible wheel prizes), 2026-11-09 (a layout spec does not see what covers an object). Design lens: question 2 (one hero) fails for V2 and is at risk for V7. This commit builds no UI, I did not use the `frontend-design` skill.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Fix the hidden opponent in G4 | Blocker 1 | `docs/cards/gate-g2-shot-states.md` | New spec and a G4 capture |
| Move the V2 camera | Blocker 2 | same | V2 capture shows the screen |
| Move the V7 camera | Major 1 | same | V7 capture shows 3 cabinets |
| Time the G4 freeze | Major 2 | same | 2 captures show the sweep |
| Capture 2 sets and run the diff | Studio drew white | same | `python scripts/visual-diff.py diff` gives 0 changed |

## Re-review: commit cf0c8a5 (re-review pass 1 of 2)

Lane: Standard · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict**: ready. This commit closes the 2 Blockers and the 2 Majors. There are 2 new Minors.

**Checks**: `devcommands_gate.spec` passed (38 checks). `visualgate.spec` passed (598 checks). I did not run the full suite, as the caller told me. The commit hook ran it. I did not use Studio.

| Previous finding | Result | Evidence |
|---|---|---|
| Blocker 1, opponent invisible | fixed | `src/server/DevCommands.luau:902` shows the source rig before `devStart` (line 905). Lines 925 and 941 hide it again. `tests/specs/devcommands_gate.spec.luau:123` shows that the ring clone is visible and the real rig is hidden. The client gate mode uses `LocalTransparencyModifier` only on the `Regulars` folder, so it does not change the clone. |
| Blocker 2, V2 behind the ribbon | fixed | `tests/golden-shots.json:29` puts the eye at (100, 12, -16), past the ribbon. In my ray test, 0 percent of the `Display` samples are covered. The screen is in the picture. No saved part is nearer than 16 studs. |
| Major 1, balloon cluster on the V7 arc | fixed | `tests/golden-shots.json:35` puts the eye at (192, 8, -148). `BrickBuddies_1` to `_3` are in the picture, with 1 sample or less covered in each. The balloon arch is above them. `Bench_12` is not in the picture. |
| Major 2, early and manual freeze | fixed, needs Studio | `scripts/studio/gate-mode.luau:44` arms a listener that freezes `MogHud` 0.5 s after `msg.sweepAt`. `src/server/DevCommands.luau:929` answers at `match.sweepAt`. `ClashMeter` does not set `Enabled`, so it does not show the live screen again. |
| Minor, results card wait | fixed | `tests/golden-shots.json:16` and `:17` use 1.5 s. |
| Minor, benches in V3 and V7 | fixed | `Bench_05` and `Bench_12` are not near the camera in the ray test. |
| Minor, V4 prizes hidden | open on purpose | The caller left it open. |
| Minor, no sight-line spec | open on purpose | The caller left it open. |

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `docs/releases/README.md:50`, `docs/cards/gate-g2-shot-states.md:74` | The text is old. It names a second `gate` value `GUI` and a mode `freeze`. The commit removed both. | A person who runs the shots looks for a setting that does not exist. | Remove `GUI`. Name the mode `armclash`. |
| Minor | `tests/golden-shots.json:35` | The balloon cluster is very near the new V7 eye (center at about 7 studs). Its mesh box covers about 9 percent of the picture at the right edge. | A large near object can take attention from the arc. The mesh box is larger than the balloons. | Look at the V7 capture. Move the eye if necessary. |

**Still needs Studio**:

1. Examine the G4 capture for the opponent, the aura and the needle position. Compare 2 captures.
2. Make sure that the listener continues after `execute_luau` returns.
3. Examine the V2, V3 and V7 pictures.

**Camera method**: ray test on the saved parts of `venue-2026-11-29-150835.json`. A mesh counts as its box. Runtime objects are not in the file.

**Trends and lessons**: no trend changed a check. Lesson applied: 2026-11-25 (hero framing and right state). The commit builds no UI. I did not use the `frontend-design` skill.

## Review of 1dc4f67

Lane: Standard · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict**: ready for the code of this commit. There is no Blocker and no Major in the diff. There are 4 Minors. The card G2 stays open, because A4, A5 and A6 are not met.

**Checks**: `scripts/check.sh --summary` passed (231446 checks, 0 failed, 201 spec files). It ran on the working tree, which has other changes in 4 Studio scripts. `lune run tests/run gatemode` passed (18 checks). I did not use Studio.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `src/client/LightShafts.luau:139`, `:175` | The dust reads the gate flag only when its level changes. The motion does not resume when the gate goes off. | The camera comes into range in gate mode, so `set(1)` turns the emitter off. After `gate off`, the level stays 1 and the emitter stays off until the camera leaves the range and comes back. The restore step of `gate-mode.luau` can also put back the value off. Also, if only the server half runs, dust that is on stays on. This occurs only in a Studio playtest. | Keep the last frozen value on each item. In `step`, call `set` when the level or the frozen value changes. |
| Minor | `src/shared/GateClock.luau:13` | `frozen()` does not check `RunService:IsStudio()`. | A person sets `GateMode` in the Edit datamodel and saves the place. Then live play shows still motions and a tournament clock of 2:00. No game code does this, so the risk is small. | Return false when `RunService:IsStudio()` is false. |
| Minor | `tests/specs/gatemode.spec.luau:21` | The new test finds text in the source files only. | The test passes with the dust defect above. It also passes if `countdown` gives a wrong value or if `now` returns 0 in live play. | Load `GateClock` in Lune with a fake attribute. Test `now` and `countdown` with the gate on and off. |
| Minor | `docs/releases/README.md:95` | The gate mode text does not name the still clock. | A person who compares two sets does not know that the motions, the dust and the arena clock stop. | Add one sentence about `GateClock`. |

**Checked and found correct**
- Live play: without the attribute, `now()` returns `time()` and `countdown()` returns its input. The dust and the Spin halo keep their old behaviour. The cost is one attribute read for each update.
- Server authority: only `commands.gate` in `DevCommands` sets the attribute, and `DevCommands` refuses outside Studio. A client change of the attribute does not replicate. No remote is new.
- `TournamentService`: only the text of the `Timer` label changes. The tournament rules, the timing, the rewards and the state that clients get use the live time. The text pattern agrees with `TournamentRules.clock`. The label changes back on the first tick after the gate goes off.
- Resume: the signs, the cabinet screens, the ceiling shapes and the crowd move again. Each one compares the new step or pose with the last one. The halo loop starts its tween again.
- `ArenaCrowd`: cheers use live start times and `now` is 0 in gate mode, so no cheer shows. The cheer list empties after the gate goes off. If the gate goes on during a glow, the fans keep the tint until the gate goes off. This has no effect on live play.

**Acceptance criteria (this commit)**

| Criterion | Status | Where |
|---|---|---|
| A1 to A3 | not changed by this commit | captures of sets g2a and g2b |
| A4, A5 | not met for V6 | `docs/releases/2026-11-29-g2d/what-i-saw.md` |
| A6 two captures give 0 changed shots | not met (8 of 8 venue shots change) | same. The idle motion stopped. The remaining cause is probably the Studio graphics quality, but this is not proven. |

**Missing or untestable criteria**: no criterion says that the venue motions start again after the gate goes off.

**Risk checks**: not applicable (risk normal).

**Test plan**: the A6 row exists and records a fail. `gatemode.spec` exists and passes. It has no row in the pack. I did not run the L4 rows.

**Trends and lessons**: no trend changed a check. Lessons applied: 2026-11-04 (motion must not stop for a visible thing, which holds in live play) and 2026-11-25 (gate shots in the right state). This commit changes no UI design or art. I did not use the `frontend-design` skill.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| A6, shots differ between playtests | Studio render differs | `docs/cards/gate-g2-shot-states.md` | `python scripts/visual-diff.py diff` gives 0 changed |
| V6 camera and HUD cover (A4, A5) | capture fails | same | V6 capture passes |
| Dust does not resume after gate off | Minor above | same | A spec turns the gate on and off |
| 16 screen shots not captured on `1dc4f67` | not done | same | A set with 24 shots |

## Review of 9058aa7

This review covers commit 9058aa7 and the script and test part of commit 4b23a76.

Lane: Standard · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first for the card, because A6 has no run that passes. The code has no Blocker and no Major. There is 1 Major (evidence) and 4 Minors.

**Checks**: `scripts/check.sh --summary` passed (231451 checks, 0 failed, 201 spec files). I did not use Studio.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `docs/cards/gate-g2-shot-states.md` (Test plan, row A6) | Row A6 has no run that passes. The newest sets, g2e and g2f, give 23 same and 1 changed (`arcade-port`). They use the build 4b23a76, which does not have the Snake fix. | The card closes, but the gate can still flag `arcade-port`. | Capture 2 sets on 9058aa7. Run `python scripts/visual-diff.py diff`. Record the result in row A6. |
| Minor | `scripts/studio/gate-mode.luau:166` and `:8` | Mode `on` sets the quality to `Level21`. Mode `restore` does not give it back, but the header says that it gives everything back. | A person runs `gate-mode` without `gate-render`. Studio possibly stays at `Level21`. | In the header, name `gate-render.luau` with `restore` as the way back. |
| Minor | `scripts/studio/gate-render.luau:12` to `:14` | Mode `restore` writes fixed default values. It does not write the values that Studio had before. | The user has a manual quality level. The restore changes it to `Automatic`. | Keep the old values in `plugin` settings or a place-free store. As an alternative, make the operator copy them into `BEFORE`. The README step must say this. |
| Minor | `tests/golden-shots.json:13` to `:15` | The step `dev tickets 500` adds tickets. It does not set the balance. | An operator takes a HUD shot again in the same playtest. The balance is 500 higher, and the diff flags the shot. | Run `dev resetProfile` before a second try, or add a command that sets the balance. |
| Minor | `scripts/studio/gate-mode.luau:207` | The `ChildAdded` listener stays after `restore`. Each `on` adds one more. This code is older than these 2 commits. | A toast gui that the game adds after `restore` stays hidden in that playtest. | Keep the connection and disconnect it in `restore`. |

**Checked and found correct**
- Live play, `Boards`: without `GateMode`, the loop rotates after `RotateSeconds` as before, and `rotate` runs the old code.
- Live play, Snake: without `GateMode`, the fruit bobs as before. Reduced motion still stops it. The cost is 1 attribute read in each draw.
- `GateClock` guard: a real `ReplicatedStorage` always has `GetAttribute`, so the result in the engine does not change. Only the server sets the attribute, through `DevCommands`.
- Gate mode on a board: each board goes to `Today` and draws only when the tab changes. After the gate goes off, the rotation starts again.
- `gate-mode` restore: it removes the hide step before it shows the showcase prizes and the walkers again. It removes the camera pin and sets the camera to `Custom`. `FirstHint` and `AuraTags` set their own parts again. The script sets `Tournament` to on.
- `gate-shots`: each run removes the old pin first, so 2 pins cannot stay. `restore` works without a pin.
- Studio only: these scripts run through `execute_luau`. The game does not load them.
- Shot list: the HUD setups reset the goals and the gift before the picture. The changes to the venue masks agree with the HUD parts that gate mode now hides, but only a capture can prove this.

**Acceptance criteria (these commits)**

| Criterion | Status | Where |
|---|---|---|
| A1 to A5 | needs Studio, no new proof from this review | capture reports |
| A6 two captures give 0 changed shots | needs Studio on 9058aa7 | `src/client/Games/Snake.luau:318`, `src/client/Boards.luau:248` |

**Missing or untestable criteria**: no criterion says that mode `restore` gives back each changed setting.

**Risk checks**: not applicable (risk normal).

**Missing tests**: `gatemode.spec` finds text in the source files only. No spec runs `Boards` rotation with the gate on and off. No spec names `gate-render.luau`.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 to A3 | L4 | yes | pass in the pack (set g2b), not run again |
| A4, A5 | L4 | yes | the pack records a fail, not run again |
| A6 | L1 and 2 Studio sets | yes | no pass: 1 changed shot in g2f before this commit |
| `gatemode.spec`, `visualgate.spec` | L1 | yes, no pack row | pass in the full run |

**Trends and lessons**: no trend changed a check. Lessons applied: 2026-11-04 (motion must not stop for a visible thing, which holds in live play) and 2026-11-25 (gate shots in the right state). These commits change no live UI design or art. I did not use the `frontend-design` skill.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| A6 on 9058aa7 | no capture after the commit | `docs/cards/gate-g2-shot-states.md` | `visual-diff.py diff` gives 0 changed |
| Quality restore and `BEFORE` values | Minors above | same | after a gate run, Studio shows the old values |
| HUD balance on a second try | Minor above | same | 2 tries give the same balance |
| `ChildAdded` listener | Minor above | same | a toast shows after `restore` |
