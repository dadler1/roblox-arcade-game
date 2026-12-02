## UI brief: fair-claws (the pick, the meter, the luck line)
Card: fair-claws (R-0048 criterion 3, audit P7) · Trends brief: current (`docs/trends/ui-designer.md`, review by 2026-12-31). Mockup: `docs/ui/fair-claws.html`. Designer: ui-designer, 2026-12-01.

Numbers in this brief follow the economy report (`docs/reviews/fair-claws-economy.md`), not the spec: `Config.Pity` `MeterSize` 4000, `PointsPerTicket` 1, `PlayPoints` 10, `PlayDailyCap` 60. Every number a player reads comes from `Config.Pity` and `Config.Wheels` at run time. The words "pity", "Robux", "shop", "limited", "last chance", "lose" and "reset" never appear to a player.

**Review state (read first).** This session had no browser and no Studio tool, so the mockup was written but not rendered or looked at, and the design-review lens (`docs/design-review-lens.md`) was not run on a render. The main session must render the three frames (`docs/ui/fair-claws-mockup-<device>.png`) and look at them before Daniel sees them (preference "look before presenting"). I also could not claim or commit; the two files are unclaimed and uncommitted.

### Token plan (frontend-design, written before the mockup)
- **Colour:** panel violet `Panel`, cards `PanelLight`, claw pink trim (`PlaceColors.Wheel`) on the window only. One violet-lit (`UI.Colors.Violet`) for the meter fill, gold (`Accent`) only for the pet's rim and for "this play gives it" (a reward), coral (`Primary`) only for Play. The pick button is secondary violet. Rarity colours only on prize rims. Neutral tile backgrounds (trends guidance: no themed or gendered tiles).
- **Type:** `UI.Font` outlined for numbers, words on buttons and tags; `BodyFont` only for the rule sentences. 16 px minimum. Three sizes per surface at most (16, 20, 26 title).
- **Layout:** the meter sits where the eye already goes for state: in the window header on phone landscape (the only place with free height), as the first block above the claws on portrait and tablet. The pick is always a picture (pet art) first, a word second.
- **Principles:** (1) the pet is the hero, the bar is the proof; (2) the price is stated as luck: "by luck alone"; (3) the meter never nags: static when idle, one pop when it changes; (4) no shop, no countdown, no loss words next to it.
- **Review of the plan:** the first plan put the meter as a strip under the cabinets on phone landscape. The arithmetic (below) showed it does not fit in 215 px, and it would have crowded the card line. Revised: header capsule on landscape. The first plan also had a full rule paragraph on the list; cut to the odds list only, because the mandated sentence says "the odds above".

### Player goal & moment
A 9 to 15 year old has some tickets and one dream Legendary pet. In the next 10 seconds they want to (1) see that a claw play brings the pet closer, (2) choose which pet, (3) press Play. They must also be told, in plain words, that a claw by luck alone costs about 10,000 tickets for a Legendary, so the meter is a real help and not a trick.

### Trend & benchmark
- **Trend followed:** "pet tiles show silhouette and rarity colour first, a Pets n/N count, no new/limited/last-chance tags; neutral tile backgrounds" (trends brief, UI-designer block). The picker uses a neutral tile, a gold rim only on the pick, an "8/19" count. Trend changed the design: the picker has no "new" or "hot" ribbon; the only ribbon is "Your pick".
- **Patterns from best-in-class mobile gachas and pet games (mechanics, not copies):**
  1. A chosen target with art plus a progress bar toward a guaranteed pull ("guarantee meter"). Does well: progress and target are one glance. We do better: the target is a pet the player picks from a visible grid, the bar counts honest play (tickets plus finished games, capped daily), the bar never resets by a loss, and the luck line states the real price. Rating **L** (genre knowledge, not fetched this run; WebSearch skipped for token care, so treat as a hypothesis).
  2. Odds button on every egg or crate card that opens a full list with each item's chance. Does well: required trust. We do better: the list is where the meter, the luck line and the rule sit together, with the same pet tile lit gold. Rating **L**.
  3. Daily-progress stamps and chest meters that fill on play, shown as a pictured bar with a count. Does well: a visible next goal. We do better: the daily cap is a rule row with a sun icon, not a countdown. Rating **L**.
- **Reference patterns used** (`docs/ui/references/README.md`): 1 colour has a meaning, 2 chunky outlined type, 3 title is an object (tilted tab), 4 cards are blocks of colour with big art, 5 tilted tags (the name ribbon, "Your pick"), 6 price is part of the button (cost stub on the card), 8 tight even negative space. Pattern 7 (HUD stickers) is not used: this is a window.

### Sibling table (header cluster and card, phone landscape; px)
| Element | Size WxH | Label word and baseline | Icon | Corner, outline | Source |
| --- | --- | --- | --- | --- | --- |
| Title tab "Prize Claws" | auto x 38, tilt -2 | 26 px, centred in 38 | none | 12, 3 px dark | `UI.window`, `WindowLayout` |
| Ticket stub | 112 x 36, centred in the 44 row (4 px above and below) | number 20 px | ticket 20 | 999, gold 2 px | `UI.ticketStub`, `WheelLayout.StubSize` |
| Plus | 44 x 44 | none (drawn plus) | plus 22 | 999, 3 px dark | `UI.arcadeButton` |
| Close X | 44 x 44 | none | x 22 | 999, 3 px dark | `UI.closeButton` |
| **Meter capsule (new)** | 280 x 44 | number 16 px centred in a 24 px bar; button word 20 px | pet disc 36 | 999, violet 3 px | new `UI.meterCapsule` |
| Cabinet card | 171.5 x 202 | name ribbon 16 px on the top edge | cabinet art 72 | 12, tier colour 3 px | `WheelMenu.openList` |
| Cost stub on card | 68 x 24 | number 16 px | ticket 16 | 999, gold 2 px | `UI.ticketStub` micro |
| Play / Odds | fill x 44 / 64 x 44 | 24 / 16 px | none | 16, 3 px dark | `UI.chunkyButton` |

Differences and reasons:
- The capsule is 44 high, equal to Plus and X (not the 36 of the stub), because its Pick/Change button is a tap target and needs 44. Its width 280 is the free span between the title tab (about 177 wide, ends at x 177) and the Plus (starts at x 494), with 16 px each side.
- The capsule is violet-outlined, not gold: gold means tickets, and the meter is not a currency. This also keeps it visibly unlike the ticket stub two controls away.
- The card loses its name row (30 px) and gains a name ribbon on the card's top edge, an intended overlap, to pay for the two-line luck tag. Name is still one persistent word per card.
- On a restricted account the Plus is absent; the capsule keeps its x (a build-time rule, not re-centred).

### Numbers that must hold (px; the reviewer turns each into a check; a pure `PityLayout` module holds them for a Lune spec)
1. Phone landscape list: header capsule 280 x 44, its centre y equals the Close X centre y (22 in the content box); gap to the title tab at least 16, gap to Plus at least 16; capsule left x 198, right x 478 (tolerance 2).
2. Phone landscape cards: 4 cards, each 171.5 wide (tolerance 1), 202 high (tolerance 2); card row plus ribbon overhang at most 215 high; ribbon top is at least 8 below the header controls' bottom edge.
3. Cost tag on a landscape card: two lines at 16 px, box 32 high, inside the 159 px inner width, no truncation of "About 10,000" (the largest value is 10,000); tablet and portrait: the literal full line in at most two lines.
4. Portrait: meter block 361 x 68 (tolerance 2), 12 above the first card; Pick/Change button 88 x 44; bar 189 x 24. Tablet: block 936 x 76; button 112 x 52; four cards 225 wide with 12 gaps = 936.
5. Bar: fill ratio equals points / `MeterSize` within 1 percent; 4000 draws 100 percent; the number reads "1,240 / 4,000" with separators; at 4000 the bar is gold.
6. Taps from the claw list: pick 2, change 2, clear 2 (the Pick/Change button, then a pet tile or Clear). Every tap target at least 44 px and at least 8 px from the next.
7. Picker landscape: 7 columns, tile 94 x 96 (art 52 + two-line name), top row 44 high, a second row visible by at least 40 px so the scroll reads; portrait 3 columns, tablet 8 columns.
8. The meter capsule or block never has a Plus, shop or Robux element within 16 px; the header Plus keeps at least 16 px from the capsule.
9. Text: nothing under 16 px; the card tag, the meter number and the state line never wrap past two lines.

### Layout
**Phone landscape 750x381 (binding).** Window 734 x 291 (8 px side, 16 px top margins, `WindowLayout.size`); content 710 x 267; header row 52 (tab left; capsule; Plus, ticket stub, X right); body 710 x 215. Four cards fill the body.
- Card, top to bottom (159 px inner): 14 ribbon clearance, 96 block (cabinet 72 left, 68-wide column: cost stub 24, gap 4, 2x2 chips 32 with 4 gaps), 4 gap, 32 luck tag, 6 gap, 44 buttons (Play fills, Odds 64), 6 bottom = 202. Row top margin 10 so the ribbon (top at -8 from the card) sits 2 px inside the body: 10 + 202 = 212 of 215.
- The Legendary chip shows the player's pick when one is set (gold rim when this play gives it).
- One primary action: Play (coral). Pick/Change is secondary violet.

**Phone portrait 401x778.** Window 385 x 688; content 361 x 664; body 361 x 612, one vertical scroll. Order: meter block, then the four cards stacked (existing narrow card: cabinet 92, cost stub, chips with percentages), each gets a two-line luck tag between chips and buttons. Title tab reads "Claws" (existing rule).

**Tablet 1375x1032.** Window 960 x 640; content 936 x 616; body 936 x 564. Meter block 936 x 76 on top; four cards 225 wide with 12 gaps; card: cabinet 160, cost stub, chips with percentages, tag 40 (two lines of 18 px), buttons 52.

**Picker window ("Pick a pet", Back at left, X at right).** Top row 44: pick chip (flex), count pill 36 high "8/19", Clear (quiet, 104 or 112 x 44, only when a pick exists). Below: wrap grid of unowned Legendary pet tiles (neutral card, rarity rim, pet art, two-line name). Landscape 7 columns, portrait 3, tablet 8. Tap a tile saves and returns to the list.

**Prizes & odds window (existing `Menus.openPrizes`).** New order in the scroll: meter card (disc 52, bar, Pick/Change), the luck line, the four rarity sections as today (the picked pet's tile carries a gold rim and a tick sticker), then the rule card (four rows with a drawn icon each) after the Legendary section, because the mandated sentence says "the odds above". Footer Play button unchanged.

### Layout map (regions; all built by construction, no free offsets except the parts of one art object)
| Region | Anchor | Size | Parent | Min gap | Built with |
| --- | --- | --- | --- | --- | --- |
| Meter capsule (L) | top, x 198 | 280 x 44 | content (header row) | 16 to tab and Plus | `Frame` with `UIListLayout` horizontal; pet disc, bar, button; positioned by `PityLayout.capsuleX(titleW, plusX)` (art object in the header row) |
| Meter block (P, T) | top of body | 361 x 68 / 936 x 76 | body scroll | 12 to cards | `UIListLayout` horizontal, `UIPadding` 8 |
| Card (L) | row, centred in 215 | 171.5 x 202 | `Cabinets` row | 8 | `UIListLayout` vertical, `UIPadding` 3 and 11 |
| Name ribbon | card top edge | auto x 20 | card | n/a | overlap (below) |
| Luck tag | in card | 159 x 32 | card | 4 | two `TextLabel` lines, `TextWrapped` |
| Picker top row | top of body | full x 44 | picker body | 8 | `UIListLayout` horizontal |
| Picker grid | under top row | fill | picker body | 8 | `ScrollingFrame` + `UIGridLayout` |
| Odds: meter card, luck line, sections, rule card | stacked | full width | scroll | 8 / 12 | `UIListLayout` vertical, `AutomaticSize` Y |

**Intended overlaps:** (1) name ribbon on the card's top edge, `IntendedOverlap = "name ribbon on card edge"`; (2) "Your pick" ribbon and tick sticker on a picker tile corner, `"pick sticker on tile corner"`; (3) the bar number over the fill, `"meter number over fill"`; (4) floating "+n" on the bar after a play, `"gain pop on bar"` (0.6 s, then removed). Nothing else overlaps.

**No-overlap check (arithmetic).**
| State x device | Result |
| --- | --- |
| Landscape, every state | Header: tab 2..177, capsule 198..478, Plus 494..538, stub 546..658, X 666..710: gaps 21, 16, 8, 8, 8. Body: 10 + 202 = 212 of 215. Pass. |
| Landscape, restricted (no Plus) | capsule unchanged at 198; free space grows. Pass. |
| Portrait | 68 + 12 + cards in a scroll; no fixed height under wrapping text. Pass. |
| Tablet | 76 + 12 + about 446 card = 534 of 564. 4 x 225 + 3 x 12 = 936. Pass. |
| Long text | a 16-letter pet name truncates with an ellipsis in the strip and card tag (landscape), wraps to two lines in picker tiles; the full name is in the picker chip and the odds meter card. |
| Large numbers | 4,000 / 4,000 is the widest bar text (13 characters, about 117 px of 144). Ticket stub keeps `formatShort`. |

### Spacing and centring
Gaps from 4, 8, 12, 16: 12 panel padding, 8 between cards, 12 between the meter block and the cards, 8 between buttons, 16 between the capsule and its neighbours. The capsule centre y equals the X centre y. The block and its content share one centre line: the disc, the bar and the button are centred on y in a 68 px block. Cut to balance: the card name row (replaced by the ribbon), the percentages on landscape (kept off as today). Added: the capsule fills the empty middle of the header, which today is blank. An empty state (all pets owned) is a star disc plus one short line in the same capsule or block, no taller than the others.

### States
| State | Landscape capsule or portrait/tablet block | Card |
| --- | --- | --- |
| No pick | dashed empty disc with a paw, bar with points, button "Pick" | normal luck tag |
| Picking | picker window; chosen tile shows a busy dim while the server answers | n/a |
| Filling | pet disc with gold rim, bar violet, button "Change"; state line: pet name | normal luck tag; Legendary chip shows the pet |
| Next play gives the pick (points + claw cost reaches 4,000) | bar gold; star beside the pet name | that claw's tag becomes a gold tag "This play: <pet> 100%."; its Legendary chip lit; other claws unchanged |
| Full with no pick | bar gold and full, empty disc, line "Meter full. Pick a Legendary pet." | normal tags |
| All Legendaries owned | star disc, "All Legendary pets found." no bar, no button | normal tags; meter text gone |
| Loading or temporary | bar greyed with no number, button disabled "Pick"/"Change", line "Meter paused." (static, no shimmer) | normal tags |
| Error on pick | tile bump, toast; list unchanged | n/a |

### Dismissal
Claw list: existing X. Picker and odds: Back (to the list or the claws) and the X, as `openPrizes` does today. Exceptions: none new. The X is disabled while a claw runs (existing). No countdown, no timeout.

### Feedback map
| Trigger | Visual | Sound (`Sfx`) | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Tap Pick / Change | press pop 0.94 over 0.08 s, picker opens | `BrickPop` | window pop-in 0.15 s Quad Out | no tween, instant |
| Tap a pet tile | tile pop, tile dims while saving (loading state) | `BrickPop` | 0.08 s | instant dim |
| Pick saved | window returns to list; disc pops 0.8 to 1 scale | `Point` (coin) | 0.25 s Back Out | disc set, no pop |
| Pick refused (owned, rate limit, paused) | tile bump 1.04 and toast | `Denied` (existing) | 0.075 s | no bump, toast stays |
| Tap Clear | disc becomes the dashed paw disc | `BrickPop` | 0.12 s fade | instant |
| Return to the list after a play | bar fills from old to new, the number counts up, a gold "+50" floats above the bar for 0.6 s | `Point` once at fill start | 0.5 s Quad Out | bar and number set, no float, no count-up |
| Bar crosses "next play gives the pick" | bar turns gold, the claw tag swaps to the gold tag once | `Collect` once | 0.3 s colour change | colour swaps at once |
| The play that gives the pick | existing claw reveal, unchanged (server decides first) | existing reveal sounds (`Config.ClawReveal.Sounds`) | existing | existing |
| After that reveal, back on the list | bar eases to the points that remain; pick cleared; disc shows the dashed paw | none | 0.4 s | instant |
| Idle | nothing moves | none | none | none |
No new sound ids; every name is in `Sfx.luau` or `Config.ClawReveal.Sounds`.

### Reward moment
Anticipation: the bar is full of violet and the claw's tag turns gold with the pet's face, so the player knows this play gives it (card lit, pet visible). Payoff: the existing claw reveal, which already shows the pet; the Legendary sound is the existing `LevelUp`. Next goal: back on the list the bar shows what remains and the picker invites the next pet ("Pick a Legendary pet."). Proportionate: no extra burst or banner for the meter; the reveal is the reward.

### Copy (exact strings; numbers from `Config.Pity` and `Config.Wheels` at run time)
| Where | String |
| --- | --- |
| Claw card, tablet and portrait; odds list | About 10,000 tickets for a Legendary by luck alone (Basic; Epic 3,300; Super Epic 2,100) |
| Claw card, phone landscape (see conflict) | line 1: ticket icon and "About 10,000"; line 2: "by luck alone" |
| Gold tag, this play fills the meter | This play: <pet name> 100%. (landscape: "This play:" over "<pet name> 100%.") |
| Pick button | Pick (no pick) / Change (pick set) |
| Picker | title: Pick a pet; ribbon: Your pick; empty chip: No pick yet; button: Clear; Back |
| Meter state lines | Pick a Legendary pet. / Meter full. Pick a Legendary pet. / All Legendary pets found. / Meter paused. / the pet name |
| Rule card, row 1 | Pick a Legendary pet. |
| Rule card, row 2 | Each ticket you spend on a claw adds 1 point. |
| Rule card, row 3 | Each finished game adds 10 points, up to 60 a day. |
| Rule card, row 4 | The play that reaches 4,000 points gives your pick. Before that, the odds above apply. |
| Toasts (6 words at most) | Pick another pet. / Try again in a moment. / Meter paused. |
| Bar | 1,240 / 4,000 |
The rule rows are the PO's four sentences split by row; their text is unchanged.

### Text budget (words not counting numbers and pet names; mockup counts per frame)
| Surface | Words | Limit | What replaced the rest |
| --- | --- | --- | --- |
| Landscape list, filling, none lit | about 24 (title 2, Pick/Change 1, tags 3 x 4 = 12, Play 3, Odds 4, Coming soon 2) | 20 | 11 words were there before this card; 13 are new. A picture (pet disc, bar) replaces the state line. Over budget by 4, all of it the mandated "About ... by luck alone": for the PO to accept (see conflicts). |
| Portrait, first screen | about 22 | 20 | the rule text is not on the list |
| Tablet | about 40 (full luck lines) | 20 | scroll-free but tablet has room; flag |
| Picker | 7 (title, Your pick, Clear, Back) | 20 | tiles are pictures with names |
| Odds list, rule end | 36 for the rule card alone | 20 | each row has an icon; this is the one reading screen, mandated copy, reference not play |
The budget is over on three surfaces, all by mandated honesty copy. I do not shrink fonts. Option if the PO wants the budget kept: move "by luck alone" from the cards to the odds list only (cuts 12 words on landscape).

### Immersion
Hero visual: the pet disc and the chosen pet's art on the lit Legendary chip. In the world first: the chip row on every card is the prize preview; the bar is the proof. Materials: arcade capsule with violet trim, ticket-stub gold for tickets only, claw cabinet art on each card (existing `ClawArt`), tilted ribbons. Idle: nothing moves. Cover-the-words test: you see a pet, a filling bar, a lit card with the pet's face. Pass.

### Checks
- **Accessibility and no chat:** pass. The pick, the fill and the lit card read by picture and colour; a number and the gold tag back up colour; every motion has a reduced-motion version.
- **Ethics (`player-motivation`):** pass. No countdown, no loss framing (the bar never "falls" as a penalty; after a grant the remainder stays and the pick clears), no pay link near the meter, odds and the real luck price shown, no Robux boost adds points, meter works the same for restricted accounts, never shown in the shop. The Plus beside the ticket stub keeps the 2026-11-02 rule (list: yes; reveal: no; spinning: no; restricted: no) and sits at least 16 px from the capsule.
- **Quality-lesson rows applied:** 2026-11-02 wheel rows (real prizes and odds before the spin: chips on the card, full list one tap away; no overlaps: layout map; one centred group on the 4/8/12/16 scale; frame contrasts fill: violet trim on the capsule; Plus on the list), 2026-11-04 labels and tooltips (Pick/Change and Clear are words; no tooltip anywhere, because nothing hides behind hover), 2026-11-04 balance readout (largest value 4,000 / 4,000 tested), 2026-11-03 sibling parity (table above), 2026-11-18 look before presenting (not yet done, see Review state).
- **Usability U1 to U12:** U1 pass (pet plus bar). U2 pass (Play is the one coral). U3 pass (every button has a word). U4 pass (44 px, 8 px apart; Pick/Change is in the header, within reach of the right thumb; the Plus is next to it, not in the bottom corners). U5 pass (nothing pushed off; arithmetic above). U6 pass (press pop 0.08 s). U7 pass (states table). U8 pass (Back and X). U9 partly: copy is short but over budget (conflict). U10 pass (separators, 16 px). U11 pass (luck line, odds, meter before the spin). U12 n/a (picking is free and reversible; Clear is one tap, no cost).
- **Style S1 to S8:** S1 pass (tokens only; new ones listed). S2 pass. S3 matches `WheelMenu` list and `Menus.openPrizes` (title tab, Back, X, cabinet cards). S4 pass (drawn icons only, no emoji). S5 pass in the plan, to confirm on the render. S6 pass. S7 contrast: cream on dark panel and ink on gold tag both above 4.5:1 by token (reviewer measures). S8 judged on the render.

### Quality score (1 to 5)
1 Clarity 4 · 2 Feedback 4 · 3 Reward moments 4 · 4 Visual appeal and consistency 4 · 5 Motivation without manipulation 5 · 6 Mobile and access 4 · 7 Polish and cost 4 · 8 Immersion 4 · 9 Text load 4 · 10 Fun 4.
Notes: nothing below 4, but lines 4, 8 and 10 are unseen on a render, and line 9 is 4 only if the PO accepts the mandated copy over the 20-word budget (24 on landscape, more elsewhere); otherwise it falls to 3 until "by luck alone" moves to the odds list. Why a 10-year-old taps it: their own dream pet's face sits on the claw and lights up gold the play it is theirs.

### New tokens and components (the main session adds them; never inline)
- `src/shared/Config.luau`: `Config.PityUI` = `{ CapsuleW = 280, CapsuleH = 44, DiscShort = 36, BarW = 144, BarH = 24, ButtonW = 80, GapToNeighbours = 16, BlockH = 68, BlockHWide = 76, TileLandscape = { w = 94, h = 96, cols = 7 }, TilePortraitCols = 3, TileWideCols = 8, CardShort = { w = 171.5, h = 202, tagH = 32, blockH = 96 } }`.
- `src/shared/PityLayout.luau` (pure): the numbers above, `capsuleX(titleW, plusX)`, `bar(points, size)` ratio, `tag(claw, state)` and a spec `tests/specs/pitylayout.spec.luau` asserting the numbers-that-must-hold on three devices.
- `src/shared/PityRules.luau`: `nextPlayGives(points, cost, targetOwned)` (true when points + cost reaches `MeterSize` and a pick exists); `WheelRules.luckLine(wheel)` returns the exact cost string.
- `src/client/UI.luau`: `UI.meterBar(parent, opts)` (track, fill, notches, outlined number; returns `{ frame, set }`), `UI.meterCapsule`, `UI.meterBlock` (built from it), `UI.petDisc`.
- `src/client/DrawnIcons.luau`: `paw`, `controller`, `sun` (20 grid, stroke at least 0.09, outlined). `tick` with the outline option exists (lesson 2026-11-04).
- Palette: none new (`Violet` and `Accent` exist).

### Acceptance criteria [ui] (each on phone landscape, phone portrait and tablet unless stated)
- [ ] [ui] AC1. Every claw card shows its luck line; the string for Basic, Epic, Super Epic is "About 10,000 / 3,300 / 2,100 tickets for a Legendary by luck alone" on portrait and tablet and in the odds list; landscape shows the two-line short form (pending PO).
- [ ] [ui] AC2. The numbers in the luck line equal `WheelRules.about(WheelRules.ticketsFor(wheel, "Legendary"))`; a changed odds value changes the line with no edit to the screen.
- [ ] [ui] AC3. The meter shows a bar with `points / MeterSize` as "1,240 / 4,000", fill within 1 percent; at 4,000 the bar is gold and full.
- [ ] [ui] AC4. The pick shows the pet's art in a disc (dashed paw disc when none).
- [ ] [ui] AC5. From the claw list, pick, change and clear each take at most 2 taps.
- [ ] [ui] AC6. A tile tap saves, returns to the list and the disc shows the new pet within 0.5 s of the server reply.
- [ ] [ui] AC7. When `points + claw cost >= MeterSize` and a pick exists, that claw's card shows "This play: <pet name> 100%." and a lit Legendary chip; other cards stay normal.
- [ ] [ui] AC8. The odds list shows the meter card, the luck line, the rarity sections and, last, the rule card with the four exact sentences using `Config.Pity` numbers (10, 60, 4,000, 1).
- [ ] [ui] AC9. The picker lists only Legendary pets the player does not own; the current pick has a gold rim, a tick sticker and the "Your pick" ribbon; the count pill reads owned/total.
- [ ] [ui] AC10. All states in the States table are reachable and laid out on three devices: no pick, picking, filling, next play, full with no pick, all owned, loading or temporary, error.
- [ ] [ui] AC11. No element of the meter, picker or rule card contains a shop, Plus, Robux, countdown or loss word, and the word "pity" never appears; the header Plus stays at least 16 px from the capsule and is absent for restricted accounts, on the reveal and while a claw runs.
- [ ] [ui] AC12. Landscape header: capsule 280 x 44, centre y equals the X's, gaps to tab and Plus at least 16 (tolerance 2).
- [ ] [ui] AC13. Landscape cards: 4 cards 171.5 x 202 (tolerance 2), row with ribbon at most 215 high, no card text under 16 px.
- [ ] [ui] AC14. Portrait block 361 x 68 and tablet block 936 x 76 (tolerance 2), 12 above the first card.
- [ ] [ui] AC15. Tap targets of Pick, Change, Clear, tiles, Back, X, Odds, Play are at least 44 px on the short side and at least 8 px apart.
- [ ] [ui] AC16. Every button has a pressed state; Pick/Change and tiles have a loading or disabled state; press pop 0.94 within 0.1 s.
- [ ] [ui] AC17. Sounds used are only `BrickPop`, `Point`, `Collect`, `Denied` and the existing reveal sounds; no new id.
- [ ] [ui] AC18. With `UI.reducedMotion()` on: no fill tween, count-up, pop, float or bump; every end state still shows.
- [ ] [ui] AC19. Nothing animates while idle (no pulse on the bar, tag or disc).
- [ ] [ui] AC20. Overlap audit reports no unintended overlap on any state; the four intended overlaps carry their `IntendedOverlap` strings.
- [ ] [ui] AC21. Text fits: largest values 4,000 / 4,000, a 16-letter pet name, and 123,456 tickets in the stub render with no truncation of numbers and no text under 16 px.
- [ ] [ui] AC22. Words visible per state are reported in the build review against the budget table; any surface over 20 words is named.
- [ ] [ui] AC23. Failure toasts are 6 words or fewer and use the Copy table strings; a refused pick leaves the previous pick shown.
- [ ] [ui] AC24. All pet tiles have neutral card backgrounds; no "new", "limited" or "last chance" tag; no gendered colour coding.
- [ ] [ui] AC25. Contrast at least 4.5:1 for text under 24 px (cream on panel, ink on the gold tag).
- [ ] [ui] AC26. Drawn icons only (`paw`, `controller`, `sun`, `ticket`, `tick`, `lock`, `star`); each fills at least 60 percent of its square, stroke at least 0.09; no emoji or text glyph.
- [ ] [ui] AC27. The built screen is compared with `docs/ui/fair-claws-mockup-<device>.png` per device and each difference is accepted or fixed (rubric R8).
Numbers that must hold: items 1 to 9 above (they are AC12 to AC15, AC3, AC5 and AC21 in checkable form).

### Conflicts and questions for the PO
1. **Luck line on a phone-landscape card.** The spec string (50 characters, 9 words) cannot fit a 159 px inner width in two lines, and a third line breaks the 215 px body (arithmetic above). Proposed: landscape shows "About 10,000" with a ticket icon and "by luck alone"; the full literal sentence is on portrait, tablet and in the odds list. Accept, or shrink the cards some other way, or drop the season card from landscape?
2. **Text budget.** The mandated copy puts landscape at about 24 words against the budget of 20, and the odds list rule card at 36. Accept as disclosure copy, or cut it to the odds list only?
3. **"Shown before every spin".** The rule sentence says "the odds above", so it sits after the odds in the odds list (one tap from each card). The list shows the meter and the luck line, not the rule. Accept, or add a labelled "Rules" tap on the capsule?
4. **Economy numbers replace the spec:** MeterSize 4000, `PlayDailyCap` 60, plays to fill Basic 80, Epic 40, Super Epic 16. A claw lights as "This play" when `points + claw cost >= 4000`, so with 3,920 points Epic (100) and Super Epic (250) light, Basic (50) does not.
