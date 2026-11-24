# Nice-to-have Studio stretches (2026-11-24)

Result: 13 of 16 rows pass or give clean evidence. 3 rows fail and become fix cards. 5 rows did not run. None of the failures blocks a new player in 5 minutes.

I set no requirement to `verified`. This is evidence for R-0043 (clash world effects), R-0037 (window family text, gift, banner) and R-0041 (arcade art). I did not save, publish or push the place. I wrote no game code. I did not change the live venue.

Owner: `nice-studio-1`. Studio: "[RELEASE] Aura Arcade" (studio id da0db000). Raw numbers: `docs/reviews/nice-studio-1-evidence/numbers.txt`.

## Code state

Rojo was down. The first sync check showed 1 difference. Builders then committed, and the check showed 8. I pushed 8 scripts with the snippet of `sync-to-head.py` (git HEAD `04b2b93`): `client/Tournament`, `server/Games/SnackDrop`, `server/MogFlow`, `server/MogService`, `server/StationService`, `shared/ArcadeLayout`, `shared/Config`, `shared/TournamentChipRules`.

The re-check gave `0 differ (278 scripts)`. It gave `0 differ` again before each device and at the end. Studio holds no later commit.

## Results

| Card | Row | Result | Evidence |
| --- | --- | --- | --- |
| 6af96cd7 | Clash world, Legendary, filmstrip | pass | `clash-legendary.sheet.png`, `.strip.png` |
| 6af96cd7 | Clash world, Epic | pass | `clash-epic.sheet.png`, `.strip.png` |
| 6af96cd7 | Clash world, Rare | pass | `clash-rare.sheet.png`, `.strip.png` |
| 6af96cd7 | Clash world, Common | pass (2 frames) | `clash-common-entrance-closeup-1.jpg`, `-2.jpg` |
| 6af5dc97 | Tournament chip, finish | pass | `numbers.txt` |
| 6af5dc97 | Tournament chip, forfeit | pass | `numbers.txt` |
| 6af5dc92 | Flame icon centred (Snake) | pass | `numbers.txt` |
| 6af5dc92 | Heart tab with a real streak | not run | no bot in Brick Buddies |
| 6af5dc86 | Stage image count, 4 devices | fail (2 games over 600) | `numbers.txt` |
| 6af5dc44 | Text under 15.5 px, 6 menus, 4 devices | pass | `numbers.txt` |
| 6af5dc44 | Prizes list, `Animation` row | fail (15.0 px) | `numbers.txt` |
| 6af5dc46 | Gift `Stamp7`, 4 devices | pass | `numbers.txt` |
| 6af5dc46 | `QuestToast` against Goals sticker, 4 devices | pass | `numbers.txt` |
| 6af5dc48 | Banner against the arcade Results card, 4 devices | pass | `numbers.txt` |
| 6af5dc32 | Reveal duplicate row at 750x381 | pass | `numbers.txt` |
| 6af5dc3a | Close X accessible name | fail (no supported property) | `numbers.txt` |
| 6af7b46d | Arcade art, pixel and smooth mix, 750x381 | partial | `arcade-750x381/*.jpg` |
| 6af5dc0a | Studio MCP taps and file fetch | pass | `docs/studio-gotchas.md` (new section) |
| 6af8c9de | Telemetry skill note | not run | no Studio need; research only |
| 6af5dc10, 6af5dc12 | Wheels plate, Quests and Aura layouts | not run | code changes (DO cards) |

Console: I did not read the console in full. No error showed in the calls I made.

## What the clash filmstrips show (card 6af96cd7)

I recorded each rarity with a recorder on `CaptureService`. It ran at 4.4 to 4.8 frames a second for about 7.3 s (34 to 36 frames). A casual aura battle ran against the practice bot. The Studio window was in front. Each sheet shows 12 frames.

- **Legendary:** the gold floor ring is big and clear (frame at 2.87 s). The crown is clear on the hat. The mascot pet is small at the left. Looks right.
- **Epic and Rare:** the avatar is about 10 percent of the view height. The sparkle, the glint and the plaque edge are too small to see in the frames. The spotlight cone on the floor is white-grey in the frames, not purple or blue. The trace of 2026-11-14 says the light has the rarity colour.
- **Common:** two frames from the first run show the close-up. The hat glint and the sparkle are visible and small. Right size for Common.
- The close-up entrance shot showed in the first Common run only. The three recordings kept the wide shot. I do not know the cause. The recorder starts the capture about 1.3 s before the beat.
- Judgement: the effects rise with rarity as designed. Epic and Rare are subtle at the wide framing. I changed nothing.

## Fix cards (one line each)

1. **Prizes list `Animation` label is 15.0 px (card 6af5dc44).** Two rows at 1032x1375, under the 15.5 px floor. The footer text is fine. Blocks a new player in 5 minutes: no.
2. **Stage image count over the budget (card 6af5dc86).** At 1375x1032, Snake has 654 and Run and Escape 608 image instances in the Game gui, against `Config.ArcadeHud.StageBudget` 600. The count includes the HUD. The spec owner must decide if the budget is stage only or the whole gui. Blocks a new player in 5 minutes: no.
3. **Close X has no engine accessible name (card 6af5dc3a).** The button has no `AccessibleName` member in this Studio build. It keeps an attribute and a 94 percent transparent `TextLabel` child. A fix card must choose a supported mechanism or accept the label. Blocks a new player in 5 minutes: no.
4. **Brick Buddies has no practice bot (card 6af5dc92).** A solo run cannot show the heart tab or the flame tab. Add a bot to `StationService.seatBot` for Brick Buddies and Bagel Tennis. Blocks a new player in 5 minutes: no.
5. **A forfeit shows "Time's up!" (new, low).** After two taps on Leave in Snack Drop the Results card said "Time's up!" with score 0. One run showed it. Another forfeit showed no card. Blocks a new player in 5 minutes: no.
6. **Chip text is two lines in a 33 px chip (new, low).** "You left your match. Watch the rest..." fits tight in the 156x33 chip. Blocks a new player in 5 minutes: no.
7. **Epic and Rare clash spotlight shows white-grey (new, low).** See the filmstrip notes. Blocks a new player in 5 minutes: no.
8. **Mountain Racers, Fizz Float, Bagel Tennis and Brick Buddies not in the art capture.** Racers needs a retake with `MountainRacers_1`. The other three need a station or a bot.

## Arcade art (card 6af7b46d)

I took 4 screenshots at 750x381: Snake, Snack Drop, Basket Toss, Run and Escape. I did not run the `mockjudge` flow. It needs measured rects for each frame and about 24 judge calls. I judged by eye.

- Snake, Basket Toss and Run and Escape look like one pixel style.
- Snack Drop mixes a pixel HUD and pixel snacks with a smooth, perspective 3D floor and a smooth 3D avatar. It is the one mixed game of the four. The avatar is on purpose.
- The `*2` sheets in `art/games/` have no git tracking. I did not delete them. They are not mine.

## What I simulated

- Taps: real touch taps from `user_mouse_input`. The tool adds an offset on phones, and the numbers are in `numbers.txt` and in the new section of `docs/studio-gotchas.md`. The task text said "click y = AbsolutePosition.y + 58". On the tablets that was wrong: the tap arrives in GUI px with no inset.
- Keys: none. Game runs started with `("seat", ...)`. Snake and Snack Drop ran without input.
- Tournament: `("tournament", "open")` and `("join")`. The first run went on to the bracket phase, so I opened a second one.
- The device simulator has no notch cutout.

## Not tested

- The heart and flame tabs with a real streak (no bot).
- The chip on a plain Leave before a run starts. The three exits were: finish, forfeit, and the Results card Leave.
- Prizes list text at 750x381, 401x778 and 1375x1032 (there I audited only the six menus).
- Fizz Float, Bagel Tennis, Brick Buddies stage images.
- The `mockjudge` flow, the telemetry note (6af8c9de), the Wheels plate (6af5dc10) and the Quests and Aura layouts (6af5dc12).

## Wall times

Each of three stretches ran much longer than 5 minutes (the clash filmstrips, the tablet stretch, the phone stretches). The cause was `screen_capture` time-outs (3 of 6 failed) and the Leave tap that did not fire. Nobody was in the queue. Studio is in Edit. I reset the simulator, stopped the receiver and released the lock. I left Studio at BelowNormal priority.

## Hand-off

- Done: filmstrips for 4 rarities, chip exits, per-device sweeps on 4 devices, art capture on 4 games, tool notes.
- Unverified: see "Not tested".
- Files held: none after the commit.
- Next session needs: this report and `numbers.txt`. For fix card 4, read `DevCommands.botseat` and `StationService.seatBot`.

## Batch 2 (2026-11-24, from PO 2)

Result: 4 of 5 rows pass. 1 row fails: the `CollisionFidelity` restore fix does not work. I set no requirement to `verified`. I did not save, publish or push the place. I wrote no game code.

Code state: Studio held git HEAD at every stretch (`0 differ (278 scripts)` before each stretch and at the end). A scratch restore of the venue ran in the open place and I deleted it. The live venue has 7080 descendants, as before.

| Row | Commit | Result | Numbers |
| --- | --- | --- | --- |
| Tournament banner steps aside at 1032x1375 | 47dd752 | pass | Clash HUD (`MogHud`) was on in 123 of 139 samples. The banner (255,12) 401x52 showed in 16 samples. Both at once: 0 samples. 0 px2 overlap. The pill (`Skip` 140x55 at (876,10)) is clear. |
| `PadR` clear of the jump rect, 1032x1375 | 08c6927 | pass | Jump rect (862,1107) 120x120. Run and Escape `PadR` (777,996) 240x102. Mountain Racers `PadR` the same. Overlap 0 px2. Gap 9 px. |
| `PadR` clear of the jump rect, 1375x1032 | 08c6927 | pass | Jump rect (1205,764) 120x120. Run and Escape `PadR` (1083,838) 111x84, gap 11 px. Mountain Racers `PadR` (1089,856) 105x60, gap 16 px. Overlap 0 px2. |
| Mountain Racers driver bot finishes a race | 9979245 | pass | The plan finished at tick 4018 with 0 crashes. The server result: "Practice run done! Time 67.0s, 0 crashes, 5 boosts", +1 ticket. 115 inputs sent. |
| HUD score equals Results score (Mountain Racers) | 9979245 | not comparable | The race HUD shows PLACE and SPEED words only. It shows no score. The Results card shows the time. The car on the client screen did not follow the bot (it showed "CRASH!"), as the build note says. |
| Snack Drop real round, no false refusal | 744c398 | pass | Real A and D keys for about 50 s at 1375x1032. The Results card said "Score 20, 2 snacks caught, stunned 5x", "New best! 20". The score is the same on the card and in the best record. +0 tickets is right: 20 points at 50 points a ticket is 0. Console: no refusal line. |
| `CollisionFidelity` restore on a scratch copy | a3330f7 | fail | See below. |

### Fail: the `CollisionFidelity` fix is incomplete (fix card)

- Export: 7080 instances, hash 962894825, 0 skipped, 0 unencoded. Restore into `Workspace.VenueRestored`: 7080 instances. The restore ran past the MCP time-out, so I lost the restore message (`CollisionFidelity set: N of M`). The restore finished in the background.
- Fingerprint of the copy: 292266118. It is the same value as the LS7 copy. `diff`: 50 differ. `CollisionFidelity` differs on 49 of 1056 `MeshPart` in my path check. The live value is `Box` and the restored value is `Default`.
- An assignment after the parent exists works: I set `Box` on one restored part and it stayed.
- Cause, from `scripts/studio/venue-backup.luau`: `local collision = {}` (line 536) has readers at lines 597 and 619, but no line inserts into it. The loop over `r.props` still assigns `CollisionFidelity` before the part has a parent. So the second pass has nothing to set.
- Fix card: "venue-backup: in the props loop, skip `CollisionFidelity` for a `MeshPart` and `table.insert(collision, { inst = inst, value = decode(p[2]) })`. Then run the round trip again: the two hashes must match." Blocks a new player in 5 minutes: no.
- Run each step in its own call. The restore needs about 40 s.

### Other notes

- Mountain Racers Results card showed the spin counter as "50/5" in the screenshot at 1032x1375. I did not check if the text is cut off. Low card: "check the spin counter text on the Mountain Racers Results card". Blocks a new player in 5 minutes: no.
- The driver bot needs `MODE start` before the player sits. I pasted `scripts/studio/racer-driver.luau` with `MODE = "start"` and removed the comments.
- Studio is in Edit. I reset the simulator, stopped the receiver and released the lock.

## Batch 3 (2026-11-24, from PO 2)

Result: 3 of 4 rows pass. 1 row fails: the `CollisionFidelity` restore still gives a different fingerprint. I set no requirement to `verified`. I did not save, publish or push the place. I wrote no game code.

Code state: git HEAD `c13e82e` plus later docs commits. The first check showed 2 differences (`client/Results`, `shared/GameLayout`). I pushed both with the sync snippet and the re-check gave `0 differ (278 scripts)`. At the end a builder had changed `server/DevCommands`. None of my checks use that change.

| Row | Commit | Result | Numbers |
| --- | --- | --- | --- |
| `CollisionFidelity` restore gives the live fingerprint | 8bf4da5 | fail | Live `962894825`. Copy `292266118`. Same drifted value as LS7 and batch 2. 50 of 1056 `MeshPart` differ. |
| Racers Results spin counter reads "50/50" whole, 750x381 | a3970cf | pass | Counter box 60x24, text 39x16, `TextWrapped` false, one line. |
| Racers Results spin counter reads "50/50" whole, 1375x1032 | a3970cf | pass | Counter box 60x24, text 39x16, one line. Card 560x320. |
| Prizes tile word "Moves" fits | 31d091c | pass | Customize tile at 1375x1032 and 750x381: `Moves` 18 px, box 50x22, text 50x18. The Odds list at 1375x1032: `Moves` text 46x16 in a 72x72 box, 182 texts, 0 under 15.5 px. Not measured: the Odds list at 750x381. |
| Snake and Run and Escape images stay under the budget | 40e5d45 | pass | At 1375x1032 the whole Game gui holds Snake 654 and Run and Escape 609, under `GuiImageBudget` 700. The stage alone (`ArcadeStage`) holds Snake 556 and Run and Escape 441, under `StageBudget` 600. Other games: Basket Toss 329, Mountain Racers 534, Snack Drop 97. |

### Fail: the `CollisionFidelity` restore (fix card)

- Export: 7080 instances, hash `962894825`. Restore: 7080 instances, 0 failed, `references set: 51 of 51`, `CollisionFidelity set: 1006 of 1006 (records: 1006)`. The fill site of 8bf4da5 works: the list now has 1006 records.
- The copy still differs on 50 parts. Example: `Arcade/ArcadeDress/Floor_loopBench/AR_Bench_01_BenchB/body_geom`, live `Box`, copy `Default`.
- Cause: the export leaves out a property that equals a fresh instance. A fresh `MeshPart` has `CollisionFidelity` = `Box`. So the 50 live `Box` parts have no `CollisionFidelity` in the file (1006 of 1056 records have it, all `Default`). The restore then builds those 50 parts with the fallback `or Enum.CollisionFidelity.Default` (line 499 of `scripts/studio/venue-backup.luau`).
- Fix card: "venue-backup: when a `MeshPart` record has no `CollisionFidelity`, the restore must use the fresh-instance value (`Box`), not `Default`. Change the fallback at line 499 and add the part to the second pass. Run the round trip again: the two hashes must match." Blocks a new player in 5 minutes: no.
- The restore needs about 25 s. Run it in a background thread (`task.spawn`) and read the message from an attribute. A direct call times out and loses the message.
- I deleted `Workspace.VenueRestored`. The live venue has 7080 descendants.

### Other notes

- A `Moves` label of 50 px in a 50 px box has no spare width. The text fits now. A longer word will not fit.
- An `execute_luau` call longer than about 60 s times out, also with `task.wait` in the Server datamodel. Use a background thread and a short read.
- Studio is in Edit. I reset the simulator, stopped the receiver and released the lock.
