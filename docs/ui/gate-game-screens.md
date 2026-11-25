## UI brief: game screens (type lines and layout lines)
Card: gate-game-screens (R-0062). Trends brief: current (phone first, readable without chat). Short brief: no mockup, no benchmark.
Rules: P06, P08, P10, P11, P13, P18, P19. Lessons: 2026-11-02 overlap, 2026-11-04 complete screens, 2026-11-13 one pixel grid, 2026-11-25 eyes-on.
### Type lines
- Keep the R-0033 look: `Enum.Font.Arcade`, one size (`TextSize` 24), 3 px grid. Do not add a smooth font.
- A hint has at most 2 words, in sentence case. This obeys R-0062, P18 and the one-pixel-grid rule.
- Hint colour: `P.Paper` (replaces the Steel mix), contrast 4.5:1 or more. On screen: 24 x stage `UIScale` >= 16 px.
- `YOUR TURN`, `THEIR TURN`, `DONE`, `LEAVE` and `TAKEN` stay in capitals. `VS <name>` stays: a name is not a counted word.
- The squares that can move are already lit. The lit `DONE` pad replaces the words "or tap Done".

| Key in `GameCopy` | Old | New |
|---|---|---|
| `table.hints.Checkers` | TAP A PIECE, THEN A SQUARE | Tap piece |
| `table.hints.FourInRow` | TAP A COLUMN TO DROP | Tap column |
| `table.hints.Mancala` | PICK A PIT | Tap pit |
| `table.chain` | JUMP AGAIN OR TAP DONE | Jump again |
| `table.wait` | PLEASE WAIT | Please wait |
| `arcade.cells.RunEscape[1]` | REACH THE DOOR | GET OUT |

- Do not change `GameCopy.checkers.chain` (the shell uses it as the chain signal). Update the strings in `tablelayout.spec`.
- All other `arcade` strings have 2 words or fewer (`FIRST TO 3` is 2 words and 1 number). Snake cells are single words.
### Layout lines: the captured tally
- Checkers: replace the tray with a real tally. It is information, so parent it to the panel, not to `scenery`.
- Four in a Row: draw only the dice, in the first free gap that fits. Mancala: keep the dish and the dice.
- Remove `TableArt.tray` and its fallback call. No prop can then look like a count.
- Label `TAKEN`, then two pairs of [disc][number]. The disc shows the colour of the taken pieces.
- Pair 1: the opponent's colour (you took these). Pair 2: your colour (the opponent took these).
- Count = 12 minus the pieces of that colour on the board. A king is 1 piece. Before the first view, show 0 and 0.
- Pure functions `TableLayout.taken(board, side)` and `TableLayout.tally(L)`, with local constants. `Config` does not change.
- `Games/Checkers.luau` sends both counts to the shell on each view.
- Use shape A (156x66) if it fits a free gap, else shape B (78x96). Centre it in the gap: `x = gap.x + snap3((gap.w - w) / 2)`, same for y.
- A, from its top left: label (70x24) centred at y 6. Row at y 36: disc 24 at x 6, number box 36x24 at x 36, disc at x 84, box at x 114.
- B: label at x 3, y 6. Rows at y 36 and y 66: disc 24 at x 6, number box 36x24 at x 36.
- Art: the current `well`. Each pair shows the board's own piece sprite on a light square. The builder changed this after the first capture, because the drawn disc read as a capsule.
- The tally keeps 9 px or more from each element, notch, touch zone and the board.
- If no gap fits in an upright mode, put shape A centred in the `Plaque` rect, in place of the plaque. Do not hide the tally.
### Layout lines: frames on screen
Measure the cause first, then apply these limits. They apply to the outer visible frame of board and arcade screens, after `UIScale`.

| Device | Safe area | Frame left and top | Frame right | Frame bottom |
|---|---|---|---|---|
| Phone landscape | 750x323 | >= 8 | <= 742 | <= 315 |
| Phone portrait | 401x720 | >= 8 | <= 393 | <= 712 |
| Tablet | 1375x974 | >= 8 | <= 1367 | <= 966 |

- Scale the frame to fit the safe area minus 16 px in each direction. Opposite margins differ by 1 px at most.
- `LEAVE` and `DONE` keep a hit area of 44x44 px or more on the screen, with 8 px between targets.
- A full-bleed stage with no drawn frame (Mountain Racers) is exempt. Its controls stay 8 px inside the safe area.
### Numbers that must hold
1. On the 3 devices, G1 and G2 show all 4 borders, 8 px or more inside the safe area.
2. Each string in `table.hints`, `table.chain`, `table.wait` and `arcade.cells` has 2 words or fewer.
3. Each hint is 16 px or more on screen and fits the `Hint` rect.
4. The Checkers tally exists on each design. It shows 0 and 0 at the start, and 1 and 0 after your first capture.
5. The tally overlaps nothing, and its centre is within 3 px of the gap (or `Plaque`) centre.
6. No board game draws a tray.
### Checks for the builder
- `tablelayout.spec`: numbers 2 to 6, with count cases for 0, a king and 12. `arcadelayout.spec`: number 1 and the new cell.
- Open the screenshots on 3 devices. Check that the Four in a Row sides do not look empty or unfinished (P11).
