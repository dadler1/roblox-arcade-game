# UI judge round 2: ui-arcade-followups mockup (R-0033)

Judged all 18 frames at 1:1 (After is judged; Before is context). Lowest score per line across the games.

| Line | Lowest | Game | Evidence |
| --- | --- | --- | --- |
| A1 Retro read | 6 | all | Pixel-style font and dark palette, but most parts are flat rectangles with thin cyan rules, and the red X is a modern bevelled square. Mostly inherited. |
| A2 Silhouettes | 5 | run-401, snake-750, brick-750 | Rectangle-in-rectangle everywhere: cyan title banner around a dark box, plaques with a framed header inside, POWER box inside a box. Banners inherited; plaque headers introduced. |
| A3 Pop | 6 | snake-750, basket-401 | Pads have a drop shadow (good), but how-to cells and plaques are flat and no pressed state is shown in any frame. |
| A4 Simplicity | 4 | run-401 (After) | BLAST and JUMP appear twice: top cell row (JUMP, BLAST, EXIT) and bottom pads. Introduced by this mockup. |
| A5 Reference layout | 5 | snake-750, basket-750 | Side columns hold small plaques and large empty dark areas; the game is not the dominant view. |
| A6 Complete | 5 | snake-750, bagel-401, racers-401 | Empty regions: snake-750 side columns, bagel-401 space below YOU/THEM, racers-401 gap between gauge row and pads. Racers bottom-left stat "0" has no word. |
| A7 Focus | 5 | brick-750 | Rainbow striped side columns are the loudest thing on screen and pull the eye from the field. Inherited (same in brick-750 Before). |
| A8 Big screen and frame | 4 | snake-750 | Field 306x306 is about 42 percent of the 750 width (basket-750 is 62 percent). Field sizes are inherited from v9, so the small field is not this ticket's fault; the empty side columns around it are. |
| A9 One text size per type | 7 | bagel-401 vs others | One Arcade 24 size holds. Bagel title is unboxed while the other titles sit in a cyan frame; top strip spacing differs per game. Capped at 7. |
| A10 Purpose | 4 | run-401 (After), racers-401 (After) | Duplicate controls (run-401 top cells vs pads). Racers "FINISH" cell is a control-looking element with no clear action. Racers "0" has no purpose label. |
| A11 One control family | 5 | run-401, racers-401, basket-401 | Teal depth pads beside dark bordered cells that look like buttons (STEER, BOOST, AIM, HOLD, SHOOT) on the same screen. Two families. Cells introduced here. |
| A12 No overlap, aligned | 4 | bagel-401, brick-750, snake-750 | X sits on a leftover dark stub (bagel-401; same in Before). Trophy pokes over the FIRST TO 3 plaque top edge (introduced). Snake-750 BEST plaque is not aligned with SCORE and sits on the bottom edge. Field outline is missing top and left edges in run-750 and racers-401 (inherited). |
| A13 Breathing room | 5 | snake-401, basket-750, snake-750 | Snake-401 top strip "SCORE 123 COMBO 12" runs close to the X. Bottom plaques in the 750 frames sit within a couple of pixels of the frame edge. |
| A14 One arcade | 5 | bagel-401 | Bagel uses a saturated blue backdrop; the other six use dark navy. Title treatment differs. Brick uses rainbow columns no other game uses. Blue backdrop inherited. |
| A15 Child test | 5 | racers-401, basket-401, snake-401 | FINISH cell, HOLD cell with a pause-bar icon (reads as pause), and a red square for EAT are not obvious. Racers stat "0" gives no word. |

Defects per game (frame file names are in docs/reviews/ui-arcade-followups-mockup-frames/)

- basket-750 (02): side columns empty and wide; COMBO and BEST plaques sit on the bottom edge. Inherited layout.
- run-750 (04): field top and left outline missing; BLAST/JUMP pad labels stack close to the COMBO/BEST plaques. Pads introduced here, outline inherited.
- snake-750 (06): BEST plaque is alone on the left bottom with no matching right-hand plaque; SCORE and COMBO plaque headers are framed, BEST has none (inconsistent plaque style, introduced); right bottom is empty.
- brick-750 (08): X sits over rainbow stripes; LEVEL and LIVES plaques sit on stripes with no breathing room; stripes compete with the field (inherited from Before 07).
- run-401 (10): JUMP, BLAST and EXIT cells duplicate the bottom BLAST and JUMP pads (introduced). Title banner is a rectangle in a rectangle.
- racers-401 (12): bottom-left "0" has no word while bottom-right says "SPEED 50" (inherited, unfixed). FINISH cell is an unclear control (introduced). Gap between gauge row and pads is empty.
- basket-401 (14): HOLD cell uses a pause-bar icon; AIM uses a plus sign; icon colours differ across the three cells (introduced). POWER meter is a box inside a box.
- bagel-401 (16): X overlaps a dark stub (inherited); trophy overlaps plaque border (introduced); blue backdrop differs from the family; large empty area below YOU/THEM.
- snake-401 (18): EAT as a red square and AVOID as a red X are not self-explanatory for a child; top strip is tight against the X; otherwise the field is the focus and the words carry every stat.

Stats carrying words: basket, run-750, snake-750 (SCORE, COMBO, BEST), run-401, brick (LEVEL, LIVES, BRICKS), racers bottom-left "0" (fails), bagel (FIRST TO 3, YOU, THEM), snake-401, basket-401 pass. Only racers-401 After has a stat with no word.

Verdict: FAIL. Lines A4 (4), A8 (4), A10 (4), A12 (4) are under 8, with A1, A2, A3, A5, A6, A7, A11, A13, A14, A15 also under 8 and A9 at 7. The main introduced defects are the duplicate run-401 controls, the mixed control families on racers and basket, the framed-versus-unframed plaque styles, the racers stat with no word, and the trophy overlap. The small fields (A8) are inherited from the approved v9 look and are noted as such.
