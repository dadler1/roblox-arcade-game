# Build note: ui-fix-sizes-and-overflows (T2 + T3)

Commit `8f54e71` (owner `ui-fix-sizes-overflows`). Requirements R-0035, R-0036; findings UI-10, 11, 12, 16, 17, 23, 26, 29, 30, 31, 35. Built offline (specs and pure layout math); no Studio was used. Every Studio row in the pack's Test plan is the verifier's.

## What changed, by finding

| Finding | Change | Where | Offline check |
| --- | --- | --- | --- |
| UI-10 Prizes Back 80x36 | `Back` is `Config.MenuLayout.BackWidth` (96) by `Config.UIKit.MinTap` (44); the title moves right to 100 and stays centred in the 44 px row | `Menus.openPrizes` | `menulayout`: Back 44 px on 3 devices, prizes frame no overlap |
| UI-16 Snack Buy 38 px | rows stay 64 px, the Buy button fills the row's 48 px inside (was 80 percent) and is 0.32 of the width (102 px on the portrait phone) | `Menus.openSnackBar` | `menulayout`: snack frame model, Buy 44 on both axes on 3 devices |
| UI-17 Snack texts 15 px, hint 13 px | note and hint use `Config.UIKit.MinText` as max and min; the hint wraps in a 40 px box (two lines) and the list starts 46 px down | `Menus.openSnackBar`, `Config.MenuLayout` | source pin: no `MaxTextSize = 15` left; hint height holds two lines |
| UI-11 perk legend glyph 14x16 in 12x12 | the legend disc is 26 px so its glyph label (`floor(26 * 0.64)`) is 16 px, the glyph's own size; the row is 28 px | `Menus.openPrizes`, `Config.MenuLayout` | `menulayout`: glyph label >= MinText |
| UI-12 "Pets 0/58" 81 px in 77 px | on the short layout the shelf line drops the kind glyph (the word already names it), uses 16 px and a full-width truncating label; the short reveal art is 84 (was 92), so the text column is 85 px | `WheelMenu.shelfLine`, `WheelLayout.Sizes.short.art` | `wheellayout`: Shelf rect >= 85 on 750x323 |
| UI-26 Quests "Done!" against "+4 ✓" | reward column 64 px right-aligned at the row edge, status column ends 12 px before it, status label 60 px | `Quests.dailyRow`, `Config.MenuLayout` | `menulayout`: gap >= 8 on 3 devices (the geometry never overlapped by my arithmetic; see below) |
| UI-30 Mancala stores 31 px | `GameLayout.mancalaColumns()`: stores and pits are 0.115 of the board (44.3 px at the narrowest board, 385), margins 0.008, gaps share the rest | `GameLayout`, `Games/Mancala` | `gamelayout`: store and pit >= 44 at every MinPlay width, columns ordered and inside |
| UI-30 Checkers Leave 90x33 | the stage is scaled to 0.75 on 1032x1375; `GameLayout.tapRect` grows Leave about its centre to `ceil(44 / scale)` design px, and re-grows when the stage scale changes | `GameShell._leave` | `gamelayout`: tapRect at scales 1.25 to 0.5 |
| UI-31 Checkers Tile41 clipped | the board is `GameLayout.checkers`' square (whole-pixel cells, a band round it), not the whole Play rectangle, and `ClipsDescendants` is off, so the 44 px hit and the 1.02 ring of the bottom row sit inside the Play frame | `Games/Checkers` | `gamelayout`: hit overhang <= band for every MinPlay |
| UI-35 hint 4.3:1 | hint colour is `Muted:Lerp(Text, Config.GameShell.HintLift = 0.4)` | `GameShell` | `gamelayout`: >= 4.5 on Ink, Wall and Trim, and on any background up to 0.07 luminance |
| UI-29 shell layers | `IntendedOverlap` on the stage `Backdrop` (GameStage), the two rail regions (rail skin under cards, hint and buttons) and the `Board` frame of Checkers, Four in a Row and Mancala | `GameStage`, `GameShell`, `Games/*` | source pins in `gamelayout` |
| UI-23 Style icon parts | every `block` of `CategoryIcons.draw` carries `IntendedOverlap` | `CategoryIcons` | `categoryicons` pin |

Named minimums: `Config.UIKit.MinTap` (44) and `MinText` (16) already existed; `GameLayout.C.TapMin` and `C.Leave.h` now read them, Checkers' `MIN_HIT` too. New numbers live in `Config.MenuLayout` and `Config.GameShell.HintLift`.

## Files outside the pack's list (not on the other builder's list either)

`WheelMenu.luau` (the reveal shelf label is built there, not in `Menus.luau`), `CategoryIcons.luau` (the Style tab icons), `GameStage.luau` (the Backdrop), `Games/FourInRow.luau` is on the list. I claimed each before editing. `tests/specs/wheellayout.spec.luau` and `categoryicons.spec.luau` got one small check each.

## What I could not settle offline (for the verifier)

1. **UI-26 root cause.** By the numbers in `Quests.dailyRow` the "Done!" box and the "+4 ✓" box were 8 px apart, yet the audit measured 36 to 48 px2 of overlap. I could not reproduce it without Studio. The change gives the status and reward their own columns with a 12 px gap and right-aligns the reward; if the audit still reports a pair, read which two rects it names (it may be text bounds of the TextScaled reward label).
2. **UI-12 width.** "Emotes 12/40" is estimated at about 86 px at 16 px (7.2 to 7.5 px a character); the column is 85 px, with `TextTruncate.AtEnd` as the guard. The audited text "Pets 0/58" is about 65 px. If the audit shows the longest kinds clipped, shrink the short reveal art a step more or let the line wrap.
3. **UI-29 count.** I marked layers by reasoning about which painting elements overlap (Backdrop against everything, rail skin against cards, board art against itself). The audit's 0 is the check; a pair I did not predict will name itself.
4. **Visual fit of the Checkers board.** It is now 288 px (phone landscape), 368 (portrait), 688 (tablet), centred in Play with a wood band, down from the full Play square. Daniel may judge the band on the contact sheet. Hint text colour is lighter than other Muted text on purpose.
5. **Duplicate reveal row on phone landscape** ("Duplicate" plus the +refund stub is about 180 px in an 85 px column). It was not in the review and was not changed; the audit did not run a duplicate. Suggested Backlog card below.
6. Stage scale below 1 on other phones: Mancala's 44 px stores hold at the 401 px portrait phone (scale 1) but a 360 px phone would show 40 px; only the four review devices are asserted.

## Suggested Backlog cards (for the PO to log)

- "Reveal duplicate row fits on phone landscape" (WheelMenu `shelfLine`, the `result.duplicate` branch).
- "Phones narrower than 401 px: board controls hold 44 px on the glass" (scale-aware Mancala columns, Back and Buy are not stage-scaled).
