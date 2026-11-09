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


## Rounds 4 to 8 (PO's second brief: the judge reads 1:1 PNGs one at a time with the measured rectangles; the mockup follows Daniel's rules where the pack conflicts)
Frames: `docs/reviews/ui-board-games-arcade-family-mockup-frames/<Game>_<device>_<mine|sam>.png` (24 files, exact device size, headless Chrome) and `measured-rects.md` (every rectangle, gap, tap size, text-fit and overlap count from the mockup's own layout code). Each round was a fresh Haiku given both. Changes made between rounds, each from a defect the judge proved with pixels:
- Before round 4: Done got the word DONE; ring shows "18s"; one plate style (top strip, plaque), keys with Peach lips and sheen; stepped rim (Brown, Peach); piece trays (dark well, lit lip) instead of loose slabs; 9 px gaps in every upright; one-line hints in column layouts; Mancala 1375x1032 became a column layout (board 1176x588, 0.86 of the width). Round 4 lowest lines 5 to 6 (H2 5, H8 5, A2 5, A10 5).
- After round 4 (round 5 fixes): the hint "WAIT FOR YOUR TURN" was wider than its 95 px box on Mancala 750x381 and clipped: now PLEASE WAIT, and a text-fit audit was added (0 on all frames); hourglass in the ring on the opponent's turn; THEIR TURN so the name appears once; trays one size per frame and on one centre line; plaque lip to lip; Mancala pits with stepped corners and a bevel; felt is a checker like the arcade stage.
- After round 6: ring digits Void on red (contrast 3.4:1 to 5.4:1); Mancala boards taller on the uprights (264 and 720 high) so there are no dead bands; group anchored high; trays dimmed to 62 percent; gaps too small for a tray get none.
- After round 7: Four in a Row showed a finished game (four yellow in column 4): position changed; ring, plaque, board, hint and Done aligned to the board's edges; a word LEAVE next to the Leave key; right-column trays start at the hint's left edge; Four in a Row 1375x1032 board 903x774.
- After round 8 (the last): the Leave key moved 15 px in on side layouts so the word LEAVE centres under it. This one change is not re-judged.

Round 8 lowest per line: H1 9, H2 6 (LEAVE word off-centre, fixed afterwards), H3 8, H4 6, H5 5, H6 7, H7 7, H8 6, H9 5, H10 5, H11 7, H12 7; A1 7, A2 6, A3 5, A4 6, A5 6, A6 5, A7 7, A8 7, A9 8, A10 4, A11 8, A12 6, A13 6, A14 7, A15 7. Not PASS. Round 7 was similar (H2 6, H5 6, H9 6, H10 6, A10 6, A6 6, A8 6).

Still failing, and why (pixel facts from the numbers file and the PNGs):
- A10 4, H10 5, A6 5, A4 6: the trays read as filler on the wide and tall frames. They are the only thing filling the side columns; the pack asked for calm table art in 167 px gaps. Removing them makes the empty squares 150 to 290 px (pack: at most 150), which H9 5 and A6 punish. The change that fixes both is real table props (a score pad, dice, a labelled pieces rack) drawn as art: that needs Daniel's art decision (pack question 1), not more rectangles.
- H5 5, A3 5 (boards flat): the boards have a 3 px inset bevel (Checkers squares, Four in a Row field, Mancala pits) and the judge still reads them as flat fills at 1:1. A glossier board needs sprites (the arcade shell uses sprites from `scripts/art/retrolib.py`); CSS rectangles cannot.
- H8 6: the judge calls the 36 px Checkers cell "under 44 px" on 750x381. That is a pack number (cell 36; hit circles r22 = 44 px diameter on the dark squares, centres 50.9 px apart); the grey hint is Steel on Night, 5.1:1 by computation.
- A8 7: Four in a Row 1375x1032 is 0.79 of the safe height. 0.85 needs a 828 px tall board, which with 7:6 cells is 966 px wide; a centred board may be at most 929 px wide before it enters the thumbstick notch (219 + 9). 0.79 is the maximum on that tablet.
- H4 6, A2 6 (rectangle in rectangle): rim, felt, tray and board nest by nature of a table; the arcade shell nests frame, stage and field the same way.
- H2 6, A12 6: the LEAVE word centring (fixed after the round).
The Haiku judge also misread things in some rounds (a 0 px gap at the Leave key that the numbers file shows is 6 px or more, "board 30 percent of the view", stale rectangle lists), so its scores are lower bounds. A fresh judge on a stronger model, then Daniel's eyes, is the next gate.

## Added copy (all in the mockup)
DONE (Checkers pad, with the drawn tick); LEAVE (next to the Leave key); "18s" (ring on your turn); a drawn hourglass (ring on the opponent's turn); THEIR TURN (replaces SAM'S TURN); PLEASE WAIT (hint on the opponent's turn); one-line hints in column layouts ("TAP A PIECE, THEN A SQUARE", "TAP A COLUMN TO DROP", "PICK A PIT"); the plaque shows only the game name.

## Pack changes needed
| Pack row | Pack says | Mockup now does | Why |
| --- | --- | --- | --- |
| Gaps, upright group | ring band 63, 3 px to the board, 3 px to the deck; plaque needs 63 spare | 9 px between strip, plaque, ring row and board; hint 12 px under the board; plaque needs 69 spare; top0 57, a sixth of the slack on top | the pack's own 9 px rule; measured gaps were 3 and 6 px |
| Hint | two lines, 24 px | one line in column layouts, two in side columns; PLEASE WAIT on the opponent's turn | frees 24 px (Done sits in the turn band, 9 px above the phone's art-only band); a live "tap" hint on the opponent's turn misled |
| Done (Checkers) | 105x60 pad, tick, no word, in the deck | tick plus the word DONE; in column layouts in the turn band at the board's right edge; grey when it is not your turn | Daniel prefers labelled buttons (PO); the deck put Done inside the jump zone on 1032x1375 and 0 px above the phone band |
| Ring | seconds inside | "18s" in Void ink; hourglass on the opponent's turn | labelled number (contrast 5.4:1, was 3.4:1); a blank blue square read as a placeholder |
| Turn words | "YOUR TURN" / "SAM'S TURN" plus the name | "YOUR TURN" / "THEIR TURN" plus the name once ("SAM" or "VS SAM") | the name was on screen twice |
| Leave | X keycap only | keycap plus the word LEAVE (left of the key in the strip, under it on side layouts, key 15 px further in) | labelled controls |
| Plaque | 60 high, or 150 on Mancala 1032x1375 | always 60; same plate style as the top strip (Plum, Peach lip, Brown base); marquee bulbs; no seed row; the opponent strip is the same plate | one plate style; a 150 px plaque held one word |
| Rim and felt | Brown, Peach, Void; Night felt with stripes | 3 Brown outside, 3 Peach inside; felt is a dim checker like the arcade stage | bezel look, family match |
| Table art | calm art, no recipe | piece trays: a dark well with a lit lip holding dimmed stacks (Checkers purple and red, Four in a Row red and gold) or a seed pile (Mancala); one size per frame; only in gaps 9 px clear of everything; on the phone upright between the thumbstick and jump zones | fills the gaps; still judged as filler (see above) |
| Mancala 750x381 and uprights | 512x288 / 384x216 / 1008x600 | 512x288 unchanged; 401: 384x264; 1032x1375: 1008x720 | free height was empty bands |
| Mancala 1375x1032 | 1008x504, side columns, board 46 px above centre | column layout: ring row on top, board 1176x588 at y 84, hint under it; 0.86 of the width | the board was 38 percent of the view |
| Four in a Row 1375x1032 | 882x756 | 903x774 (cell 129) | the largest centred board that clears the notches |
| Column elements | ring and hint at the 12 or 24 px pad | ring, plaque, hint and Done share the board's left and right edges | alignment |
| Board share metric | along the shorter safe side | along the better axis (Mancala 1375x1032 is 0.86 of the width) | a 2:1 board cannot fill the height |
| 401 px boards at x 8 | 8 px margin | unchanged; the rim is drawn over the lip on that side | a 381 px board breaks the 48 px Mancala pits |
| Done on 1032x1375 | right of the deck | right of the turn band, as on the phone | zone clearance |
| States | not specified | opponent's turn: hourglass ring, PLEASE WAIT, Done grey, no pit outline; your turn: Checkers selected piece with its two legal squares, Four in a Row column highlight (an unfinished position) | every state has a designed look |
