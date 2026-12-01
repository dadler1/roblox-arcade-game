## UI brief: Snack Tray Tilt (game screen, 2-player co-op)
Card: `docs/cards/game-snack-tray-tilt.md` (spec: `docs/cards/coop-games.md` section 1; shared rules: `docs/cards/coop-shared.md`; R-0073) · Trends brief: not re-read for this brief (token care; `coop-shared` says current, review by 2026-12-31) · Mockup: `docs/ui/snack-tray-tilt.html` (deep links `#side-play1`, `#port-wait`, `#tab-result`)
Read: `docs/ui/mole-mallet.md` (sibling), `Config.ArcadeHud` (Jump, Thumb, PadKey, ChipH, LeaveKey, TextSize, AP), `docs/product/preferences/ui.md` (retro rule), PartyRoom in `docs/venue-aesthetic-map.md` (Orange, Sun, Magenta, Lime, Wall). Not read in full: `GameShell.luau`, `MoleMallet.luau` (the build copies their frame, strip and card code). Sources for the benchmark are L (memory, not searched). Not run: Studio, a browser render.

**Player goal & moment** - Two friends sit at the two ends of one table. In the first second they see a silver tray, three snacks and three snack-shaped holes. Each sees two big pads in their own colour. One action: hold a pad to tilt the tray so each snack rolls into its hole. Neither player can finish alone.

**Role (the core idea of this screen)** - Role is told five ways, none of them only by colour:
1. Pad colour: Sides player = orange, Ends player = magenta.
2. Pad shape: Sides pads point left and right, Ends pads point up and down.
3. The tray itself: the two edges you tilt are bright and carry a cream notch in the middle; your pal's edges are dim until the pal pushes, then they light.
4. The role plaque (top of the left column): a mini tray with only your edges coloured, and one word, SIDES or ENDS.
5. The PAL plaque (mirror, right column): the other edges. In practice it reads BOT and is greyed.
Both players read the same tray from their own seat (the client turns the view 180 degrees for seat 2: `Sim` coordinates are mirrored, the screen is not rotated by a transform). The arrows on a pad point the way the snacks slide on that player's own screen.

**Trend & benchmark** (all L, from memory, not searched)
- Asymmetric co-op roles that each show only their own controls (two-chef and two-pilot party games) (L). We do the same and also show the role in the world: the lit edges of the tray.
- Tilt-maze games use a tilting playfield with a shaded low side (L). We use a stepped dither band on the low side, so the tilt reads in pixel art without rotation.
- Partner feedback by live cue (L). The PAL plaque and the pal's edges light the moment the pal pushes, so players read each other with no chat.
Ours is better because the whole screen is one pixel grid, the role is in the tray and not only in a label, and a lonely player gets a practice mode with a soft line, not a dead lobby.
Reference patterns used (names from the preferences page, `docs/ui/references/README.md` not re-read): the Thin Ice arcade frame (cabinet visible, thin strip on top), the keycap pad that names itself (`PadKey`), the intro card with three pictures, the stepped pop and press-down keycap.

**Style (retro rule 2026-11-13)** - One pixel grid, one scale per device. AP = art pixel: 3 phone landscape, 4 phone portrait, 6 tablet. No gradients, soft shadows, round shapes or smooth curves. Palette (PartyRoom plus kit): Ink backdrop, Carpet panels, Purple trim, Void outline, Cream text, Orange (Sides), Magenta (Ends), Sun (tickets), Lime (progress), Coral (the one primary button), Wall and Grey for dim. Text is the Arcade font at `ArcadeHud.TextSize` 24 (the mock uses a 5x7 pixel font, 6 AP per letter, equal to `WordW` 18 px at AP 3).

**Sibling table** (surface: arcade game HUD; phone landscape, AP 3)
| Element | Size WxH px | Label and baseline | Icon | Outline | Source |
|---|---|---|---|---|---|
| Leave key tab (existing) | 48 x 39 tab (cap 42) | none | key X | 1 AP Void | `ArcadeHud.LeaveKey`, `LeaveTab` |
| Ticket chip (strip) | 114 x 33 | none; number baseline = 3 AP above the chip bottom | ticket 14x9 AP | 1 AP Void, 1 AP Purple top rim | `ArcadeHud.ChipH` 33 |
| Tray progress bar (strip) | 222 x 21, 3 segments | none | none | 1 AP Void | Mole Mallet time bar style |
| Lives plate (strip) | 114 x 33 (same as chip) | none | 3 snack icons 8x8 AP | same | new |
| Role plaque, PAL plaque | 111 x 60 | one word, last line of the box, 5x7 caps | mini tray 12x9 AP | same | `Band.Plate` family, Mole BOOPS 114x60 |
| Pad A, Pad B | 111 x 84 | one word under the arrow (baseline 2 AP above the face bottom) | arrow 9x9 AP | 1 AP Void, 2 AP lip | `ArcadeHud.PadKey` 111x84 |
| Jump (system, hidden while seated) | 70 at right 25, bottom 20 | JUMP | - | - | `ArcadeHud.Jump` |
| Thumbstick (system, hidden while seated) | 74 at left 29, bottom 19 | - | - | - | `ArcadeHud.Thumb` |
Differences: the lives plate equals the ticket chip (same 114x33, mirrored about the screen centre) so the strip is symmetrical. The plaques are 111 wide, not Mole's 114, so they match the pad above or below them exactly. The progress bar replaces Mole's time bar: it fills with snacks delivered, never with time (no countdown pressure).

**Numbers that must hold** (put them in a pure `Shared/TrayTiltLayout` so a Lune spec asserts them on 3 devices)
1. Pads at least 72 px on the shorter side on every device: 111x84 (phone landscape, AP 3), 180x104 (portrait, AP 4), 228x168 (tablet, AP 6); gap between the two pads at least 8 px; hit area is the whole keycap.
2. Tray: 80 AP square, grid 8x8 cells of 9 AP (tablet 88 AP, cells 10), centre within 1 AP of the centre of the space under the 39 px strip: x 375, y 180 on 750x381 (tray 255 to 495, 60 to 300).
3. No control inside `ArcadeLayout.jumpKeepOut` (x 646 to 734, y 224 to 312 on 750x381) or `keepOut` (thumbstick x 20 to 112, y 221 to 305); right column ends x 630 (gap 16), left column starts x 120 (gap 8). Portrait: pads end y 608, jump keep-out starts y 621; lives plate x 120 to 280 sits between the two keep-outs.
4. Columns mirror about the screen centre: left column x 120 to 231, right 519 to 630; each 24 px (8 AP) from the tray; role plaque to pad 12 px; plaque 60 px and pad 84 px; group centred on the same y as the tray centre within 3 px.
5. Strip: ticket chip and lives plate both 114x33 and mirrored about x 375; progress bar 222x21 centred at x 375; heights of the 3 are inside 39 px with at least 3 px above and below.
6. Words visible in play: 4 (SIDES or ENDS, PAL or BOT, and the two pad words). One text size, 24 at AP 3 scaled with AP. Result card 7 words.
7. The role edges: the two own tray edges are always brighter than the two pal edges, and carry the cream notch; the pad colour equals the lit-edge colour (orange for horizontal, magenta for vertical).
8. Pad press: face drops 2 AP (`PressDrop` 6 px) within one frame of touch; the pal edge lights within one snapshot of a pal input.

**Layout** (by construction: a pure layout module; strip, two `UIListLayout` columns, a centred tray; nothing free-floating except the parts of one art object)
- Phone landscape 750x381 (323 usable, AP 3): strip 0 to 39 (Leave tab; ticket chip x 63 to 177; progress bar x 264 to 486; lives plate x 573 to 687). Tray 240 px at (255, 60). Left column x 120 to 231: role plaque y 105 to 165, pad A y 177 to 261. Right column x 519 to 630: PAL plaque, pad B. Left bottom (thumbstick) and right bottom (jump) stay empty. Pads sit at the thumbs' natural spot beside the tray.
- Phone portrait 401x778 (720 usable, AP 4): strip 52 (Leave tab, progress bar centred). One row y 64 to 144: role plaque, ticket chip, PAL plaque (3 x 120, gap 12). Tray 320 at (40, 160). Pads side by side y 504 to 608, 180 x 104 each, gap 16. Lives plate 160 x 56 at (120, 632), between the stick and jump keep-outs.
- Tablet 1375x1032 (974 usable, AP 6): the landscape layout at AP 6. Tray 528 at (420, 258); columns 228 wide, 48 px from the tray; pads 228x168.
- Primary action: the two pads (the only controls). Cards: START coral (primary), PRACTICE and LEAVE quiet.

**Layout map** (regions · anchor · size · parent · min gap · built how)
| Region | Anchor | Size (side AP) | Parent | Gap | Built |
|---|---|---|---|---|---|
| Bezel and dot backdrop | full | screen | stage | - | frames, dot pattern |
| Strip | top | full x 13 | stage | - | one frame, children by `TrayTiltLayout` |
| Tray | centre of the space under the strip | 80x80 | stage | 8 AP to columns | `UIAspectRatioConstraint`; 64 cell frames in `UIGridLayout` |
| Left column (role plaque + pad A) | left of tray | 37 x 52 | stage | 4 AP between | `UIListLayout` vertical, padding 4 AP |
| Right column (PAL plaque + pad B) | right of tray | 37 x 52 | stage | 4 AP | same, mirrored |
| Card (waiting, practice, intro, result) | centre over tray | 120 wide, height by content | stage | 4 AP between items | `UIListLayout`, `AutomaticSize` Y |
| Idle nudge bubble | above own pad | 30x11 | column | 4 AP | child of the column, hidden by default |
Intended overlaps: (1) the card covers the tray and dims it with a dither: `IntendedOverlap = "card over field"`; (2) the sparkle on a filled hole and the "+1" pop: `IntendedOverlap = "score pop"`; (3) key hint letters A/D or W/S on a pad corner, keyboard only: `IntendedOverlap = "key hint"`. Otherwise none.
No-overlap check: landscape tray right edge 495 vs right column 519 (24); right column 630 vs jump keep-out 646 (16); left column 120 vs thumb keep-out 112 (8); role plaque bottom 165 vs pad 177 (12); chip right 177 vs bar 264 (87); bar right 486 vs lives 573 (87); lives bottom 36 vs strip 39. Portrait: plaque row bottom 144 vs tray 160 (16); tray bottom 480 vs pads 504 (24); pads bottom 608 vs jump keep-out 621 (13); lives x 120 vs stick 112 (8), right 280 vs jump 297 (17). Tablet: AP 6 of the landscape numbers (tray to column 48, pad to jump keep-out 6 x 3 clear).

**Spacing and centring** - Gaps: 3 AP and 4 AP steps (9, 12 px at AP 3 = the 4, 8, 12 scale at pixel level: 24 px tray to column, 12 px plaque to pad, 8 px minimum). Tray and space under the strip share centre (x, y). Columns are mirrored about the centre. The strip is symmetrical (chip, bar, lives). Nothing is empty by mistake: the outer 120 px at each side are bezel and dots (calm sides), the bottom corners are the thumb zones. Cut: no name or portrait box, no legend, no timer.

**States** (on all 3 devices in the mock; use the switcher)
- Play: 3 snacks on the tray, 3 holes, progress 0 to 3, 3 lives, tickets count.
- Waiting for pal (seated alone, before start): card "Waiting for a pal", a filled orange seat and a dashed magenta seat that blinks (steps, 0.8 s; steady in reduced motion), PRACTICE button. The HUD behind is dimmed; the PAL plaque is dim. Leave key is the exit. When the pal sits, the card swaps to the intro within 0.3 s.
- Practice line (after PRACTICE): the soft line from `coop-shared` C7, one START button. Wording is exact; it frames half tickets as a friendly rule, no loss framing.
- Practice play: same screen; PAL plaque shows BOT (greyed). The server steers the other axis with a gentle helper (open question 1). The ticket chip shows the same number.
- Intro (both seated): three picture cells (SIDES with the player's own edges, PAL with the other edges, FIT: snack next to the hole) and START. After a press the button becomes a quiet WAITING button until the pal presses; 3-2-1 is a big pixel digit over the tray (at most 64 px).
- Idle nudge: after 6 s with no input in a round the player's pads blink in steps (1.25 Hz) and a small bubble "Tilt too!" appears over their pad (6 s of idle is also what the server counts for the idle-partner gate in `coop-shared` C2, so the screen warns first). Steady lit pads in reduced motion.
- Snack falls: the lives plate turns that snack into grey crumbs. No red, no buzzer. After the third crumb the round ends with the result card (not an error).
- Result: "Nice teamwork!", big ticket icon and "+3", "Next tray: +1", AGAIN (coral) and LEAVE (quiet). Practice result shows the same card with half the number.
- Error or disconnect: use the shell's banner. Empty and disabled: none (no pause, no shop). Large numbers: the chip shows at most 3 characters (`MaxDigits`); more shows 99+.

**Dismissal** - Mid-match: the Leave key top-left is the exit (arcade shell exception; Daniel's rule: X key and Leave button, never Space or Esc). Waiting, practice and result cards: the Leave key stays live; the result card has a labelled LEAVE button.

**Feedback map** (Sfx names are proposals; the builder maps them in `Sfx.luau`, Pro Sound Effects or Daily Sounds only)
| Trigger | Visual | Sound | Motion and timing | Reduced motion |
|---|---|---|---|---|
| Press a pad | face drops 2 AP, own edges light | `BrickPop` | 0.08 s or less | no drop, edges still light |
| Pal presses | pal edges light, PAL plaque picture bright | none (quiet on purpose) | on the next snapshot | same |
| Snack rolls | stepped movement, dither band on the low side | soft roll tick every 4 cells (new `TrayRoll`) | follows the sim | same |
| Snack fits a hole | snack sinks in, 4 cream sparkles, one progress segment fills lime | `ComboUp` | 0.35 s | no sparkles, segment fills |
| Tray cleared | all holes glow, ticket chip steps +1, "+1" pops up | `TicketCount` | 0.6 s in 6 steps | no rise, number changes |
| Snack falls | snack turns to crumbs on the lives plate | `CatPurr`-style soft thud (new `TrayDrop`) | 0.3 s | static |
| Idle 6 s | own pads blink, bubble "Tilt too!" | none | 1.25 Hz steps | steady lit |
| Result | ticket icon pops, number counts up | existing result sound | 0.4 s count-up | no count-up |
No flashing above 3 Hz anywhere.

**Reward moment** - Anticipation: the three progress segments (one per snack) and the three holes closing. Payoff: the tray-cleared glow and "+1" on the chip (1 ticket per tray, from the 60 versus cap; `StationService` pays, the screen only shows). Next goal on the result: "Next tray: +1". Practice halves the number with no loss line. No countdown on anything paid; lives are shown as snacks left, not as a penalty.

**Copy** (exact; the mock shows capitals because its font has only capitals)
- Play: SIDES or ENDS, PAL or BOT, LEFT, RIGHT, UP, DOWN. Numbers: tickets, 3 segments.
- Waiting: "Waiting for a pal", PRACTICE.
- Practice: "Practice: half tickets. Bring a friend for full tickets." (exact C7 text), START.
- Intro: SIDES or ENDS, PAL, FIT, START (then WAITING).
- Idle bubble: "Tilt too!"
- Result: "Nice teamwork!", "+3", "Next tray: +1", AGAIN, LEAVE.

**Text budget**
| Surface | Words | Limit | Replaced by |
|---|---|---|---|
| Play (any device) | 4 | HUD pad words only | role colours, tray edges, mini trays, snack pictures |
| Waiting card | 5 | 20 | two seats |
| Practice card | 9 | 20; sentence 8 words (C7 text is two short sentences of 3 and 5 words) | half-ticket picture is optional (cut) |
| Intro card | 4 | 20 | three pictures |
| Result card | 7 | 20 | ticket icon, big number |
One text size per surface (24 at AP 3). Nothing under 16 px.

**Immersion** - Hero: the silver serving tray seen from above with three pixel snacks (donut, cookie, gummy star) and their cut-outs. The role lives in the world: the lit edges. The cabinet bezel and dot backdrop keep the sides calm (PartyRoom orange and magenta trim). Moves: only snacks, lit edges, the seat blink and the nudge. Cover-the-words test: passes (tray, snacks, holes, coloured edges, arrows, ticket, snack lives).

**Checks**
- Accessibility: text at least 24 px at AP 3 and never under 16; cream on Carpet above 7:1; colour is never the only signal (pad arrow shape, edge notch, role word). Pads are above 72 px. No chat needed for any cue.
- Ethics: pass. No loss framing (crumbs, not red; the practice line is friendly), no timer on paid items, nothing paid in the screen, an idle player is warned by the nudge before the server gate applies.
- Rubric: U1 pass (tray, snacks, holes), U2 pass (the pads, one primary START), U3 pass (every pad has a word), U4 pass (84 px tall, 24 px apart), U5 pass (keep-outs held), U6 pass (press 0.08 s), U7 pass (states above), U8 pass (Leave key and LEAVE button), U9 pass, U10 pass, U11 pass (practice halves tickets, said before the start), U12 n/a. S1 tokens (a `COLORS` table mapped to VenuePalette), S2 kit parts of `GameShell`, S3 matched to `MoleMallet.luau` and `SnackDrop.luau` frames, S4 pass, S5 pass, S6 pass, S7 pass, S8 see score. Principles: P01 real state in each mock frame, P06 full frame, P11 no large empty band, P12 glyphs centred in their shapes.
- Design review lens: token plan (Ink and Carpet with Orange versus Magenta as the one role contrast; 5x7 pixel type; tray centred, mirrored columns; spend boldness on the lit tray edges). Critique after the mock: the lives crumb art is small (8 AP), and the 5x7 font has capitals only. Both are noted, not blockers.

**Quality score** - 1 Clarity 4 · 2 Feedback 4 · 3 Reward 4 · 4 Visual 4 · 5 Motivation 4 · 6 Mobile 4 · 7 Polish 4 · 8 Immersion 4 · 9 Text load 5 · 10 Fun 4. Nothing under 4. Caveat: nobody opened the mock in a browser in this run, so the first look at the render is the main session's job.

**New tokens/components** - `Shared/TrayTiltLayout` (pure numbers above), `Config.ArcadeHud.Tuning.TrayTilt` (tray 80 AP, cell 9, column 37 AP), pixel sprite maps `donut`, `cookie`, `gummy` (8x8) and mini tray 12x9 in the screen's `COLORS` table, `Sfx` keys `TrayRoll`, `TrayDrop`. Role colours Orange and Magenta come from the PartyRoom palette.

**Acceptance criteria**
- [ ] Pads are at least 72 px on the shorter side and 8 px or more apart on 750x381, 401x778 and 1375x1032.
- [ ] No control lies inside the jump or thumbstick keep-out on any device (Lune spec on `TrayTiltLayout`).
- [ ] Tray centre equals the centre of the space under the strip (within 1 AP); columns mirrored.
- [ ] Each player sees only their own two pads; the role word, pad colour and lit edges agree; seat 2 sees the tray from their own end.
- [ ] A pad press answers in 0.1 s or less (visual and `BrickPop`).
- [ ] Waiting, practice, intro and result cards exist on all three devices and carry the exact copy.
- [ ] Words visible in play: 4. One text size. Reduced motion version of every animation.
- [ ] Mockup renders `docs/ui/snack-tray-tilt-mockup-<device>.png` for the reviewer's compare.

**Open questions** (to the PO or `game-designer`, not Daniel)
1. In practice, who tilts the pal's axis? This brief assumes a gentle server helper and the BOT plaque. If the solo player controls both axes, show four pads (side by side, still at least 72 px) and drop the PAL plaque.
2. Does the Ends player's UP mean "tilt toward the far edge" in their own view? This brief says the arrow shows the way the snacks slide on that player's own screen.
3. The card pack says 3 lives for the shared count; confirm that 3 snacks per tray also holds (the progress bar has 3 segments).

**Mockup** - `docs/ui/snack-tray-tilt.html`
