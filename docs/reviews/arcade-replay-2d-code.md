## Code review: arcade-replay-2d, slice G4, commit 0c5ff71 (review)
Lane: UI · Risk: high · Trends brief: current (review by 2026-12-31). The code-reviewer guidance covers duels, pets, emitters, perks and analytics ids, and none of that is in this diff, so no trend changed what I checked.
Requirements: R-0033, R-0024 (criteria 1 to 5, presentation side), R-0028 (criterion 1).

**Verdict:** fix first. There are 2 Majors and no Blocker. Payout safety is proven for this diff (see Risk checks). The Majors are a Snake feedback bug on the grace-save path and a missing automated check for acceptance criterion 2.

**Checks:** `scripts/check.sh --summary` passed: 108335 checks, 0 failed, 127 spec files, "All checks passed". The touched specs also pass: `replaycontract` 77/0, `snake` 6/0, `basket` 22/0, `runescape` 18/0, `economy` 287/0, `arcadescreens` 339/0, `gamekit` 237/0.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | src/client/Games/Snake.luau:315-319, 238-240 | `crashShown` is set as soon as the snake dies during the grace window, and nothing resets it. `rewindWith` can bring the snake back to life (the "late turn saves a crash" path the file header advertises), but `crashShown` stays true. | 1. The player turns late and is saved. They see "CRASHED!" (and `breakChain` plays ComboBreak and clears the flame), then "CLOSE!". 2. They eat more fruit and build a new chain. 3. They really crash. No "CRASHED!" flash appears, `breakChain` never runs, and the flame stays lit on the final screen. | In `rewindWith`, when `wasDead and not s.dead`, set `crashShown = false`. Better still, show the crash flash and the chain break only once `finished` is true, after the grace window, so a saved crash never flashes. Presentation only, no marker line moves. |
| Major | docs/cards/arcade-replay-2d.md:59-63; tests/specs/replaycontract.spec.luau:163-183 | Acceptance criterion 2 ("Results score equals the game's own final score") has no automated check, and its L4 evidence is weak: Snake was checked on a 0-fruit round and Basket Toss with 1 basket. The Test plan rows are keyed AR-g and AR-i, not to the three criteria, and are still `todo`. `replaycontract` pins only the marker lines. On a scratch copy, three changes outside the markers that alter what is sent or stepped all passed `replaycontract`: `latch.jump` never cleared (RunEscape:449), `GRACE` 0.45 changed to 0.9 (Snake:35), and `roundTime` shifted by 0.2 s (BasketToss:236). | A later presentation slice edits a non-marker input line (latch, grace, time base). Every spec stays green, the HUD drifts from the server replay, and honest players get lower payouts. Nothing catches it before Studio. | Add an L1 spec per game that loads the client file through `tests/lib/loader.luau` (it already fakes `RenderStepped` and the clock) with a stub shell that records `setStat("score")` and a `ctx` that collects payloads. Drive a scripted input list (Snake turns, including a grace rewind and 3 or more fruit; Basket Toss 3 or more shots; Run and Escape jumps and fire to an escape). Feed the payloads to `src/server/Games/<Game>.luau` and assert the server result equals the last HUD value. Until then, mark criterion 2 "needs Studio" and play the fruit and basket rounds. Rewrite the Test plan with one row per criterion. |
| Minor | src/client/Games/RunEscape.luau:414-419 | The score tab shows `s.points` only. Results' "score" is `points + bonus` (StationService.luau:246). This was already so before this slice. | After an escape the tab says 40 while Results says "score 52". Results does show the breakdown, so the two only disagree on the word "score". | On the `door` event, set the score stat to `s.points + Sim.bonus(s)` (a read-only use of the sim), or label the tab "tokens". |
| Minor | src/client/Games/RunEscape.luau:351-359, 369 | The token spin frames and the rainbow tint step at 5 Hz even under reduced motion. Style guide rule 6 (`docs/ui/arcade-retro-style.md:14`): "reduced motion holds the lit frame". | A reduced-motion player still sees every coin spin and the rainbow token cycle colours 5 times a second. | Hold `frameAt` at 0 when `UI.reducedMotion()`. |
| Minor | src/client/Games/Snake.luau:38-39; src/client/Games/RunEscape.luau:43-45 | New tunables are file locals: `CHAIN_STEPS`, `SQUEEZE_SECONDS`, `PHEW_GAP`, `PHEW_SECONDS`, `BLINK_STEP`. The convention is "tunables in `Config`". | Tuning near-miss or chain feel needs a code edit in three files, not one `Config.ArcadeHud` block. | Move them to `Config.ArcadeHud.<Game>`, which is not hashed by `replaycontract` (only `Config.<Game>` and `Config.Payouts.<Game>` are). |
| Minor | src/client/Games/Snake.luau:269-296; src/client/Games/RunEscape.luau:352-370 | Every frame rewrites `Image`, `ImageRectOffset` and `ImageRectSize` (through `GameHud.setSprite`) for every segment, token and drop, plus Position, Size, ZIndex and Visible, even when nothing changed. | A 60-segment snake makes about 600 property writes a frame on a mid phone. It is cheap per write but pure waste. | Cache the last sprite name per ImageLabel and skip `setSprite` when it is unchanged. |

**Acceptance criteria**

| Criterion | Status | Where |
|---|---|---|
| `replaycontract` checksums unchanged after the build | met | `lune run tests/run replaycontract` 77/0. The commit touches only the 3 client files, 2 specs and the pack (`git show --stat 0c5ff71`). It changes no `src/shared/Sim/*`, `src/server/*`, `Config`, `Net` or `replaycontract.spec.luau`. |
| One round of each game: Results score equals the game's own final score | needs Studio (evidence insufficient) | The HUD reads `s.fruit` (Snake:310-313), `shownScore += shot.points` after `Sim.shoot` (BasketToss:313-318) and `s.points` (RunEscape:414-418). The Sim-level replay equality specs exist: snake.spec:69, basket.spec:124, runescape.spec:149. The builder's Studio rounds were Snake with 0 fruit and Basket Toss with 1 basket. |
| Any change to `Sim/`, `Config.Payouts` or the server replay is a stop sign | met | None in the diff. |
| R-0028 (1): no payout, cap, score rule or points-per-ticket change | met | `economy` 287/0 and unchanged. The `Config.Payouts.*` hashes in `replaycontract` still match. Golden fruit and perfect run appear only as proposals in the pack Hand-off. |

**Missing or untestable criteria:** No criterion covers the new input surfaces: Snake swipes and Basket Toss aim from `shell.panel` anywhere on the screen, and the Run and Escape `shell.pads` (L = BLAST, R = JUMP) with touch anywhere else meaning jump. No criterion covers the near-miss triggers either (Snake squeeze and grace save, Basket Toss rim touch, Run and Escape crusher and bot clearance). R-0024 criteria 1 to 5 and R-0033 are visual and belong to the `ui-reviewer` contact sheet and the judge round. Criterion 2 is not verifiable as written ("one round") unless the round has a non-zero score; it should say "3 or more fruit / baskets, and one escaped run".

**Risk checks** (high, all four run):
- **Value safety and the replay contract (proven for this diff).** The marker lines are unchanged in text and order. Mutations on a scratch copy (scripts in my scratchpad: `mutate.py`, `mutate2.py`) all made `replaycontract` fail: the RunEscape pending-insert block moved below the `Sim.step` loop, the RunEscape tag `s.tick + 1` changed to `s.tick`, the Snake `report` moved above `Sim.step`, the Snake reported step changed to `step - 1`, the Basket Toss `ctx.send` moved above `Sim.shoot`, and the Basket Toss payload sending raw `aim, power`. I also compared, line by line, every non-marker line that feeds the sim against the parent commit, and all are identical: Snake `doStep`, `rewindWith`, `steer`, the RenderStepped step/progress/done loop and the key map; Basket Toss `roundTime`, `ready`, `aimAt`, `release`, the charge/aim code in the loop, the done condition and the key map; Run and Escape `currentBits`, `press`, latches, `flush`, the tick loop and the key map. The only input change is where a press is heard: `field` became `shell.panel`, and the old touch buttons became `shell.pads`, now guarded against double presses by `pointer[input]` and `overPad`. That changes which bits a press produces, not how they are tagged or replayed.
- **HUD values come from the sim and are never written back.** `squeezed`, `onEat`, `onEvent`, the crusher and bot clearance checks and `Sim.moverAt`/`crusherAt`/`botAt`/`hoopX`/`bonus` only read, and the helpers are pure (Sim/RunEscape.luau:48-79, 387). `shell:score`, `streak`, `nearMiss` and `flash` are visual only (ArcadeShell.luau:238-321). The juice's `os.clock` use does not reach the sim.
- **Remote abuse.** No remote is new or changed. The payloads are unchanged, and `arcadescreens` now checks that no game sends a score of its own.
- **Persistence and receipts.** Not touched.

**Lifecycle (item 4):** All three `destroy` functions disconnect RenderStepped, the panel/UIS connections and the Run and Escape pad connections (`conns`), and unbind their ContextAction. Basket Toss sets `alive = false`, and its swish `task.delay` and `task.spawn` check both `alive` and the token (BasketToss:292-306). The Run and Escape dust puff checks `IsDescendantOf(game)` (RunEscape:263-267). The `GameFx` word, pop, burst and nudge callbacks all check `IsDescendantOf(game)`. Instances live under `shell.body`/`panel`, which `ArcadeShell:destroy` removes (ArcadeShell.luau:408; Main.client.luau:316-317). Only the session bests (`bestFruit`, `bestPoints`) carry across rounds, by design. I found no leak.

**Conventions (item 5):** all three files start `--!nonstrict`, are tab-indented, ASCII only (0 bytes over 127), and use no UICorner, UIStroke, TextSize, raw `Color3`, TweenService or GameArt. Colours come from `ArcadePalette` and sprites from `GameHud`/`GameAssets` sheets. Every `GameCopy` key used exists (GameCopy.luau:45-89), as do the `Config.ArcadeHud.Events` and `Streak.Games` entries for the three games.

**Text-size ratchet (item 6):** The Snake, BasketToss and RunEscape rows were set to 0, and the `no-tweenservice`/`no-raw-colours` gamekit allowances were removed. Mutations: adding `TextSize = 18` to Snake fails `arcadescreens` twice (ratchet and ban), and adding `Color3.fromRGB` to RunEscape fails it once. Raising the Snake row to 1 alone still passes, as expected (the row is a ceiling), but the per-game `TextSize` ban in the new replay block still catches any literal size.

**Design review lens** (code-level only; the contact sheet is `ui-reviewer`'s): Lens 5, motion: the fruit bob, the crusher shake and the token bob honour reduced motion, but the token spin and rainbow do not (Minor above). The safe blink is 2.5 Hz, under `MaxFlashHz = 3`. Lens 8, palette: the `ArcadePalette` tokens are used throughout. Lenses 1, 2, 9 and 11 need Studio.

**Quality lessons applied:** the 2026-11-01 top-Roblox bar and the 2026-11-04 "games share one art system" row were checked through the shared shell and sheet usage. The other rows (cabinets, venue, NPCs, roofs) do not touch this diff.

**Missing tests:** An L1 client-file-to-server equality spec per game (see the second Major). Permanent copies of the six replay mutations above in `tests/mutation/mutations.luau`, so they are re-proved on every contract change.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| AR-g `replaycontract` | L1 | yes | yes (77/0) |
| AR-g `snake`, `basket`, `runescape` | L1 | yes (Sim-level replay equality) | yes (6, 22, 18 checks) |
| AR-g one round each, Results against the tab | L4 | partly (Snake 0 fruit, Basket Toss 1 basket) | left to the Studio agents |
| AR-i `economy` unchanged | L1 | yes | yes (287/0) |
| Criterion 2 automated (client file to server replay) | L1 | no | n/a |

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Snake `crashShown` reset after a grace save | Needs a builder fix | docs/cards/arcade-replay-2d.md | Re-review shows the flash and chain break only after `finished`, or a reset in `rewindWith` |
| L1 client-to-server score-equality spec for Snake, Basket Toss and Run and Escape | Not written | docs/cards/arcade-replay-2d.md | A new spec passes, and the latch/grace/roundTime mutations make it fail |
| Studio rounds: Snake with 3 or more fruit, Basket Toss with 3 or more baskets, one escaped Run and Escape, Results against the tab | Builder saw only 0 fruit and 1 basket | docs/cards/arcade-replay-2d.md | Evidence in docs/reviews/arcade-replay-2d-*.md |
| Add the six replay mutations to `tests/mutation/mutations.luau` | Run ad hoc only | docs/cards/arcade-replay-2d.md | `lune run tests/mutation/run replay` kills all six |
| Minors: RunEscape score tab and bonus, reduced-motion token frames, tunables to Config, sprite-write caching | Low severity | docs/cards/arcade-replay-2d.md | Re-review pass 2 |

## Re-review

## Code review: arcade-replay-2d, fix commit 8c43bd4 on 0c5ff71 (re-review pass 1 of 2)
Lane: UI · Risk: high · Trends brief: current (review again by 2026-12-31). No trend applies to this diff (no duels, pets, emitters, perks or analytics ids), so none changed what I checked.

**Verdict:** ready (pass). No Blocker, Major or Minor is open. What is left is Studio evidence for Daniel (below), not a code defect.

**Checks:** `scripts/check.sh --summary`: 108604 checks, 0 failed, 128 spec files, "All checks passed". `lune run tests/run arcadescore`: 269/0. `lune run tests/run replaycontract`: 77/0.

| Previous finding | Status | file:line |
|---|---|---|
| Major: Snake `crashShown` set during the grace window, so a saved crash flashed "CRASHED!", broke the chain, and the real crash later had no word and a lit flame | fixed | src/client/Games/Snake.luau:327-338. The word, the sound and `breakChain` now wait for `finished`. A saved crash shows only the near miss, and the final crash is announced once. A new best replaces the crash word, which is a design choice and not a defect. Covered by arcadescore.spec.luau:329-398 (no word after the save, exactly one "crashed!", and it comes after `send:done`). |
| Major: criterion 2 had no automated Results-score equality check | fixed | tests/specs/arcadescore.spec.luau (new, 680 lines). It loads the real client file and the real server module for each game, drives them with a scripted bot and asserts that the server result equals the shell's `score` stat. Snake: 3 or more fruit (spec:292-327). Basket Toss: 3 or more baskets, with each shot's tag equal to the expected release time (spec:401-499). Run and Escape: a non-zero score, plus the input-bit window check (spec:555-652). The pack Test plan now has one row per criterion (docs/cards/arcade-replay-2d.md:59-65). |
| Minor: the Run and Escape tab showed `s.points` while Results shows `points + bonus` | fixed | src/client/Games/RunEscape.luau:463-470 (`total = s.points + Sim.bonus(s)`, a read-only use of the pure function at Sim/RunEscape.luau:387-392, the same one `Sim.result` uses). The session best now includes the bonus too, which matches Results. Spec:654-679. |
| Minor: the token spin and rainbow ignored reduced motion | fixed | src/client/Games/RunEscape.luau:387-388 (`frameAt = 0` under `UI.reducedMotion()`). It feeds the spin frames, the rainbow tint and the drop frames, so all three hold. |
| Minor: tunables were file locals | fixed | src/shared/Config.luau:1094-1108 (`Config.ArcadeHud.Tuning.Snake/RunEscape`); Snake.luau:38, RunEscape.luau:43. This table is not hashed by `replaycontract`, and nothing in Sim or server reads it (grep). |
| Minor: per-frame sprite and property writes | fixed | Snake.luau:123-129 and 296-311 (`show` caches the sprite name; ImageTransparency and Visible are written only when they change; the per-frame Size write is gone, and `cellPx` is fixed at mount, Snake.luau:66). RunEscape.luau:303-315 (`show`, `vis`) and 317-449: ground, platforms, movers, crushers, bots, tokens, the door and flags are culled to the window plus `CullMargin`. The near-miss checks stay correct because the runner is always inside the window. BasketToss.luau:48-59 (`put` writes only on change) and its uses at 398-508. |

**PO audit items**

| Item | Status | Where |
|---|---|---|
| Snake crash flash and streak flame after a saved crash | fixed | as the first Major above |
| No automated Results-score equality (a new Lune spec) | fixed | tests/specs/arcadescore.spec.luau |
| Run and Escape HUD score vs the Results time bonus | fixed | RunEscape.luau:465 |
| Reduced motion for the coin spin and rainbow | fixed | RunEscape.luau:388 |
| Tunables to Config | fixed | Config.luau:1096 |
| Per-frame sprite writes and culling (Snake, Run and Escape, Basket Toss) | fixed | as the last Minor above |
| Basket Toss: Space cancel | fixed | BasketToss.luau:571-576. A Cancel state on Space drops the charge without a shot. Space can't end a mouse or touch charge (`not chargeInput`) and does not restart one in progress. |
| Basket Toss: second touch | fixed | BasketToss.luau:515-560. `chargeInput` pins the charging finger. A second touch can't start a charge (`not pressed`), can't aim (`isCharger` in InputChanged) and can't release. A cancelled touch drops the charge (554-556). The only paths that set `pressed = false` (`release` at 271 and `cancelCharge` at 528) leave no stale `chargeInput`, so a later Space charge can't get stuck. |
| Basket Toss: nil `startAt` | fixed | BasketToss.luau:597. The round waits for both `seed` and `startAt`. The server always sends both in one message (src/server/Games/BasketToss.luau:31-32), so this can't stall a real round. |
| Run and Escape: missing seed | fixed (as a diagnostic) | RunEscape.luau:104-106 warns. Both sides still fall back to `ctx.seed or 1` (server RunEscape.luau:22), so the courses still match. `Main.client.luau:344` passes `start.seed`. |

**New findings in the changed lines:** none. I checked the following. The cull inside the crusher and bot loops does not suppress a near miss (the runner sits at `RUNNER_AT` inside the window). `Sim.botAt` is now called for dead bots, which is pure and costs nothing. The flame's AnchorPoint moved to creation (BasketToss.luau:150), so the per-frame write is gone with the same result. The head's ZIndex is set at creation, and pool index 1 is always the head.

**Required proofs**
1. **No Sim, server, payout or remote change.** `git diff --stat 0c5ff71 8c43bd4 -- src/shared/Sim src/server src/shared/Config.luau` lists only `src/shared/Config.luau | 15 +` (the new `ArcadeHud.Tuning` block, presentation only). `replaycontract` passes 77/0, and `economy` passes inside the full suite.
2. **The spec has teeth.** I ran 8 mutations on a scratch copy of `src/` and `tests/` (script `mut.py` in my scratchpad), and `arcadescore` failed on every one:
   - the Run and Escape tab drops the time bonus (got 3, expected 75)
   - the Run and Escape tab total is +1
   - the Snake tab shows fruit - 1 (got 4, expected 3)
   - the Basket Toss tab adds +1 per basket
   - `latch.jump` is never cleared (the jump bit was on outside the key window 2460 times)
   - Snake `GRACE` changed from 0.45 to 0.9
   - Basket Toss `roundTime` shifted by +0.2 s (12 shot-tag checks failed)
   - the Snake crash flash restored on `deathAt`

   Those include the three replay-input mutations that slipped past `replaycontract` in the first review. The rounds score above zero: Snake 3 or more fruit (spec:315-318), Basket Toss 3 or more baskets (spec:480), and a Run and Escape score above 0 with points above 0 (spec:579-582).
3. **No input send or step line moved.** The diff touches no Snake `doStep`, `rewindWith`, `steer` or report; no Basket Toss `roundTime` (242-244), `release` or `ctx.send` (271-286); and no Run and Escape pending insert, `Sim.step` loop or latch clear (RunEscape.luau:483-502). The Basket Toss changes decide only which press starts or ends a charge, not how a shot is timed or tagged, and spec:491-497 pins each tag to the expected release time.

**Does the Lune spec cover the Studio gap?** Mostly. It proves the client file's tab equals the server module's payout for Snake rounds of 3 or more fruit and Basket Toss rounds of 3 or more baskets, which the Studio rounds (0 fruit, 1 basket) never reached. Still not verified:
- The engine path: StationService, the Results text and the real `GetServerTimeNow` jitter.
- A real escape scored end to end against the server. The bonus test teleports the client state and compares the tab with `Sim.bonus`, which is the same function the server's `Sim.result` uses, but no L1 run escapes the course legitimately.
- The touch behaviour: a second finger and a cancelled touch on a real device, the pads, and swipe-anywhere.

**Acceptance criteria**

| Criterion | Status | Where |
|---|---|---|
| 1. `replaycontract` unchanged | met | 77/0 |
| 2. The Results score equals the game's own final score | met at L1, needs Studio for the engine path | arcadescore 269/0; the L4 rows in the pack are still partial |
| 3. No Sim, payout or server-replay change | met | proof 1 |
| R-0028 (1): no payout change | met | economy passes, and the Config.Payouts hashes are unchanged |

**Risk checks (high):** Value safety: no payout input changed (proofs 1 and 3), and the spec now catches HUD-to-payout drift. Remote abuse: no remote changed, and the payloads are identical. Persistence and receipts: not touched.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| 1 `replaycontract` | L1 | yes | yes (77/0) |
| 2 `arcadescore` | L1 | yes | yes (269/0; 8 of 8 mutations killed) |
| 2, in the engine | L4 | partly | left to the Studio agents |
| 3 `replaycontract`, `economy` | L1 | yes | yes |

**Quality lessons applied:** the top-Roblox bar (the reduced motion and held frames match the style guide). No venue, cabinet or NPC rows apply. Design review lens: lens 5 (motion) is now met at the code level, and lenses 1, 2, 9 and 11 still need Studio.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Studio rounds: Snake 3 or more fruit, Basket Toss 3 or more baskets, one escaped Run and Escape, Results against the tab | The engine couldn't be driven closely enough | docs/cards/arcade-replay-2d.md | Evidence in docs/reviews/arcade-replay-2d-*.md |
| Touch check on a device: second finger and cancelled touch in Basket Toss, Run and Escape pads, Snake swipe | Needs a device | docs/cards/arcade-replay-2d.md | L4 device run |
| Copy the replay mutations into `tests/mutation/mutations.luau` | Not part of this fix | docs/cards/arcade-replay-2d.md | `lune run tests/mutation/run replay` kills them |
| `ui-reviewer` contact sheet and judge round on three devices | Separate lane | docs/cards/arcade-replay-2d.md | ui-reviewer report |
