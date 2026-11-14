## UI brief: Progression without a wall (earned-today bar, results line, Your pick, Mastery)
Card: progression-without-a-wall (R-0048; spec `docs/cards/progression-without-a-wall-spec.md`, related R-0047 not in scope) · Trends brief: current (last run 2026-11-01, review by 2026-12-31). Mockup: `docs/ui/progression-without-a-wall.html` (28 frames, each a `data-frame`, every capture and every overlay a `data-layer`, per `docs/product/judge-v2.md`). Captures used (all real, none drawn): `docs/reviews/ui-review-2026-11-07/*-hud-idle.jpg` and `*-wheels.jpg`, `docs/reviews/arcade-refresh-verify-2/*-snake-results-venue-card.jpg`, `docs/reviews/arcade-refresh-verify/1375x1032-snake-results-ate1.jpg`.

**Status of the evidence (read first).** This session had no shell and no browser: the mockup was written and checked by hand and by its own in-page self check, **not rendered and not run through `scripts/mockjudge/run.mjs`**. The main session must run `node scripts/mockjudge/run.mjs docs/ui/progression-without-a-wall.html` and fix every FAIL before the judges see it. Known approximations: the phone and portrait captures are bitmap-resampled so old pixels peek at the edges of the covered areas by a few px; the one soft dark patch behind the ticket readout (`.scrim`) exists only to hide the old pill and is not in the build.

**Player goal & moment** — A 9 to 15 year old on a phone, in the lobby or just off a game or the wheel. In 10 seconds they want to know: "can I still earn here, is this game paying full, what did I just get, how close is my prize". No chat, so everything reads through icon, bar and colour. The design promise: **a bar only ever fills, a limit never says no, and the next thing to do is always shown** (today's tickets are done: go to Mastery or the rides; the game pays half: still tickets and always XP). **Day mode (card Conflicts 1 and 5):** one shared pool of 90 tickets a UTC day (630 a week). Each game pays the full rate for its first 20 tickets of the day, then half rate, never 0. The HUD bar is "earned today" out of 90; the week is no longer drawn.

**Trend & benchmark** — Trend followed: "make reveals and results readable in 3 seconds on a phone-recorded screen; no countdown or loss framing around paid items" (`docs/trends/ui-designer.md`). Trend ignored: none. Reference patterns used (`docs/ui/references/README.md`): 7 (HUD counter as a pill plus sticker row: the earned-today bar is a second pill), 1 (colour has a meaning: coral go, violet other, red close, gold only for tickets and stars), 2 (chunky), 3 (tilted title tab with a big icon), 4 and 6 (colour-block cards with the price or points inside), 5 (tilted ribbon "It's yours!"), 8 (tight even spacing). Arcade results use pixel art on one grid (`docs/product/preferences/ui.md`, 2026-11-13) and the palette of the Fizz Float mockup.

| Benchmark pattern (the mechanic, not the game) | Source | What it does well | What ours does better |
| --- | --- | --- | --- |
| Daily and weekly activity caps that block the action ("limit reached") in a big mobile game; players call them punishing and ask for removal (Niantic apologised for a currency cut) | M: Dexerto and Charlie INTEL reports on PokéCoin and Battle League caps, https://www.dexerto.com/gaming/pokemon-go-daily-coin-limit-is-dividing-players-1821047/ and https://pokemongohub.net/post/news/niantic-apologizes-for-go-battle-league-stardust-reduction-and-announces-compensation/ | Caps stop farming and spoofing | Ours never blocks: a game that is over its share pays half, a full week still gives XP and prestige; the "done" moment hands the player the next goal instead of a wall |
| A pity counter that is visible, carries over and is disclosed before the pull | M for the disclosure and FTC action (GamesRadar on Genshin Impact, https://www.gamesradar.com/games/open-world/thanks-to-the-ftc-genshin-impact-has-to-say-the-quiet-part-out-loud-obtaining-a-single-character-can-cost-up-to-usd475); L for the counter design (glossary and fan guides, https://mwm.ai/glossary/pity-system) | Players trust a counter they can see; it turns luck into progress | Ours shows target item, fill, what fills it and that the odds do not change, on the screen that holds the Spin button, with no buy control on it and no loss framing; the target is named by the player and granted outright |
| Uncapped "prestige" levels after the main track, shown as a medal row with the next medal outlined | L: common practice in battle-pass and mastery tracks; no single source, a hypothesis to test with the first playtest | Gives long-run players a ladder that never ends | One list for every game (rail by game, medals at 3/10/20/35/50, titles at 10/50, trails by total) and one shown title; never sold, never tickets |

**Token plan (frontend-design, before the mockup).** Colour: Ink `#0b0914` and Panel `#1b1230` surfaces; Gold `#ffc440` only for tickets, stars (points) and XP bars; Coral `#ff705c` the single go colour; Violet `#7a4fd0` other actions; Red `#e23b52` close; Green `#35b36b` only for done ticks; rarity colours only on item rims. Pixel card: the 16-colour arcade palette (K, N, U, D, Y, O, W, P, C, G). Type: the kit's heavy rounded face with a dark outline (16, 20, 26 only on window surfaces); on the arcade results card one 5x7 pixel font at one scale (21 px tall, 42 px on the tablet). Layout: the HUD stays a left cluster (readout, plus, roll); everything else is a cabinet-panel window or the arcade card; no new always-on text. Principles: (1) one memorable object, the **ticket roll**, appears three times (HUD roll, week card hero, the stub on results) so the player learns it once; (2) bars fill left to right and never drain; (3) a state change swaps the icon and the colour first and the word second; (4) every surface has one primary action. **Plan review against the brief (what I changed):** the first plan put the pool bar inside the ticket stub (6 px strip); dropped, because 6 px is not a visible bar and the stub is a non-tap readout. The first plan put a wishlist panel under the wheels; dropped, because 323 px cannot hold it with three cards, so the meter is one 44 px strip and the odds chips stay on the cards.

### Sibling table (HUD cluster, top left)
| Element | Size (phone / tablet, px) | Label and baseline | Icon | Corner and outline | Source |
| --- | --- | --- | --- | --- | --- |
| Ticket readout (today) | 136x44 / 170x55 | none (number 26, centred) | coin 26 | 999, 2 px dark outline, gold inner rim | `Config.UIKit.Stubs.hud`, `Main.client` `buildReadout` |
| Shop plus (today) | 44x44 / 55x55, `PlusGap` 10 right of the readout | plus glyph | plus 28 | round, 3 px | `DoorLayout.readout` |
| **Earned-today bar (new)** | **136x44 / 170x55 (same as the readout)**, 8 below it, left edges equal | **no word**; one continuous bar, 0 to 90 | ticket roll 28 | 999, 2 px dark outline, gold inner rim (same as the readout) | new `PoolLayout` |
| Aura +N chip slot (today, transient) | 136x44, `ChipGap` 8 under the readout | "+N" | aura | as the readout | `DoorLayout.readout.chipPos` |
| Doors Help, Battle, Emotes, Style (today) | existing sticker doors, top right | one word under each | existing | none | `DoorLayout`, unchanged |
Differences the new element makes, each with its reason: (1) the roll equals the readout in width and height, so the pair reads as one cluster (siblingparity); (2) the aura +N slot moves from `readout.bottom + 8` to `roll.bottom + 8` (it is transient, 3 s, and must not cover the roll); (3) `Config.Doors.ReadoutBottom` rises from 64 to 116 on phones so no door starts in the roll's column (no door starts there today in landscape; Goals and Gift sit bottom-left); (4) the bar carries no word because "HUD at rest: no sentences"; its meaning is carried by the roll icon, the filling bar and the Earned today card one tap away. A 6-ticket payout is 6 of 90, about 7 percent of the bar: about 6 px on the 88 px HUD bar and about 33 px on the card's 490 px bar, so every payout visibly moves it (the card pack's AC12).

### Numbers that must hold (the reviewer turns each into a check; pure modules `PoolLayout`, `ResultsLayout`, `WishLayout`, `MasteryLayout` in `src/shared`, each with a Lune spec)
1. **HUD cluster:** roll width and height equal the readout's (136x44 phone, 170x55 tablet, within 1 px); roll left = readout left; roll top = readout bottom + 8; the plus box (x 146 to 190) never intersects the roll box (x 0 to 136); the bar holds one fill and zero text; the aura slot top = roll bottom + 8.
2. **Pool to bar:** fill = earned today / 90 (at most 1); 0 earned = empty, 90 = full and the done tick badge; a 6-ticket payout moves the fill by 6/90 (about 7 percent, 5 px or more on every device); the bar never decreases within a UTC day and starts empty on the next. Taper (per game, shown on the card and the results stub, never on the bar): full rate for the first 20 tickets a game pays that day (10 for Racers practice), then half rate, never 0 while the bar has room.
3. **Results card (arcade, pixel grid):** every box edge and size is a multiple of AP (3 px phone, 6 px tablet); pixel text is 21 px tall (42 px tablet), never under 16; at 750x381 the card is 498x267 at (201, 72), fully inside the 750x323 safe area, stub 252x63, spin chip 213x63, XP block 174x63, AGAIN 270x54, LEAVE 195x54, gaps 9; card inner width 474.
4. **Pool spent:** the results line never shows "+0"; it shows the done stub ("DONE TODAY") and the XP block with the level bar (AC4); a half-rate result shows "HALF" beside the tickets.
5. **Wheel list at 750x381:** window 690x284 (92% x 88% of 750x323); strip 44 tall, tile 44x44, bar 28 tall, rule chips 36 tall, gaps 8; the three Spin buttons are 44 tall and no strip box intersects a Spin or Odds button; the strip contains no control labelled or linked to buy, shop or tickets (AC16); the readout plus keeps its 44 px box in the title row.
6. **Mastery:** rail rows 44 px tall, 4 visible at 750x381 and a visible scroll track; five medal sockets at levels 3, 10, 20, 35, 50 (titles chips at 10 and 50 only, trail sockets at total 25, 60, 120); every tap target 44 px or more.
7. **Text:** every real text 16 px or more on all three devices; at most 3 text sizes per surface; word counts per frame in the text budget table (Earned today card 13 at most, any window 20 at most).
8. **Reduced motion:** every count-up, pop and shine has a static version; with `UI.reducedMotion()` the bars jump to their value.

### Layout (per device; one primary action per surface)
- **HUD (phone landscape 750x381, usable 750x323).** Readout and plus as today at (12, 12) of the safe area (frame x 62, y 70 because of the notch inset); bar at (12, 64), 136x44. Done banner: 336x64, top-anchored under the doors row (y 140), centred, clear of the bar by 9 px, 5 words, own X. Portrait 401x778: same cluster at (12, 12); banner at y 224 under the two door rows. Tablet 1375x1032 (UI scale 1.25): the cluster is the same at 1.25 (170x55).
- **Earned today card** (tap the bar or the banner): cabinet window 580x290 (landscape), 369x354 (portrait), 580 design px at 1.25 on the tablet; title tab with the roll icon, X top right; hero bar 44 tall holding one continuous fill (28 tall) with "50 / 90" centred in it; six game tiles (3x2, 2x3 in portrait), each 40 px game art, the name and a **ticket** (full rate) or a **half ticket** (half rate); one legend row of two chips (ticket "Full rate", half ticket "Half rate"), which is where the taper state is read. Full state: the tiles give way to the message, **Mastery** (primary coral) and **Rides** (violet), 220x52 each; the footnote says games still earn XP.
- **Results (arcade card, pixel art).** One card, 5 rows: title strip ("GAME OVER"), tickets stub and wheel progress chip, XP block and level bar with "LV n", "40 TO GO", AGAIN and LEAVE. Portrait stacks the rows (card 381x432). Tablet draws the same card at AP 6.
- **Wheel list.** Title row (tab, plus, readout, X), three wheel cards (odds chips with percentages stay), then the **Your pick strip**: [target tile 44] [bar with star, "Your pick", "24/40"] [ticket 50 to star 1] [game to star 1]. No target: one violet button "Pick a prize" takes the tile and bar. Picker: 4x2 tiles (art, name, star cost), footer with the two rule chips, "Wheel odds stay the same" and Done.
- **Mastery window.** Title tab "Mastery", vertical rail left (Trophies first, then the 11 games, Aura, Moves; scrolls vertically), pane right: header (game tile, name, level plate), XP bar, medal sockets, title chips. **Trophies** pane: total level plate, bar to the next trail, three trail sockets, title chips (shown one ticked, "No title").

### Layout map (phone landscape 750x381 is binding; every box built by flex lists, no free offsets except art parts)
| Surface and region | Anchor | Size | Parent | Min gap | Built with |
| --- | --- | --- | --- | --- | --- |
| HUD readout | top-left (12, 12) | 136x44 | Hud gui | 8 to bar, 10 to plus | existing `buildReadout` |
| HUD plus | right of the readout | 44x44 | Hud gui | 10 | existing |
| HUD earned-today bar | below readout (12, 64) | 136x44 | Hud gui | 8 | `UIListLayout` Horizontal inside: icon 28, one bar 16 tall (fill = earned / 90), padding 6 |
| Done banner | top centre, y 140 | 336x64 | Hud gui | 9 to bar, 12 under doors | UIListLayout Horizontal: icon 32, text, X 44 |
| Earned today card window | centre | 580x290 | Menus gui | 8 between rows | `UI.panel`, vertical list: title row 44, hero 44, tiles (UIGridLayout 3 columns, 56 tall), legend 28 |
| Results card | (201, 72) | 498x267 | GameShell results | 9 | vertical list: strip 33, rows 63, 63, 54; AP grid |
| Wheel window | centre | 690x284 | Menus gui | 8 | vertical list: title 44, cards (3 equal), strip 44 |
| Your pick strip | bottom of window | 666x44 | window list | 8 | horizontal list: tile 44, bar (fill), chip 115, chip 137 |
| Mastery window | centre | 690x284 | Menus gui | 8 | rail 176 (+6 track) and pane 472; pane vertical list with space-between |
**Intended overlaps (the `IntendedOverlap` strings):** tick badge on the bar's top-right corner ("done badge"), swap badge on the target tile's bottom-right corner ("change target"), tick badge on the selected picker tile ("selected"), tilted title tabs overhanging their window ("title tab"), the reveal card over the wheel list ("target reveal"), confetti squares on the level-up title strip ("confetti"), and the real capture under every frame. Everything else: none.
**No-overlap check (arithmetic).**
| State x device | Result |
| --- | --- |
| HUD, any state, landscape | stub y 70 to 114, bar y 122 to 166, plus x 208 to 252 vs bar x 62 to 198: plus right of the bar by 10; banner x 207 to 543 vs bar right edge 198: gap 9, banner y 140 to 204 vs doors labels end y 128: gap 12. Pass |
| HUD full, portrait | bar x 12 to 148, y 122 to 166; banner x 32 to 368, y 224 to 288; doors end y about 215: gap 9. Pass |
| Earned today partial, landscape | inner 550 wide, rows 44+8+44+8+120+8+28 = 260 = inner height. Pass (zero slack, by design) |
| Results full, landscape | 33 + 9 + 63 + 9 + 63 + 15 + 54 + 15 = 261 = inner height; row widths 252+9+213 = 474 and 174+9+291 = 474. Pass |
| Wheel list, landscape | inner 254: 44 + 8 + cards 150 + 8 + 44 = 254; strip width 44+bar 350+115+137+3x8 = 670 vs 666: the bar flexes to 346. Pass |
| Wheel picker, landscape | grid 2 x 70 + 8 = 148 of 150. Pass |
| Mastery, landscape | pane 44 + 28 + 62 + 44 + 3 gaps of 8 = 202 = body height. Pass (zero slack) |
| Portrait wheel list | cards 3 x 146 + 2 x 8 = 454 of 455; strip 44 + 8 + 36. Pass |

### Spacing and centring
4, 8, 12, 16, 24 on windows; 3-px multiples (3, 6, 9, 15) on the arcade card (the page declares the union scale to the audit). One margin of 12 round every window, 8 between rows and tiles, 16 between legend items. Roll icon and bar are centred on the HUD bar's vertical axis (14 px of space above and below the 16 px bar). The Earned today card full state centres the message and both buttons (flex, equal 8 gap). The Your pick strip centres its 28 px bar and 36 px chips on the 44 px row. Added to balance: the strip's left button (Pick a prize) fills the tile-and-bar space so the row never looks half empty. Cut: the wheel list's mini pies on phones (the odds chips carry the odds; pies return on the tablet where there is room).

### States
| Surface | Default | Empty | Loading | Error | Locked | Success |
| --- | --- | --- | --- | --- | --- | --- |
| Earned-today bar | partial fill (50 of 90) | empty, outlined, no number ("fresh day") | bar holds last value | none (shows last known value) | n/a | full gold, tick badge, banner, then Mastery and Rides |
| Earned today card | six tiles with ticket or half ticket, bar "50 / 90" | tiles all full-rate, bar "0 / 90" | tiles dim until the server answers | "Try again" is not needed: the card shows the last value | n/a | "Today's play tickets are done" with two buttons |
| Results | stub "+6 TICKETS" | n/a | stub dim while the server pays | tickets line "+0" is never shown; the stub says DONE TODAY | n/a | XP and level bar, "LEVEL UP!" with pixel confetti |
| Your pick | tile, bar "Your pick 24/40" | no target: violet "Pick a prize" button; target with 0: bar empty "0/40" | bar holds, tile dims 0.2 s | picker shows "Try again" in the footer if the save fails | owned items are not listed; season items are not listed in their season | full 40/40: reveal card "It's yours!", item granted, strip returns to "Pick a prize" |
| Mastery | selected game pane | game never played: bar 0, sockets dark, "Finish a game to earn XP" | rail rows show 0 until data arrives | n/a | "Snake Master" chip locked with a padlock | medal socket lights |
Large numbers: levels show "LV 99+" on the card above 99 (the Mastery window shows the full number); balances use `UI.formatNumber`; long names wrap to two lines, never truncate (picker, rail).

### Dismissal
Earned today card, Mastery window, picker: `UI.closeButton` 44 px top-right. Done banner: X inside it (44 px, right 4). Wheel list: X as today. **Exceptions:** the arcade results card (forced exit through AGAIN or LEAVE, as today); the reveal card "It's yours!" (a reward being settled: both of its buttons close it, no X, per `hangout-ui-style`); the HUD bar itself is not a surface.

### Feedback map
| Trigger | Visual | Sound (`Sfx`) | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Tap the bar or banner | pop 0.94 then card opens | `BrickPop` | press 0.08 s, open 0.15 s Quad Out | no tween |
| Tickets paid into the pool | the bar's fill grows by the payout (6 of 90 is about 7 percent) and its leading edge pulses once; the readout swells 12% (existing) | `Point` (existing payout sound) | grow 0.3 s Quad Out, pulse 0.18 s Back Out | bar just updates |
| Today's tickets complete (90 of 90) | the bar fills to the end, tick badge pops, banner drops in | `LevelUp` once | fill 0.3 s, badge 0.25 s Back Out, banner 0.15 s, then stays 4 s | bar full at once, no pop |
| Game result, full rate | stub flies tickets to the counter (existing flight), XP count-up | `Point`, then `Collect` for XP | count-up 0.4 s | numbers set |
| Game result, half rate | same, the HALF tag sits on the stub; no apology copy | `Point` | same | same |
| Level up | LEVEL UP! line, confetti squares, bar wraps | `LevelUp` | confetti 1.2 s, bar 0.4 s | static line, no confetti |
| Pick a target / change | tile pops, bar re-fills to the new target | `BrickPop` | 0.2 s | none |
| Points added after a spin | "+2" star floats into the bar, bar grows | `Collect` | 0.4 s | bar jumps |
| Target won | dim, reveal card with ribbon, rarity glow, item art | `LevelUp` | card 0.25 s Back Out, glow does not loop | no glow |
| Title chip tapped | tick moves to the chip | `BrickPop` | 0.1 s | none |
`Denied` is never used on any of these (nothing here is a refusal). No idle motion anywhere; every tween is cancelled when its surface closes. No flash faster than 3 Hz.

### Reward moment (today's tickets done and target won)
Day done: anticipation (the bar climbs as each game pays), payoff (full gold, tick, "Today's play tickets are done"), next goal (two big buttons: Mastery and Rides, plus "Games still earn Mastery XP"). Target won: anticipation (the bar is the last 4 stars and glows once at 90%), payoff (ribbon "It's yours!", item at 84 px with rarity glow), next goal ("Pick next"). Proportionate: the done banner is small and top-anchored; only the target win takes the middle of the screen.

### Copy (exact strings; sentence case on windows, capitals only on the pixel card because its font has none)
| Where | String |
| --- | --- |
| HUD earned-today bar | (no text) |
| Done banner | "Today's play tickets are done" (two lines: "Today's play tickets" / "are done") |
| Earned today card title, partial | "Earned today"; the bar reads "50 / 90" (numbers) |
| Earned today card title, full | "Today"; the bar reads "90 / 90" |
| Legend chips | "Full rate", "Half rate" |
| Full message, buttons, footnote | "Today's play tickets are done", "Mastery", "Rides", "Games still earn Mastery XP" |
| Results | "GAME OVER", "+6", "TICKETS", "+3", "HALF", "DONE TODAY", "+60", "XP", "LV 4", "LV 5", "40 TO GO", "LEVEL UP!", "AGAIN", "LEAVE", "50/50" (existing wheel progress) |
| Wheel list | "Prize Wheels", "Spin", "Odds", "Your pick", "24/40", "Pick a prize", "Game" (rule chip words), numbers 50 and 1 |
| Picker | "Pick a prize", "Wheel odds stay the same", "Done" |
| Reveal | "It's yours!", item name, rarity, "Nice!", "Pick next" |
| Odds screen | "Prizes & odds", "Common", "Rare", "Epic", "Legendary" |
| Mastery | "Mastery", "Trophies", "Level 7", "340 / 400 XP", "Snake Ace", "Snake Master", "Total 14", "14 / 25", "No title", "Finish a game to earn XP" |
Banned words in any of these strings (a spec asserts it): hours, left, expires, lost, lose, missed, penalty, limit, cap, wall, only, last chance, hurry, buy, shop, pool, taper. "Full rate" and "Half rate" are the only rate words ("Half" alone on the pixel stub); they are never paired with "less" or "sorry".

### Text budget
| Surface (device state) | Words visible | Limit | What replaced the rest |
| --- | --- | --- | --- |
| HUD at rest, any state | 0 new (door words unchanged) | HUD at rest: no sentences | roll icon and bar; the Earned today card explains |
| Done banner | 5 | 6 | tick and roll icon |
| Earned today card partial | 6 (title 2, legend 4; the "50 / 90" is numbers) | 20 | six game tiles with ticket icons |
| Earned today card full | 13 (title 1, message 5, buttons 2, footnote 5) | 20 | big hero bar, two icon buttons |
| Results | 10 to 11 | 20 | stub art, star and bar |
| Wheel list with strip | 13 to 14 | 20 | icon equation chips, tile and bar; odds chips unchanged |
| Picker | 9 | 20 | item art and star costs |
| Reveal | 6 | 20 | item art at 84 px |
| Mastery game pane | 10 | 20 | medal sockets, bars, rail icons |
No sentence over 8 words (longest: "Today's play tickets are done", 5). At most 3 text sizes per surface (16, 20, 26 on windows; one size on the pixel card).

### Immersion
- **Hero visuals:** the ticket roll (HUD, Earned today card, stub), the item tile at the end of the Your pick bar (the prize waiting at the end of the row), the medal row. **In the world first:** the bar sits on the HUD, the target item art is the prize itself. **Arcade materials:** ticket stubs with perforation, marquee-bulb trim on windows, a pixel stub and star on the results card. **Moves only on events;** nothing animates idle. **Cover-the-words:** HUD (roll plus bar), results (ticket, star and bar; "HALF" is the one word that matters), wheel strip (ticket 50 gives star 1, game gives star 1) all read without words; the Mastery window reads as medals and bars.

### Checks
- **Accessibility and no-chat:** pass. Every state is icon, colour and fill, and a word; colour is never the only signal (half ticket is a different shape, locked is a padlock). Text 16 px or more (pixel text 21). Contrast: cream on Panel and outlined text 4.5:1 or better (to be confirmed by M6, UNKNOWN over images).
- **Ethics (`player-motivation`):** pass. No countdown, no hours, no "lost", "expires" or "only"; the bar never drains and unspent tickets are never mentioned; the done state hands over fun, not a shop; the Your pick meter has no buy control, is never sold (points, fills and targets are not a product, AC19), shows the odds do not change, and its target is always an unowned ticket-pool item. Roblox paid-random rules: odds remain shown on every card and in "Prizes & odds"; the meter fill from bought-ticket spins (spec decision 8) still needs the policy re-review row before P6 (AC17); restricted players keep `ArePaidRandomItemsRestricted` behaviour and see no plus.
- **Usability and consistency rubric:** U1 pass (roll plus bar, ticket plus star, medals). U2 pass (one coral per surface: Mastery on the full card, Again on results, Spin on the wheels, Done in the picker, Nice! on the reveal). U3 pass (every button has a word; the bar and tile are labelled by the card they open and by their art, listed as a risk below). U4 pass (44 px or more, 8 px between). U5 pass. U6 pass (pressed states and loading states in the feedback map). U7 pass (States table). U8 pass (X rule, with listed exceptions). U9 pass (copy above, no jargon: "pool", "taper" and "wishlist" never appear). U10 pass. U11 pass (the Spin button sits next to the odds chips and the star rule). U12 pass (picking a target and changing it never costs anything; points are kept). S1 pass (kit and palette tokens; pixel palette from the arcade mockup). S2 pass with new kit parts listed below. S3: matches `ui-window-family.html` (panel, tab, X) and the built wheel list (`docs/reviews/ui-review-2026-11-07/750x381-wheels.jpg`), results card matches `docs/ui/idea-robloxian-slingshot.html`. S4 pass (no emoji, no default font). S5 pass. S6 pass (Sfx names exist; reduced motion). S7 pass pending the audit. S8: the bar is the top Roblox games; the Earned today card and the picker are the least proven (see score notes).

### Design review lens (`docs/design-review-lens.md`, with the frontend-design skill)
| Q | Result |
| --- | --- |
| 1 grounded | pass: ticket roll, stub with perforation, marquee trim, pixel stub |
| 2 one hero | pass: the roll on the HUD, the stub on results, the item tile on the wheel; Mastery's hero is the level plate (a default "big number", Minor) |
| 3 type | pass: one rounded family on windows, one pixel font on the card; capitals only where the pixel font demands |
| 4 structure | pass: dashed outline means next, padlock means locked, half ticket means half; Minor: the five medal sockets look alike when locked, so **follow-up: tint medals by tier (bronze, silver, gold, cyan, violet)** |
| 5 motion | pass: one orchestrated moment per surface, events only |
| 6 copy | pass: see the banned-word list |
| 7 tokens first | done (token plan above, one revision recorded) |
| 8 one palette | pass; Minor: the picker item colours and the game tile colours reuse identity colours; confirm they are `UI.GameColors` tokens in the build |
| 9 floor | pass pending the audit (zero-slack rows in the Earned today card and Mastery are a risk if a font is wider; the build must use list layouts, not these numbers) |
| 11 same game | pass for the windows; the arcade card is the pixel family |
| 12 says what it does | **finding (Minor):** the roll and the target tile have no word; mitigated by the card they open and by the first-use hint; rule chips use icons plus "Game" only |
| 13, 14 | n/a |

### Quality score (self-scored; not yet seen by the judges)
| # | Line | Score | Note |
| --- | --- | --- | --- |
| 1 | Clarity | 4 | one bar, one next step on every surface; roll without a word is the soft spot |
| 2 | Feedback | 4 | every state in the map; not yet seen in motion |
| 3 | Reward moments | 4 | day done and target won are proportionate; level-up is small on purpose |
| 4 | Visual appeal and consistency | 4 | roll matches the readout; sockets repeat |
| 5 | Motivation without manipulation | 5 | no countdown, no loss word, no buy control |
| 6 | Mobile and access | 4 | 44 px taps, 16 px text; zero-slack rows need the audit |
| 7 | Polish and cost | 4 | about 30 instances per surface; no idle motion |
| 8 | Immersion | 4 | roll, stub, pixel card are arcade objects; Mastery window is the plainest surface |
| 9 | Text load | 4 | 0 to 14 words per surface, no sentence over 5 |
| 10 | Fun | 4 | would a 10-year-old tap it? Yes: the bar is a ticket roll that fills, the done state opens a medal screen, and "It's yours!" is a real reward |
Nothing under 4 by self-score. The score is not independent: the frames were not rendered here, so Immersion, Text load and Fun are provisional until `run.mjs` and the judges have seen them.

### New tokens and components (the main session adds them; never inline)
- `Config.UIKit.PoolBar = { w = 136, h = 44, wTablet = 170, hTablet = 55, gap = 8, icon = 28, barH = 16 }` (reads `Payouts.ArcadePool.Daily` = 90 for the scale); `Config.Doors.ReadoutBottom` 64 to 116 (phone), `chipPos` under the roll.
- `src/shared/PoolLayout.luau` (bar rect from `DoorLayout.readout`, `fill(earned, daily)`), `ResultsLayout.luau` (AP grid sizes and rows), `WishLayout.luau` (strip, tile, bar, chips, picker grid), `MasteryLayout.luau` (rail row 44, pane rows, sockets), each with a Lune spec of the numbers above.
- `UI.poolBar(parent, opts)` (returns `{ frame, set(f), complete() }`), `UI.mastery*` rail and socket parts in a new `client/MasteryMenu.luau`, `client/WishStrip.luau` for the wheel strip, a pixel-text helper in the arcade kit (`UIArcade.pixelText`) if the results card does not already have one.
- `Icons.luau` and `DrawnIcons.luau`: `roll`, `half` (half ticket), `medal`, `ribbon` (title), `trail`, `ferris` (Rides), `swap`, `list`, `pad`, `star` (stars), plus game icons `snake`, `snack`, `ball`, `run`, `car`, `bubble`, `checkers`, `mancala`, `four`, `bagel`, `bricks`, `move`; stroke at least 0.09 of the square, standalone marks (tick, plus) at least 0.2.
- `Sfx`: none new (uses `BrickPop`, `Point`, `Collect`, `LevelUp`). Optional later: a stamp sound for the done tick.

### Acceptance criteria
- [ ] All taps 44 px or more with 8 px between, on 750x381, 401x778 and 1375x1032 (`measure-ui.luau`, `overlap-audit.luau`).
- [ ] Text 16 px or more (pixel text 21 px or more) on all three devices.
- [ ] HUD at 750x381: roll and readout equal size, plus un-overlapped, aura slot under the roll, no door moved.
- [ ] Every state of the four surfaces laid out and measured on three devices (States table).
- [ ] Results after the pool is spent show XP and the level bar and never "+0" (AC4).
- [ ] The wheel list at 750x381 shows target, fill, rule and odds with Spin unobstructed and no shop control on the meter (AC16, AC20).
- [ ] Prestige list reads from one source and lets the player choose one shown title (AC5).
- [ ] Every response within 0.1 s in sight and sound; reduced motion honoured.
- [ ] The numbers that must hold above pass in the layout specs; the mockup audit has no FAIL and its Exemptions list (data-layer on captures and badges, data-scroll on the rail, data-skip on 3 annotation classes) is read.
- [ ] Built screens compared with the mockup renders per `docs/workflow.md` (Visual gate).

### Where the spec fights a good screen (for Daniel)
1. **Resolved by day mode: a payout must visibly move the bar.** On a 630-ticket week bar a 6-ticket payout was under 1 percent (under 1 px on the HUD). The daily pool of 90 makes it 6 of 90, about 7 percent: about 6 px on the 88 px HUD bar and about 33 px on the 490 px card bar (18 px in portrait). Mitigations kept: the bar's leading edge pulses on every payout, the card bar is wide, and the results card names the game's rate. Remaining soft spot: a 1-ticket half-rate payout is about 1 percent (1 px on the HUD), so the card's "50 / 90" number is what shows it.
2. **"Rides" has no defined destination.** The spec says the full state points at Mastery and the rides but gives rides no track and no pay. Recommended: the Rides button sets the world guide beam to the rides area; it needs a card.
3. **Wishlist rule line.** The spec's rule needs two sentences; the text budget allows 8 words. Designed as an icon equation on the strip (ticket 50 gives a star, a game gives a star) with the sentences in the picker footer only partly ("Wheel odds stay the same"). The full rule sentence belongs on "Prizes & odds"; the mockup shows only the meter there. Policy may want the sentence on the strip itself; then the strip needs a second line and the wheel window 8 px more height than 88% allows on a phone.
4. **"Wishlist", "pool", "taper", "Mastery XP" are system words.** The copy uses "Your pick", "Earned today", "Full rate", "Half rate" and "XP" (a word players know from other games); Daniel to confirm.
5. **Mastery has 13 rows** (11 games, Aura, Moves) plus Trophies; 4 fit at 750x381, so the rail scrolls vertically. Recommended: keep, with the scroll track shown.
6. **Pixel results are small.** One pixel scale caps numbers at 21 px on phones; the hero is the stub art, not a big number. A larger number would break the one-grid rule.
7. **Spec gives the picker 40/80 point thresholds for Epic/Legendary and the bar shows stars, not tickets,** so the "named item costs 31,250 tickets at published odds" fact is not visible to the player; that is intentional (no price comparison to the shop).
8. **The wheel list loses its mini pies on phones** to make room for the strip (the percentages on the odds chips stay); Daniel to confirm.

### Mockup
`docs/ui/progression-without-a-wall.html` (frames: hud-partial-L, hud-empty-L, hud-full-L, hud-partial-P, hud-full-T, week-partial-L, week-full-L, week-partial-P, week-full-T (frame names kept; the card is "Earned today"), res-full-L, res-half-L, res-spent-L, res-levelup-L, res-half-P, res-spent-T, wish-none-L, wish-empty-L, wish-partial-L, wish-picker-L, wish-won-L, wish-odds-L, wish-partial-P, wish-partial-T, mast-game-L, mast-prestige-L, mast-empty-L, mast-game-P, mast-game-T). The main session renders it to `docs/ui/progression-without-a-wall-mockup-<device>.png` for the reviewer's compare.
