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
