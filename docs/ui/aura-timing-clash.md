> Superseded 2026-11-12 by `docs/ui/aura-timing-clash-overlay.md` (Daniel rejected this console mockup: the battle is a world scene with the real avatars and a light overlay). Kept for the copy list, token plan and gear panel only.
## UI brief: Timing Clash battle screen and Battle gear panel
Card: aura-timing-clash (R-0043, folds R-0025) · Trends brief: current (review by 2026-12-31). The trend that changed the design: "every cue reads through icon, colour, motion and sound; readable in 3 seconds on a phone-recorded screen" (no chat). It produced the Perfect ribbon, the picture-only clock and lamps, and the result plates that show two numbers and a star instead of a sentence.
Mockup: `docs/ui/aura-timing-clash.html` (11 states x 4 devices; chips switch state and device, "Contact sheet" draws all states of one device; the line under the header runs the overlap, tap-size and text-size check on the rendered frames). **Rendered and audited with judge v2 (`node scripts/mockjudge/run.mjs docs/ui/aura-timing-clash.html`)**: 44 frames (11 states x 4 devices), exit 0, 0 FAIL, 36 PASS, 8 with UNKNOWN only (M6 on the "12 to go" / "30 to go" line of the two match frames per device: it sits over the world drawing, which the audit cannot read; the colour #c2b8e2 on the console is 8:1 or better by hand). M1 to M5, M7 and M8 are clean. Marks used: `data-layer` on the world backdrop svg and on the set-complete tick badge, `data-skip` on the Roblox top bar annotation. Details and the changes this took: `docs/reviews/aura-timing-clash-mockup-audit.md`. The numbers below are design targets, not measured results.

Lessons applied (`docs/quality-lessons.md`): 2026-11-04 "battle screen is messy" (one decision per state, clock, who is winning), 2026-11-03 private battle shows no audience (no crowd on the screen), 2026-11-04 labels say what they do, 2026-11-04 tick is a sticker, 2026-11-02 overlap audit on every state, 2026-11-03 HUD siblings match, 2026-11-02 X on every dismissible, 2026-11-04 arcade kit (the meter is a cabinet part, one art system), 2026-11-02 palette (tokens only), 2026-11-04 negative space pass. Daniel's stated rules from `docs/product/preferences/ui.md`: phone landscape first, centred and spaced, fun for a 10-year-old, drawn icons, labelled buttons.

**Player goal & moment.** A 9 to 15 year old stands on a mark facing a friend or a regular. In the next 10 seconds they want to know when to tap, tap once as near the gold centre as they can, and see who won the round. They cannot chat. A first-timer needs no words beyond "Stop": the gold band is the target and the lamps say when.

**Trend & benchmark.** Three mechanics that top mobile games use for a single-tap skill duel (rated **L**: from my own knowledge of the mechanics, not re-fetched this session; a hypothesis to test, not a fact):
1. **Sweet-spot swing meter** (golf, fishing, boxing-style games): one moving marker over a coloured zone, one tap. Does well: the target is a picture. Ours adds a true-scale perfect core inside the band, a lock lamp for the other player, and the closeness shown as a number beside a star, so a near miss tells you how near.
2. **Rhythm judgement ribbons** ("Perfect / Great"): a tilted ribbon pops at the moment of judgement. Does well: instant, readable on a screen recording. Ours keeps one word only ("Perfect", "Missed", "Again") and never a loss colour.
3. **Simultaneous reveal duels** (hidden pick, shown together): tension from not knowing. Ours: both stops stay hidden until the reveal beat; the opponent shows only a lock lamp, and the sweep is a fixed 3 s fuse of 20 bulbs so nobody can stall.
Reference patterns used (`docs/ui/references/README.md`): **2** chunky everything (candy buttons, thick lips, outlined type), **3** the title is an object (tilted tab on the gear panel), **5** tilted tags (Perfect ribbon, tab), **6** the price is part of the button (here: the aura number and the set chip sit in the result tray, big), **8** tight even negative space. Game-screen frame: `docs/ui/arcade-game-style.md` section 2 (neon trim in the arena identity colour, Magenta; one bezel; Ink backdrop), HUD placement rule 6 (pills in the rail, never over the play area; here the play area is the world and the rail is the top row). Zone: `mogStage` in `docs/venue-aesthetic-map.md` (Magenta, Purple, Ink, Trim, Cyan as a small accent; film-set spectacle, no cream, no countdowns on anything paid).

### Token plan (frontend-design, written before the mockup)
- **Colour (VenuePalette tokens only):** Ink `#0B0914` (world and console floor), Panel violet `#1B1230` / `#271A47` (window family), Magenta `#FF3CC8` (the arena identity: console trim, the opponent), Cyan `#3CE6FF` (you, as a small glow only), Gold `#FFC440` (the sweet spot and the winner: reward), Coral `#FF705C` (Stop and Rematch: the one go colour), Peach `#FFAC70` (start lamps), Good green (Locked and Worn only), `Bad` red only on a Close X.
- **Type:** FredokaOne (`UI.Font`) for every word and number, outlined (5 px dark stroke); sizes 16 (captions, set counts), 20 (quiet buttons, names), 26 and 34 (Stop, results), 48 (the aura number and the round numbers in tall pads). Three sizes per surface at most.
- **Layout:** one console, bottom-anchored, 726 px wide at most, holding the whole decision (clock, meter, button). A thin top row (Leave, score pill, Report). The world fills the middle. Centred by construction.
- **Principles:** the meter is the only hero and the only thing that moves during a sweep; shape and position carry meaning as well as colour (you = cyan diamond on the top half of the track, the opponent = magenta disc on the bottom half); numbers and stars instead of sentences; one go colour.
- **Review of the plan against the defaults:** (1) my first draft had a separate fuse strip plus start lamps plus a lamp pair on the score pill: **merged** into one bulb strip (lamps in ready, the clock in sweep) and the lock lamps moved onto the meter's end caps, where the eyes already are; (2) the first draft used the kit's Red and Blue side colours, which would make the opponent read as "bad": **changed** to Cyan and Magenta with different shapes; (3) a round-result sentence ("You were closer") was **replaced** by two numbers and a star.

### Sibling table (REQUIRED)
Today's battle HUD (`MogCutscene.buildHud`) is one top-right row: Skip 96x44, Report 124x44, Leave 96x44, all `secondary`, 20 px. The HUD door row and the aura chip are hidden during a battle (nothing else on screen today).

| Element | Size WxH (750x381 / 401x778 / 1375x1032 design px; tablets at UI scale 1.25) | Label and baseline | Icon | Corner and outline | Source |
| --- | --- | --- | --- | --- | --- |
| Leave (new place: top-left) | 112x44 on every device | "Leave" 20 px, one row with Report and the score pill, row y 8, centre-aligned | `leave` door arrow 24, stroke at least 0.09 | 16 radius, 3 px Outline, `quiet` role | `MogCutscene.buildHud` (was 96x44 top-right, secondary) |
| Report (top-right) | 112x44 | "Report" 20 px, same row | `flag` 24 | same | same (was 124x44) |
| Skip (while an intro or end count runs, left of Report, wide layout: pad slot, see Layout) | 112x44 | "Skip" 20 px | none | `secondary` | same (was 96x44) |
| Score pill (new, top centre) | about 314x44 (content-sized, never under 44 high) | "Round N" 20 px, centre aligned with the neighbours' text | 4 star sockets 28, 3 chevrons 14 | 999 radius, 2 px Outline, magenta inner line | new, `UI.pill` family |
| Console (new) | `min(W-24, 726)` x 130 (wide) or 170 (tall), 8 above the safe-area bottom | n/a | n/a | 18 radius, 3 px Outline, 2 px Magenta trim | new, `ClashLayout` |
| Stop pad (inside console) | `console inner - 16` x 48 (wide) / 88 (tall) | "Stop" 34 px | `stop` octagon 30 | 16 radius, candy face, coral | `UI.chunkyButton` primary |
| Rematch / Done (result tray) | 168x52 / 168x44 (wide, stacked 8 apart); half width each x 56 (tall) | 26 / 20 px (tall: both 26) | `play`, `tick` | candy, coral / violet | `UI.chunkyButton` |
| Lock lamps (meter end caps) | 36x36 | none | `lock` open or closed 20 | circle, 3 px Outline | new |
| Battle gear panel | `min(0.92W, 720)` x `min(0.88H, 560)` (tall caps 560 x 820) | title tab 26 px | `aura` 24 | 16 radius window family | `UI.panel` (`ui-window-family`) |

Differences and reasons: (1) Leave moves to the opposite corner from Report and the thumb: a labelled, small, quiet button away from the Stop target (spec). (2) Leave, Report, Skip and the score pill are all 44 high on one row and Leave, Report, Skip are 112 wide, so the row reads as one set (today 96 and 124 differ by 29 percent). (3) The score pill is 44, not the 36 of `Config.UIKit.PillHeight`: it shares a row with 44 px buttons; a 36 pill would sit off their centre line. (4) Roles `secondary` to `quiet` for Leave and Report: they must not compete with the coral Stop. (5) Rematch is 52 high against Done 44: the one primary action is larger, as in the window family.

### Numbers that must hold (the reviewer turns these into checks; they live in a pure `src/shared/ClashLayout.luau` with a Lune spec `clashlayout.spec`)
1. **Stop target:** the whole console is the tap area, at least 44 px in both directions on all four devices; the visible pad is 48 px high (wide) or 88 px (tall) and at least 704 px (L) or 355 px (P) wide.
2. **Console:** width `min(W-24, 726)`, height 130 (wide) or 170 (tall), bottom edge 8 px above the safe-area bottom, centred (centre x within 1 px of W/2). Inner order top to bottom with 8 px edges: bulbs 12, gap 4, track 36, gap 8, pad.
3. **Meter geometry:** the gold band is exactly +-15 points of the half-travel, the perfect core +-3 points, the centre line at 0, and the sweeping needle's centre equals `centre + x * half-travel` to 1 px. Half-travel = (track inner width - 12 - 10) / 2: 296 px at 750x381 (so 1 point = 2.96 px: band 89 px wide, core 17.8 px), 121.5 px at 401x778 (band 36.5 px, core 7.3 px). The lamp-to-track gap is 6 px on both sides.
4. **Top row:** Leave, Report 112x44 at 12 px from the left and right edges; score pill 44 high centred on the same row; at least 8 px between any two (L: Leave ends 124, pill starts about 218, Report starts 626). In the narrow layout (W under 560) the pill drops to a second row at y 60, 8 px under the first.
5. **Clock:** 20 bulbs for the 3.0 s window (one per 0.15 s); lit bulbs = `ceil(20 * remaining / 3.0)`; the last 5 are Coral; no bulb blinks.
6. **Clear world:** between the top row (bottom edge 52, or 104 narrow) and the console top there are at least 120 px for the two avatars (L: 52 to 185 = 133; P: 104 to 542 = 438). The camera shot is told this number (`MogShots`).
7. **Text:** nothing under 16 px; words on screen per state at most 10 on the battle screen and 20 on the gear panel (table below).
8. **Perfect ribbon:** 200x44, centred over the console, its bottom edge at least 12 px above the console top (7 px after its 3 degree tilt); it never covers the meter.

### Layout (per device)
The surface is one console plus a thin top row over the 3D world (the world is the stage; we do not draw a second stage).
```
 750x323 usable            +--------------------------------------------------+
 [Leave]    ( o o  Round 2 >>>  o o )                              [Report]     y 8..52
                  world: the two avatars, lock pips over heads                  y 52..185
 +-------------------------- console (726x130, y 185..315) ----------------------+
 | . . . . . . . . . . . . . . . . . . . .   (20 clock bulbs)                    |
 | (lock) [=====|  gold band  |=====>needle] (lock)   (cyan you / magenta them)  |
 | [          STOP  (coral candy pad, 704x48)                              ]     |
 +--------------------------------------------------------------------------------+
```
- **Phone landscape 750x381 (323 usable, binding):** as drawn. Console 726x130, y 185 to 315. Avatar zone 133 px. Platforms: no thumb stick or jump shown during a battle (see "Open").
- **Phone portrait 401x778 (720 usable):** top row Leave and Report (y 8); score pill on its own row (y 60 to 104); console 377x170 at y 542 to 712; the pad is 88 high (a big thumb target); avatars drawn larger (up to 210 high).
- **Tablet 1375x1032 and 1032x1375:** UI scale 1.25, so the console is 726 design px = 907 px wide, centred; Leave and Report keep the corners. Tablet landscape design area 1100x779, tablet portrait 826x1054. Nothing sparse: the avatars grow to 230 / 210 design px, the console keeps its proportions.
- **One decision per state:** the single thing the child may do now.

| State | Decision (one) | What the console shows | The scoreboard shows |
| --- | --- | --- | --- |
| Waiting (intro, entrance, 1.5 s or 5 s first time) | none (watch); the first full intro offers "Skip" in the pad slot (secondary, 704x48) | console dimmed to 55 percent, meter at rest, locked pad, the three start lamps unlit | 0-0, "Round 1", chevrons 1 of 3 |
| Ready (0.8 s get-ready, then back to ready 0.6 s) | none (be ready) | three Peach lamps light one by one on the bulb strip (green = sweep starts); needle rests at the left end; pad greyed with a lock | pips, "Round N", N chevrons (speed tier) |
| Sweep | **Stop** (anywhere in the console) | needle racing; 20-bulb fuse draining left; band and core lit; opponent lamp lit if they locked | unchanged |
| Locked (you tapped) | none (wait for the reveal, at most 3 s, usually 0.4 s) | needle becomes a cyan pin on the top half, pad turns green "Locked", your lamp lights, bulbs freeze | unchanged |
| Round result (1.6 s) | none (auto) | pins of both players (you top, them bottom), two plates with the off numbers; winner plate gold with a star; "Missed" in the plate if no stop | the new pip pops in; "Perfect" ribbon above the console when either stop is within 3 points |
| Match result | **Rematch** (primary) or Done | result tray: trophy and "You win!" / shield and "Good match" / "Draw", the aura line, the set chip, the goal bar, Rematch and Done | final pips; Leave is gone (Done replaces it); Report stays against real players |

### Layout map (phone landscape 750x323 usable; the other devices use the same parents with the numbers in "Numbers that must hold")
| Region | Anchor | Size | Parent | Gap to neighbours | Built with |
| --- | --- | --- | --- | --- | --- |
| Top row | top, full width | 44 high, y 8 | ScreenGui | 8 above the world | UIPadding 12 |
| Leave | top-left | 112x44 | top row | 94 to the pill | `UI.chunkyButton` quiet |
| Score pill | top-centre (AnchorPoint 0.5) | about 314x44 | top row | 94 to each button | UIListLayout horizontal, padding 8; sockets 28 |
| Report | top-right | 112x44 | top row | 94 | `UI.chunkyButton` quiet |
| World | between | 133 high | none (3D) | n/a | camera shot keeps avatars here |
| Console | bottom-centre | 726x130, bottom 8 | ScreenGui | 133 above | Frame + UICorner + UIStroke + trim |
| Bulb strip | console top | 704x12, y 8 | console | 4 to the track | 20 Frames, UIListLayout |
| Lamp (you), lamp (them) | console left, right | 36x36 | console | 6 to the track | Frame + drawn lock icon |
| Track | console centre | 620x36 | console | 8 to the pad | Frame, clips; band, core, ticks, centre line, needle or pins inside (parts of one art object) |
| Stop pad | console bottom | 704x48 | console | 8 to the edge | `UI.chunkyButton` primary |
| Result plates (replace the pad) | console bottom | 2 x 348x48, 8 apart | console | 8 | UIListLayout |
| Result tray (replaces bulbs, track, pad) | console | plaque 220 / aura 300 / buttons 168, 8 apart | console | 8 | UIListLayout horizontal |

**Intended overlaps (named layers):** (1) the needle, pins, band, core, ticks and centre line sit inside the track (parts of one art object; `IntendedOverlap = "meter art"`); (2) the Perfect ribbon over the world, not over any UI (no overlap with the console); (3) on the gear panel the tick badge on a set tile's corner (`IntendedOverlap = "set complete badge"`) and the tilted title tab over the panel edge (`"tab"`). No other overlap.
**No-overlap check (arithmetic):** L top row: Leave 12 to 124, pill about 218 to 532, Report 626 to 738: gaps 94 (min 8) pass. L vertical: row 8 to 52, console 185 to 315: pass. Console inner: bulbs 8 to 20, track 24 to 60, pad 68 to 116, edge 124: gaps 4, 8, 8 pass. Horizontal: lamp 8 to 44, track 50 to 670, lamp 676 to 712, inner width 720: gaps 6, 6, 8 pass. P: Leave and Report 8 to 52, pill 60 to 104, console 542 to 712: pass. Tablets: same design numbers at 1.25, so the same gaps. States animating (sweep, results, ribbon) change only the contents of the track, plates or ribbon: no region changes size.

### Spacing and centring
Margins 12 at the screen edges and 8 around the console, the 8/4 gaps inside it; the pill and the console are centred on the screen's x axis (measured centre within 1 px); the lamps are symmetric about the track (6 px each side); the track's centre line is on the console's centre; the two plates split the pad width equally; in the tray the plaque, aura line and buttons are vertically centred in a 108 px inner height. Balance: the console is the weight at the bottom, the pill the counterweight at the top, the world open between; I cut the opponent name box and the round caption sentence to keep the top calm.

### States (beyond the table above)
- **Error / stale:** a missed or late stop is not an error: the plate says "Missed". If the server rejects a stop (rare), the pad returns to live (it was not spent) with no message.
- **Wash (equal numbers, or both miss):** both plates dim, ribbon "Again", no pip, the round replays at the same speed (the chevrons do not advance).
- **Forfeit by the other player:** result tray with the shield, "They left", Done only, no aura line (no base, no take).
- **Loading:** Rematch pressed -> "Waiting..." on the same button, secondary look, disabled. The opponent's yes lights their lamp green with a tick.
- **Disabled Stop:** locked, not greyed: a Peach hazard stripe over a violet face, a Peach padlock, a thick lip, no tap response, in waiting and ready; the three Peach start lamps above the track are the reason (unlit in waiting, lighting one by one in ready).
- **Large numbers:** the aura line shows `120` as `1,200` style from `UI.formatNumber`; at 123,456 it shortens to 123K; Kept never shrinks under 20 px.
- **Long names** live on world plates (not counted, not in the HUD).

### Dismissal
Mid-match screen: **no X** (exception: a mid-match screen, exit = the labelled Leave button, one press, no confirmation, as today). Result tray: the labelled Done button is the exit (exception: in-card labelled button). Report sheet (`Mog.openReport`) keeps its own X via `UI.closeButton`. **Battle gear panel:** `UI.closeButton`, 44 px, top-right (`CloseLayout.Inset` 4); the tab is at most `CloseLayout.headerWidth` wide.

### Feedback map
| Trigger | Visual | Sound (`Sfx`) | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Ready lamps | three Peach lamps light 0.27 s apart | `ClashTick` x3 (new, soft) | none else | same (colour only) |
| Sweep starts | lamps off, fuse bulbs on, pad turns coral | `ClashGo` (new) | pad lights in 0.1 s | instant |
| Needle crosses centre | none (no motion except the needle) | `ClashTick` very soft | n/a | same |
| Press Stop (anywhere in console) | needle stamps into your pin, pad goes green "Locked", your lamp lights | `ClashLock` (new) | pad squash 0.94 over 0.08 s, answer inside 0.1 s | no squash, instant colour |
| Opponent locks | their lamp lights magenta; world lock pip pops over their head | `ClashLock` at lower volume | lamp 0.1 s | instant |
| Last 5 bulbs | bulbs turn Coral | none | no blinking (3 Hz flash limit) | same |
| Reveal | their pin drops in (0.2 s), both numbers show, winner plate glows gold, pip fills | `Point` | winner plate pop 0.25 s Back Out; pip pop 0.25 s | no pop; colour and star stay |
| Perfect | gold "Perfect" ribbon over the console, 8 star shards | `ClashPerfect` (new) | ribbon pop 0.25 s, shards 0.4 s | ribbon appears without motion, no shards |
| Missed or wash | "Missed" / "Again" in the plate or ribbon, plates dim | `BrickPop` soft | none | same |
| Match end | trophy or shield pops, aura number counts up 0.4 s, set chip pops 0.3 s later | `LevelUp` if a title rung is passed, else `Collect` | count-up 0.4 s, pops 0.25 s | final numbers at once |
| Press Rematch | label "Waiting...", disabled look | `BrickPop` | pop 0.94 | instant |
| Open gear panel | panel scale 0.15 s Quad Out | `BrickPop` | 0.15 s | instant |
Idle: nothing animates (the needle only during a sweep; no pulsing pad, no looping glow). Tweens are cancelled when the screen closes. Every sound uses an id from Pro Sound Effects or Daily Sounds only; `ClashTick`, `ClashGo`, `ClashLock`, `ClashPerfect` are new names for the main session to wire.

### Reward moment
Anticipation: the 0.4 s of both pins dropping in, the plates showing two numbers before the winner lights. Payoff: the winner plate glows gold with a star, the pip fills, a Perfect gets a ribbon. At the match end: "+5" (aura icon, count-up), the set chip beside it ("+1.2" with the set's drawn icon, only when a complete set was worn), then the **next goal**: a gold progress bar to the next title with "12 to go". Proportionate: no confetti on the screen (the world has the confetti and the cannon). Never inflated and never red: the loser sees a shield and "Kept 120", the set bonus still shows if earned. Tournament placings (fixed 25/15/10) use the same tray with a trophy and the placing; Rematch is hidden.

### Copy (exact strings)
Leave, Report, Skip, Waiting..., Round 1 / Round 2 / Round 3 (the number is a numeral), Stop, Locked, Perfect, Missed, Again, You win!, Good match, Draw, They left, Kept 120 (number varies), +5 (varies), +1.2 (set bonus, varies), 12 to go (varies), Rematch, Done, Battle gear (panel title), Round 1, Round 2, Round 3, Finisher (slot labels), Wear, Worn, the set's own name (e.g. "Snack Attack"), "2/3" (set progress), "+25%". The Report sheet keeps its preset reasons. No other words.

### Text budget
| Surface (state, 750x381) | Words visible (no names, numbers) | Limit | What replaced the rest with a picture |
| --- | --- | --- | --- |
| Waiting | Leave, Report, Round, Stop = 4 (Skip +1) | 20 | the VS sign is a world sign, not counted |
| Ready, Sweep | 4 | 20 | clock = bulbs; target = gold band; who is winning = pips |
| Locked | Leave, Report, Round, Locked = 4 | 20 | lamp and pin |
| Round result | 3 to 5 (Leave, Report, Round, + Perfect / Missed / Again) | 20 | two numbers, a star, pins |
| Match result | Report, Round, You win!, Rematch, Done, Kept (loss), to go = at most 9 | 20 | trophy, shield, aura icon, set icon, bar |
| Battle gear panel | Battle gear, Round x3, Finisher, set name (2), Wear = 9 | 20 | eight set icons with "2/3" instead of eight names; crowd strip = icons only |
The mockup frame corner shows the live word count of each frame.

### Immersion
Hero visual: the timing tube (a dark glass tube with a gold sweet spot, tick marks, a glowing needle, magenta cabinet trim, marquee bulbs on top, candy Stop pad under it) - a cabinet control deck, not a web form. Information in the world first: both avatars, the lock pips over their heads, the Perfect sign (MogSigns plate) and the crowd or ring neon pulse; the HUD adds only what the eyes need on the meter (Perfect ribbon is the same fact for the player whose eyes are on the console; spectators see the world sign). Only the needle moves during a sweep. Cover-the-words test: lamps say wait, the gold band says aim, the needle says now, a lit pad says tap, pips say who leads, a gold plate says who won, the star says best. Arcade materials: neon trim, bulbs, candy lips, glass tube, ticket-star pips.

### Checks
- **Accessibility:** colour is never the only signal (you = cyan diamond on the top half, them = magenta disc on the bottom half, winner = gold plate with a star, lock = lamp with a closed padlock); contrast at least 4.5:1 for text on the console (cream on Ink, white on coral/violet/green with the dark outline); a reduced-motion version of every animation (map above); no flashing over 3 Hz; sound is an extra, every sound cue has a picture. Text at least 16 px, taps at least 44 px.
- **No chat:** every cue works without chat (lamp, ribbon, plate, pips); Report uses presets only; no free text on this screen.
- **Ethics (`player-motivation`):** no loss framing (loser sees Kept, never a red minus); no countdown pressure on paid items (the fuse is the game's own 3 s window, not a sale); no purchase prompt, price or wheel link on this screen or the gear panel (silhouettes only for missing set pieces, no hint where to get them); cosmetics change how a stop is celebrated, never how it is scored (D1 = A); next goal shown as progress, not as a streak; sets are Common and Rare only.
- **Rubric U1 to U12:** U1 pass (lamps, band, needle, one Stop). U2 pass (one coral pad; Leave and Report quiet; Done secondary). U3 pass (every button has a word: Stop, Leave, Report, Skip, Rematch, Done, Wear). U4 pass (whole console is the target; thumb reach: the pad is bottom-centre; touch jump and thumbstick are out of play, see Open). U5 pass (nothing hidden: 133 px of world, console clear). U6 pass (feedback map, under 0.1 s). U7 pass (wash, missed, forfeit, waiting, large numbers). U8 pass (Leave in every beat; Done after; X on the gear panel; gamepad: A = Stop, B = Leave, Space on keyboard). U9 pass (a handful of words, 8 at most). U10 pass (48 px aura number). U11 pass (set bonus shown as +25% on the set, the result shows what was earned). U12 pass (Leave is a one-press forfeit by design: documented in the How-to, as today).
- **Rubric S1 to S8:** S1 tokens only (new colours: none; Peach is a palette token). S2 kit parts (`UI.chunkyButton`, `UI.pill`, `UI.closeButton`, `UI.panel`, `UI.icon`; the console and track are new arcade parts built from Frames). S3 matched with `ui-window-family.html` (title tab, X, cards, tile) and `docs/ui/arcade-game-style.md` sections 2 and 6 at the same devices. S4 no emoji, no glyphs, drawn icons only. S5 neon arcade feel (trim, bulbs, tube). S6 `Sfx` names and press pop. S7 contrast. S8 an art director would ship the console; the world avatars in the mockup are stand-ins for the 3D scene.

### Beat the standard (what ours does better)
A swing meter shows where you stopped; ours also shows **how far, as a number**, against the opponent's number, so "closer wins" is learnt in one round without a sentence. The lock lamp is a social cue with no chat. The fuse of bulbs is a clock that is a picture and never a number. Rated L; to be confirmed against a fetched benchmark if Daniel wants one.

### Quality score (1 to 5)
1 Clarity **4**. 2 Feedback **4**. 3 Reward moments **4**. 4 Visual appeal and consistency **4**. 5 Motivation without manipulation **5**. 6 Mobile and access **4** (the perfect core is only 7 px wide in portrait, drawn true to scale; the needle centre is what counts). 7 Polish and cost **4** (about 60 Frames per console, one tween at a time). 8 Immersion **4**. 9 Text load **5** (at most 9 words). 10 Fun **4**. Nothing under 4. The mockup is unrendered by me, so lines 4 and 6 stay provisional until the contact sheet and `ui-reviewer` confirm centring and the check line.
Why a 10-year-old taps it: a glowing puck races past a gold sweet spot, a Perfect pops a star ribbon, the match lasts 20 seconds so "one more" is free, and the best gear shows off in the world while the button stays fair.

### New tokens and components (the main session adds them; never inline)
- `src/shared/ClashLayout.luau` (pure, with `clashlayout.spec`): `consoleWidth`, `consoleHeight`, `trackWidth`, `halfTravel`, `pointToPx`, `bandWidth`, `coreWidth`, `bulbsLit`, `stacked`, `padHeight`, top-row positions; the numbers above.
- `src/client/ClashMeter.luau` (spec names it): the console, track, needle, pins, bulbs, lamps, pad, plates and tray; draws `x(workspace:GetServerTimeNow() - sweepAt)`.
- `Config.UIKit.Clash`: `ConsoleMax = 726`, `ConsoleBottom = 8`, `TrackHeight = 36`, `NeedleWidth = 10`, `Bulbs = 20`, `PadWide = 48`, `PadTall = 88`, `TopButton = Vector2(112, 44)`, `LampSize = 36`.
- `DrawnIcons` additions (20 grid, outlined): `lock` (open and closed), `stop` (octagon with bar), `pinDiamond`, `pinDisc`, `chevron`, `crowd`; set icons `cup`, `ticket`, `cassette`, `rocket`, `sun`, `moon`, `pinball` (`pizza` exists in the window family set; `door`/`leave`, `flag`, `star`, `tick`, `trophy`, `shield`, `aura`, `hat`, `back`, `paw`, `plus` reused or added by the same rule). Each fills at least 60 percent of its square, stroke at least 0.09, bold marks at least 0.2, per `iconweight.spec`.
- `Sfx`: `ClashTick`, `ClashGo`, `ClashLock`, `ClashPerfect` (Pro Sound Effects or Daily Sounds only).
- No new colours (Peach is `VenuePalette.Peach`).

### Battle gear panel (Customize / Battle)
**Player goal:** see what shows off in a battle, and what a set is worth, in five seconds. Hero: the four flourish slots (cartridge cards with rarity edge) and the eight set icons.
- **Layout (750x381):** `UI.panel` 690x284, title tab "Battle gear", X top-right. Left column 296 wide: a 2x2 grid of slot cards 144x66 ("Round 1", "Round 2", "Round 3", "Finisher"; art 48 left, label right, rarity colour as the bottom edge; empty slot = dashed frame and plus, the free default plays), under it a 56 px crowd strip: the crowd icon and four small kind icons (emote, hat, back, pet) lit when worn (3 lit = "cheer + sign wave" as designed; shows variety without words). Right column 352 wide: a 4x2 grid of set tiles 82x68 (set icon 34, "2/3" 16 px; the selected tile gold-lit and tilted 2 degrees; a green tick sticker on a worn complete set), under it a 44 px detail card: set name, the three pieces (hat, back, pet) lit or silhouette, and one **Wear** button 84x44 (or the "+25%" chip and a green **Worn** when complete and worn). 12 px gap between columns, 8 inside grids, 12 panel padding. Portrait stacks the columns (slots 165 wide, set tiles 78); tablet caps at 720.
- **States:** default (Snack Attack 2/3, two pieces lit, Wear enabled), complete (Ticket Rush 3/3 worn, bonus chip lit, Worn disabled with a tick), empty slot, 0/3 set (all silhouettes, Wear disabled with no hint where to get pieces).
- **Words:** 9 (budget 20). **Dismissal:** `UI.closeButton`. **Ethics:** no price, no wheel link, no "limited"; the bonus shows as "+25%" with the aura icon only on a complete set.
- **Taps:** slot cards open the existing emote picker (a full slot card is 144x66, above 44); set tiles select (82x68); Wear 84x44.

### Acceptance criteria
- [ ] The Stop target is the whole console, at least 44 px on all four devices, and the pad is 48 (wide) or 88 (tall) high; Stop answers (needle stamped, lamp lit, pad green) within 0.1 s.
- [ ] Every state in the table shows one decision at most, a clock (bulbs) in sweep, and the round score (pips) at all times; text at least 16 px.
- [ ] The opponent's lock shows only as a lamp and a world pip, never a position; the Perfect ribbon appears for either player's perfect.
- [ ] Meter numbers hold on 750x381, 401x778, 1375x1032, 1032x1375 (`clashlayout.spec`); needle drawn from server time.
- [ ] Match result shows gained, kept, set bonus and the goal bar; never red; Rematch primary, Done secondary; Leave gone, Report present vs real players only.
- [ ] Reduced motion: no tween, shake, particle or count-up; colour and numbers still change.
- [ ] Gear panel: four slots, eight sets with "n/3", X at 44 px top-right, at most 20 words.
- [ ] `overlap-audit.luau` and `measure-ui.luau` pass every state on all four devices; the built screen matches the mockup render difference by difference.

### Open (for the main session and Daniel)
1. **Spec conflict, information leak (important):** the sweep phase is public, so the **moment** the opponent's lock lamp lights tells you where they stopped (a lock at 0.52 s on a 1.0 s half period means they were about 4 points off). Spec D "no information leaks" is not quite true. Options: (a) keep the lamp but light it quantised to the next 0.5 s centre-crossing; (b) light the opponent's lamp only after you have locked or the window has closed (the lamp then adds drama, no leak); (c) accept it. I recommend (b); the mockup sweep frame follows the spec (lamp lit while you still sweep) and changes by one condition if (b) wins.
2. **Touch controls during a battle:** I found no code in `MogCutscene.luau` that hides the default jump button and thumbstick. A bottom-wide console collides with the jump corner; the builder must disable touch controls during a battle (or confirm the seat does) before this layout ships.
3. **Skip pill:** today it sits top-right with Report. I propose it takes the Stop pad's slot (secondary, 704x48) while an intro or end count runs, so the top row stays three items and the pill never collides (a 112 px Skip beside Report would overlap the score pill at 750 wide). The mockup does not draw this variant.
4. **Set bonus display:** the bonus is 25 percent of a base of 5 or 3 or 2, so it shows decimals ("+1.2", "+0.5"); I show one decimal, rounded down. Needs an `AuraRules` display rule.
5. **Wear button** needs a batch equip (three existing equip calls in one tap); it is the one addition I recommend for the collect loop, and can be dropped.
6. **Perfect for the loser:** shown (ribbon fires for either stop within 3 points), per the spec's relatedness fix. With `PerksLive = false` the window is exactly 3.
7. Mockup avatars, the arena and the sounds are stand-ins; the 3D scene and the new `Sfx` ids are not designed here.

### Mockup judge round 2 changes (R-0043)
The back-wall sign behind the avatars (an empty bar in a magenta outline, a mockup stand-in with no function) is removed; the spotlights start under the top row. Result plates, the console and the track meter get the button bevel (gloss, inner rim, thick lip); the lock lamps get a rim and gloss; the locked Stop reads as wait (Peach stripe and padlock); the match result plaque title is demoted so the aura number is the hero (the duplicate shield in the Kept line is removed); the gear panel's set detail row is 54 high so the 44 px Wear button sits inside it. No copy, token, size or decision changed. Detail: `docs/reviews/aura-timing-clash-mockup-judge.md`.
