# ui-arcade-followups mockup judge (3 rounds, Haiku, fresh each round)

Frames rendered 1:1 by headless Chrome into ui-arcade-followups-mockup-frames/. Round 1 ran after the geometry fixes (field and cell class bugs, pad glyphs, POWER overflow, alignment); round 2 after how-to pictograms replaced yellow squares; round 3 after the Racers progress track. Verdict every round: FAIL (every line under 8). Full round reports follow.

---
## Round 1
# Judge round 1: docs/ui/ui-arcade-followups.html (R-0033 rubric, independent judge)

Scope: all 18 frames in docs/reviews/ui-arcade-followups-mockup-frames/, After frames judged, Before frames used to tell introduced from inherited. Six game families appear (basket, run, snake, brick, racers, bagel); the rubric names seven, so A14 is judged on six.

| Line | Lowest | Game | Origin | Evidence |
| --- | --- | --- | --- | --- |
| A1 Retro read | 6 | run | H | Arcade 24 pixel type and square chips carry the HUD, but the chevron and lightning glyphs in 04 and 10 are smooth anti-aliased vectors, and bagel 16 is a flat full-bleed blue with no pixel texture. |
| A2 Silhouettes | 5 | snake 401, basket 401, brick 750 | I | New legend cells (10, 12, 14, 18) and the POWER box (14) are boxes inside bordered boxes; brick plaques (08) sit as rectangles on striped rectangles. |
| A3 Pop | 5 | bagel 401, snake 750, brick 750 | I | New plaques and legend cells are flat with no depth or pressed state; no pressed state is drawn for any pad in any frame. |
| A4 Simplicity | 5 | run 401 | I | Unlabelled yellow pips in JUMP/BLAST/EXIT (10), STEER/BOOST/FINISH (12), AIM/HOLD/SHOOT (14), SWIPE/EAT/AVOID (18) and FIRST TO 3 (16) need explaining. |
| A5 Reference layout | 5 | snake 750, bagel 401 | mixed | 06 floats plaques in empty flanks; 16 has wide empty blue above the title and below the cells. |
| A6 Complete | 4 | snake 750 | mixed | 06 has no control area and no top strip; SCORE, COMBO and BEST sit at three anchors with large empty dark regions, so it reads as missing controls. |
| A7 Focus | 5 | brick 750 | H (plaques over stripes I) | Saturated rainbow columns (07, 08) pull the eye more than the 408x306 field. |
| A8 Big screen and frame | 3 | all six | H | Field area is 31 to 35 percent of a portrait view (run, racers, basket, bagel at 384x216 to 384x240) and 42 to 57 percent landscape, far below 85 to 95 percent; field sizes are identical in each Before. Bagel 16 shows no air hockey table or station. |
| A9 One text size per type | 4 | basket 750, run 750, snake 750, brick 750 | I | COMBO has four treatments: grey label (02, 04), orange plaque (06, 08), cream text in the bottom strip (10, 14), cream text in the top strip (18). Bagel title is plain text while the others use a sign plate. |
| A10 Purpose | 5 | run 401 | I | The JUMP/BLAST/EXIT legend (10) duplicates the BLAST and JUMP pads below it, and EXIT duplicates the Leave X; the pips do nothing a child can read. |
| A11 One control family | 5 | run 750, run 401 | I | Dark bevelled legend cells look like pads but are passive; pad labels sit outside the pad in 04 and inside it in 10 and 12. |
| A12 No overlap, aligned | 5 | basket 750, run 750, run 401, bagel 401 | mixed | The Leave X and its dashed hit box sit on the strip's cyan rule (02, 04, 10); 16 keeps a stray cyan stub under the X (inherited from 15); left margins differ in 16 and 18 (cells at 15 or 18 px, title at 36 px, field at 10 or 12 px). |
| A13 Breathing room | 5 | brick 750, snake 401 | I | Brick plaques in 08 stack about 13 px apart; SCORE 123 COMBO 12 in 18 ends about 25 px from the Leave X. |
| A14 One arcade | 4 | snake 750, brick 750, bagel 401 | H (worse I) | Top strip is missing in 06, 08 and 16 while the others have one; bottom strip appears in some portrait games but not bagel; brick uses plaques over stripes, a different HUD language. |
| A15 Child test | 5 | run 401 | I | Word labels help, but a child cannot tell what the yellow pips mean (10, 12, 14, 16, 18) or why one pip differs from two. |

Defects per game (element, what is wrong, where):
- Basket 750 (02): COMBO and BEST labels are small grey text beside chips in the bottom corners, and the flanks are empty; the Leave X box crosses the strip rule.
- Basket 401 (14): POWER meter is a box inside a box; AIM/HOLD/SHOOT legend cells look like pads but are not.
- Run 750 (04): pads are labelled in cyan outside the pad, unlike the portrait run (10) where the labels sit inside.
- Run 401 (10): legend row duplicates the pads; EXIT cell duplicates the Leave X; yellow pips unexplained.
- Snake 750 (06): no controls at all in the After; SCORE 3 and COMBO 2 plaques float in the flanks; mock values (SCORE 3) conflict with snake 401 (SCORE 123).
- Snake 401 (18): SWIPE/EAT/AVOID pip cells unexplained; SCORE 123 COMBO 12 runs close to the X; the title sign sits about 15 px under the strip rule.
- Brick 750 (08): rainbow stripes are the loudest element on screen; plaques stacked 13 px apart over them.
- Racers 401 (12): LEFT and RIGHT pads carry labels inside; STEER/BOOST/FINISH pip cells unexplained; BOOST and FINISH have no control shown.
- Bagel 401 (16): title is plain text, not a sign like the others; stray cyan stub under the X; no station or table visible behind the blue field.

Verdict: FAIL. All 15 lines score below 8. A8 is the big one and is inherited from the approved v9 field sizes; most other failures are introduced by this delta (legend cells, pips, duplicate EXIT and legend pads, COMBO styling, plaques over brick stripes).

---
## Round 2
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

---
## Round 3
# UI judge round 3: ui-arcade-followups mockup (R-0033 rubric, A1 to A15)

Scope: all 18 frames at 1:1 in docs/reviews/ui-arcade-followups-mockup-frames/. After frames judged; Before frames used as context. "Inherited" = present in the Before or the approved v9 field sizes; "new" = introduced or changed by this mockup.

Line | Score | Lowest game (frame) | Evidence
A1 | 6 | Run portrait (10), Racers portrait (12) | Pad and how-to glyphs (lightning bolt, chevrons, arrows, trophy) are smooth anti-aliased vector shapes, not chunky pixel sprites. New.
A2 | 5 | Run (10), Racers (12), Basket (14), Snake portrait (18) | Title plaques are a thick cyan frame around a black inner box, a rectangle nested in a rectangle. Inherited from 03, 05, 13, 17; kept unchanged.
A3 | 5 | Snake portrait (18) | SWIPE, EAT and AVOID plates are flat outlined boxes with no depth. No pressed state is shown on any pad or plate. New (plates); pad shadows inherited.
A4 | 5 | Racers portrait (12), Basket portrait (14) | Bottom-left track pictogram (cyan chip, line, flag) and the POWER meter need explaining. New.
A5 | 5 | Snake landscape (06), Basket landscape (02) | Side columns are empty dark bands with only the plaques; field 453x270 is 64 percent of width on basket. Side layout new; field size inherited.
A6 | 5 | Snake landscape (06) | SCORE and COMBO plaques float mid-side, BEST sits alone bottom-left, the bottom-right is empty. New.
A7 | 6 | Brick landscape (08) | Saturated rainbow gutters on both sides pull the eye more than the field. Inherited from 07, kept.
A8 | 4 | Snake landscape (06) | Field 306x306 is 43 percent of the 708 screen width; cabinet not visible in any frame. Field size inherited from approved v9 (unchanged in this ticket, as stated); the HUD does not fix it.
A9 | 6 | Run landscape (04) vs Run portrait (10), Bagel portrait (16) | Pad labels are cyan under the pad in landscape but cream inside the pad in portrait; title plaque framed on 10, 12, 14, 18 but bare text on 16. New.
A10 | 4 | Run portrait (10) | Top row JUMP, BLAST and EXIT plates repeat the large JUMP and BLAST pads below; EXIT repeats the X. New.
A11 | 5 | Run portrait (10) | JUMP and BLAST appear as outlined plates at the top and as filled teal pads at the bottom, two silhouettes for one action. New.
A12 | 4 | Bagel portrait (16), Snake portrait (18) | Trophy glyph sits on the top border of the FIRST TO 3 plaque; the X sits over a dark bar at top-right (16, bar inherited from 15); red X glyph overlaps the AVOID plate's top border (18). New on 16 trophy and 18 glyph. Also the enlarged X in landscape After frames (02, 04, 06, 08) touches the top border and rule.
A13 | 5 | Run portrait (10), Snake portrait (18) | 10 stacks top bar, title, three-plate row and field with no gap; 18 has "COMBO 12" butting into the X. New.
A14 | 5 | Bagel portrait (16), Brick landscape (08), Snake landscape (06) | Bagel is a full blue background (inherited from 15); brick uses rainbow gutters; stat treatment changes per game (chips in 02 and 04, plaques in 06 and 08, bottom text in 10 and 14). New for stat treatment.
A15 | 4 | Basket portrait (14) | HOLD is drawn as two yellow bars, which reads as a pause button; a child may not know it means hold to charge. New.

Defects per game (element, what is wrong, frame):
- Run portrait: top how-to row duplicates JUMP and BLAST and adds EXIT beside the X (10-run-401-after.png).
- Run portrait: top band packed with no breathing room; TIME 73 nearly touches the X (10-run-401-after.png).
- Run landscape: COMBO and BEST label styling and pad label colour differ from the portrait pads (04-run-750-after.png).
- Racers portrait: track pictogram in bottom-left is thin and unexplained at 1:1 (12-racers-401-after.png).
- Racers portrait: FINISH text nearly touches its plate edges (12-racers-401-after.png).
- Basket portrait: HOLD glyph reads as pause (14-basket-401-after.png).
- Basket landscape: side bands about 130 px empty each side; no how-to or pad row shown (02-basket-750-after.png).
- Snake landscape: plaques float at mid-side and field is 43 percent of width (06-snake-750-after.png).
- Snake portrait: how-to plates below the field, not in the marquee band the intent names; plates flat; glyph overlaps AVOID border; COMBO 12 here vs COMBO 2 on the landscape After (18-snake-401-after.png).
- Brick landscape: rainbow gutters compete with the field; X crowds top border (08-brick-750-after.png).
- Bagel portrait: trophy sits on plaque border; X over a dark bar; empty band under YOU and THEM cards; title has no frame unlike the others (16-bagel-401-after.png).

Lowest scores by line are above. Defects not introduced by this mockup (inherited): title plaque nesting, bagel blue background, rainbow brick gutters, landscape field sizes, X dark bar on bagel.

PASS or FAIL: FAIL. Lines A1 to A15 are all below 8. Several defects are new in this mockup (pad duplication, HOLD glyph, trophy and glyph overlaps, stat treatment and pad label inconsistency), so this round is not ready for Daniel.
