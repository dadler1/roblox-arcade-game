# Judge round 5: docs/ui/ui-arcade-followups.html (R-0041)

Evidence: the 9 After frames (02, 04, 06, 08, 10, 12, 14, 16, 18), 19-states, the v9 frames (00, 02, 03, 05, 07, 08, 10), Before frames 11 and 13 (for Racers and Basket 401), the measured file, and 1:1 crops (3x to 4x) of the Leave X, cell glyphs and Bagel surround. Placeholders ("(art)", "(unchanged)", side scenery) are not counted.

| Line | v9 lowest (game) | mockup lowest (game, frame) | DELTA | pixel evidence (new or inherited) |
| --- | --- | --- | --- | --- |
| A1 Retro | 8 (Snake 750, v9-00) | 8 (all, 02-18) | 10 | Same pixel font, bevelled pads and pixel glyphs as v9; nothing new. |
| A2 Silhouettes | 6 (Racers, 11: MOUNTAIN RACERS in a nested box) | 8 (all) | 10 | Nested box gone (12: plate with cyan rules only); X and pads square; no round shapes. |
| A3 Pop | 7 (Basket 750, v9-02: flat grey X, no pressed state) | 9 (19-states) | 10 | 19 pressed pad drops its shadow and darkens; red X pressed state visible. |
| A4 Simplicity | 8 (all) | 8 (all) | 10 | No own-name box; labels only; nothing new. |
| A5 Reference layout | 8 (all) | 8 (all) | 10 | Top strip, bottom goal strip and side pads follow v9 placement. |
| A6 Complete | 8 (all) | 8 (Bagel 16) | 9 | Bagel 16 has a 57 px flat band below the scoreboards (627 to 684); nit only. |
| A7 Focus | 8 (all) | 8 (all) | 10 | Field keeps the centre; HUD stays at the edges. |
| A8 Big screen and station | 8 (Bagel, v9-10: wood rim, rails, goal slots) | 6 (Bagel 401, 16) | 7 | Frame 16 is a flat blue surround with no rim, rails or goal slots (new vs v9-10); see D2. |
| A9 One text size | 8 (all) | 8 (all) | 10 | Bagel, Run and Snake 401 use one size for plate, cell, decal and stat text. |
| A10 Purpose | 8 (all) | 8 (all) | 10 | COMBO, BEST, LEVEL, LIVES each carry a value; no duplicate. |
| A11 One control family | 8 (all) | 8 (all) | 9 | Pads (filled teal, shadow) and cells (outline) differ, but cells are read-only; nit only. |
| A12 No overlap, aligned | 8 (Brick, v9-05) | 7 (Basket 750 02, Run 750 04) | 7 | X is 42 px at y 3 to 45 and hangs 6 to 7 px below the 39 px strip rule (new, see D1). |
| A13 Breathing room | 7 (Brick 750, v9-05: stats packed into 135 px strip) | 8 (Run 750 04, Run 401 10) | 8 | Cell glyphs sit 2 to 4 px under the cell top rule (tiny nit, D3). |
| A14 One arcade | 8 (Bagel, v9-10) | 8 (all) | 10 | Bagel blue is inherited from v9-10; no new family break. |
| A15 Child test | 8 (all) | 8 (all) | 10 | BLAST and JUMP are labelled with icons; FIRST TO 3 and FINISH FIRST are plain words. |

New defects per frame (new or worse than v9):

- D1, A12, severity 2, cap 7: frames 02 and 04 (Basket and Run 750), and 10, 12, 14, 18 (401 frames). Leave X is key 663,3,42,42 (Basket and Run 750) or 342,3,42,42 (401). Its bottom at y 45 is past the 39 px strip bottom, and the cyan rule stops at x 657 or 336 beside it. v9 X was 33 px inside the strip (669,3,33,33, bottom 36). Crop 02-x shows the step.
- D2, A8, severity 3, delta 7: frame 16 (Bagel 401, field 0,234 384x240). Surround is a flat blue fill with a thin dark frame. v9-10 has a wood rim at the top, red rails and goal slots. The air hockey table is no longer visible.
- D3, A13, tiny nit (not counted): frame 10 cell REACH THE DOOR (9,129) glyph top about 2 px under the rule; frame 12 cell FINISH FIRST (9,123) about 4 px; frame 14 cells at y 141. Nit only.
- Not counted: Snake 750 (06) COMBO plaque at 549,120 sits centred against the two left plaques (42,81 and 42,159); asymmetric, not misaligned. The after frames are screen-only crops, so the cabinet bezel cannot be judged from them.

Result: FAIL. Two lines are under 8 (A8 at 7, A12 at 7), both from new defects. D2 (Bagel table) is the one to fix first; D1 is a 6 px X offset that the 33 px v9 key did not have.
