# Launch waves LS2, LS3 and LS4: live checks in Studio (2026-11-23)

Result: LS2 passes on 4 devices. LS3 passes for Basket Toss and the past-day pool. Mountain Racers did not finish. The tournament battle start fails. LS4 is partial: 3 of 4 devices ran and some NPCs did not start.

I set no requirement to `verified`. I did not save, publish or push the place. I changed no file except this report and its evidence folder.

Owner: `ls2-ls4-studio`. Studio: "The Mog Arcade" (studio id a86e644c). Cards: 6af8e9c5, 6afb635a, 6af5dc07, 6af5dc8e, 6afbd1b5, 6af7b481.

## Code state

| Point | Git HEAD |
| --- | --- |
| Start of the run | `54e13ae` |
| End of the run | `d9efe38` (builders committed LB4 and process files) |
| Code that Studio ran | `54e13ae` |

Rojo was down. The first `/sync` check gave 11 differences. A builder edits `src/server` in the working tree. So I started the receiver on a copy of `54e13ae` (`git archive`).

Then I pushed 11 scripts with the snippet of `sync-to-head.py`: `client/Progress`, `client/WaitingPanel`, `client/WheelMenu`, `server/DevCommands`, `server/Games/TurnGame`, `server/StationService`, `shared/ArcadeLayout`, `shared/Config`, `shared/GameLayout`, `shared/PoolLayout`, `shared/WheelLayout`. The re-check gave `0 differ (278 scripts)`. It gave `0 differ` again at the end. Studio holds no LB4 commit.

## Results

Result words: pass, fail, not run. Evidence is in `docs/reviews/launch-ls2-ls4-studio-evidence/`.

| Row | Result | Evidence |
| --- | --- | --- |
| LS2 live win panel and set-bonus line, 750x381 | pass | `ls2-live-clash-overlay.txt`, `ls2-750x381-win-panel.jpg` |
| LS2 same, 401x778 | pass | `ls2-live-clash-overlay.txt`, `ls2-401x778-win-panel.jpg` |
| LS2 same, 1375x1032 | pass | `ls2-live-clash-overlay.txt`, `ls2-1375x1032-win-panel.jpg`, `ls2-1375x1032-round-reveal.jpg` |
| LS2 same, 1032x1375 | pass | `ls2-live-clash-overlay.txt`, `ls2-1032x1375-win-panel.jpg` |
| LS2 safe area and Leave, Skip clear of the block (all states) | pass | `ls2-live-clash-overlay.txt` |
| LS2 camera beats in a live battle | pass | `ls2-live-clash-overlay.txt` (camera section) |
| LS2 Report next to Leave, Calm and Off camera modes | not run | practice bot has no Report |
| LS3 Basket Toss: HUD score equals Results score (real Space key) | pass | `ls3-arcade-scores-and-pool.txt`, `ls3-basket-toss-*.jpg` |
| LS3 Mountain Racers finish and score | fail (no finish) | `ls3-mountain-racers-dnf-results-1375x1032.jpg` |
| LS3 past-day pool roll with a real paid finish | pass | `ls3-arcade-scores-and-pool.txt` |
| LS3 earned-today card, 1375x1032 and 1032x1375 | pass | `ls3-earned-today-card-*.jpg` |
| LS3 earned-today view at a tournament battle start, 1032x1375 | fail | `ls3-arcade-scores-and-pool.txt` |
| LS3 same at 1375x1032, Fizz Float tile | not run | no station for Fizz Float |
| LS4 real E on NPCs, 1032x1375 | fail (partial) | `ls4-press-e.txt` |
| LS4 real E on NPCs, 750x381 | fail (partial) | `ls4-press-e.txt` |
| LS4 real E on NPCs, 401x778 | fail (partial) | `ls4-press-e.txt` |
| LS4 real E on NPCs, 1375x1032 | not run | no evidence |

## Failures and open points

1. **Mountain Racers finish (card 6af5dc8e).** A new player who steers badly sees "Out of time" and +0 tickets after 18 crashes in 100 s. My blind A and D taps did not finish the race. The HUD shows only place and speed, so I cannot compare a score. A finish needs a driver that reads the track.
2. **Tournament battle start at 1032x1375.** A new player sees the tournament banner over the round pill. The banner (401x52 at 255,12) overlaps the pill (392x55 at 318,10). Two Leave buttons show: the clash Leave and the banner Leave (64x44). The earned-today bar is hidden in the battle, so it does not collide.
3. **E on NPCs (R-0021).** The prompt shows and a real E starts a challenge on most NPCs. Of 16 NPCs in the long run at 1032x1375, 11 started. Every third NPC did not start (Tess, Benny, Tam, Jay, Bo).
   A retest with a 12 s gap started Tess, Benny and Jay. Turbo Tam did not start in two tries. The client never fired the prompt for Tam.
   On both phone sizes the third NPC (Retro Rae) did not start.
   The client fired the prompt of Marquee Max. It showed the notice "Finish what you are doing first."
   My method forces a respawn after each match. The cause is open: the method, a cooldown or a real fault. NPCs 17 to 24 did not run.
4. **Count after restart.** The earned-today count read 1/90 after the paid round and 2/90 in the next playtest. Tickets stayed at 122. I do not know why.
5. **Win by a timed pick, not by a click.** A real click on Stop works (touch input with `gp=true`, state Locked). I lost 3 battles by clicks, because the tool timing is not exact to 0.1 s.
   All four "You win!" panels came from a client thread that fired `MogPick` at the centre crossing. It is the same remote as the Stop tap.
6. **Audit false alarm.** `measure-ui` lists Rematch and Done as WRAPPED at 1375x1032. The screenshot shows one line each.
7. **Centring on the tablet.** On 1032x1375 the block centre is 1.00 px off (0.00 px on the other three sizes).

## What was simulated

- LS2 win panels: a client script fired a timed `MogPick`. I tested the real tap apart.
- LS3: real Space and A, D keys through `user_keyboard_input`. The earned-today card opened with a real tap. The pool day came from the dev command.
- LS4: real E key. The server moved the player next to each NPC and forced the respawn after each match.
- The device simulator has no notch cutout, so the safe area of a real phone is not tested.

## Not tested

LS2 Report button next to Leave. LS2 Calm and Off camera modes. LS3 Fizz Float tile. LS3 tournament battle start at 1375x1032. LS4 at 1375x1032. LS4 NPCs 17 to 24 and Bounce Bo in a retest. The LB4 commits (the code that Studio ran is `54e13ae`).

## Wall times

Each stretch started with its own lock. Four stretches ran past 5 minutes (the first LS2 stretch about 9 minutes, the long E run about 8 minutes).

Studio is in Edit. The simulator is off. I removed `ReplicatedStorage.UIAudit` and the log values. I did not change the Studio priority.

I stopped the receiver. The lock is free.

## Hand-off

- Done: report and evidence for LS2, LS3 and LS4. Code state `54e13ae` (11 scripts pushed, `0 differ` before and after).
- Unverified: Mountain Racers finish. E on the third NPC in a row and on Turbo Tam. E at 1375x1032. Report button and Calm and Off camera modes live. A real click that wins a battle (needs a closed-loop driver).
- Files held: none, released.
- Next session needs: this report, then `ls4-press-e.txt`. Run the E test again with no forced respawn. Let each match end by itself. Do this before the result fails R-0021.
- Outstanding items: tournament banner over the round pill at 1032x1375 (new card). E does not start on Turbo Tam. E does not start on the third NPC in a row (new card, high until a second method confirms or clears it). Mountain Racers needs a driver bot for a finish check (new card). Earned-today count 1/90 then 2/90 (new card, low). `measure-ui` flags one-line buttons as WRAPPED (new card, low). Not written to Trello.
