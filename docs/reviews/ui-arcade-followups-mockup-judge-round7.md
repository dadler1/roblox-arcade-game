# Judge round 7: docs/ui/ui-arcade-followups.html (R-0041), delta vs v9

Evidence: the 9 After PNGs (02,04,06,08,10,12,14,16,18), 11 and 13 (401 Before), 19 states, v9-00/02/03/05/07/08/10, the measured file and the reference. Coordinates are measured-file px of the screen. Placeholders ("(art)", "field (unchanged)") not counted.

| Line | v9 lowest (game) | mockup lowest (game, frame) | DELTA | pixel evidence |
| --- | --- | --- | --- | --- |
| A1 Retro read | 8 (Run 750, v9-03) | 8 (Basket 750, 02) | 8 | Pixel font and bevels hold; new letter-spaced text ("S C O R E") is a tiny nit. |
| A2 Silhouettes | 8 (Snake 750, v9-00) | 7 (Snake 750 06; Brick 750 08) | 7 | New: dark plaques sit inside the dark side area (06 SCORE 39,81 120x66; BEST 39,159; 08 LEVEL 15,81; LIVES 15,159). Rect in rect, not in v9. |
| A3 Pop | 8 (Run 401, v9-08) | 8 (Run 750, 04; states 19) | 8 | Pads keep depth (04 BLAST 6,149 111x84); PRESSED pad in 19 loses shadow and sits lower. Plaques are flat, but v9 stats were flat too (inherited). |
| A4 Simplicity | 8 (v9-07) | 8 (Snake 401, 18) | 8 | New: EAT cell (135,564) shows a red square where v9 had fruit art, so it needs explaining. |
| A5 Reference layout | 8 (Snake 750, v9-00) | 8 (Snake 750, 06) | 9 | Field centred, plaques balanced about the field (left gap 42, right gap 39). No new defect. |
| A6 Complete | 8 (Snake 750, v9-00) | 8 (Snake 750, 06) | 9 | Right side holds only COMBO; the empty lower-right is inherited from v9 (right side was empty too). |
| A7 Focus | 9 (Run 401, v9-08) | 7 (Run 401, 10) | 7 | New: pads 180x120 at 9,513 and 198,513 (v9 105x60 at 6,579). Racers 12 LEFT/RIGHT 180x111 and Basket 14 POWER segments are also bright. These pull the eye below the field. |
| A8 Big screen and frame [M] | 90.3 (Racers 88.6 lowest) | 90.3 (Racers 88.6 lowest) | 9 | Not re-measured; brief numbers unchanged, field sizes inherited. |
| A9 One text size | 8 (v9-03) | 9 (all 9 After frames) | 9 | One size (Arcade 24) on every After frame; v9 mixed number sizes. |
| A10 Purpose | 8 (v9-02) | 8 (Snake 750, 06) | 8 | Nit: SCORE and BEST both carry the same yellow square (06 at 39,81 and 39,159). |
| A11 One control family | 9 (v9-08) | 9 (Run 401, 10) | 9 | X key, pads and LEFT/RIGHT share one bevelled-rectangle family. |
| A12 No overlap, aligned | 9 (v9-07) | 7 (Brick 750, 08) | 7 | New: LEVEL 1 (15,81) and BRICKS 6 (573,81) wrap the number to a second line; LIVES 1 and COMBO 2 keep icon and number on one row. Baselines differ. Measured overlaps 0 in all frames. |
| A13 Breathing room | 8 (v9-03) | 8 (Basket 750, 02; Run 750, 04) | 8 | Nit: COMBO decal (6,245 to 269) sits 3 px above the bottom strip (272). |
| A14 One arcade | 8 (v9-00) | 8 (Snake 750, 06) | 9 | Side-plaque 750 layout versus bottom-bar layout is inherited from v9; 401 frames share one logic. |
| A15 Child test | 8 (v9-02) | 6 (all 9 After frames) | 6 | New: star, clock, fire and crown icons (v9) became plain coloured squares (02: SCORE yellow 6,9; TIME cyan 282,9; COMBO orange 6,245; BEST yellow 618,245). A child must read the words. |

New defects by frame (counted in DELTA):
- 02 Basket 750: COMBO decal 6,245 is 3 px above the strip at 272 (A13 nit); icons replaced by squares (A15).
- 04 Run 750: same COMBO nit (A13); squares (A15).
- 06 Snake 750: SCORE 39,81 and BEST 39,159 plaques are rectangles in the side area (A2 7); SCORE and BEST share a yellow square (A10 nit).
- 08 Brick 750: LEVEL 1 at 15,81 and BRICKS 6 at 573,81 wrap the number to a second line; LIVES and COMBO do not (A12 7). Plaques are rectangles in rectangles (A2 7).
- 10 Run 401: pads 9,513 and 198,513 at 180x120, larger than v9 105x60, draw the eye from the field (A7 7).
- 12 Racers 401: LEFT and RIGHT pads 180x111 at 9,522 and 198,522 (A7 same reason).
- 14 Basket 401: POWER segments bright green (9,510 369x96) next to the field (A7 nit, counted once).
- 16 Bagel 401: FIRST TO 3 cell 96,141 192x60 is tight (trophy near the top border); not counted, nit only.
- 18 Snake 401: EAT cell 135,564 red square needs explaining (A4 nit); squares as icons (A15).
- 19 states: no new defect; PRESSED pad shows depth change.

Inherited, not counted: basket 401 plate 75 vs 57 to 63 on other 401 frames (v9 had 90, 78, 72, 51); placeholder "(art)" boxes.

Lowest DELTA: A15 6. Lines under 8: A2 7, A7 7, A12 7, A15 6.

PASS or FAIL: FAIL (A2, A7, A12, A15 under 8).
