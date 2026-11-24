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
