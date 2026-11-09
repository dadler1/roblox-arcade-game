# Mockup judge: ui-window-family (R-0037)

Mockup `docs/ui/ui-window-family.html`, rubric `docs/product/hangout-ui-rubric.md` (H1 to H12). Rendered in the built-in browser pane (pane is 800x270, so frames were looked at whole by zooming the page out to fit, and in detail at 100 percent in scrolled slices). Judge: a fresh Haiku subagent per round, 28 default frames plus the alternate states seen whole. Three rounds were run (the maximum); no round reached 8 on every line. Haiku scores did not track the fixes (some defects it reported were reading errors from the zoomed-out whole-frame view, see "Judge reliability").

## Before round 1: renderer pass (my own render and measurements)
Console: no errors. The designer's own check line failed on Wheels 750x381 (card and Wheels button outside the window) and Snack Bar 750x381 (rows clipped, no scroll cue). Fixes to the mockup only: Wheels side column overflow (buttons now share the column width), phone Snack Buy buttons wrapped onto two lines, phone Quests goal text was cut with an ellipsis (now wraps to two lines), phone Snack intro line pushed a row out of the window, windows now have drop shadow and neon glow, Fredoka font loaded (stand-in for FredokaOne), ticket icon redrawn thinner, drawn `tick`, `crab` icons added, toggles show ON/OFF, disabled Buy shown, scrollbar and fade on the Snack list, wheel disc got hub, pointer and palette colours, How to Play got a trophy hero and icon rows, tall windows centre their content. The on-page check now also reports cut-off text, wrapped button text, button content off centre, text under 16 px and anything inside the 12 px content padding; it runs clean on all 28 frames and the 8 alternate states (state chips added: All done, Claimed, Battles on, Win Done only).

## Round 1
| Line | Lowest | Frame | Evidence |
| --- | --- | --- | --- |
| H1 | 6 | Snack Bar 750x381 | list cuts the 4th row, OFF text tight in toggle |
| H2 | 5 | Gift 401x778 | day 7 double width |
| H3 | 4 | Gift 401x778 / Wheels 750x381 | day 7 wider; Done 118 vs Wheels 165 |
| H4 | 3 | Results | no title tab or X, green card |
| H5 | 4 | How to Play, Gift claimed | flat rows, muddy disabled button |
| H6 | 3 | Wheels | no Spin button (it is the reveal screen) |
| H7 | 5 | How to Play, Aura | no hero |
| H8 | 4 | Results, Gift | judged small text (measured at zoom, not real) |
| H9 | 4 | Quests tablets, Snack phone | empty lower third |
| H10 | 3 | Aura | "empty dark box" |
| H11 | 4 | Results | green off palette |
| H12 | 5 | Wheels, Aura | |

Changed after round 1: Done and Wheels equal width; wheel pointer and brighter palette segments; Results gets the same tilted title tab (game name) in lime, caption removed; Quests goes stacked with 88 px rows on tall windows; Snack rows 52 px (short) or 72 px (tall) with a peeking 4th row; How to Play hero trophy plus icon rows; disabled button face changed; progress bars glossy; toggle widened.

## Round 2 (Haiku run on tab-4 because the tab cap was full; the first attempt was blocked)
Lowest per line: H1 5, H2 5, H3 4, H4 6, H5 5, H6 5, H7 5, H8 4, H9 4, H10 4, H11 6, H12 6. Defects named: day-7 tile double width (pack decision), Snack 4th row cut, blank band above Aura toggles on tall frames, Results card small in a tall stage (pack size 500x250), Results green frame (pack decision 3), Go buttons icon-only (pack: 44 px, 22 px play icon), small muted text, flat rows.

Changed after round 2: muted text lightened (#c2b8e2); cards and tiles get a bevel plus bottom lip; goal-day circles 26 px; day 7 gets a gold bonus look; Snack list gets a bottom fade; How to Play stacked layout centred; Aura gets a shield hero plus one line of copy on tall frames.

## Round 3
| Line | Lowest | Frame | Evidence |
| --- | --- | --- | --- |
| H1 Overlap | 5 | Snack Bar 750x381 | 4th row cut at list edge (scroll cue by design) |
| H2 Centred and aligned | 4 | Gift 401x778 | day 7 spans two columns (pack-declared) |
| H3 Sibling parity | 5 | Wheels 750x381 | judge misread widths; Done and Wheels are both 140 px in the DOM |
| H4 One family | 5 | Results 750x381 | lime frame; five tab colours (pack-declared) |
| H5 Pop | 5 | How to Play, Snack 401 | judge: rows still flat |
| H6 Labelled and clear | 5 | Quests 750x381, Aura | Go icon-only (pack) |
| H7 Hierarchy | 6 | Aura Battles 750x381 | |
| H8 Sizes that work | 3 | How to Play, Snack, Quests | judge measured at zoom, DOM check says all text at least 16 px, taps at least 44 |
| H9 Negative space | 5 | Results 1032x1375, Snack 401x778 | Results card is 500x250 by pack |
| H10 Complete | 5 | Snack Bar | cut row, blank band under list on phone |
| H11 Same game | 6 | Results | green frame |
| H12 Child test | 5 | Quests, How to Play | |

Rounds stop at 3. No line reached 8.

## Judge reliability
The pane is 800x270, so "whole frame" views are zoomed out to 40 to 85 percent; the Haiku judge converted screenshot pixels to Roblox pixels and repeatedly reported 8 to 12 px text, an 88 px Done button and 24 px tall Back button, none of which match the DOM (all text at least 16 px, all taps at least 44 px, Done and Wheels both 140 px wide). It also claimed an "empty dark box" in Aura Battles that is the centred layout, and "no Spin button" on Wheels, which is the post-spin reveal window (Done and Wheels only, per pack). Scores H8 and H3 should be discounted. A judge with a taller pane or real screenshots at 100 percent per frame would score more reliably.

## What still cannot hold or needs a decision (pack numbers, not changed)
- Gift phone: day 7 spans two columns (pack); made visibly special with a gold bonus tile.
- Results card is 500x250 on every device (pack), so it floats small on tablets and the 401x778 frame; its lime frame stays (decision 3). I added a lime title tab with the game name so it joins the window family; the PO should confirm that against decision 3.
- Quests Go button is 44x44 and icon-only (pack, A8): judges flag it as unlabelled. A labelled "Go" button about 76 px wide would fit and score better.
- Snack Bar on 750x381 shows three rows plus a faded peek of the fourth (list scrolls); tablet Quests, Wheels and Snack windows have empty stage around them (T5 / R-0038 scales them up).
- Pack states `Aura Battles` toggle rows with a scrollbar; none is needed at the pack sizes (no overflow).
- Added copy not in the pack (the PO should approve or drop): Aura hero line "Duel other players. Switch battles off any time." (tall frames only), How to Play tips ("Tap to jump over the blocks", "Most points before time is up", "Tickets: 3 to 12 for a win"), Snack disabled hint "Need 6 tickets", Gift claimed note.
