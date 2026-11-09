# ui-arcade-followups mockup judge log

Frames: 1:1 PNGs rendered by headless Chrome into docs/reviews/ui-arcade-followups-mockup-frames/ (19, incl. the states sheet; v9 comparison PNGs in .../v9/); measured rects in docs/reviews/ui-arcade-followups-mockup-measure.md. Rounds 1 to 3 were run before the PO's delta rule (v9 compare, measured numbers); rounds 4 to 8 follow it. Fresh Haiku each round.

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

---
## Round 4
# Judge round 4: ui-arcade-followups mockup (R-0041)

Evidence: the 9 After frames and frame 19 opened at 1:1, the Before frames 11 and 13, v9-00 to v9-12, the measured file, the rubric and the reference JPG. The v9 column is my own reading of the v9 PNGs on the same rule. The mockup column is the absolute lowest score, inherited defects included. DELTA counts only new or worse defects.

| Line | v9 lowest (game) | mockup lowest (game, frame) | DELTA | pixel evidence |
|---|---|---|---|---|
| A1 Retro read | 8 (Bagel 401, v9-10) | 9 (Bagel 401, 16) | 10 | Pixel font, small palette and pixel glyphs on every After frame; nothing new. |
| A2 Silhouettes | 7 (Run 401, v9-08) | 7 (Run, Racers, Basket, Snake 401: 10, 12, 14, 18) | 7 | Cyan-rimmed title plates (10: 27,63,330x54; 12: 27,57; 14: 27,75; 18: 27,51) are black rectangles inside a cyan rectangle. NEW: v9 has no plate. |
| A3 Pop | 6 (Run 750, v9-03; no pressed state in v9 PNGs) | 9 (Run 401, 19) | 9 | Pads carry a lower shadow; pressed state (19) is darker with the shadow gone and the label dropped. Pressed step is subtle (nit). Cells are not interactive, not counted. |
| A4 Simplicity | 8 (Bagel 401, v9-10) | 8 (Basket 401, 14) | 9 | 14 stacks strip, plate, three cells, power meter and strip; nit only. |
| A5 Reference layout | 6 (Basket 750, v9-02) | 7 (Snake 750, 06; Bagel 401, 16) | 7 | 06: two plaques on the left, one on the right (COMBO 549,120); bands y 0 to 81 and y 225 to 311 are empty. NEW: v9 keeps top and bottom strips. |
| A6 Complete | 6 (Bagel 401, v9-10) | 7 (Bagel 401, 16; Snake 750, 06) | 7 | 16: nothing between y 606 and 684 (78 px), no bottom strip; 06: empty bands as in A5. NEW. |
| A7 Focus | 8 (Run 750, v9-03) | 8 (Run 401, 10) | 9 | Cyan plate 27,63,330x54 is the brightest element above the field; nit only. |
| A8 Big screen | 8 (Snake 401, v9-07) | 8 (all nine After frames) | 10 | Screen shares unchanged from v9 (numbers in brief). Cabinet is cropped out of every frame, so the station is not scored. |
| A9 One text size | 5 (Run 401, v9-08: "230" larger than "37") | 9 (all After frames) | 10 | Strip labels, plates, cells, pads and meter labels use one pixel size; placeholder labels excluded. |
| A10 Purpose | 7 (Basket 750, v9-02) | 9 (all) | 10 | Each element maps to score, time, combo, best, objective or control; no duplicates. |
| A11 One control family | 7 (Run 750, v9-03) | 9 (Run 401, 10; 19) | 9 | Pads and X key share one silhouette and bevel; how-to cells are flat and not tappable (nit). |
| A12 No overlap, aligned | 6 (Bagel 401, v9-10) | 7 (Basket 401, 14; Snake 401, 18) | 7 | No overlaps in any frame (measured). NEW margin mismatch: 14 plate x 27 to 357 while cells and meter run x 9 to 378 and strip text sits at 6. |
| A13 Breathing room | 7 (Brick 750, v9-05) | 7 (Snake 401, 18) | 7 | X key 342,3,42x42 ends at y 45; plate 27,51 starts at y 51: 6 px, the tightest top stack in the set. NEW. |
| A14 One arcade | 6 (Bagel 401, v9-10) | 7 (Bagel 401, 16) | 7 | 16 has no status strip under the top rule, no bottom strip, and an unboxed title 27,81,330x36 where the other 401 games use a cyan plate. NEW. |
| A15 Child test | 8 (Basket 750, v9-02) | 9 (Basket 401, 14; Snake 401, 18) | 9 | Labels and glyphs read at a glance; the yellow arch above REACH THE DOOR in 10 is unclear (nit). |

New defects per frame (coordinates from the measured file, px of the screen):
- 10 Run 401 after: plate "RUN AND ESCAPE" 27,63,330x54 is a rectangle nested in a cyan rectangle (A2); nit on A7 and A15.
- 12 Racers 401 after: plate "MOUNTAIN RACERS" 27,57,330x54, same nesting (A2).
- 14 Basket 401 after: plate "BASKET TOSS" 27,75,330x54 nested (A2); cells 9 to 378 and meter 9 to 378 against plate 27 to 357 (A12).
- 16 Bagel 401 after: no top status strip (only X at 342,3); no bottom strip, so y 606 to 684 is empty; title "BAGEL TENNIS" 27,81,330x36 has no plate (A6, A14).
- 18 Snake 401 after: X key bottom at y 45 against plate 27,51 top, 6 px gap (A13); plate nested (A2); plate margin as in 14 (A12).
- 06 Snake 750 after: plaques SCORE 42,81, BEST 42,159, COMBO 549,120; empty bands y 0 to 81 and y 225 to 311 (A5, A6).
- 08 Brick 750 after: striped side bands behind the plaques are inherited from the v9-05 brick columns; not counted.
- 02, 04, 19: no new defect found.

Inherited, not counted: placeholders "(art)", the dark field boxes, the striped brick columns, the blue table on Bagel.

PASS / FAIL: FAIL. Lines at 7: A2, A5, A6, A12, A13, A14.

---
## Round 5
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

---
## Round 6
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

---
## Round 7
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

---
## Round 8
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

---
## Summary after round 8 (the series limit of 5 more rounds is used; the last mockup edit is NOT judged)

| Round | Lowest delta lines | Verdict |
| --- | --- | --- |
| 4 | A2, A5, A6, A12, A13, A14 at 7 | FAIL |
| 5 | A8 7 (Bagel table surround), A12 7 (X hung below the strip) | FAIL |
| 6 | A12 7 (BRICKS plaque inset); all other lines 9 to 10 | FAIL |
| 7 | A2, A7, A12 at 7, A15 at 6 (stat icons shown as plain squares) | FAIL |
| 8 | A15 7 (401 After frames had words but no icons); all other lines 8 or more | FAIL |

After round 8 the mockup was changed once more and not re-judged: the 401 stats now carry icon + word + value (star SCORE, hourglass TIME, flame COMBO, crown BEST, trophy PLACE, bolt SPEED; inner gap 6 px, icon-to-word 3 px). Residual risk in that edit: in Basket and Run 401 the top bar is tight (SCORE ends at x 180, TIME starts at 192, TIME ends at 330, the corner tab starts at 339).

Judge noise found and answered with pixel evidence: round 7 called the label-over-number plaque a "wrap" (it is the v9 Brick plaque shape); rounds 5 and 7 counted the placeholder boxes and the rim stand-in as defects; round 6 gave Basket 750 A6 = 6 for the empty side columns, which are identical in v9-02.

## Pack changes needed (the mockup follows Daniel's rules and the rubric; the PO updates the pack)

| Pack row | Pack says | Mockup now does | Why |
| --- | --- | --- | --- |
| UI-40 Leave key | 42 px key hung 3 px into the frame body, inside the 39 px strip | 42 px key in its own 48x48 corner tab (the v9 notch), 3 px margin on all sides, nothing below the tab; strip ends at the tab (50 or 51 px less than the screen width removed) | A12 (key hung 6 px below the strip rule, 6 px stub beside it) |
| UI-37 how-to row, Run and Escape and Mountain Racers 401 | three cells 117x60 (JUMP, BLAST, EXIT / STEER, BOOST, FINISH) | one cell 369x60: REACH THE DOOR / FINISH FIRST | JUMP, BLAST, STEER repeat the pads and EXIT repeats the Leave X (A4, A10: "no redundant elements"); purposeful share stays above 0.40 (Run 52.2, Racers 55.6 after; Basket 52.7, Bagel 46.6, Snake 47.7) |
| UI-38 pads | label under the pad (750), icon over word (401); pads 105x60 at y 149 (750), 183x120 at y 513 (Run) and 183x111 at y 522 (Racers) | label inside the pad on every layout (one rule): 750 pads 111x84 at x 6 and 591, y 149; 401 pads 180x102 at x 9 and 198, y 531 | A9/A11 one rule for pad labels; A7 the thumb keys pulled the eye from the field; they stay at least 2x the 44 px minimum |
| Pad and key states | not specified | up, hover, pressed drawn (frame 19): pressed = bevel inverts, key moves 3 px down-right onto its shadow, fill darker | A3 pop, "a pressed state" |
| Side-column tabs, decals (750) | decal in Steel grey, 3 px above the tab, COMBO 90 wide, BEST 72 wide right-aligned | decal in the stat-word cream (same style as every stat word), 5 px above the tab (y 243), BEST left-aligned at the tab icon (x 618) | A9 one style for COMBO and BEST |
| Snake on 750 | SCORE and COMBO plaques, BEST in the tab with a decal, top-left tab removed | SCORE over BEST plaques in the left column (y 81 and 159), COMBO plaque right (y 120); no BEST tab, no decal; no top strip | A5/A6 plaques floating in empty columns; one COMBO/BEST style |
| Plaques (Snake, Brick) | 114x66, label in the stat colour | 120x66, label in cream (colour stays in the top lip and the icon), icons are drawn pixel shapes | A9/A12 longest word (BRICKS) had a 3 px inset; one label colour |
| Stats on 401 | the words cost the icon (SCORE 123 / TIME 73 words only) | icon + word + value everywhere (star, hourglass, flame, crown, trophy, bolt); inner stat gap 6 px (was 9), icon-to-word gap 3 px; TIME at x 192; BEST right-aligned at x 261, SPEED at x 225; Snake 401 top = SCORE, bottom = COMBO and BEST | A15 child test (a non-reader reads the icon); NOT judged yet |
| Marquee and deck edges | plate 330 at x 27; cells x 9, 135, 261; pads at x 6 | plate, goal cell, cells, meter and pads share the edges x 9 to 378 (plate 369 wide) | A12 one margin |
| Title plate | cyan frame around a black box (9 px border) | black bar with cyan top and bottom rules (6 px), no nested rectangle | A2 rectangle in a rectangle |
| Snake 401 | plate y 51 | plate y 57, fruit row y 123 | A13 6 px under the Leave tab |
| Bagel Tennis 401 | plain title text, FIRST TO 3 cell at y 129, plaques 183x96 at y 510 | title in the same plate (y 75), FIRST TO 3 cell y 141, plaques 180x96 at x 9 and 198, y 531 | A14 one arcade (title) and A6 (band under the plaques) |
| Basket Toss 401 POWER meter | 12 segments, 27 wide | 12 segments 24x30, gap 3, 21 px insets in the 369x96 plate | the 27 px segments overflowed the plate |
