## UI brief: Prize wheels that show what you can win (menu list, spin, reveal, Prizes & odds, floor wheel and showcase)
Card: Show what the prize wheels can give (`wheel-engaging`) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

**Lessons applied** (`docs/quality-lessons.md`): the wheel row (2026-11-02: real prizes, rarities and odds visible before the spin, on both the menu wheel and the world wheel); "bar of top Roblox games" (2026-11-01: no prototype look; every surface is an arcade object with depth); sign-fits-mesh (2026-11-02: the floor decal and the pedestal pip decals must fit their faces exactly, with no frame, square corners or z-fighting); flaw-review rule (2026-11-02: front, back, side and 3/4 review of the decal, the pedestals and every showcased model before approval, table below); ask for approvals in chat (open questions at the end go to Daniel, not into the code); **no overlap** (2026-11-02, `hangout-ui-style` "No overlap": Daniel saw wheel-screen elements overlapping in odd, unpredictable ways. This revision adds a per-device layout map built by construction, a list of intended layers, a no-overlap table, and audit and spec acceptance criteria).

**Spec corrections found while checking `src/` (the main session should fix the card pack):**
1. **The icons claim is wrong (re-verified 2026-11-02).** `Catalog.luau` has **145** `icon = "rbxassetid://…"` entries (grep count). Every pet, hat and back item in waves 1 and 2 has an icon id. Only the 5 animations and emotes (FootTapper, ArcadeStrut, BigWave, VictorySpin, ArcadeChampion) have none. The wave-2 header comment (`Catalog.luau:88-90`) now correctly says "Every item has an icon", so the stale "No icons yet" comment is gone. The card pack is what still makes the wrong claim. The chips can show **real item art** for 145 of 150 prizes. The kind glyph is a loading or failure fallback (and the art for the 5 moves), not the normal look. `UI.itemArt` still writes the kind *word* as its placeholder (`UI.luau:163-169`); this brief replaces it with a glyph (New tokens). Live loading of these ids is still unverified (memory: generated assets are owned by Daniel's user, the place by the group). Verifying it is an acceptance criterion.
2. **`docs/design.md` "Launch set" still says a 40-item pool** (16/12/8/4). The spec and Catalog say 150 (60/45/30/15). The design doc needs updating. I did not recount the per-rarity split.
3. **"Order Common, Rare, Epic, Legendary in spin direction" is ambiguous.** It has to mean the order in which the *pointer meets* the arcs. Then every arc is entered from the next-lower rarity, except Common, which is entered from Legendary (the wrap). On Super Epic, Common is 36 degrees, so the 30-degree rule plus the 4-degree edge rule leave a landing window of only 30 to 32 degrees. That is feasible, but tight. Geometry is defined below.
4. **The ticks need a cap.** At peak speed, 5 turns in 3.2 s with Quart Out starts near 2,250 deg/s, about 150 pegs a second. Ticks are limited to one per 0.05 s (`Sfx` already has `MIN_GAP = 0.05`), so at most 20 per second. They become one per peg as the wheel slows.
5. **The floor wheel already pairs red and gold.** The pointer is red (235,60,60) and the rim is gold Metal (240,190,70). The rim at rest is also so close to the Legendary flash (`GOLD` 255,215,70) that the flash barely reads; only the material changes. The rim should rest cream-chrome and the pointer should turn teal.
6. **The quality-lesson row says "a featured jackpot".** That conflicts with the repo's no-jackpot rule. I resolve it as one equal featured chip per rarity plus the 3D showcase, and suggest rewording the lesson to "featured prizes".
7. **Trends guidance changes the reveal.** No "new" tags on the reveal, and pet backgrounds stay neutral. Today's "New! Find it in Customize." goes, and the chips use a neutral disc with a rarity ring, not a rarity-coloured fill.
8. **Silent failure in `Menus.playSpin`.** It returns without a word if `Catalog.get(result.itemId)` is nil, leaving an empty "Prize Wheels" window. `spin()` also has no loading state while `InvokeServer` yields. Both are covered under States.
9. **The overlaps Daniel saw have known causes in today's code** (`tests/specs/menulayout.spec.luau` KNOWN, `docs/reviews/ui-audit-2026-11-02.md`):
   - The reveal card sits on the lower part of the spun wheel on portrait and tablet (5,163 to 24,257 px²), placed with free offsets (`Position = UDim2.new(0.5, 0, 1, -(rowHeight + 8))`).
   - The global toast (`Main.client.luau:175`, its own ScreenGui at DisplayOrder 20, 80% wide, under the doors) lands on the panel's title row and Close button when a wheel message fires.
   - The prizes footer uses fixed 18 and 34 px note heights, so wrapped notes spill.

   This brief removes all three by construction (layout map below) instead of declaring them.

**Player goal & moment** — A 9-15 year old on a phone who has just earned tickets (or walked up to the Prize Hall wheel) wants to know in the next 10 seconds: what can I win, which wheel is worth it, and can I spin now? After the spin they want to see the prize and where it went. The screen answers with pictures: three wheel cabinets, each an odds pie, four real prizes with their chance, the cost on a ticket stub, and either a gold Spin button or a bar showing how close they are.

**Trend & benchmark** —
- **Trends followed:** ui-designer guidance (phones first, no chat, readable without reading). Pet tiles and the reveal show silhouette and rarity colour first plus a "Pets n/N" shelf count. There are no "new", "limited" or "last chance" tags, and tile backgrounds stay neutral. **This changed the design:** the reveal shows "Pets 13/58" instead of "New!", and chips are neutral discs with a rarity ring rather than a rarity glow fill. Also: rewards stay proportionate and honest, with no countdown near a paid random item (the showcase swaps with no timer).
- **Ignored:** nothing relevant.
- **Pattern 1, odds next to the buy action (M):** platform stores require loot-box odds before purchase (App Store guideline 3.1.1, added December 2017, per [PC Gamer](https://www.pcgamer.com/apple-now-requires-app-store-games-to-disclose-loot-box-odds/) and [Fenwick](https://www.fenwick.com/insights/publications/apple-now-requires-disclosure-of-loot-box-odds)). It is usually met with a "rates" link to a text table. What we do better: the odds are the **shape of the wheel itself**, and each wheel shows its percentage on every featured prize. A child sees "Legendary is a sliver here and a big slice there" with no reading. The full table stays one tap away.
- **Pattern 2, featured-prize banners (L, my observation of common mobile gacha screens, a hypothesis):** the top prize is shown huge and the rest small. It sells well, but it makes the rare item look typical. What we do differently: all four featured chips are the same size, each carries its own percentage, and the "showcase" lives in the world as four equal pedestals.
- **Pattern 3, the physical game-show wheel (L as UI practice; near-miss effect M):** pegs, a flapping pointer and ticks that slow make a wheel feel real. Many mobile wheels also slow into a creep beside the big prize. That near-miss effect raises the urge to play again ([Clark et al. 2009, Neuron](https://doi.org/10.1016/j.neuron.2008.12.031), adults, M). What we do better: we keep the pegs, ticks and flapper, but the landing is computed so the last 20 degrees never cross a higher rarity. Speed only falls, and nothing celebrates during the slowdown.
- **Pattern 4, constraint-driven responsive layout (M: platform practice; Roblox's `UIListLayout` flex and `UIFlexItem`, and auto layout in common design tools):** best-in-class mobile screens are laid out as stacks and rows that the engine spaces, so a long name or a big number pushes its neighbours instead of covering them. What we do better: every region on every wheel screen is a named list or flex item with a minimum gap. A Lune spec computes the rects from the same numbers the code uses, and a Studio audit measures every state on three devices, so an overlap fails a test instead of reaching a player.

**Layout** — Built with `UI.cabinetPanel` (pink trim: the wheel's place colour, `UI.PlaceColors.Wheel`), `UI.ticketStub`, `UI.chunkyButton`, `UI.bulbs` (the plate's marquee), `UI.rays`, `UI.flyTickets`, and the new `UI.oddsPie` and `UI.prizeChip`. Panel `maxSize` is 960x640 (today 560x640) on every wheel screen. It is one screen at a time, as now. All sizes come from the pure `WheelLayout` module (New tokens), so the code and the layout spec share one source.

*Wheels list ("Prize Wheels")*
- **Phone landscape 750x381 (323 usable), the binding layout:**
  - Panel 690x284. The plate (48) holds the title, the ticket stub (spinnable tickets) and Close. Body 666x204.
  - Three wheel cabinets side by side, each 216.67x204, with 8 px gaps and 8 px padding.
  - Row 1 (68): the mini odds pie (68 px) on the left. On the right, the wheel name (20 px) over the cost on a mini ticket stub (about 74x30).
  - Row 2 (60): four prize chips, 44x60 each with **8 px gaps** (disc 40, % under it at 16 px).
  - Row 3 (44): Spin (flex, primary) and Odds (88 wide, secondary, list icon).
  - Total 68+60+44, plus 2 gaps of 8, plus 16 padding, = 204 of 204. It fits exactly; the spec guards it.
- **Phone portrait 401x778 (720 usable):**
  - Panel 369x634. Three cabinets stacked, each 345x168, with 8 px gaps and the stack centred (17 px spare top and bottom).
  - The pie (92) spans the first two rows on the left. On the right are the name and cost stub (30), then the four chips (50x62, disc 42).
  - Row 3 (44) is Spin and Odds across the full width. The plate title is 20 px here (26 does not fit beside the stub).
- **Tablet 1375x1032 (974 usable):**
  - Panel 960x640. Three cabinets side by side, each 301.33 wide, with 16 px gaps and 16 px padding.
  - Each cabinet stacks the pie (200) centred, the name (26 px) and cost (44), the chips (60x84, disc 58, % at 20 px) and Spin/Odds at 52 tall. It is centred vertically, with 112 px spare.
  - It looks like three cabinets in a row, not one stretched list.
- **Hierarchy:** the pie is the hero, then the chips, then Spin.
- **Primary action:** Spin, on the wheel you choose. **Exception to "one primary per screen", justified:** Spin is gold *only* on wheels the player can afford. A wheel you can't afford shows a goal bar in that slot instead, so a new player sees exactly one gold button. A player who can afford two wheels is choosing between equals.
- **Tier identity** is shown by the cabinet trim, never by the wedges: Basic is chrome (Muted), Epic is pink, Super Epic is pink with an inner gold line.

*Spin screen (opens when the server answers Spin; the title is the wheel's name)*
- **Phone landscape:** the wheel (204 px, the body height) on the left. 16 px to its right is the side column (446 wide): the featured strip (4 chips, disc 48, each with %) as a legend. The reveal card **replaces the strip in the side column**; the wheel stays visible beside it, showing the landed arc lit. Nothing is laid over the wheel.
- **Phone portrait:** the wheel (290) at the top, then 12 px, then the side column (345x252). The strip sits in the column. The reveal card takes the strip's place, with the buttons stacked under it: Wheels on top, Done under. The panel is 369x634, the same as the list (the old "caps at 600" note is withdrawn).
- **Tablet:** the wheel (440) on the left, 24 px, then the side column (472 wide, content capped at 440 and centred): the strip, then the reveal card.
- **What is on the wheel:**
  - Odds arcs (`UI.RarityFill`).
  - 24 cream pegs on the rim.
  - A featured chip (the real item icon, about 17% of the wheel) at the middle of every arc of at least 24 degrees. Chips stay upright as the wheel turns.
  - A gold hub, and a cream flapper pointer (frame-built or an `Icons.pointer` PNG, replacing the "▼" text glyph). **The pointer sits inside the wheel's square box** (top edge at y = 0 of `WheelLayer`), never above it into the gap under the plate.
- **Close and Back** are disabled (shown greyed) while the wheel turns.
- **Ticket stub** on the plate (landscape and tablet only): it shows tickets after the cost and receives a duplicate refund. Portrait drops it so the wheel name fits.

*Reveal (the same screen)*
- **The card:** the item art on a neutral disc with a 4 px rarity ring (92 / 96 / 150 px), rarity pips plus the rarity word in rarity colour, and the item name (26, or 34 on tablet; two lines at most).
- **Then one line:**
  - New item: the kind glyph plus "Pets 13/58", with a small green bar. N/M is the player's count for that kind; the 13/58 shown is an example.
  - Duplicate: "Duplicate" plus a mini stub "+15" that flies into the plate's stub.
- **Buttons:** quiet "Done" (40%) and primary "Wheels" with a back icon (60%), side by side on landscape and tablet, stacked on portrait (see open question 1).

*Prizes & odds (the policy screen; content unchanged)*
- **Kept as is:** every prize, the rarity headers with odds and counts, "Each prize: x%", the rounding note, the refunds line and the Spin button.
- **Change 1:** the title becomes the wheel name with its mini pie as the title icon ("Basic Wheel"), instead of "Basic Wheel: prizes & odds" (5 words, over the 3-word title limit). Portrait drops the title pie so the name fits at 20 px.
- **Change 2:** tapping a chip on the list opens this screen scrolled to that rarity.
- **Optional change 3:** the "Owned ✓" pill becomes a green check badge with no word.
- **Change 4 (layout only):** the footer grows with its notes (`AutomaticSize`) instead of today's fixed 18 and 34 px note heights. The list fills what is left.
- It uses the cabinet panel with a Back button. Phone landscape keeps today's short-screen rule: only Spin is pinned, and the notes move to the end of the list.

*Floor wheel and showcase (world art, Prize Hall)* — see Immersion and the flaw-review table.

*Layout map (by construction: the engine keeps regions apart)*

Every region below is a child of a `UIListLayout` (with `UIFlexItem` where it fills), a `UIGridLayout`, or a fixed size inside `UIPadding`. **No child of a layout sets `Position`.** Free offsets are allowed only inside four single art objects, each declared below: the wheel (`WheelLayer` and the mini `Pie`), a chip (its pips), the plate's marquee bulbs, and the `FxLayer`. Sizes are px in the safe area (`IgnoreGuiInset = false`): phone landscape 750x323, phone portrait 401x720, tablet 1375x974. Each region carries the attribute `LayoutRegion = "<Name>"`, so the audit can name it.

```
Menus ScreenGui (IgnoreGuiInset = false)
└ Panel        UI.cabinetPanel, maxSize 960x640: anchor 0.5,0.5 at 0.5,0.5, scale 0.92x0.88, UIPadding 12
  └ Content    Size 1,1. UIListLayout vertical, Padding 8
    ├ Plate    Size 1,0,0,48. UIListLayout horizontal, Padding 8, VerticalAlignment Center. UIPadding L12 R4
    │  ├ Marquee   (plate art: 12 bulbs, y 3..9, from x 12 to Close.left-8) [intended layer]
    │  ├ Back      44x44 (prizes only)
    │  ├ TitleIcon 26x26 mini pie (prizes only, not on portrait)
    │  ├ Title     UIFlexItem Fill, TextTruncate AtEnd. Also hosts the PlateMessage (below)
    │  ├ Stub      AutomaticSize X, height 36. Own UIListLayout: [glyph 20 | number]
    │  └ Close     44x44
    └ Body     UIFlexItem Fill (Size 1,0,1,-56). No layout on Body itself
       ├ Flow     Size 1,1: the screen's own layout (tables below)
       └ FxLayer  Size 1,1, top ZIndex, paints nothing; burst and rays only [intended layer]
```

| Region | Built by | Anchor / align | Phone landscape | Phone portrait | Tablet |
|---|---|---|---|---|---|
| Panel | `UI.panel` scale and `UISizeConstraint` | centre of the safe area | 690x284 at (30, 19.5) | 369x634 at (16, 43) | 960x640 at (207.5, 167) |
| Content | Panel `UIPadding` 12 | top-left | 666x260 | 345x610 | 936x616 |
| Plate | Content list, item 1 | top | 666x48 | 345x48 | 936x48 |
| Body | Content list, item 2, fill | below the plate, 8 gap | 666x204 | 345x554 | 936x560 |
| Title text size | | | 26 | list and prizes 20, spin 26 | 26 |
| *Wheels list* Flow | `UIListLayout` | L, T horizontal with `HorizontalFlex` Fill; P vertical, centred | Padding 8 | Padding 8 | Padding 16 |
| Cabinet ×3 | Flow items, `UIPadding` | equal widths (L, T) / fixed height (P) | 216.67x204, pad 8 | 345x168, pad 8 | 301.33x560, pad 16 |
| Cabinet inner list | `UIListLayout` vertical | L, P top; T centred | Padding 8 | Padding 8 | Padding 12 |
| TopRow (L) / TopBlock (P) / Pie + Meta (T) | horizontal list (L, P); stacked (T) | | 200.67x68: Pie 68, 8, Meta fill 124.67 | 329x100: Pie 92 (centred), 12, RightCol fill 225 | Pie 200x200 centred; Meta 269.33x44 |
| Meta | list: Name, MiniStub | L vertical, centred, 8; P, T horizontal, 8 | Name 24 high, stub 30 | 225x30 | 269.33x44 |
| ChipRow | `UIListLayout` horizontal, centred | in RightCol (P) | 200.67x60: 4 chips 44x60, 8 gaps | 225x62: 4 chips 50x62, 8 gaps | 269.33x84: 4 chips 60x84, 8 gaps |
| ButtonRow | horizontal list, Padding 8 | | 200.67x44: SpinSlot fill 104.67, Odds 88 | 329x44: SpinSlot 233, Odds 88 | 269.33x52: SpinSlot 161.33, Odds 100 |
| *Spin and result* Flow | `UIListLayout` | L, T horizontal, centred; P vertical, centred | Padding 16 | Padding 12 | Padding 24 |
| WheelLayer | `UIAspectRatioConstraint` 1 | L fills the height; P, T fixed | 204x204 | 290x290 | 440x440 |
| SideColumn | Flow item, `UIFlexItem` Fill; vertical list, centred | | 446x204, Padding 8 | 345x252, Padding 8 | 472x560, content max width 440, Padding 12 |
| Strip (idle, spinning) | horizontal list, Padding 8, centred | | 4 chips 56x66 (disc 48) | 4 chips 60x70 (disc 52) | 4 chips 80x96 (disc 72) |
| Card (result) | SideColumn item, `AutomaticSize` Y, `UIPadding` 12 (T 16) | L, P horizontal [Art, Text]; T vertical | 446x132: Art 92, 12, Text fill 318 | 345x132: Art 96, 12, Text 213 | 440x326: Art 150, Text below |
| Card text list | vertical list, Padding 4 | | Rarity 24, Name 28-56 (2 lines max), Shelf 20 | same | Rarity 24, Name 38-76, Shelf 24 |
| ResultButtons | horizontal list (L, T), vertical (P), Padding 8 | | 446x44: Done 40%, Wheels 60% | 345x96: Wheels 44 on top, Done 44 | 440x52 |
| *Prizes* Flow | vertical list, Padding 8 | | List fill 666x152; Footer 44 | List fill 345x~406; Footer ~140 | List fill 936x~444; Footer ~108 |
| List | `ScrollingFrame`, `AutomaticCanvasSize` Y; tiles in `UIGridLayout` 96x118, Padding 8 | | notes at the end of the list | | |
| Footer | vertical list, `AutomaticSize` Y, Padding 8 | bottom | Spin 44 only | OddsNote, RefundNote (each `AutomaticSize` Y, 2 lines at 16), Spin 44 | notes 1 line each at 20, Spin 52 |

*Inside the art objects (free offsets, each one declared layer):*
- **WheelLayer and the mini Pie:** Bezel = the whole box. Face inset 9%. Rim ring inset 6% (its `UIStroke` sized inside the box). PegRing at radius 0.395 (pegs 6 px). Chips at radius 0.27, size 0.17 (outer extent 0.355 < face 0.41). Hub inset 39%. Pointer at the top centre, 16% x 20%, top edge at y = 0. Lit overlay on the face. Nothing draws outside the square box, strokes included.
- **Chip:** disc centred in the chip's width; pips image anchored to the chip's top-right corner, inside the chip box; the % label is the second list item (2 px gap, a caption, not a region gap).
- **Plate marquee:** 12 bulbs, 6 px, along the plate's top edge between x 12 and Close.left - 8. The title's text ink starts below y 11.
- **FxLayer:** the burst particles fly on an ellipse of `rx = min(distance from the art centre to the left and right Body edges) - 16` and `ry = the same for the top and bottom`, so they never leave the Body. The rays are centred on the art with a diameter of at most twice the shortest of those distances. On landscape the burst covers the wheel side horizontally (rx about 207) and stays short vertically (ry about 52).

*Worst-case content (sized at 0.6 em per character for FredokaOne and 0.55 em for Gotham; the Studio audit's TextBounds is the real check):*
| Content | Where, size | Worst case | Width needed | Box | Fits |
|---|---|---|---|---|---|
| Plate stub | all plates, 20 | "99,999" with the ticket glyph; from 100,000 `UI.formatShort` ("100K", "1.2M") | 121 | content-sized | L, T yes; P leaves the title 148 |
| Plate title | P list, 20 | "Prize Wheels" | 144 | 148 (beside a 6-character stub) | yes, 4 px spare |
| Plate title | P spin, 26 (no stub) | "Super Epic Wheel" | 250 | 277 | yes |
| Plate title | P prizes, 20 (no title pie) | "Super Epic Wheel" | 192 | 217 | yes |
| Restricted stub | all | the green controller replaces the ticket glyph (no extra width) | 121 | | yes |
| PlateMessage | all, 20, wraps to 2 lines (44 px) | "Wait for the wheel to stop." | 324 | L 469 / T 739 one line; P 243 (stub hidden while it shows) two lines | yes |
| Wheel name | L cabinet, 20 | "Super Epic" | 120 | 124.67 | yes (`TextScaled`, `MinTextSize` 16 as the safety) |
| Goal bar | L, 16 | ticket glyph + "250 more" (maximum) | 97 | 98.67 inside the slot | yes |
| Odds | all, 20 | list icon + "Odds" | 70 | 74 inside 88 | yes |
| Chip % | L, 16 | "0.5%" | 38 | 44 | yes |
| Coming soon | L SpinSlot, 16 | "Coming soon" on 2 lines (wraps) | 58 per line | 98x40 | yes; P and T 1 line at 20 |
| Item name | P card, 26, 2 lines | longest Catalog names: "Bunny Ear Headband", "Ice Cream Cone Hat" (18 characters) | 2 lines ("Ice Cream" / "Cone Hat") | 213x56 | yes; L one line (281 of 318); T one line at 34 (367 of 408) |
| Tile name | prizes, 16 body, 2 lines | the same names | "Bunny Ear" 79 | 88x36 | yes |
| Refund | card shelf, 16 | "Duplicate" + "+100" mini stub | 173 | 213 | yes |
| Shelf count | card, 16 | glyph + "Emotes 12/58" + bar 70 | 208 | 213 | yes |

*Motion that changes a size (must fit its gap; checked by the spec):*
| Motion | Peak growth per side | Gap available | Fits |
|---|---|---|---|
| Goal bar becomes Spin, pop 1.12 | L 6.3 px (104.67 wide), 2.6 px vertical | 8 | yes |
| Plate stub swell 1.12 | 7.3 px (121 wide) | 8 | yes |
| Goal bar nudge 1.04 | 2.1 px | 8 | yes |
| Press pops 0.94 and the panel open 0.96 | shrink only | | yes |
| Reveal: the **card** fades and scales 0.9 to 1 (Quad Out, no overshoot); the **art disc inside it** does the Back Out reward pop (peak about 1.1) | art L 4.6 px, T 7.5 px | card padding 12 / 16 | yes. Today's whole-card overshoot would reach 22 px into the 16 px wheel gap; it is designed out |

*Per-state map (the regions and sizes above hold in every state; only what is listed changes). Each row is one audit capture on each of the three devices.*
| # | State | What changes in the map | Capture when |
|---|---|---|---|
| A1 | List idle (72 tickets) | SpinSlot = Spin on Basic, GoalBar on Epic and Super Epic | 1 s after open |
| A2 | List, all affordable (400) | three Spin buttons | 1 s after open |
| A3 | List, can't afford (20) | three GoalBars | 1 s after open |
| A4 | List, goal reached | GoalBar becomes Spin in the same slot | 0.6 s after the tickets land |
| A5 | List loading | the pressed Spin shows the spinner (a child of the button); the other Spin buttons are disabled; no size change | while `InvokeServer` waits (use a dev delay) |
| A6 | List error | the PlateMessage replaces the title text (badge + "Couldn't spin. Try again.", 2 lines at most); on portrait the Stub hides for the 3 s | 0.5 s after the refusal |
| A7 | List restricted | the Stub glyph becomes the green controller; the PlateMessage "Spins use earned tickets" once per session | 0.5 s after open |
| A8 | List empty (Coming soon) | the SpinSlot holds the dashed SoonPlate ("Coming soon"); Odds stays live; the empty rarity's chip is a dashed ring; Pie, Meta and chips dim to 45% | 1 s after open |
| A9 | List, icon fallback | chips show the kind glyph; no size change | with the icon ids blanked by a dev flag |
| A10 | List, big numbers | Stub "99,999", then "1.2M" (1,234,567 tickets) | 1 s after open, each value |
| A11 | Spinning | Strip in the SideColumn; Close and Back disabled; chips move inside WheelLayer (the face and peg ring rotate and are skipped by the audit; the spec covers their geometry) | 1.5 s into the spin |
| A12 | Reveal mid-burst | Card and ResultButtons replace the Strip; FxLayer holds the burst and rays (intended) | 0.3 s after the reveal |
| A13 | Result, new item | Card with the shelf line | 1.5 s after the reveal (burst and rays gone) |
| A14 | Result, duplicate | the shelf line becomes "Duplicate" + stub; the flying "+15" is intended during its 0.5 s | 1.5 s after the reveal |
| A15 | Result, Legendary | as A13, with the gold ring trim (a `UIStroke`, no extra frame) | 1.5 s after the reveal |
| A16 | Result, long name | "Bunny Ear Headband" (2 lines on portrait) | 1.5 s after the reveal |
| A17 | Result error (unknown id) | gift glyph; the Rarity row is `Visible = false` and the list closes the gap; shelf "Saved to Customize" | 1.5 s after the reveal |
| A18 | Result, reduced motion | rects identical to A13; FxLayer empty | at once |
| A19 | Prizes, top | List at the top | 1 s after open |
| A20 | Prizes, scrolled to Legendary, long names | List scrolled (content out of view is expected and ignored); the Footer is unchanged | after the chip tap |

Reduced motion changes no rect on any screen (A18 is the check; the list and prizes screens have no reduced-motion layout of their own).

*Intended overlaps (the only ones allowed; each element carries `IntendedOverlap = "<reason>"` with exactly this text, and the reason covers overlaps only inside the named scope):*
| Reason (attribute text) | On which elements | Scope (never exempts anything outside it) | When |
|---|---|---|---|
| `wheel art: parts of one object` | Face, PegRing, Lit, Rim, Hub, Pointer and the chips inside `WheelLayer` and every mini `Pie` | that WheelLayer or Pie | always |
| `pips badge on the chip corner` | each chip's Pips image over its disc | that chip | always |
| `goal bar fill under its label` | the GoalBar's Fill under the label and ticket glyph | that GoalBar | when a wheel is not affordable |
| `marquee bulbs on the plate edge` | the Plate's Marquee bulbs | the Plate | always |
| `reveal burst over the wheel and card` | `FxLayer` (burst particles, rays) | Body | at most 1.2 s after a reveal |
| `refund ticket flying to the wallet` | the `UI.flyTickets` stub | Panel | at most 0.5 s after a duplicate reveal |
| `owned badge on the tile corner` | the check badge on a Prizes tile | that tile | always |

Rings, rims and neon trims (the chip ring, the card's rarity trim, the cabinet and panel trim) are `UIStroke`s, or frames that paint nothing, so they are not elements to the audit and need no declaration. **Designed out, never to be declared:** the reveal card over the wheel, any toast over the panel, the Coming-soon plate over the Spin row, the earned badge over the title, the pointer poking above the wheel box, the card's overshoot into the wheel gap, and the stub pushing the title off on portrait.

*No-overlap check (these pairs must never intersect, in every state above, and keep at least the gap shown; px for phone landscape / phone portrait / tablet):*
| Region pair | L | P | T |
|---|---|---|---|
| Panel and the safe-area edge | 19 / 30 | 16 / 43 | 167 / 207 |
| Plate and Body | 8 | 8 | 8 |
| Back, TitleIcon, Title, Stub and Close (each neighbour) | 8 | 8 | 8 |
| Title text ink and the Marquee bulbs | 2 (vertical) | 2 | 2 |
| Cabinet and Cabinet | 8 | 8 | 16 |
| Pie and Meta (or RightCol) | 8 | 12 | 12 |
| TopRow, ChipRow and ButtonRow (each neighbour) | 8 | 8 | 12 |
| Name and MiniStub | 8 | 8 | 8 |
| Chip and Chip (list and strip) | 8 | 8 | 8 |
| SpinSlot and Odds | 8 | 8 | 8 |
| WheelLayer and SideColumn (Strip, Card, ResultButtons) | 16 | 12 | 24 |
| Card and ResultButtons | 8 | 8 | 12 |
| Done and Wheels | 8 | 8 | 8 |
| Card Art and Card Text | 12 | 12 | 12 |
| List and Footer | 8 | 8 | 8 |
| OddsNote, RefundNote and Spin (Footer) | n/a | 8 | 8 |
| Anything in FxLayer and the Plate | 8 (never enters) | 8 | 8 |
| Any toast or banner and the Panel | never (wheel messages go to the PlateMessage; other toasts wait until the panel closes) | never | never |

**States** —
| State | Looks like | Says |
|---|---|---|
| Default (72 tickets) | Basic: gold Spin. Epic and Super Epic: goal bars in the Spin slot, filled 72% and 29% with a ticket icon | "28 more", "178 more" |
| Can't afford anything | Three goal bars. Tapping one gives a nudge (scale 1.04), a soft Denied and nothing else | "30 more" |
| Goal reached (tickets land while open) | The plate stub counts up for 0.4 s and pops. The bar fills, then morphs into a gold Spin with a Back Out pop (0.25 s, peak 1.12) and one marquee lap | none (Collect sound) |
| Loading (Spin pressed, waiting on server) | That Spin button: `UI.setButtonState(button, "loading")` (spinner, Active false). The other Spin buttons are disabled until the reply. Timeout 10 s, then the error state | none |
| Error (server refused or timed out) | The button returns to default. The **PlateMessage** shows in the title slot for 3 s with a Bad badge (no toast over the panel). The server's reason codes map to short client strings; anything unknown uses the generic line | "Couldn't spin. Try again." |
| Coming soon (a rarity has no items) | The pie still shows the real odds. The empty rarity's chip is a dashed ring with no art. Pie, Meta and chips dim to 45%. **The Spin slot itself becomes a dashed plate**, with Odds still live beside it. The shared pool means all three wheels show this together | "Coming soon" |
| Restricted (earned tickets only) | The plate stub shows **spinnable** tickets with a green controller glyph in place of the ticket ("earned by playing"), and the bars count from that number. A PlateMessage once per session on opening | "Spins use earned tickets" |
| Big numbers | The stub shows up to "99,999", then `UI.formatShort` ("100K", "1.2M"); the title never moves | none |
| Icon loading or failed | The chip shows the kind glyph (paw, hat, wings, footprints, emote) on the same neutral disc and rarity ring. The image fades in when loaded (no fade with reduced motion) | none |
| Reduced motion | No wind-up, tween, ticks, flapper, burst, rays or count-up. The wheel is set at the final angle inside the rolled arc, the arc is lit and the card appears at once. The layout is identical | same copy |
| Reveal error (unknown item id) | Card with a gift glyph and Common ring; the rarity row is hidden and the list closes up | "Saved to Customize" |
| Busy (Spin tapped while a wheel turns) | The existing message, routed to the PlateMessage while the panel is open | "Wait for the wheel to stop." |

**Feedback map** —
| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced-motion fallback |
|---|---|---|---|---|
| Open Prize Wheels (HUD Spin!, the wheel prompt, the ticket counter) | Panel pop 0.96 to 1; marquee bulbs run one lap | `BrickPop` (vol 0.25) | 0.15 s Quad Out; one 0.6 s chase | Appears at full size, bulbs lit |
| Press Spin, Odds, a chip, Done or Wheels | `chunkyButton` press pop | `BrickPop` | 0.94 over 0.08 s, back over 0.12 s | No scale; the sound plays |
| Spin accepted, waiting | Spinner in the button | none | Spinner turns until the reply | Static hourglass icon |
| Tap a goal bar | Bar nudge | `Denied` (vol 0.3) | 1.04 over 0.15 s | No scale; the sound plays |
| Wind-up | Wheel turns back 8 degrees | none | 0.15 s Quad Out | skipped |
| Spin | Wheel turns 4.5 to 5 turns to the computed angle | none | 3.2 s Quart Out (`Perks.revealFactor` still applies); speed only falls | Rotation set directly |
| Peg crosses the pointer | Flapper kicks 14 degrees and returns | `WheelTick` (until picked: `BrickPop` vol 0.25 pitch 1.4) | Kick 0.045 s; at most 1 per 0.05 s | none |
| Wheel stops | The landed arc gets a white 35% overlay | none | Fades in over 0.2 s; reveal follows after a 0.15 s hold | Overlay shown at once |
| Reveal | Card fades and scales 0.9 to 1; the art disc pops; burst of N pieces (Common 8, Rare 16, Epic 28, Legendary 40) in rarity colour and cream, outward, inside the Body; `UI.rays` for Epic and Legendary (gold) | `PrizeReveal` (until picked: `Collect`) | Card 0.15 s Quad Out; art 0.6 to 1 over 0.25 s Back Out; burst 0.7 s; rays 1.2 s | Card and art at full size; no burst or rays; the sound plays |
| Shelf count | "Pets 12/58" ticks to 13/58; the green bar grows | none | 0.4 s count-up, 0.3 s after the card | Final value |
| Duplicate refund | A "+15" stub flies from the card to the plate stub, which swells | `Collect` on landing (existing `flyTickets`) | 0.5 s flight, swell 1.12 over 0.18 s | No flight; the stub shows the new value |
| Legendary (winner) | As Reveal, plus a gold ring trim on the card | `PrizeReveal` | as above | as above |
| Legendary (everyone else) | Existing: the floor wheel rim flashes gold, the sign shows the name (server-wide announce) | none from the wheel | `CelebrateSeconds` 5 | unchanged |
| A message while the panel is open (error, restricted, busy) | PlateMessage: the title text cross-fades to a badge and the message, then back after 3 s | `Denied` for errors only | 0.15 s fade each way | Swaps at once |
| Reveal buttons armed | Buttons visible at once, `Active` after 0.5 s (stops tap-through from the Spin tap) | none | 0.5 s guard | same guard |

**Reward moment** —
- **Anticipation (0 to 3.35 s):** wind-up 0.15 s, then 3.2 s of spin with ticks that slow as the wheel does. The chips ride the wheel, so the player watches real prizes pass the pointer. Nothing flashes or speeds up near the end.
- **Payoff (3.35 to 4.1 s):** a 0.15 s hold on the lit arc, then the card appears beside (or under) the wheel and its art pops, with the reveal sound and a burst sized to the rarity. Rays play only for Epic and Legendary.
- **Next goal (4.4 to 4.8 s):** the shelf count for that kind ticks up ("Pets 13/58"), a collection goal the player owns. A duplicate shows its refund flying into the wallet. We deliberately do **not** show "x more for the next spin" here. After a paid random reveal, that would nudge a respin, against the spirit of S2. The goal bars on the wheels list carry that job instead.
- **Proportion:** the burst grows with rarity (8 to 40), and the sound is the same for all, so a Common still feels like a prize but not like a jackpot.

**Copy** — exact strings:
- Plate titles: "Prize Wheels" · "Basic Wheel" · "Epic Wheel" · "Super Epic Wheel".
- Cabinet names: "Basic" · "Epic" · "Super Epic".
- Buttons: "Spin" · "Odds" (with list icon) · "Done" · "Wheels" (with back icon; open question 1).
- Goal bar: "{n} more" (with ticket icon).
- Plate messages and plates: "Coming soon" · "Spins use earned tickets" · "Couldn't spin. Try again." · existing "Wait for the wheel to stop.". Server reason codes map to these strings; no raw server text is shown.
- Reveal: rarity "COMMON" / "RARE" / "EPIC" / "LEGENDARY" (with 1 to 4 pips) · "{Kind} {have}/{total}" (Kind: "Pets", "Hats", "Backs", "Moves", "Emotes"; one word each; "Moves" stands for animations) · "Duplicate" with a "+{refund}" stub · error "Saved to Customize".
- Chips: "{pct}%". Numbers come from `Config.Wheels[i].odds`, formatted with `tostring` (e.g. 4.5, 0.5).
- Tickets: `UI.formatNumber` up to 99,999, then `UI.formatShort` ("100K", "1.2M").
- Prizes & odds: unchanged ("Each prize: …%", "Odds are rounded, so the odds shown may not add up to exactly 100%.", "Duplicates refund tickets: …"). Only the title changes.

**Accessibility & no-chat check** —
| Line | Result |
|---|---|
| Tap targets at least 44 px with 8 px gaps | Pass on all three devices. Chips are at least 44x60 hit areas (the whole chip is the button) with **8 px gaps everywhere**; the old 4 px landscape exception is gone. Spin, Odds and the bars are 44 tall (52 on tablet) |
| Text at least 16 px | Pass (16 is the floor: %, bar labels, the landscape Coming-soon plate) |
| At most 3 text sizes per surface | Pass: list 26/20/16 (portrait 20/16, tablet 26/20); spin and reveal 26/20/16 (tablet 34/26/20). Stubs use 20 (plate) and 16 (mini), sizes already on the surface |
| Contrast at least 4.5:1 | Pass: Text on Ink or Panel about 15:1; Muted on Panel about 7:1. Rarity words on Panel: Rare about 6.1:1, Epic about 4.8:1, Common about 8:1, Legendary about 10:1. OnAccent on Accent about 11:1 |
| Colour never the only signal | Pass: rarity = colour + pip count (1 to 4) + fixed order + the %. On the floor, the pedestals have pip decals and the same left-to-right order. Restricted = a controller glyph, not just green |
| Reduced motion for every animation | Pass (feedback map). Showcase pedestals stand still. The layout is identical (state A18) |
| Nothing hidden behind another element (U5) | Pass by construction: layout map, no-overlap table, no toast over the panel |
| Thumb zones | Pass: the panel is centred; no control sits in the bottom-left thumbstick or bottom-right jump corners on phones (the panel is modal while open) |
| Works with no chat and little reading | Pass: cover-the-words test below |

**Ethics check** (player-motivation) —
| Line | Result |
|---|---|
| No loss-framed pressure, no countdowns on paid items | Pass: no timers anywhere. The showcase swap is silent. The goal bar says "28 more", not "you're missing out" |
| No grinding to exhaustion | Pass: unchanged caps |
| Purchases separate from play | Pass: no shop link or Robux on any wheel surface. The reveal has no respin and no shop |
| No pay-to-win | Pass: cosmetics only (perk values unchanged and not shown here) |
| Paid random items: every outcome and its odds before the spin | Pass: odds as shape and percentage on every wheel. The full list is one tap away. The result shown matches the server's rarity (landing computed from `Catalog.get(result.itemId).rarity`) |
| Paid random items: boosts and odds changes | Pass: none exist |
| Paid random items: `ArePaidRandomItemsRestricted` | Pass: restricted players see spinnable (earned) tickets and an "earned" glyph. Nothing about Robux |
| No near-miss | Changed at Daniel's request (2026-11-02): wedges of every rarity are interleaved round the wheel, so the pointer can stop beside another rarity. Still no effect on the slowdown, speed only falls, and the stop is at least 4 degrees from a wedge edge |
| No gambling look | Pass: equal-size chips, no jackpot words, no chase bulbs at rest (one lap on open only, an existing kit behaviour), no red with gold (the floor pointer becomes teal) |
| Social pressure positive | Pass: winners are not named for ordinary spins; Legendary only, as now |
| Works for a 9-year-old with no Robux | Pass: the goal bars show progress toward a spin earned by play |
| Pity rule | Not in this card (no pity exists; the economy owns any change) |

**Text budget** —
| Surface (device, state) | Words visible | Limit | What replaced the rest |
|---|---|---|---|
| Wheels list, all devices, default | 13: "Prize Wheels" 2, names 4 ("Basic", "Epic", "Super Epic"), "Spin" 1, "more" 2, "Odds" 3, plus the Close glyph counted by the mockup | 20 | Odds became a pie; prizes became chips with %; cost became a stub; affordability became a bar |
| Wheels list, all affordable | 12 | 20 | as above |
| Wheels list, restricted, with message | 15 (the message replaces the 2-word title) | 20 | the "earned" glyph on the stub |
| Wheels list, error | 15 | 20 | as above |
| Wheels list, coming soon | 16 ("Coming soon" on each Spin slot) | 20 | the dashed empty chip |
| Plate messages | 4, 4, 6 | 6 | n/a |
| Spin screen, spinning | 3 (title 3 for Super Epic Wheel) | 20 | chips on the wheel, % on the strip |
| Reveal, new | 7: title 2 or 3, rarity 1, kind 1, Done 1, Wheels 1 | 20 | pips, art, shelf bar |
| Reveal, duplicate | 7 | 20 | the "+15" stub |
| Prizes & odds | well over 20 (the rounding note alone is 13; headers and pills add more) | 20 | **Justified exception:** the policy screen's text is the legal requirement (`docs/review-policy-odds.md`). Its rows already have tile art. The title is cut to the wheel name, and the optional check badge removes the "Owned" words. The 13-word rounding sentence is also over the 8-word sentence rule, kept for the same reason |
| HUD | unchanged | 0 or 4 | n/a |

**Immersion** —
- **Hero visuals:**
  - Wheels list: the three odds pies in their cabinets.
  - Spin screen: the wheel itself, with real prizes riding it.
  - Reveal: the prize art in its rarity ring with the burst, beside the wheel that gave it.
  - Prizes & odds: the item tiles.
  - World: the floor wheel's decal face and the four turning prizes on pedestals.
- **Diegetic (in the world, not the menu):**
  - The Prize Hall wheel and its showcase are the first place a player learns what the wheels give. Walking in, they see four real prizes on rarity-ringed pedestals before opening any menu.
  - The menu's featured chips show **the same four items** as the pedestals, so the menu reads as "the board beside the wheel". This needs one new replicated value (an attribute set by the server, not a remote).
  - Legendary wins flash the world wheel gold for everyone, as now.
- **What moves and when:**
  - Only on events: open (pop and one bulb lap), press, spin, reveal, ticket gain.
  - Nothing moves while the list sits idle. The pie never pulses. No chips bob.
  - The floor wheel turns only when someone spins (existing).
  - The pedestals turn slowly (20 deg/s) only when the local player is within 60 studs, which is "the shelf is alive when you're there", not a menu idle loop.
- **Cover-the-words test:** pass. With every word hidden you still see three wheels of different shapes, four pets with ringed rarity pips, a gold ticket price, a gold button on the wheel you can afford and a filling bar on the others. On the reveal you see a prize in a coloured ring with a burst and a collection bar, next to the wheel with its lit slice.
- **Arcade materials:** cabinet bezels with pink neon trim (the wheel's place colour), marquee bulbs on the title plate, ticket stubs for cost and wallet, pegs and a flapper pointer, a gold hub. In the world: a printed wheel face, a chrome rim and Neon-ringed display pedestals.

*Floor wheel art direction (world, decorative, awards nothing)*
- **PALETTE CHANGE, Daniel 2026-11-02 (the Prize Hall is now a dark neon room, `docs/venue-aesthetic-map.md`): the face is a dark neon face, not cream.** Wherever the bullets below say cream, peach or cream-chrome, read: deep navy face (`SignStyle.NeonBase`-like #0A0918), wedges alternating glowing coral and teal with peach and honey ornaments, neon-outlined; a glowing teal peg ring; a chrome (not cream) rim; teal pointer; drum pedestals dark with a warm neon band. No cream, no red with gold. The wheel is lit by the hall's spot lights as the focal point.
- **Face:** one decal (1024x1024 PNG, opaque circle on transparent corners) on the front face of the existing `Rim` cylinder, replacing the 16 `Wedge` parts (`Venue.buildPrizeWheel`; bump `WHEEL_VERSION` to 3 so saved venues swap).
  - 8 equal wedges alternating cream #F6EBD9 and peach #FFCFAE, with thin warm seams.
  - One ornament per wedge at 62% radius, outlined dark #14101E: Tix (coral), star (coral), ticket stub (teal), dice (teal), controller (coral), then star, ticket, dice again.
  - A printed ring of 24 teal pegs, and a teal hub with a cream star.
  - No letters, no rarity colours, no item art, no red with gold.
- **Rim at rest:** cream-chrome Metal (about 230,220,205), so the Legendary flash to `GOLD` Neon reads.
- **Pointer:** teal (#2FB8A8), not red.
- **Hub:** stays a Metal cylinder, recoloured teal.
- **Unchanged:** the `Outline` cylinder stays as the dark inset bezel. Also unchanged: the VenueWheel tag, the "Open / Prize Wheels" prompt, the Sign (the Legendary winner's name) and the gold flash. No sound from the floor wheel.
- **Part count:** -16 wedges, +0 (the decal is not a part).
- **Showcase:**
  - Four equal pedestals beside the wheel on the dais, in a shallow arc, Common to Legendary left to right as seen from the prompt side.
  - Each pedestal is a cream cylinder drum with a coral band (1 part, banding in the texture or a second thin cylinder within budget) and a Neon ring in its rarity colour on the top edge (1 part).
  - A pip decal (1 to 4 diamonds) faces the approach path.
  - On top: one real ticket-pool prize model (at most 6 parts, pets first), floating 0.5 studs above the ring, collision off, scaled to at most 80% of the drum width.
  - The server swaps the four every 600 s (`Config.WheelShowcase`), only when no player is within 30 studs of the dais, so nobody sees a pop-in, and with no timer anywhere.
  - Budget: +8 parts, 0 new lights (14/18), 0 new SurfaceGuis (76/90).
- **Net:** -8 parts before the showcased models (the spec said about -7).

*Flaw-review checklist (acceptance requires every row ticked, with a screenshot per view, before approval)*
| Asset | Front | Back | Side | 3/4 at 10 and 30 studs |
|---|---|---|---|---|
| Wheel decal | Circle exactly fills the rim face: no square corners, no stretch into an ellipse, centred on the hub. Wedge seams at 45-degree steps. Ornaments crisp, not smeared. No z-fighting with `Rim`/`Outline` | Back face plain (rim colour), no mirrored or bleeding decal. Nothing reads as unfinished | Decal is not visible as a sheet. The hub sticks out past the face. Pointer clears the face | Palette matches the Prize Hall dais (`PrizeHallDress`). The gold flash is visible against cream. The Sign is still legible. No casino read |
| Each pedestal | Pip decal fits the band (no frame, no black plate; sign-fits-mesh). The ring sits on the drum top without z-fighting | No seams or holes; the ring is continuous | Drum is round, not faceted at 10 studs. The model is not floating far off or sunk into the ring | Four read as one set (equal size and spacing). They don't block the prompt (14-stud activation) or the walk path. The Neon glow doesn't wash out the pips |
| Each showcased model | Faces the approach path at rest. Face reads, with no teeth, claws or angry brow (trends) | Complete back, no holes or missing sides | Proportions right, no floating sub-parts | At most 6 parts, collision off, turns smoothly, stops beyond 60 studs and under reduced motion |

**Quality score** —
| Line | Score | Note |
|---|---|---|
| 1 Clarity | 4 | One glance: three wheels, what's on them, which one you can spin. A 5 would need the Legendary sliver on Basic (1.8 degrees, about 1 px at 68 px) to read without the "0.5%" chip, which honesty forbids |
| 2 Feedback | 4 | Every input answers with sight and sound; loading, error and plate messages are new. Ticks are capped at 20/s, so the fastest phase is texture rather than one tick per peg |
| 3 Reward moments | 4 | Anticipation, payoff, then the shelf count. Next-spin goals are kept off the reveal on purpose (ethics). The art pop replaces the card overshoot, so the payoff is still Back Out, inside the card |
| 4 Visual appeal | 4 | Cabinets, neon trim, a pegged wheel, real art. Held back from 5 until the icon ids are confirmed to load live; if they fail, every chip is a glyph |
| 5 Motivation without manipulation | 5 | Goal bars, collection count, odds as shape, no near-miss, no timer, no respin |
| 6 Mobile and access | 4 | Fits 750x381 exactly (204 of 204) with 8 px gaps everywhere, and every state is mapped and checked. Not 5: the portrait plate title has 4 px spare beside a 6-character stub, which is why tickets switch to "100K" from 100,000 |
| 7 Polish and cost | 4 | Each mini pie is about 31 instances (under 40), and the list is about 330 in total. The spin wheel is about 95, and its gradient refresh runs only while turning. Pips must be one image per chip (`Icons.pips1..4`) or the list grows by about 60 frames |
| 8 Immersion | 4 | World first (the showcase), cabinets in the menu, real prizes riding the wheel, the reveal beside the wheel that gave it. Not 5: the floor wheel itself stays decorative rather than showing the odds |
| 9 Text load | 4 | Every in-scope surface is at 20 words or fewer, with 1-word buttons except the open "Wheels" question. The policy screen is a justified exception |

**New tokens/components** (the main session adds them; nothing inline):
- **`UI.oddsPie(parent, size, odds, opts) -> { frame, setRotation(deg), light(rarity), arcs }`**
  - **How it draws:** arcs come from `WheelArt.arcs`. Two still half-disc clip frames (`ClipsDescendants`, never rotated) hold circle frames whose `UIGradient` has a hard 0/1 transparency step at 0.5 and a rotation set to the arc edge. Painted from the half's start edge in painter's order, that gives exact arcs, well within 1 degree.
  - **Instance count:** a static mini pie is about 31 instances. The spinning pie repaints at most 5 layers per half from `setRotation`, recomputed per frame only while turning.
  - **Rule:** never rotate a clipping frame or a CanvasGroup (the style guide's rendering gotcha).
  - **Pegs and chips:** the pegs live on a plain rotating frame (no clipping). The chips are repositioned by polar maths so they stay upright.
  - **Box rule:** every part, the pointer and every stroke stay inside the square frame it is given; it sets `IntendedOverlap = "wheel art: parts of one object"` on its inner parts and `LayoutRegion` on its root.
  - **Opts:** `tier` (rim: chrome, pink or double), `pegs` (24), `chips` (featured items), `pointer` (bool).
  - **Fallback (decision 5):** neutral wedges plus a stacked odds bar, if the device check shows the gradient edges misrender.
- **`UI.prizeChip(parent, item, rarity, percent?, size, onClick?) -> TextButton`:** a neutral Ink disc, a 3 px rarity `UIStroke` ring, `UI.itemArt`'s image (or the kind glyph), one pips `ImageLabel` anchored inside the chip's top-right corner (`IntendedOverlap = "pips badge on the chip corner"`), and an optional % label (16 px; 20 on tablet) as the second item of a vertical list.
- **`UI.revealBurst(parent, rarity, origin, bounds)`:** N cream and rarity-colour frames tweened out over 0.7 s on the ellipse that fits `bounds` (the FxLayer), then destroyed. It does nothing under reduced motion. `UI.rays` gets the same `bounds` cap.
- **`UI.plateMessage(plate, text, kind, seconds)`:** swaps the plate's Title label to a badge and the text (wraps to 2 lines, 20 px, `MinTextSize` 16) and back after `seconds`; on a narrow plate it hides the Stub while it shows. Menus routes `toast(...)` calls to it while a wheel panel is open.
- **Toast hold (Main.client `toast`):** while a wheel panel is open, other systems' toasts (Perks, Mog and so on) are queued and shown when it closes, never dropped and never laid over the panel. Suggested API: `Menus.isModalOpen()` checked by `toast`, or `Toasts.hold(true/false)`.
- **`UI.formatShort(n)`:** "99,999" and below as `formatNumber`; "100K" to "999K"; "1.2M" upwards (at most 5 characters). Used on the wheel plates; the HUD can adopt it later.
- **`UI.RarityFill`:** each `Config.RarityColors` value lerped 35% toward `UI.Colors.Ink` (arc fills, so the chip art reads on top).
- **Change to `UI.itemArt`:** optional `neutral = true` (Ink disc plus rarity ring instead of the 0.7 rarity fill, per trends), and an optional glyph placeholder instead of the kind *word*.
- **`UI.ticketStub` option:** `glyph = "earned"` swaps the ticket glyph for the green controller with no change in width.
- **`WheelLayout` (pure, `src/shared/WheelLayout.luau`, Lune-testable):** `compute(safeArea, screen, state) -> { rects }`, where `screen` is "list", "spin", "result" or "prizes" and `state` is one of A1 to A20. It returns every named region of the layout map (id, name, parent, x, y, w, h, text, textSize, button, intended), from `Config.UIKit.Wheels` and the same list, flex and padding arithmetic that `UIListLayout` applies. `Menus` builds its sizes from the same module, so the spec cannot drift from the code. It replaces the hand-copied wheel models in `menulayout.spec.luau`.
- **`Config.UIKit.Wheels`:** `{ Short = {...}, Narrow = {...}, Wide = {...} }`, chosen by Content size (Short when the content height is under 300, Narrow when the width is under 600, else Wide). Each holds the sizes in the layout map: cabinet padding and gaps, pie, chip size and gap, row heights, Odds width, wheel size, column gap, card padding, art size, title size, the number at which the stub switches to `formatShort` (100000) and the text-width factors (0.6 FredokaOne, 0.55 Gotham).
- **Overlap audit, a request to the tool being built (`tools/rbxtest/studio/overlap.luau`):**
  - An `IntendedOverlap` reason should exempt only overlaps with elements inside the nearest `LayoutRegion` ancestor of the marked element (its scope). Today a mark on an ancestor exempts everything, so `wheel art` on the wheel root would hide a card laid over the wheel.
  - Elements with `LayoutRegion` should always be checked pair by pair, even when they paint nothing.
  - Rotated elements are skipped (as the tool says), so the spinning face and the peg ring are covered by the spec's geometry checks, not the audit.
- **`WheelArt` (shared, pure, Lune-testable):**
  - `arcs(odds)`: degrees clockwise from the top in the order Legendary, Epic, Rare, Common, so a clockwise spin presents Common, Rare, Epic, Legendary at the pointer.
  - `pickLanding(arcs, rarity, rng)`: at least `EdgeDegrees` from any higher arc; Common at least `NearMissDegrees` past the Legendary edge; falls back to the arc middle when the window is empty.
  - `finalRotation(start, landing, turns)`.
  - `halfLayers(arcs, rotation)`: the paint list for `oddsPie`.
- **`Config.WheelSpin`:** `{ WindUpDegrees = 8, WindUpSeconds = 0.15, SpinSeconds = 3.2, Turns = 5, Pegs = 24, TickMinGap = 0.05, FlapperDegrees = 14, NearMissDegrees = 30, EdgeDegrees = 4, ChipMinDegrees = 24, HoldSeconds = 0.15, RevealGuardSeconds = 0.5, Burst = { Common = 8, Rare = 16, Epic = 28, Legendary = 40 } }`. `Config.WheelArt.Segments` and `SliversPerWedge` stay for the floor wheel and the fallback.
- **`Config.WheelShowcase`:** `{ SwapSeconds = 600, QuietRadius = 30, TurnRadius = 60, TurnDegreesPerSecond = 20, MaxParts = 6, PreferKind = "Pet" }`, plus one server-set attribute (e.g. `ReplicatedStorage:SetAttribute("WheelShowcase", "id1,id2,id3,id4")`) that the menu reads for the featured chips. Without it, the chips fall back to a fixed `Config.WheelFeatured` list.
- **Icons (white PNGs, Lucide or Tabler, MIT, via `Icons.luau`):** `paw`, `hat`, `wings` (the spec's three); `list` (the Odds button); `pointer` (the flapper); `pips1`..`pips4` (or one sprite with `ImageRectOffset`); `earned` (the controller glyph; it could reuse a gamepad glyph). Animation reuses `footprints` and Emote reuses `emote`.
- **Sfx:** `WheelTick` (a soft click of 0.1 s or less) and `PrizeReveal` (a bright chime of 1 s or less), from Pro Sound Effects or Daily Sounds. Fallbacks until picked: `BrickPop` (vol 0.25, pitch 1.4) and `Collect`.
- **World assets (uploads; mark these acceptance criteria blocked until done):** the wheel face decal, and 4 pip decals (or 1 atlas), uploaded to the group "Aether Sim Studio".

**Acceptance criteria** — measured with `scripts/studio/measure-ui.luau` and `scripts/studio/overlap-audit.luau` on 750x381 (323 usable), 401x778 and 1375x1032:
- [ ] Every pie arc matches its wheel's odds within 1 degree. Lune spec on `WheelArt.arcs`, plus a measured screenshot of Basic (Legendary 1.8, Epic 16.2) and Super Epic (Legendary 43.2).
- [ ] Each wheel shows one equal-size chip per rarity with odds above 0, each with that wheel's %. All chips on a wheel have the same `AbsoluteSize`.
- [ ] Chips show the real item icon (145 of the 150 Catalog items have an `icon` id; the 5 moves use their kind glyph). The icon ids are confirmed to load in a live server, or the glyph fallback shows; a check in the playtest report.
- [ ] Spin stops inside the rolled rarity's arc. In 10,000 seeded `pickLanding` runs per wheel and rarity (Lune): the last 20 degrees cross only that rarity or lower; the stop is at least 4 degrees from any higher arc; the angle and speed curve falls monotonically after the wind-up.
- [ ] The visual result matches the server: the landed arc's rarity equals `Catalog.get(result.itemId).rarity` in 20 Studio spins across all wheels.
- [ ] Each mini pie has 40 instances or fewer (`#pie:GetDescendants()`). The spin wheel has 110 or fewer. No tween or RenderStepped connection remains 1 s after the screen closes.
- [ ] Wheels list at most 20 words (item names and numbers excluded); plate messages at most 6; buttons 1 word (pending open question 1); at most 3 text sizes per surface.
- [ ] On all three devices: every button and chip hit area is at least 44 px; all text is at least 16 px; nothing spills outside the panel or off-screen; gaps of at least 8 px between neighbouring regions, including the chip rows (no exception).
- [ ] Every press gives visual and sound feedback within 0.1 s. Spin shows loading until the server replies. A refusal shows a PlateMessage; nothing is silent (including an unknown item id).
- [ ] Reduced motion: no wind-up, tween, ticks, flapper, burst, rays or count-up; the final angle is still inside the rolled arc; the pedestals don't turn.
- [ ] The reveal has only "Wheels" (or "Back to wheels") and "Done": no respin, no shop link, no Robux. Its buttons are inactive for the first 0.5 s.
- [ ] Restricted test profile: the plate stub shows spinnable tickets with the earned glyph, and the bars count from them.
- [ ] Floor wheel: the 16 `Wedge` parts are gone, one decal is on the rim face, the rim is cream-chrome at rest and flashes gold on a Legendary, and the pointer is teal. Tag, prompt and Sign still work; no sound. (Blocked until the decal is uploaded.)
- [ ] Showcase: 4 equal pedestals, Common to Legendary, Neon ring in rarity colour plus a pip decal; real pool items with at most 6 parts each; swapped every 600 s only when nobody is within 30 studs; no timer shown; turning only within 60 studs and not under reduced motion. Lights stay 14/18 and SurfaceGuis 76/90. (Pip decals blocked until uploaded.)
- [ ] The flaw-review table above is completed with front, back, side and 3/4 screenshots for the decal, each pedestal and each showcased model.
- [ ] The menu's featured chips match the four pedestal items, or the `Config.WheelFeatured` fallback if the attribute is absent.
- [ ] Layout by construction: every region in the layout map is a child of a `UIListLayout`, `UIGridLayout` or `UIFlexItem` with `UIPadding` and size constraints and carries `LayoutRegion = "<Name>"`. No child of a layout sets `Position`; free offsets appear only inside `WheelLayer` and `Pie`, a chip's pips, the plate's marquee and `FxLayer` (checked in code review).
- [ ] Overlap audit: `scripts/studio/overlap-audit.luau` (with `ONLY = "Menus"`, plus one full run with `ONLY = nil` in states A6, A7 and A14 to catch toasts and the flying stub) reports **0 unintended overlaps, 0 clipped, 0 off-screen and 0 text overflow** in each of the 20 states A1 to A20 on phone landscape 750x381, phone portrait 401x778 and tablet 1375x1032. That is 60 labelled runs, with the outputs in `docs/reviews/wheel-engaging-ui.md`.
- [ ] Every intended overlap that the audit lists has a reason that matches the brief's "Intended overlaps" table word for word, and lies inside that reason's scope. The burst appears only in A12, and the flying refund stub only during its 0.5 s flight.
- [ ] Layout spec: `tests/specs/wheellayout.spec.luau` runs `WheelLayout.compute` for the three safe areas (750x323, 401x720, 1375x974) and every state A1 to A20. Through `Overlap.find`, it asserts zero unintended overlaps, zero off-screen and zero clipped. It also asserts every pair in the no-overlap table at its minimum gap, and that every rect lies inside the safe area. It asserts taps of at least 44 px, text of at least 16 px and at most 3 text sizes per surface.
- [ ] The spec asserts the worst-case content fits: the longest Catalog name in at most 2 lines on the card and the tiles (found by scanning `Catalog`), "99,999", "100K", "1.2M", "250 more", "+100", "Coming soon" and each PlateMessage string. It uses the text-width factors in `Config.UIKit.Wheels`.
- [ ] The spec asserts that the reduced-motion (A18) and loading (A5) rects are identical to their default states, and that every size-changing motion in the "Motion that changes a size" table fits its gap. It asserts that the wheel art fits its box (pointer top at least 0; chip outer radius 0.355 or less, under the face radius of 0.41), and that the burst ellipse and the rays stay inside the Body on all three devices.
- [ ] `tests/specs/menulayout.spec.luau` has no wheel entries left in `KNOWN`, and its wheel models are replaced by `WheelLayout` (no wheel screen is modelled from hand-copied offsets). `Menus.luau` contains `WheelLayout.compute`, and the spec pins it.
- [ ] No toast or banner is laid over the open wheel panel: wheel messages appear in the PlateMessage, and other systems' toasts are queued until the panel closes. Check it in A6 and A7 with a Perks toast fired while the panel is open.

**Open questions for Daniel** —
1. **Reveal button copy:** "Back to wheels" (3 words, recorded in `design.md` S2) breaks the 1-word button rule. Recommend a back icon plus "Wheels". Same destination, same S2 intent.
2. **Featured chips that follow the showcase** (they change every 10 minutes, synced to the pedestals) **or a fixed list** in `Config.WheelFeatured`? Recommend following the showcase. It ties the menu to the world, and every item stays in the pool, so nothing is missable.
3. **Top-prize spotlight option (not recommended):** a ViewportFrame of the featured Legendary model on the spin screen. Cost: 1 ViewportFrame, 1 Camera and a model clone of at most 6 parts, rendered once (static). Small on a phone, but it brings back "jackpot" framing and breaks equal chip sizes. Real icons (now on 145 items) plus the 3D pedestals already show real prizes. Use a ViewportFrame only as the fallback if icon ids fail to load live, and then only for the 4 featured chips (4 ViewportFrames, about 30 instances, static).
4. **Honest answer to "does a pie with kind-glyph chips show real prizes?":** no. A paw on a ring says "a pet", not "this pet". That design only works because the chips carry real item icons, which the catalog has. If live loading fails, the fallback in question 3 is needed to meet the quality lesson.
5. **Toasts while the wheel panel is open:** queue them until it closes (recommended: nothing covers the panel and nothing is lost), or let only reward toasts through by moving them into the plate as well?
6. **Big ticket numbers:** "100K" and "1.2M" on the wheel plates from 100,000 tickets (recommended; it keeps the portrait title readable), or always the full number with the title shrinking to an icon on portrait?

**Mockup** — docs/ui/wheel-engaging.html (the "Layout map" option outlines every region with its size, hatches the intended layers, and counts unintended overlaps, gaps under 8 px and text overflow live per frame)
