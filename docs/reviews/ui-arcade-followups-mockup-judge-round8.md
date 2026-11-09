# Judge round 8: ui-arcade-followups mockup (R-0041)

Evidence: the 19 After/Before frames and the 7 v9 frames, opened 1:1; measured file docs/reviews/ui-arcade-followups-mockup-measure.md; rubric docs/product/arcade-retro-rubric.md. Delta = 10 minus severity of new or worse defects vs v9 (same game). Coordinates are screen px (origin top-left).

| Line | v9 lowest (game) | mockup lowest (game, frame) | DELTA | pixel evidence (new or inherited) |
| --- | --- | --- | --- | --- |
| A1 Retro read | 9 (Basket 750, v9-02) | 9 (Basket 750, 02) | 9 | Arcade font and pixel stat icons match v9; nit: smooth-edged lightning and chevron glyphs on pads, inherited from v9-03 pad icons. |
| A2 Silhouettes | 9 (Run 750, v9-03) | 8 (Snake 401, 18) | 8 | No round or pill shapes; plate SNAKE 9,57 369x54 and cells 9,564 117x60 are single-outline boxes, not a box nested in a panel; Leave X key sits in its 48x48 tab, the v9 notch, inherited. |
| A3 Pop | n/a (v9 has no state sheet) | 9 (19-states, 04, 10) | 9 | Pads have a drop shadow (04 BLAST 6,149 111x84) and a PRESSED state in 19 (pad 252,192 105x84 darker, shadow gone); Leave X pressed in 19 too. New defect: none. |
| A4 Simplicity | 9 (Snake 750, v9-00) | 8 (Racers 401, 12) | 8 | No own-name or portrait box; 401 frames add a plate and a how-to cell (12: 9,57 369x54 and 9,123 369x60) above the field, each with one job; nit only. |
| A5 Reference layout | 8 (Basket 750, v9-02) | 8 (Snake 750, 06) | 8 | Same layouts as v9; 06 side columns hold plaques and placeholder scenery only; inherited. |
| A6 Complete | 8 (Bagel 401, v9-10) | 8 (Bagel 401, 16) | 8 | Blank table bands 474 to 531 and 627 to 684 in 16 are the wood-rim stand-in (excused); nothing else missing; nit only. |
| A7 Focus | 9 (Run 750, v9-03) | 8 (Run 750, 04) | 8 | Teal pads 111x84 (6,149 and 591,149) and cyan plate bars are heavier than v9 pads 105x60, but field 453x255 stays dominant; nit only. |
| A8 Big screen and frame | 9 (v9 numbers) | 9 (Racers 88.6 lowest) | 9 | Screen share 88.6 to 94.1 percent on all games (Bagel 91.6, Snake 90.3, 401 91.7 to 94.1), unchanged from v9; inside 85 to 95. |
| A9 One text size | 9 (v9 frames) | 9 (Basket 750, 02) | 9 | One Arcade size everywhere; plaque label and value share it (08 LEVEL / 1, 06 SCORE / 123); nothing new. |
| A10 Purpose | 8 (Snake 401, v9-07) | 8 (Racers 401, 12) | 8 | Progress track at 12 (6,654 105x21) has no label; drawn per brief and kept; no duplicate elements found. |
| A11 One control family | 9 (Run 750, v9-03) | 8 (Basket 401, 14) | 8 | Pads are filled teal with shadow (04, 10, 12); how-to cells in 14 (9,141; 135,141; 261,141, 117x60) are outlined navy boxes, a second box style that is not a control; nit only. |
| A12 No overlap, aligned | 8 (Basket 750, v9-02, gap 0 px) | 9 (Snake 750, 06) | 9 | Overlaps 0 on all frames (measured); smallest gap 9 px (v9-02 table: 0 px); nit: 06 plaques sit 39 px from the left edge and 42 px from the right. |
| A13 Breathing room | 8 (Run 401, v9-08, gap 15 px) | 8 (Run 401, 10) | 8 | New 9 px gutters: BLAST 9,531 180x102 and JUMP 198,531 180x102 (gap 9); top stack strip, plate 9,63 and cell 9,129 is denser than v9-08. |
| A14 One arcade | 8 (v9-00, v9-05) | 8 (Snake 401, 18) | 8 | Status is a strip in Basket and Run, plaques in Snake and Brick, none in Bagel; v9 already split this way; inherited. |
| A15 Child test | 9 (v9-02, 07, 08: icons on each stat) | 7 (Snake 401, 18; also 10, 12, 14) | 7 | 401 frames drop the star, hourglass, flame and crown: 18 SCORE 123 at 6,9, COMBO 12 at 6,654, BEST 8 at 282,654 are text only, while v9-07 shows star 12, flame 3, crown 120; new defect, severity 3. |

New or worse defects per frame (coordinates from the measured file or the PNG):
- 10 Run 401 after: stat icons gone (SCORE 6,9 w153; TIME 186,9; COMBO 6,654; BEST 282,654), v9-08 keeps star, clock, flame, crown (A15). Pads 9 px apart (A13).
- 12 Racers 401 after: PLACE 1 (6,9) and SPEED 50 (246,654) lost their icons (A15).
- 14 Basket 401 after: SCORE, TIME, COMBO, BEST text-only (A15); AIM/HOLD/SHOOT 9 px gutters (A13).
- 18 Snake 401 after: SCORE, COMBO, BEST text-only (A15); SWIPE/EAT/AVOID cells 9 px apart (A13).
- 06 Snake 750 after: plaque margins 39 (left) vs 42 (right), 3 px nit (A12).
- 02 Basket 750 after: BEST decal 618,243 72x24 ends at x 690, the 8 stat ends at 702; nit, not counted.
- 16 Bagel 401, 04, 08, 19: no new defect; blank bands in 16 excused as rim stand-in; 19 PRESSED labels offset 3 px (411 vs 414), nit.

PASS or FAIL: FAIL. A15 (Child test) is 7 because the four 401 After frames drop the stat pictograms that v9 and the Before frames have. Every other line is 8 or more.
