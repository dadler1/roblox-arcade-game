# Launch wave LS1: rehearsal in Studio (2026-11-23)

Result: 17 of 20 rows pass. 3 rows fail: `mog_beats`, the back items and the aura plate text size. I did not set any requirement to `verified`. I did not save, publish or push the place, and I changed no file except this report and its evidence folder.

Owner: `ls1-rehearsal`. Studio: "The Mog Arcade" (studio id a86e644c). Cards: 6aeacd0b, 6aeacd1a, 6b04a0c7.

## Code state

| Point | Git HEAD |
| --- | --- |
| Start of the run | `71c7ad6` |
| End of the run | `9e0c091` |
| Code that Studio ran | `71c7ad6` (the `/sync` check gave `0 differ (278 scripts)` before and after each stretch) |

Rojo was down. Studio already matched `71c7ad6`, so I did not push scripts. The builders committed LB1, LB2 and LB3 work during the run. So Studio does not hold those commits. Every result below is for `71c7ad6`.

A builder changed four files in the working tree during stretch 1 (the first `restore` row `sync_after` failed on them). I moved the receiver to a copy of `71c7ad6` (`git archive`) so that the next stretches compared Studio with a fixed code state. All later `sync` and `sync_after` rows passed.

## Results

Result words: pass, fail, not run. Evidence is under `docs/reviews/launch-ls1-rehearsal-evidence/`. Studio refuses HTTP from a playtest, so the playtest cannot post its report. So I did not file the PART lines. The rows come from the answer lines that the evidence files hold.

| # | Row | Result | Evidence |
| --- | --- | --- | --- |
| 1 | Sync check, `0 differ` | pass | `stretch1-world-stations.txt` (prepare) |
| 2 | Stretch 1: `boot`, `world` (23 rows), `client_world` (8), `stations` (14) | pass | `stretch1-world-stations.txt` |
| 3 | `hall_redressed` (138 of 138 parts) in all 4 stretches | pass | all four stretch files |
| 4 | `zone_grade` (Prize Hall 1.40, 0.24 warmer than the loop 1.30) | pass | `stretch1-world-stations.txt` |
| 5 | `zone_grades` (13 of 13 rooms) | pass | `stretch2-living-regulars.txt` |
| 6 | Console rows, 4 stretches (0 errors, 1 allowlisted warning each) | pass | all four stretch files |
| 7 | CandyUfo console warning gone (the console holds no CandyUfo line) | pass | `stretch2-living-regulars.txt`, `stretch3-casual-mog.txt` |
| 8 | Ball pit built at runtime: console and 36 budgets pass with it (`Workspace.Venue.BallPit` stood in the playtest) | pass | `stretch1-world-stations.txt` |
| 9 | Seats 94 of 94, wheel, contract, reachability 110 of 110, assets 345 loaded, first hint | pass | `stretch1-world-stations.txt` |
| 10 | Stretch 2: `living` (6 rows), `regulars_press` (6 of 6 started a challenge) | pass | `stretch2-living-regulars.txt` |
| 11 | Stretch 3: `mog_start`, `aura_checks`, `aura_return` | pass | `stretch3-casual-mog.txt` |
| 12 | Stretch 3: `mog_beats` at Normal priority (all beats within 25 ms) | fail | `stretch3-casual-mog.txt` |
| 13 | Stretch 4: tournament to the champion (Bonus Benny after 26 s) | pass | `stretch4-tournament.txt` |
| 14 | `door-clearance` on the saved venue (0 offenders at 8.5) | pass | `stretch5-audits-750x381.txt` |
| 15 | `hat-audit`, hats (49 hats, worst fitted 1.15, limit 1.40) | pass | `stretch5-audits-750x381.txt` |
| 16 | `hat-audit`, back items (limit 1.49 torso heights) | fail | `stretch5-audits-750x381.txt` |
| 17 | `measure-ui` HUD at 750x381 (16 centring rows pass, no button under 44 px) | pass | `stretch5-audits-750x381.txt` |
| 18 | `measure-ui` aura plate at 750x381 (text sizes 30, 22 and 13) | fail | `stretch5-audits-750x381.txt` |
| 19 | `measure-ui` Style menu at 750x381 (no button under 44 px, no overlap) | pass | `stretch5-audits-750x381.txt` |
| 20 | `measure-ui` scoreboards at 750x381 (Snack Drop score, time and best readable) | pass | `snackdrop-750x381.jpg`, `stretch5-audits-750x381.txt` |

`mog_start` and `mog_beats` ran with Studio at Normal priority and with no player client and no computer-use input. I reset Studio to BelowNormal after (read back: BelowNormal).

## Findings

1. **`mog_beats` fails at Normal priority (card 6b04a0c7).** A new player sees the duel cutscene run normally. Two camera sweeps start 28 to 33 ms late in every battle. These are the second sweep of the opening and the first sweep after the first reveal. In battle 1 the first warp was 81 ms late. A control battle at BelowNormal gave the same two late sweeps (+32 and +33 ms). So the priority is not the cause. The 25 ms limit or the sweep plan needs a decision. All other beats were 0 to 17 ms.
2. **Four back items are over the 1.49 limit (card 6aeacd1a).** A new player sees a regular who wears huge back items. `JoystickJetpack` is 39.93 torso heights (most likely a measuring fault or a mesh at the wrong scale). `PaddleWings` is 1.66 and `CrystalWings` is 1.52. `RainbowWings` is 1.49 (at the limit within rounding). The result is the same as in run 2. Daniel must look at the four items.
3. **The word AURA is 13 px.** A new player on a phone sees the word AURA at 13 px on the HUD and on the plate above each head. Both are under 16 px. Commit `9e0c091` (LB2) sets the word to 16 px after this run. Studio did not run it. This finding was also in run 2.
4. **The audit lists a stack of hidden scoreboard tabs.** In Snack Drop at 750x381 the audit lists the tab row You, Today and All-time 7 times at one place. The screenshot shows none of them. This is an audit false alarm or a hidden layer. The audit also lists the title `Snack Drop` at 14 px and partly above the screen. No player sees it. It needs a look only if the tabs ever show.
5. **Process: the playtest cannot post.** The report parts did not reach the receiver, so `finish` did not run. Daniel can allow `127.0.0.1:34891` for playtests to remove the hand copy.

## What was simulated

- The tournament is real except that the server makes the player's picks. The regulars pick for themselves.
- `regulars_press` calls the prompt handler directly. It is not a real key, tap or pad press.
- The rehearsal takes seats through `StationService`. Nobody clicked a button.
- I opened the Style menu with the DevCommands `menu` command.

## Not tested

- The saved place holds no ball pit. I tested the runtime pit only. The backup after the pit did not run.
- The code of LB1, LB2 and LB3 (commits after `71c7ad6`).
- Phone portrait (401x778) and tablet (1375x1032) for `measure-ui`. Contact sheets. Filmstrips.
- The arena scoreboard on the big screen at device size. Only `mirrors_active` ran.
- A real key press on a regular. A second player.

## Wall times

| Stretch | Lock | Time | Tool calls |
| --- | --- | --- | --- |
| 1 world and stations | 19:31:03 to 19:33:31 | 2.5 min | 13 |
| 2 living and regulars | 19:34:19 to 19:36:38 | 2.3 min | 11 |
| 3 casual mog (3 battles) | 19:36:46 to 19:38:36 | 1.8 min | 20 |
| 4 tournament | 19:38:46 to 19:39:36 | 0.8 min | 11 |
| 5 audits at 750x381 | 19:39:56 to 19:41:07 | 1.2 min | 11 |

All stretches stayed under the 5 minute limit. The plan in the skill (about 4 minutes per stretch) is too long by a factor of two.

The receiver ran on port 34891 and I stopped it at the end. The lock is free. Studio is in Edit and the simulator is off. No `UIAudit` folder remains.

## Hand-off

- Done: report and evidence for LS1 (rehearsal stretches 1 to 4, `door-clearance`, `hat-audit`, `measure-ui` at 750x381, `mog_beats` at Normal priority). Code state `71c7ad6`.
- Unverified: LB1, LB2 and LB3 code in Studio (run `sync-to-head.py` first). `measure-ui` on 401x778 and 1375x1032. Ball pit in the saved place.
- Files held: none, released.
- Next session needs: `docs/reviews/launch-ls1-rehearsal.md`, then `docs/reviews/launch-ls1-rehearsal-evidence/`. Decide the `mog_beats` limit and the back items before the verifier lane runs.
- Outstanding items: `mog_beats` sweeps 28 to 33 ms late (card 6b04a0c7, a decision). Back items over the limit, `JoystickJetpack` 39.93 (card 6aeacd1a, Needs Human). AURA word 13 px (new card). Hidden scoreboard tabs in the audit (new card, low). Allow HTTP from playtests to the receiver (Needs Human).
