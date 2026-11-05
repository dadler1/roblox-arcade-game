# Arcade retro judge 2 (R-0033), mockup docs/ui/arcade-hud-juice.html

Judged by eye at 100 percent in the browser pane (desktop frames for all seven games; portrait frames for Snake, Run and Escape, Brick Buddies, Bagel Tennis; tablet frames for Basket Toss and Mountain Racers, partly). The page's own "overlaps 0" text was not used.

| Line | Lowest | Game | Evidence |
| --- | --- | --- | --- |
| A1 Retro read | 7 | Mountain Racers | Pixel chips and palette read as arcade, but the sky and road gradients are soft. |
| A2 Silhouettes | 5 | Brick Buddies | Number chips, the X chip and the 1UP/2UP tags are dark rectangles sitting inside the frame's bracket corners, so rectangles nest in rectangles. |
| A3 Pop | 6 | Snake | Stat chips and the crown chip are flat boxes with no visible pressed state. |
| A4 Simplicity | 5 | Bagel Tennis | "1P2" and "2P1" are cryptic labels a child cannot read at a glance; Mountain Racers adds a tiny "prog" track. |
| A5 Reference layout | 4 | Snake | The 306 px field sits between two wide empty teal panels, unlike the reference's full-bleed play area. |
| A6 Complete | 4 | Snake | Left and right teal panels are large empty regions with no content. |
| A7 Focus | 5 | Snake | The field is under half the screen width, so the frame and empty panels pull the eye. |
| A8 Big screen and frame | 4 | Snake | Play field about 306 by 306 in a 708 by 309 screen, about 43 percent of the width (reference is about 90 percent). |
| A9 One text size | 6 | Bagel Tennis | The "1P2" and "2P1" labels are set larger than the stat numerals used on every other game. |
| A10 Purpose | 6 | Brick Buddies | "1UP" and "2UP" tags repeat the paddle colours and add little; Bagel's labels duplicate the score role. |
| A11 One control family | 6 | Run and Escape | BLAST and JUMP are beveled rectangles, Mountain Racers uses chevron pads, Snack Drop uses a square d-pad: three shapes for one role. |
| A12 No overlap, aligned | 5 | Basket Toss, Run and Escape | Bottom strip (y 270 to 309) sits over the play field (y 39 to 309 and y 45 to 300); chips and BLAST/JUMP sit on the court and track. |
| A13 Breathing room | 5 | Mountain Racers | Speed chip, Leave X and place chip cluster into one dark block at top right with no gap. |
| A14 One arcade | 6 | Snake | Snake and Snack Drop use different HUD placement (chips over the field versus a full top strip). |
| A15 Child test | 4 | Bagel Tennis | "1P2" and "2P1" do not say score or who is winning; a child needs reading to know the score. |

## Defects by game

- **Snake (desktop):** empty teal side panels either side of a narrow field (A5, A6, A8); stat chips "12" and "3" float over the top-left of the field and the crown "120" chip sits over the bottom-left panel (A7).
- **Snack Drop:** top strip and bottom chips are clean; the d-pad square is a one-off shape next to the rectangle pads of other games (A11).
- **Basket Toss:** bottom chips "3" and "120" sit on the court floor, inside the play field (A12); side stripe bands are empty (A6). Tablet: "stat 120" best-score chip is not seen in the visible crop; not verified.
- **Run and Escape:** bottom strip overlaps the play field; BLAST and JUMP pads cover field area (A12, A11).
- **Mountain Racers:** speed chip, Leave X and the place chip run together at top right (A13); tiny "prog" track at bottom left is cramped (A4, A13); steer pads are a third pad shape (A11).
- **Brick Buddies:** lower half of the field is empty purple (A6); "12" chip sits right against the X chip, both nested in dark boxes (A2, A13); 1UP/2UP tags are boxed (A2).
- **Bagel Tennis:** "1P2" and "2P1" labels are unclear and larger than the stats (A4, A9, A15); red corner marks touch the label chips (A12). The air hockey frame reads correctly.
- **Portrait frames:** Snake and Run and Escape look reasonable; Brick portrait has an empty lower half; Bagel portrait labels are cut at the edge of the crop.

Scores for every line are 7 or lower because at least one game has a defect on each line.

PASS or FAIL: **FAIL**
