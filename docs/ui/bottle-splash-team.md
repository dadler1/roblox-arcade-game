## UI brief: Bottle Splash Team (game screen)
Card: `docs/cards/coop-games.md` section 2, shared rules `docs/cards/coop-shared.md` (R-0073, T7) · Trends brief: not read (token care); treat as current · Mockup: `docs/ui/bottle-splash-team.html`
Read: spec section 2, coop-shared C2/C3/C7, `docs/ui/mole-mallet.md` (frame, AP rule), `Config.ArcadeHud` (Jump, Thumb, TextSize, Band), `ArcadeLayout.jumpButton/jumpKeepOut`, `docs/product/preferences/ui.md` (retro rule), `ZoneAesthetics.sportsCourt`. Not read: `MoleMallet.luau`, `GameShell.luau` in full. The builder must confirm the strip, Leave tab and card shell against them.
Reference patterns (`docs/ui/references/README.md`): the Snack Drop pixel frame and `thin-ice-arcade-ui.jpg` (cabinet bezel, thin top strip, one text size). Rule ids: P01 real state in each frame, P06 full frame, P11 no big empty band, P12 sprites centred in their cell.
Style: one pixel grid. AP = art pixel (3 phone sideways, 4 phone upright, 6 tablet). No gradients, no round shapes. Sports Court look: Wall floor with Trim court lines, Orange bezel line (zone accent), Pearl, Cyan only as water. Player 1 = UI Blue, player 2 = Orange. The gold bottle uses Sun (Gold is for tickets only).

**Player goal & moment** — Two players, each at a squirter, tap bottles on two belts. Your bottles carry your colour. Gold bottles need both players within 0.5 s. In the first second the picture reads: tap my colour, tap gold together. One action: tap a bottle.

**Trend & benchmark** (all L, from memory, not searched)
- Co-op mobile games show a partner's state as a mirrored avatar slot that lights on their action (L). We do the same with the PAL plaque and squirter: it lights when your pal taps.
- Two-key combo moments use a charging ring and a shared flash (L). Ours: a half-lit gold bottle and 5 timer ticks, then a burst in both colours.
- Wave progress as filling pips (goal gradient). Ours: 4 drop pips, one per ticket.
Ours is better because each player sees their own colour and role in three places (plaque lip, squirter outline, bottle stamp) so colour is never the only signal, and the double reads with no words.

**Sibling table** (neighbours on this surface; AP 3 sideways)
| Element | Size WxH | Label | Icon | Outline | Source |
|---|---|---|---|---|---|
| Leave key tab (exists) | 42 in 48 tab at 0,0 | none | key | 1 AP ink | `ArcadeHud.LeaveKey`, `LeaveTab` |
| Time bar (water tank) | x 57 to 741, 15 tall in 39 strip, 18 segments | none | none | 1 AP ink | strip `Bar` 39 |
| YOU / PAL plaque | 96x90 | word on bottom row, 24 px | squirter 24x16 AP | 1 AP ink, 1 AP Trim top rim, 2 AP lip in role colour | new, Mole `plaque` style |
| Tickets plaque | 96x54 | none | ticket 12x7 AP, 4 pips 4x6 AP | same, Gold lip | Mole ticket plaque |
| Doubles plaque | 96x54 | "x3" 24 px | gold bottle 9x10 AP | same, Sun lip | new |
| Jump button (system, hidden in game) | 70 at right 25, bottom 20 (120, 50, 90 on tablet) | JUMP | none | none | `ArcadeHud.Jump` |
Differences: tickets and doubles plaques are 36 px shorter than YOU/PAL (no word row), same width, rim and text size. The two role plaques mirror about x 375 (ownership by lip colour). Same pattern as Mole Mallet's plaques.

**Numbers that must hold** (put them in a pure `BottleSplashLayout`; a Lune spec asserts them)
1. Bottle hit cell at least 78x81 px sideways (26x27 AP), 104x108 upright (AP 4), 156x162 tablet (AP 6); the hit area is the whole cell, never smaller than 72 px.
2. Sideways positions (stage coordinates, origin under the top bar): lanes x 117 to 633, lane 1 y 48 to 141, lane 2 y 150 to 243 (31 AP each, 3 AP gap); deck y 252 to 312; side plaques x 9 to 105 and 645 to 741, YOU/PAL y 57 to 147, tickets/doubles y 156 to 210. Lanes centred on x 375 within 1 px.
3. Keep-outs: nothing inside the jump keep-out (sideways x 646 to 734, y 224 to 312; tablet x 1196 to 1334, y 755 to 893 because it is the big jump) or the thumb-stick keep-out (sideways x 20 to 112, y 221 to 313; tablet is the 2x stick). Sideways right plaques end y 210, deck ends x 633.
4. Both players see their own role: the left plaque is always YOU (own colour lip and own squirter) on every device; the right is PAL. Own squirter on the left of centre, pal on the right, 3 AP from the centre line.
5. Words in play: 2 (YOU, PAL), one text size 8 AP (24 px at AP 3); the only other size is the DOUBLE! pop at 12 AP. Result card 9 words. No sentence over 8 words.
6. The double window is shown, not told: gold bottle half lit in the tapper's colour, 5 timer ticks (one per 0.1 s), a "!" over the bottle on the partner's screen. Press feedback within 0.1 s.
7. Upright: top plaque row 4 x 88x72 at y 64 to 136 (gap 8), lanes y 148 to 408, deck y 420 to 580, bottom 140 px stay empty (thumbs, jump keep-out starts y 621).
8. A bottle is one colour and one stamp (drop = blue, cross = orange); the gold bottle has a split cork and split label.

**Layout** (all by construction; plaques in `UIListLayout` columns, lanes are two `Frame`s of fixed AP height, bottles placed by lane fraction so the belt length is the same on every device)
- Phone sideways 750x381 (323 usable): strip 0 to 39 (Leave tab, water time bar of 18 segments, one per 5 s of a 90 s clock). Two belts, lane 1 moves right, lane 2 left, 5 bottles visible. Under them a deck with the own squirter (x 255 to 327... centred pair with 6 px gap at x 375) and pal squirter, a water tub 12 px tall. Left column: YOU, tickets. Right column: PAL, doubles. Water arcs run from the squirter nozzle to the bottle.
- Phone upright 401x778 (720 usable): strip 52; row of 4 plaques (YOU, tickets, doubles, PAL) 88x72; lanes at 148 (3 to 4 bottles visible, step 136); deck 420 to 580 with the practice ribbon; thumbs below.
- Tablet 1375x1032 (974 usable): AP 6. Lanes 816 wide at x 279, top y 262 (content centred under the 78 strip); plaque columns 192 wide with 24 gap; 4 bottles visible; court-line floor fills the sides.
Primary action: tap a bottle (not a button). START is the one coral button on the intro card.

**Layout map**
| Region | Anchor | Size (sideways) | Parent | Built with |
|---|---|---|---|---|
| Strip | top, full width | 750x39 | stage | Frame; Leave tab (existing), bar = `UIListLayout` horizontal, 18 segments |
| Lane 1, lane 2 | centre | 516x93 each | stage | Frame; rail 12 px; bottles Position by lane fraction (art object) |
| Deck | below lanes | 516x60 | stage | Frame; two squirter ImageLabels, tub rail |
| Left column | x 9 | 96 wide | stage | `UIListLayout` vertical, padding 9 |
| Right column | x 645 | 96 wide | stage | same |
| Intro and result card | centred on lanes | 516x177 | stage | Frame, `UIPadding` 15, rows by `UIListLayout` |
| Ribbon (practice line, waiting) | deck | 516x60 | stage | Frame, 2 lines TextWrapped |
| Pal-left toast | under strip, centred | 210x42 | stage | Frame |
Intended overlaps: (1) card over lanes (`IntendedOverlap = "card over field"`); (2) ribbon over the deck (`"ribbon over deck"`); (3) water arcs and splash burst over lanes (`"water arc"`); (4) "+1" and "DOUBLE!" pops over bottles (`"score pop"`); (5) "!" over the gold bottle (`"double cue"`); (6) timer ticks on the gold bottle's lower edge (`"double timer"`). Otherwise none.
No-overlap check: sideways lane right 633 vs right column left 645 (12); left column right 105 vs lane left 117 (12); Leave tab bottom 48 vs plaque top 57 (9); tickets bottom 210 vs thumb-stick keep-out top 221 (11); deck right 633 vs jump keep-out left 646 (13); deck bottom 312 vs stage bottom 323 (11). Upright: plaque bottom 136 vs lane top 148 (12); deck bottom 580 vs jump keep-out top 621 (41). Tablet: right plaques bottom 568 vs jump keep-out top 755 (187); deck right 1095 vs 1196 (101).

**Spacing and centring** — Gaps 3 AP (lane to lane, deck to lane, plaque to plaque), 4 AP (lane to column), 3 AP (column to Leave tab). Lanes and card: equal x centres (375 sideways; 200.5 upright; 687.5 tablet) within 1 px; the card's y centre equals the two lanes' y centre. Cut: no name or portrait boxes, no legend, no score. Sides are calm: bezel and court line only.

**States**
- Intro, alone: card with 3 picture cells (blue bottle with blue squirter; orange bottle with orange squirter; gold bottle with both squirters and a sparkle), START (coral), ribbon "Practice: half tickets. / Bring a friend for full tickets." PAL plaque is grey with 3 dots.
- Intro, both here: same card, no ribbon; PAL plaque in its colour. START.
- Intro, waiting for pal (after START, partner not yet ready): START turns disabled "WAIT"; ribbon "Waiting for your pal"; Leave key is the exit. Starts the moment both are ready.
- Play: 5 bottles per lane, tickets pips fill, doubles count.
- Gold (see feedback map). Double. Miss. Not-yours tap.
- Pal left mid-round: toast "Your pal left"; PAL plaque goes grey; the round ends and the result card shows the waves done so far (proposal: needs a decision from `game-designer`, see Open questions).
- Result, team: "3 waves!", ticket icon and "+3", gold bottle "x4", goal line "1 more wave, 1 more ticket", AGAIN (coral) and LEAVE (quiet). At 4 waves the goal line reads "All 4 waves!".
- Result, practice: "Nice splashing!", "+1", "Bring a friend for full tickets.", AGAIN, LEAVE.
- Disconnect or error: the shell's existing banner. Empty, disabled and loading: START has `UI.setButtonState` loading while waiting on the server.

**Dismissal** — Mid-match: the Leave key (arcade exception, as Mole Mallet). Intro and result cards: Leave key and the LEAVE button. No X on the cards (arcade shell).

**Feedback map** (Sfx names are proposals; Pro Sound Effects or Daily Sounds only; no glass, crash or thud sounds)
| Trigger | Visual | Sound | Motion and timing | Reduced motion |
|---|---|---|---|---|
| Tap own-colour bottle | squirter fires a 7-pixel water arc, bottle gets soaked (drops, cork pops up), "+1" rises 8 AP | `SplashSoft` (new, a light water splat) + `BrickPop` for the cork | arc 0.2 s (6 steps), pop 0.9 s | arc and pop appear, no rise |
| Tap pal's bottle | bottle shakes 1 AP twice, its owner's plaque lip blinks; no penalty | `BrickPop` quiet | 0.15 s | no shake |
| Tap empty belt | nothing | none | none | none |
| Gold, first tap (mine) | my half lit in my colour, other half dithered, 5 ticks start | `GoldPing` (new, bright bell) | ticks 0.1 s each | ticks static as a bar |
| Gold, partner tapped first | "!" over the gold bottle, partner half lit, my squirter outline blinks 2 Hz | `GoldPing` | 2 Hz, 0.5 s only | "!" static |
| Double (both within 0.5 s) | both squirters fire, burst in both colours (16 pixels, 5 steps), "DOUBLE!" 12 AP, doubles +1, wave pip +2 | `DoubleSplash` (new, big water splash plus rising chime) | 0.5 s burst, pop 0.9 s | burst static, pop fades |
| Gold window missed | halves fade back to white, bottle bobs once, no clock loss | `BrickPop` soft | 0.2 s | none |
| Bottle drops off the belt (a miss) | splash ripple at belt end, one time segment dries (Trim with dither) and a water drop falls; no red | `Plop` (new, small) | 0.3 s | segment dries with no drop |
| Wave done | one pip fills with a 3 px sparkle, ticket icon hops | `TicketCount` | 0.25 s | no hop |
| Last 5 s | last 2 segments blink | tick | 2 Hz | static |
| Result | ticket icon pops, number counts up 0.4 s | `TicketCount` | 0.25 s | no count-up |
Blinks are 2 Hz at most (safe). Nothing animates when idle except the belts and bottles themselves.

**Reward moment** — Anticipation: pip fills per splash during a wave; gold bottle half lit. Payoff: double burst, then "+3" count-up 0.4 s at the end. Next goal: "1 more wave, 1 more ticket". Proportionate; no countdown on anything paid; a miss costs time on the shared clock only (see Open questions).

**Copy** (exact)
- Play: YOU, PAL, x3 (doubles count), +1, +2, DOUBLE!. Intro: START, WAIT. Ribbons: "Practice: half tickets. Bring a friend for full tickets." and "Waiting for your pal". Toast: "Your pal left". Result: "3 waves!", "+3", "x4", "1 more wave, 1 more ticket", "All 4 waves!", AGAIN, LEAVE. Practice result: "Nice splashing!", "+1", "Bring a friend for full tickets."

**Text budget**
| Surface | Words | Limit | Replaced by |
|---|---|---|---|
| Play (any device) | 2 | 0 HUD, 20 panel | squirters, bottles, pips, water bar |
| Intro, alone | 10 (START + ribbon 9) | 20 | 3 drawn cells |
| Intro, pair | 1 | 20 | same cells |
| Waiting | 5 | 20 | dots on PAL plaque |
| Result team | 11 | 20 | ticket icon, big number |
| Result practice | 9 | 20 | |
Longest sentence 6 words. Text sizes: 8 AP everywhere, 12 AP for the "+n" and DOUBLE! pops.

**Immersion** — Hero: the two belts of chunky pixel bottles with the two squirters at a water tub, in a Sports Court bezel. World first: the station cabinet's world screen should mirror the belts (builder, if the cabinet shows a screen). Moves: belts scroll, arcs fly, bursts; nothing idle. Cover-the-words test: passes (own colour, bottles, gold with split cork, water bar, pips).

**Checks** — Accessibility: text 24 px at AP 3 (floor 16); cream on Carpet above 7:1; colour is never the only signal (stamp shape, role plaque, half-lit gold). No chat needed; every social cue is visual (pal plaque, "!", burst). Ethics: pass (no timer on paid items, no loss framing in the copy; the shared clock is the game's own pace; practice line is soft). Rubric: U1 to U12 pass; U8 exit = Leave key; S1 build maps `COLORS` to VenuePalette; S3 matches Snack Drop frame and Mole Mallet plaques; S5 pass.

**Quality score** — 1 Clarity 4 · 2 Feedback 4 · 3 Reward 4 · 4 Visual 4 · 5 Motivation 4 · 6 Mobile 4 · 7 Polish 4 · 8 Immersion 4 · 9 Text load 4 · 10 Fun 4. Nothing under 4. Caveats: the mockup is not yet rendered by me (no browser tool here); it uses a monospace stand-in font; the tablet jump and stick keep-out dashed boxes in the mockup are drawn at the phone size (true tablet values are in numbers 3 above); the intro card on upright and the 4-line ribbon need a text-fit check.

**New tokens/components** — `Config.ArcadeHud.Tuning.BottleSplash` (cell 26x27 AP, rail 4, lane 31, lane gap 3, plaque sizes, tank segments 18), `Shared/BottleSplashLayout` (pure numbers above), pixel sprites in the screen's `COLORS` table (`bottleBlue`, `bottleOrange`, `bottleGold`, `squirter`, `squirterMini`, `ticket`, `pip`, `miniGold`, `burst`), `Sfx` keys `SplashSoft`, `GoldPing`, `DoubleSplash`, `Plop`.

**Acceptance criteria**
- [ ] Bottle hit cell at least 72 px on all three devices (78, 104, 156 px wide).
- [ ] Every element on all three devices clear of both keep-outs (numbers 3 and 7).
- [ ] Lanes and card centred within 1 px.
- [ ] Each player sees their own colour on the left plaque (YOU) and squirter; swap seats and it swaps.
- [ ] Double moment shows half-lit gold, 5 ticks, "!" for the partner, burst on both screens.
- [ ] Practice line shows before START when alone; waiting state shows after START with no partner.
- [ ] Words in play 2; text 8 AP only (12 AP pops).
- [ ] Press feedback within 0.1 s; reduced-motion version of every animation.
- [ ] No glass, crash or buzzer sound; no red on a miss.

**Open questions** (for `game-designer` and Daniel)
1. Wave end rule (splash count per wave) is not in the spec; the UI needs only `waveFill` 0 to 1 per wave. Proposal 8 splashes.
2. Miss cost: spec says a miss takes time off the shared clock. Proposal 5 s (one segment), shown as a drying segment. Daniel can choose "no time loss, only a gold-window reset" if he reads this as loss framing.
3. In practice mode a solo player cannot make a double. Proposal: the gold bottle's pal half is pre-lit (dithered) and one tap counts.
4. Pal leaves mid-round: proposal is to end the round and pay for waves done.
