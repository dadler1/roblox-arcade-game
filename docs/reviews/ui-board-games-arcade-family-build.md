# Build note: board games join the arcade family (T7, R-0040)

Owner `ui-board-games-family`, 2026-11-08. Pack `docs/cards/ui-board-games-arcade-family.md`, mockup `docs/ui/ui-board-games-arcade-family.html`, judge v2 log `docs/reviews/ui-board-games-arcade-family-judge-v2.md` (its "Pack changes needed" tables win over the pack's old numbers). No Studio was used: everything below is offline (Lune specs, type check, lint, format). The Studio rows of the test plan are the verifier's.

## What was built

| Piece | File | Notes |
| --- | --- | --- |
| The table's numbers | `Config.ArcadeHud.Table` | rim 6, lip 3, bevels 3 and 6, pads 12 and 24, the board sizes per device and game (the mockup's table), notches 219x219 and 209x270, engine zones, 150 and 210 px bottom bands, plaque 60, `LEAVE` box 72, the 9/12 px gaps. |
| Pure layout | `src/shared/TableLayout.luau` (new, `git ls-files` checked first) | The mockup's `layout()` ported line for line: side columns on 750x323 and 1375x974, a column on 401x720 and 1032x1317, the 1375x974 Mancala column layout (1176x588), the notched surface slices, the tournament chip slot, free gaps for props, the text rules (`textFor`, `wrap`) and the mockup's audit (`audit`, `biggestEmpty`). |
| Code-drawn art | `src/client/TableArt.luau` (new) | Glossy Leave key (red, Peach lip, Brown base, 15 px stepped X) and Done pad (green, 105x60, stepped tick, the word `DONE`, a dim Plum state with 5.9:1 ink), the square turn ring (12 square bulbs, seconds `18s`, a stepped hourglass on the opponent's turn, mover colour Red/Blue behind), plaque, top strip, carved Mancala pit (`TableArt.pit`: Sun rim, stepped well, Void shadow, lit lip) and the props (piece tray, seed dish, dice). Rectangles only: no `UICorner`, no `UIStroke`, no pictures. |
| The shell | `src/client/TableShell.luau` (new) | Panel, scenery (floor tiles in the notches, stepped Brown/Peach rim, felt with stripes, board lip and shadow), body = the board rectangle, 3 or 6 px bevel over the board, ring, words, Leave (two taps, `Sure?`), Done, plaque, strip, `TournamentChipSlot`. No portrait box, no ring face; the opponent is plain text (`SAM` / `VS SAM`), your own name is never shown. API for the games: `body`, `layout.by.Play`, `setTurn`, `setFooter`, `setStatus`, `doneKey`, `flash`, `intro`, `destroy`. |
| Router | `src/client/GameShell.luau` | 706 lines deleted: the cafe-table panel, rails, player cards (avatar, name, You tag, ring face), marquee, the old intro/flash and the `UI.tableBezel` and `GameArt.cabinet` wood path. It now picks `ArcadeShell` or `TableShell`. |
| Games | `Games/Checkers.luau`, `Games/Mancala.luau` | Checkers fills the shell's board (no `GameLayout.checkers` band) and drives Done through `shell:doneKey` (`set(chain)`). Mancala: board is Brown wood in the shell's aspect (not 1.8), carved pits and stores from `TableArt.pit`, four seed colours (Cyan, Lime, Sun, Pink; the existing pebble sprites), palette colours, no round shapes, the end-of-game score banner lies over the board and is declared intended. `Games/FourInRow.luau` is unchanged: it already fills `shell.body`, and the body is now exactly the mockup's 7:6 board. No rule, input, send or server code changed. |
| Copy | `GameCopy.table`, `GameCopy.tableName` | `YOUR TURN`, `THEIR TURN`, `PLEASE WAIT`, `DONE`, `LEAVE`, `VS`, the three hints, the Checkers chain hint, the 3-dot name cut. |
| Mancala columns | `GameLayout.mancalaColumns` | Eight equal cells, each pit inset 0.005: 44.2 px on the 384 px phone board (store and pit minimum of `ui-fix-sizes-and-overflows` kept and now asserted on every table board). Rows are two halves. |

## Where the built screen differs from the mockup (and why)

1. **Done is dim unless a jump can end.** The mockup shows a green Done on every "your turn". The server only accepts `endTurn` mid-chain, so a green pad outside a chain would be a button that does nothing. The pad is lit green in a chain (hint `JUMP AGAIN OR TAP DONE`), dim Plum otherwise, and a dim pad takes no taps. This is the judge's "opponent's-turn Done pad" fix as well.
2. **Ring colour follows the seat** (seat 1 Red, seat 2 Blue, as the pack says), not "yours red".
3. **Seeds and pieces are the existing sprites.** Pits, keys, ring, rim, felt, props, bevels are code; the checker tiles, discs and seeds keep the game's own board sheet (no new outside assets, no change to the games' art). "Lit seeds" is the four bright pebble colours inside a dark carved well with a lit lip.
4. **Props**: tray (Checkers, Four in a Row), seed dish (Mancala) and dice, one per free gap, chosen from the gap's size. They fill the gaps as the mockup's trays did and read as table objects, not tokens; none is interactive.
5. **Tournament chip slot** (`TournamentChipSlot`) is reserved by `TableLayout` where a 90 to 156 px wide, 33 px tall corner is clear by 9 px: under the LEAVE word on landscape tables, beside the turn words on the upright tablet, at the bottom middle between the engine zones where there is room, and absent (zero-sized, banner stays away) on the 401 px Checkers table, where nothing is clear.
6. **Board games have no intro card or plate**: no board game ever called `shell:intro`, so `TableShell:intro` just finishes. The brass-plate intro of the old pack is not built.
7. **Mancala 1375x1032 Leave** sits at the 12 px pad, not 24: with the 99 px side margins the 72 px `LEAVE` box would be 4 px from the board at pad 24 (the first spec run found it).
8. **Boards on the 401 px phone** start at x 8: the 3 px lip's outer pixel is under the 6 px rim there (as the mockup note says); the lip is clamped to the felt so it never paints on the rim.

## Checks run (offline)

| Check | Result |
| --- | --- |
| `lune run tests/run tablelayout` | 777 checks pass: 3 games x 4 devices x both turn states audited as the mockup audits (0 overlaps, least gap at least 9, text 12 px from the board, 0 in a notch or engine zone, 0 targets under 44, 0 texts wider than their box with the longest name, 0 clipped, no empty square above 150 px), board sizes, the 0.85 / 0.79 / 0.60 field shares, notch clearance, the 150 px phone band, chip slot, free-gap clearance, surfaces, text and name rules, call-site pins. |
| `lune run tests/run gamelayout tournamentchip arcadelayout gamecopy gameshellrules` | pass (pins updated to the new files; the old board rail layouts in `GameLayout` still pass their spec but nothing in the client uses them now). |
| `luau-lsp analyze` on `src tests`, `stylua --check`, `selene` | clean for the new and changed files. The commit hook runs the whole suite. |

### Mutation checks (one per fix, scratch copy, reverted after)

| Mutation | Caught by |
| --- | --- |
| Checkers 750x381 board 285 instead of 288 | `board width` |
| Vs text moved to y 780 (into the notch) | `nothing in a notch or an engine zone Vs` |
| `LEAVE` box back to 63 px | `no text wider than its box LeaveWord` (24 checks) |
| Mancala 1375x1032 Leave back at the 24 px pad | `least gap 4`, `text is 12 px from the board` |
| Tablet notch removed | `the left notch is as measured` (first run did not catch it: the check compared Config with Config; now literals) |
| Plaque to ring gap 6 instead of 9 | `least gap 6` (8 checks) |
| Leave hit not grown with the stage scale | `scale 0.75: the Leave hit is 59 px or more` |
| Chip slot never reserved | `a chip slot is reserved` |
| Portrait box / thumbnail call back in `TableShell` | `TableShell has no GetUserThumbnailAsync` |
| `GameShell` stops routing the boards to the table | `GameShell routes the board games to the table shell` |
| Mancala pit inset 0.012 (pit under 44 px) | `gamelayout` Mancala width checks |
| Done pad 99 instead of 105 | `Done is 105 wide` (first run did not catch it; now a literal) |

## Unverified (the verifier's Studio rows)

- Everything seen on screen: the built table against the mockup compare images, the contact sheet on 750x381, 401x778, 1375x1032 and 1032x1375 in both turn states, rubric R1 to R10 and A1 to A15.
- The Arcade font's real width per character: the layout assumes 14 px (the arcade's own `GameFx.word` figure); boxes were sized with that, and hints are wrapped by `TableLayout.wrap` into explicit lines.
- The engine's touch control sizes (notches 219x219 and 209x270, phone band 150, jump 130) are from the review shots; the 750x381 phone has no zone. `TouchGui` `AbsoluteSize` must be measured in Studio (`scripts/studio/measure-ui.luau`).
- Pit and key press feedback, the seed layout in the 1.4 aspect pits, the Mancala end banner over the board, the Done pad's dim state and `GameFx.word` placement of `Sure?` on the new panel.
- That Studio's audit finds no overlap the scenery container and the declared marks (`TableScenery`, `Play`, `BoardBevel`, `TopStrip`, Mancala `Board` and banner) do not cover.
- The dead code: `GameLayout.compute` still builds the old rail layouts for the board games (specs still assert them) and `GameLayout.MinPlay` board rows keep their old sizes; `UI.tableBezel`, `GameArt.cabinet`'s wood path and `GameArt.railSkin` may now be unused.

## Outstanding items (names for Backlog cards)

1. `Remove the dead board rail layouts and MinPlay rows from GameLayout` (after the verifier passes the table; the old `GameLayout.compute` board branches, `GameLayout.checkers`/`fourInRow` band maths and their spec blocks).
2. `Delete unused UI.tableBezel, GameArt.railSkin and the cabinet wood path` (check callers first).
3. `Measure TouchGui zones in Studio and set Config.ArcadeHud.Table notches` (Daniel's question 6 in the pack; also the phone band and 750x381).
4. `Board games: replay the brass-plate intro or drop it from the design` (no board game calls an intro today).
5. `Table props with a purpose` (score pad, captured-pieces rack, real labelled seed dish): the judge's art question 1, if the code-drawn props still read as filler at the visual gate.
6. `Fix stale header comments naming GameShell's cafe table` (`ArcadeShell.luau` line 5, `Tournament.luau` line 8, `LeaveConfirm.luau` line 4).

## Review fixes (code review `docs/reviews/ui-board-games-arcade-family-code.md`, M1 to M3 and the minors)

- **M1** `tablelayout.spec` pins the mockup's numbers as literals (rim 6, lip 3, bevels 3 and 6, text gap 12, gap 9, keys 33 and 45, Done 105x60, text 24, ring 51 with 12 bulbs and 3 red, bands 150 and 210, pads 12, 12, 24, 24, plaque 60, strip 39) and its audit compares to 9, 12 and 150 instead of Config.
- **M2** the exact words (`DONE`, `LEAVE`, `YOUR TURN`, `THEIR TURN`, `PLEASE WAIT`, `VS`, the hints, the chain hint) are pinned in `GameCopy.table`, and the shell and art are pinned to take them from it.
- **M3** `TableLayout.doneLit(turn, you, lock)` is the pure rule Checkers uses to light Done (truth table in the spec); source pins for the pad (`if enabled then onTap()`, `hit.Active = on`, starts dim), `doneButton.set(chain)`, `ctx.send({ endTurn = true })` (the only `endTurn`), and for Leave (config confirm times, armed on the first tap, `onForfeit()` called once and only in the fire branch, `Sure?`, no taps after firing; the pure `LeaveConfirm` is exercised with the config's times: a double tap and a late tap do not fire). No `UICorner`, `UIStroke`, `UI.corner`, `UI.stroke`, `ImageLabel` or asset id in `TableArt`. The pack's Test plan has rows 14 to 16 for these; the L3 halves (one Checkers chain, a two-tap Leave on a seated match) are the verifier's.
- **Minors** the Mancala banner (0.36 x 0.14, declared intended, shown only with text) is pinned; the ring counts seconds only on your turn and shows a static hourglass on the opponent's turn (the mockup's design, the old shell counted for either seat); the mockup `docs/ui/ui-board-games-arcade-family.html` line 55 still says Mancala 1032x1375 is 1008x600 while the data and the build use 1008x720 (stale text, left for the PO: this ticket does not edit `docs/ui`).

Mutations, one per fix on a scratch copy of `src` and `tests` (reverted after each; 22 of 22 caught by `tablelayout`, or `gamelayout`): Rim 6 to 4, Gap 9 to 6, PhoneBottomBand 150 to 100, TabletBottomBand 210 to 150, Pad.wide 24 to 12, TextGap 12 to 9, LEAVE to Leave, DONE to OK, PLEASE WAIT to WAIT, Mancala hint cut, a dim Done that takes taps, a pad that stays active when dim, `set(chain)` to `set(false)`, `endTurn = false`, Done lit outside a chain, Done lit on their turn, Leave forfeiting on the first tap, Leave guard 0, Leave confirm bypassed, `UI.corner` in `TableArt`, the Mancala banner 0.14 to 0.5, RingRedAt 3 to 5.
