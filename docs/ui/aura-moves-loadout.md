## UI brief: Aura battle moves loadout (R-0046 slice A, Trello 196)
Card: `docs/cards/aura-moves-loadout-spec.md` (working design = DM1 to DM5 all "A") · Trends brief: current (`Review again by 2026-12-31`, not past) · Mockup: `docs/ui/aura-moves-loadout.html` (28 frames; battle frames drawn over the real captures in `docs/ui/references/aura-battle/`, judge-v2 `data-frame` / `data-layer` marks) · Requirement R-0046 (slice A only).
**Not yet rendered or audited**: this session had no shell or browser. Before the PO shows Daniel: `node scripts/mockjudge/run.mjs docs/ui/aura-moves-loadout.html`, fix every FAIL (the page also runs its own overlap, 44 px, 16 px and avatar-box check in the line under the header), then the judges.

**Trend that changed the design** (`docs/trends/ui-designer.md`): "readable in 3 seconds on a phone-recorded screen, no chat, rarity colour first, no 'new', 'limited' or 'last chance' tags". Result: every move is one **gem** whose point count rises with rarity (circle, hexagon, diamond, 5, 8, 12 points) so a clip or a colour-blind child reads rarity from shape; no "new" tags anywhere; the door badge is a plain "!" with no sound.
**Quality lessons applied** (`docs/quality-lessons/ui-designer.md`): 2026-11-04 *no sideways scrolling, categories labelled* (lanes stack vertically; the Moves/Sets switch is two labelled buttons, see Layout); 2026-11-04 *label says what it does* (Round win, Finisher, Free move, Claim 3 moves); 2026-11-04 *battle screen one decision at a time* (the result adds one read-only card pair, no new action); 2026-11-03 *HUD set: one size, one baseline, count is a badge* (door sibling table); 2026-11-04 *tick is a sticker* (outlined tick sticker marks the equipped move); 2026-11-02 *wheel must show what can be won, odds before the spin* (odds before the claim); 2026-11-02 *no overlap, every state on three devices* (layout map below); 2026-11-02 *X on every optional surface*; 2026-11-12 *the aura battle is the real avatars, light overlay* (world plaques, no panel in the battle); 2026-11-02 *one palette* (Uncommon = Lime, Mythic = Magenta, no raw colour).

## Token plan (written before the mockup, critiqued after)
- **Colour:** Ink `#0B0914` and Panel `#1B1230` (cabinet), Magenta `#FF3CC8` (panel trim, and Mythic), Coral `#FF705C` (the one primary: Claim, Done, Rematch), Gold `#FFC440` (equipped ring only), Cyan `#3CE6FF` and Magenta (the two sides, as in the overlay). Rarity edges: Common `#AAB2BD`, **Uncommon Lime `#50FF8C`**, Rare `#409CFF`, Epic `#B05CFF`, Legendary `#FFB830`, **Mythic Magenta `#FF3CC8`**.
- **Type:** Fredoka One for everything, three sizes on a surface (26 title and big button, 20 lane words and switch, 16 names and numbers), outlined 5 px so it reads over a capture.
- **Layout:** three horizontal lanes, one per beat; each lane = a slot head (the equipped gem) and a wrapping row of tiles. Left aligned, tiles on an 8 px grid, everything else centred by construction.
- **Principles:** (1) the gem is the one hero and one language: tile, odds row, reveal, plaque, result row; (2) a lane always has exactly one lit tile, so the loadout reads without a legend; (3) nothing that is not yours to choose is dangled.
- **Review of the plan, changes made:** the first plan was a side column of three slot cards plus a collection grid (the P6 pattern). At 750x381 that needs 3x62 + 2x8 high slots *and* a scrolling grid, so even a day-one player (three moves) would scroll. Merged slot and collection into lanes: the lane head is the slot, the tiles are the collection, 3 x 64 + 2 x 8 = 208 px = the whole pane, no scroll on day one. Second change: the starter offer was a 9-tile grid; made it three odds columns (one per beat) with percent fill bars, so the odds are a picture first and a number second.

## Player goal & moment
A 9 to 15 year old opens **Battle** to look cool in the next fight. In 10 seconds she wants to: (a) first time, get her three free moves and see what she can get; (b) later, see which move plays at the entrance, the round win and the finish, and swap one with one tap. During a battle she wants to read what the other player is doing (name and rarity) without reading a panel. After the battle she wants to see "what did they use?".

## Trend & benchmark
| Pattern (mechanic, not the game) | What it does well | Source, rating | What ours does better |
| --- | --- | --- | --- |
| Deck/loadout screens in card-battler mobile games: a few fixed slots on top, the collection below, one tap swaps | The loadout is visible and the swap is one step, so players tune between matches ([Clash Royale UX breakdown](https://discover.therookies.co/2020/02/24/game-design-ux-best-practices-detailed-breakdown-of-clash-royale/)) | **M** (credible third party) | The slot *is* the lane head, so there is no second list to scan; a Free move tile makes "nothing equipped" a normal choice, not an error |
| Rarity as frame colour (loot games since the 1990s) plus corner marks | Players read value at a glance ([Path of Exile forum thread on rarity colours in inventory](https://web.poecdn.com/forum/view-thread/3864652)) | **L** (community thread, a hypothesis for colour-blind readers) | Colour is never alone: gem point count + the word on plaques and reveal; six colours, but only two new tokens |
| Roblox emote wheels: 4 to 8 slots, assigned by hold-and-select, spins that cycle before landing ([Roblox emote guide](https://allthings.how/street-fighter-6-x-ubg-how-to-get-and-equip-emotes-in-roblox/)) | Familiar to the audience | **L** (guide site) | No hold gesture and no cycling reel: one tap, and the reveal never shows a rarity the player cannot get (no near-miss) |
| Roblox's own UI guidance: clear, consistent, touch-sized ([Creator Hub UI and UX design](https://create.roblox.com/docs/en-us/production/game-design/ui-ux-design)) | The platform baseline | **H** | Meets it; the hero is a world object (plaque), not a panel |
Reference patterns used (`docs/ui/references/README.md`): 1 colour has a meaning (coral go, violet other, red close), 2 chunky, 3 tilted title tab, 4 cards are blocks of colour with big art (tiles, reveal cards), 5 tilted tags (the Free tag), 7 HUD sticker with a badge (Battle door), 8 even gaps.

## Sibling table
**Battle door and its row** (HUD; source `Config.Doors`, `DoorLayout`, `Door.luau`; no new door, no size change):
| Element | Phone | Tablet | Word and baseline | Art | Corner | Source |
| --- | --- | --- | --- | --- | --- | --- |
| Style, Emotes, **Battle**, Help | 56x64 hit box, gap 8 | 80x92, gap 12 | 16 px / 20 px, last line of the box, one baseline | 44 / 64 sticker, outlined | none (no plate) | `Config.Doors.Phone/Tablet` |
| Ticket readout + shop plus | 136x44 + 44 | 170x55 + 55 | number 20 | coin 28 | capsule 999 | `DoorLayout.readout` |
| **Battle badge (new state)** | 24 px circle | 28 px | "!" 16 outlined, Badge red `#C83240`, 3 px outline | none | 999 | `Doors.get("mog").setBadge("!")` |
Differences: only the badge. It sits at the box's top-right corner (6 px overhang into the 8 px door gap, never touching the next box) and never moves the word, the same as the Gift badge. No pulse, no sound, no toast (the Gift row's "!" hop applies once, below).

**Battle gear window** (new rows; kit parts `UI.panel`, `chunkyButton`, `UI.closeButton`, tile = `UI.make` card with a rarity `UIStroke`):
| Element | 750x381 | 401x778 | Tablets | Label and size | Corner / outline | Source |
| --- | --- | --- | --- | --- | --- | --- |
| Panel | 690 x 284 (fits content, cap `0.88 x 323`) | 368 x content (432 day one), cap 633 | 720 wide (1375x1032), 560 wide (1032x1375), content high | title 26 | 16, 3 px outline, magenta trim | window family |
| Title tab | about 212x38, tilted -2 degrees | same | same | "Battle gear" 26 | 12 | P6 brief |
| Moves / Sets switch | 2 x 108x44, gap 8, 8 left of X | one row of 2 x (inner-8)/2 below the title, 44 high | as landscape | 20 with a 24 icon | 16 (kit button) | `chunkyButton` secondary lit / quiet |
| X | 44x44 top-right, inset 0 in a 12 pad | same | same | none | round | `UI.closeButton`, `CloseLayout` |
| Lane head (slot) | 96 x lane height | row 28 high above the lane | 96 / 28 | word 16 / 20 | 12 | new `MovesLayout` |
| Tile | 182x64 (3 per row) | 168x64 (2 per row) | 192x64 / 173x64 (3 per row) | name 16, up to 3 lines | 12, 3 px rarity edge | new |
| Odds card | 214x144 (3 columns, gap 12) | 345x140 (stacked) | 224x144 / 345x140 | beat 20, rows 16 | 12 | new |
| Odds row | 198 x 28 | 329 x 28 | same | name 16 + percent 16, gem 20 | 8 | new |
| Claim / Done | 320x44 centred | full width 44 | 320x44 / full | 26 + 28 icon | 16 | `chunkyButton` primary |
| Reveal card | 214x144 (same footprint as the odds card) | 345x100 (row) | same | beat 16, name 20, rarity 16 | 12, 3 px rarity edge | new |
Every difference has one reason: 64 high tiles keep three lanes inside 208 px (3x64+2x8); 214x144 cards keep three odds rows and a header inside 144; stacked layouts use the same rows, only wider.

**Battle overlay and world** (siblings of the new plaque and result cards): name plaque (existing, about 243x56, gold outline) and move plaque (new) share the 20/16 sizes; result: aura line 380x34 and Rematch/Done 186x44 (unchanged, `docs/ui/aura-timing-clash-overlay.md`) and the new moves cards 178x100 each.
| Element | 750x381 | Other | Label | Outline | Source |
| --- | --- | --- | --- | --- | --- |
| Move plaque | 52 high, auto width (about 180 to 250), gem 38 | same px on every device (a world sign is pixel-sized) | name 20, rarity word 16 | 3 px rarity colour + 2 px outline | `MogSigns` callout plate |
| Moves card (you / them) | 178x100, rows 28, gap 8 between cards, x 193 to 557, y 62 to 162 | 186x100 side by side (1375x1032, y 342 to 442 design px); 304x100 stacked (401x778) | 16 | 3 px cyan / magenta | new, in the match tray |

## Numbers that must hold
1. **Tiles and lanes:** every tile is 64 px high, text 16 px, tile gap 8 px, lane gap 8 px; at 750x381 three lanes of at most one row each are 208 px, the whole pane, with no scroll; a lane head is 96 px wide (landscape) with a 40 px gem. Tiles per row: 3 on 750x381, 1375x1032 and 1032x1375, 2 on 401x778. No sideways scroll anywhere.
2. **Panel:** 750x381 panel is 690 wide and at most 284 high, centred within 1 px; header row 44; the X is 44 px at the top-right, 8 px from the switch; switch buttons are 108x44 (landscape) and (inner-8)/2 x 44 on its own row below the title in portrait; every tap target at least 44 x 44.
3. **Starter offer:** three odds cards 214x144 with 12 gaps, rows 28 high; the percentages of each card sum to 100 and equal `BattleMoves.starterOdds(beat)` (35/35/30, 35/35/30, 70/15/15); the Claim button is 44 high, 16 below the cards, and exists only after the odds are drawn (same frame).
4. **Reveal:** the three cards have exactly the odds cards' boxes (nothing moves); the face-down card shows no rarity colour; the final frame equals the reduced-motion still frame; the Done button enables only after the third card is face up.
5. **World plaque:** 52 high, gem 38, name 20, rarity word 16; one plaque per performer per beat, visible for the beat's length (entrance 1.4 s, round and finisher 1.5 s); its frame colour is the move's rarity colour; at the entrance it hangs 6 px under the name plaque (above it in portrait, where the name plaque sits on the bottom edge).
6. **Result moves:** two cards 178x100 (750x381) with rows 28 high, 10 px below the top row and 10 px above the verdict ribbon; no box on an avatar box; every name up to 16 characters fits on one line at 16 px (longer names truncate with an ellipsis; the longest slice A names, "Spotlight Glide" and "Arcade Champion", are 15); an empty slot reads "Free move".
7. **Door:** the Battle door keeps 56x64 (phone) and 80x92 (tablet); the badge is 24 / 28 px with 6 px overhang at the top-right; the word under the door does not move; word count of the HUD at rest equals the door count (4 in the row shown).
8. **Contrast and signals:** rarity words at least 4.5:1 on the tile; the rarity is readable from the gem shape alone (the spec `moveslayout.spec` asserts six distinct point counts); no new raw colour.
Layout numbers live in a new pure module `src/shared/MovesLayout.luau` (`tilesPerRow(innerWidth)`, `tileWidth`, `laneHeight(n, cols)`, `panelSize(device, contentHeight)`, `offerCard`, `resultCards(device)`), asserted by a new `tests/specs/moveslayout.spec.luau` for the three devices plus the tablet portrait.

## Layout
**750x381 (binding, 750x323 usable).** Dimmed world behind (translucent scrim). Panel 690x284 centred (top 19). Header row (44): title tab left, **Moves | Sets** switch right of centre, X top-right. Pane (208): three lanes. Primary action: none in the loadout (one tap on a tile equips); in the offer it is Claim, in the reveal it is Done. Hero: the lit gems of the three lane heads.
**401x778.** Panel 368 wide, content high. Header 96: title + X, then the switch on its own row. Lanes: a 28 px head row (gem 28 + word 20) over a 2-column tile grid.
**1375x1032 / 1032x1375.** Same as landscape / same as portrait with 3 columns: panel 720 / 560 wide, content high, UI scale 1.25 (the mockup is cropped to the captures, 1375x838 and 1032x843).
Kit parts: `UI.panel` (title tab, trim), `UI.chunkyButton` (switch, Claim, Done), `UI.closeButton`, `UI.make` cards for tiles and odds cards, drawn gems through `DrawnIcons`.

## Layout map
| Region | Anchor | Size 750x381 | Parent | Gap to neighbours | Built with |
| --- | --- | --- | --- | --- | --- |
| Scrim | fill | 750x323 | gui | n/a (intended overlap) | Frame, 55 % black |
| Panel | centre | 690x284 | scrim | 30 left and right | `UI.panel`, `UISizeConstraint` |
| Header row | top of the padded panel | 666x44 | panel (12 pad) | 8 to the pane | tab, switch, X placed by `CloseLayout` |
| Switch | right, 52 from the right edge | 224x44 (2 x 108, gap 8) | header | 8 to X, at least 8 to the tab | `UIListLayout` horizontal |
| Pane | below header | 666x208 | panel | 8 to the header | `UIListLayout` vertical, gap 8; `ScrollingFrame` (vertical only, bar 6 px) when taller |
| Lane | row | 666 x (64 per row) | pane | 8 between lanes | `UIListLayout` horizontal: head, grid |
| Lane head | left | 96 x lane | lane | 8 to the grid | Frame, gem 40 + label 16 |
| Tile grid | right | 562 wide | lane | 8 between tiles | `UIGridLayout` 3 columns, cell 182x64 |
| Odds cards | pane top | 3 x 214x144 | pane | 12 | `UIGridLayout` 3 columns |
| Claim row | below the cards | 320x44 centred | pane | 16 | `UIListLayout` vertical, centred |
**Intended overlaps (layers):** scrim over the world (dims it; `IntendedOverlap = "scrim"`); tick sticker at a lit tile's top-right corner, `"equipped tick"`; mastery pill at a tile's bottom-left, `"mastery badge"`; Free tag at the Claim button's top-left corner, `"free tag"`; locked pill over the dimmed lanes, `"locked notice"`; scroll bar, `"scroll cue"`; side marker (diamond / disc) on a result card's top border, `"side marker"`; world plaques over the world (BillboardGui, not UI); door badge, `"door badge"`; title tab overhang, `"tab"`.
**States on the layout:**
| State | What changes | Size effect |
| --- | --- | --- |
| Day one (moves) | each lane: Free move + owned tiles, one lit | none (208 px) |
| Grown collection (moves-full) | 2 rows per lane, pane scrolls, 12 px right pad for the bar | pane ends on a whole lane (Entrance, or Entrance and Round win in portrait) with an 8 px margin, lanes 12 px apart; a 28 px "More below: ..." strip with a chevron sits under the pane; a lane's last row is filled with dashed "Locked" tiles (lock icon, not tappable) so no grid cell is bare; only the pane scrolls, never the panel |
| Empty slot (moves-free) | the Free move tile is lit; the lane head shows a dashed gem | none |
| Locked in battle | tiles at 50 percent and not tappable, a pill "Locked in battle" over the pane | none |
| Offer / reveal | 3 columns of 214x144, Claim or Done 16 below | none (same footprint) |
| Large numbers / long text | mastery capped at 99 (pill widens, 16 px); names wrap to 3 lines, or truncate on the result rows | none |
**No-overlap check** (arithmetic, 750x381): header 44 + 8 + pane 208 = 260 = panel inner (284 - 24); tiles 3 x 182 + 2 x 8 = 562 = 666 - 96 - 8; offer 3 x 214 + 2 x 12 = 666; offer cards 144 + 16 + 44 = 204 <= 208; result cards y 62 to 162, top row ends 52, ribbon starts 172, avatars outside x 193 to 557 at y 118 to 222 (left box ends 192, right box starts 560). 401x778: header 96 + 8 + 3 x 96 + 2 x 8 = 424 + 24 pad = 432 <= 633; stacked offer 3 x 140 + 16 + 16 + 44 = 496, panel 624 <= 633. Tablets: panel 720 x 284 and 560 x 380 inside 1100 x 624 / 825 x 628 design px.

## Spacing and centring
Margins per device from 4, 8, 12, 16, 24: panel pad 12; header to pane 8; between lanes 8; between tiles 8; odds cards 12; cards to Claim 16; rows inside cards 4. The panel is centred horizontally within 1 px (30 / 30 on 750); the offer is three equal columns and the Claim button is centred under them (x centre 345 of 690); a day-one panel is exactly as tall as its content (284 on a phone, 432 in portrait). Cut to balance: no heading line above the odds (the lane words are the headings), no "odds" caption (the percent signs say it), no caption under the lane head.

## States
Default / day one: three lanes, one lit tile each (lit = gold ring + tick sticker, not tilted). Empty slot: the lane's Free move tile is lit; nothing is an error. Loading (claim sent, waiting for the server): Claim shows the kit's loading state (spinner, disabled) within 0.1 s; the odds stay visible. Error (the server refused): the button returns to Claim and a 3 second toast "Try again" (2 words) shows; no state is lost, the claim is idempotent. Locked: described above; tapping a tile plays `Denied` and the pill pulses once (skipped with reduced motion). Success (reveal): described below. Empty collection (before the claim, with the feature on): the Moves tab *is* the offer. Feature off (`Config.Moves.Enabled = false`): the Moves tab and the badge are hidden; the Sets view is as P6.

## Dismissal
X on the Battle gear window (`UI.closeButton`, 44 px top-right, `CloseLayout.Inset`); it does what "no" does: closes, claims nothing (the offer returns next time, no penalty). Exceptions with reasons: the in-battle plaques are world signs (no dismissal); the moves cards are part of the match tray whose labelled Done is the exit (the existing exception); the door badge is a status mark, not a pop-up (it leaves when the moves are claimed).

## Feedback map
| Trigger | Visual | Sound (`Sfx`) | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Tap a tile | tile presses to 0.94 over 0.08 s; the old lit tile un-lights, the new one lights and its tick pops 0 to 1.2 to 1 (0.25 s Back Out); the lane head gem swaps | `BrickPop` | the equip remote answers in about 0.1 s; the tile is optimistic and rolls back on refusal | no pop; colours and tick change |
| Tap a locked tile | pill pulses once | `Denied` | 0.2 s | none |
| Tap Claim | button presses, goes to loading, odds cards turn face down in place (0.15 s) | `BrickPop` | see reveal | one frame swap |
| Tap Moves / Sets | switch lights, pane swaps (0.15 s Quad Out) | `BrickPop` | 0.15 s | instant |
| Plaque appears | scale 0.6 to 1 in 0.25 s Back Out, holds the beat, fades 0.15 s | `BrickPop` volume 0.3 (once per plaque) | at the beat's first frame | appears, no scale |
| Door badge appears | pops 0 to 1.2 to 1 (0.25 s) | none | once when the profile loads; the sticker hops 3 x 6 px once after the first battle result closes, then never again | badge only |
| Equip refused (server) | tile rolls back, toast "Try again" | `Denied` | 3 s toast | same |

## Reward moment (the starter reveal)
Anticipation: Claim pressed (0.08 s), the three odds cards flip face down in place (0.15 s) with a "?" gem and a white glare on the first. Payoff: Entrance flips at 0.45 s, Round win at 0.95 s, Finisher at 1.45 s (0.25 s each, scale X 1 to 0 to 1, Back Out), each ends with its gem, name (20), rarity word, a tick sticker pop and `BrickPop`; the last one adds `Collect`. A face-down card shows no colour and nothing cycles, so there is no near-miss; there is no re-roll and no second claim (the button is gone afterwards). Next goal: none by design (slice A has no source to point at; nothing locked is dangled). Done enables at 1.8 s; it returns to the Moves tab where the same three gems are lit, and the door badge leaves. Reduced motion: one swap at 0.15 s to the final frame (all three face up), one `Collect`, Done enabled at once. Proportionate: three cards, 1.8 s, no confetti.

## Copy
Battle gear (title, 2 words) · Moves · Sets · Entrance · Round win · Finisher · Free move · Claim 3 moves · Free (tag) · Done · Locked in battle · Try again (toast) · the 16 registry move names and 3 catalog names exactly as in spec section 7 and `Catalog` · rarity words Common, Uncommon, Rare, Epic, Legendary, Mythic (plaque and reveal only) · the percent figures (numbers). Result: the card needs no word (gems and names). Door: "Battle" (unchanged) with a "!" badge. No price, no wheel link, no "limited", no "new", no "odds" caption.

## Text budget
| Surface (state) | Words visible | Limit | What replaced the rest with a picture |
| --- | --- | --- | --- |
| Gear, moves (day one / empty slot / grown) | 14 (title 2, switch 2, lane words 4, Free move x 3 = 6) | 20 | the gems carry beat and rarity; no sentence |
| Gear, locked in battle | 17 (14 + "Locked in battle") | 20 | a lock icon with the pill |
| Gear, starter offer | 11 (title 2, switch 2, lane words 4, Claim 3 moves 2, Free 1) | 20 | percent bars instead of "odds" prose |
| Gear, reveal | 9 (title 2, switch 2, lane words 4, Done 1) | 20 | face-down "?" gems |
| World plaque | 1 (the rarity word) plus the move name | 6 | gem shape and frame colour carry rarity |
| Match result (added to the overlay) | 0 words added in a win; 2 ("Free move") when a slot was empty | 6 added | gems, names |
| HUD at rest | 4 (door words) | one per door | a badge, no word |
Text sizes: 26, 20, 16 only.

## Immersion
Hero per surface: the gear window's three lit gems (art, not text); the plaque in the world; the result's two gem columns. What lives in the world: the move name and rarity appear on a sign next to the performer, no panel. What moves and when: only on an action (equip tick pop, reveal flips, plaque pop); nothing animates at rest; the badge does not pulse. Cover-the-words test: three rows of gems with a lit one each (loadout), three columns with fill bars and a coral gift button (a free pick), a glowing frame beside the dancer (the move). Arcade materials: marquee-trimmed window, ticket-stub style cards with a thick lip, tilted tab and tag, neon rarity edges; no web-form rows.
**Design review lens (docs/design-review-lens.md), findings on the mockup:** 1 grounded: pass (cabinet card tiles, gems as arcade tokens, world sign); 2 hero: pass (gems), the offer's hero is the three columns, not a big number; 3 type: pass (one family, 3 sizes, no all-caps, no eyebrow); 4 structure carries meaning: pass (edge = rarity, ring = equipped, side colour = player, shape = rarity), the percent fill bar is information; 5 motion sparing: pass (reveal is the one orchestrated moment); 6 copy: pass, "Locked in battle" says why; 7 tokens first: written above, and changed the layout (see plan review); 8 palette: Lime and Magenta added as tokens, no raw colour; 9 quality floor: pass on paper (44 px, 16 px, reduced motion), not yet measured; 10 generic defaults: the three odds cards are intentionally alike (one per beat) but each carries its own beat icon and fill bars; 11 same game: tiles reuse the P6 card, the overlay's diamond/disc and the window family; 12 says what it does: pass; 13 plaque has one hierarchy (name above, rarity below): pass; 14 n/a. **Open finding (Minor):** the Moves | Sets switch deviates from the vertical-rail lesson (see Checks).

## Checks
**Accessibility:** text at least 16 px, 44 px targets, contrast at least 4.5:1 for the rarity words (Epic about 4.9:1 and Rare about 6.3:1 on the Panel by hand calculation; the spec confirms), colour never the only signal (shape + word), reduced-motion version of every animation, no chat or text input anywhere.
**Ethics checklist (`player-motivation`):** no loss framing: pass. No countdown, no "limited", no price, no wheel link: pass. Odds shown before the claim from the same Config the roll uses: pass (U11). No near-miss, no re-roll, no repeat: pass. No locked item dangled (Rare to Mythic hidden, DM3 A): pass. No rarity comparison between players on the result (cards list moves, not ranks; colour is the item's, not a score): pass. Free, once, earned by nothing, not paid-random: pass. The Free tag states "no cost"; if Daniel reads it as a price tag it is removed (one line).
**Usability and consistency rubric (`hangout-ui-style`):** U1 pass (three lanes of gems, one lit); U2 pass (Claim / Done coral, switch violet, X red); U3 pass (every button has a word: Claim 3 moves, Done, Moves, Sets; lane heads and Free move are labelled); U4 pass (all taps at least 44, 8 apart, Claim in thumb reach at the bottom centre); U5 pass; U6 pass (0.1 s feedback table); U7 pass (day one, empty, grown, locked, loading, error, offer, reveal); U8 pass (X; Sets reachable while unclaimed); U9 pass (14 words, no sentence); U10 pass (percent numbers 16 with a bar); U11 pass (odds and "Free" before the claim; the claim is once); U12 pass (the claim is free and cannot hurt; the unequip is reversible by one tap). S1 pass (tokens; two new). S2 pass (kit parts). S3 matched side by side with `src/client/Mog.luau` `buildMenu` (the panel and rows), the P6 Battle gear card (`docs/ui/aura-timing-clash-overlay.html` `menu`), `Menus`/Style menu (`docs/reviews/style-menu-tabs-ui.md`) and the overlay's match tray. S4 pass (no emoji, drawn icons). S5 pass. S6 pass (`Sfx` names used: BrickPop, Collect, Denied). S7 pass. S8 for the reviewer.
**Deviation:** the Style menu lesson prescribes a vertical rail for categories. Battle gear has two (Moves, Sets) and a rail would take 96 px of the 666 px width and push the odds below 144 px of height, so the two categories are a labelled two-button switch (no sideways scroll, remembers the last choice, 44 px, same kit buttons). If a third category appears, move to a rail.

## Quality score
1 Clarity 4 · 2 Feedback 4 · 3 Reward moments 4 (no next goal by ethics) · 4 Visual appeal and consistency 4 (not yet rendered; scored on construction) · 5 Motivation without manipulation 5 · 6 Mobile and access 4 · 7 Polish and cost 4 (about 30 instances in the gear window, 12 in a result strip) · **8 Immersion 4** · **9 Text load 4** (the 14 words are mostly lane labels and Free move) · **10 Fun 4**: why a 10-year-old taps it: a lit gem that changes a real dance, and a gift button that opens three cards. Nothing is under 4. The two points held back on 8 and 10: the gear window is still a panel, and the free default looks like a plain dashed tile, not a toy.

## New tokens/components (the main session adds them; never inline)
- `Config.Moves.RarityColors = { Common = Palette.Semantic.Common, Uncommon = Palette.Lime, Rare = Palette.Semantic.Rare, Epic = Palette.Semantic.Epic, Legendary = Palette.Semantic.Legendary, Mythic = Palette.Magenta }` and the page `docs/venue-palette.md` ("UI" section: add the two rows; both are small accents, never a surface; Lime is Snake's colour, Magenta is the primary neon). Fallback for Mythic if Magenta clashes with the "them" side colour on the result: Pink.
- `DrawnIcons`: `gem(rarity, beat)` (circle, hexagon, diamond, 5, 8, 12 point polygons with the beat glyph inside), `gemFree(beat)` (dashed), `gemUnknown` (the "?" face), `beat_enter` (arrow into a bar). `Icons.luau` entries `beat_enter`, `beat_round` (star), `beat_finisher` (trophy), `gift` (if missing).
- `src/shared/MovesLayout.luau` and `tests/specs/moveslayout.spec.luau` (numbers above); `Config.Moves.Layout` holds the sizes (tile 64, lane head 96, odds card 214x144, result card 178x100, plaque 52).
- `UI.moveTile(parent, move, state)`, `UI.moveGem(parent, rarity, beat, px)`, `UI.movePlaque` (BillboardGui), all built with `UI.make`.
- `Sfx`: no new ids (BrickPop, Collect, Denied); optional later: a reveal sting.
- Door badge: `Doors.get("mog").setBadge("!")` while `moveStarter.claimed == false` and `Config.Moves.Enabled`, cleared on `MoveClaim` success.
- Build note for `ClashShowcase.effectFor(kind, rarity, beat)`: the plaque frame colour and the Uncommon / Mythic effect tier use the same `RarityColors`.

## The four screens, in the mockup
**(a) Battle gear, Moves** frames `moves-L`, `moves-full-L`, `moves-free-L`, `moves-locked-L` and the P, T, TP versions. **(b) Starter reveal** frames `starter-L`, `starter-flip-L`, `starter-done-L` (Play reveal runs it; Reduced motion shows the final still). **(c) World plaque** frames `plaque-entrance-L/P/T`, `plaque-round-L` (the opponent wins the round with Double Take, Uncommon), `plaque-finisher-L` (a regular's linked catalog emote, Arcade Champion, Legendary). **(d) Match result** `result-win-L/P/T`, `result-keep-L` (an empty slot shows Free move). **(e) Door** `door-L` (unclaimed: "!" badge), `door-claimed-L`, `door-T0`. A `rarity-key` frame shows the six gems (not a screen).
**Door signalling (e), exact rules:** a static red "!" badge on the Battle door while the starter is unclaimed and the feature is on. No toast, no popup, no sound, no pulse. The sticker hops 3 times once, the first time the lobby returns after the player's first battle result (the Gift door's hop pattern, but once only, never on the 120 s cooldown). The claim removes the badge for good. A player who never battles still sees the badge but nothing else; opening Battle gear shows the offer first.

## Conflicts and notes for the spec (none blocking)
1. **Free tag** on Claim: "Free" is not a price, but spec section 6 says no price; Daniel may delete it (one element).
2. **DM3 and catalog links:** the collection is the registry moves the player owns plus linked catalog emotes she owns, so Epic and Legendary gems can appear in slice A (Victory Spin, Arcade Champion); the plaque and tile therefore need all six tiers from day one (Mythic only via the dev command).
3. **Collection reality:** day one a player owns 3 moves, so each lane has one choice besides Free move. The design is honest about it (no locked silhouettes); slice B grows the lanes (frame `moves-full`).
4. **Switch instead of a rail** (see Checks).
5. **If Daniel picks otherwise:** DM1 B or C (moves as catalog emotes, or two loadouts): P6's four flourish slots stay, a second lane group is needed and the 208 px pane scrolls on day one. DM2 B (celebration effect): the plaque gets no new element; the Perfect widening is a separate overlay detail. DM3 B (silhouettes): add dashed lock tiles after the owned ones in each lane and a "n of N" word; the pane scrolls earlier. DM4: names only; no layout change. DM5 B (random with duplicates): the offer becomes one list of nine odds rows (one column), the reveal cards are not per beat and can show a mastery pill on a duplicate; the result for the first claim may leave an empty beat (Free move).
6. **Tablet portrait** frames are drawn in the cropped 1032x843 capture; on the real 1032x1375 the panel keeps its size and centres lower.
7. **Slot lock:** the spec locks equips from accept to the end of the result; the client closes the menu on the battle `start` message (`Mog.openMenu` today), so the locked state is only reachable in the seconds between accept and start; it is designed anyway because the spec asks for it.

## Acceptance criteria
- [ ] [ui] AC17: the Moves loadout shows three beat lanes (Entrance, Round win, Finisher) with one lit tile each; a vertical collection per lane; one tap equips; no sideways scroll; checked on 750x381, 401x778, 1375x1032 and 1032x1375.
- [ ] [ui] Every tap target is at least 44 x 44 and 8 px from its neighbour; every text is at least 16 px; contrast at least 4.5:1 (`measure-ui.luau`, `overlap-audit.luau` per state and device).
- [ ] [ui] Tile 64 px high; three lanes fit 208 px on 750x381 with no scroll while each lane has at most three tiles; the panel is at most 690x284 there and centred within 1 px (`moveslayout.spec`).
- [ ] [ui] Rarity is readable from shape and word, not colour alone; six distinct gems; Uncommon uses Lime and Mythic Magenta from `VenuePalette`, no raw colour (`venuepalette.spec`).
- [ ] [ui] A duplicate shows a mastery number (star plus number, capped at 99) on the tile; nothing else reads it.
- [ ] [ui] An empty slot shows the lane's Free move tile lit and the lane head's dashed gem; the free default plays.
- [ ] [ui] While the player is in a match the tiles are dimmed, do not equip, a "Locked in battle" notice shows and `Denied` plays on tap.
- [ ] [ui] AC12: the starter offer lists all nine possible moves with their percent (from `starterOdds`, each beat sums to 100) before the Claim button can be pressed; Claim is 44 high, 16 below the cards.
- [ ] [ui] AC18: the reveal is one moment that fills three slots in 1.8 s; face-down cards show no rarity; no re-roll, no second claim; reduced motion gives the final still frame at once; the reveal cards have the odds cards' boxes.
- [ ] [ui] AC19: each move's name and rarity show on a world plaque at the entrance, round-win and finisher beats (no panel), hold for the beat, 52 px high, rarity-coloured frame; the match result shows both players' three moves (gem and name, Free move when empty), no box on an avatar box, no rarity comparison.
- [ ] [ui] The Battle door shows a static "!" badge while unclaimed (no sound, no pulse, no toast, one hop after the first battle) and none after the claim; the door keeps its size, word and baseline.
- [ ] [ui] Every surface answers within 0.1 s (equip optimistic, claim loading state); X on Battle gear at 44 px top-right; text budget per the table (gear at most 20 words, plaque 1 word plus the name).
- [ ] [ui] AC20: the mockup passes `run.mjs` with no FAIL and the judge-v2 [J] lines; the built screen matches the mockup render per device (ui-reviewer).

## Mockup
`docs/ui/aura-moves-loadout.html` (frames named `<state>-<device>`; run `node scripts/mockjudge/run.mjs docs/ui/aura-moves-loadout.html`; the main session renders `docs/ui/aura-moves-loadout-mockup-<device>.png` for the reviewer's compare).
