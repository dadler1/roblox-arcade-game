## UI brief: Shared arcade screen, RETRO v9 (slice K2 of arcade-games-refresh)
Card `docs/cards/arcade-hud-juice.md` (R-0024, R-0033) · Mockup `docs/ui/arcade-hud-juice.html` (7 landscape frames, 4 portrait, 2 tablet; every element's x, y, w, h and a self-audit under each frame) · Rubric `docs/product/arcade-retro-rubric.md` (A1 to A15) · Judges `docs/reviews/arcade-retro-judge-1.md` to `-3.md` · Style notes `docs/ui/arcade-retro-style.md`.
Model: Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`). Presentation only: field sizes, Snake's grid, scores, payouts, replay rules unchanged.

## 1. Three layers: frame, stage, field
- **Frame = the station.** Cabinet body (sides 21 px, identity-colour side stripe, 6 px top and bottom, notched corners) for Snake, Snack Drop, Run and Escape, Brick Buddies; same body with cage-post sides for Basket Toss (hoop machine); cabinet body with a 12 px gauge rail for Mountain Racers (racing rig); wood rim with two goal slots and four red corner marks for Bagel Tennis (air hockey table).
- **Stage = the station interior, full-bleed, dim.** It fills every part of the screen the field leaves, so no region is empty and no field floats between blank panels. Drawn 30 to 45 percent darker than the field, with scenery that matches the game, never with UI panels. Snake: grass checker that continues the board's cell lattice, bushes, trees, mushrooms, flowers, rocks. Basket Toss: cage net over the sky and the wood floor (horizon aligned with the field's). Run and Escape: the same moon horizon, a striped planet, craters. Mountain Racers: roadside grass bands, pines, marker posts. Brick Buddies: the field's own brick rows continue across the whole stage in the same grid, dim, so the field is a lit window in a brick wall (no loose blips). Snack Drop: candy-stripe wall and checker floor on the field's floor line. Bagel Tennis: the table top itself (air holes, dashed centre line, centre circle, red end lines, a red crease arc round each goal slot, also in portrait).
- **Field = the lit screen, inset.** A 1-step bevel (dark top and left, light bottom and right, in the identity colour) so it reads as a recessed screen, not a neon box (Snake: a 4-step stone block wall like Thin Ice's bricks, all four sides). Nothing but the field is brighter than the stage. The field is the brightest, most saturated thing on screen, so the eye lands on it (A7) and the strips can never be mistaken for lying on it (A12).
- The device frame shows Roblox's own 58 px system bar as a dark bar with grey icons (not our UI). Landscape screen 708x309 = 90.3% of the 750x323 safe area (rig and table 708x303 = 88.6%). Portrait 387x666 = 89.3%. Tablet 1332x960 = 95.5%.

## 2. Grid, strips, spacing
- **Grid 3 px.** Every x, y, width, height is a multiple of 3 (page prints off-grid 0). One text size: 7 AP = 21 px glyph (Arcade 24), every game and device; digits carry a hard 3 px shadow.
- **Strips are tabs of the frame**: the frame's own dark body, with one lit lip on the edge facing the field and no outline, so they read as bezel, not as boxes on the screen. Leave X is always its own keycap with 6 px on each side and never shares a tab with a stat (Bagel Tennis scores moved to the bottom tabs for this). 39 px tall: full width where the field leaves 39 px (Basket Toss, Run and Escape, Snack Drop, tablets, portrait), otherwise a flush corner tab with one cut corner (Snake, Racers, Brick, Bagel).
- **Baseline:** icons and digits 21 px tall at y = 9 in the bar. **Leave X** 33x33 at y = 3, x = screen width - 39; hit area 45x45, invisible.
- **Spacing:** 6 px bar padding, **9 px between elements**, at most 3 elements in a top strip (Leave counts). Stat = icon 21 px + digits, width 6n+10 AP (n = digits), no leading zeros, at most 3 digits.
- Icons: star score, flame in a row, clock seconds left, crown best, trophy place, bolt speed, heart shared life, **paddle (cyan or red) = that side's score**, dashed track with car and flag = course progress.

## 3. Elements per game (x, w in px from the screen's top-left; screen 708 wide)
| Game | Top | Bottom | Controls | Count |
|---|---|---|---|---|
| Snake | tab w135: score x6, streak x81; tab w45: X x669 | best x6 (tab 96, y 270) | swipe | 4 |
| Snack Drop | bar: score x6, time x321, X x669 | streak x6, best x618 (tabs 60 and 96, y 270) | move pad x6 | 6 |
| Basket Toss | bar: score x6, time x321, X x669 | streak x6, best x618 (tabs 60 and 96, y 270) | drag | 5 |
| Run and Escape | bar: score, time, X | streak, best as Basket | BLAST (bolt) x6, JUMP (caret) x597, 105x60 | 7 |
| Mountain Racers | tab w60: trophy place x6; X x669 | progress x6 (tab 117), speed (tab 78, x630) | steer L x6, steer R x597 (shown pressed) | 6 |
| Brick Buddies | tab w135: heart x6, streak x63; X | none | drag | 4 |
| Bagel Tennis | tab w45: X x669 | tab w60: cyan paddle + my score; tab w60: red paddle + their score (x648) | drag | 3 |
Functions: score = what you did; streak = flame in a row; time = seconds left; best = next goal; place, speed, progress = race state; heart = shared life; paddle + number = that side's score (the paddle colours are the field's paddle colours, so no "1P2" label to decode). Removed: 1UP/2UP tags and rally counter (duplicates; the own paddle pulses in the field), X multiplier, leading zeros, Level/Mode/Target plates.
**Pads sit on the stage, never on the field:** each is 105x60 in a side zone at x6 (left) or x597 (right) and y 186 (Snack Drop, Run and Escape) or y 180 (Racers); the field starts at x126 and ends at x579, so the clear gap is 15 px, and the pad bottom is 24 px above the bottom tabs. In portrait they sit in the bottom strip band below the field. **Self-audit:** the page recomputes every rect: overlaps 0, off-grid 0, smallest gap between elements 6 px or more, smallest bar-to-field gap 0 (Basket Toss: the full bar sits flush on the field's top edge, no overlap), pads clear bars by 6 px or more.  Snack Drop's field is now 453x270 (was full-bleed 708x309) so its pad can sit outside it: a decision for Daniel below.

## 4. Controls: one keycap family, no words
Square body, 1 AP corner notch, lit top face, bright role rim, 3 AP dark skirt, hard 3 px shadow; pressed: face drops 2 AP, shadow goes (live in the page: press any pad; Mountain Racers' right steer pad is drawn pressed). Leave X (33x33) and every pad share this build; every pad is one colour (cyan) and 105x60 with a pixel icon: bolt (shoot), caret up (jump), chevrons (steer), four arrows (move). No pill, disc, octagon, text label. Turn ring: square frame of 12 square bulbs, seconds inside, no face.

## 5. Silhouette roles (square-cornered)
Frame tab (strip), keycap, starburst callout (CLOSE!), notched ribbon (Flash word), notched intro card with crest, square turn ring, station frame. Role is read by icon, not by shape.

## 6. Pop, motion, copy
Pop on interactive or live things: keycap press (`BrickPop`), pop digits rising 27 px in 6 steps (same 21 px size) when a stat changes, starburst callouts, intro bulbs 1.25 Hz; reduced motion holds the lit frame. Sounds: `ComboUp`, `ComboBreak`, `NearMiss`, `Swish`, `Boost`, `Fanfare`. Callouts: Close! Whoosh! So close! Phew! Almost! Saved! Smash! New best!. How-to lives in the intro card only.

## 7. Judge 2 defects and fixes
A5/A6/A8 Snake: stage fills the sides (wall, grass lattice, scenery); same stage idea on every narrow field. A15/A9/A4 Bagel: paddle icons and digits, same size as every stat. A12 Basket and Run: dim stage plus lit field edge show the bottom tabs lie outside the field; pads sit higher, clear of the tabs. A2: strips are frame tabs, 1UP/2UP and boxed chips gone. A13: Racers speed moved to the bottom tab, Brick streak next to the heart, 9 px gaps. A11: all pads one keycap size. A3: digit shadow, lit lip. Tablet and portrait frames checked: Basket Toss best chip and Racers bottom strip are in the full bars.

## 7b. Judge 3 defects and fixes
A2/A12/A13 Bagel: Leave X no longer shares a chip with a score; scores are bottom tabs, so the top-right tab holds X alone. A12 Snack Drop: field narrowed so the pad is on the stage. A3: keycaps gained a lit face and a 3 AP skirt, pressed state shown, tabs have a lit lip. A4/A15 Racers: trophy for place (the red car read as a no-entry sign), dashed track with car and flag for progress. A10/A6 Brick, Basket: loose bricks, columns and balls removed; stage is the continued wall or plain net and floor. A11: all pads cyan. A15 portrait: the cabinet base has a coin door, so it no longer reads as a progress bar. The empty hatched band above each frame is Roblox's own system bar, now drawn as one.

## 8. Decisions for Daniel
1. Level number leaves the strip (the Flash word names it); Brick Buddies shows the shared life. Recommend yes.
2. Bagel Tennis scores are a coloured paddle plus a number, left and right, no 1P/2P text. Recommend yes.
3. Snack Drop's move control becomes a keycap with four arrows (same size as the other pads), and its field is 453x270 instead of full-bleed so the pad is not on the field. Needs the build's real field size confirmed. Recommend yes.
