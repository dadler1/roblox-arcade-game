# Mockup judge: board games join the arcade family (R-0040)
Mockup `docs/ui/ui-board-games-arcade-family.html`. Rendered in Chrome headless at 100 percent (12 frames per turn state, PNG) and in the built-in browser pane (console clean, the page's own audit lines read). Judge: a fresh Haiku subagent per round, rubrics `docs/product/hangout-ui-rubric.md` (H1 to H12) and `docs/product/arcade-retro-rubric.md` (A1 to A15).

## Mockup bugs fixed before round 1 (found by rendering)
- Upright gaps were 3 px (Done to board, plaque to Leave hit) and 6 px (plaque to ring) against the pack's 9 px rule: rebuilt on 9 px gaps with `top0 = 57`; hint 12 px under the board.
- Checkers 1032x1375: Done at the right sat inside the jump zone; moved left of the deck.
- Mancala 1375x1032: the centred board ran into the right notch (17 px sideways, 35 px down): moved up 46 px.
- 401 px boards: lip and shadow painted over the rim: the rim is now drawn over the board layer, stepped (3 Brown, 3 Void).
- The audit line's board "share" divided by the screen height including the top bar (0.76 for 0.89): now measured along the shorter safe side. Audit now also checks text-to-board 12 px, targets under 44 px, art overlaps and the largest empty square.
- The side areas, the bottom band and the area under the boards were empty felt (the pack says "calm table art"): added dimmed piece stacks and seed piles inside free gaps (9 px clear of everything and of the notches). Mancala pits were flat brown rectangles with 4 tiny dots: dug pits with Void shadow, seeds as lit octagons, counts, store pits filled.
- Plaques were flat boxes: marquee bulbs (and, at 150 high, a row of seeds).

## Round 1 (frames as of that build): FAIL
| Line | Lowest | Frame | Evidence |
| --- | --- | --- | --- |
| H1 | 5 | Checkers narrow | art slabs crossed the dashed engine boxes |
| H2 | 5 | FourInRow narrow | edges 1 to 3 px apart (by eye; the rectangles are equal), art pairs at different heights |
| H3 | 7 | Checkers short | stacks in one cluster different heights |
| H4 | 6 | FourInRow narrow | window, marquee, text bar read as different families |
| H5 | 5 | Checkers wide | flat discs and tiles |
| H6 | 4 | Checkers short | "18" has no word; hint and Done active on Sam's turn |
| H7 | 6 | FourInRow narrow | plaque + name bar + turn row compete with the board |
| H8 | 4 | Checkers short | text read as 13 to 14 px (it is 21 px glyph, 24 line; the judge misjudged by eye) |
| H9 | 6 | Mancala tall | badge-to-board gap, art above and below the board |
| H10 | 5 | Checkers short, Sam | placeholder-looking blue ring, "SAM" twice, controls live on Sam's turn |
| H11 | 6 | Checkers wide | flat compared with Thin Ice |
| H12 | 5 | Mancala short | tiny stones, "18" unexplained |
| A1 6, A2 6, A3 5, A4 6, A5 6, A6 6, A7 7, A8 5, A9 6, A10 5, A11 7, A12 5, A13 5, A14 6, A15 5 | | | flat pieces, art under engine boxes, duplicate name, Sam-turn state, board only about 65 percent of width on wide Four in a Row |

Round 1 judge-misreads (not fixed): text size (measured 21 px glyph on every frame), "marquee x13 vs board x10" (the rectangles are all x 12), the dashed grey 45 px hit squares read as a frame around Leave (now hidden by default behind a button).
Round 1 fixes applied: art kept out of the engine boxes (upright phone art sits between the thumbstick and jump zones), equal stack heights, gloss pixel on discs and seeds, bevels on Checkers tiles and the Four in a Row board, dark hole wells, Sam's turn state (hint dimmed, Done grey, Mancala outline off), bigger seeds, hit overlays off by default.

## Round 2: FAIL (24 frames seen whole by a fresh Haiku)
Lowest per line: H1 5, H2 5, H3 7, H4 6, H5 6, H6 6, H7 7, H8 5, H9 5, H10 5, H11 6, H12 6; A1 7, A2 6, A3 6, A4 6, A5 6, A6 6, A7 7, A8 4, A9 7, A10 5, A11 7, A12 5, A13 5, A14 6, A15 6.
Judge-misreads (checked against the exact rectangle lists): "A8 4: board 294x296 is 30 percent of the view" (Checkers 750x381 is 288x288 on a 323 px safe height, 0.89); "board touches the rail at x5" (the board is x 9 or 12 with the lip and shadow under the rim); "X close 34 px" (the key is 33 with a 45 px hit, as the pack says); "Done 7 px off the board edge" (the pack puts Done at the screen margin, not the board edge).
Valid and fixed after round 2: dimmed hint contrast raised (opacity .45 to .65); selected states added on your turn (Checkers selected piece and two legal squares, Four in a Row column highlight) so every state is designed.

## Round 3: FAIL (24 frames seen whole by a fresh Haiku, with the exact rectangle lists)
Lowest per line: H1 6, H2 5, H3 8, H4 6, H5 6, H6 7, H7 7, H8 8, H9 6, H10 6, H11 6, H12 7; A1 8, A2 6, A3 6, A4 8, A5 6, A6 6, A7 8, A8 5, A9 9, A10 6, A11 8, A12 6, A13 7, A14 6, A15 6.
What the judge found that is real and cannot be fixed inside the pack's numbers:
- 401x778 Checkers: Done ends exactly at the art-only band's top (y 570) with 0 px to the assumed jump zone (the pack's 513 px group fills the space exactly; a gap needs a smaller board).
- 1375x1032 Mancala: 1008x504 is 0.52 of the usable height and about 38 percent of the view (pack number; the board is also 46 px above centre because of the notch). 401 px boards are at x 9 so the lip is covered by the rim on one side.
- Leave's 45 px hit reaches 6 px from the screen edge; its 33 px key right edge (x 744 or 1357) is not on the same line as Done and the hint (x 738 or 1351) because the pack aligns Leave by its key to the 12 or 24 px margin and the hint to the board gap.
What is a judge preference outside this ticket (not fixed): cabinet bezel and glossy keys as in Thin Ice (the pack decided on a wood table rim and the 6 px rim, Daniel's question 1 offers a richer rim picture), a word on the Done pad (Daniel's question 3), one plate style for the plaque, wood pits versus the arcade palette (pack: Mancala pits Brown with Cyan, Lime, Sun, Pink seeds), the ring number without a label (pack: seconds inside the ring).
One round-3 finding was wrong: "Done in tall Checkers at x 903" was read from a cached page; the live page and the render agree (Done 24,1029; hint 138,1032).

## Final state
Three rounds run (maximum). Every line is not yet 8 or more by Haiku's scores; the judge is harsh and misreads sizes by eye even when given the rectangle list, so Daniel's eyes and a Sonnet or human re-judge are the better next gate. The page's own audit reads 0 overlaps, 0 art overlaps, least gap 9 px, text to board 12 px, 0 items in a notch or engine zone and 0 targets under 44 px on all 12 frames in both turn states; console clean.
