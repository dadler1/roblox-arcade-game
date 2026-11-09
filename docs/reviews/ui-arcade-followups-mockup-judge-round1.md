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
