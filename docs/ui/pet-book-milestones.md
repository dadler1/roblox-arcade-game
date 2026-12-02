## UI brief: Pet Book milestones (a rack of four ticket stubs in the Pet Book)
Card: pet-book-milestones (R-0084, builds on `docs/ui/pet-book.md`, R-0070) · Trends brief: current (last run 2026-11-01, review by 2026-12-31, today 2026-12-01; not stale)
Rules named (`docs/ui/principles.md` ids in `hangout-ui-style`): P01 real state in the shot, P06 full frame on screen, P10 each number has a meaning, P11 no large empty band, P12 glyph centred in its shape, P15 true claim. Quality lessons applied: 2026-11-04 Style menu rail (no sideways scroll, shortest device first); 2026-11-02 no overlap, centred, spaced 4/8/12/16/24; 2026-11-03 siblings are one set (sibling table below); 2026-11-04 tick is a sticker (tick has an Ink outline); 2026-11-25 right state in every shot, glyph centred, no oversized panel; 2026-11-01 top-Roblox bar.
Trend that changed the design: trends brief says "no countdown or loss framing", "a count, not a gap". So the meter fills toward the next goal (7 of 10), not toward 147, and a "still to come" stub is a dark slot, never a lock or a "behind" mark.

**Mockup status.** `docs/ui/pet-book-milestones.html` is written. I could not render it (no browser or screenshot tool in this session). The page measures its own layout: green PASS and red FAIL lines under each frame (rects against the numbers below). The main session must render the PNGs (`#only=<frame-id>`, ids in "Mockup") and read the audit lines before the reviewer starts.

## Spec conflicts and decisions (read first)
1. **Two full card rows hold, the 10-card figure does not.** At 750x323 usable the Pet Book grid is 448x240 after the rack: 2 compact rows = 2 x 112 + 8 = 232 of 240. Cards per row go from 5 to 4, so 8 cards show, not 10. What gave way: one column (landscape 5 to 4, tablet 6 to 5) and, on portrait, 120 px of grid (3 full rows become 2 full rows plus a 105 px peek). I chose a rack in the right column over a strip because a strip costs 52 to 60 px of height, and the landscape grid has 8 px to spare. Fallback if the PO wants 10 cards: header goal chip that opens a tray (not drawn, one extra tap, goals not always visible).
2. **The header cannot hold the full next-goal line on a phone held sideways.** The title row is 564 px wide: tab 160 + chip 150 + pill + X 44 + gaps 24. With the widest pill ("100 of 147" plus the new ticket cell, 176 px) 14 px remain. "pets needed + progress + reward" needs about 110 px. What I did: the header keeps the pill, the pill gets a **ticket cell** (the prize at the end of the meter), and the meter fills toward the next goal. The readout "7/10" with its reward is the **next stub** (cyan rim), which sits directly under the header in the same column. The words and numbers of the spec are all on screen; the place differs. Option for the PO: show the Hide aura chip as an icon only (portrait already does) and free 106 px for a header chip. I do not recommend it (U3, the chip loses its word).
3. **The HUD ticket balance is under the book.** `Hud` has DisplayOrder 0, `Menus` has 5, and the panel covers the readout corner. So "ticket flows into the HUD balance" is shown as three tickets flying to the panel's top-left corner (where the readout sits) and the existing ticket toast "+60" (Toasts layer, DisplayOrder 20) popping there; the balance counts up behind. The builder checks this and tells the PO if the readout is visible. No balance is drawn in the book.
4. **One badge, two causes on the Pets door.** The "!" already exists for a new pet (R-0052, `Menus.styleOpened` clears it). Rule: the badge shows while `newPet or anyGoalReady`. Opening the book clears only the new-pet cause; the goal cause stays until the last ready goal is claimed.
5. **Real usable height is 323, not 381.** The old pet-book brief used a 365 px panel. `StyleMenuLayout.resolve(750, 323)` gives panel 720x316, content 696x292, title row 44, grid 240, compact card 112 (not 136). All numbers below come from that code.
6. **The rack stays after all four are claimed** (four tick stubs, a small trophy shelf), so the layout never jumps. It costs one column for good on a phone held sideways. Option: collapse to 5 columns on the next open. I recommend keeping it. PO to choose.

## Token plan (written before the mockup)
- Colour: Wall `#1a1430` panel, Trim `#2c2446` stub and card faces, Violet `#503e82` strokes, Ink `#0b0914` outlines, Pink `#ff78be` window trim (unchanged), **Cyan `#3ce6ff` means "progress toward the next goal" only** (pill meter, next stub rim and underline; the worn pet's cyan rim stays: both mean "this is lit"), **Gold `#ffc83c` means tickets only** (ticket icon and reward number; dim `#c09a4a` when not claimable), **Coral `#ff705c` the one go action** (Claim), Good green `#5ac878` a claimed tick, Badge red `#e8453c` the door "!". All are existing palette tokens (`Accent` is the gold, `Primary` is coral, `Good`, `Cyan`); no new colour.
- Type: one heavy rounded family (`UI.Font`) at 16 (stub progress, medallion number, card names), 20 (reward numbers, Claim, pill), 26 (title tab). Same 3 sizes as the Pet Book; nothing below 16.
- Layout: left rail unchanged; right column = header row, then cards (left) and the rack (right). The rack is aligned to the card rows. Content is left aligned; stubs are centred as one group inside themselves.
- Principles: (1) the goals are a ticket rack from the arcade prize counter: four stubs, and the ticket in the pill is the same ticket; (2) one lit object at a time: the cyan next stub, then the coral Claim; (3) every goal reads without words: paw number, ticket number, tick.
- Plan check (anti-default): first plan was a four-dot progress track under the pill with "Claim" buttons in a pop-up list. Changed: dots carry no reward (U10), the pop-up hides the goals and needs a tap, and it is the generic web "stepper". The rack is specific: ticket silhouette (side notches), medallion, aligned to the card rows.

**Player goal & moment** - A 9 to 15 year old opens the Pets door ("!" on it) to see what they get for their pets. In 10 seconds: see four stubs, one is coral "Claim 30", tap it, see tickets fly, see the tick. For a player at 7 pets: see one lit stub "7/10" with a ticket "30", and a meter that nearly fills: "3 more pets and a prize."

**Trend & benchmark** (ratings as `market-researcher`: H official, M credible third party, L community or hypothesis; all three are L, treat as hypotheses)
- Pattern 1: index with a pending-reward button and a "Claim All" button (a Roblox pet game's index, L: allthings.how guide, search summary). Does well: one tap pays everything. Ours is better for kids: each goal is its own visible stub, so the player sees which prize is which and gets four small payoffs, not one. Spec forbids Claim-all, which keeps the moments separate.
- Pattern 2: per-count achievements with a claimable reward each (a Roblox pet game's achievement list, L: community wiki). Does well: clear count goals. Ours is better: the goals are in the book itself, beside the pets that earn them, and not in a separate list.
- Pattern 3: a visible prize ladder with the next prize lit (collection and loyalty ladders in mobile games, L: hypothesis, not checked against one screen). Does well: the next step is the only bright thing. Ours: the next stub has the cyan rim and the pill meter fills to it, so the eye goes pill, then stub.
- Reference patterns used (`docs/ui/references/README.md`): 1 colour has a meaning (cyan progress, gold tickets, coral go, green done), 2 chunky (3 px Ink outline, thick lip on Claim), 4 blocks with big art (stub with medallion and ticket), 5 tilted tag (the refusal tag, -4 degrees), 6 the price is part of the button (the ticket and its number sit inside the Claim stub), 7 HUD buttons are stickers (the Pets door and its badge), 8 tight even spacing (8 px gaps). Reference files: `top-game-1.png`, `top-game-3.png`.
- Sources: https://allthings.how/steal-an-egg-how-to-get-rewards-from-the-pet-index/ , https://bloxodes.com/wiki/pet-simulator-99/achievements , https://progameguides.com/roblox/how-to-get-index-tokens-in-pet-simulator-99-roblox/ (all L).

**Sibling table** (sources: `StyleMenuLayout.luau`, `Menus.openCustomize` lines 377 to 530, `Config.Doors` lines 480 to 553, `Door.luau`, `CloseLayout`). Sizes in px, phone landscape / portrait / tablet.
| element | landscape 750x323 | portrait 401x720 | tablet 1375x974 | label and baseline | icon | corner and outline | source |
|---|---|---|---|---|---|---|---|
| title tab | h 38 at y 4, about 160 wide, -2 deg, x 132 | same, x 0 | same, x 0 | "Pet Book" 26 | book and paw 26 | 12, 3 px Ink | `window()` |
| Hide aura chip | 150x44 | 44x44 icon only | 150x44 | "Hide aura" 20 centred | eyeOff 22 | 16, 3 px Ink | Menus 421 |
| count pill (changed) | h 44, 158 to 176 wide (was 112 to 138) | 221x44 in the count row | h 44, same widths | "N of T" 20 | star 20, ticket 22 | 999, 2 px Violet | Menus 472 |
| Close X | 44x44, right 0 | same | same | none | cross | round, red | `UI.closeButton` |
| rail button | 124x56, gap 3 | 116x101, gap 13 | 127x104, gap 16 | name 16, count 16 | gem or heart 28 (32 stacked) | 12, 2 px Violet | Menus 531 |
| card | 104x112 | 102x136 | 101x136 | name 16, 2 lines | art 52 (76) | 12, 2 px rarity rim | Menus 383 |
| **stub (new)** | **108x52** (4, gap 8) | **106.5x52** (2x2, gap 8) | **108x136** (4, gap 8) | reward 20, progress 16, Claim 20 | medallion 32 (44), ticket 18 (22) | 12, 2 px Violet (3 px Ink on Claim) | new |
| Pets door | 56x64, art 44, word 16 | same | 80x92, art 64, word 20 | "Pets" | pet face sticker | none (sticker) | `Config.Doors.Phone` |
| door badge | 24x24 top-right of the art | 24 | 28 | "!" 18 | none | round, 2 px Ink | `Door.luau` 106 |
| Emotes, Help doors | 56x64 | 56x64 | 80x92 | one word, one baseline with Pets | sticker | none | `Config.Doors` |
| Gift door | 72x86 (big) | same | 104x124 | "Gift" 20 | box sticker | none | `Config.Doors` |
| ticket readout | 136x44 and a 44 plus | same | same | number 20 | ticket 26 | 999, 2 px gold | `Config.Doors` comment |
Differences, each with a reason:
- Pill 44 high, same as the chip and the X (kept). Pill is 46 px wider: the ticket cell (22 px icon, divider, gaps). Reason: the prize at the end of the meter is a picture, not a sentence (text budget).
- Stub 108 wide vs card 104: it fills the 108 px that is left in the column after the 4 columns, 8 px gap and 8 px scroll bar. 4 px (4 percent), inside the 10 percent rule.
- Stub 52 high on a phone held sideways = half a card row (52 + 8 + 52 = 112), so two stubs share one card row and the rack ends where the grid ends. On a tablet a stub is 136 = a whole card row; all four rows line up.
- Claim is the whole stub on a phone (108x52, a 44 px target with room) and a 92x44 button inside the stub on a tablet (the stub is a card there).
- The door badge is the existing 24 px (28 tablet) red "!" of the Gift door; I add no new badge.

**Numbers that must hold** (the reviewer turns each into a check; coordinates are in the content box, origin at the content's top-left, 12 px inside the panel)
1. 750x323: panel 720x316, content 696x292; grid viewport (132, 52) 448x240; 4 columns of 104 (tolerance 1), card 104x112, gap 8; two whole rows (2 x 112 + 8 = 232 of 240) visible, 8 cards at least.
2. 750x323: rack at (588, 52), 108 wide; 4 stubs 108x52 (tolerance 1), gap 8, tops at y 52, 112, 172, 232. Stub 1 top = card row 1 top; stub 2 bottom = row 1 bottom; stub 3 top = row 2 top; stub 4 bottom = row 2 bottom (tolerance 1). Gap grid to rack 8.
3. Header, any device: X, chip and pill are 44 high with equal centre y (tolerance 1); gaps chip to pill 8 and pill to X 8; tab to chip at least 8. Widest pill ("100 of 147" with the ticket cell) at most 176 wide.
4. 401x720: pill 221x44 fills the count row at (124, 52); rack is 2 x 2, stubs 106.5x52, gap 8, at y 104 and 164; grid (124, 224) 221x385; 2 columns of 102; two whole card rows (280) fit in 385.
5. 1375x974: rack at (688, 52), 4 stubs 108x136 at y 52, 196, 340, 484 (pitch 144); grid (135, 52) 545x584; 5 columns of 101 (at least 96); 4 whole rows (568 of 584) and each stub top = a card row top (tolerance 1).
6. Pill meter fill = min(1, owned / next target) of the track while any goal is unclaimed; = owned / total after the last claim; 100 percent whenever a goal is ready. The ticket cell is present only while a goal is unclaimed.
7. Exactly 4 stubs always; states are `done`, `ready`, `next` (the first goal that is neither done nor ready) and `later`. At most one `next`. Up to 4 `ready` at once.
8. Pets door badge 24x24 (28 on a tablet), the same as the Gift door's; door size 56x64 (80x92) and the word baseline unchanged; badge visible exactly while a goal is ready or a new pet is unseen.
9. Text 16 px at least; at most 3 sizes (16, 20, 26); words added at most 20 (design: 7).
Where possible these live in `StyleMenuLayout` (a `rack` block: `x, y, w, stubH, kind`) so `stylemenulayout.spec` asserts 1 to 5, and a pure `PetMilestones` module (`state(owned, claimed)`) so a spec asserts 6 to 7.

**Layout** (all three from `StyleMenuLayout.resolve`, the Pet Book path, plus the rack)
- Phone landscape 750x323 (binding). Panel 720x316 (0.96 x 0.98), margin 12, content 696x292. Rail 124 wide, 5 buttons of 56, gap 3. Right column x 132, 564 wide: title row 44 (tab left, chip + pill right, X at the corner), 8 gap, then the body 240 high: cards viewport 448 wide (4 x 104 + 3 x 8 + 8 scroll bar), 8 gap, rack 108 wide. The one primary action on the screen is "Claim" (coral); Hide aura stays secondary. The empty Mine state is unchanged.
- Portrait 401x720. Panel 369x633, content 345x609, title row 52 (tab left, chip icon, X). Rail 116 wide beside the body (buttons 101, gap 13, icon above words). Column x 124, 221 wide: count row 44 (pill), 8, rack 2x2 (112), 8, grid 385.
- Tablet 1375x974. Panel 820x660 (cap), content 796x636, title row 52, rail 127 (buttons 104, gap 16), column x 135, 661 wide: grid 545x584 (5 columns of 101), 8, rack 108x568.
- Kit parts: `window()` panel and tab, `UI.chunkyButton` (Hide aura, Claim on tablet), `UI.closeButton`, `UI.candy` on the stub (Claim), `UI.stroke`, `UI.corner`, `Icons`/`DrawnIcons`.

**Layout map** (landscape; portrait and tablet differ only where noted)
| region | anchor | size | parent | min gap | built with |
|---|---|---|---|---|---|
| title tab | top-left of the column | about 160x38 | content | 8 to chip | `window()` tab, `titleInset` |
| HeaderRight (chip, pill) | top-right, 52 from the right edge | auto x 44 | content | 8 inside | UIListLayout horizontal, right aligned, AutomaticSize X |
| Close X | top-right | 44x44 | content | 8 to the pill | `UI.closeButton` |
| rail | left, full body | 124x292 | content | 8 to the column | UIListLayout vertical |
| cards viewport | body, left | 448x240 | content | 8 to the rack | ScrollingFrame, UIGridLayout `CellSize 104x112`, `CellPadding 8` |
| rack | body, right (x 588) | 108x232 | content | 8 to the viewport | Frame with UIListLayout vertical, `Padding 8`; four stub Frames `UDim2.new(1,0,0,52)` |
| stub | in the rack | 108x52 | rack | 8 | UIListLayout (horizontal) inside: medallion 32, text column |
| stub text column | right of the medallion | fills 60 | stub | 4 | UIListLayout vertical: reward row 22, line 2 (20 or 22) |
Portrait: count row (221x44, UIListLayout centred) then the rack (UIGridLayout, `CellSize 106.5x52`, `CellPadding 8`) then the viewport. Tablet: the stub is a vertical UIListLayout: medallion 44, reward row 24, zone 44 (Claim button 92x44, or progress text and bar, or empty), padding 8.
Stub instance budget at most 14 (frame, corner, stroke, 2 notches, medallion, paw image, number, ticket image, reward text, line 2 text, bar track and fill); 4 stubs = 56, plus the pill ticket cell 2. Notches are two small circles (`IntendedOverlap`).
- **Intended overlaps** (layer, covers, why, string): (a) `gem and status mark on art corner` (existing); (b) `source tag over card` (existing); (c) `range chip over grid`, `fade over grid edge` (existing); (d) `ticket notch on stub edge`: two 10 px circles in Wall colour on the stub's side edges, make the ticket silhouette; (e) `refusal tag over stub`: the tilted cream tag over its stub for 2 s, may overhang up to 7 px each side onto the gap, no input; (f) `reward toast over panel corner`: the existing ticket toast, 1.6 s, `Active = false`; (g) `claim tickets in flight`: three 24 px tickets above everything for 0.6 s, `Active = false`. Everything else: none.
- **No-overlap check** (state x device, arithmetic): Landscape: 52 + 8... column height 44 + 8 + 240 = 292 = content height, pass; width 124 + 8 + 448 + 8 + 108 = 696, pass; rack 4 x 52 + 3 x 8 = 232 of 240, pass; title row 160 + 14 spare + 176 + 8 + 150 ... = tab 160, gap at least 8, chip 150, 8, pill 176, 8, X 44 (outside HeaderRight by its 52 inset) = 160 + 14 + 150 + 8 + 176 + 52 = 560 of 564, pass at the widest pill. Portrait: 44 + 8 + 112 + 8 + 385 = 557 = body height (609 - 52), pass; width 116 + 8 + 221 = 345, pass; stubs 106.5 + 8 + 106.5 = 221, pass. Tablet: width 127 + 8 + 545 + 8 + 108 = 796, pass; height 4 x 136 + 3 x 8 = 568 of 584, pass; title row 160 + 376 = 536 of 796, pass. States: loading (stub placeholders, same boxes), none, one, several, four ready, pending, refused, all claimed, big numbers ("100 of 147", reward "200", "99/100"), reduced motion: all keep the same boxes, pass.

**Spacing and centring** - Margin 12 round the panel; 8 between cards, between stubs, between the viewport and the rack, between title-row parts; 4 between a stub's medallion and text and inside the pill; 16 not used (no block-to-button case). Centres: medallion centred vertically in its stub (y 10 to 42 of 52, tolerance 1); with one line (still to come, claimed) the reward row is centred vertically in the stub, with two lines (next, ready, pending) the pair is centred; pill star, number and ticket cell are one centred row; the portrait pill is centred in its 221 px row; rack top = grid top, rack bottom = grid bottom minus 8 on a phone held sideways (same 8 px spare as the card rows). Cut to balance: no title word over the rack, no "Goals" label, no progress bar in the later stubs.

**States** (all in the mockup)
- Loading (no profile push yet): no pill, rail counts as grey bars, stubs and cards grey with the shimmer, no numbers, no tap. Frame `land-loading`.
- None ready (7 pets): stub 1 is `next` (cyan rim, "7/10", underline), stubs 2 to 4 are `later`; pill meter at 70 percent; no "!" on the door. `land-none`.
- One ready (10): stub 1 coral "Claim" with ticket 30; the others `later`; pill meter full, ticket cell lit; door "!". `land-one`.
- Several (52, first claimed): tick, coral, coral, next "52/100". `land-several`. Four ready (100): four coral stubs, widest pill. `land-four`.
- Claim pending: that stub dims to 82 percent, the word becomes a spinner, no second tap on it; the other ready stubs stay tappable (one request at a time per goal, server idempotent). Up to `Config.PetBook.ClaimTimeout` (3 s), then it returns to ready. `land-pending`.
- Refused: the stub returns to ready at once (0.1 s), a tilted cream tag over it says the reason for 2 s. `land-refused`. A claim that the server says was already paid just shows the tick (no tag).
- Claimed: the stub becomes done (green rim, tick sticker, dim ticket), pill meter and ticket cell update. `land-celebrate`.
- All claimed (4 ticks): the pill shows "N of T" with the meter at N/T and no ticket cell; no next stub; door "!" gone. `land-all`.
- Locked: none (a later stub is a dark slot, not a lock). Empty: the existing Mine empty state; the rack still shows.

**Dismissal** - X on the panel, `UI.closeButton`, 44 px, right 0 of the title row, unchanged. No new surface to close: no pop-up, no tray. The claim toast clears itself (4 s notice, no action). Exceptions: none.

**Feedback map**
| trigger | visual | sound (`Sfx`) | motion and timing | reduced motion |
|---|---|---|---|---|
| tap a ready stub (Claim) | press squash, then the pending look (dim 82 percent, spinner) | `BrickPop` | 0.94 over 0.08 s; pending shows at once (at most 0.1 s) | no squash tween; pending look at once |
| server says yes (within `ClaimTimeout` 3 s) | medallion stamps into a tick, stub turns done, pill ticket cell pops, three tickets fly to the top-left corner (the HUD readout), toast "+60" there, balance counts up behind | `Collect` | stamp 0.25 s `Back` `Out`; tickets 0.6 s with 0.08 s stagger; toast 1.6 s; count-up 0.4 s | no flight, no stamp tween, no count-up; the tick, the toast and the sound stay |
| server says no | stub returns to ready, cream tag with the reason | `Denied` at volume 0.4 (a soft one, not the buzz) | tag in 0.1 s, out after 2 s | tag shows and hides at once |
| no answer in 3 s | stub returns to ready, tag "Try again" | none | as above | as above |
| a goal becomes ready (pets reach the target while the book is open or closed) | stub turns coral, pill meter full, ticket cell lit; the Pets door shows "!" | `Point` once | stub flashes once 0.2 s; the door hops once and the badge pops 0.25 s (the existing Gift door hop) | no flash, no hop; the state change is instant |
| tap a `next` or `later` stub | nothing (not a button) | none | none | none |
| open and close | panel pop 0.15 s | none | unchanged | none |
Nothing animates when idle: the coral glow is a still glow, the lit ticket is a still glow. The loading shimmer plays only while loading. No flashing above 3 Hz.

**Reward moment** - Anticipation: the cyan meter creeps toward the pill's ticket and the next stub shows "7/10" with its ticket; at the target the stub turns coral. Payoff: tap, the stub stamps a tick, three gold tickets fly to the corner, "+60", a coin sound. Next goal: the next stub lights cyan at once with its own "52/100" and ticket (so the player sees the next step in the same second); after the last claim the pill is "N of T" again. Proportionate: 0.6 s flight, no full screen, no confetti, the player stays in the book. Honest: reward numbers are the Config values, shown before the tap (the number on the stub is the number paid, U11).

**Copy** (exact; every string is a Config key; ASD-STE100: short, active, no "may" or "should"; no "behind", "only", "left", "hurry", no time unit, no "new", "limited", "soon", price, Robux or timer)
`Config.PetBook.MilestoneWords`:
- `claim = "Claim"` (the button word on a ready stub)
- `refusedFew = "Need more pets"` (the server says the pet count is not reached)
- `refusedBusy = "Try again"` (any other refusal, or no answer in 3 s)
`Config.PetBook.MilestoneToast = "+%d"` (the reward toast; the ticket icon carries the unit).
Not words (numbers and pictures): the goal number in the medallion (10, 25, 50, 100), the reward next to the ticket (30, 60, 100, 200), the progress "7/10" (same "owned/total" form as the rail), the tick, the "!" on the door. Window title "Pet Book", door word "Pets", header "N of T" and "Hide aura" are unchanged.
`Config.PetBook.Milestones = { {id="m10", pets=10, tickets=30}, {id="m25", pets=25, tickets=60}, {id="m50", pets=50, tickets=100}, {id="m100", pets=100, tickets=200} }` (economy-analyst may change the numbers; no goal at the full count), `ClaimTimeout = 3`, `RefusedSeconds = 2`, `FlightSeconds = 0.6`, `FlightStagger = 0.08`, `FlightCount = 3`, `ToastSeconds = 1.6`, `StampSeconds = 0.25`, `PendingTransparency = 0.18` (same 82 percent as `DimPending`).

**Text budget** (limit: 20 words per panel, 3 per title, 1 per button; pet names and numbers do not count; "N of T" counts "of")
| surface and state | words visible | added by this card | limit | replaced by a picture |
|---|---|---|---|---|
| landscape, none ready | 10 (Pet Book 2, Hide aura 2, of 1, rail 5) | 0 | 20 | goals by paw number, ticket number, tick |
| landscape, one ready | 11 | 1 (Claim) | 20 | |
| landscape, several (frame `land-several`) | 12 | 2 | 20 | |
| landscape, four ready (worst, `land-four`) | 14 | 4 | 20 | |
| landscape, refused (`land-refused`) | 14 (2 Claim + Try again 2 on top of 10) | 4 | 20 | |
| landscape, refused with the longest reason | 15 ("Need more pets" 3 + 2 Claim) | 5 | 20 | |
| all claimed, loading | 10 | 0 | 20 | |
| portrait and tablet | same as landscape (the chip loses "Hide aura" on portrait: 8 to 12) | same | 20 | |
HUD at rest: one word under each door; the Pets door still has one word ("Pets"); the "!" is a mark, not a word. The mockup shows each frame's own count in the corner.

**Immersion** - Hero: the rack of ticket stubs, the arcade prize counter in miniature, beside the sticker album of pets. In the world first: the Pets door "!" on the HUD tells the player a prize waits before the book opens; the pets are what earn it. What moves: only answers to taps and one flash when a goal becomes ready. Cover-the-words test: you see a rack of four tickets with paw numbers 10, 25, 50, 100, gold ticket numbers, one coral lit stub and ticks: it reads "collect this many pets, get this many tickets". Materials: cabinet panel, Ink outlines, a coral candy Claim with a thick lip and gloss, ticket notches, gold ticket art.

**Checks**
- Accessibility: text at least 16 px; contrast (computed): gold `#ffc83c` on Trim `#2c2446` about 9.4:1, on the next face about 7.5:1; dim gold `#c09a4a` on Trim about 5.5:1; Mist on Trim about 6.1:1; Text on Ink 17:1; Ink on the cream tag 15:1; the white Claim word has a 4 px Ink outline (the kit's candy button; the outline carries the contrast); cyan rim against the next face about 8.6:1 (non-text, needs 3:1). Colour is never the only signal: ready = the word "Claim" and a ticket-and-number, next = "7/10" and an underline, done = the tick shape, later = no mark. Reduced motion for every animation (feedback map). No chat needed.
- Ethics (`player-motivation`): fixed goals, one-time, a ready reward waits for ever (no timer, no expiry); no countdown, no "limited", no "behind" word or meter toward 147; the meter fills toward the next goal; no price, no Robux, no shop plus in the book (no balance shown); no comparison with other players; free to earn with pets the player already owns. No loss framing: a later stub is a neutral dark slot. Pass.
- Rubric `hangout-ui-style`: U1 pass (4 stubs with paw, ticket and tick read in 3 s). U2 pass (one coral action: Claim; chip stays secondary). U3 pass (Claim is a word; the stubs that are not buttons carry no button look). U4 pass (stub 108x52, tablet button 92x44, 8 px gaps; thumb: the rack is on the right edge, the left thumb zone is the rail's, the jump corner is outside a 316 px panel). U5 pass (nothing under the safe area). U6 pass (0.08 s squash and pending look). U7 pass (states). U8 pass (X, no new dead end; gamepad: the rack stubs are in the focus order after the cards). U9 pass (7 words added at most). U10 pass (numbers with a ticket, "7/10"). U11 pass (the reward is on the stub before the tap). U12 pass (a claim is free and final, nothing destructive). S1 tokens only (list below). S2 kit parts. S3 matches `pet-book.md` and `Menus.openCustomize` (same rail, chip, pill, X, tab). S4 no emoji; ticket, paw and tick are drawn. S5 neon rim, ticket rack. S6 `BrickPop`, `Collect`, press pop, reduced motion. S7 contrast above. S8 see the score.
- Design review lens (`docs/design-review-lens.md`): grounded (arcade prize counter), hero (the rack), type (one family, 16/20/26, no all caps), structure carries meaning (notch = ticket, rim colour = state), motion (one claim moment), copy (3 words), tokens first (above), one palette (existing tokens), floor (needs a render), generic defaults: finding, minor: a vertical list of equal boxes is a default; broken by the ticket silhouette, the medallion, the row alignment and the state colours. Same game (same rail, chip, pill, tab). Says what it does ("Claim"). Findings to check in the render: (a) "Claim" at 20 px in 62 px with the 4 px stroke (the audit reports clipped text); (b) tab to chip gap at the widest pill (computed 14 px); (c) the notches on the left edge of the rack against the 8 px scroll-bar gap; (d) the pending look at 82 percent on coral.

**Quality score** (1 to 5): Clarity 4 · Feedback 4 · Reward moments 4 · Visual appeal and consistency 4 · Motivation without manipulation 5 · Mobile and access 4 · Polish and cost 4 · Immersion 4 · Text load 5 · Fun and delight 4. Nothing under 4. Not 5 because the mockup is not yet rendered or compared with the build, the pet art is drawn stand-ins, and the header carries the meter but not the full next-goal line (conflict 2). Why a 10 year old taps it: a glowing coral ticket stub with a number on it is a prize you can grab, and the tickets fly.

## New tokens and components (the main session adds them; never inline)
- `Config.PetBook.Milestones`, `MilestoneWords`, `MilestoneToast`, `ClaimTimeout`, `RefusedSeconds`, `FlightSeconds`, `FlightStagger`, `FlightCount`, `ToastSeconds`, `StampSeconds` (values above).
- `StyleMenuLayout`: a `rack` block for the three devices (`x, y, w, stubH, kind = "col" | "two" | "row"`, and `columns` 4 / 2 / 5 with the viewport width 448 / 221 / 545, `countRow` unchanged); `tests/specs/stylemenulayout.spec.luau` asserts numbers 1 to 5.
- `PetMilestones` (pure, `src/shared`): `state(ownedCount, claimed) -> { {id, pets, tickets, status}... }` with `status` in `done | ready | next | later` and `meter(owned, goals, claimed, total)`; the door badge rule `anyReady`.
- Icons (one image each, `DrawnIcons` frames count every child): `ticket` (gold, two side notches, dashed tear line, 18 / 22 / 24 px; used on stubs, in the pill and in the toast), `paw` (a watermark in the medallion), `tick` with the Ink outline option (exists), `door_pets` (exists). `UI.candy` on the Claim stub; the ticket notch is two Wall-coloured circles.
- Door: `Doors` badge rule for the Pets door: `newPet or anyGoalReady` (the existing R-0052 flag plus one).

## Acceptance criteria [ui]
- [ ] UI1 [ui]. At 750x323 usable the cards viewport is 448x240 at (132, 52) in the content box, 4 columns of 104 (tolerance 1), cards 104x112, gap 8, and two whole rows (232 of 240) show: at least 8 cards fully visible. No sideways scroll.
- [ ] UI2 [ui]. At 750x323 the rack is at (588, 52), 108 wide, with 4 stubs of 108x52 (tolerance 1) at y 52, 112, 172, 232 and gap 8; stub 1 top and stub 2 bottom equal card row 1 top and bottom, stub 3 top and stub 4 bottom equal card row 2 top and bottom (tolerance 1); gap from the viewport to the rack is 8.
- [ ] UI3 [ui]. On all devices X, Hide aura chip (portrait: its icon) and the count pill are 44 high with equal centre y (tolerance 1); gaps chip to pill and pill to X are 8; tab to chip at least 8 at "100 of 147"; the widest pill is at most 176 wide; no overlap.
- [ ] UI4 [ui]. At 401x720 the pill is 221x44 in the count row at (124, 52); the rack is 2x2, stubs 106.5x52 (tolerance 1) at y 104 and 164, gap 8; the grid is 221x385 at (124, 224) with 2 columns of 102 and two whole rows visible.
- [ ] UI5 [ui]. At 1375x974 the rack is at (688, 52), 4 stubs 108x136 at y 52, 196, 340, 484; the grid is 545x584 at (135, 52), 5 columns of at least 96 (design 101); each stub top equals a card row top (tolerance 1); 4 whole rows show.
- [ ] UI6 [ui]. Pill meter fill equals min(1, owned / next target) of the track while any goal is unclaimed (tolerance 1 px), 100 percent while a goal is ready, owned / total after the last claim; the ticket cell exists only while a goal is unclaimed; the meter never shows owned / 147 while a goal remains.
- [ ] UI7 [ui]. Exactly 4 stubs on every state; a stub has one of `done`, `ready`, `next`, `later`; at most one `next`; up to 4 `ready`; `later` and `done` stubs are not tappable; a `ready` stub (phone) or its 92x44 button (tablet) is the only target.
- [ ] UI8 [ui]. Every tap target is at least 44 px on its short side and 8 px or more from its neighbours on three devices: stub 108x52 (phone), Claim button 92x44 (tablet), chip, X, rail button, card.
- [ ] UI9 [ui]. Text is 16 px or more everywhere, at most 3 sizes (16, 20, 26); added words at most 20 (design 7; worst frame 14 in total, 15 with the longest refusal); every string is read from `Config.PetBook.MilestoneWords`; none of "behind", "only", "left", "hurry", "limited", "new", "soon", "Robux" and no time unit appears in them.
- [ ] UI10 [ui]. Contrast: reward number and ticket gold on Trim at least 4.5:1 (design 9.4), dim gold on Trim at least 4.5:1 (design 5.5), Mist on Trim at least 4.5:1, refusal tag Ink on cream at least 4.5:1; cyan rim against the next face at least 3:1; colour is never the only signal (word "Claim", "7/10", the tick shape).
- [ ] UI11 [ui]. Claim feedback: the pressed look and the pending look appear within 0.1 s of the tap (`BrickPop`); pending waits at most `ClaimTimeout` (3 s); success plays `Collect`, the stamp 0.25 s, three tickets in 0.6 s with 0.08 s stagger, the toast "+N" for 1.6 s and a 0.4 s count-up of the HUD balance; refusal returns the stub to ready within 0.1 s with the tag for 2 s; there is no full-screen pop-up and the book stays open.
- [ ] UI12 [ui]. Reduced motion (`UI.reducedMotion()`): no squash tween, no stamp tween, no flight, no count-up, no door hop, no shimmer; state, tick, toast and sound remain.
- [ ] UI13 [ui]. The Pets door (56x64 phone, 80x92 tablet, word baseline unchanged) shows a 24 px (28 tablet) "!" badge exactly while a goal is ready or a new pet is unseen; opening the book clears only the new-pet cause; it clears when the last ready goal is claimed; its size equals the Gift door's badge.
- [ ] UI14 [ui]. No overlap except the declared list (a to g in "Layout map"); no clipped text (the audit shows "Claim" and "200" whole at 20 px in the 62 px column); nothing outside the safe area; nothing animates when idle.
- [ ] UI15 [ui]. Every state exists on three devices with the real state in the shot (P01): loading, none ready, one ready, several (with a done), four ready, pending, refused, claimed, all claimed; each stub at most 14 instances.
- [ ] UI16 [ui]. The built screen matches `docs/ui/pet-book-milestones-mockup-<device>.png` difference by difference (the main session renders the PNGs from `pet-book-milestones.html#only=<id>`).

## Mockup
`docs/ui/pet-book-milestones.html`. Frame ids: landscape 750x381 (usable 323): `land-none`, `land-one`, `land-several`, `land-four`, `land-pending`, `land-refused`, `land-celebrate` (claim pose frozen: tickets in flight and the toast), `land-all`, `land-loading`; portrait 401x778: `port-several`, `port-none`; tablet 1375x1032: `tab-several`, `tab-none`; HUD with the Pets door "!" among its siblings: `hud-land`, `hud-port`, `hud-tab`; plus a 2x strip of the seven stub states. The rack Claim stubs are live (click: pending, stamp, flight, toast; reduced motion honoured). The old pet-book mockup is untouched.

## Open questions for the PO
1. Rack versus tray (conflict 1): 8 cards visible and the goals always in view, or 10 cards and one tap to see the goals. I recommend the rack.
2. Next-goal line in the header (conflict 2): accept the pill meter plus the next stub, or make the Hide aura chip icon-only on phones.
3. Keep the four tick stubs after the last claim (conflict 6), or collapse to 5 columns on the next open.
4. Builder check: is the HUD ticket readout visible with the book open (conflict 3)? If yes, the flight should end on it.
