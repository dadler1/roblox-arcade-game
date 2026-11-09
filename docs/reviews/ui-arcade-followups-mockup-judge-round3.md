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
