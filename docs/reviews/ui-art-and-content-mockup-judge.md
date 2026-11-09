# Mockup judge: ui-art-and-content (R-0039, T6)

Mockup: `docs/ui/ui-art-and-content.html`. Rubric: `docs/product/hangout-ui-rubric.md` (H1 to H12). Rendered in the built-in browser pane (own tab, real CSS pixels) from a static server rooted at the repo, so the real sprite sheets in `art/games/*.png` load. Three independent Haiku judges (one per round), each looked at all nine frames. Judge screenshots are scaled about 0.78, so the judges' pixel estimates were checked against measured rects; measured numbers below win.

## Round 0: renderer's first look (before any judge)

The first render showed: no real sprites (letters S, B, K and CSS dots in the art plates), wrapped tile text overflowing the 84 px tile ("Four in a Row", "Arcade, 1 player"), 30 px close buttons (under 44), notes inside the windows, a placeholder "rail" box in the Style frame, "Epic cabinet, same layout" placeholder boxes in the wheel list, a flat CSS pie with no rim, 0 images, only 6 of the 10 games, no wide-screen or portrait wheel frame, no How to Play art for 4 devices. The page had no audit line. Rewritten with the same layout and numbers.

## Round 1

| Line | Lowest | Frame | Evidence |
| --- | --- | --- | --- |
| H1 | 6 | f-style | chip row cut at the panel edge (declared fade, too weak) |
| H2 | 6 | f-htp-land | two-line names sit higher than one-line names |
| H3 | 6 | wheel lists | Spin vs Odds widths (declared main action) |
| H4 | 6 | f-style | chips flatter than buttons |
| H5 | 5 | f-aura | switch cells and odds chips flat |
| H6 | 5 | f-aura | "Battles off" with its switch off reads as a double negative |
| H7 | 6 | f-shop | two equal rows |
| H8 | 4 | f-style, wheel lists | judge thought chips were 30 px (measured 44) and text 10 px (was 13) |
| H9 | 5 | f-aura | window narrow in the frame, sparse |
| H10 | 5 | f-shop, f-aura | no "Best value" state; Aura thin |
| H11 | 6 | f-snack | scroll thumb flat |
| H12 | 5 | f-aura | OFF switch confusing |

Changed after round 1: odds chips 14 px with bevel; Style chips and rail tabs with gradient and bevel; Aura window widened to 520 with a drawn icon per row (bolt, star), switches show ON and OFF words and are bigger; tile names balanced; pager dots 12 px; Shop pack rows get stronger bevel; Aura "Battles off" kept (pack copy).

## Round 2

| Line | Lowest | Frame | Evidence |
| --- | --- | --- | --- |
| H1 | 7 | f-snack | scroll thumb hugs the window edge |
| H2 | 6 | f-htp-land | "Four in a Row" wraps, name blocks at different heights |
| H3 | 8 | f-wl-land | declared size difference passes |
| H4 | 7 | f-style | rail and empty card flatter than wheel cards |
| H5 | 6 | f-shop | Shop rows, rail tiles, switch tracks flat |
| H6 | 6 | f-snack | price buttons showed only a coin and a number; Shop buttons only "R$ 50" |
| H7 | 6 | f-shop | no hero (pending decision, declared) |
| H8 | 5 | f-aura | switch about 26 px tall (30 measured), HUD pills 36 px |
| H9 | 6 | f-shop | sparse dark band |
| H10 | 7 | f-shop | two rows, no hero |
| H11 | 6 | f-shop | Shop and Aura flatter than the tiles |
| H12 | 6 | f-aura | switches and "Auto (Full)" need reading |

Changed after round 2: name block bottom-aligned so every sub line sits on one line across tiles; Snack buttons read "Buy 10" and Shop buttons "Buy R$ 50" (140 wide); Snack, Shop, rail and cabinet rows get a lighter top shine and a deeper bottom bevel; switch 68x36 with a 28 px knob; scroll thumb inset and 10 px wide; HUD pills 44 high; portrait How to Play gets the top bar.

## Round 3 (last allowed)

| Line | Lowest | Frame | Evidence |
| --- | --- | --- | --- |
| H1 | 7 | f-snack | thumb near the row edge; nothing overlaps |
| H2 | 6 | f-htp-port, f-shop, f-htp-land | windows 4 px off centre (L117 / R113 measured: real, fixed after the round); landscape window low under the bar |
| H3 | 6 | f-style | chips 78 to 123 px wide (real, fixed after the round: all 100) |
| H4 | 6 | wheel lists | window > cabinet > chip nesting |
| H5 | 6 | odds chips, Style chips, Snack and Shop rows | thin bevel |
| H6 | 5 | f-wl-land | odds chips are coloured dots plus percentages with no key; "Battles off / OFF" |
| H7 | 5 | wheel lists | three equal cabinets, no single hero |
| H8 | 4 | f-style, f-aura | body 14 px, rail labels 13 px, switch words 11 px against the rubric's 16 px |
| H9 | 7 | f-htp-land | window low under the HUD bar, 80 px above and 23 px below |
| H10 | 5 | f-style, f-shop | only the Pets empty state; no disabled or selected Shop state |
| H11 | 6 | f-snack, f-shop | row plates less chunky than the tiles |
| H12 | 5 | f-wl-land | unlabelled odds chips, OFF switch |

Changed after round 3 (not judged again, three rounds used): every window centred to the pixel (panel offsets corrected for the 2 px frame border: L equals R in all nine frames, measured); How to Play landscape window moved up to top 66; Style chips all 100 px wide (no clipped text).

## Final state

Lowest per line after round 3, before the last geometry fixes: H1 7, H2 6, H3 6, H4 6, H5 6, H6 5, H7 5, H8 4, H9 7, H10 5, H11 6, H12 5. The rubric target of 8 on every line was not reached. Still failing and why:

- H8 (4): the rubric wants 16 px text; the pack fixes tile sub lines at 11 px, body 14, tile name 15, so the pack's numbers cannot reach 16 px. Tap targets all measure 44 px or more.
- H6, H12 (5): odds chips carry no key (the pack says chips "as built"); Aura copy "Battles off" is the pack's text; "Auto (Full)" is existing copy.
- H7 (5): wheel list shows three equal cabinets; the pack has no hero rule for it. Shop has no hero by pending Question 5.
- H10 (5): only one empty state (Pets) and no disabled Shop button are drawn; the pack defines none.
- H4, H5, H11 (6): a window-cabinet-chip nesting and a lighter bevel on rows than on tiles; a design change beyond geometry fixes.

## Mockup bugs fixed (geometry and rendering)

Real sprites instead of letters and dots (all 10 games, six sheets load, 0 broken); tile text overflow (sub lines shortened to "2 players" so a two-line name fits in 84 px); close buttons 30 to 44 px and drawn (no text x); placeholder boxes replaced (rail tabs, Epic and Super Epic cabinets, empty card); wheels drawn with rim, ink ring, hub, sheen, pegs and prize discs only at 100 px and above; portrait and wide wheel frames added; window offsets symmetric; shadows no longer clipped by list viewports; designer notes moved out of the windows; an audit line computed from the render (clipped text, tap targets, overlaps, pack numbers) at the bottom of the page.

## Pack numbers that cannot hold

- Tile sub line "Cafe, 2 players" / "Arcade, 1 player" does not fit the 82 px text column at 11 px in one line; the mockup shows "2 players" and carries Cafe versus Arcade by tile colour. The builder must shorten the copy or the criterion must allow two lines.
- Tile text column: 160 - 4 border - 12 padding - 56 art - 6 gap = 82 px, so "Four in a Row", "Bagel Tennis", "Brick Buddies" and "Mountain Racers" wrap to two lines at name size 15.
- Rubric H8 (text 16 px) conflicts with the pack's 11 px minimum, tile sub line 11 px and body 14 px.
- Art plate 40 on `narrow` leaves a 28 px sprite (6 px padding): recognisable but small.


---

# Second series: rounds 4 to 8, judged on 1:1 PNG frames (supersedes the "Final state" above)

Why: the first three judges saw an 800x270 pane at 0.78 scale and misjudged sizes by eye (a 44 px chip read as 30 px). From round 4 every frame is exported at 1:1 with headless Chrome (`docs/reviews/ui-art-and-content-mockup-frames/*.png`, 14 frames: 9 surfaces by device by state, the two 1375x1032 frames at true size), each fresh Haiku Reads the PNGs one at a time, and also gets `measure-summary.txt` (every text with its px size, weight and worst-case contrast, every tap target, window margins; computed from the live page) plus `audit.txt`. The PO's rule applies: where a pack number conflicts with the rubric or Daniel's rules (16 px text, 44 px taps) the mockup follows the rule.

Re-export: `python export.py` (scratchpad script; chrome `--headless=new --window-size=W,H --screenshot=... file:///.../ui-art-and-content.html#<frame id>`; `#measure` dumps the measurements). The page's own audit (all text 16 px or more, contrast 4.5 or more, taps 44 or more, no clipped text, no undeclared overlap, windows centred to the pixel) reports no FAIL on all 14 frames.

## Scores per round (lowest per line, worst frame named by the judge)

| Line | R4 | R5 | R6 | R7 | R8 (last judged) | Worst frame in R8 |
| --- | --- | --- | --- | --- | --- | --- |
| H1 Overlap | 7 | 6 | 8 | 8 | 8 | f-style2 (declared chip fade) |
| H2 Centred and aligned | 7 | 5 | 6 | 6 | 8 | f-htp-land |
| H3 Sibling parity | 6 | 8 | 9 | 9 | 9 | f-wl-land |
| H4 One family | 6 | 7 | 7 | 8 | 8 | f-aura |
| H5 Pop | 6 | 6 | 7 | 7 | 7 | f-aura |
| H6 Labelled and clear | 6 | 6 | 6 | 7 | 7 | f-style2 (locked icon, now a drawn padlock) |
| H7 Hierarchy | 6 | 7 | 6 | 6 | 6 | f-shop (no hero; now fixed, see below) |
| H8 Sizes that work | 7 | 8 | 8 | 8 | 8 | f-shop2 (contrast 4.7 on disabled) |
| H9 Negative space | 6 | 6 | 7 | 7 | 7 | f-wl-port |
| H10 Complete | 6 | 6 | 7 | 7 | 8 | f-style |
| H11 Same game | 7 | 7 | 7 | 8 | 8 | f-aura |
| H12 Child test | 6 | 6 | 6 | 7 | 7 | f-shop |

## What changed per round (judge defects, then the mockup change)

- After R4: wheel list odds got their rarity words and a tier colour; header legend chips equal width; pressed tile no longer dims its text; portrait How to Play tiles get the player count; Style empty state gets a 120 px Spin; unavailable Shop message gets a timer icon; Aura rows state their state in words; wide How to Play window grows to 4 columns.
- After R5: landscape wheel cabinets rebuilt (name and cost on a top line, pie left, odds chips as one column of four on the right, words in every chip), disabled Spin in the can't-afford state; portrait wheel text column fixed width; row gloss; empty card solid; disabled button bevel.
- After R6: wheel list pie 80 in landscape (hero); odds chips dark with a colour bar so the Spin button is no longer the loudest thing; "Need 400" on the disabled Spin; How to Play window width equals grid width so title and tiles share a left edge; green tile gradient deeper.
- After R7: portrait wheel header text centred; Aura label "Show aura"; locked card text "Spin to win"; Shop note gap 10 px; pie glow.
- After R8 (not judged again, the cap of five rounds was used): Shop Medium pack is now the hero (sun border and glow, "Best value" tag); drawn padlock on the locked card (was a flame sprite); Pets tab uses the snake sprite (a gold ring read as an eye); portrait wheel list window narrowed to 350 (16 px gutters like How to Play); disabled Shop buttons say "Unavailable". The page audit passes on these; no judge has scored them.

## Lines still under 8 at the last judging, with the exact change needed

- H7 (6): in the last judged frames the Shop had no hero. Fixed after R8 by a "Best value" hero on the Medium pack (pack Question 5, the alternative). Landscape wheel list: the pie is 80 px against three equal cabinets; to reach 8 the pie must be 96 px or more, which needs the odds chips off the cabinet (shown behind the Odds button), a pack change the PO must decide; the mockup keeps the odds on the cabinet because the product owner asked for an odds key.
- H5 (7): Aura rows, Style chips and the empty card are bevelled but quieter than the buttons and tiles. Exact change: the builder gives every row the tile's two-tone sheen; not provable from CSS alone.
- H6 (7), H12 (7): "Odds" and "Auto (Full)" are the game's existing words; "R$" is unexplained. Exact change: rename Odds to "Chances" or add an icon, and "Auto (Full)" to "Auto"; needs a copy decision.
- H9 (7): the last How to Play page 2 holds one tile alone on its row (10 games in 3 columns) and the wide frames keep a small window in a big floor. Exact change: none possible without an eleventh game; the empty floor on big screens is how Roblox UI behaves unless the build adds a UIScale of about 1.4 (a pack change).

## Pack changes needed

| Pack row | Pack says | Mockup now does | Why |
| --- | --- | --- | --- |
| Criterion 1, tile text | name 15, sub line 11, "Cafe, 2 players" style | name 16, sub line 16, sub line "2 players" or "1 player"; names wrap to two lines inside the 82 px text column; sub lines share one line across a row | 16 px text rule; the 82 px column cannot hold "Cafe, 2 players" in 16 px |
| Criterion 1, narrow art | plate 40, sprite 28 | plate 52, sprite 40 stacked over name and sub line; tile 160x110; viewport 5 rows = 5 x 110 + 4 x 8 = 582; How to Play step 118 on narrow | sprite must be 40 px or more |
| Layout table, How to Play landscape | panel 520, 2 whole rows, dots hint | panel 518 (grid width + 22 so title and tiles share one left edge); a 44 px "More games" button under the viewport (page 2: "Back to top"), panel about 298 high | dots are not a 44 px target and gave no label |
| Layout table, How to Play wide | 3 columns, 4 whole rows, panel 520 | 4 columns, 3 whole rows (4, 4, 2, the last two centred), window 686, no More button | window presence on 1375 and 1032 screens |
| Criterion 2, wheel pie landscape | pie 68 (short), cabinet rects unchanged | pie 80; cabinet: name and cost on a top line, pie left, four odds chips right (one column, 27 high, text 16: "70% Common"), Spin 109x44 beside Odds 84x44; window 690 | wheel must stay the hero; 16 px text; no clipped chips |
| Criterion 2, wheel pie portrait and wide | pie 92, 240 | unchanged; odds are four two-line chips (percent over rarity word), 46 high; wide cabinet gets 12 px top padding | 16 px text |
| (new) wheel can't-afford state | none | cost in red, Spin greyed and labelled "Need 400" | disabled state needs a reason (H6, H10) |
| Odds chips | "chips as built" | tier-coloured dark chips with a colour bar, with the rarity word | needs a key a child can read |
| Criterion 3, Snack Bar | viewport 2 rows = 136 | unchanged 136; row text 16; button "Buy <coin> 10" 124 wide; desc line per snack; scroll thumb 10 px; can't-afford row (grey Buy, red "Need 5 more tickets") | rule and state coverage |
| Criterion 4, Aura Battles | two switches in 2 columns on 750x381 | same; each row has a drawn icon plate and a 16 px state word (Off, On); switch 68x36; label "Show aura" (was "Hide aura"; the builder inverts the stored flag); "Battle camera" 16 px label, 18 px value | "Hide aura" with an On switch is a double negative for a child |
| Criterion 5, Style chips | 44 high, one row, fade | chips 122x44 with 16 px text; when a chip past the first two is selected the row scrolls so it shows, with a left and right fade; rail has four tabs (Pets, Hats, Backs, Emotes) with 16 px labels; solid bevelled empty card, 120 px Spin; filled state with cards and a locked card (padlock) | state coverage, 16 px text |
| Criterion 6, Shop | footer under 12 words, 14 px, both Buy buttons coral | footer 16 px; buttons "Buy R$ 50" and "Buy R$ 150", 150x44; Medium pack is the hero (sun border, "Best value" tag); unavailable state: buttons grey and labelled "Unavailable", the message replaces the footer | Question 5 alternative taken so the screen has one hero; state coverage |
| Colours (all) | white text on coral and purple | coral buttons, tabs and chips use ink text (white on coral measures 2.2:1); purple buttons use the darker purple (white on it 5.0:1 or more); arcade tile green deepened | contrast 4.5:1 rule |
| Close X (all windows) | 30 in the old mockup | drawn X, 44x44 | 44 px tap rule |
| Frame bar | HUD top bar drawn in 750x381 | removed; the window is centred in the frame | the HUD hides under a modal's dim |

## Copy added or changed (the PO decides)

"More games", "Back to top", "Buy" on Snack Bar and Shop buttons, "Need 400" (disabled Spin), rarity words "Common", "Rare", "Epic", "Legend" (short for Legendary) in the odds chips, "Best value" tag, "Unavailable" button label, "Not available right now." (stand-in for the game's existing unavailable text), "Need 5 more tickets", snack descriptions ("Sweet and ringed", "Crunchy and warm", "Topped with swirl"), Aura state words "Off" and "On" and the label "Show aura" (replaces "Hide aura"), Style card names "Gold Crown", "Star Hat", "Heart Halo" and "Locked / Spin to win", How to Play sub lines "2 players" and "1 player".

## Not drawn

Aura Battles, Snack Bar and Shop on 401x778 and 1375x1032 (the same rows, stacked or centred), the How to Play wide frame at 1032x1375 (same layout), the Odds detail panel behind the Odds button, and the Emotes and Backs tab states. A fresh judge has scored none of these.
