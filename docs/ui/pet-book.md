## UI brief: Pet Book (the Style menu becomes a pokedex for pets)
Card: pet-book (R-0070, ticket T4; builds on T3 `pets-only`, end state "Pets only") · Trends brief: current (last run 2026-11-01, review by 2026-12-31; not stale)
Rules named: P01 real state in the shot, P06 full frame, P10 each number has a meaning, P11 no large empty band, P12 glyph centred in its shape, P15 true claim. Lessons applied: 2026-11-04 Style menu rail (vertical rail, label, icon, count, last section remembered, nothing scrolls sideways; checked on phone landscape first), 2026-11-01 (top-Roblox bar, no prototype look), 2026-11-25 (right state in every shot, centred glyphs, no oversized panel), 2026-11-02 (no overlap, centred, spaced 4/8/12/16/24, empty state one line and one action), 2026-11-03 (siblings are one set, X on every surface), 2026-11-04 tooltips (no tooltip repeats a label).
Verified in `src/`: T3 is part built (`Catalog` has `retired`; `StyleMenuLayout.Categories = 1`). Not built: `PetBook.luau`, `Config.PetBook`, `AuraRules.petRate`, door word "Pets". `Menus.openCustomize` still has the chip row and the collection pill (36 px).

**Mockup status.** `docs/ui/pet-book.html` is written but I could not render it (no browser or screenshot tool in this session). The main session must render the PNGs (`#only=<frame-id>`, ids below) and check the open points in "Design review".

## Token plan (written before the mockup)
- Colour: Wall `#1a1430` panel, Trim `#2c2446` card face and rail button, Violet `#503e82` strokes, Ink `#0b0914` outlines and the dark shapes, Pink `#ff78be` this window's trim and the lit rail button, Cyan `#3ce6ff` worn only (rim, flame, number), Coral `#ff705c` the one primary (empty state), rarity colours on rims and gems only (card faces stay neutral, trends brief).
- Type: one heavy rounded family (`UI.Font`) at 16 (card names, counts, rail), 20 (header words, buttons, pill), 26 (title tab). Names wrap to 2 lines, never below 16.
- Layout: left rail of 5 labelled sections, one grid of fixed 136 px cards, one title row. Left aligned content; cards centred inside themselves.
- Principles: (1) the book is a sticker album: an owned pet is a bright sticker, a missing pet is a recessed slot with its rarity rim and gem; (2) one memorable moment, the white ring and spark on a new pet; everything else answers a tap and is still at rest; (3) the rarity shape (circle, diamond, hexagon, star) says the tier, colour never carries it alone.
- Plan check: the first plan used a chip row, a word on each dark card ("Wheels" x 10) and a 36 px count pill. Changed: no chips (spec), the word moved to a tap tag (text load), the pill grew to 44 (one row height). A grid of equal cards is the generic default; what is specific here is the album slot, the gem shapes and the new-pet ring.

**Player goal & moment** - A 9 to 15 year old with 12 pets taps "Pets" to see what exists, to wear a pet, and to see what is missing. In the first 10 seconds: read "12 of 58", see 12 bright pets and the dark gaps, tap a pet to wear it, and see the flame light.

**Trend & benchmark**
- Trend followed (trends brief, ui-designer): silhouette and rarity colour first, a count, no "new", "limited" or "last chance" tags, neutral card faces, no colour-coded themes. The new-pet highlight is a ring and a spark with no word (also `Config.Perks.BannedWords` bans "new").
- Pattern 1, index with dark silhouettes for undiscovered pets, sorted by rarity (Roblox pet games; a "show only unindexed" button and grid-size toggle were added to one of them after complaints about huge collections: M, developer update seen as a search summary). They do well: the gaps are the goal. Ours is better: each gap shows its honest source, there is no paid-spin button on a card, and the section counts are on the rail.
- Pattern 2, sticker album or monster dex: filled slots plus per-section "n/N" (L, genre hypothesis, not checked against one screen). Ours: the slot is recessed and the pet pops into it, so "filling a slot" is visible.
- Pattern 3, large lists on phones keep cards fixed in height and load pictures only for rows in view (L, common engineering practice). Ours: fixed 136 px, lazy icons for the view plus 1 row, a range chip while you scroll.
- Reference patterns used (`docs/ui/references/README.md`): 1 colour has a meaning (coral go, pink lit tab, red X, cyan worn), 2 chunky (3 px Ink outline, thick lip, outlined type), 3 the title is an object (tilted tab with a book-and-paw icon), 4 cards are blocks with big art, 5 tilted tags (the source tag, -4 degrees), 8 tight even spacing. Reference files: `top-game-1.png` and `top-game-3.png` (windows).

**Sibling table** (neighbours in this window; sources `StyleMenuLayout`, `Menus.openCustomize` lines 437 to 660, `CloseLayout`, `Config.Aura.HideChip`)
| element | phone landscape 750x381 | portrait 401x778 | tablet 1375x1032 | label and baseline | icon | corner and outline | source |
|---|---|---|---|---|---|---|---|
| title tab | h 38 at y 4, about 160 wide, -2 deg | same, at x 0 | same, at x 0 | "Pet Book" 26 px, outlined | book with paw 26 | 12, 3 px Ink | `window()` |
| Hide aura chip | 150x44 | 44x44 icon only | 150x44 | "Hide aura" 20 px, centred | eyeOff 22 | 16, 3 px Ink, secondary | Menus 478 |
| count pill | h 44, grows to fit (up to 138 for "148 of 148") | 221x44 row over the grid | h 44 | "N of T" 20 px, centred | star 20 | 999, 2 px Violet, cyan meter | Menus 520 (36 today) |
| Close X | 44x44 top-right, inset 4 | same | same | none | cross | round, red | `UI.closeButton` |
| rail button | 124x56, gap 15 | 116x103, gap 12, icon above words | 127x103, gap 12 | name 16, count 16 under it | gem or heart 28 (32 stacked) | 12, 2 px Violet, lit 3 px white | Menus 641 |
| card | 104x136, gap 8 | 102x136 | 102x136 | name 16, 2 lines | art 76 | 12, 2 px rarity rim | new |
Differences, each with a reason:
- Count pill 36 to 44 high: one row height with the chip and the X (sibling parity, 18 percent off before).
- Selected rail button uses Ink text on lit Pink, not white: white on pink is 2.3:1, Ink is above 8:1 (S7).
- Pill moves to its own row on portrait (title row has 345 px: tab 160 + chip 44 + X 44 + gaps 16 leaves no room for a 138 px pill).
- Worn card rim is cyan 3 px, not rarity: worn is a state, rarity is the gem and the unworn rim.

**Numbers that must hold** (the reviewer turns each into a check; a pure `StyleMenuLayout` Pet Book path asserts 1 to 5 and 8 in `stylemenulayout.spec`)
1. 750x381: grid rect 564x289 at (132, 52) in the content box; 5 columns; card 104x136 (tolerance 1); gap 8; at least 10 cards (2 full rows) visible.
2. Title row: X, Hide aura chip and count pill are all 44 high with the same centre y (tolerance 0); gaps between them 8; the tab and the right group are 8 or more apart for "148 of 148".
3. Rail: 5 buttons of equal height (56 phone landscape, 103 portrait and tablet), 5 labels "Mine, Common, Rare, Epic, Legendary", each with owned/total; the rail's top and bottom meet the grid's body (tolerance 1); icon and text group centred in the button (tolerance 1). "Legendary" fits, else "Legend".
4. Card: 104 wide, 136 high; art 76x76 centred (x tolerance 1); name box 32 high, 16 px, 2 lines; aura row 20 high; owned card has at most 12 instances (design: 10), unowned at most 10.
5. Unowned card: no name text, no aura number; the dark shape is `UI.Colors.Ink`; the source mark is 28 px centred in the 52 px region (tolerance 1); the face-to-shape contrast is at least 3:1.
6. Every tap target at least 44 px on its short side, 8 px or more apart: cards, rail, chip, X, empty-state button.
7. `canvasHeight(n, cols) = rows x 136 + (rows - 1) x 8`; at most 25 icon ids set on open at 750x381 (design: 15, at most 25 mid-scroll with Overscan 1).
8. Rail counts for the 4 rarity buttons add up to T; "N of T" equals the Mine count and the sum of the rarity owned counts.
9. Visible words per state at most 20 (table below); no text below 16 px; the largest value "148 of 148" fits the pill.

**Layout** (all from `StyleMenuLayout.resolve`, the Pet Book path: `Categories = 5`, `ChipCount = 0`, `CardHeight = 136`)
- Phone landscape 750x381, the binding layout. Panel 720x365 (0.96), content 696x341, margin 12. Left: rail 124 wide, 5 buttons of 56 with 15 between (340 of 341). Right column x 132, 564 wide: title row 44 (tab left, chip + pill + X right), 8 gap, grid 564x289. 5 columns of 104. The one primary action is "wear this pet" (tap a card); the one button is Hide aura (secondary). The empty state has the one coral button.
- Portrait 401x778. Panel 369x640, content 345x616, title row 52 (tab, chip icon, X), rail 116 wide beside the body (564 high, buttons 103, icon above words), count row 44 over the grid, grid 221x512, 2 columns of 102, 3 full rows plus 80 px of the fourth (the peek is the scroll cue).
- Tablet 1375x1032. Panel 820x640 (cap), content 796x616, rail 127, grid 661x564, 6 columns of 102. The fourth row clips by 4 px (4 x 136 + 24 = 568 > 564). Fix, see "New tokens": `MaxPanel.h = 660` for this window gives 4 full rows.
- Kit parts: `window()` panel and tab, `UI.chunkyButton` (Hide aura, Wheels), `UI.closeButton`, `UI.candy` on rail buttons and cards, `UI.stroke`, `UI.corner`, `Icons`/`DrawnIcons`.

**Layout map**
| region | anchor | size (landscape) | parent | min gap | built with |
|---|---|---|---|---|---|
| title tab | top-left of the right column | about 160x38 | content | 8 to the right group | `window()` tab, `titleInset = colX` |
| HeaderRight (chip, pill, X) | top-right | auto x 44 | content | 8 inside | UIListLayout horizontal, right aligned, AutomaticSize X |
| rail | left, full body height | 124x340 | body | 8 to the grid | UIListLayout vertical, buttons `UDim2.new(1,0,0,56)` |
| grid (ScrollingFrame) | right column below the title row | 564x289 | body | 8 to the title row | ScrollingFrame, `CanvasSize` from `PetBook.canvasHeight`, UIGridLayout `CellSize 104x136`, `CellPadding 8`, `ScrollBarThickness 8` |
| range chip | bottom-right of the grid | auto x 28 | grid | 8 from the edges | one Frame, visible only while scrolling |
| top and bottom fades | grid edges | 14 px | grid | n/a | two gradient Frames, shown only when more is above or below |
| empty block | centre of the grid | content high | body | 16 between the 3 parts | UIListLayout centred |
Card children (UIListLayout vertical, padding 4): art 76 (ImageLabel; gem and status are its children), name 32, aura row 20. 4 + 76 + 32 + 20 + 4 = 136. Unowned: art 76, then a 52 px source region with the mark centred.
- Intended overlaps (all `IntendedOverlap`): (a) `gem and status mark on art corner`: the rarity gem (top-left) and the spinner or spark (top-right) sit on the art's corners, 24 px; (b) `source tag over card`: the tilted tag over the lower part of a dark card for 2 s; (c) `range chip over grid`: bottom-right while scrolling; (d) `fade over grid edge`: 14 px gradients, no input. Everything else: none.
- No-overlap check (arithmetic): landscape right column 44 + 8 + 289 = 341 = content height, pass. Width: rail 124 + 8 + 564 = 696 = content width, pass. Title row: tab 160 + right group 348 (150 + 8 + 138 + 8 + 44) = 508 of 564, 56 spare, pass. Portrait: 52 + 52 + 512 = 616, pass; title row 160 + 8 + 44 + 8 + 44 = 264 of 345, pass. Tablet: right column 661 = 796 - 135, pass; grid rows 568 vs 564 is the 4 px clip fixed by 660. States: loading, empty, long name ("Pinball Hedgehog" wraps to 2 lines of at most 9 characters, 66 px of 96), big numbers ("148 of 148"), one-card section (one column cell, rest empty, still 136 high) all keep the same boxes, pass.

**Spacing and centring** - Margin 12 round the panel, 8 between cards and between regions (cards 8, not 12: the grid is dense, the existing grid uses `Gap` 8), 4 inside cards, 8 between chip, pill and X, 12 under the title tab is not used (8). Rail gap 15 and 12 are derived (the rail ends where the grid ends). Content centres: card art centred on the card's x; source mark centred in its 52 px region; rail icon and words centred as one group; pill star and number centred as one group (1 px). The empty block is centred in the grid column (x and y), and its panel is as tall as the grid.

**States**
- Ready: as the mockup frame `land-common`. Opens on the last section of the session, first open on Mine if the player owns more than the starter, else Common (open question 4).
- Loading (before the first profile push): 15 placeholder slots (3 rows) in the section's rim colour with a shimmer, rail counts as grey bars, no pill, no "N of T". An icon that has not loaded: the rarity placeholder (grey disc), never a blank box. Frame `land-loading`.
- Empty Mine: art of a dark pet, "No pets yet", one coral button "Wheels" with the wheel mark; opens the wheel menu, never the shop. Frame `land-empty`. (A profile always owns the starter, so this shows only for a fixture or a broken profile.)
- Error: none on this surface (read only plus the existing Equip remote). A dropped equip clears the spinner after `Config.PetBook.EquipTimeout` (3 s) and the card shows its old state.
- Locked: not used. A dark card is a slot, not a lock.
- Success: the worn flame lights (see feedback). New pet: ring and spark, frame `land-new`.
- Pending: a spinner replaces the status mark, the card dims to 82 percent and ignores taps.
- Long text and big numbers: names wrap to 2 lines; "148 of 148" fits; aura numbers are one decimal ("0.8" to "1.4").

**Dismissal** - X on the panel's top-right, `UI.closeButton`, 44 px, inset 4. No exceptions. The new-pet highlight clears when the book closes.

**Feedback map**
| trigger | visual | sound (`Sfx`) | motion and timing | reduced motion |
|---|---|---|---|---|
| tap rail button | button lights (pink, white 3 px), grid swaps, scroll to top | `BrickPop` | press pop 0.94 over 0.08 s; no grid animation | none |
| tap owned card, not worn | spinner on the card, then flame lights cyan, rim cyan | `BrickPop` on tap, `Point` when the push confirms | press pop 0.08 s; flame pop 0.6 to 1.0 over 0.25 s `Back` `Out` | no tween, state at once |
| tap worn card | rim returns, flame dims | `BrickPop` | 0.1 s | none |
| tap dark card | soft knock (4 px, 0.26 s), source mark pops, tag shows 2 s | `WallBounce` at 0.4 volume (a soft thud; not `Denied`, which is a harsh buzz for a child tapping a gap) | shake 0.26 s; tag fades in 0.1 s | no shake; tag shows |
| open with a new pet | opens on its section, scrolls it into view, ring pulses twice then stays | `Collect` once | ring 1.2 s, spark pop 0.25 s | static ring and spark, sound stays |
| Hide aura tap | existing: chip loading, then lit cyan "Hidden" | `BrickPop` | press pop | none |
| scroll | range chip shows, fades 0.9 s after the last move; bar visible | none | fade 0.15 s | chip shows and hides at once |
| open and close | panel pop 0.15 s `Quad` `Out` | none | 0.15 s | none |
Nothing animates when idle. The shimmer plays only while loading. No flashing above 3 Hz.

**Reward moment** - The book is not a reward screen. The moment is the new pet: the player wins at a wheel, opens the book, and lands on the right section with the slot filled, a white ring and a spark. Anticipation: the dark shape was there before. Payoff: colour, name and aura number appear. Next goal: the rail count ("7/22"). It never says "new" and it adds no timer.

**Copy** (exact; ASD-STE100: short, active, no "may" or "should")
- Window title: "Pet Book". HUD door word: "Pets". Header: "N of T" (for example "12 of 58").
- Rail: "Mine", "Common", "Rare", "Epic", "Legendary" (fallback "Legend" if the word does not fit), each with "owned/total" ("6/22"; Mine shows the owned count alone).
- Hide aura chip: "Hide aura" / "Hidden" (existing `Config.Aura.HideChip`).
- Aura row on an owned card: flame and "1.2/min" (one decimal, unit "/min").
- `Config.PetBook.SourceWords`: `wheels = "Prize wheels"`, `starter = "Free pet"`, `unknown = "?"`. The season word is `Config.Season.name` ("Season 1 Wheel", 3 words; the tag wraps to 2 lines).
- Source tag (shown 2 s after a tap on a dark card): the source word. For `unknown` there is no tag: the "?" mark is the answer and the card only knocks.
- Empty Mine: "No pets yet"; button "Wheels".
- No other words. No "new", "limited", "soon", price, Robux or timer.

**Text budget** (limit: 20 words per panel, 3 per title, 1 per button; pet names and numbers do not count)
| surface and state | words visible | limit | replaced by a picture |
|---|---|---|---|
| landscape, Common, idle | 10 (Pet Book 2, Hide aura 2, "of" 1, rail 5) | 20 | rarity by gem shape and rim, source by the wheel mark, aura by the flame |
| landscape, after a tap on a dark card | 12 (+ "Prize wheels") | 20 | n/a |
| landscape, Mine empty | 14 (+ "No pets yet", "Wheels") | 20 | the dark pet art |
| landscape, loading | 9 | 20 | placeholders |
| portrait and tablet | same as landscape | 20 | same |
"/min" is a unit of the aura number, not a word. Each frame in the mockup shows its own count in the bottom-right corner.

**Immersion** - Hero: the page of stickers itself (the pets in their slots), plus the tilted pink "Pet Book" tab with a book-and-paw icon. In the world first: the worn pet follows the player, so "worn" in the book matches what others see. What moves: only answers to taps, the new-pet ring (once), the loading shimmer. Cover-the-words test: you see a grid of pets with dark gaps, gems and a wheel mark on the gaps, a lit flame on one pet: it reads as a collection with a wheel as the source. Materials: cabinet panel with a pink neon rim, Ink outlines, a lit candy rail button, recessed slots.

**Checks**
- Accessibility: text at least 16 px, contrast of Mist on Trim at least 4.5:1, Ink on Pink 8:1, white on Ink-dark tag fill not used (tag text is Ink on a rarity colour, at least 4.5:1 for all four); colour never the only signal (gem shape, words in the rail, flame lit or dim plus the number colour); reduced motion for every animation. No chat needed.
- Ethics (`player-motivation`): no timers, no loss framing, no "limited"; gaps are neutral dark slots; the card never has a spin or shop button; the empty state opens the wheel menu where odds show; aura number on owned cards only (Q1, PA-3.4); no comparison with others; a player with no Robux can fill every slot with earned tickets. Pass.
- Rubric: U1 pass (grid of pets with gaps, 3 s). U2 pass (tap a pet; one coral button only in the empty state). U3 pass (rail words, "Hide aura", "Wheels"; cards are not buttons with words but are labelled by the pet name; dark cards have no name by design, the tag says the source on tap). U4 pass (numbers 6). U5 pass (nothing under the safe area; thumb corners are free: the grid is in the right column, the X is top-right). U6 pass (0.08 s press pop, spinner within one frame). U7 pass (states above). U8 pass (X, rail, gamepad focus ring on a card and the rail). U9 pass. U10 pass ("1.2/min", "12 of 58"). U11 pass (no cost here). U12 n/a (wear and remove undo each other). S1 tokens: new ones listed below. S2 kit parts. S3 matches `Menus.openCustomize` and the Hide aura brief `docs/ui/pet-aura.md`. S4 no emoji, drawn art. S5 neon rim, album slots. S6 shared Sfx and press pop. S7 contrast as above. S8: see the score.
- No pairing of the numbers with a sale: `PetBook` source scan finds no Robux or shop code (AC16).

**Design review (lens, `docs/design-review-lens.md`)**
1 grounded: pass (arcade sticker album, neon rim). 2 hero: pass (the pets). 3 type: pass (one family, 16/20/26, no all caps). 4 structure carries meaning: pass (gem shape = tier, rim = tier, cyan = worn, meter = progress). 5 motion: pass (one moment). 6 copy: pass. 7 tokens first: done above. 8 one palette: pass; the rarity colours are the existing `Config.RarityColors`; Legendary gold is a rarity, not a ticket. 9 floor: pass on paper. 10 generic defaults: finding, minor: an even card grid is the default; it is justified by a 148-card list and broken by the gems, slots and the ring. 11 same game: pass (same rail, same chip, same tab as the Style menu). 12 says what it does: pass ("Pets" door, "Pet Book" window). Open points for the render: (a) "Legendary" in the 124 px rail may clip in the real font, the fallback "Legend" covers it; (b) the 3:1 face-to-shape contrast of dark shapes against the slot face must be checked in the render, tuned by one token (`PetBook.SlotFace`); (c) the tab width with the book icon; (d) page-level view of `land-common` against the Style menu today.

**Quality score** (1 to 5): Clarity 4 · Feedback 4 · Reward moments 4 · Visual appeal and consistency 4 · Motivation without manipulation 5 · Mobile and access 4 · Polish and cost 4 · Immersion 4 · Text load 5 · Fun and delight 4. Nothing under 4. Not 5s because the mockup is not yet rendered or compared with the build, and the pet art in the mock is drawn stand-ins (the real art is the pet icons). Why a 10 year old taps it: one tap puts a pet on you and its flame lights, and every dark slot is a thing to go and win.

**Benchmark claim check (P15)**: "each gap shows its honest source" is true because `sourceOf` returns one of four keys. "No paid-spin button on a card" is true by AC16.

## 148-card scale (how the grid scrolls well on a phone)
- Sections cap the list: Common about 52, Rare about 44, Epic about 34, Legendary about 18 (the card says at most about 50 per section; Common may exceed it, check with the final Catalog). 11 rows of 136 + 10 gaps of 8 = 1576 px canvas for 52 cards: about 5.5 screens at 289 px.
- Fixed card height 136 and a fixed `CanvasSize` from `PetBook.canvasHeight`, so the scroll bar does not jump while cards build.
- Lazy icons: ids set for rows in `visibleRange` (view plus `Overscan` 1 row). On open: 3 rows x 5 = 15 ids (at most 25 mid-scroll, equal to `IconBudgetPhone`). Cards build in batches of 30, visible rows first; far rows are empty slots with the rarity placeholder until they load.
- Cues for position: an 8 px scroll bar; top and bottom 14 px fades shown only when more is above or below; the range chip ("21-30 of 52") while moving; the rail count is the whole-section total; portrait shows a 80 px peek of the next row. Landscape has no peek (289 - 280 = 9 px), so the fade, bar and chip carry it.
- Switching a section scrolls to the top. A won pet scrolls into view with the ring.
- A profile push patches only changed cards: no rebuild (AC12). Frame `land-scale` shows 148 of 148 at row 4.

## New tokens and components (the main session adds them; never inline)
- `Config.PetBook.SourceWords = { wheels = "Prize wheels", starter = "Free pet", unknown = "?" }`; `Config.PetBook.SlotFace` (the lit slot, `#463b72` to `#5a4e8c`, built from a palette token) and `SlotShape` (`Ink`); add to the palette doc first.
- `StyleMenuLayout`: Pet Book path with `Categories = 5`, `ChipCount = 0`, `CardHeight`, `MaxPanel.h = 660` (the tablet 4 px clip), the pill row on portrait (`wideHeader` from content width 560, same number as `HideChip.WideFrom`).
- Icons (one image each, so a card stays at 10 instances; `DrawnIcons` frames count every child): `rarity_common` (circle), `rarity_rare` (diamond), `rarity_epic` (hexagon), `rarity_legendary` (star) at 24 px; `source_wheel`, `source_starter`, `source_unknown` at 28 px; `pet_book` (door and tab, book with a paw); `door_pets` (already in the spec). `heart` and `flame` exist. If the builder uses `DrawnIcons`, count its frames in AC11.
- Count pill: `UI.pill`-like with a thin cyan meter (4 px); a growth of the existing 36 px Collection frame to 44.

## Acceptance criteria [ui] (to replace `UI_CRITERIA_PLACEHOLDER` in the card)
- [ ] UI1 [ui]. At 750x381 the grid is 564x289 at (132, 52), cards are 104x136 (tolerance 1) with gap 8, and at least 10 cards (2 full rows of 5) show.
- [ ] UI2 [ui]. At 401x778 cards are at least 96 wide (design 102, 2 columns) and at 1375x1032 at least 96 wide (design 102, 6 columns); every card is 136 high.
- [ ] UI3 [ui]. X, Hide aura chip and count pill are all 44 high with equal centre y (tolerance 0); the X is 44x44 at the top-right, inset 4; gaps between them are 8 or more; at "148 of 148" nothing overlaps.
- [ ] UI4 [ui]. Rail: 5 buttons of equal height (56 at 750x381, 103 on the other two), 8 or more from the grid, labelled with the section word and owned/total at 16 px; the rail top and bottom align with the grid body (tolerance 1); icon and text are centred as one group (tolerance 1).
- [ ] UI5 [ui]. Every tap target (card, rail button, chip, X, empty-state button) is at least 44 px on its short side and 8 px or more from its neighbours, on all three devices.
- [ ] UI6 [ui]. Owned card: name 16 px (2 lines at most), aura row 20 high with flame and one-decimal number, art 76x76 centred (tolerance 1), at most 12 instances. Only the worn card has a cyan 3 px rim and a lit flame.
- [ ] UI7 [ui]. Unowned card: no name and no aura number, the shape is `Ink`, the rarity gem (circle, diamond, hexagon, star by tier) and the rim show, the source mark is 28 px centred in the 52 px region (tolerance 1), and the shape against the slot face is at least 3:1.
- [ ] UI8 [ui]. No overlap except the four declared (`gem and status mark on art corner`, `source tag over card`, `range chip over grid`, `fade over grid edge`); no clipped text; no element outside the safe area; no row clipped by more than 0 px at the bottom of the grid at 1375x1032 (`MaxPanel.h` 660).
- [ ] UI9 [ui]. Visible words per state at most 20 (landscape idle 10); no text under 16 px; at most 3 text sizes (16, 20, 26).
- [ ] UI10 [ui]. Every state exists on three devices: ready, loading (no count), empty Mine, pending, new-pet ring, dark card with a source tag, 148 of 148 scrolled; the shot shows the real state (P01).
- [ ] UI11 [ui]. Every tap answers within 0.1 s (press pop 0.94 over 0.08 s plus `BrickPop`); a dark card knocks with `WallBounce` (not `Denied`); reduced motion removes shake, ring pulse, flame pop, shimmer and range fade.
- [ ] UI12 [ui]. Contrast: Mist on Trim at least 4.5:1; Ink on selected Pink at least 4.5:1; source tag Ink on each rarity colour at least 4.5:1; colour is never the only signal for rarity (gem shape) or worn (flame and number).
- [ ] UI13 [ui]. The built screen matches `docs/ui/pet-book-mockup-<device>.png` difference by difference (the main session renders the PNGs from `pet-book.html#only=<id>`).

## Mockup
`docs/ui/pet-book.html`. Frame ids: `land-common`, `land-mine`, `land-pending`, `land-new`, `land-loading`, `land-empty`, `land-scale` (all 750x381), `port-rare`, `port-mine` (401x778), `tab-epic` (1375x1032), plus a 2x strip of nine card states. The rail, cards and Hide aura chip are live; reduced motion is honoured.
