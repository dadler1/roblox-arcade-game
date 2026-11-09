# UI judge round 6: docs/ui/ui-arcade-followups.html (R-0041)

Evidence: rubric docs/product/arcade-retro-rubric.md, measured file docs/reviews/ui-arcade-followups-mockup-measure.md, the After frames 02, 04, 06, 08, 10, 12, 14, 16, 18 each against its v9 frame, the states frame 19, and Before frames 11 and 13 (for the 401 Racers and Basket comparisons). Pixel checks by script on frames 08, 14 and 16. PNGs are 1:1 with a 9 px margin per side (726x329 for 708x311, 405x702 for 387x684). The v9 lowest scores are my reading of the v9 frames, not a re-scored v9.

| Line | v9 lowest (game) | mockup lowest (game, frame) | DELTA | pixel evidence |
| --- | --- | --- | --- | --- |
| A1 Retro | 8 (Snake 750, v9-00) | 9 (Racers 401, 12) | 9 | 8-bit type and 3 to 4 px shadows on pads; NEW cyan-rule plate 9,57 w369 h54 reads flatter than the pads (tiny nit) |
| A2 Silhouettes | 7 (Brick 750, v9-05) | 8 (Basket 750, 02) | 10 | Leave X key 663,3 in dark corner tab 660,0 48x48 is a box in a box, but v9 Snake, Brick and Bagel use the same tab: INHERITED; no circles or pills |
| A3 Pop | 6 (Basket 750, v9-02) | 10 (all After) | 10 | pads 6,149 w111 h84 and 9,513 w180 h120 have shadow depth; frame 19 pressed pad drops its shadow and darkens |
| A4 Simplicity | 8 (Run 750, v9-03) | 10 | 10 | no own-name or portrait box; labels are short words |
| A5 Reference layout | 8 (Bagel 401, v9-10) | 10 | 10 | v9 layout kept; 401 stacks leave 24 to 39 px above and below the field |
| A6 Complete | 6 (Basket 750, v9-02) | 6 (Basket 750, 02: x 0 to 126, y 39 to 245 empty) | 10 | empty side columns are identical in v9-02: INHERITED |
| A7 Focus | 8 (Brick 750, v9-05) | 9 (Run 401, 10: plate 9,63 and cell 9,129) | 9 | new bright plate and cell sit above the field; field still the largest element (tiny nit) |
| A8 Big screen | 9 (Snake 750, 90.3%) | 9 (Racers 750 screen, 88.6%) | 10 | screen shares unchanged from v9 and arcade-refresh-verify-2 |
| A9 One text size | 8 (Snake 750) | 10 | 10 | plate, cell, strip and plaque glyphs match (BAGEL TENNIS and FIRST TO 3 same size) |
| A10 Purpose | 8 (Snake 750, status and Leave) | 10 | 10 | every new element states a score, a goal or a how-to |
| A11 Control family | 7 (Basket 750, grey X) | 10 | 10 | pads, X key and cells share the square silhouette; X now red, still square |
| A12 Overlap, aligned | 9 (Snake 750, min gap 9 px) | 7 (Brick 750, 08, plaque 576,81) | 7 | NEW: BRICKS text at screen x 580 to 680 inside plaque 576 to 690, so 4 px left inset and 10 px right; LEVEL, LIVES, COMBO are about 12 px each side (calculated from 90 px text) |
| A13 Breathing room | 7 (Run 401, v9-08) | 10 | 10 | 401 top stacks keep 18 to 24 px gaps; pads and cells 9 px apart, no overlaps (measured 0 in all frames) |
| A14 One arcade | 7 (Snake 401 vs Bagel 401) | 10 | 10 | one header strip, plate, pad and cell family across all seven games |
| A15 Child test | 7 (Snake 750, v9-00 fire count) | 10 | 10 | words on every HUD element; cells explain the goal with icons |

New defects per frame (counted in DELTA):
- 08-brick-750-after: plaque "BRICKS" 576,81 w114 h66; text 580 to 680; left inset 4 px vs about 12 px on sibling plaques. New (v9-05 has no such plaque). Severity small. Fix: widen the plaque or shorten the label.
- 10-run-401-after: plate 9,63 w369 h54 and cell 9,129 w369 h60 stack over the sky above the field (y 63 to 189). Tiny nit for A1 and A7.
- 12-racers-401-after: plate 9,57 w369 h54, flat cyan rules. Tiny nit for A1.

Inherited, not counted: Basket 750 empty side columns (v9-02); the X in a dark corner tab (v9 Snake, Brick, Bagel); field at x 0 on the 401 frames (v9 401 same); "(art)" placeholders and the empty table band in 16 (y 474 to 531), the stand-in table; "COMBO" and "BEST" labels replace v9 icon-only stats (not a defect).

Not defects: the 48 px X tab crosses the cyan strip rule by 9 px on 02, 04, 10, 12, 14, 16, 18. It is the designed notch, with 3 px margin on every side.

DELTA result: A12 = 7 (new defect on Brick 750), the other 14 lines are 9 or 10.

PASS or FAIL: FAIL (A12 delta 7; every other line 8 or more).
