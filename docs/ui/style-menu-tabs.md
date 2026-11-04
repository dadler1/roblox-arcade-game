## UI brief: Style menu tabs (the Style / Customize window: category rail + rarity chips)
Card: style-menu-tabs (Daniel's playtest, 2026-11-03) · Trends brief: not re-read; the change is layout only · Mockup: `docs/ui/style-menu-tabs.html`

**Lessons applied** (`docs/quality-lessons.md`): no overlap by construction (a layout map and a Lune spec); at most 3 text sizes; every text 16 px or more; taps 44 px or more with 8 px between; centred by construction; the window title matches its door; every state designed; drawn icons, no emoji; a brief with numbers that a spec can hold.

**Reference (docs/ui/references/README.md).** Pattern 3 of `top-game-3.png` (chunky tab buttons down a panel with the chosen one lit) and pattern 4 (cards are blocks of colour). The rarity chips take pattern 2 (colour has a meaning: the rarity colour). The title tab is pattern 1, the red X is pattern 2 of "Pop-ups and windows".

**Player goal & moment** — A 9 to 15 year old taps the Style door to put on a pet, a hat or a back item they just won. In 5 seconds they want: the right category, then "what is my best one?", then one tap to wear it.

**What was wrong.** One long list: a chip bar that scrolled sideways (All, five kinds, four tiers, Perks = 11 chips) over a list with a section per kind. To go from Hats to Pets you scrolled sideways or down through everything. Now there is one place per category (the rail), one place per tier (the chips), and only the grid scrolls, up and down.

### Layout
Panel: the cabinet panel (`UI.cabinetPanel`) in the Style window's pink trim. 92% x 88% of the safe area, capped at 820x640; **on a phone held sideways (safe height under 500) 96% x 96%**, because five 44 px tabs and four 8 px gaps need 252 px and the usual panel leaves 208. Numbers come from `src/shared/StyleMenuLayout.luau` (spec `tests/specs/stylemenulayout.spec.luau`).

| Region | Phone landscape 750x323 | Phone portrait 401x720 | Tablet 1375x974 / desktop |
| --- | --- | --- | --- |
| Panel / content | 720x310 / 696x286 | 369x634 / 345x610 | 820x640 / 796x616 |
| Title row | tab + collection pill + X sit over the RIGHT column (tab at x 132); body is the whole content | on top, 52 px, tab at the left, pill and X at the right | same as portrait |
| Rail (left) | 124 wide, 5 tabs of 50, gaps 9, 286 tall (fills the body); icon 28 beside the words | 116 wide, 5 tabs of 101, gaps 13, 557 tall; icon 36 above the words | 127 wide, 5 tabs of 103, gaps 12, 563 tall |
| Chips | one row, 44 tall, y 52 | wrap to rows (3 at 229 px), 44 each, gaps 8 | one row, 44 tall |
| Grid | x 132, 564 wide, y 104, 182 tall (1.15 tile rows); 5 columns of 104 | x 124, 221 wide, 2 columns of 102 | 661 wide, 512 tall (3.2 rows), 6 columns of 102 |

Right column order: chips (44 per row), 8, the grid (a `ScrollingFrame`, up and down only). The grid keeps the existing tiles untouched (`UI.itemTile`, 158 tall, art 72, perk token, perk caption, "Equipped" pill), so nothing about a card changes. The perk rack (worn perks) stays as the first row of the grid.

Built by construction: the rail is a `UIListLayout` of five `TextButton`s; the chips a wrapping `UIListLayout`; the grid a `UIGridLayout`. Only the grid's top (below the chips) is set in code, from the chips' real height, so a wrapped chip row pushes the grid down and never overlaps it.

### Sibling table
| Element | Size | Words | Icon | Corner / outline | Source |
| --- | --- | --- | --- | --- | --- |
| Rail tab (new) | 124x50 (L), 116x96 (P/T) | name 18 FredokaOne + count 16 | drawn, 28 (L) or 36 | 12 / 2 px Border, chosen: 3 px white | `Menus.openCustomize` |
| Rarity chip (new) | AutoX x 44 | 16 FredokaOne | none (Perks: bolt 20) | 12 / 2 px in its rarity colour | `Menus.openCustomize` |
| Collection pill (new) | AutoX x 36 | 18 | star 20 | 999 / 2 px Border | same |
| Item tile (unchanged) | one grid cell x 158 | name 16 | item art 72 | 8 / 2 px rarity colour | `UI.itemTile` |
| Close X (unchanged) | 44x44, top-right | none | `close` | round, red | `UI.closeButton` |
| Emotes / Shop windows | 560 / 620 caps | 26 title | | same panel | `Menus.window` |

Differences with a reason: (1) the Style window caps at 820 wide, not 620, so a desktop shows six tiles a row; (2) on a phone held sideways the title tab moves 132 px right and the panel is 96%, because the rail needs the full height; (3) the window is titled **Style**, the same word as its door (it was "Customize" under a door called Style).

### Numbers that must hold
1. Every tab is 44 px or more in both sides (it is 50 x 124 on a phone held sideways), gaps between tabs 8 px (4 only below a 252 px body), five tabs and four gaps fill the body to within 20 px.
2. Chips are 44 px tall, 8 px apart, never scroll sideways; one row on a phone held sideways and on larger screens.
3. The grid is at least 158 px tall (one whole tile row) on every device; 2 to 6 columns, tiles 96 px or wider.
4. 8 px between the rail and the right column, and between the chips and the grid.
5. Text: title 26, rail name and collection 18, everything else 16; nothing under 16.
6. Words on screen at most 20 (not counting item names and numbers): see the budget table.
7. The title row never touches the X: pill right edge 8 px left of the X.

### States
| State | Looks like | Copy |
| --- | --- | --- |
| Default | the remembered tab lit pink with a white 3 px outline; chips with the remembered tier lit in its colour; the grid of owned items, rarest first | |
| First open | the first category you own something in (Pets first); All tiers | |
| Equipped | the existing green "Equipped ✓" pill on the tile | "Equipped ✓" |
| Emote tile | "Use in Emotes" pill; a tap tells you where to play it | "Play emotes from the Emotes menu." |
| Tier chip with none owned in this category | dimmed (text 45% faded), still tappable | |
| Empty category (nothing owned) | centred line and one coral button; the chips stay | "No pets yet! Spin to win one." + **Spin** (opens the prize wheels) |
| Nothing in this tier (you own some of the category) | centred line, secondary and primary buttons | "No Epic pets yet." + **Show all** (clears tier and Perks) + **Spin** |
| Perks only, none | same | "No perk pets yet." + **Show all** + **Spin** |
| Tier and Perks, none | same | "No Legendary perk emotes yet." |
| Unowned / locked | not listed. After the last owned item of a whole category (All tiers, Perks off) one grey tile "46 to find" with a drawn ? opens the prize wheels. It hides under any filter. | "46 to find" |
| Perk rack | worn perks as tokens with their lines, the first row of the grid, unchanged | |
| Aura badge | "Adds aura" on Pet, Hat and Back tiles is **not built yet** (card aura-battles P4, `Config.Aura.HintSlots`); the tile keeps its top-right and bottom-left corners free for it (perk token top-left, pill bottom) | |
| Narrow screen, many chips | the chip row wraps to two or three rows; the grid moves down | |

### Copy and text budget
Strings: "Style", "Pets", "Hats", "Backs", "Moves", "Emotes", "All", "Common", "Rare", "Epic", "Legendary", "Perks", "37/150" (digits), "12/58", "Equipped ✓", "Use in Emotes", "46 to find", "Show all", "Spin", and the lines in the state table.

| Surface state | Words (names and numbers not counted) | Limit |
| --- | --- | --- |
| Default | Style 1 + 5 tab names + 6 chips = 12 (+1 "Equipped" per worn tile, + 2 "to find") = 15 | 20 |
| Empty category | 12 + "No pets yet! Spin to win one." 6 + "Spin" 1 = 19 | 20 |
| Empty tier | 12 + "No Epic pets yet." 4 + "Show all" 2 + "Spin" 1 = 19 | 20 |
| Worst case | 12 + "No Legendary perk emotes yet." 5 + 3 = 20 | 20 |
Counts are digits with a slash ("12/58"), not "12 of 58", for exactly this reason.

### Feedback map
| Trigger | Visual | Sound | Reduced motion |
| --- | --- | --- | --- |
| Tap a tab | lit tab changes at once; the kit's candy gloss and press shade; grid back to the top | `BrickPop` (the kit's button pop) | no tween is used |
| Tap a chip | the chip fills with its tier colour and a white 3 px outline | same | same |
| Tap a tile | unchanged (dims while held; equips) | server's equip answer | unchanged |
| Win an item while open | counts and list update (State.changed) | | |

### Dismissal
The red X at the top-right (`UI.closeButton`, 44 px), unchanged; the Style door and the wheel's "Spin" button replace this window with the next one. No exceptions.

### Centring and spacing
Phone landscape: content 696x286. Rail 124 | 8 | column 564. Tabs 50 high, gaps 9: rail 286 of 286 (the margin is 12 above and below, the same as the grid's). Tab text block centred vertically in each tab (the list layout's centre alignment); icon and words are one centred group. Chips start 52 px down (44 title row + 8). Tablet and portrait: the leftover height is shared out between the five tabs, so the rail ends where the grid does.

### Usability and style rubric (answers)
U1 clear in 3 s: the rail names the category, the chips name the tier. U2 one primary: the coral Spin in an empty state only. U3 all buttons labelled. U4 44 px (50 or more for tabs). U5 nothing hidden: the rail never scrolls, the chips wrap. U6 pressed state on every button. U7 every state above. U8 gamepad: right from the chosen tab goes to the chips and left comes back; X closes. U9 copy short and kind. U10 counts are digits, tabs show how many you own. U11, U12 no cost, nothing destructive. S1 tokens only (palette colours, `Config.RarityColors`). S2 kit parts: `UI.cabinetPanel`, `UI.candy`, `UI.chunkyButton`, `UI.itemTile`, `UI.closeButton`, `DrawnIcons`. S4 drawn icons (`CategoryIcons`: paw, top hat, backpack, footprints, smiley), no emoji. S7 colour is never the only signal: the chosen tab also has a thicker white outline and its count turns white; the chosen chip has a white outline.

### Quality score (self, 1 to 5)
Clarity 5 · Feedback 4 · Reward moments 3 (no change; the count and "to find" tile are the goal gradient) · Visual consistency 4 · Motivation 4 (no loss framing; "46 to find" opens free wheels) · Mobile and access 4 · Polish and cost 4 (about 90 instances per render, rebuilt on a tap) · Immersion 4 · Text load 5 · Fun 4. Hero visual: the five drawn category icons on lit tabs.

### New tokens / components
`src/shared/StyleMenuLayout.luau` (the numbers), `src/client/CategoryIcons.luau` (five drawn icons), additions to `src/shared/CustomizeFilter.luau` (remembered state, rarity counts, empty copy). No `Config` or `UI.luau` change.

### Acceptance criteria
- [ ] Five labelled tabs down the left, one per category, each with how many you own; the chosen one is clearly lit.
- [ ] Rarity chips All, Common, Rare, Epic, Legendary (the four tiers in `Config.Rarities`) and Perks; no sideways scrolling anywhere.
- [ ] Only the grid scrolls, vertically.
- [ ] The last category and filters are remembered until the game closes.
- [ ] Equip, unequip, perk hold, rack, rarest-first order unchanged.
- [ ] Measured on 750x381, a tablet and a desktop: see "Measured" below.

### Measured (Studio playtest 2026-11-03, `scripts/studio/style-menu-check.luau`, iPhone 17 Pro and iPad Pro M5 simulators)
Numbers are GUI pixels from `AbsoluteSize` / `AbsolutePosition`.

| Check | Phone landscape (gui 750x323) | Phone portrait (401x720) | Tablet (1375x974) |
| --- | --- | --- | --- |
| Panel | 720x310 | 369x634 | 820x640 (the cap) |
| Rail | 124x286, 12 px from the panel's top, bottom and left | 116x557 | 127x563 |
| Tabs | 5 of 124x50, gaps 9; icon-and-words group 0.0 px off the tab's centre | 5 of 116x101, gaps 13; 0.0 off centre | 5 of 127x103, gaps 12 |
| Chips | 1 row; All 44, Common 83, Rare 55, Epic 52, Legendary 95, Perks 87 wide, all 44 tall, 8 apart, span x 159 to 615 of the column's 159 to 723 | 3 rows (All, Common, Rare / Epic, Legendary / Perks) | 1 row, 661 wide column |
| Grid | 564x182 at y 122, 5 columns, tiles 104x158, scrolls Y only (canvas 490) | 221x402, 2 columns, tiles 98.5 before the final cell-size change, 102 after | 661x512, 6 columns, tiles 102x158 |
| Title row | tab 88x38, pill 99x36, X 44x44; pill to X 8 px, no overlap | same, pill to X 8 px | same |
| Text under 16 px | none | none | none |
| Text wider than its box | none | none | none |
| Overlaps (rail, chips, grid, pill, title tab, X, tabs, chips) | none | none | not run as a script; none visible |

Items checked by clicking: tablet, Moves tab (nothing owned) gives the centred line "No moves yet! Spin to win one." and a coral Spin button; Hats then Epic gives 2 tiles with the Epic chip lit and Legendary dimmed. Screenshots (one per device) were taken in Studio during the pass.

**Not verified:** the landscape-phone empty states (the simulated touch device ignored the mouse click; the empty block's new "as tall as the grid area" height was only checked on the tablet before that change), the Perks switch with a perk item owned, the aura badge (not built), a gamepad walk-through of the focus order, the portrait numbers after the last cell-size change (they follow from the layout spec), rotating the device with the window open (the columns are fixed when it opens), and the `overlap-audit.luau` run. The ui-reviewer report is `docs/reviews/style-menu-tabs-ui.md` if it was run.
