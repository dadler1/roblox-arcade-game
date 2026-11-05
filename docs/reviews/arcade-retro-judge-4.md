# Arcade retro judge 4: docs/ui/arcade-hud-juice.html (retro pass v9)

Coverage: all seven desktop frames seen whole at 100 percent. Phone frames seen for Snake, Run and Escape, Brick Buddies and Bagel Tennis (Bagel top-right cut off in one view, then seen). Tablet Basket Toss and Mountain Racers seen in pieces (1375 px wide, pane 800 px), so their far edges were judged from 3 to 4 views.

| Line | Lowest | Game | Evidence |
| --- | --- | --- | --- |
| A1 Retro read | 7 | Bagel Tennis | Pixel art and a small palette on six games; the air hockey table is plainer. |
| A2 Silhouettes | 5 | all | Nested rectangles everywhere: 58 px "Roblox system bar" box inside each frame, double-bordered "Event" and "Show intro card" buttons, stat boxes inside strips. |
| A3 Pop | 5 | all | Strips, stat tags and Leave X are flat 1 px outlines; no bevel or pressed state shown on the HUD. |
| A4 Simplicity | 6 | all | Each frame carries a 58 px dark system bar with three squares and a caption; it is chrome, not game. |
| A5 Reference layout | 5 | Snake (desktop and phone) | Play field is a centre column; decorative grass sides and a bottom band fill the rest. |
| A6 Complete | 6 | Basket Toss tablet, Snake phone | Tablet floor is a large flat plank area; phone Snake has a 60 px decorative band under the field. |
| A7 Focus | 6 | Bagel Tennis | Leave X and score tags sit on the field edge, competing with the play area. |
| A8 Big screen and frame | 5 | Snake desktop | Field is 306 x 306 in a 708 x 309 screen, about 43 percent of the view; the others are about 53 to 59 percent. The mockup's "90 percent" claim counts decoration. |
| A9 One text size | 7 | Bagel Tennis | Score tags are smaller than the stat numerals on other games. |
| A10 Purpose | 7 | all | No duplicate counters found; the system bar and two annotation buttons are mock chrome. |
| A11 One control family | 6 | Mountain Racers, Run and Escape | Cyan filled pads, outlined "Event" buttons and small square Leave X are three shape families. |
| A12 No overlap, aligned | 6 | Bagel Tennis (desktop and phone) | Score tags "2" and "1" sit on the bottom corners of the field; top strip (y 0 to 39) overlaps the field (y 9). |
| A13 Breathing room | 7 | Snake | Top strip is clear; stat cluster is tight at top-left. |
| A14 One arcade | 7 | Bagel Tennis | Same frame logic on six games; Bagel uses a different field and score style. |
| A15 Child test | 7 | Bagel Tennis | Hearts, stars, fire and crown read; the air hockey score tags are less obvious. |

Concrete defects per game:
- Snake (desktop): play field is a narrow centre column; grass sides are decoration (A5, A8). Stat boxes nest inside the top strip (A2).
- Snack Drop (desktop): pillars on both sides carry a teal chest panel and a red ring as decoration, not game (A5). Frame nests the system bar above the strip (A2, A4).
- Basket Toss (desktop, tablet): tablet floor is a large plank area with no function (A6). Stat tags are flat outlined boxes (A3).
- Run and Escape (desktop, phone): desktop field 453 x 255 in the centre; phone bottom pads are big cyan rectangles that do not match the outlined "Event" buttons (A11).
- Mountain Racers (desktop, tablet): steer pads are cyan chevron rectangles, a third shape family (A11). Tablet scene has a hard vertical seam at about x 560 between road panel and roadside panel (A14).
- Brick Buddies (desktop, phone): brick walls on both sides are decoration; top strip sits in a nested dark box (A2, A4).
- Bagel Tennis (desktop, phone): score tags overlap the field edge (A12); Leave X sits on the field top-right, the strip overlaps the play area (A7, A12). Score tags are smaller than other games' stats (A9).

Per-game average (estimated from the 15 lines above, desktop plus phone or tablet where seen): Snake 5.9, Snack Drop 6.3, Basket Toss 6.0, Run and Escape 6.1, Mountain Racers 6.2, Brick Buddies 6.1, Bagel Tennis 5.8.

Result: FAIL. Lines A2, A3 and A8 score 5; A12 and A7 carry the overlap defect on Bagel Tennis; every game is capped at 7 by its defects.
