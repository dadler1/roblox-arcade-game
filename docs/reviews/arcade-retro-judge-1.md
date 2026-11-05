# Arcade retro judge 1 (R-0033): mockup docs/ui/arcade-hud-juice.html

Scored at 100% in the Browser pane (800px wide pane, so tablet frames were read in two horizontal scrolls). Games: Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers, Brick Buddies, Bagel Tennis; portrait row and tablet row checked.

Lowest score per line (game that got it, evidence):
A1 7 (Snake, Mountain Racers): pixel forms and one palette read retro, but the Snake board and the racer sky use soft flat gradients and a modern rounded panel.
A2 4 (all): the component reference is all pills (GO, BACK, LEAVE, STOP), the turn ring is a round disc, and every game puts a rectangle inside the screen (Basket Toss cage, Run and Escape inner frame, Mountain Racers cyan frame, Brick Buddies field, Bagel Tennis court).
A3 6 (Run and Escape, Mountain Racers): BLAST, JUMP, steer pads are flat navy or dark boxes with a thin edge; a pressed state exists only in the reference.
A4 5 (Snack Drop, Mountain Racers): move stick is a dark square with a white plus, which reads as a medical sign; top strip icons (star, flame, lightning, helmet) need explaining.
A5 6 (Snake portrait): balanced in landscape, but the portrait board leaves its bottom third as empty teal stage.
A6 5 (Snake portrait): large empty region at the bottom of the portrait frame; the cabinet around it is missing.
A7 5 (Bagel Tennis): giant score numerals "1" and "2" sit in the play field and pull the eye from the ball.
A8 4 (all, Bagel Tennis worst): the station is not visible around any game (only a thin border); Bagel Tennis is a flat red rectangle with a faint rim, not an air hockey table.
A9 5 (Bagel Tennis, Mountain Racers, Run and Escape): "1"/"2" in the field, "1UP"/"2UP" in the strip, "2/4" lap text larger than "092", and BLAST/JUMP labels larger than strip digits.
A10 5 (Bagel Tennis, Snake): score shown twice (strip "1UP X05 2UP" plus field numerals; top "0012" plus bottom "0120"); flame "X03" multiplier unexplained.
A11 4 (Run and Escape, Snack Drop, Mountain Racers): BLAST and JUMP are rounded rectangles, the stick is a square, Leave is a square keycap, and the reference uses pills for the same roles.
A12 4 (all games): Leave X (45x45) is taller than the 27px strip and overlaps its right end and the stage corner; Brick Buddies Leave X crowds "X12"; bottom 1UP/2UP tags sit on the stage edge.
A13 5 (Run and Escape portrait): star, score, flame, timer and Leave X are packed into one 27px strip with no gap.
A14 6 (Mountain Racers, Brick Buddies, Bagel Tennis): strips share a frame, but the status items change per game (helmet and bolt, heart and flame, 1UP/2UP text, timer or no timer).
A15 5 (Snack Drop, Brick Buddies): the plus stick, the flame multiplier, and the red heart sprite in the Brick Buddies field have no obvious purpose to a child.

Defects per game (element, what is wrong, where):
- Snake (landscape): top strip "0012 X03", stage edge is a rounded panel; bottom "0120" with crown icon; Leave X is a square keycap overlapping the strip end (top right).
- Snake (portrait): bottom third of the stage empty (below the pad-free board); no cabinet around the screen.
- Snack Drop: move stick "+" in a dark rounded square, lower left over the catch zone; Leave X overlaps the strip end (top right); timer "0:42" box in the middle of the strip.
- Basket Toss: cage inner rectangle nested in the screen (centre); backboard and pole sit inside the cage edge; Leave X overlaps strip end; tablet frame extends past the pane.
- Run and Escape: BLAST and JUMP pads (bottom corners) larger text than strip digits; JUMP pad touches the bottom strip; portrait strip crowded (star, 0230, flame, timer, Leave X).
- Mountain Racers: strip uses helmet and bolt icons and "2/4" larger than "092"; steer pads are navy boxes on the road; cyan frame nested in the screen; bottom progress track is a separate thin strip with no label.
- Brick Buddies: top-left "3" with heart clipped at the corner, "X12" crowded by Leave X; red heart sprite in the field bottom centre (not a paddle or ball, unclear); 1UP/2UP tags on the bottom edge.
- Bagel Tennis: giant "1" and "2" in the field; "1UP" and "2UP" in the strip with "X05" between, 2UP touching Leave X; the table is a red rectangle with a faint rim, not visibly an air hockey table.
- Component reference (page-wide): pills for GO, BACK, LEAVE, STOP; round turn ring; frame pills for cabinet, hoop, rig and table.

PASS or FAIL: FAIL (A2, A8, A11, A12 at 4; every line below 8).
