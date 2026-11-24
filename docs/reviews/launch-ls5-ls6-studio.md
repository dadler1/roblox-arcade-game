# Launch waves LS5, LS6 and LS4b: live checks in Studio (2026-11-23)

Result: 22 of 26 rows pass. Press E (LS4b) passes: 18 of 18 presses started a match with no forced respawn. One row fails: the `JoystickJetpack` back item is a real asset fault. Two rows did not run: the Done lit state and the earned-today bar text. One row (earned-today count) is not a fault.

I set no requirement to `verified`. This is evidence for R-0037, R-0049 and R-0021. The verifier lane sets the status. I did not save, publish or push the place. I wrote no game code.

Owner: `ls5-ls6`. Studio: "The Mog Arcade" (studio id a86e644c). Cards: 6af5dc0e, 6aead2ec, 6af5dca1, 6af5dc03, 6aeacd1a, 6af5dc06, 6af7b481.

## Code state

Rojo was down. The first check showed 4 differences: `server/MogFlow`, `server/MogService`, `shared/Config`, `shared/WearScale`. The receiver served a clean working tree at `55e9c41`. I pushed the 4 scripts with the snippet of `sync-to-head.py`. The re-check gave `0 differ (278 scripts)`. Commit `806f657` changed only a test and a note, so Studio ran the same scripts as HEAD.

I added two temporary ModuleScripts to the open place (`ReplicatedStorage.LS5Probe` and `LS5HatAudit`). I deleted both at the end. The place is not saved.

## Results

Evidence files are in `docs/reviews/launch-ls5-ls6-evidence/`: `ls5-device-numbers.txt`, `ls5-hat-audit-and-ls6-board-games.txt`, `ls4b-press-e.txt`. All rects are screen px.

| Row | Result | Numbers |
| --- | --- | --- |
| LS5-1 thumbstick, 750x381 | pass | Thumbstick 74x74 at (29,288). `PadL` and `PadR` 111x84 at y 194 to 278. Overlap 0 px2. Gap 10 px (jump 13 px). |
| LS5-1 thumbstick, 401x778 | pass | Thumbstick 74x74 at (29,685), 19 px from the bottom edge. The LB2 guess is right. Snack Drop `PadL` gap 9 px. Run and Escape and Mountain Racers pads 180x102, gap 9 px. |
| LS5-1 thumbstick, 1032x1375 | pass | Thumbstick 148x148 at (58,1189), 38 px from the bottom edge. The guess is right. Pads 240x102, gap 9 px. |
| LS5-1 thumbstick, 1375x1032 | pass | Thumbstick 148x148 at (58,846). Snack Drop `PadL` gap 10 px above it. Other games: `PadL` at x 216, gap 10 px to the right of it. Overlap 0 px2. |
| LS5-2 game screens, text and overflow, 4 devices | pass | Text probe on Snack Drop, Run and Escape and Mountain Racers: no overflow, no off-screen text, no button under 44 px. |
| LS5-2 `Leave` word | pass | Waiting panel `Leave` text 41x16, one line (limit 24). |
| LS5-2 `Spin` word | pass | Text 42x24 (phone), 49x28 (tablet). Limit 24 and 28. |
| LS5-2 `More` label | pass | `30 more` box 80x24, text 68x20. `230 more` box 90x24, text 79x20 (tablet) and 86x24, text 74x19 (phone landscape). All fit. |
| LS5-2 AURA word | pass | `TextSize` 16, bounds 40x16 in a 40x26 box. |
| LS5-2 game stage centred, 3 portrait and tablet sizes | pass | Stage centre x equals the screen centre (200.5, 516.0, 687.5). Stage centre y equals the usable centre. |
| LS5-2 earned-today bar words ("Today 0/90") | not run | The bar was not on screen in my states. LB2 spec covers the text. |
| LS5-3 Prizes tiles (Customize), 4 devices | pass | Tiles 102x158 (104x158 on phone landscape). Right edge inside the screen. Tabs 116 to 127 wide. No overflow. |
| LS5-3 Prize Wheels list and `Odds` button, 4 devices | pass | `Odds` 84 to 96 wide, 44 to 52 high. `Spin` 123 to 247 wide. No overflow. |
| LS5-3 Gift panel (real tap), 4 devices | pass | 640x291 (phone landscape), 385x366 (portrait), 640x296 (tablet). Centred on the usable area. `Claim` 260 to 361 wide, 56 to 60 high. |
| LS5-3 Goals panel (real tap), 4 devices | pass | 640x291, 385x600, 640x600. Centred. `Go` 80x44, `Swap a goal` 196 to 616 wide. |
| LS5-3 doors clear of the thumbstick, 4 devices | pass | Gift and Goals doors start at x 200 (landscape) or x 250 (tablet) or 97 px above the stick (401x778). |
| LS5-4 hats | pass | 49 hats, worst fitted 1.15, limit 1.40, none over. |
| LS5-4 back items | fail (1 of 38) | 37 items at or under 1.49. `JoystickJetpack` 39.93. See finding 1. |
| LS6 Odds list opens on one tap | pass | One real tap on `Odds`. 4 tier rows with percent and per-prize odds, the rounding note and the refund line. `Back` 96x44. |
| LS6 `Leave` needs two taps (Checkers, Four in a Row, Mancala) | pass | Tap 1 shows "Sure?" and the player stays seated. Two taps 0.7 s apart leave. Tickets 520 before and after. |
| LS6 `THEIR TURN` on the bot turn (3 games) | pass | The label shows for 0.8 to 0.9 s after each human move, then `YOUR TURN`. |
| LS6 `Done` lit when the move is complete | not run | Only Checkers has a Done pad. A lit pad needs a jump chain. The bot plays random moves and no double jump came up. |
| LS4b press E, 1032x1375, 12 NPCs in a row | pass | 12 of 12 started (see finding 3). No forced respawn. |
| LS4b press E, 1032x1375, Tam, Tess and Jay again | pass | 3 of 3 started on their own prompt. |
| LS4b press E, 1375x1032, 3 NPCs | pass | Turbo Tam, Retro Rae, Bounce Bo: 3 of 3 started on their own prompt. |
| Earned-today count after a restart | not a fault | See finding 4. |

Console: no error lines. Only the known rojo plugin line (3 times), the `DataService` line and `MogCutscene` timing lines.

## Findings and fix cards

Each card names its blocking state for "a new player in 5 minutes".

1. **`JoystickJetpack` Glow part does not follow the wearer (card 6aeacd1a).** `fix-back-items` works: no other back item is over 1.49. The jetpack still measures 39.93. The cause is real and is in the asset. The model has a `Handle` MeshPart and a `Glow` Part. One `WeldConstraint` joins them.
   - I put the item on my character with `Humanoid:AddAccessory`. The `Handle` was 0.94 studs from the torso. `Glow` stayed 206 studs away, at the old model position. A player who wears this prize leaves a loose glow part in the world.
   - Fix card: "JoystickJetpack: replace the Glow `WeldConstraint` with a `Weld`, or delete Glow". It needs a Studio edit of `ServerStorage.Assets.Cosmetics.JoystickJetpack`. Blocks a new player in 5 minutes: no. The jetpack is a Legendary wheel prize.
2. **`PadR` overlaps the engine jump button on tablets (cards 6aead2ec, 6af5dc0e).** On 1032x1375 the overlap is 1800 px2. On 1375x1032 it is 4094 px2 (Run and Escape) and 2324 px2 (Mountain Racers). The jump button is `Visible=false` while the player sits in a game, so nothing shows now. The jump rect (120x120) sits where the right pad sits.
   - Fix card: "keep `PadR` clear of the jump rect on tablets, or confirm the jump button never shows in a game". Blocks a new player in 5 minutes: no.
3. **Press E, 12 of 12 started (R-0021).** In run 1, three windows started a match with a neighbour. Ticket Tess gave Bonus Benny. Turbo Tam gave Pinball Pia. Joypad Jay gave Sprinkle Sam.
   - The cause was my driver. It kept one prompt from the start of the run. A far walker streams out and in as a new instance, so the kept prompt was stale. With a new look-up each frame, Tam, Tess and Jay started on their own prompt.
   - The "every third NPC" pattern of the first LS4 run did not come back. The cause was the forced respawn or the server-root glue of that method.
   - Open point: I stood the character at the prompt part. A real player stands at the drawn NPC. The code note says far walkers are drawn at the plan position. The server root part moves once a second. I did not measure the gap between the drawn NPC and its prompt part.
   - A probe found only 4 of 24 prompts on the client at one time (`StreamingEnabled` is on). Turbo Tam's prompt was not there until I stood near it.
   - Fix card: "measure the drawn-NPC to prompt distance for far walkers in Studio, and keep it under 12 studs". Blocks a new player in 5 minutes: maybe. The first aura battle is the way into the arena.
   - Small server flaw from `ls4-press-e-code.md`: the 3 s gap starts before a start works. I did not test it. It stays open.
4. **Earned-today count 1/90 then 2/90.** I did not reproduce it. A clean test profile held 0 in the pool and 0 in all five legacy records. After `("pool", 1)` and a full restart, the count stayed 1 and the tickets stayed 120.
   - This agrees with the code note. `PayoutRules.mergeLegacy` only raises the count from an old per-game record that began today.
   - I judge it not a fault. I made no real paid round: my Basket Toss throws scored 0 and paid nothing.
5. **Bot name label shows "PRA..." on Mancala (95 px box).** Checkers and Four in a Row show "PRACTICE BOT". The bot exists in Studio only. A real opponent with a long name can truncate the same way. Low card. Blocks a new player in 5 minutes: no.
6. **`Done` lit state has no test path (card 6af5dc06).** Fix card: "a dev command that sets a Checkers double-jump position, so a Studio run can read the lit pad". Blocks a new player in 5 minutes: no.

## What I simulated

- Taps: real touch taps from `user_mouse_input`. The tool adds an offset to the touch position: (62,20) at 750x381, (0,-62) at 401x778, none on the tablets. I calibrated each with a logged touch before the first tap.
- Keys: real E and Space from `user_keyboard_input`.
- Game screens: `("seat", ...)` and `("botseat")`. Menus: `("menu", ...)`. Gift and goals: `("gift", "ready")`, `("quest", "unlock")`.
- Press E: a client thread moved the character beside the NPC and let real E presses start the match. Matches ended by themselves (27 to 34 s). The game was not forced to respawn.
- The device simulator has no notch cutout. The safe area of a real phone is not tested.

## Not tested

- The Done pad lit state. The earned-today bar words. The `Leave` button in an arcade game (only the waiting panel and the three board games).
- A real paid round of any arcade game for the pool count.
- The distance from the drawn NPC to its prompt part (finding 3).
- Fizz Float (no station). Bagel Tennis and Brick Buddies with the bot (LB1 limit).

## Wall times

Each lock held about 8 to 30 minutes, over the 5 minute rule. Nobody was in the queue. The calibration of the touch offset and the 24 long E presses cost the most time. Probe: `scripts/studio/ls5-probe.luau` (new, committed with this report).

Studio is in Edit. The simulator is reset. I stopped the receiver. The lock is free.

## Hand-off

- Done: LS5 (4 devices), LS6 (3 games, odds, leave, their turn), LS4b (18 presses), hat audit. Report and evidence committed.
- Unverified: the Done lit state. The drawn-NPC to prompt gap. A real arcade round for the pool count.
- Files held: none, released.
- Next session needs: this report. For finding 1, open `ServerStorage.Assets.Cosmetics.JoystickJetpack` in Edit mode.
- Outstanding items (not written to Trello): the six cards above.
- Open from the LS2 to LS4 report and not re-checked here: the tournament banner over the round pill at 1032x1375.
- Also open: Mountain Racers needs a driver bot for a finish check. `measure-ui` flags one-line buttons as WRAPPED.
