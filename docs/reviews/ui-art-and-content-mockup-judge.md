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
