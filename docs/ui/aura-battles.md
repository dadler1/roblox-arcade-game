## UI brief: Aura battles (aura tag above the name tag, chip, passive pulse, toasts, titles, aura board, settings, signs)
Card: aura-battles · Trends brief: current (last run 2026-11-01, review by 2026-12-31) · Revision 3, 2026-11-03 (Daniel's answers D12 A, D13 saved board, layout settled, passive aura; board is now a Hall of Fame; every pet, hat and back adds aura)

Status notes. (1) **Layout settled by Daniel: "Aura tag should be above the player's name tag."** The default Roblox name tag is NOT replaced and keeps its look; the aura tag is a separate billboard directly above it. Every "replace the default name / combined tag" idea is gone. (2) Ladder A is approved (below). (3) Gold is tickets only; no aura surface uses Gold or Sun. (4) Rename: mog becomes aura; the move "Aura Farm" is shown as "Flex"; the arcade is "The Aura Arcade"; the HUD door "Mog" becomes "Aura" (same slot, one word). (5) Aura shown = battle ledger + passive ledger (every equipped pet, plus a worn Hat and a worn Back; at most 1 pet, 1 hat, 1 back; Animation and Emote add none). (6) Rev 3: the weekly-earned board saturated in the economy report (98% of regular weeks were the same value), so it is replaced by a Hall of Fame ranked by the battle ledger's high-water mark (`auraBestBattle`).

**Player goal & moment** — A 5-15 year old walks the arcade, sees a glowing number above every name, wants a bigger one, and in the next 10 seconds wants to know "what is mine, who is big, how do I rise". Aura now also creeps up quietly while they play with a pet on; they should feel "it grows by itself, battles move it faster" without reading anything. After a battle they want to see the win land, or, if they lost, to be told they are fine.

**Trend & benchmark** — Trend followed: "every cue (mog, callout, result) reads through icon, colour, motion and sound, readable in 3 seconds on a phone-recorded screen" (docs/trends/ui-designer.md). It changed the design in one place: the winner toast, the callout and the title toast are each one big shape that fits a screen recording; the loser line is private. No web search was run for this revision; the patterns are from general knowledge and rated L (hypotheses).
| Pattern (mechanic) | Source | Does well | Ours |
|---|---|---|---|
| Rank colour + glyph above a name in role-play and simulator games | L | You read "who is strong" before talking | A separate plate above Roblox's own name, five tiers by colour AND flame size, title only close up, a hard cap of 8 plates, and a greedy declutter so a plate never covers another player's name |
| Idle/passive progress shown as a rare small "+N" pop, never a counter spinning all the time (idle and collection games) | L | Progress feels alive without noise | At most one pulse a minute, only when whole aura was added, silent, then a calm "resting" chip when nothing is earning; no loss text |
| Top-N hall of fame in a venue (arcade high-score cabinets), personal best ranks | L | Social proof; a best-ever score never drops, so nobody is shown losing | A world SurfaceGui, opt-in names only, ranks each player's best battle aura (never passive, never pet or item aura), "BE THE FIRST!" when empty, no down arrows, no timer, slow honest refresh |

**Layout** (phone landscape 750x381 is the binding layout; 323 px safe height). Reference patterns from `docs/ui/references/README.md`: 1 (colour has meaning: tier colour, coral stays the only primary), 2 (chunky outlines, outlined type), 3 (settings panel with a tilted title tab), 5 (tilted ribbons for toasts), 7 (counter as a pill with an icon bigger than its text), 8 (even small gaps).
- Hero art: the aura plate above every head (a neon plate with a flame glyph that grows by tier, in the world) and, on the HUD, the chip (flame, number, 4 px bar to the next rung).
- **World stack (settled):** from the bottom up: the player's default Roblox name tag (untouched) · 4 px gap · aura plate. One billboard holds the plate and a transparent spacer the height of the default tag, so the 4 px gap is built in pixels and holds at every distance (both are pixel sized; they scale the same way). See "World stack" below.
- Phone landscape: ticket readout top-left (x 12 to 232, y 8 to 52). Aura chip under it at (12, 72), 44 high, 96 to 176 wide. Doors keep their top-right row (DoorLayout, LeftBound 240). Chip drop slot (title popover and the +N pulse share it) under the chip, 8 gap. Toast top centre at y 76 to 128, at most 340 wide. Callout bottom centre, y 259 to 299. Thumb corners stay free.
- Phone portrait 401x778: chip at (12, 72); doors keep their portrait layout right of x 240; toast at DoorLayout.bottom + 12.
- Tablet 1375x1032 and desktop: chip 64 high with a 16 px title caption; plates scale 1.25 (UIScale); toast and callout unchanged.
- Kit parts: `UI.pill` (chip base), `UI.panel` (Aura settings, with its icon Close), `UI.corner` 999/12/16, `UI.stroke`, `UI.icon`; no new buttons (the chip is tappable, 44 high). Icons are drawn in code (`DrawnIcons`).
- Own tag: same plate with a 2 px white outline 2 px off the plate, visible to yourself in third person.

### World stack: the aura plate above the default name tag
**Facts checked in `src/`** (not assumptions): regular NPCs set `Humanoid.DisplayDistanceType = None` and draw their own `NameTag` BillboardGui on the Head (`RegularService.luau` 153-175, 229): size 6 x 1.9 studs (`Config.Regulars.NameTagStuds`), `StudsOffset (0, 2.6, 0)`, `MaxDistance 35`, `AlwaysOnTop false`, no `ExtentsOffset`. So its top edge is 2.6 + 0.95 = **3.55 studs above the Head centre**, a fixed world point. The mog cannon clone and the SnackDrop avatar also set `DisplayDistanceType = None`, so the real player's default tag is hidden while they are away and returns after (`MogService.luau` 345, 356, 373, 386): the aura plate must follow the same switch (hidden with the cutscene, back after 0.2 s). Real players use the engine's default overhead tag, which is not an Instance we can read, so its numbers below are **assumptions that need one Studio measurement** (M1 to M5).

**Players (the default name tag stays):**
| Item | Value | Source |
|---|---|---|
| Adornee | the player's Head | design |
| Anchor | `StudsOffsetWorldSpace (0, Ybase, 0)`, `SizeOffset (0, 0.5)` so the BOTTOM of the billboard sits on the default tag's own anchor point | design; Ybase = M1 (assume 2.0 studs above head top, ~ "about 2 studs") |
| Billboard size | width 168 (96 compact), height B = P + G + S, pixels | design |
| P (plate height) | with title 62 = 4 pad + 20 title + 2 gap + 32 number row + 4 pad; without title 40 = 4 + 32 + 4 | design; text sizes 16 and 28 |
| G (gap) | 4 px | design (spacing scale) |
| S (spacer, the default tag's visible height above its anchor) | **assume 40 px** (a 50 px box with 24 px text) | M2 |
| Layout | UIListLayout vertical, bottom aligned: plate on top, 4 px gap, a transparent spacer frame (S tall, no children, `Active=false`) | by construction |
| Tall hats and back items | Ybase is recomputed on character appearance change (not per frame): head top, or the top of the highest accessory Handle if the default tag lifts with accessories (M3), plus Ybase | M3 |
| Scaled avatars | Ybase scales with `BodyHeightScale` if the engine's tag does (M4) | M4 |
| Clamp | `MaxDistance 80`; plate hidden past 80; title row only within 20 studs (and never on the own plate when the viewport is under 420 px tall) | design |

**Regular NPCs and stand-ins that carry a `NameTag` billboard (studs sized):** the aura plate is a PIXEL-sized billboard (not studs sized like the old note: a 1.5 stud plate would be 11 px at 35 studs, under the 16 px floor) on the same Head with `StudsOffsetWorldSpace (0, 3.55, 0)`, `SizeOffset (0, 0.5)`, height P + 4 (4 px transparent foot). The NameTag's top edge is the world point 3.55, so the foot keeps the plate 4 px clear of it at every distance by construction (no measuring needed). `MaxDistance 35` (same as the NameTag).

**Own tag in third person:** default camera 12.5 studs back, FOV 70, on a 381 px viewport is about 21.8 px per stud (M6). Assume head top about 150 px from the top (+/- 20), default lift 2 studs = 44 px. Base y = 150 - 44 = 106; spacer 40 and gap 4 put the plate bottom at y 62; a plain plate (40) spans y 22 to 62: **22 px from the top edge (needs 8) -> pass; at the -20 end it is 2 px -> fails**, so the rule is: if the plate top would be under 8 px from the viewport top, drop the title row first (own plate has no title on phone landscape anyway), then use the 36 px compact plate (number row 28, text 26). If it still does not fit, the camera is the limit and the HUD chip still shows the number. Measure in M6.

**Crowd: 8 tags within 80 studs, and the pooled tag with far tags**
- Pool of 8 billboards, re-used; chosen 4 times a second (hysteresis 0.5 s before a hidden plate comes back, 0.15 s fade) from players and NPCs within 80 studs (NPC tags within 35), nearest first. Nobody beyond the 8th nearest gets a plate; they keep their default name tag.
- **Declutter (greedy, 4 Hz, no per-frame work):** build the screen rect of every visible default name tag (centre = its projected anchor, height S, width = min(200, 10 px per character + 16), M5) and mark them all occupied first. Then, nearest first, try each candidate shape for a player: full (168 wide, title, within 20 studs) -> plain (120) -> compact (96 x 40, flame and number only, beyond 40 studs or when a bigger shape does not fit). A shape is accepted only if its rect (a) lies at least 8 px inside the viewport top, (b) does not intersect the name-tag rect of any OTHER player, (c) does not intersect an already placed plate. Own plate is placed first and exempt from (b). A player whose shapes all fail gets no plate (their default name tag is untouched, and a hidden plate fades in 0.15 s when it fits again). So a tag above one name tag can never cover another player's name tag.
- Worst case on the 750 px landscape width: 8 players side by side at one depth, plates 168 wide with 8 px gaps: 4 x 168 + 3 x 8 = 696 <= 734 (750 - 2 x 8): 4 full plates fit; as compact plates (96): 7 x 96 + 6 x 8 = 720 <= 734: 7 fit. The greedy order tries full, then plain, then compact before hiding anyone, so 7 or 8 show.
- Cost: 9 instances per plate (billboard, root list, spacer, plate, stroke, title, flame, number, shield) x 8 = 72, plus 8 UIListLayouts = 80 <= 90. 8 plates x (<= 23 other name rects + <= 7 plates) = 240 rectangle tests four times a second. Nothing animates at rest; off at quality level 3 or lower except the own plate.

## Layout map
Regions (parent · anchor / position · size · min gap · built with). `px` = pixels.
| Region | Parent | Anchor / position | Size | Min gap | Built with |
|---|---|---|---|---|---|
| HUD ticket readout (existing) | HUD | TL (12, 8) | 220 x 44 | n/a | existing |
| Aura chip | HUD | TL (12, 72) | phone: AutomaticSize X, min 96, max 176, height 44; tablet/desktop height 64 | 20 under readout; 52 left of doors (x 240) | UIListLayout V, UIPadding 3/12, UISizeConstraint |
| Chip row (flame, number, badges) | chip | list item, height 30 (tablet 31) | flame 26, number up to 4 chars at 26, badges 18 each | 8 between flame and number, 4 between badges | UIListLayout H, centre vertical |
| Chip title caption (tablet only) | chip | list item | 18 high, 16 px text | 2 | UIListLayout V |
| Chip bar | chip | list item, last | 4 high, inset 14 left and right | 4 above | UIListLayout V + UIPadding (no overlay: it is a row, not a layer) |
| Chip badges (shield, eye-off) | chip row | list items at the right end | 18 x 18 each | 8 from number, 4 apart | UIListLayout H |
| Chip drop slot (title popover, +N pulse) | HUD | under chip, left aligned with chip | AutomaticSize X max 140, 28 high | 8 under chip; 53 to the toast | UIListLayout H, UIPadding 4/12; one occupant at a time |
| Toast | HUD | top centre, y = DoorLayout row bottom + 12 | AutomaticSize X max 340, 52 high | 12 to doors; 45 to chip (typical chip right edge 160); 53 to the slot | UIListLayout H, UIPadding 8/16, UITextSizeConstraint 16 to 26 |
| Callout | HUD | bottom centre, 24 up | AutomaticSize X max 440 (320 on 750 wide), 40 high | 24 to bottom; thumb corners >= 200 away | UIListLayout H |
| Aura plate (players) | world | see "World stack" | 168 x (P + 4 + 40) px | 4 to the name tag by construction | BillboardGui + UIListLayout V |
| Aura plate (NPC, stand-in) | world | head + 3.55 studs | 168 x (P + 4) px | 4 to the NameTag by construction | BillboardGui + UIListLayout V |
| Aura panel | HUD modal | centred | width min(0.92 x screen, 420); height = content 228 | 12 margin | `UI.panel`, UIListLayout V, UIPadding 12 |
| Panel row (3) | panel | list item | height 56, width fill | 12 between rows | UIListLayout V |
| Row cells | row | list items | icon box 44, label flex, toggle 64 x 36 | 12 between | UIListLayout H, UIPadding 0/12 |
| Customize item card + aura badge (Pet, Hat, Back cards only) | Customize grid cell | top-right corner of the card art | badge 22 x 22 | 4 from card edge | UIGridLayout cell; badge is one declared layer |
| Customize detail line "Adds aura" (Pet, Hat, Back) | item detail strip | list item under the name | 20 high, 16 px Mist | 4 under the name | UIListLayout V |
| Aura board plate | world wall | centred above the arena mouth, 9 studs up | 25 x 13 studs (1000 x 520 canvas, 40 px per stud) | n/a | SurfaceGui PixelsPerStud 40 |
| Board header / rows | board | header 72 (crown, AURA BOARD, HALL OF FAME sub-label at the right), rows 5 x 72 | gaps 12 and 8 | 8 | UIListLayout V; row = UIListLayout H: bar 10, rank 64, name flex, title 250, value 210, gaps 12 |
Centres: chip flame and number share centre y = 3 + 15 = 18 (phone) / 4 + 15.5 (tablet); plate flame and number share the number row centre (y = 4 + 20 + 2 + 16 = 42 with a title, 4 + 16 = 20 without); settings icon box centre = row centre y 28; the icon (24) is centred in its 44 box; the toggle is centred vertically in the 56 row; rank cell content is centred in its 64 x 56 box; the board header crown, title and sub-label share centre y 36 in the 72 header. Icons are drawn on the 20-unit grid.

**Intended overlaps** (layer · covers · why · `IntendedOverlap` reason):
| Layer | Covers | Why | Reason string |
|---|---|---|---|
| Transparent spacer in the plate billboard | the default name tag (world, not a GUI) | keeps a 4 px gap in pixels at every distance | `plate spacer over default name tag` |
| World plates under the HUD | the 3D world and HUD rects at the screen edge | plates are world objects; the HUD draws over them | `world plate under HUD` |
| Toast and callout | the world, own plate for 3 s | transient layers; the chip shows the number meanwhile | `toast over world plates` |
| Customize aura badge | card art corner | badge on its card | `aura badge on card corner` |
| Panel Close icon and tilted title tab | the panel frame corners | kit pattern | `panel tab and close on frame` |
| "You" outline on plate / board row | the plate edge / row edge | marks you | `you outline on plate`, `you outline on row` |
| Board climb chevron | its row | rank rose at the last refresh | `rank climb chevron on row` |
Everything else: none. The old chip bar and chip badges are now list rows (no overlay), and the plate's shield is a list item in the number row.

**Spacing table** (px; scale 4, 8, 12, 16, 24): panel margin 12, tab clearance 12, card gap 12, row inner padding 12, icon to label 12; chip padding 3 top and bottom, 12 sides, icon to number 8, badge gap 4, row to bar 4, bar inset 14; chip to readout 20 (gap kept: the slot needs the 8 under the chip, not above); slot to chip 8; toast padding 8/16, icon gap 12, toast to doors 12; plate padding 4/10, title to number 2, plate to name 4; board margin 16, header to rows 12, row gap 8, cell gap 12 (canvas px). Cut: no caption on the phone chip, no "TOP 5" text on the board, and (rev 3) no "THIS WEEK" and no day pips; HALL OF FAME in the header says what the board is; added: the 4 px plate foot.

**No-overlap check** (state x device -> pass; the arithmetic). Phone landscape 750x381, phone portrait 401x778, tablet 1375x1032.
| State | Phone landscape | Phone portrait | Tablet |
|---|---|---|---|
| Idle chip | chip 12..188 x 72..116 worst; readout bottom 52 (gap 20); doors x >= 240 (gap 52) -> pass | same x; doors column x >= 333 -> pass | chip 12..210 x 72..136 (worst 12 + 198); doors >= 240 -> pass |
| Chip content widths | 12 + 26 + 8 + 56 ("999K") + 8 + 18 + 4 + 18 + 12 = 162 <= 176; with one badge 144 -> pass | same | same, caption "Aura Blazer" ~ 120 <= row width -> pass |
| +N pulse / title popover | slot 12..152 x 124..152; toast x >= 205 (gap 53); callout y >= 259 (gap 107) -> pass | slot 12..152 x 124..152; toast at y >= DoorLayout.bottom + 12 (~472) -> pass | slot 12..152 x 144..172 -> pass |
| Win / keep / limit toast (max width 340; worst text "Daily aura max reached" = 220 + icon 28 + gap 12 + padding 32 = 292 <= 340) | toast centred at x 375: max box x 205..545, y 76..128. Left neighbour: the chip, typical right edge 160, so the gap is 205 - 160 = 45 >= 8 (widest chip 188: 17 >= 8). Right neighbour: none at that y (the doors row ends at y 70, 6 above the toast top; gap 12 to the doors' row bottom by construction). Worst text box 292 wide is x 229..521, inside the max box -> pass | toast max 340 centred in 401: x 30.5..370.5, inside the screen with 30.5 margins; y from DoorLayout.bottom + 12 -> pass | pass |
| Callout, name 20 chars | 320 max wide at 750: x 215..535, y 259..299; thumb corners <= 200 and >= 550 (gap 15) -> pass | 360 wide -> pass | pass |
| Big numbers 12.3M | chip number 4 chars (floor format: "12M") 40 -> pass | pass | pass |
| Hidden + Battles off (two badges) | chip 162 <= 176 (above) -> pass | pass | pass |
| Resting chip | same geometry, only opacity changes -> pass | pass | pass |
| Settings panel (3 rows) | 12 + 12 + 3 x 56 + 2 x 12 + 12 = 228 <= 284 (88% of 323), width 420 of 750; label flex = 396 - 44 - 12 - 12 - 64 = 264 ("Battles off" 20 px ~ 105) -> pass | width 369; label flex 369 - 24 - 44 - 12 - 12 - 64 = 213 -> pass | 420 wide cap, 228 high -> pass |
| Customize card with badge (Pet, Hat, Back) | badge 22 at 4 px inset on a card at least 88 wide -> pass | pass | pass |
| Customize card without badge (Animation, Emote) | no layer, nothing to overlap -> pass | pass | pass |
| Own plate, third person | plain plate y 22..62 (22 >= 8) on assumptions A1-A4; title dropped -> pass pending M6 | base y higher: 778 px tall gives 44 px per stud, head top ~ 320, plate top ~ 135 -> pass | 59 px per stud, plate top ~ 184 -> pass |
| Plate vs default name tag | plate bottom = name top - 4 px at 8, 20, 40, 80 studs (pixels, construction) -> pass pending M1/M2 | same | same |
| NPC plate vs NameTag | foot 4 px at the NameTag top (3.55 studs) at every distance -> pass | same | same |
| 8 plates in a crowd | declutter: 0 intersections with other name tags and plates by rule; 7 to 8 shown at 750 wide (arithmetic above) -> pass | 401 wide: floor((401 - 16) / (96 + 8)) = 3 compact per row; fewer shown, none overlapping -> pass | 11+ per row -> pass |
| Cutscene | plates off, chip 50%, toasts queued -> pass | pass | pass |
| Board: names 20 chars, value "999K" | name cell = 1000 - 32 - 10 - 64 - 250 - 210 - 5 x 12 = 374 px; TextTruncate at 48 px; value cell 210: flame 36 + gap 6 + "999K" at 52 px (about 130) = 172 <= 210 -> pass | n/a | n/a |

## States
- Chip: **live** (flame at full colour, number, bar); **resting** (nothing is earning: flame and bar at 60%, number unchanged, no text, no colour change to red); **empty** (0 aura: Mist, bar 0, no title); **loading** (the saved number only after the profile loads; before that a dim "--"); **error** (no attribute: plates absent, chip dim, no copy); **locked** (Battles off: shield badge on chip and plate, plate still shown); **hidden** (Hide aura: no plate for others, no attribute; chip shows the eye-off badge and a 50% dim; passive pulses still allowed for the owner since the chip is private); **cutscene** (plates off, chip 50%, pulses held); **disabled** (settings toggles lock-grey while a battle runs).
- Plate: **default** (title when near, flame, number); **compact** (far: flame and number); **frozen** (stand-in during a private battle shows the score from before it).
- Success: win toast, title toast; **passive**: +N pulse. Draw and keep are calm.
- Aura panel: three toggles; each flip answers at once; the server confirm shows a spinner on the knob (loading).
- Board (Hall of Fame): **full** (5 rows), **one or two rows**, **empty** ("BE THE FIRST!"), **long names / 999K values**, **stale** (just the last data; no "updated" text).

## Passive aura: the quiet channel
- The shown number (plate and chip) is battle + passive. The server writes the `Aura` attribute; one extra Boolean `AuraRest` says nothing is earning right now (no pet, hat or back worn, or the passive daily max is reached). Rates are never sent to the client and never shown.
- **Tick (every 30 s while a pet, hat or back is worn):** no sound, no toast. The number changes only when the whole shown integer changes: the plate number and the chip number cross-fade in 0.3 s (opacity only, no scale, no count-up bounce). A plate re-renders at most once every 5 s per player (coalesced).
- **+N pulse on the chip drop slot:** at most one per 60 s (a 30 s tick therefore pulses every other tick at most), only when at least 1 whole aura was added since the last pulse, showing the sum ("+3"). Look: a 28 px pill in the slot with a mini flame and the number in 16 px, tier colour on Ink, fades in 0.15 s, holds 0.7 s, fades out 0.25 s, rises 8 px while it does. No Sfx. Skipped (kept pending) while the title popover, a toast or the cutscene is up. Reduced motion: appears and disappears with no rise.
- **Resting:** when `AuraRest` becomes true the chip dims its flame and bar to 60% over 0.4 s; no message, no red, no minus, no timer. It wakes the same way. Nothing loops.
- **Daily passive max:** the passive daily max is a separate cap, lower than the battle ledger's, and only passive aura counts toward it. One toast, once per cap (rolling day), copy stays "Daily aura max reached" with the Mist gauge icon, silent; then the chip rests. No streak, no "come back tomorrow", nothing when it wakes.
- **Items worn (Daniel's answer):** every pet adds aura (rarer pets more), and every worn Hat and Back adds a little; at most 1 pet, 1 hat and 1 back count; Animation and Emote add none. In Customize only, a small drawn flame-plus badge (22 px) sits on the corner of every Pet, Hat and Back card; it is lit when that card's slot item is worn or previewed and 60% dim when not. Animation and Emote cards carry no badge. The detail line "Adds aura" appears under the name of Pet, Hat and Back cards. No rate, no rarity ladder, no number. The badge is never mounted on a wheel, prize reveal, shop or offer surface (a spec checks the mount list); aura is never a reason to buy.

## Settings: Battles off and Hide aura stay separate (Daniel, 2026-11-03)
| Row | Icon | Meaning | Effect on the screen |
|---|---|---|---|
| Battles off | shield | nobody can challenge you, so your aura cannot be taken; your plate stays shown and keeps growing | shield badge on your chip and on your plate (others see "no challenge" at a glance); toast "Your aura is safe" on flip on |
| Hide aura | eye-off | no plate at all for other players (no attribute) | eye-off badge on the chip, chip 50% dim; toast "Your aura is hidden" on flip on |
| On board | crown | opt in to the Hall of Fame (default off, display name only) | toast "In the hall of fame" on flip on |
Both Battles off and Hide aura can be on at once (two badges). No row explains itself in text; the icon, the badge and the one-time toast do it.

## Feedback map
| Trigger | Visual | Sfx | Motion and timing | Reduced motion |
|---|---|---|---|---|
| Passive tick (aura +1 or more) | plate and chip numbers cross-fade | none | 0.3 s fade, plate at most every 5 s | set value |
| +N pulse | pill in the chip slot with "+N" | none | in 0.15 s, hold 0.7 s, out 0.25 s, rise 8 px; at most 1 a minute | static 1.1 s |
| Resting / waking | flame and bar dim to 60% / back | none | 0.4 s | instant |
| Win: you took N | toast pops, 14 shards, chip counts up, own plate ring (may sit under the toast) | Collect | pop 0.28 s, shards 0.6 s, toast 3 s, count 0.4 s | toast fades only |
| Loser: you kept N | toast with a shield, number updates quietly | PaddleHit (soft) | fade in 0.15 s | same |
| Floor shield | shield brighter, one ring | PaddleHit | 0.4 s | static lit shield |
| Draw | two rings meet | Point | 0.3 s | static |
| Battle daily max | gauge icon, Mist | PaddleHit | 0.15 s | static |
| Passive daily max | same toast | none (a passive event) | 0.15 s fade | static |
| Title unlocked | tilted ribbon in the tier colour, medal, shards, chip shows the title 3 s | LevelUp | pop 0.28 s, hold 3 s | fade |
| Chip tap | pop 0.94, title popover 3 s | BrickPop | 0.08 + 0.12 s | popover appears |
| Toggle flip | knob slides, row flash, toast (on only) | BrickPop | 0.12 s | instant |
| Plate appears / hides (declutter) | fade | none | 0.15 s | instant |
| Customize badge tap (opens detail) | detail line shows "Adds aura" | BrickPop | 0.12 s | instant |
| Hall of Fame data refresh (every 2 minutes) | rows cross-fade; a climber gets a lime up-chevron for 10 s | none | 0.3 s | static |
No new Sfx names. Never `Denied` or `Stun` here: nobody hears anything sad, and ticks are silent.

**Reward moment** (winner) — anticipation: the existing battle result beat (cutscene ends, plates return in 0.2 s). Payoff at t=0: toast "You took 42 aura" + shards + chip count-up over 0.4 s + Collect. Next goal at t=0.8 s: the chip bar slides to its new fill (the bar follows the best aura ever, so it never shrinks). Proportion: a take is 10% capped at 50, one pop size, never inflated. Loser: no payoff animation, one calm line with a shield. Passive: no payoff at all, only the quiet pulse.

## Copy (exact; sentence case; "aura" in new copy; each string under 6 words)
| Where | String | Words |
|---|---|---|
| Winner toast | You took 42 aura | 4 |
| Loser private | You kept 360 aura | 4 |
| Floor shield | You kept 100 aura | 4 |
| Draw | It's a draw | 3 |
| Daily max (battle or passive) | Daily aura max reached | 4 |
| Forfeit (forfeiter) | You kept 360 aura | 4 |
| Callout (winner only) | %s wins the aura battle | 4 + name |
| Title toast | You are Aura Farmer! | 4 |
| Aura panel | Aura / Battles off / Hide aura / On board | 7 |
| Flip toasts | Your aura is safe / Your aura is hidden / In the hall of fame | 4, 4, 5 |
| Customize detail line | Adds aura | 2 |
| +N pulse | +3 | 0 |
| Board | AURA BOARD, HALL OF FAME, BE THE FIRST! | 8 |
| Signs | AURA ARCADE, AURA ARENA, NEXT BATTLE | 6 |
The amount of a take is private to each side; the public never sees a loser name in a negative line.

**Titles (ladder A, approved; key = best aura ever / high-water, never lost):**
| Rung | Aura at or above | Title | Colour token |
|---|---|---|---|
| 1 | 500 | Aura Farmer | Lime |
| 2 | 1,000 | Aura Spark | Lime |
| 3 | 2,000 | Aura Glow | Purple |
| 4 | 3,500 | Aura Wave | Purple |
| 5 | 6,000 | Aura Blazer | Purple |
| 6 | 10,000 | Aura Star | Magenta |
| 7 | 17,000 | Aura Boss | Magenta |
| 8 | 28,000 | Aura Legend | Magenta |
| 9 | 45,000 | Aura Royal | Magenta |
| 10 | 75,000 | Aura God | Magenta (white-hot core, slow shine at 5 Hz or less) |
Tier colours (tokens): Mist 0, Cyan 100, Lime 500, Purple 2,000, Magenta 10,000; each tier also has a flame size 1 to 5 (second cue). If a reviewer flags "Aura God", "Aura Legend" becomes the top (and rung 8 is renamed). Number format 999 / 1.2K / 12K / 1.2M, rounded down so a number never overstates ("75K" at the top rung). Contrast on the plate (Wall at 90%): Purple 4.86:1, Magenta 5.7:1, others higher.

## Aura board: Hall of Fame (server-wide saved, opt-in)
- Content: the **top 10 are stored, the top 5 shown**, ranked by the battle ledger's high-water mark (`auraBestBattle`: never passive, never pet or item aura), opted-in players only (default off), Roblox display names only, hidden players never. The value column is that best battle aura in the 999 / 1.2K number format with the flame icon (no "+", no weekly earnings); the title column shows the best-aura title and colour. Not on the board: anyone who did not opt in, nobody's rank below the fifth, no "down" arrow, no loss line (a best-ever mark never falls).
- Header: crown, AURA BOARD, and the sub-label HALL OF FAME on the right. No "THIS WEEK", no day pips, no reset or countdown text. Empty list: ghost flame and "BE THE FIRST!". Keeps the climb chevron (lime, 10 s) when a row rises at a refresh.
- **Refresh is slow and honest:** the server saves the Hall of Fame server-wide and refreshes its data every 2 minutes; the client gets it as one attribute; the SurfaceGui redraws only when that data changes, at most 2 Hz, only within 80 studs; the only animation is the empty ghost flame (2 Hz) and the 10 s up-chevron after a refresh in which a row climbed. Nothing says "live".
- Readable at 30 studs: rank, name and value at 48 px or more on the 1000 x 520 canvas.

## Accessibility & no-chat check
Targets: chip 44 high; panel rows 56; toggles 64 x 36 inside the 56 row with the whole row as the hit box; Customize cards keep their own size; badge is not a target. Text: tag title 16, name tag is the engine's, number 28, chip number 26, toast 20 to 26; nothing under 16. Colour is never the only signal: flame size, title text, shield and eye-off icons, resting is a 60% dimming plus the quiet pulse stopping. Reduced motion: every feedback row has a fallback. No chat needed: every cue is icon, number, colour, sound. Pass.

## Ethics check (player-motivation; policy: roblox-policy-compliance)
| Line | Result |
|---|---|
| No purchase prompt on any aura surface; aura never advertised as a reason to buy; no "adds aura" on wheel, reveal, shop or offers | pass (badge only in Customize, spec-checked) |
| No countdown on paid items; the Hall of Fame has no timer, reset or calendar | pass |
| No loss framing: no minus, no red, no shake; the loser line is "You kept"; resting is a dim, not a warning; the daily max is neutral; nothing says "you lost aura" or "come back"; a best-ever mark never drops | pass |
| Passive aura creates no streak and no daily obligation (pauses, never resets); no sound or flashing on ticks (nothing near 3 Hz) | pass |
| No random reward or odds; aura never changes a battle | pass |
| Rankings: top 5 shown (10 stored), opt-in default off, display names, battle ledger high-water only, no bottom list, no passive, pet, hat or back aura (items bought with Robux, or won on a paid-random wheel, cannot rank anyone) | pass |
| Social pressure (visible number invites teasing of small numbers) | mitigated: Hide aura, Battles off, opt-in board, no "lowest" anywhere; the greedy declutter also hides plates in crowds |
| Policy watch | open to the P6 review: the "Adds aura" hint on pets, hats and backs that came from a paid-random wheel (kept off every buying surface), and the saved Hall of Fame naming children (opt-in, display names only) |

## Text budget
| Surface (state) | Words | Limit | Replaced by a picture |
|---|---|---|---|
| HUD at rest, phone | 0 (+5 on doors, one is "Aura") | 0 (doors max 6) | flame + number + bar |
| HUD at rest, tablet | 2 (title caption) | 4 | same |
| Chip pulse | 0 | n/a | "+3" and a mini flame |
| Toast | 4 (flip toast up to 5) | 6 | icon + number |
| Callout | 4 + name | 8 | ribbon art |
| Aura panel | 7 | 20 (title 3 or fewer) | drawn icon per row, badges |
| Customize card | 0 (badge), 2 in the detail line | 20 | flame-plus badge |
| Plate | 2 (title) + name from the engine | n/a (world) | flame size and colour |
| Board | 5 (AURA BOARD, HALL OF FAME) plus titles; empty 3 | a sign, not a menu | crown, medal, flame value, tier bar |
Over budget: none.

## Immersion
Hero visuals: the plate's flame (grows with tier), the chip's flame and bar, the Hall of Fame's tube-lettered plate with its crown and rank-one chevron. Diegetic: plates, the callout ribbon, the board on the wall, the signs, the arena big screen. What moves: shards on a win or title only; a quiet number cross-fade; one small +N pill a minute at most; nothing loops on the HUD. Cover-the-words test: a flame with a number above each name, a resting flame that wakes, a crown over a ranked list of flames on the board -> passes. Arcade materials: neon tube lettering (Magenta, Cyan), a cabinet bezel (board border), ticket-stub toast ribbon at a 2 to 4 degree tilt, Ink panels with Violet trim.

## Usability and consistency self-check (U1-U12, S1-S8; reference screens `src/client/Door.luau` and Doors for the HUD sticker row, `UI.panel` Settings and Menus (`src/client/Menus.luau`), and `src/client/Mog.luau` plus `MogSigns.luau` for world billboards)
| Line | Answer |
|---|---|
| U1 | A flame and a number above a name is the "score" read in 1 s. |
| U2 | No new primary action; the chip taps (title) and the panel toggles (secondary look). |
| U3 | Toggles have a word and an icon. |
| U4 | Chip 44; rows 56; 8+ gaps; no new thumb-corner use. |
| U5 | Every layer sits in a free band (map above); plates never cover another name. |
| U6 | Chip tap 0.08 s (BrickPop); toggles flip instantly, spinner on the knob while the server confirms. |
| U7 | All states listed: empty, hidden, resting, loading, cutscene, stale board, long, big. |
| U8 | Panel has the standard icon Close; toasts self-dismiss. |
| U9 | Copy under 6 words, kind to the loser, "aura" in new copy. |
| U10 | Number 28 on the plate, 26 on the chip, 56 on the board; K/M format. |
| U11 | Nothing costs anything and nothing is bought. |
| U12 | Toggles are reversible; no destructive action. |
| S1 | Tokens: Mist, Cyan, Lime, Purple, Magenta, Wall, Trim, Violet, Ink, Text, Good (toggle on), Coral untouched. Sizes 16/20/26/28 (28 is a world plaque size). Radii 999, 12, 16. |
| S2 | `UI.panel`, `UI.pill`, `UI.corner`, `UI.stroke`, `UI.icon`; new DrawnIcons below. |
| S3 | Matches the Doors row (top right) and Results toast style; same panel as other menus. |
| S4 | No emoji; all icons drawn. |
| S5 | Neon plate, bezel, tube signs. |
| S6 | Existing Sfx names only; ticks silent. |
| S7 | Contrast numbers above; shape is the second cue. |
| S8 | Outlined type, tilted ribbons, colour with meaning; a studio art director would ship it once the real flame art exists. |

## Design-review-lens findings (frontend-design skill, token plan first)
Token plan: colour = Ink/Wall/Trim/Violet base, tier neons only on the plate and chip, Gold untouched; type = Fredoka for everything on screen, the arcade mono only for world signs; layout = one stack (plate over name) and one HUD chip; principle = spend boldness in one place, the flame plate, and keep the passive channel nearly invisible.
Q1 grounded: pass (neon plate, ticket-stub ribbon, tube signs). Q2 one hero: pass (the flame plate; the chip is quiet). Q3 type: pass (3 sizes per surface). Q4 structure carries meaning: pass after fixes (the chip badges and bar became list rows; the Hall of Fame header lost its day pips because the board no longer has a week). Q5 motion: pass (one pulse a minute, silent). Q6 copy: pass. Q7 process: this plan was checked against the generic defaults (gradient hero number, eyebrow labels): none used. Q8 palette: pass (tokens only, no cyan surface). Q9 floor: finding, Minor: the stack is 84 to 106 px tall on a 381 px screen; mitigated by dropping the own title and the declutter; needs M6. Q10 clichés: pass. Fixed in this revision: (a) plate no longer replaces the name; (b) NPC plate is pixel sized so it stays at least 16 px; (c) the transparent spacer is a declared overlap; (d) badges and bar are list rows, not overlays; (e) the mockup draws the stack, the declutter and the climb chevron; (f) rev 3: Hall of Fame replaces the weekly board.

## Quality score
1 Clarity 4 · 2 Feedback 4 · 3 Reward moments 4 · 4 Visual appeal 4 · 5 Motivation without manipulation 4 · 6 Mobile and access 4 (stack height and the phone-landscape own plate depend on M1-M6) · 7 Polish and cost 4 (pool of 8, 80 instances, 4 Hz declutter, silent ticks) · 8 Immersion 4 · 9 Text load 5 · 10 Fun and delight 4. None under 4. Honest limit: a stacked plate over a default name tag looks less unified than a combined plate would, and the real flame art (DrawnIcons aura1 to aura5) is needed for a 5.

## Measured and not measured in Studio (P3, 2026-11-03, phone landscape 750x381, `Config.Aura.Tag`)
| # | Question | Result |
|---|---|---|
| M6 | Own head-top y and px per stud at the default zoom | **Measured.** Head top 156 px from the top, 22.0 px per stud (assumed 150 and 21.8). The own plate sits 0.6 studs over the head (the engine draws NO name tag for yourself, see M1), so its top is about 156 - 13 - 40 = 103 px: 95 px of room above the 8 px margin. The title row is dropped on a short screen anyway. |
| M1 | Where the engine's own name tag anchors (studs over the head top) | **Not measurable in a playtest.** Studio draws no engine name tag for a cloned character, for a server-made rig or for your own, in the 750x381 simulator, so there is nothing to read or photograph. Kept the assumption (2.0 studs). The own plate does not depend on it. |
| M2 | The tag's visible height | **Not measured** (assumed 40 px = `Spacer`). |
| M3 | Does the tag lift with a tall hat | **Not measured.** Built to fail safe: the plate anchors over the highest accessory handle, so a tall hat can only make the gap looser than 4 px, never make the plate cover the tag. |
| M4 | Scaled avatars | Measured the geometry: a 1.5x body (BodyHeightScale, HeadScale) has a 1.70 stud head, so offsets scale with `Head.Size.Y / 1.1` (`HeadStuds`). Whether the engine tag scales the same way is part of M1. |
| M5 | Name width per character | **Not measured** (assumed 10 px, capped at 200). |
**What this means.** The gap between a plate and another player's engine tag (4 px by construction) could not be checked on screen; everything that depends on M1/M2/M3/M5 reads constants in `Config.Aura.Tag`. One two-client look (a Studio "Test" with 2 players, layer L5, not yet built) closes it: stand at 8, 20, 40 and 80 studs from the other client, read the plate-to-name gap, then change `YBase`, `Spacer`, `NameCharPx` if they differ. Until then the declutter is conservative on purpose (a plate that would touch a name is hidden).

**Other facts found in the P3 pass:** a `Folder` under `PlayerGui` is cleared when the character reloads, so the pool lives in a ScreenGui named `AuraTags` with `ResetOnSpawn = false`; the pool is 11 instances per plate (billboard, plate, corner, stroke, layout, title, row, row layout, flame holder, flame glyph, number), 88 for 8, plus 5 for a plate with a shield; the compact plate is 96 x 36 (it must clear the 8 px top margin when the plain one cannot); in a crowd the declutter makes a second pass that offers every other plate only its narrowest shape and keeps whichever pass shows more plates (7 side by side at 104 px spacing all show).

## What the server sends for the display (no new remote)
- Player attributes (server only, nil while Hide aura is on): `Aura` (battle + passive), `AuraRung` (the title rung reached, keyed to the best aura ever) and `AuraShield` (Battles off). A model's `AuraValue` and `AuraRung` attributes win for a stand-in or a regular.
- The owner's `Profile` push now carries `aura`, `auraBest`, `auraRest`, `auraHidden`, `auraBoardOptIn` (the public attribute is nil while hidden, so the chip cannot read it).
- `MogState` kinds: `aura` (a finished battle: `outcome`, `gained`, `took?`, `kept?`, `shown`, `best`, `maxed?`) and `auraTick` (a passive tick: whole aura `gained`, `shown`, `best`, `rest`, `maxed?`). The tick message plays no sound and shows no toast; the chip pulses at most once a minute.
- **Resting** now means only "the passive daily maximum is reached" (the errata dropped the idle rule: idle earns). The chip dims its flame and bar to 60% and does nothing else.

## As built (P3)
- `src/client/AuraTags.luau` (plates, declutter at 4 Hz), `src/client/AuraChip.luau` (chip, drop slot, pulse, aura toasts), `src/shared/AuraLayout.luau` (pure: shapes, declutter, which number, chip width, pulse rule; `tests/specs/auralayout.spec`, `auratags.spec`), drawn icons `shield`, `eyeOff`, `crown`, `gauge`; the flame is the kit's `Icons.flame` glyph through `UI.icon` (the first drawn teardrop read as a water drop at 26 px in the UI review, and a two-tongue and a three-tongue drawing read as a bowling pin and a crown), so the tier is carried by the plate stroke, the number colour and the flame size, not by tinting the flame.
- The Aura Battles menu has the switch rows Battles off and Hide aura (56 high, 44 icon well, 64 x 36 toggle, whole row is the hit box). **On board is built but hidden** (`Config.Aura.Board.RowLive = false`): a switch that saves an opt-in for a hall of fame that does not exist yet would be a dead control, and Daniel re-confirms the opt-in at P7.
- The stake line sits above the Challenge buttons in the menu and on the incoming and the outgoing card (`AuraRules.stakeLine`, shown only while `Config.Aura.TakeLive` and `TakePercent > 0`); `TakeLive = true` ships in the same commit.
- Toasts are their own ribbon (drawn icon + 4 words, max 340 wide, 52 high, the shards burst from the icon): "You took N aura", "You won N aura", "You kept N aura", "It's a draw", "Good battle!", "Daily aura max reached", "You are <title>!". A battle's toasts wait for its cutscene to end.
- **Changed after Daniel's playtest (2026-11-03):** (1) the plate says the word **AURA** (FredokaOne, tier colour, 5 degree lean, dark 2 px outline; `Config.Aura.Tag.Word`) instead of the flame emoji; the flame no longer appears on the plate (the plate is 10 instances: the word replaced the flame holder). (2) **Everyone wears a title on the plate**: below the first rung (500) it is the starter "Aura Rookie" in Mist grey, published as the Player attribute `AuraRung` 0 (`AuraTitles.Starter`, `AuraTitles.forPlate`); it is not a rung, so there is no title toast, no bar and `AuraTitles.forBest` still answers nil below 500. The title row still shows only within 20 studs, and never on your own plate when the viewport is under 420 px tall. (3) The top-left **chip was removed** (the plate over the head shows the number): `AuraChip` keeps the +N pulse, the title popover and the toasts, anchored under the ticket readout (HUD balance, commit bac75d5); the chip rows in the layout tables above are history.
- **Plate redo (Daniel, 2026-11-03, second round):** the plate is no longer one compact box. The **title is large outlined lettering on top** (30 px, lifted 30% towards white so a dark rung reads on a dark room) and the **score sits below in its own row**: a drawn aura sparkle (`DrawnIcons` kind `aura`), the number (22 px, cream, outlined) and the small cartoon word AURA in the tier colour. Behind the text there is no rectangle and no stroke: a soft tier-coloured glow (stronger on your own plate) and a dark band with faded ends. Shapes: full 208 x 72 (title + score), plain 136 x 40 (sparkle, number, word), compact 96 x 36 (sparkle and number only). All numbers are in `Config.Aura.Tag` (TitleText, TitleRow, TitleLift, NumberText, Icon, Word, Outline, BandAlpha, GlowAlpha). Seen in a playtest at 926x635 with stand-ins: "Aura Rookie / 10 AURA" on your own plate, "Aura Glow / 2.4K AURA" and "Aura Legend / 999K AURA" on stand-ins. **Not measured:** 750x381 (the plain plate is 16 px wider and the full plate 10 px taller than before), the +N pulse after the change, and the plates crossing the top HUD door row when a head is near the top of the screen (open since the UI review: the plate stays inside the viewport, not inside the HUD safe area). The plate is now about 28 instances (was 11); 8 plates stay under the budget row, but the arcade-redesign 5b row should be re-measured.

## Questions for Daniel
1. In a crowd, some plates are hidden so none covers another player's name tag (the nearest always show). Accepted?
(Answered and removed in rev 3: which items add aura (every pet, worn Hat and Back; not Animation or Emote); the board's weekly reset and Monday question (the board is now a Hall of Fame with no reset).)

## New tokens/components (the main session adds them)
`UI.formatAura(n)` (floor K/M); `Config.Aura.Tiers`, `Config.Aura.Titles` (ladder A above); `Config.Aura.Tag` (P 62 and 40, G 4, S 40, Ybase 2.0, TitleRange 20, MaxDistance 80, NpcDistance 35, Pool 8, DeclutterHz 4, Hysteresis 0.5 : M1-M6 fill the guesses); `Config.Aura.Pulse` (MinSeconds 60, HoldSeconds 0.7, MinWhole 1); `Config.Aura.HintSurfaces = {"Customize"}` and `Config.Aura.HintSlots = {"Pet", "Hat", "Back"}` (Animation and Emote get no badge); `Config.Aura.Board` (Stored 10, Shown 5, RefreshSeconds 120, MaxRedrawHz 2); server attributes `Aura` (battle + passive) and `AuraRest` (Boolean); `DrawnIcons.aura1..aura5, auraPlus, shield, eyeOff, crown, medal, rings, gauge, up`; pure `AuraLayout` (plate rows, stack heights, chip widths, declutter rect test, board columns) with a Lune spec; `client/AuraTags` (pool of 8, 4 Hz declutter, NPC variant, off at quality 3 or lower except own); `client/AuraChip` (live, resting, +N slot); `AuraBoard` SurfaceGui (Hall of Fame, data every 2 minutes, redraw at most 2 Hz); `Config.Doors.Words.mog` becomes `aura`; `Venue.mogScreenGui` words -> AURA ARENA / NEXT BATTLE.

## Acceptance criteria (measured on 750x381, 401x778, 1375x1032)
- [ ] Stack: the gap between the aura plate bottom and the default name tag's visible top is 4 px (+/- 1) at 8, 20, 40 and 80 studs; for NPCs, 4 px above the NameTag top at 5, 20 and 35 studs.
- [ ] Tag count: at most 8 plates drawn, within 80 studs (NPC 35), nearest first; instance count of the pool <= 90; none at quality 3 or lower except own.
- [ ] Crowd: with 12 players and 4 NPCs in view at 750x381, 0 plates intersect another player's name-tag rect or a nearer plate; own plate always shown; at least 7 plates shown when 8 stand side by side at one depth.
- [ ] Own plate top is at least 8 px inside the viewport at the default zoom on 750x381 (else title dropped, then compact).
- [ ] Plate hides during a cutscene for both fighters and returns within 0.2 s; a hidden player has no plate and no attribute; a Battles-off player keeps the plate with a shield.
- [ ] Passive: over a 10-minute run with ticks every 30 s, at most 10 pulses (one per 60 s at most); a pulse only when at least 1 whole aura was added and shows that sum; 0 `Sfx.play` calls from the passive path; 0 red, 0 minus signs; resting set within one tick of `AuraRest = true`; the daily max toast shows once per cap.
- [ ] Chip at least 44 high, number at least 26, no overlap with the readout (gap 8+) or the doors (gap 8+; design gap 52); chip drop slot occupied by one thing at a time.
- [ ] Toast (max 340 wide on phone landscape, x 205..545) and callout inside their bands; gap to the chip at least 8 (design 45); 0 unintended overlaps from `overlap-audit.luau` on all states and devices.
- [ ] No text under 16 px; panel rows 56 high, toggles hit box the whole row; board number, name and rank at least 48 canvas px.
- [ ] Every action answers in 0.1 s with sight and sound where the feedback map has a sound.
- [ ] "Adds aura" badge is mounted only in Customize (spec on the mount list), on every Pet, Hat and Back card (lit when its slot item is worn or previewed, 60% dim otherwise) and on no Animation or Emote card; not on wheel, reveal, shop or offers.
- [ ] Hall of Fame: top 10 stored, top 5 shown, ranked by `auraBestBattle`; data refresh every 120 s, redraw at most 2 Hz, animation at most 5 Hz; works empty and with 20-character names and a "999K" value; only opted-in players (default off), Roblox display names, battle ledger only; header reads AURA BOARD with the sub-label HALL OF FAME, with no "THIS WEEK", no day pips and no "+" in the value column.
- [ ] No Gold on any aura surface; no red or minus on loss; all new copy under 6 words and containing "aura" where it names the thing.
- [ ] A reduced-motion version of each animation.

**Mockup** — docs/ui/aura-battles.html
