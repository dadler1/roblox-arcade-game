# Build note: UI wave 1 follow-ups (ticket ui-wave1-followups; R-0035, R-0036)

Owner `ui-wave1-followups`. Pack `docs/cards/ui-wave1-followups.md`. Findings F1 to F4 of `docs/reviews/ui-review-wave1-verify.md`. No Studio was used (specs, pure layout math and Lune only); the Studio rows are the verifier's re-run.

## What changed

| Finding | Change | Files |
|---|---|---|
| F1 seat-panel Leave | `GameLayout.waiting(safe, { seats, scale })` grows Leave with `tapRect` for the stage's UIScale, keeping its top and right edges (it grows downward; 112 x 59 at 0.75 so 84 x 44 on the glass). `WaitingPanel` passes the `UIScale` of its stage and re-sizes Leave when the scale changes (screen turns), as `GameShell._leave` does. | `src/shared/GameLayout.luau`, `src/client/WaitingPanel.luau` |
| F2 Quests done row | The check badge (22 x 22 on the corner of the icon tile, over the edge of the glyph) is declared `IntendedOverlap` with a reason. It reads as a normal corner badge in the verifier's capture (`750x381-quests-done-row.jpg`), so no move. | `src/client/Quests.luau` |
| F3 banner over board games | One small chip slot per board layout, defined once in `GameLayout` (`C.Chip` = arcade key high, arcade `ChipMaxW` wide; rect `TournamentChipSlot`, also `compute().chip`): short = the right rail's free stretch just under Leave; narrow = a 33 px `ChipRow` at the bottom of the column, chip at its right (the column is re-centred: 20 px up on Checkers); wide = the footer's free right corner. `GameShell` builds the empty named frame from it; `Tournament.luau` already adopts any frame called `TournamentChipSlot`, so the banner becomes the arcade one-line chip while a board game is open and returns when it closes (the same restore chain). Rules (`TournamentChipRules`) unchanged. | `src/shared/GameLayout.luau`, `src/client/GameShell.luau`, `src/client/Tournament.luau` (header comment only) |
| F4 Mancala store counts | The count label is `cols.count` in `GameLayout.mancalaColumns` (x 0.5, y 0.02, w 1.0, h 0.12 of the store): as wide as the store, no wider (was 1.4), so the board frame clips nothing. Text stays 16 to 28 px (min 16). Label is 19.96 px tall on the smallest board (room for 16 px text); two digits at 28 px need about 33 px of the 44 px store. | `src/shared/GameLayout.luau`, `src/client/Games/Mancala.luau` |

The narrow board layouts moved (Checkers Bar y 27.5 to 7, FourInRow 55 to 34.5, Mancala 113 to 92.5, everything under it too); `tests/specs/gamelayout.spec.luau` EXPECT rows updated and the new slot rows added. The stack invariants (385 wide, 8 apart, Bar first, centred, Leave in the top row) still hold.

## Specs (all pass)

`lune run tests/run gamelayout` (16048 checks), `quests` (1217), `tournamentchip` (32), `tournamentlayout` (609). New blocks: gamelayout "Wave 1 follow-ups" (F1: Leave 44 on the glass at scale 1 and 0.75 on every device, edges kept, in the panel, audit clean, call-site pins in `WaitingPanel`; F3: slot on every board game x device x view, 90 to 156 wide, key tall, in the safe area, clear of every rect but its own regions, 8 px from Leave, cards, Play, Hint, Done and Marquee, call-site pin in `GameShell`; F4: label inside the store on all three `MinPlay.Mancala` boards, 16 px tall or more, two digits fit, call-site pins in `Mancala`); quests spec (badge declares IntendedOverlap with a reason); tournamentchip spec (the board shell builds the slot, by name, from the layout).

## Mutation check (acceptance criterion 5)

Done on a scratch copy of the tree (`scratchpad/mut`, script `scratchpad/mutate.py`: one reversion at a time, the named spec run, the file restored). Every reversion fails its spec:

| Reversion | Spec result |
|---|---|
| F1a layout ignores the scale (`tapRect(..., 1)`) | gamelayout: 2 failed |
| F1b `WaitingPanel` no longer passes the stage scale | gamelayout: 1 failed |
| F2 badge not declared | quests: 1 failed |
| F3a / b / c short, narrow or wide layout loses the slot | gamelayout: 48 failed each |
| F3d short slot moved up onto Leave | gamelayout: 93 failed |
| F3e / f `GameShell` builds no slot | gamelayout: 1 failed; tournamentchip: fails |
| F4a layout count label 1.4 wide | gamelayout: 4 failed |
| F4b `Mancala` uses a literal 1.4 | gamelayout: 2 failed |
| F4c count label only 0.05 tall (under 16 px text) | gamelayout: 2 failed |

## Not verified (verifier's Studio re-run)

- F1: audit tap check on the seat panel at 1032x1375 (Leave should read 84 x 44 on the glass); the capture `401x778-waiting-panel.jpg` for the look.
- F2: audit on Quests with a done goal, 4 devices, reads 0; whether the badge looks cramped on the star (it is the same size and place as before).
- F3: audit with all guis and `("tournament","open")` on Checkers, Four in a Row and Mancala x 4 devices reads 0 Tournament pairs against board, Leave and cards. Check the chip is readable (24.75 px high on the glass at 1032x1375; 33 on the others), that it appears when a board game opens and the banner returns when it closes, and that the portrait chip row at the bottom looks right (the bottom of the column, right of Hint, under Done).
- F4: audit clipped check on Mancala x 4 devices reads 0 on Pit7 and Pit14; the digit looks centred in the store top.

## Outstanding items (Backlog card names for the PO)

- "Board games: the tournament chip row at the bottom of the portrait column, revisit in the arcade-family restyle" (ticket `ui-board-games-arcade-family` owns the slot's final place; the slot is one `C.Chip` plus three `put` calls in `GameLayout`).
- "Waiting panel Leave: Studio capture at 1032x1375 after F1" (verifier).
