# Mockup judge: ui-window-family (R-0037)

Mockup `docs/ui/ui-window-family.html`, rubric `docs/product/hangout-ui-rubric.md` (H1 to H12). Only the mockup and this log were edited.

## Method (changed on the PO's instruction)
- The built-in browser pane is only 800x270, so the first three judge rounds (Haiku on zoomed-out screenshots) misread sizes and are void; they are not repeated here (they scored 3 to 6 and cited sizes the page refutes).
- Every frame is now exported 1:1 with headless Chrome: `docs/reviews/ui-window-family-mockup-frames/` holds 44 PNGs (7 surfaces x 4 devices, plus the states All-done, Claimed, Battles-on, Win-Done-only) and one `.measure.json` per PNG (window rect, every button rect and font px, every text rect and font px, every tap target, the page's own check line; tablet frames are UI scale 1.6 to 2.0 and the json already includes it). Reproduce: open `docs/ui/ui-window-family.html#Quests|750x381|0|shot` (surface, device, state 0/1, `shot`) in headless Chrome at the device size.
- Five fresh Haiku judges (rounds 1 to 5 below) each Read all 44 PNGs at full resolution plus the json and had to quote pixel or json evidence. Brief: scratchpad `judge-brief2.md` (rubric lines, declared design items, output format).
- The page's own check (overlap, taps under 44, text cut off, wrapped button text, button icon-plus-words centre within 1 px, text under 16 px, anything inside the 12 px content padding) is clean on all 44 frames in the final export; every frame has min text 16 px (18 or more on scaled tablets) and min tap 44 px (json).

## Rounds (lowest score per line over all 44 frames)
| Round | H1 | H2 | H3 | H4 | H5 | H6 | H7 | H8 | H9 | H10 | H11 | H12 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 7 | 4 | 6 | 6 | 7 |
| 2 | 9 | 8 | 9 | 7 | 6 | 6 | 6 | 8 | 6 | 6 | 8 | 6 |
| 3 | 8 | 7 | 8 | 7 | 6 | 7 | 7 | 8 | 5 | 6 | 7 | 6 |
| 4 | 6 | 7 | 9 | 8 | 7 | 6 | 6 | 8 | 5 | 6 | 8 | 6 |
| 5 (final) | 6 | 7 | 9 | 8 | 7 | 6 | 7 | 8 | 7 | 8 | 8 | 6 |

Round 5 table (final export):
| Line | Lowest | Frame | Pixel evidence |
| --- | --- | --- | --- |
| H1 | 6 | all 401x778 frames | windows at x 8 to 393 of 401: 8 px side margin (pack number "8 px or more"); no overlap found anywhere |
| H2 | 7 | Quests 750x401 Go, Aura 401 Auto (Full) | judge reads icon+word group about 2.5 to 3 px right of centre by eye; the page check (group centre within 1 px) passes on all 44 frames |
| H3 | 9 | none | every sibling set equal in the json (Go x3 100x44, Done/Wheels 156x52, Again/Leave 170x52, toggles 76x44) |
| H4 | 8 | Gift 750 | per-window colours declared; Gift tiles flatter than rows |
| H5 | 7 | Gift 750 day tiles | tiles x 70 to 238, y 147 to 247 have a 4 px bottom lip and top highlight but less bevel than buttons |
| H6 | 6 | Aura 750 and 401 | "Auto (Full)" json [268,303,332,48] and bare "Battle camera" heading do not tell a child what they do |
| H7 | 7 | Quests 401 | Swap a goal bar is the widest control; yellow 30 competes with the gold plate |
| H8 | 8 | Snack 401 disabled Buy | taps all 44 px or more, text all 16 px or more (json); contrast of the lilac lines and the disabled label is not measurable from the PNG |
| H9 | 7 | Gift 401x778 | 50 px band between the plate and the day cards |
| H10 | 8 | Quests 750 | every state drawn |
| H11 | 8 | Results 750 | same gloss and palette |
| H12 | 6 | Aura | same as H6 |

## Mockup bugs fixed (all in `docs/ui/ui-window-family.html`)
Wheels column overflow, phone Snack Buy text wrap and intro overflow, phone Quests title cut off, wheel disc touching the window bottom, Done label touching its button edge, Results caption lines, Quests title wrapping, Snack rows cut with no scroll cue (scrollbar and fade added), toggles without ON/OFF, disabled look muddy, flat cards and tiles (bevel, lip, highlight), tablet windows tiny (UI scale), top-bar overlap and uneven margins on 750x381 (windows now 16 px clear of the top bar and bottom), Results too small, empty dead bands (content centred, taller phone-portrait Gift and Results), a venue-floor backdrop with a dimming scrim and the HUD ticket pill so a modal is not floating in nothing.

## Unresolved lines and why (needs the PO or Daniel)
- H6 and H12 (6, Aura Battles): the words are the existing menu copy ("Battle camera", "Auto (Full)"). Drawn camera icon, a shield hero and two sub-lines were added; a child still needs words that say what the camera mode does. Exact change needed: rename to a child sentence (for example "Camera: auto" with a one-line hint) which is new copy for Daniel to approve; not done without that.
- H1 (6, 401x778): only the pack's 8 px window margin on the phone-portrait width (385 of 401). Widening the margin to 16 px (window 369 wide) squeezes the Snack and Quests rows and needs another judged round; left at the pack number. The judge's score is for the margin, not an overlap (json: no overlap, nothing outside the window).
- H2 (7): proved by the page check (button content centre within 1 px on 44 of 44 frames); the judge measured by eye.
- H5 (7, Gift tiles) and H9 (7, Gift portrait band): small remaining polish (stronger tile bevel, tighten the gap above the tiles); not done after round 5.

## Pack changes needed (mockup follows the rule, not the pack)
| Pack row | Pack says | Mockup now does | Why |
| --- | --- | --- | --- |
| Numbers that must hold: text | titles 26, buttons 20 to 26, text 16+ | one button size 22; row labels 18; headings 20; small text 16; tablets scaled so effective sizes are larger | rubric H7 one size per element type, H8 16 px |
| Quests Go button (A8, drawn icons) | 44x44 icon-only, 22 px play icon | 100x44 labelled "Go" with a 20 px play icon; the done state is a green tick plus "Done", same size | rubric H6 (every button labelled) |
| Quests reward chip | separate chip left of Go, 46 px | chip sits in the progress row after the count (ticket 20 px + number) so titles fit on one line | titles were wrapping on 750x381 |
| Quests goal-days card | bordered card, circles | un-boxed block with a divider, numbered circles 1 2 3, bigger reward number, drawn swap icon on "Swap a goal" | H4 (no nested rectangles), H6 |
| Results card | 500x250 on every device, own lime frame, no title or X | 500x264 (landscape), 500x320 (phone portrait), UI scale 2.0 on tablets; lime title tab with the game name and the red X (X acts like Leave); buttons 170x52 | rubric H4 one family, H9 tablets; decision 3 asks the PO to confirm the tab and X |
| Per-device window sizes (tablets) | existing maxima, scale-up is T5/R-0038 | UI scale up to 1.6 so a window fills the screen (R-0038 will scale the real UI the same way) | H9 negative space |
| Window height rule | min(maxH, usable - 16) | min(maxH, usable - 32): 291 px on 750x381, 16 px under the top bar and above the bottom edge | H1, H9 even margins |
| Gift layout | one row of seven with day 7 wider, phone Gift window 385x380 | seven equal tiles; day 7 gold fill only; phone-portrait window 385x480 with 110 px tiles; tile bevel; Claimed state | H3 sibling parity, H9 |
| Wheels buttons | Done and Wheels different widths | equal widths (148 to 156 landscape, 150 portrait); pointer and hub drawn on the disc, crab drawn on the prize card, disc diameter 193 landscape | H3, H5, H6 |
| Aura Battles layout | stacked toggles | landscape: shield hero left, rows right (two 56 px rows, camera heading and button); portrait: hero above; toggles show ON or OFF words; camera icon on the heading and button; row sub-lines | H6, H7, H10 |
| How to Play | text block, Back bottom-left | trophy hero, three icon tip rows, Back under the hero (landscape) or centred (portrait) | H7 hero, H10 |
| Snack Bar | emoji-free art in square tiles, 60 px rows | round tiles, 52 px (landscape, scrolls with fade), 84 to 90 px (tall) rows, row names 18 px, Buy 132x44 (116x44 phone), disabled Buy with reason | H4, H7, H10 |
| Backdrop (mockup only) | none | venue floor and cabinets under a dim scrim, HUD ticket pill in the 58 px top bar | modal context; not a build item |

## Copy added to the mockup (the pack has none of it; approve or drop)
"Go" and "Done" on the Quests button (H6); ON / OFF inside the toggles and the Aura label "Battles" (was "Battles off") (H6); Aura sub-lines "Duel other players" and "Hide the glow on you" (H12); Snack disabled hint "Need 6 tickets" (H10); "Claimed" on the Gift button (state); Results win state "You win!", "You ate 12 fruit.", "38/50" (state); How to Play tips are the pack's two original sentences split into three rows ("Tap to jump over the blocks", "Get the most points before time runs out", "Tickets 3 to 12 for a win"); numbers 1 2 3 inside the goal-day circles. Removed again (as asked): the Aura hero line about duels, "Come back tomorrow" on Gift.
