## UI brief: Season wheel as the 4th cabinet in the Prize Wheels list
Card: season-wheel-cabinet (R-0056, Daniel 2026-11-24) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

Owner: ui-designer. Mockup: `docs/ui/season-wheel-cabinet.html`. Status: built (wheel list only, no world piece), not verified in Studio.

Build notes:
- The phone-portrait window cap is 720 px (`WheelLayout.NarrowMaxH`). The old cap of 640 px gave a body of 564 px, not 612 px.
- The cost number on the landscape stub is 18 px, not 20 px. The 76 px stub has no room for 20 px.
- The shut dim is a veil circle over the pie and each prize disc.
- Option B (the plinth and the sign) is out. Daniel chose the list only.

**Player goal & moment** — A player opens Prize Wheels with tickets in hand. In 10 seconds they want to see which wheel they can afford and tap Spin. Today there are three cabinets. The season wheel adds a fourth, at 150 tickets. While `Config.Season.Open` is false, or the season pool misses a rarity, the fourth cabinet is shut. It shows what is coming (pie and odds) and says "Coming soon". The player must not feel tricked: no Spin, no goal bar, no countdown.

**Trend & benchmark** — Followed: trends brief rule "no new, limited or last chance tags; no countdown around paid items". Not used: any date or timer.
Benchmarks (all L: from design knowledge, not fetched this run; they are hypotheses, not facts):
1. Gacha lists in top mobile games show a banner cabinet last in the row, with a dimmed shut state and the odds one tap away. We do the same, and keep the pie visible when shut, so the player sees the odds before it opens.
2. Shop rows in top Roblox games give one colour to each tier (the trim) and keep the buy button identical. We give the season its own trim colour (magenta) and keep the same Spin button.
3. Event tabs in mobile games sit at the end and peek in a scrolling list. We do the same in portrait: the fourth cabinet is half visible, so the list reads as scrollable.
We do better by: one set of rects in `WheelLayout` (a spec holds them), no sideways scroll, and a shut state that keeps all information.
Reference patterns used (`docs/ui/references/README.md`): 2 chunky (thick outline, lip), 4 cards as colour blocks with big art, 6 price as part of the button, 8 tight even negative space; 1 colour has a meaning (coral go, grey Odds).

**Sibling table** (the new cabinet sits in the row of three; source `src/client/WheelMenu.luau` `openList`, `src/shared/WheelLayout.luau`)
| Element | Phone landscape 750x381 (body 710x215) | Phone portrait (body 361x612) | Tablet (body 936x564) | Label and baseline | Corner, outline |
| --- | --- | --- | --- | --- | --- |
| Basic cabinet (today) | 3 across, 231x198 | stacked, 361x168 | 3 across, 304x446 | name row top | r12, 3 px cyan |
| Epic cabinet (today) | same | same | same | same | r12, 3 px purple |
| Super Epic cabinet (today) | same | same | same | same | r12, 3 px gold |
| **Season cabinet (new)** | 4 across, 171.5x198 | stacked, 361x168 | 4 across, 228x410 | name row top, star icon left of name | r12, 3 px magenta |
Difference 1: all four cabinets are now equal width and height inside one device (the season is not a banner). Reason: Daniel wants four cabinets in one list.
Difference 2: on all devices the cabinets shrink or lose room when four share the row (see Layout). Reason: the body width is fixed.
Difference 3: only the season has a star icon beside the name and a magenta trim. Reason: it is the one cabinet that rotates.
Difference 4: in phone landscape the four chips are 32 px pictures in a 2 x 2 grid and are not taps. Reason: 4 chips at 44 px with 8 px gaps need 96 px beside a 72 px pie, and the cabinet has 155.5 px. The pie and the Odds button open the same prize list.

**Numbers that must hold** (a Lune spec asserts them from `WheelLayout`)
1. Four cabinets in one row at 750x381 and 1375x1032: no scroll, `sum(cabW) + 3 * 8 <= body.w`, equal widths (within 1 px), equal heights.
2. Phone landscape: cabW 171.5, cabH 198, body.h 215 (cabinet at least 8 px from the body top and bottom). Phone portrait: cabH 168, content height 4 x 168 + 3 x 8 = 696, scroll only vertical, `ScrollingFrame.ScrollingDirection = Y`, no horizontal canvas.
3. Tablet: cabW 228, cabH 410, body 936x564, margin above and below at least 8.
4. Every Spin, Odds and Goal rect at least 44x44; Odds on landscape 64x44; Spin slot 83.5x44.
5. Every text at least 16 px (`Config.UIKit.MinText`). Chip percentage 16 px on portrait, 20 px on tablet, none on landscape.
6. Shut state: no node named `Spin...`, none named `Goal`; the `Soon` label, the pie, four chips and the Odds button all exist.
7. `UI.Colors.Season` differs by at least 40 degrees of hue from Cyan, Purple, Accent, Gold and each of the four `Config.RarityColors` (measured: magenta hue 317; Epic 271 is the nearest at 46; Purple 263 at 54; Coral 7 at 50). Add this to `venuepalette.spec`.
8. Order: `Cab4` is the season and is last in LayoutOrder; `Cab1..3` keep Basic, Epic, Super Epic.

**Layout** (kit: `UI.window`, `frame`/`list`, `UI.chunkyButton`, `UI.ticketStub`, `prizeChip`, `listWheel`, `goalBar`). Only `WheelLayout._list` and the sizes change.
Hierarchy in every cabinet: pie (hero) > Spin (the one primary action) > name and cost > chips > Odds.
Today's state is shut, so the shut frame is the one to ship first.

*Phone landscape 750x381 (the binding layout).* Panel 734x291, body 710x215. Four cabinets, 171.5 x 198, gap 8 (4 x 171.5 + 24 = 710). Inside (pad 8, inner 155.5 x 182):
- Name row 24 high: name 20 px centred (star icon 20 px before "Season 1").
- 6 gap. Block 100 high: pie 72x72 on the left (centred in the block), right column 75.5 wide: cost stub 75.5x28 (ticket 20 + number 20 px), 4 gap, chip grid 2 x 2 of 32 px discs with 4 gap (68x68, centred in the column).
- 8 gap. Button row 44 high: Spin slot 83.5 (the word Spin, 24 px) and Odds 64 (word, 16 px, no icon), gap 8.
- Sum: 24 + 6 + 100 + 8 + 44 = 182. Pie 72 + 8 + column 75.5 = 155.5.
- The goal bar in an 83.5 slot shows a ticket and the missing number only ("30"), no word "more" (the text would be 72 px against a 49.5 px room).

*Phone portrait 401x778.* Panel 385x688, body 361x612. One column, cabinets 361x168 (same as today), gap 8. The list is a vertical ScrollingFrame; content 696 high, 84 more than the body. Cabinets 1 to 3 fit (520) and the fourth shows 84 px of its top (the pie and name), so it reads as "more below". No scroll bar (thickness 0), no horizontal scroll.

*Tablet 1375x1032.* Panel 960x640, body 936x564. Four across, 228 x 410, gap 8. Inside (pad 8, inner 212): pie 208 (was 240), 12 gap, name row 32 (name 20 px, stub 88x30), 12, chip row 66 (four chips 46 wide, disc 42, percentage 20 px, 9.33 px spaces), 12, buttons 52 (Spin slot 116, Odds 88, gap 8). Sum 208 + 12 + 32 + 12 + 66 + 12 + 52 = 394 + 16 = 410. Space above and below: 77.

**Layout map** (new rows only; the rest is today's map in `docs/ui/wheel-engaging.md`)
| Region | Anchor | Size (land / port / tablet) | Parent | Min gap | Built with |
| --- | --- | --- | --- | --- | --- |
| Cabinets | body centre | 710x198 / 361x696 (scroll) / 936x410 | Body | 8 to body edge | UIListLayout (H on land and tablet, V on port), ScrollingFrame on port only |
| Cab4 Season | LayoutOrder 4 | 171.5x198 / 361x168 / 228x410 | Cabinets | 8 | UIListLayout, UIPadding 8, UIStroke 3 px magenta |
| Name row | top | 155.5x24 / 149x30 / 116x32 | Cab | 6 | UIListLayout H, icon 20 + label |
| Pie | left (land), left (port), centred (tablet) | 72 / 92 / 208 | Cab | 8 | `listWheel` (square, UIAspectRatio 1) |
| Cost stub | right | 75.5x28 / 88x30 / 88x30 | Cab | 4 | `UI.ticketStub` with size "micro" on land |
| Chips | grid (land), row (port, tablet) | 4 x 32 / 4 x 50 / 4 x 46 | Cab | 4 (land), 8+ (others) | UIGridLayout 2 x 2 (land); UIListLayout SpaceBetween |
| Button row | bottom | 155.5x44 / 345x44 / 212x52 | Cab | 8 | UIListLayout H, gap 8 |
| Lock badge (shut) | pie top-right | 24x24 | Pie | n/a | drawn icon, intended overlap |
States: idle open (Spin or goal bar), idle shut (Soon label), loading (Spin shows loading, other Spin buttons disabled, as today), long text ("Season 10" fits: 9 chars at 20 px is 90 px < 116 / 155), large numbers (cost is at most 3 digits; the balance is in the header). Error and empty do not exist in this list.
Intended overlaps: chip pips badge on the chip corner (`IntendedOverlap = "rarity pips badge on the chip corner"`, as today); goal fill under its label (as today); lock badge on the pie corner in the shut state (`IntendedOverlap = "lock badge on the pie corner"`). Nothing else.
No-overlap check:
| State x device | Arithmetic | Result |
| --- | --- | --- |
| Open, shut x landscape | 4 x 171.5 + 3 x 8 = 710 = body.w; 198 <= 215; inner 24+6+100+8+44 = 182 = 198 - 16; 72 + 8 + 75.5 = 155.5; 75.5 >= 68 | pass |
| Open, shut x portrait | cab 168 = 16 + 100 + 8 + 44; 4 x 168 + 24 = 696 > 612 (scroll, intended) | pass |
| Open, shut x tablet | 4 x 228 + 24 = 936 = body.w; 410 <= 564; 4 x 46 + 3 x 9.33 = 212 | pass |

**Spacing and centring** — Margin 12 round the panel (`WindowLayout.ContentInset`). Cabinet gap 8 (the list is dense by Daniel's rule: all four visible). Cabinet padding 8. Between rows 6, 8 (landscape), 12 (tablet). The cabinet row is centred in the body on both axes: landscape left and right margin 0 (710 = 710), top and bottom 8.5; tablet top and bottom 77. The pie is centred in its block (landscape: 14 above and below). Chip grid centred in its column (3.75 each side). What I cut: the landscape name and cost row (two items in 155 px) became a name row and a stub beside the chips; the "more" word in the narrow goal bar; the Odds icon in landscape.

**States**
| State | Look | Says |
| --- | --- | --- |
| Open, can afford | magenta trim, full colour pie and chips, coral Spin | Spin |
| Open, cannot afford | goal bar in the Spin slot (ticket and missing number) | number |
| Open, loading | Spin loading, other Spin disabled (as today) | none |
| Shut (today) | cabinet fill 50% transparent, trim 50%, pie and chips at 60%, lock badge on the pie, Odds works | Coming soon |
| Locked chips | when the pool misses a rarity that chip is a dim silhouette with its rarity ring and pips | none |
Shut text keeps 4.5:1: the `Soon` label uses `UI.Colors.Muted` on the panel fill (about 6:1, measured in the mockup colours; the reviewer must re-measure).

**Dismissal** — The window keeps its 44 px X (`UI.closeButton` via `UI.window`). No new surface is added. The X is disabled while a wheel turns (as today).

**Feedback map**
| Trigger | Visual | Sound | Motion | Reduced motion |
| --- | --- | --- | --- | --- |
| Tap Spin | button pop 0.94 over 0.08 s, loading state | as today (`BrickPop`) | 0.08 s | no pop, state change only |
| Tap Odds or the pie (shut or open) | button pop, opens Prizes & odds list | `BrickPop` | 0.08 s | none |
| Tap the shut slot | label does a 1.04 bump (like the goal bar) | `Denied` at 0.3 volume | 0.15 s | none |
| Season opens (later) | trim stays, Spin appears, no fanfare | none | none | none |
Nothing animates while idle. The prize shimmer on chips is today's, paused while a wheel spins, and off in reduced motion.

**Reward moment** — None in this card. The spin, the reveal and the goal bar are the same as the other wheels.

**Copy** (exact)
- Name: "Season 1" (the `Config.Season.name` less " Wheel").
- Shut slot: "Coming soon" (two lines of 16 px on landscape: "Coming" / "soon").
- Buttons: "Spin", "Odds". Cost: the number only.
- No date, no "limited", no "last chance", no "ends".

**Text budget**
| Surface | Words visible | Limit | Replaced by a picture |
| --- | --- | --- | --- |
| List, landscape, shut | title 2 ("Prize Wheels") + Spin 2 + Odds 4 + Coming soon 2 = 10 (item names, numbers not counted) | 20 | cost, rarity, prizes: stub, chips, pie |
| List, landscape, open (balance 120) | 2 + Spin 3 + Odds 4 = 9 | 20 | goal bar: ticket and number |
| List, portrait, shut | title "Wheels" 1 + Spin 2 + Odds 4 + Coming soon 2 = 9 | 20 | same |
| List, tablet, shut | 2 + 2 + 4 + 2 = 10 | 20 | same |
Sizes in use per surface: 16, 20, 24 or 28 (Spin). Three sizes at most on a cabinet (16 percent and Odds, 20 name and stub, 24 Spin).

**Immersion** — Hero: the pie, a lit cabinet with a neon rim. The season rim is magenta, the other three are cyan, purple and gold, so the row reads as four machines in a row. Information lives in the pie and the chips first; words come second. The shut cabinet is dimmed like a machine with the power off, with a lock badge. Nothing moves when idle. Cover-the-words test: you see four machines, three lit and one dark with a lock, and you can tap the pie or Odds to look. Arcade materials: neon trim, rim, gloss, chunky coral button with lip.
World piece (pending Q1, option B): a plinth in the Prize Hall with a neon sign "Season 1". It uses the `prizeHall` look: plum floor, coral and peach neon, honey as peach tinted toward Sun, no cream (`docs/venue-aesthetic-map.md`, `src/shared/ZoneAesthetics.luau`). The season magenta shows only as a small Pink gem on the plinth (Pink is allowed in warm rooms). The sign is a tube frame with a sparkle icon, one word and a number. Shut: tubes unlit, the pie on the plinth dim. Taps or prompts on it open the same Prize Wheels list. The mockup panel is marked "pending Q1".

**Checks**
- Accessibility: text at least 16 px; targets at least 44 (chips on landscape are pictures, see Difference 4); colour is not the only signal (lock badge, the star, the word Coming soon); reduced-motion version listed. No chat needed. Pass.
- Ethics (player-motivation): Pass. No countdown, no date, no limited or last chance words, no loss framing. Odds stay one tap away, shut or open. The wheel costs tickets only, never Robux. The plus is unchanged (list view only).
- Usability rubric: U1 pass (four machines, one dark). U2 pass (one coral Spin per cabinet). U3 pass (Spin, Odds, Coming soon). U4 pass (Spin and Odds 44+; chips pictures on landscape only). U5 pass (no scroll on two devices; portrait scrolls with a peek). U6 pass (pop 0.08 s). U7 pass (states table). U8 pass (X). U9 pass (4 words new). U10 pass. U11 pass (cost in the stub; odds one tap). U12 not needed (a wheel spin shows its cost; unchanged).
- Look: S1 tokens only (new `UI.Colors.Season`). S2 kit parts. S3 matches `WheelMenu.openList` list at the same device and `docs/ui/wheel-engaging.md`. S4 no emoji; drawn icons. S5 pass. S6 pass. S7 pass (to be measured). S8 pass.

**Quality score**
| # | Line | Score | Note |
| --- | --- | --- | --- |
| 1 | Clarity | 4 | four machines, one primary action each |
| 2 | Feedback | 4 | as the other wheels |
| 3 | Reward moments | 4 | not in scope; the goal bar gives the next goal |
| 4 | Visual appeal and consistency | 4 | landscape pie shrinks from 96 to 72, a cost; row stays equal |
| 5 | Motivation without manipulation | 5 | no countdown or loss framing |
| 6 | Mobile and access | 4 | chips are pictures on landscape |
| 7 | Polish and cost | 4 | one more cabinet, about 40 more instances |
| 8 | Immersion | 4 | lit cabinets, a dark one |
| 9 | Text load | 5 | 9 to 10 words |
| 10 | Fun and delight | 4 | the dark cabinet with a lock gives a reason to come back |
A child would tap it to see what is behind the dark machine.

**Design review lens** (applied to the mockup; findings and fixes)
- Finding 1: the first idea, chips at 44 px taps beside a pie, needed 200 px of 155.5. Fixed by pictures on landscape and a 72 px pie.
- Finding 2: "N more" cannot fit an 83.5 px slot; number only on landscape.
- Finding 3: on tablet a 240 px pie does not fit 212; pie 208 and chip discs 42.
- Finding 4: the season trim must not be coral (the Spin colour) or gold. Magenta wins by 46 degrees or more.
- Finding 5: the shut cabinet could look broken at half transparency. A lock badge and the word make it read as "closed on purpose".
- Finding 6: plinth uses the Prize Hall neon, not the season magenta, so the world stays in its zone palette.

**New tokens/components** (the main session adds them)
- `UI.Colors.Season = Palette.Magenta` (add `Season` to the UI section of `docs/venue-palette.md`; the spec checks the hue gap).
- `WheelLayout.Sizes` four-cabinet values: `short.pie4 = 72`, `short.disc4 = 32`, `short.odds4 = 64`, `short.cabW4`; `wide.pie4 = 208`, `wide.disc4 = 42`, `wide.chipW4 = 46`, `wide.odds4 = 88`, `wide.name4 = 20`; `WheelLayout.MicroStub = { w = 76, h = 28 }`; `WheelLayout.Cabinets = 4`.
- `TIER_TRIM.season = UI.Colors.Season`; `TIER_OF.Season = "season"`.
- `WheelLayout.goalLabel`: return the number alone when "N more" does not fit at 16 px.
- Drawn icons: `lock`, `star` (if not in `DrawnIcons`).
- Layout: `WheelLayout._list` takes the cabinet count from the list; the portrait list becomes a vertical `ScrollingFrame`.

**Acceptance criteria**
- [ ] Four cabinets, Season last, on phone landscape and tablet with no scroll; portrait scrolls vertically only. Measured on all three devices.
- [ ] The numbers above hold (spec in `tests/specs/wheellayout.spec.luau`).
- [ ] Shut state (today): no Spin, no goal bar; pie, four chips and Odds visible; Soon label; 50% fill.
- [ ] Spin and Odds at least 44x44; all text at least 16 px; zero unintended overlaps (overlap audit, each state, three devices).
- [ ] `UI.Colors.Season` hue gap at least 40 degrees to the nine colours listed.
- [ ] No date, timer, "limited", "last chance" or "ends" anywhere.
- [ ] Press feedback within 0.1 s; reduced motion respected.
- [ ] Odds opens the season "Prizes & odds" list while the season is shut.

**Open questions for Daniel**
1. Q1: build the Prize Hall plinth and sign (option B), or the list only (option A)? The mockup panel is marked pending.
2. On phone landscape the four chips are not taps (they are pictures). Accept, or keep taps and drop the pie to 51 px?
3. The pie on phone landscape shrinks from 96 to 72 to fit four cabinets. Accept?
4. Season colour: magenta. Accept, or pick lime?

**Mockup** — docs/ui/season-wheel-cabinet.html
