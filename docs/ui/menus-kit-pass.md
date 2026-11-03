## UI brief: Menus kit pass (Prizes & odds, Customize, Emotes, Shop, Snack Bar, How to Play and its guide pages, plus the Results stub at 4-7 digits)
Card: Bring the menus up to the arcade kit (`menus-kit-pass`, slices K0-K5) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

**Lessons applied** (`docs/quality-lessons.md`):
- **No overlap (2026-11-02).** A layout map is built by construction, per window, per device and per state. Intended layers are named with their `IntendedOverlap` reason. A no-overlap table gives the arithmetic. Worst-case text and numbers are sized.
- **Usability and style match (2026-11-02).** The `hangout-ui-style` rubric U1-U12 and S1-S8 is answered line by line, against named reference screens.
- **Bar of top Roblox games (2026-11-01).** Every window gets a cabinet panel, a lit hero bay, chunky kit buttons and no prototype parts.
- **Prize wheel row (2026-11-02).** Prizes & odds keeps every prize, rarity and chance visible before a spin, and adds an odds board as its hero.
- **Ask for approvals in chat.** The decisions and conflicts at the end go to Daniel.
- **Venue aesthetic map: not applicable.** Menus are not venue zones. No cream anywhere (lens question 9).

**Design review lens.** I could not invoke `frontend-design:frontend-design`. I ran `docs/design-review-lens.md` by hand; the results are at the end of Immersion.

**Spec corrections found while checking `src/`.** The main session should fix the card pack.
1. **Modal already exists.** Audit findings 1, 2, 3, 7 and 8 (the tournament banner, the HUD ticket counter, touch controls and stacked panels) are handled by `src/client/Modal.luau`, which is already in the tree. On a phone, the counter, the doors and `TouchGui` step aside while a panel is open. So G-c "with every enabled gui together" is reachable. Two consequences:
   - The thumb corners are free while a menu is open.
   - The phone loses its HUD ticket counter. So the **Snack Bar and Prizes show tickets on the plate**, and the **Shop shows them in its hero**.
2. **K0-f numbers.** The `big` stub's value box is 109 px wide (200 wide stub; value starts at x 58; perforation at x 171). The box holds "+12" at 48 px. "+123" is marginal, and "+1,234" needs 158 px. The `title` stub's box is only 58 px, so "2,120" at 22 px (73 px) already overflows today. The stub must also widen, not only shrink its font (see Results).
3. **K0-g cannot pass with the stub fix alone.** Two causes in `Results.luau`:
   - The Note label starts at y 160, 2 px under the 72 px hero. The stub's notches are centred on its edges and reach 7.5 px past it.
   - On portrait, the card's `aspect` (400/290) makes it 369x267, which cannot hold a 2-line note and the buttons: the Note (160-192) touches the buttons (191.5).

   The fix is layout only: clip the stub's notches inside it, put the content in a list and drop the aspect (Results section below). The pack lists "the rest of the Results card" as out of scope: **conflict C2**.
4. **G-d (at most 3 text sizes) cannot pass with today's kit.** Four causes:
   - `cabinetPanel` titles and `chunkyButton` text use `TextScaled`, so their size follows the box.
   - The `title` and `mini` stubs use 22 and 18 px (off the scale).
   - `UI.icon` glyph labels are TextLabels at many sizes.

   Kit changes are listed under New tokens. The audit should skip pictogram glyphs (attribute `Glyph = true`): **conflict C3**.
5. **`UI.chunkyButton` always draws its icon as a text glyph** (`UI.luau:278`). Uploaded icon art therefore never shows on a button, even after G-g is unblocked. It must place `UI.icon` as a child.
6. **`UI.formatShort` does not exist.** `wheel-engaging.md` names it, but `src/` has no such function. It is added as `ArcadeKit.formatShort` (New tokens).

**Player goal & moment** — A 9-15 year old on a phone has just opened one of six windows from the HUD, a cabinet or the ticket counter. In the next 10 seconds they want to:
- see what they own (Customize, Emotes)
- see what they can win and whether they can afford it (Prizes)
- buy a snack (Snack Bar)
- look at ticket packs (Shop)
- learn a game (How to Play)

They do it without reading a paragraph, with a thumb, and close again with the same Close in the same place. Every window answers with a picture first: an odds board, their closet count, their dance sticker, a ticket dispenser, a snack cup or Tix pointing at the list. Then come one obvious action and short numbers.

**Trend & benchmark** —
- **Trends followed** (ui-designer guidance):
  - Phones first and no chat: every state reads through icon, colour, number and sound, with a reduced-motion version.
  - Tiles show silhouette and rarity colour first, on **neutral discs** (no rarity-tinted tile backgrounds; D11).
  - A collection count leads Customize ("37/150" with a bar), echoing the reveal's "Pets 13/58".
  - No "new", "limited" or "last chance" tags anywhere.
  - No countdown or loss framing near a paid item (the Shop has no timer, badge or gold button).
- **This changed the design:**
  - `UI.itemArt`'s rarity glow fill is replaced by the wheel menu's `itemDisc` (Ink disc, rarity ring, pips).
  - The Customize hero is a collection count, not an avatar or a "new" shelf.
- **Ignored:** clip-friendly reveals do not apply to these windows.
- **Pattern 1: collection screens with a completion meter.**
  - Ratings: L as a UI observation of common mobile collection screens (a hypothesis). The effect is M (goal-gradient: Kivetz, Urminsky & Zheng 2006, adults; endowed progress: Nunes & Drèze 2006).
  - What it does well: a visible "n/N" turns a pile of items into a goal.
  - What we do better:
    - The count is the hero, not a corner label.
    - The filter chips carry per-kind and per-rarity n/N.
    - There are no "new" or "limited" badges pulling at the player.
    - Empty states point to the free wheels with one button, never to the Shop.
- **Pattern 2: store screens with a currency balance and offer cards.**
  - Ratings: L as an observation. The dark-pattern evidence is M: FTC v. Epic Games, 2022 (a government case); Roblox's paid-random-items page is H.
  - What it does well: many mobile shops pin the balance and show offers as big cards.
  - The common failure: they push a "best value" pack with a gold button, a badge and a timer.
  - What we do better:
    - Both packs are the same size and the same secondary role.
    - No badge, no mascot, no gold button; the hero shows only what you already have (a ticket dispenser).
    - A two-line footer keeps both policy facts, with an icon each.
- **Pattern 3: constraint-driven responsive layout.**
  - Rating: H. The Roblox Creator Hub *Adaptive design guidelines* cover responsive layout and dynamic sizing for every screen and input ([create.roblox.com](https://create.roblox.com/docs/production/publishing/adaptive-design)). The 44 px touch minimum is community practice borrowed from Apple's guidelines (L, [creation.dev](https://www.creation.dev/blog/roblox-ui-design-best-practices)); the project makes it a hard rule.
  - What we do better:
    - Every region of every window comes from one pure `MenuLayout` (like `WheelLayout`) that a Lune spec checks at the three sizes.
    - The Studio audit measures every state, so an overlap fails a test, not a playtest.
- **Pattern 4: odds disclosure as a "rates" link to a text table.**
  - Rating: M, platform rule (App Store guideline 3.1.1, as cited in `wheel-engaging.md`).
  - What we do better: the Prizes screen opens on an **odds board**, the wheel's own pie with four rarity keys (pips plus %). Tapping a key jumps the list to that rarity. A child sees the shape of the odds before any text.

**Layout** — Every window is a `UI.cabinetPanel` with a 48 px marquee plate. The plate holds:
- an icon Back where there is a parent screen
- the title
- a ticket stub where the window spends tickets
- an icon Close

The body is two regions: a **Hero bay** (a lit display window holding one art object) and a **Main** column (the list and the action). On phone landscape and tablet they sit side by side; on phone portrait the hero is a band on top. One primary action per window, or none on purely browsing windows (Shop: none by policy; How to Play: the rows). Kit parts: `UI.cabinetPanel`, `UI.chunkyButton`, `UI.arcadeButton` (Close/Back), `UI.ticketStub`, `UI.bulbs` (plate marquee), `UI.mascot` (How to Play only), `UI.icon`. From the wheel menu (exported or moved): `oddsPie`, `itemDisc`, `pips`, `goalBar`, `plateMessage`. New: `heroBay`, `kitTile`, `rarityKey` (New tokens).

Per device:
- **Phone landscape 750x323 safe (the binding layout).** Panel 690x284. Hero bay 200x204 on the left, then 8 px, then Main 458x204 (Shop: 232 and 426, to fit the big stub). The hero is a side column, so it never costs list rows. It costs tile columns: 4 tiles per row, against 6 with no hero (today Prizes and Customize show 5, because they are capped at 560 and 620 px).
- **Phone portrait 401x720 safe.** Panel 369 wide, height per window (634, 600, 560 or 520). Hero band 345 x (120 to 144) on top, then 8 px, then Main.
- **Tablet 1375x974 safe.** Panels cap at their max size (Prizes and Customize 960x640, the same as the wheel screens, so Back from Prizes does not jump). Hero bay 200 or 240 wide, 16 px gap, Main fills.

**Hierarchy everywhere:** hero art, then the list, then the action row. The Close is always at the plate's right end, and the Back at its left.

**D5 answer:**
- I recommend option (a): hero share 0.2 with a left column of about 200 px on phone landscape, for all six windows.
- **No text-row list drops under 3 visible rows:**
  - Snack Bar shows 3.5 rows on landscape.
  - How to Play shows 3.2.
  - The Shop shows both packs and the footer.
- **Tile grids:**
  - Prizes, Customize and Emotes show about 1.3 tile rows on landscape, **with or without the hero**. The 204 px body allows no more, and today's screens show 1.2.
  - The hero there costs 1 or 2 columns, not rows.
- The fallback (b) would be a 120 px column at about 0.125 share. It buys one more tile per row on Prizes and Customize, and loses the odds board's keys.
- I do not recommend it. If Daniel picks it anyway, apply it to Prizes and Customize on landscape only.

**Layout map** — All sizes are px in the safe area (`IgnoreGuiInset = false`), computed by the pure `MenuLayout.compute(safe, view, opts)`.
- **Modes:** `short` (safe height < 500: phone landscape), `narrow` (width < 600: portrait), `wide` (tablet).
- **Panel size:**
  - w = min(round(0.92 W), maxW)
  - h = min(round(0.88 H), maxH)
  - Content = panel - 24 (12 padding).
  - Body = Content.h - 56 (plate 48 + gap 8).
- **Construction rules:**
  - Every region is a list item (`UIListLayout`, with `UIFlexItem` Fill where it fills) or a grid cell (`UIGridLayout`). **No child of a layout sets `Position`.**
  - Free offsets exist only inside single art objects, each one declared: the pie, a disc's pips, the goal bar's fill, the plate's marquee and parts, the stub's notches, the dispenser, the cup and Tix.
  - Each region carries `LayoutRegion = "<Name>"`.

```
Menus ScreenGui (IgnoreGuiInset = false; Modal hides the HUD counter, doors and TouchGui on phones)
└ Panel       UI.cabinetPanel(maxSize per view), centred, trim per view
  └ Content   inset 12
    ├ Plate   48 tall (kit; parts placed by cabinetPanel inside the plate, one object)
    │  ├ Marquee  12 bulbs, y 4..10, x 12 .. Close.left-8          [intended layer, scope Plate]
    │  ├ Back     44x44 arcadeButton (Prizes, Guide)
    │  ├ Title    fixed TextSize (26, or 20 where the worst title does not fit), TextTruncate AtEnd,
    │  │          ink box y 11..47; hosts PlateMessage (tone icon 24 + text, 1 line @20 or 2 lines @16)
    │  ├ Stub     "title" stub 112x36 (Prizes L/T, Snack Bar all) - hidden while a message shows on narrow
    │  └ Close    44x44 arcadeButton, icon close
    └ Body    y 56, fill. UIListLayout: horizontal (short, wide) / vertical (narrow)
       ├ Hero     heroBay: Ink-to-PanelLight radial, inner trim ring (frame inset 3, paints nothing), one art object
       └ Main     UIFlexItem Fill. UIListLayout vertical, Padding 8: the view's regions (tables below)
```

*Panels and shared regions per view (px; L = phone landscape, P = portrait, T = tablet):*

| View | maxSize | Panel L / P / T | Body L / P / T | Hero L / P / T | Main L / P / T | Hero share L / P / T |
|---|---|---|---|---|---|---|
| prizes | 960x640 | 690x284 / 369x634 / 960x640 | 666x204 / 345x554 / 936x560 | 200x204 / 345x144 / 240x560 | 458x204 / 345x402 / 680x560 | 0.208 / 0.212 / 0.219 |
| customize | 960x640 | same as prizes | same | same | same | same |
| emotes | 720x560 | 690x284 / 369x560 / 720x560 | 666x204 / 345x480 / 696x480 | 200x204 / 345x128 / 200x480 | 458x204 / 345x344 / 480x480 | 0.208 / 0.214 / 0.238 |
| shop | 720x520 | 690x284 / 369x520 / 720x520 | 666x204 / 345x440 / 696x440 | 232x204 / 345x120 / 240x440 | 426x204 / 345x312 / 440x440 | 0.242 / 0.216 / 0.282 |
| snack | 800x600 | 690x284 / 369x600 / 800x600 | 666x204 / 345x520 / 776x520 | 200x204 / 345x136 / 200x520 | 458x204 / 345x376 / 560x520 | 0.208 / 0.212 / 0.217 |
| help, guide | 800x600 | same as snack | same | same | same | same |

Panel positions (centred): L (30, 19.5) for all. P: x 16, y = (720 - h)/2, so 43 / 80 / 100 / 60. T: (207.5, 167) / (327.5, 207) / (327.5, 227) / (287.5, 187). Gaps: Hero to Main 8 (L), 8 (P, vertical), 16 (T).

*Plate per view:*

| View | Back | Title (worst case) | Stub | Trim | Title size L / P / T | Title box L / P / T (px) | Worst width at that size |
|---|---|---|---|---|---|---|---|
| prizes | yes, to the wheel list | wheel name, "Super Epic Wheel" | spinnable tickets, L and T; none on P | Pink (`PlaceColors.Wheel`) | 26 / 20 / 26 | 430 / 229 / 700 | 250 / 192 / 250: fits |
| customize | no | "Customize" | none | Chrome | 26 / 26 / 26 | 594 / 273 / 864 | 140: fits |
| emotes | no | "Emotes" | none | Chrome | 26 | 594 / 273 / 624 | 94: fits |
| shop | no | "Shop" | none (the hero shows tickets) | Chrome | 26 | 594 / 273 / 624 | 62: fits |
| snack | no | "Snack Bar" | tickets | Orange (`PlaceColors.Snack`) | 26 | 474 / 153 / 584 | 140 (P: 13 spare) |
| help | no | "How to Play" | none | Chrome | 26 | 594 / 273 / 704 | 172: fits |
| guide | yes, to How to Play | game name, "Mountain Racers" | none | Chrome | 26 / 20 / 26 | 554 / 229 / 664 | 234 / 180 / 234: fits |

Widths are estimated at 0.6 em per character for FredokaOne and 0.55 em for GothamMedium; Studio's TextBounds is the real check.

*Main regions per view:*

| View | Region (top to bottom) | Built by | L | P | T |
|---|---|---|---|---|---|
| **prizes** | List: perk legend, then per rarity: Header, Each, Grid. On L the notes are at the end of the list | ScrollingFrame, `AutomaticCanvasSize` Y, vertical list Padding 8; grid `UIGridLayout` | 458x152 | 345x254 | 680x444 |
| | Footer: OddsNote, RefundNote (each `AutomaticSize` Y, Gotham 16) | vertical list, Padding 8, `AutomaticSize` Y | none (in the list) | 2 lines + 2 lines = 96 incl. gaps | 1 line + 1 line = 48 |
| | ActionRow: CostStub (mini 88x30) + SpinSlot (fill, max 320) | horizontal list, Padding 8, centred | 458x44 | 345x44 | 680x52 (slot capped at 320, row centred) |
| | Grid cells | compact tile 104x116 (disc 64) / regular 120x140 (disc 80); CellPadding 8 | 4 columns (440 of 448) | 3 (328 of 335) | 5 (632 of 670) |
| **customize** | FilterBar: chips 44 tall, `AutomaticSize` X | ScrollingFrame X, horizontal list Padding 8 | 458x44 | 345x44 | 680x44 |
| | List: PerkRack (if worn), then per kind: Header 28 and Grid | ScrollingFrame Y, vertical list Padding 8 | 458x152 | 345x350 | 680x508 |
| | Grid | as prizes | 4 columns | 3 | 5 |
| **emotes** | List: Grid of emote tiles | ScrollingFrame Y + `UIGridLayout` | 458x204, 4 columns | 345x344, 3 columns (2.9 rows) | 480x480, 3 regular columns (3.3 rows) |
| **shop** | Packs: PackRow x2 (56 L, P; 64 T) | vertical list Padding 8 | 426x120 | 345x120 | 440x136 |
| | Spacer (`UIFlexItem` Fill) | | 0-16 | fill | fill |
| | Footer: FactLine x2 = [icon 20, text Gotham 16 wrapped] | vertical list Padding 4, `AutomaticSize` Y | 64 (2 + 1 lines) | 84 worst (2 + 2) | 64 |
| **snack** | List: SnackRow x7 (`AutomaticSize` Y, min 52 L/T, 80 P) | ScrollingFrame Y, vertical list Padding 8 | 458x204: 3.5 rows | 345x376: 4.3 rows | 560x520: all 7 |
| **help** | List: GameRow x10 (56 tall) | ScrollingFrame Y; L, P vertical list Padding 8; T grid 2 columns 272x56 | 458x204: 3.2 rows | 345x376: 5.8 rows | 560x520: all 10 |
| **guide** | Page: Where, Goal, "How to play" + Steps, "How to win" + Win, Controls, Tickets rows | ScrollingFrame Y, vertical list Padding 8; each row horizontal [icon 24, text `AutomaticSize` Y] | 458x204 | 345x376 | 560x520 |

*Rows and tiles (inner layouts):*

| Part | Built by | Inside (px) |
|---|---|---|
| kitTile compact (L, P) 104x116 | TextButton (the whole tile is the button), UIPadding 4 | Disc 64 centred at top 4 (Ink, rarity ring 3, item art 0.82 or the kind glyph); Pips under the disc (inside the disc box); Name 96x38, 2 lines at Gotham 16, at y 72; bottom pad 6 |
| kitTile regular (T) 120x140 | same | Disc 80; Name 112x38 at y 90 |
| Badges on a tile | art of the tile | PerkToken 28 (T 32) at the tile's top-left (4, 4); State badge 22 (T 24) at the top-right: check (equipped or owned), or a play badge (an emote in Customize) |
| RarityKey (Prizes hero) | TextButton 44x44 (L) / 56x56 (P) / 72x72 (T) | Ink disc, rarity ring 3, Pips on top, % label at 16 |
| Prizes Header | horizontal list Padding 8, `AutomaticSize` Y | Pips 30x8, then the label "Epic · 17% · 30 prizes" at 20 in rarity colour (wraps to 2 lines on P if needed); Each line 20 tall, Gotham 16 Muted |
| Customize Header 28 | horizontal list Padding 8 | kind icon 24, "Pets" at 20, "12/58" at 16 Muted |
| Filter chip 44 tall | TextButton, `AutomaticSize` X, UIPadding 12, horizontal list Padding 6 | All: "All" + n/N (16). Kind: kind icon 20 + n/N. Rarity: Pips + n/N, ring in rarity colour. Perks: bolt icon 20. Active chip: Accent fill, OnAccent text |
| PackRow 56 (T 64) | Frame PanelLight, corner 12, horizontal list Padding 8, UIPadding 6 | PackArt 44 (1 or 3 mini stubs, one art object); Amount: ticket icon 24 + "+100" at 26 in Accent (`AutomaticSize` X); Spacer fill; Buy chunky secondary 144x44, text "R$ 50" at 26 |
| SnackRow L/T (min 52) | Frame PanelLight, corner 12, UIPadding 4, horizontal list Padding 8 | SnackDisc 44 (Ink, Muted ring, snack icon 28); Info fill: Name 20 (24 tall, wraps to 2 lines and the row grows) over Note (bite or sip icon 16 + "8 bites" at 16); BuySlot 120x44 |
| SnackRow P (min 80) | same, Info vertical | Disc 44; Info: Name 20 (full width 275) over a row [Note fill, BuySlot 120x44], Padding 4 |
| BuySlot | holds exactly one of: Buy chunky secondary (ticket icon 20 + price at 20), goalBar (ticket + "N more" at 20, fill = tickets / price), or the loading state of Buy | 120x44 |
| GameRow 56 | TextButton PanelLight, corner 12, UIPadding 6, horizontal list Padding 8 | GameDisc 44 (Ink, ring in `UI.GameColors`, or `WoodRim` for board games; game icon or letter fallback); Info fill: Name 20 over Meta (place icon 16, players icon 16 + "2" at 16); Chevron icon 24 (`play`) |
| Guide row | horizontal list Padding 8, `AutomaticSize` Y | icon 24 (flag, step number pip, trophy, play, ticket) + text Gotham 16, wrapped; section heads FredokaOne 20 in Accent |

*Hero bays (each a `heroBay` frame named `Hero`: a lit display window. The art inside is one object):*

| View | Art | L (in 200x204; Shop 232x204) | P band | T bay |
|---|---|---|---|---|
| prizes | Odds board: `oddsPie` (tier rim) + 4 RarityKeys | horizontal: Pie 140 + 8 + key column 44x200 (4 keys, gap 8), centred | Pie 128 + 16 + 2x2 keys of 56 (120x120) = 264 wide, centred, in 345x144 | vertical: Pie 208 + 16 + 2x2 keys of 72 (156x156) |
| customize | `door_style` sticker (uploaded) + Count "37/150" at 26 + Bar 12 tall | vertical centred, gap 8: sticker 112, count 30, bar 160x12 (170 of 204) | horizontal: sticker 112 + 16 + [count 30, 8, bar 160x12] | sticker 176, count 30, bar 192x12 |
| emotes | `door_emotes` sticker + Count "3/12" + Bar | as customize | as customize, in 345x128 (sticker 104) | as customize, sticker 160 |
| shop | Ticket dispenser: a dark slot (Ink, inner shadow) with the **big** stub of the player's tickets coming out under it | slot 184x16, then the stub (200-224 wide, 72 tall) | slot 184 + stub, centred in 345x120 | slot 200 + stub, in 240x440 |
| snack | Snack Bar sticker (**pending**, art request). Until it is uploaded, a code-drawn striped cup (`snackCup`: cup, white and orange stripes as hard UIGradient steps, dome lid, straw; 9 instances) on an orange neon shelf line | cup 112x140 + shelf 4 | cup 88x110 + shelf | cup 150x188 + shelf |
| help, guide | Tix mascot, mood `point` (8 degree tilt), on a spotlit stage (an ellipse plus a cone gradient); a static chevron towards Main. Guide adds the game's GameDisc (64) beside Tix | Tix 140 tall + stage 16 | Tix 104 + 16 + `door_help` sticker 96 (uploaded), centred | Tix 220 + stage |

*Worst-case content (estimates as above):*

| Content | Where, size | Worst case | Needs | Box | Fits |
|---|---|---|---|---|---|
| Tile name | compact tile, Gotham 16, 2 lines | longest single word in the Catalog: "Bubblegum" (9), "Hedgehog"; 18-character names such as "Pinball Hedgehog" | 79 px per word, 2 lines | 96x38 | yes (spec K2-d asserts every Catalog name breaks into at most 2 lines of 96 px) |
| Rarity key | 16 | "4.5%", "0.5%" | 38 | 38 (key 44 minus ring) | yes, just (Fredoka digits are about 0.55 em: 35) |
| Prizes header | P, 20 | "Legendary · 12% · 15 prizes" | 324 + pips 38 | 335 | wraps to 2 lines (`AutomaticSize` Y); never truncates |
| OddsNote | P, Gotham 16 | 66 characters | 581 | 345 | 2 lines |
| RefundNote | P / T, Gotham 16 | "Duplicates refund tickets: Common 5 · Rare 15 · Epic 40 · Legendary 100" | 634 | 345 / 680 | P 2 lines; T 1 line (46 spare) |
| Goal bar | BuySlot and SpinSlot, 20 | ticket + "250 more" (Prizes), "12 more" (Snack) | 20 + 6 + 96 = 122 / 110 | Spin 249-362 / Buy 120 | yes |
| Snack name | L, 20, 1 line, wraps if needed | "Ticket Twister Pretzel" (22) | 264 (0.6 em) / 242 (0.55 em) | 260 | may wrap: the row grows to 72 by construction, never truncates |
| Snack name | P, 20 | same | 264 | 275 | yes |
| Buy price (Shop) | 26 | "R$ 150" (now); worst "R$ 9,999" | 94 / 125 + 16 padding | 144 | yes |
| Pack amount | 26 | "+300" | 62 + icon 24 + 6 | `AutomaticSize` | yes |
| Count | customize hero, 26 | "150/150" | 109 | 160 | yes |
| Plate stub | title stub, value box 58 | "2,120" | at 20: 54; "99,999" at 16: 53; at 100,000 and above `formatShort` ("123K", "1.2M") at 20 | 58 | yes with `stubFontSize` (20, then 16) |
| Shop hero stub | big, 48 | "2,120"; from 10,000 `formatShort` ("12.3K", "1.2M") | 130 + 91 chrome = 221 | grows to the bay's width minus 8 (224, 337 on P, 232) | yes at 48 |
| Plate message | P prizes (Back, no stub), 1 line @20 or 2 lines @16 | "Couldn't spin. Try again." | 300 at 20, 240 at 16 | 197 (229 minus the tone icon 32) | 2 lines at 16 (36 px box) |
| GameRow name | L, 20 | "Mountain Racers" | 180 | 448 - 44 - 24 - 32 = 348 | yes; T column 272: 272 - 112 = 160: **no**, so T uses 1 column of 560 below 300 px, else 2 columns. Decision: T 2 columns of 276 with the name allowed 2 lines (row min 56, `AutomaticSize` Y) |

*Results stub (K0-f, K0-g):*
- The `big` stub's width grows with its text: W = clamp(value width at the chosen size + 91, 200, maxW). The 91 px is the chrome: the value starts at x 58, plus the perforation tail and 4 px clear.
- maxW is the hero row minus the meter and its gap: L 286, P 263, T 294.
- Font sizes are 48, then 26 (both already on the card).

| Gain | Text | At 48 | W at 48 | Chosen L / P / T | W |
|---|---|---|---|---|---|
| 0 | "+0" | 58 | 200 | 48 | 200 |
| 1,234 | "+1,234" | 158 | 250 | 48 / 48 / 48 | 250 |
| 12,345 | "+12,345" | 187 | 279 | 48 / 26 / 48 | 279 / 200 / 279 |
| 123,456 | "+123,456" | 216 | 307 | 26 (117 wide) | 208 |
| 1,234,567 | "+1,234,567" | 245 | 336 | 26 (140 wide) | 232 |

- `ticketStub` sets `ClipsDescendants = true`. The two notches become half-moon bites inside the stub's box, so no part of the stub leaves its rectangle.
- The stub root carries `IntendedOverlap = "ticket stub art: notches, perforation and value are one object"` with `IntendedScope = "inside"`.
- The value must stay 2 px clear of the perforation; the spec checks it.
- **Results content becomes a vertical list:**
  - Game 18, gap 2, Title 32, gap 2, Detail 22, gap 8, Hero 72, gap 8, Note (0-2 lines, `AutomaticSize` Y, at most 40), Spacer (fill), Buttons 52.
  - Worst sum: 18 + 2 + 32 + 2 + 22 + 8 + 72 + 8 + 40 + 52 = 256.
  - The marquee stays a declared art layer on the panel edge.
- **Drop the `aspect` constraint**, so the card is L 400x284 (content 376x260), P 369x290 (345x266) and T 400x290 (376x266). The worst case fits in all three with 4 / 10 / 10 px spare.

*Per-state map (the regions above hold in every state; only the listed contents change). Each row is one audit capture per device.*

| # | Window, state | What changes | Capture |
|---|---|---|---|
| P1 | Prizes, can afford (500 tickets) | SpinSlot = primary "Spin"; plate stub 500 | 1 s after open |
| P2 | Prizes, can't afford (49) | SpinSlot = goalBar "51 more" (Basic) | 1 s after open |
| P3 | Prizes, coming soon (an empty rarity) | SpinSlot = dashed Soon plate "Coming soon" (disabled); the key and header of that rarity dimmed to 45% with a dashed ring | 1 s |
| P4 | Prizes, spinning (loading) | Spin shows the spinner (`setButtonState` loading); Back and Close stay live until the server answers; then the spin screen replaces the window | while `InvokeServer` waits |
| P5 | Prizes, error | PlateMessage (Bad, `close` badge) for `MessageSeconds`; on P the message wraps to 2 lines at 16 | 0.5 s after the refusal |
| P6 | Prizes, perk legend on / off | the Legend row is present or absent (the list closes up) | 1 s |
| P7 | Prizes, long names | tiles with 2-line names | 1 s |
| P8 | Prizes, owned | check badges on owned tiles | 1 s |
| P9 | Prizes, opened from an Epic chip | List `CanvasPosition` at the Epic header (8 px from the top); Footer unchanged | 0.4 s after open |
| P10 | Prizes, big numbers (1,234,567) | plate stub "1.2M" at 20 | 1 s |
| C1 | Customize, 0 items | Hero count "0/150" with the bar at 0 (a dashed track); List = EmptyCard: 3 ghost discs + primary "Spin" (160x44) | 1 s |
| C2 | Customize, filtered empty | EmptyCard: 1 ghost disc + secondary "Clear" (120x44) | after the filter tap |
| C3 | Customize, 1 item | one section, one tile | 1 s |
| C4 | Customize, 150 items | full scroll; 11 chips scroll sideways | 1 s, then scrolled to the end |
| C5 | Customize, equipped | check badge on the tile (Good disc, `check` icon) | 0.5 s after the tap |
| C6 | Customize, perk rack worn / paused | the Rack row at the top of the list; paused tokens dimmed, with the reason line | 1 s |
| C7 | Customize, pressed | the tile at scale 0.94 | while held |
| C8 | Customize, held 0.5 s (perk tile) | PlateMessage (info, `help` badge) with the perk's short line; no equip | 0.6 s into the hold |
| E1 | Emotes, empty | Hero "0/12"; EmptyCard + primary "Spin" | 1 s |
| E2 | Emotes, 1 / 12 items | grid | 1 s |
| E3 | Emotes, long name | 2-line tile names | 1 s |
| E4 | Emotes, seated | PlateMessage (Bad) "Emotes are off while seated"; the window stays open | 0.3 s after the tap |
| S1 | Shop, loading | both PackRows as skeletons (dim, with the spinner icon in the Buy slot); Footer shown | before `GetShop` answers |
| S2 | Shop, unavailable | Packs replaced by a NoticeCard (`lock` icon 44 + 2 lines at 16); Footer hidden | after the failure |
| S3 | Shop, restricted | NoticeCard (`controller`/ticket icon + 2 lines); Footer hidden | after the reply |
| S4 | Shop, both packs | as the layout | 1 s |
| S5 | Shop, a disabled pack | that Buy shows the `lock` icon + "Soon", disabled (50%) | 1 s |
| S6 | Shop, pending | the pressed Buy loading, the other disabled | while the prompt is open |
| S7 | Shop, refused | PlateMessage (Bad) "Can't buy right now"; buttons back to default | 0.5 s after |
| N1 | Snack Bar, 0 tickets | every BuySlot = goalBar "N more"; the plate stub reads 0 | 1 s |
| N2 | Snack Bar, some affordable (6) | Buy on the 6-or-less snacks, goal bars on the rest | 1 s |
| N3 | Snack Bar, 1,234,567 | all Buy; stub "1.2M" | 1 s |
| N4 | Snack Bar, pressed / pending | Buy at 0.94 / loading; the others disabled while pending | while held / waiting |
| N5 | Snack Bar, refused | PlateMessage (Bad); Buy back to default | 0.5 s |
| N6 | Snack Bar, first open of the session | PlateMessage (info) "Tap your snack to eat it"; on P the stub hides during it | 0.5 s after open |
| H1 | How to Play, list | rows | 1 s |
| H2 | Guide, longest guide (Mancala) | page scrolled to the end; nothing clipped | 1 s, then the end |
| R1-R4 | Results, gains 0 / 1,234 / 12,345 / 1,234,567, each with a 2-line note | stub width and font per the Results table | 1 s after open (count-up done) |
| X1 | Any window, reduced motion | rects identical to the default; no tweens | at once |

*Intended overlaps (the only ones allowed; each element carries `IntendedOverlap` with exactly this reason, and it covers overlaps only inside its scope):*

| Reason (attribute text) | On | Scope | When |
|---|---|---|---|
| `marquee bulbs on the plate edge` (exists) | the plate's Marquee | Plate | always |
| `perk badge on the item art corner` (K0-a, on the `Perks.token` root) | PerkToken over a tile's disc | that tile | perk items |
| `state badge on the tile corner` | the check or play badge over the disc | that tile | owned, equipped or emote |
| `rarity pips badge on the chip corner` (exists, the wheel menu's text) | Pips on a disc or key | that disc or key | always |
| `odds pie: arcs painted one over another inside two half discs` (exists) | the Prizes hero pie | Pie, `IntendedScope = "inside"` | always |
| `goal bar fill under its label` (exists) | goalBar Fill | that bar | can't afford |
| `ticket stub art: notches, perforation and value are one object` | the stub root | stub, inside | always |
| `ticket dispenser art: the stub comes out of the slot` | the dispenser slot's lower lip over the big stub's top 4 px | Hero (Shop) | always |
| `snack cup art: parts of one drawing` | the cup's stripes, lid and straw | Hero (Snack Bar) | until the sticker is uploaded |
| `mascot on its stage` | Tix over the stage ellipse | Hero (How to Play) | always |
| `badge on the door sticker` (K0-c) | `Door` Badge | the door | HUD |
| `wheel art: parts of one object` with `IntendedScope = "inside"` (K0-d) | `UI.wheelArt` root | wheelArt | gallery |

**Designed out (never to be declared):**
- a toast over any window: errors and notices go to the PlateMessage, and other toasts wait until the panel closes
- a tile text label under an invisible overlay button: the tile itself is the button
- the HUD counter or touch controls over a panel: Modal hides them on phones
- a pill over a tile's name: no "Owned ✓" or "Equipped ✓" pills any more
- the stub notches poking out
- the Results note touching the buttons

*No-overlap check (every pair must keep at least the gap shown, in every state above; px for L / P / T):*

| Pair | L | P | T | Arithmetic (L) |
|---|---|---|---|---|
| Panel and the safe-area edge | 19.5 / 30 | 43-100 / 16 | 167-227 / 207-327 | 323 - 284 = 39, halved |
| Plate and Body | 8 | 8 | 8 | 48 + 8 = 56 |
| Back, Title, Stub, Close (neighbours) | 8 | 8 | 8 | 12 + 44 + 8 + 430 + 8 + 112 + 8 + 44 + 4 = 670... the kit places them by offset; the spec checks |
| Title ink and the Marquee | 1 (vertical) | 1 | 1 | bulbs end at y 10, ink starts at 11 |
| Hero and Main | 8 | 8 | 16 | 200 + 8 + 458 = 666 |
| Main regions (FilterBar, List, Footer, ActionRow) | 8 | 8 | 8 | prizes: 152 + 8 + 44 = 204; customize: 44 + 8 + 152 = 204 |
| Tile and tile | 8 | 8 | 8 | 4 x 104 + 3 x 8 = 440 of 448 |
| Tile name and the bottom edge | 6 | 6 | 10 | 72 + 38 = 110 of 116 |
| Badge and badge (token, state) | 28 | 28 | 40 | the token ends at 32, the state badge starts at 78 |
| RarityKey and key | 8 | 8 | 12 | 4 x 44 + 3 x 8 = 200 of 204 |
| Pie and the keys | 8 | 16 | 16 | 140 + 8 + 44 = 192 of 200 |
| CostStub and SpinSlot | 8 | 8 | 8 | 88 + 8 + 362 |
| PackRow and PackRow, Packs and Footer | 8 | 8 | 8 | 56 + 8 + 56 + 8 + 64 = 192 of 204 |
| SnackRow and SnackRow | 8 | 8 | 8 | rows `AutomaticSize`, list Padding 8 |
| Snack Info and BuySlot | 8 | 4 (vertical) | 8 | 44 + 8 + 260 + 8 + 120 = 440 |
| GameRow and GameRow | 8 | 8 | 8 | |
| Results: Hero and Note, Note and Buttons | 8 / at least 4 (spacer) | 8 / 10 | 8 / 10 | 256 of 260 |
| Results stub and meter | 18 | 18 | 18 | 279 + 18 + 64 = 361 of 376 |
| PlateMessage and Close / Stub | 8 | 8 (stub hidden) | 8 | |
| Any toast or banner and a Panel | never | never | never | Modal plus plate messages |

*Device x window pass table (worst state; each cell is checked by `menuwindows.spec` from `MenuLayout` and by `overlap-audit.luau` in Studio):*

| Window | L 750x323 | P 401x720 | T 1375x974 |
|---|---|---|---|
| Prizes | pass: 204 = 152 + 8 + 44; 4 tiles 440 of 448; hero 192 of 200 | pass: 554 = 144 + 8 + 254 + 8 + 96 + 8 + 44 - 8 (list fill); keys 264 of 329 | pass: 560 = 444 + 8 + 48 + 8 + 52; 5 tiles 632 of 670 |
| Customize | pass: 44 + 8 + 152; hero 170 of 204 | pass: 44 + 8 + 350 = 402; hero 288 of 329 | pass: 44 + 8 + 508 = 560 |
| Emotes | pass | pass: 3 columns 328 of 335 | pass: 3 columns 376 of 470 |
| Shop | pass: 120 + 8 + 64 = 192 of 204; stub 224 in a 232 bay | pass: 120 + 8 + 84 = 212 of 312 | pass: 136 + 8 + 64 = 208 of 440 |
| Snack Bar | pass: rows grow, list scrolls | pass | pass: 7 x 60 = 420 of 520 |
| How to Play | pass | pass | pass: 5 rows x 64 = 320 of 520 (2 columns) |
| Guide | pass: scrolls | pass | pass |
| Results (4 gains) | pass: 256 of 260 | pass: 256 of 266 | pass: 256 of 266 |

**States** —

| Window | State | Looks like | Says |
|---|---|---|---|
| Prizes | Default | The odds board (the pie in the wheel's trim with four keys), the rarity sections with tiles, the cost stub and a gold Spin | title (wheel name), "Spin" |
| | Can't afford | Goal bar in the Spin slot, filled in proportion, with a ticket icon; a tap nudges it with Denied | "51 more" |
| | Empty rarity | Dashed key and header at 45%; the tiles row shows one dashed ghost disc; the Spin slot shows the dashed Soon plate if the wheel cannot spin | "Coming soon" (policy wording, kept) |
| | Loading | Spinner in Spin (`setButtonState` loading) | none |
| | Error | PlateMessage, Bad tone, `close` badge | "Couldn't spin. Try again." (server codes map to short strings) |
| | Busy (a wheel is turning) | PlateMessage | "Wait for the wheel to stop." |
| Customize | Default | The `door_style` sticker with "37/150" and a green bar; chips; sections of kit tiles | "Customize", "All", kind names |
| | Empty | Hero "0/150", bar track dashed; 3 ghost discs; primary Spin with the `wheel` icon (opens the Prize Wheels) | "Spin" |
| | Filtered empty | 1 ghost disc; secondary Clear with the `close` icon (clears every filter) | "Clear" |
| | Equipped | Check badge pops onto the tile; the tile fill lifts to `Good` at 85% transparency (colour is never the only signal: the badge carries it) | none |
| | Emote item | Play badge on the tile; a tap opens Emotes with that tile pulsed once | none |
| | Held (perk) | PlateMessage, info tone | e.g. "Walk faster" |
| | Error (equip refused) | PlateMessage, Bad | "Couldn't equip. Try again." |
| Emotes | Default | The `door_emotes` sticker with "5/12"; emote tiles (emote glyph on a rarity disc) | "Emotes" |
| | Empty | ghost discs + primary Spin | "Spin" |
| | Seated | PlateMessage, Bad; the tile nudges; the window stays | "Emotes are off while seated" |
| Shop | Loading | Skeleton rows, spinner in each Buy, footer visible | footer only |
| | Default | Dispenser hero with your tickets; two equal PackRows: pack art, "+100" / "+300", secondary "R$ 50" / "R$ 150" | footer lines |
| | Disabled pack | `lock` icon + "Soon", 50% | "Soon" |
| | Pending | The pressed Buy shows the spinner; the other is disabled | none |
| | Refused | PlateMessage, Bad | "Can't buy right now" |
| | Unavailable | NoticeCard with the `lock` icon | "The shop is closed right now." / "Your tickets are safe." |
| | Restricted | NoticeCard with the ticket icon | "Packs aren't available on your account." / "Keep earning by playing!" |
| | Purchase landed | The hero stub counts up and swells; Collect | none |
| Snack Bar | Default | Cup hero (sticker later); 7 rows with snack discs, names, "8 bites", and a Buy (ticket + price) or a goal bar | "Snack Bar" |
| | Can't afford | goal bar "3 more" (the button slot is disabled-looking: dim fill, dashed outline, no gold) | "more" |
| | Pending | spinner in that Buy; the other Buys disabled | none |
| | Success | the plate stub counts down, the snack disc pops, Crunch; PlateMessage (good) | "Enjoy your Pixel Pizza!" |
| | Refused | PlateMessage, Bad | "Can't buy that now" |
| | First open | PlateMessage, info, once per session | "Tap your snack to eat it" |
| How to Play | Default | Tix pointing at the list; GameRows with a game disc, place and player icons | "How to Play" |
| Guide | Default | Tix with the game disc; Where, Goal, Steps (numbered pips), Win, Controls, Tickets rows with icons | guide copy (D6, unchanged except the sizes) |
| Results | Big numbers | The stub widens, then steps from 48 to 26 | "+1,234,567" |
| Every window | Locked | Not applicable: no window is locked. Seated (Emotes) and restricted (Shop) are their locked states | |
| Every window | Reduced motion | identical layout, no tweens | same copy |

**Feedback map** —

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced-motion fallback |
|---|---|---|---|---|
| Open any window | panel pop 0.96 to 1; marquee bulbs run one lap | `BrickPop` (vol 0.25) | 0.15 s Quad Out; 0.6 s chase (`ChaseSeconds`) | full size at once, bulbs lit |
| Close / Back (`arcadeButton`) | sinks to 0.94 | `BrickPop` (0.25) | 0.08 s down, 0.12 s up | no scale; sound |
| Tap a tile, chip, key, row, Spin or Buy (`chunkyButton`, `kitTile`) | press pop 0.94 | `BrickPop` | 0.08 / 0.12 s | no scale; sound |
| Tap a rarity key or a wheel-list chip (Prizes) | the List scrolls to that header; its pips flash white once | `BrickPop` | `CanvasPosition` tween 0.3 s Quad Out; flash 0.3 s | jump to the position; no flash |
| Spin or Buy waiting on the server | spinner in the button | none | spinner turns 1 rev/s | static hourglass (`spinner` icon) |
| Tap a goal bar | bar nudges 1.04 | `Denied` (0.3) | 0.15 s | no scale; sound |
| Goal reached while open | the bar fills, then turns into Buy or Spin with a pop | `Collect` | fill 0.3 s; pop 0.25 s Back Out, peak 1.12 (6.7 px per side at 120 wide: fits the 8 px gap) | final state at once; sound |
| Equip (server confirms) | check badge pops in on the tile; the hero count does not change | `Point` (0.5) | badge 0 to 1 over 0.25 s Back Out | badge at once; sound |
| New item won (State changes while open) | the hero count ticks up and the bar grows | `Collect` | count-up 0.4 s (`CountUpSeconds`) | final value |
| Hold a perk tile 0.5 s | a ring fills around the PerkToken during the hold, then the PlateMessage | none | 0.5 s linear | message only |
| Tap an emote (standing) | tile pop; the window closes | `BrickPop` | 0.15 s fade | closes at once |
| Tap an emote (seated) | tile nudge; PlateMessage | `Denied` (0.3) | 0.15 s | message only |
| Shop Buy | pop, then spinner; the platform prompt opens | `BrickPop` | as above | as above |
| Tickets land after a purchase | the hero stub counts up and swells | `Collect` | 0.4 s count-up; swell 1.12 over 0.18 s | final value |
| Snack bought | the plate stub counts down; the snack disc pops; PlateMessage (good) | `Crunch` | count 0.4 s; disc 1.1 over 0.25 s Back Out | final values; sound |
| Any refusal or error | PlateMessage, Bad tone with a badge | `Denied` (0.3) | cross-fade 0.15 s each way; holds `Config.WheelSpin.MessageSeconds` | swaps at once |
| Filter chip | the chip fills Accent; the list re-renders | `BrickPop` | none (no list animation) | same |
| Results stub count-up (existing) | rolls to the gain; the stub width is set once from the final value before the roll, so it never resizes mid-count | `Point` (existing) | existing | existing |

**Reward moment** — These are browse and buy windows. The only reward moments are small and earned:
- **Snack bought:**
  - Payoff (0.1 s): Crunch, the disc pop and the stub counting down by the price.
  - Next goal: "Enjoy your X!" on the plate for 3 s. No upsell, no "buy another".
- **Equip:** pop 0.25 s, then the check badge.
- **Collection grows** (a prize won while Customize is open): count-up 0.4 s on the hero ("37/150" to "38/150") with the bar.
  - That is the next goal: the shelf, never a respin prompt. Same reasoning as `wheel-engaging.md`.
- **Results big numbers:** the existing count-up and fly-in are unchanged. The stub now holds "+1,234,567" without overflow.

**Copy** — exact strings (titles at most 3 words, buttons 1 word or icon plus number):
- **Titles:** wheel name ("Basic Wheel", "Epic Wheel", "Super Epic Wheel") · "Customize" · "Emotes" · "Shop" · "Snack Bar" · "How to Play" · game name (`Config.GameNames`).
- **Buttons:**
  - "Spin" (primary; with the `wheel` icon in empty states)
  - "Clear" (with `close`)
  - Shop Buy: the server's price "R$ {n}"
  - Snack Buy: ticket icon + "{price}"
  - "Soon" (with `lock`)
  - Close and Back are icons only (`close`, `back`) with the `Label` attributes "Close" and "Back".
- **Goal bars:** "{n} more" with the ticket icon.
- **Prizes (policy wording unchanged, K2-b):**
  - Headers "{Rarity} · {odds}% · {count} prizes" (the singular is "prize")
  - "Each prize: {x}%"
  - "Coming soon"
  - "Odds are rounded, so the odds shown may not add up to exactly 100%."
  - "Duplicates refund tickets: Common {n} · Rare {n} · Epic {n} · Legendary {n}"
  - "Perks" (legend)
  - Rarity keys: "{odds}%".
- **Customize:**
  - "All {n}/{N}"
  - chip counts "{n}/{N}" (kind and rarity carry icons or pips, no words)
  - headers "Pets", "Hats", "Backs", "Moves", "Emotes" (the `ChipLabels`, one word each) + "{n}/{N}"
  - hero "{n}/{N}".
- **Shop:**
  - Footer line 1 (`wheel` icon): "Tickets spin wheels with random prizes, odds shown." (8 words)
  - Footer line 2 (`star` icon): "Everything can be earned by playing." (6 words)
  - Amounts "+{tickets}"
  - Unavailable: "The shop is closed right now." / "Your tickets are safe."
  - Restricted: "Packs aren't available on your account." / "Keep earning by playing!"
- **Snack Bar:** notes "{uses} bites" (food) / "{uses} sips" (drink).
- **Plate messages:**
  - "Couldn't spin. Try again." · "Wait for the wheel to stop." · "Spins use earned tickets"
  - "Couldn't equip. Try again." · "Emotes are off while seated"
  - "Can't buy right now" · "Can't buy that now" · "Enjoy your {snack}!" · "Tap your snack to eat it"
  - perk short lines from `Config.Perks.Kinds[k].short`.
  - The server's raw strings are never shown; they map to these.
- **Guide:** section heads "How to play", "How to win". Everything else is `HowToPlay` data, unchanged (D6). The "Goal", "Controls" and "Tickets" bold labels become icons (flag, play, ticket).
- **Results:** unchanged.

**Accessibility & no-chat check** —

| Line | Result |
|---|---|
| Tap targets at least 44 px with 8 px gaps | Pass by construction. Everything with a tap is 44 px or larger, with 8 px gaps: Close, Back, chips, keys (44/56/72), tiles (104x116), Spin, Buy, goal bars, rows (56), Clear. Today's 80x36 Back and 38 px Snack Buy are gone |
| Text at least 16 px | Pass: the scale is 16 / 20 / 26 (48 on the Shop hero and Results). The 15 px hint, notes and guide text become 16; the Prizes title is fixed at 20 on P |
| At most 3 text sizes per window | Pass with the kit changes (C3): Prizes 26/20/16 (P 20/16); Customize 26/20/16; Emotes 26/16; Shop 48/26/16; Snack Bar 26/20/16; How to Play 26/20/16; Guide 26/20/16 (P 20/16); Results 48/26/16 |
| Contrast at least 4.5:1 | Pass: Text on Panel/PanelLight 13-15:1; Muted on PanelLight about 6.5:1; Accent "+100" on PanelLight about 9:1; OnAccent on Accent 11:1; rarity header colours on Ink (the list sits on the panel gradient): Common 8:1, Rare 6:1, Epic 4.9:1, Legendary 10:1; Good message text on PanelLight 6.6:1; Bad on PanelLight 3.9:1, **so messages use Text-coloured words with a Bad badge**, not Bad text (a change from `plateMessage`'s colour-only tone) |
| Colour never the only signal | Pass: rarity = colour + pips + order + %; equipped = check badge; can't afford = goal bar shape + "N more" + no gold; message tone = badge icon (close / check / help); restricted = an icon + words |
| Reduced motion | Pass: every row of the feedback map has a fallback; the layout is identical (X1) |
| Thumb zones | Pass: the panel is modal and Modal hides the touch controls on phones; Spin, Buy and tiles fall in the lower-middle of the panel |
| Gamepad / keyboard focus (U8) | First focus: Prizes the Spin slot, Customize the first tile, Emotes the first tile, Shop the first Buy, Snack the first affordable Buy, How to Play the first row, guide Back. `NextSelection` from the hero keys to the list. B or Esc = Back if present, else Close |
| No chat, little reading | Pass: cover-the-words test below |

**Ethics check** (`player-motivation`) —

| Line | Result |
|---|---|
| No loss-framed pressure, no countdown on paid items | Pass: no timers or "limited" or "new" tags anywhere; goal bars say "N more" |
| No grinding to exhaustion | Pass: caps untouched |
| Purchases separate from play | Pass: the Shop opens only from the ticket counter; no shop link on Prizes, Customize, Emotes, empty states or goal bars (empty states point to the free wheels; goal bars show tickets to earn, never "buy") |
| No decoy pricing or accidental purchase | Pass: the two packs are the same size and role, with no "best value"; Buy is never where Spin is on another screen (the Shop has no gold button) |
| No pay-to-win | Pass: cosmetics and snacks only |
| Paid random items: outcomes and odds before the spin | Pass: Prizes keeps every prize and the odds wording, and adds the odds board as its hero; `ArePaidRandomItemsRestricted` handling unchanged (the restricted plate stub shows spinnable tickets; the Shop shows the restricted card) |
| Shop footer facts (D10) | Pass in content (both facts kept in two lines of 8 and 6 words); needs the `roblox-policy-compliance` check before ship |
| Social pressure positive | Untouched |
| Works for a 9-year-old with no Robux | Pass: every window is usable with 0 tickets; empty Customize and Emotes go to the wheels; can't-afford shows the tickets to earn |

**Text budget** (words visible at once, not counting item, snack, game, wheel-as-title or product names, numbers, "R$" or policy text exempted by D6):

| Surface (device, state) | Words | Limit | What replaced the rest |
|---|---|---|---|
| Prizes, L default | 2 ("Spin", "Perks") | 20 | the odds board replaces the header sentence; tiles have art; the owned pill is a badge. Policy words (headers, "Each prize", notes) are exempt and visible: about 12 on L |
| Prizes, can't afford | 2 ("more", "Perks") | 20 | goal bar |
| Prizes, error | 4 + 1 (message replaces the title) | 20 | badge |
| Customize, L default | 4 ("Customize", "All", 2 headers) | 20 | kind icons and pips on chips; the n/N hero; badges instead of "Equipped ✓" and "Use in Emotes" |
| Customize, P default (3 headers, rack of 3 perks) | 11 | 20 | as above |
| Customize, empty | 3 ("Customize", "All", "Spin") | 20 | ghost discs instead of "Nothing yet. Spin a prize wheel to win cosmetics!" (9 words) |
| Customize, filtered empty | 3 | 20 | "Nothing matches these filters. Tap All to see everything." (9 words) becomes a ghost disc + "Clear" |
| Emotes, default | 1 | 20 | emote discs |
| Emotes, empty | 2 | 20 | "No emotes yet. Win them on the prize wheels." (9 words) becomes ghost discs + "Spin" |
| Emotes, seated | 5 | 20 | today's 9-word toast |
| Shop, default | 15 (1 + 8 + 6) | 20 | today's 28-word footer becomes 2 lines with icons; pack names become pack art + "+100"; "Coming soon" becomes "Soon" + lock |
| Shop, unavailable / restricted | 11 / 11 (footer hidden) | 20 | |
| Snack Bar, T at 0 tickets during the first-open message (all 7 rows visible) | 20 (6 + 7 "bites/sips" + 7 "more") | 20 | at the limit only in this 3 s state; L shows 4 rows (10 words). The 13-word hint became a 6-word one-time message; "Buy · 5 🎟" became icon + number; "Need 3 more tickets" became the bar |
| Snack Bar, default | 9 to 16 | 20 | |
| How to Play | 3 | 20 | "Café · 2 players" became icons; the where-text moved to the guide |
| Guide | about 60-110 | **exempt (D6)** | the guide copy is a help page opened on demand; it gets icons per row and numbered step pips. Its rewrite is out of scope |
| Plate messages | at most 6 | 6 | |
| Results | unchanged | | |

**Immersion** —
- **Heroes:**
  - Prizes: the odds board, the wheel's own pie with rarity keys.
  - Customize: the wardrobe sticker with the collection meter.
  - Emotes: the dance sticker with its meter.
  - Shop: a ticket dispenser pushing out your ticket stub.
  - Snack Bar: a striped soda cup on an orange neon shelf (later the sticker).
  - How to Play: Tix on a spotlit stage, pointing at the games.
  - Results: the gold stub.
- **Diegetic links:**
  - The Snack Bar's orange trim and the Prize window's pink trim match the places you walk to.
  - The rarity keys match the floor wheel's pedestals (pips).
  - The stickers are the HUD doors you tapped, so each window "is" its door.
  - The game discs use each cabinet's identity colour.
- **What moves and when.** Only on events: open (pop, one bulb lap), press, a key jump, equip, a purchase landing, a snack bought, a message. Nothing loops at idle:
  - no pulsing hero
  - no bobbing Tix
  - no animated dispenser
  - no chasing bulbs after the first lap
- **Cover-the-words test: pass.**
  - Prizes: a coloured pie with four ringed keys, rows of creatures in rarity rings and a gold button.
  - Customize: a T-shirt sticker over a filling bar and a closet of creatures, one with a green check.
  - Emotes: a dancer and dance discs.
  - Shop: tickets coming out of a slot, two equal grey buttons with prices, no gold button.
  - Snack Bar: a soda cup, snack pictures, ticket prices and half-filled bars.
  - How to Play: the mascot pointing at a list of game badges.
- **Arcade materials:** cabinet bezel and neon trim (pink, orange, chrome), marquee bulbs on the plate, ticket stubs (cost, wallet, gain), CRT-like lit hero bays, sticker art, ticket dispenser, spotlight stage.
- **Design review lens (`docs/design-review-lens.md`), applied to the mockup:**
  - Q1 grounded: pass (dispenser, stubs, marquee, neon trim).
  - Q2 one hero: pass (one per window).
  - Q3 typography: pass (two families; a 16/20/26 scale, with 48 only for tickets).
  - Q4 structure means something: pass (trim = place, pips = rarity, badges = state).
  - Q5 motion sparing: pass (event-only, one bulb lap).
  - Q6 copy: pass (guides, never blames: "Couldn't spin. Try again.").
  - Q7 tokens first: pass (the tables above).
  - Q8 quality floor: pass at the three sizes by arithmetic; measurement is owed by `ui-reviewer`.
  - Q9 generic defaults: **watch item**. The Shop hero risked "a big number on a gradient", so it became a dispenser object. The tile grids risk "identical card grids", answered by rarity rings, pips and badges. No cream.

**Usability and consistency self-check** (rubric in `hangout-ui-style`). Reference screens:
- `src/client/WheelMenu.luau` (the wheel list: cabinets, odds pies, goal bars, mini stubs, plate messages)
- `src/client/Results.luau` (cabinet panel, marquee, big stub, chunky buttons)
- `src/client/Door.luau` and the HUD doors (stickers, badges)

| # | Answer | Matches | Tokens and parts |
|---|---|---|---|
| U1 purpose in 3 s | A hero picture per window plus a 1-3 word title | HUD doors (same stickers) | `door_style`, `door_emotes`, `door_help` icons |
| U2 one primary | Prizes Spin; Customize and Emotes: tile taps (no gold), Spin only when empty; Shop: none (policy); Snack: Buy secondary (7 rows, no gold wall); How to Play: rows | Wheel list (gold only when affordable) | chunkyButton roles; `Accent` only on Spin and the active chip |
| U3 labelled buttons | Words or known icons (close, back, ticket price); `Label` attributes for icon buttons | Wheel list Odds button | `Icons.close`, `back`, `ticket`, `lock` |
| U4 44 px, 8 px, thumb reach | All 44 or larger with 8 px gaps (table above); actions sit low in Main | Wheel list | `Config.UIKit.MinTap` 44 |
| U5 nothing hidden | Layout map, no-overlap table, Modal hides the HUD and touch controls on phones | Wheel list + Modal | `LayoutRegion`, `IntendedOverlap` |
| U6 answers in 0.1 s | Press pop and `BrickPop` on every tap; loading spinner; plate messages | Results and wheel list | `PopScale` 0.94, `PopDownSeconds` 0.08 |
| U7 every state | States table and per-state map (P1-X1) | Wheel brief A1-A20 | |
| U8 no dead ends, focus | Close everywhere; Back on child screens; empty states have one action; focus order given | Wheel list Back | `arcadeButton` |
| U9 short copy | Text budget table; every message 6 words or fewer | Wheel plate messages | `ArcadeKit.wordCount` |
| U10 numbers readable | Stubs with fitted fonts, `formatShort` above 99,999 (plate) or 9,999 (Shop hero), units beside numbers ("+100" with a ticket) | HUD stub, Results | `Config.UIKit.Stubs` |
| U11 cost known first | Spin with the cost stub; Buy shows the price; Shop shows the server's Robux price; odds on Prizes | Wheel list | mini and title stubs |
| U12 confirm costly actions | Robux: the platform prompt confirms. Snacks: a single tap spends 5-12 tickets with no confirm (small, reversible by not buying again; today's behaviour). Spin: the existing flow, no confirm (as the wheel list) | Wheel list | |
| S1 tokens | `UI.Colors` (Panel, PanelLight, Ink, Outline, Text, Muted, Accent, AccentDeep, OnAccent, Good, Bad, Badge, Chrome, Pink, Orange), `UI.Font`, `UI.BodyFont`, sizes 16/20/26/48, radii 999/8/12/16, spacing 4/8/12/16 | | `Config.UIKit` |
| S2 kit parts only | cabinetPanel, chunkyButton, arcadeButton, ticketStub, bulbs, mascot, icon, oddsPie, itemDisc, goalBar; new heroBay, kitTile, rarityKey. No `UI.button`, no `UI.panel` direct | | |
| S3 matches references | Same plate (48, marquee, icon Close right, Back left), same 8/16 gaps, same disc-with-ring tiles and goal bars as the wheel list, same stub family as Results | WheelMenu, Results | |
| S4 nothing prototype | No default buttons, no bare "X", no "✓" pills, no emoji in source; pending icons fall back to glyphs (G-g blocked) | | |
| S5 neon-arcade feel | Trim, bulbs, lit hero bays, stubs, stickers, Tix | Results | `neonTrim` |
| S6 shared motion and sound | `BrickPop`, `Denied`, `Collect`, `Point`, `Crunch`; the press pop; the reward pop 0.25 s Back Out; `UI.reducedMotion()` | Wheel list | `Sfx` |
| S7 contrast and colour | See Accessibility; message text in Text colour with a tone badge | | |
| S8 top-game polish | Every window has art, depth and motion on events. The remaining risk: pending icons render as emoji glyphs until G-g is unblocked | | |

**Quality score** —
- Clarity 4
- Feedback 4
- Reward moments 4
- Visual appeal 4: **3 until the pending icons are uploaded**, because glyph fallbacks mix icon styles. The art request is in the pack.
- Motivation without manipulation 5
- Mobile and access 4
- Polish and cost 4
- **Immersion 4**
- **Text load 4**

Notes:
- **Immersion is 4, not 5:** the Snack Bar hero is a code-drawn cup until its sticker exists, and the game discs show letters until the game icons exist.
- **Text load is 4, not 5:** the Prizes policy text and the guide copy are exempt but still read as text. The Snack Bar on a tablet touches 20 words for 3 s.
- **Visual appeal at 3 while pending:** justified, because shipping now with glyph fallbacks is D2's recommended option. The fix is the upload, not the design.

**New tokens/components** (the main session adds them; never inline):
- **`src/shared/MenuLayout.luau` (pure):** `compute(safe, view, opts)` returns `{ mode, panel, rects = { Plate, Hero, Main, List, FilterBar, Footer, Action, ... }, sizes = { tile, key, titleSize, columns } }` for views `prizes`, `customize`, `emotes`, `shop`, `snack`, `help`, `guide`, and `results` (the stub row). The numbers in this brief are its tests.
- **`UIArcade.cabinetPanel` opts:**
  - `titleSize` (a fixed TextSize, TextScaled off)
  - `parts.message(text, tone)`: tone `"bad" | "good" | "info"`, a 24 px badge (`close`, `check`, `help`) plus Text-coloured words. Moved from `WheelMenu.plateMessage`; the wheel menu uses it too.
  - The stub hides while a message shows in `narrow` mode.
- **Exports from `WheelMenu` into the kit** (`UIArcade`): `oddsPie`, `itemDisc`, `pips`, `goalBar`. The wheel menu calls the kit versions.
- **`UI.heroBay(parent, size, trim?)`:** a Frame named `Hero`. It has an Ink-to-PanelLight radial gradient, an inner ring frame inset 3 px (paints only its UIStroke: Chrome, or the window's trim at 40%), corner 12, and `LayoutRegion = "Hero"`.
- **`UI.kitTile(parent, item, opts)`:** a TextButton tile. It has `itemDisc` and pips, a name (2 lines, Gotham 16), a state badge (`check`, `play`), `Perks.markTile`, the press pop and `size = "compact" | "regular"`. It replaces `UI.itemTile` in Menus; `itemTile` is kept for any other caller.
- **`UI.rarityKey(parent, rarity, percent, size, onClick)`.**
- **`UI.ticketDispenser(parent, size, tickets)`** (Shop hero) and **`UI.snackCup(parent, size)`** (Snack Bar fallback hero).
- **`UI.chunkyButton`:** draws `opts.icon` with `UI.icon` as a child in a horizontal list [icon, text], so uploaded PNGs render. Its `textSize` is a fixed size (TextScaled off; default 20; 26 for the Shop Buy).
- **`ticketStub`:**
  - `ClipsDescendants = true`
  - `opts.grow` / `opts.maxWidth` (big)
  - `set` uses `ArcadeKit.stubFontSize(text, boxWidth, sizes)` (the largest size whose estimated width fits; floor 16)
  - `IntendedOverlap` as listed.
- **`ArcadeKit.formatShort(n)`:** "123K", "1.2M". **`ArcadeKit.stubWidth(text, size)`.**
- **`UI.icon` glyph labels** get the attribute `Glyph = true`, so the text-size histogram skips pictograms.
- **`Config.UIKit` additions and changes:**
  - additions:
    - `PerkTokenMin = 28` (spec)
    - `TileCompact = { w = 104, h = 116, disc = 64 }`
    - `TileRegular = { w = 120, h = 140, disc = 80 }`
    - `RarityKey = { short = 44, narrow = 56, wide = 72 }`
  - changes:
    - `Stubs.title.font` 22 to 20
    - `Stubs.mini.font` 18 to 16
- **`Perks.token`:** size = max(size, `PerkTokenMin`); icon box = max(20, floor(size x 0.72)).
- **`Icons`** (glyph fallbacks, art pending; white PNGs from Lucide, Tabler or Kenney):
  - Snacks: `snack_fries`, `snack_nachos`, `snack_pizza`, `snack_bagel`, `snack_slush`, `snack_pretzel`, `snack_soda`.
  - Small UI: `bite`, `sip`, `place_cafe`, `place_arcade`, `players`.
  - Games: `game_Checkers`, `game_Mancala`, `game_FourInRow`, `game_Snake`, `game_SpellVolley`, `game_BrickBuddies`, `game_SnackDrop`, `game_BasketToss`, `game_RunEscape`, `game_MountainRacers`. Their fallback glyph is the game's initial letter, not an emoji.
  - `door_snack` (full-colour sticker, a Decal like the doors).
  - `close` and `back` already exist.
- **`Snacks.luau`:** an `iconKey` per snack (D3), with prices unchanged.

**Acceptance criteria** — [ui], each measured on phone landscape 750x323, portrait 401x720 and tablet 1375x974 safe, in every state P1-X1:
- [ ] UI-1 [ui] Each window's panel equals the brief's size ±1 px; Hero and Main rects equal `MenuLayout` ±1 px.
- [ ] UI-2 [ui] Hero share is at least 0.20 on every window and device (measured `Hero` area / panel area).
- [ ] UI-3 [ui] Every tap target is at least 44x44 px, with at least 8 px between neighbours (keys, chips, tiles, Buy, Close, Back).
- [ ] UI-4 [ui] Text sizes per window are at most 3 and drawn from {16, 20, 26, 48}. No label is under 16 px or reports `TextFits = false`. Pictogram glyphs are excluded via `Glyph = true`.
- [ ] UI-5 [ui] The `overlap-audit` reports 0 unintended pairs, own gui and all guis, in every state. The intended pairs carry exactly the reasons in the table.
- [ ] UI-6 [ui] Words visible are at most the Text budget table's numbers (`ArcadeKit.wordCount` with the name exemptions); each plate message is 6 words or fewer.
- [ ] UI-7 [ui] Each press shows the pop within 0.1 s (the next frame) and plays `BrickPop`. Reduced motion: no tween is created (count of active tweens = 0) and the rects are identical.
- [ ] UI-8 [ui] Prizes: tapping each rarity key scrolls the List so that the rarity's header top is 0-16 px from the List top within 0.4 s; the same holds when opened from a wheel-list chip (K2-f).
- [ ] UI-9 [ui] The Results stub value fits (TextBounds within the value box minus 2 px from the perforation) for 0, 1,234, 12,345, 123,456 and 1,234,567 at the sizes in the Results table. The Note and Buttons gap is at least 4 px with a 2-line note.
- [ ] UI-10 [ui] The plate title never moves when a stub value changes. On narrow, the stub hides while a message shows and returns after `MessageSeconds`.
- [ ] UI-11 [ui] The Shop shows no Accent-filled button and no `Tix` instance; both Buy buttons have equal size and `Role = "secondary"`.
- [ ] UI-12 [ui] In every can't-afford state there is an icon and the missing number ("N more"); no Accent fill on a disabled slot.
- [ ] UI-13 [ui] Nothing animates at idle: 2 s after open, the count of playing tweens in the Menus gui is 0.

**Decisions (my recommendation on each proposal):**
- D1, one pack K0-K5: agree.
- D2, ship with glyph fallback: agree, with Visual appeal 3 until the upload.
- D3, 7 snack icon entries: agree; add `door_snack` and the 10 game icons as optional.
- D4: agree, out of scope.
- **D5, hero share 0.2 with a 200 px column: agree (option a).** Lists keep at least 3 rows; tile grids are bounded by the 204 px body either way.
- D6, policy and guide copy exempt: agree.
- D7, the tile is the button: agree.
- D8, scroll to the rarity: agree, plus the rarity keys.
- D9, game visuals: agree, with letter-fallback discs in identity colours until the icons exist.
- D10, the two-line footer: agree, with the copy above; needs the policy check.
- D11, neutral disc: agree.
- D12, errors on the plate: agree, **with one change**: plate messages use a tone badge and Text-coloured words. Bad text on PanelLight is 3.9:1, under 4.5:1, and today's `plateMessage` signals by colour only.

**Conflicts with the spec (names, sizes, copy):**
- C1. G-c "with every enabled gui together" depends on `Modal.luau` (already built), not on this card. Note it in the pack; no work.
- C2. K0-g needs a small Results layout change: the content becomes a list, the aspect constraint is dropped and the notches clip. The pack lists "the rest of the Results card" as out of scope. Daniel to allow it, or K0-g stays red on portrait.
- C3. G-d needs kit changes the spec does not list:
  - fixed plate title size
  - fixed `chunkyButton` text size
  - `Stubs.title.font` 22 to 20 and `mini.font` 18 to 16 (these also change the wheel list: G-k regression)
  - `Glyph = true` on icon glyphs, excluded by the measuring script.
- C4. G-j says the hero is "art (not text)". The Prizes hero holds the % on its keys, and the Customize and Emotes heroes hold an n/N number. I read "not text" as "no words"; numbers are allowed.
- C5. K3-a "use in Emotes" is now a play badge, and a tap **opens Emotes** instead of a toast sentence. A behaviour change; it needs Daniel's approval.
- C6. K4-e and K4-g: the Snack Buy shows ticket icon + price (no word "Buy"); can't afford shows a goal bar "N more". The spec says "price as ticket stub or icon": consistent. The word "Buy" disappears from the Snack Bar.
- C7. K4-f "Snack Bar hint at most 8 words" becomes a once-per-session plate message of 6 words, not a standing line.
- C8. The Shop rows no longer show the product name ("Ticket Pack (Small)"). The amount "+100" and the pack art say it, and the platform prompt shows the name. Daniel to confirm; if he wants names, the row on L needs Buy at 112 and the name at 20 truncating, which the brief rejects.
- C9. Panel max sizes change: Prizes 560x640 to 960x640, Customize 620x640 to 960x640, Emotes 420x520 to 720x560, Shop 520x600 to 720x520, Snack Bar 560x600 to 800x600, How to Play 520x560 to 800x600, Guide 520x620 to 800x600. Not in the spec; `MenuLayout` owns them.
- C10. The restricted and unavailable Shop strings are shortened ("The shop is closed right now." instead of "The shop is unavailable right now."; "Packs aren't available on your account." / "Keep earning by playing!"). The Shop footer line 1 reads "odds shown", not "published odds". The `roblox-policy-compliance` check covers it.
- C11. G-i says the guide trim is Chrome. The guide's game disc carries the identity colour, so the trim stays Chrome: no conflict, noted.

**Mockup** — docs/ui/menus-kit-pass.html
