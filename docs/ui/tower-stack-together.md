## UI brief: Tower Stack Together (game screen, 2-player co-op)
Card: `docs/cards/coop-games.md` section 3 (R-0073, T7 game) with `docs/cards/coop-shared.md` · Trends brief: current (review by 2026-12-31) · Mockup: `docs/ui/tower-stack-together.html` (not rendered by the designer: no browser tool; the main session renders it to `docs/ui/tower-stack-together-mockup-<device>.png`)
Read: `Games/MoleMallet.luau` and `docs/ui/mole-mallet.md` (frame), `Config.ArcadeHud` (AP, Bar, LeaveKey, Jump, Thumb, PadKey, Band, RingBulbs, TextSize, IntroW/H), `VenuePalette` RetroCorner (Sun, Orange, Plum, Carpet, Rosewood). Not read in full (token care): `GameShell.luau`, `ArcadeShell`, `Games/SnackDrop.luau`.

**Token plan** (frontend-design pass). Colour: Ink `#0b0914` backdrop, Carpet `#120e22` plates, Plum `#362242` active, Rosewood `#7c545a` tower blocks, Sun `#ffd23c` the DROP face and every swinging block (RetroCorner accent). Player colours: you = Orange, partner = Cyan (thin lights and trim only, never a surface). Danger = Magenta, hatched. Type: the Arcade font at one size (24 at AP 3), hard 1 AP shadow. Layout: a tall field in the centre, two calm columns, one strip. Principle: the tower is the hero; the turn is told by light (ring, tab, pad) and never by blame. Review of the plan: the first idea was a ring-only turn cue; it fails when the partner screen is not looked at, so the pad now also changes face (DROP or WAIT) and the tab gets a pointer. Boldness is spent in one place: the wobble gauge.

**Player goal & moment** — Two friends, 9 to 15, on phones. In one second: a block swings, tap to drop it on the tower. Next 10 seconds: land 2 or 3 blocks and learn whose turn it is. One primary action: DROP (the pad, or a tap anywhere on the field).

**Trend & benchmark** (L = from memory, not searched; `market-researcher` can upgrade)
- Swing-and-drop stackers (L): one-tap, a perfect drop gives a bonus and a chime. We keep it, and a perfect drop grows the block back (spec).
- Turn-based party games (L): a coloured frame and avatar highlight show the active player. We use a bulb ring, a tab pointer and a pad that says WAIT, so it reads with no words and without looking at the other player.
- Co-op tension meters (L): a stability bar that fills. Ours is a stepped 12-segment gauge with a fixed warning band, a recovery rule and no timer.
Ours is better because it is one pixel grid, the swing shows a dotted landing guide (fair), the tower shows both players' colours on every floor, and the fail state never names a person.
Reference patterns (`docs/ui/references/README.md`): the pixel arcade frame of Snack Drop and the cabinet with a status strip on top of `thin-ice-arcade-ui.jpg`; the intro card of Mole Mallet (three picture cells and one START).

**Sibling table** (neighbours on this surface; sizes at AP 3, phone sideways)
| Element | Size WxH | Label | Icon | Outline | Source |
|---|---|---|---|---|---|
| Leave key tab (shell) | 48 tab, 42 key | none | door key | 1 AP ink | `ArcadeHud.LeaveTab` |
| YOU / partner tab | 162x33, y 3 | name, 24 px | 6 AP head, 1 AP outline | 1 AP ink, 1 AP purple top rim | new, `Key` 33 tall |
| FLOORS plate | 180x33, y 3 | word + number, one size | none | same | new |
| Wobble gauge plate | 102x260 | none | sway tower icon | 1 AP ink, purple rim | new |
| Ticket plate | 114x54 | none | ticket, 10 pips | same | as Mole Mallet ticket plaque |
| DROP pad | 111x84 | one word | block arrow | 1 AP ink, rim, lip | `ArcadeHud.PadKey` 111x84 |
| Jump (system) | 70, right 25, bottom 20 | JUMP | - | - | `ArcadeHud.Jump` |
Differences: the three strip items are all 33 tall and share the baseline (y 3). The ticket plate is 114 wide like the Mole Mallet plaques; it has no word, so it is shorter than the 60 px word plaques. The DROP pad is the one `PadKey` size (111x84), not the 105x60 move pad, because it is the main action and must be 72 or more.

**Numbers that must hold** (put them in a pure `Shared/TowerStackLayout` so a Lune spec can assert them)
1. DROP pad at least 72 px on the short side: 84 (AP 3), 84 (AP 4, 216 wide), 168 (AP 6, 222 wide). The whole field (240x260, 264x380, 480x720) also drops. Result and intro buttons 150x72 or larger.
2. Field centred: x centre = screen width / 2 within 1 px (375, 200.5, 687.5); sideways field y 51 to 311 (centred in the space under the 39 px strip, 12 px above and below).
3. Nothing in the jump keep-out (sideways x 646 to 734, y 224 to 312) or the stick keep-out (x 20 to 112, y 221 to 313): pad ends x 630, y 198 (gaps 16 and 26); gauge starts x 129 (gap 17). Upright: nothing below y 600 (keep-out starts 618). Tablet: gauge x 243.5 (stick keep-out ends 224), pad right 1197.5 and bottom 460 (jump keep-out starts y 755).
4. Strip items 33 tall (66 at AP 6, 44 upright), tabs at y 3 (6, 4) so words share one baseline; YOU tab x 57 to 219 and partner tab x 531 to 693 are mirrored about 375 within 1 px; FLOORS centred at 375.
5. Gauge: 12 segments, zones 1-7 lime, 8-10 Sun, 11-12 Magenta hatched; the zone edges carry cream tick marks (colour is not the only signal). Segment height at least 12 px (sideways). The red zone never has a timer: a topple needs a drop that lifts the gauge past 12; a perfect drop lowers it by 3 segments.
6. Words in play: 4 (YOU, FLOORS, DROP or WAIT, plus a name); one text size (24 at AP 3, 32 at AP 4, 48 at AP 6, Arcade font, 16 px floor). Gaps between regions at least 9 px (one AP multiple).
7. Turn cue appears three ways and each is measurable: ring bulbs lit in the turn colour (12 bulbs, `ArcadeHud.RingBulbs`), tab pointer under the active tab, pad face DROP (Sun) or WAIT (Plum, three dots).

**Layout** — Each player sees themself as YOU on the left, the partner on the right, orange and cyan on both screens.
- Phone sideways 750x381 (323 usable, binding): strip 0 to 39: Leave 0 to 48, YOU 57 to 219, FLOORS 285 to 465, partner 531 to 693 (all y 3 to 36). Field 240x260 at (255, 51). Left: gauge plate 102x260 at (129, 51), tube 36 wide centred. Right column at x 519: ticket plate 114x54 at y 51 to 105; DROP pad 111x84 at y 114 to 198. Bottom left (stick) and bottom right (jump) are empty on purpose.
- Phone upright 401x778 (720): strip 52 (Leave 64; tabs 155 wide at x 73 and 237, 4 letter names); FLOORS plate 240x48 at y 61 to 109 centred; field 264x380 at (68.5, 118); gauge column 44 wide at x 12; ticket column 44 wide at x 345 (icon, number, 10 vertical pips); DROP pad 216x84 at (92.5, 516). y 600 to 720 stays free for thumbs.
- Tablet 1375x974 usable: AP 6. Strip 78; tabs 324 wide at x 114 and 937 (7 letter names); FLOORS 360x66 centred. Field 480x720 at (447.5, 166). Gauge plate 156x720 at x 243.5; ticket plate 228x108 at (975.5, 166); DROP pad 222x168 at y 292.
Hierarchy: field first, pad second, gauge third, the rest quiet. The one primary action is DROP.

**Layout map** — regions: strip (full width, parent stage) · Leave tab · YOU tab · FLOORS plate · partner tab · field (centred, parent stage; hosts tower, swing block, landing guide) · ring (12 bulbs, a 3 AP square frame outside the field) · gauge plate · ticket plate · DROP pad · card (intro, waiting, result). Built with `UIListLayout` (plate contents, intro cells), `UIPadding`, `UIAspectRatioConstraint` on the field; strip items sit in a horizontal list with fixed AP sizes; the field is the only free-drawn region (blocks are placed by the sim). Minimum gap between neighbours 9 px (3 AP).
Intended overlaps: (1) intro, waiting and result card over the field: `IntendedOverlap = "card over field"`; (2) "+1", "PERFECT" callout on the field: `"score pop"`; (3) tab pointer under the active tab, 1 AP below it: `"turn pointer"`; (4) the ring bulbs sit on the field edge: `"turn ring"` (part of one art object); (5) key letter hint on the DROP pad, keyboard only: `"key hint"`. Otherwise none.
No-overlap check: sideways field right 495 vs ticket left 519 (24); gauge right 231 vs field left 255 (24); strip bottom 39 vs field top 51 (12), ring top 48 (9); YOU right 219 vs FLOORS left 285 (66); pad right 630 vs jump keep-out 646 (16); pad bottom 198 vs 224 (26); gauge left 129 vs stick keep-out right 112 (17). Upright: FLOORS bottom 109 vs field top 118 (9); gauge right 56 vs field left 68.5 (12.5); pad top 516 vs field bottom 498 (18); pad bottom 600 vs keep-out 618 (18). Tablet: gauge right 399.5 vs field 447.5 (48); stick keep-out right 224 vs gauge left 243.5 (19.5); pad bottom 460 vs jump keep-out top 755.

**Spacing and centring** — Gaps: 3 AP inside plates; 6 AP between plates and strip rows; 8 AP (24 px) between field and the side columns (sideways); equal columns about the field (left gauge 129 to 231, right plates 519 to 633: 24 px each side). The empty left column part (48 to 129) is the cabinet side with the 2 AP dot pattern only; the Leave tab and stick sit there. Cut: no partner portrait, no timer, no chat. Container and content centres equal (x and y) for the field and for every card.

**States** (all in the mockup)
- Waiting for partner: card, two seats (yours lit, partner dashed cyan with "?"), "Waiting for a friend", PRACTICE (secondary, 150x72). The Leave key stays the exit. When the partner sits, the card swaps to the intro.
- Intro (2 players): three picture cells (TURNS: two heads, DROP: arrow, STACK: blocks), START.
- Practice intro: same cells plus the shared soft line (C7), START. In play the partner tab is a dashed cyan "SOLO" tab and no turn passes: every drop is yours; the ring and pad stay on YOUR colour.
- Play, your turn: orange ring chases, orange pointer under YOU, pad Sun DROP, the swinging block has an orange top edge.
- Play, partner turn: cyan ring, cyan pointer, pad Plum WAIT with three dots, the swinging block has a cyan edge. Taps do nothing (no buzzer).
- Wobble warning (gauge in the Sun or Magenta band): tower leans 1 AP per few floors; the last 3 bulbs and the red segments step-blink 2 Hz; a Magenta pointer sits on the gauge. No text.
- Perfect drop: block grows back, "PERFECT" starburst 1.0 s, "+1" floor pop, gauge falls 3 segments.
- Topple (round ends): the top 4 blocks tumble in 6 steps; stars over the tower; no red flash. Then the result card.
- Result: "You built 23 floors!" (23 in Sun, large), ticket icon "+2" with count-up, "Next ticket in 7", AGAIN (primary Sun) and LEAVE (quiet). Practice: "+1" instead. Max tickets reached: the goal line is hidden.
- Error or disconnect: the shell banner "Your friend left." and the round ends with the result for the floors built. Disabled: the pad on the partner's turn (WAIT). Loading and empty: none.

**Fair wobble** (rule set; the sim exposes `wobble` 0 to 1 and the client draws it, 12 steps)
- The gauge only moves on a drop, never during a swing: nothing changes under the player's finger.
- A new block enters at the swing centre and eases up to full speed over 0.6 s; speed rises with floors to a cap and stays there.
- A dotted guide shows where the block will land, and the tower sways at most 1 AP, in steps.
- A perfect drop lowers the gauge by 3 segments, so a careful partner can always repair what a rough drop did. The warning band is 8 to 10; only above 12 does the tower topple.
- The gauge belongs to the pair: it never shows who raised it. The tower shows both colours as 1 AP top edges on every landed floor, a mark of work done together.
Tense because the red band blinks and the ring bulbs turn Magenta; fair because it is deterministic, recoverable and never blames.

**Dismissal** — Mid-match: the Leave key (arcade shells use the Leave key, not an X; keyboard X, never Space). Cards: the waiting and intro cards exit with the Leave key; the result card has LEAVE. Exceptions: no X on the field.

**Feedback map** (`Sfx` keys marked new are proposals; Pro Sound Effects or Daily Sounds only)
| Trigger | Visual | Sound | Motion | Reduced motion |
|---|---|---|---|---|
| Tap DROP or the field (your turn) | pad presses 1 AP, block starts to fall at once | `BrickPop` | 0.08 s press | no shift |
| Land | field nudges 3 AP, 3 dust pixels | `StackLand` (new, soft thunk) | 0.12 s | no nudge |
| Chop (overhang) | the overhang piece falls off in 6 steps | `BrickPop` | 0.5 s | piece vanishes |
| Perfect | PERFECT starburst, "+1", gauge -3 | `ComboUp` | 1.0 s | static, no starburst motion |
| Turn passes | bulbs wipe to the next colour in 4 steps, pointer hops, pad changes face | `TurnPing` (new, soft) | 0.3 s | instant swap |
| Wobble warning | red segments and last 3 bulbs blink | tick, one per blink | 2 Hz (under the 3 Hz cap) | static Magenta |
| Tap on partner's turn | pad dips 1 AP | none | 0.08 s | none |
| Topple | top blocks tumble, stars | `StackTopple` (new, soft, no crash) | 0.9 s | blocks vanish |
| Result | ticket pops, number counts up | `TicketCount` | 0.4 s | no count-up |
Every input answers in 0.1 s or less in sight and sound.

**Reward moment** — Anticipation: ten pips fill with every floor (1 ticket per 10 floors, max 6). Payoff: result "+2" counts up in 0.4 s. Next goal: "Next ticket in 7". No countdown on anything paid; the practice ticket counts follow the server (half, rounded down). No loss framing: the result says what you built, never what failed.

**Copy** (exact)
- Play: YOU, partner name, FLOORS, DROP, WAIT. Callouts: PERFECT, +1.
- Waiting: "Waiting for a friend", PRACTICE.
- Intro: TURNS, DROP, STACK, START.
- Practice intro: "Practice: half tickets. Bring a friend for full tickets." (exact, from coop-shared C7), START.
- Result: "You built 23 floors!", "+2", "Next ticket in 7", AGAIN, LEAVE. Practice result: same with the server's number.
- Banner: "Your friend left."
Names are cut to 6 letters sideways, 4 upright, 7 on the tablet (`TextTruncate`).

**Text budget**
| Surface | Words | Limit | Replaced by |
|---|---|---|---|
| Play (sideways) | 4 (YOU, name, FLOORS, DROP) | HUD, arcade 4 | ring, pointer, gauge, pips |
| Waiting card | 5 | 20 | two seats |
| Intro card | 4 | 20 (8 on pictos) | three drawn cells |
| Practice intro | 14 | 20 | cells; the 9-word line is required by C7 |
| Result card | 11 | 20 | ticket icon, big number, pips |
No sentence over 8 words except the required practice line (two sentences of 3 and 6). One text size.

**Immersion** — Hero: the stacked wood tower with a swinging sun-yellow block on a rope under a pixel cabinet bezel, orange and cyan edges on each floor. Mood: RetroCorner (Sun, Plum, Rosewood, Carpet). Moves: the swing (stepped), the ring chase, nothing else idles. The 2 AP dot pattern and a CRT scan line pattern are the only background. Cover-the-words test: passes (two heads, a ring that lights, an arrow pad, a gauge, pips).

**Checks** — Accessibility: text at least 24 px with the Arcade font; contrast cream on Carpet above 7:1; Ink on Sun above 8:1; colour is never the only signal (pointer, WAIT dots, tick marks, hatching). No chat needed. Ethics: pass (no timer on paid items, no loss framing, no blame; practice is stated plainly; no social pressure). Rubric: U1 to U12 pass, with U4 noted: the Leave key hit area is the shell's 45 px (an existing component, not changed here; the field and pad are the real targets at 72 or more); S1 tokens only (build uses `COLORS` mapped to `VenuePalette`); S3 matches `Games/MoleMallet.luau` frame; S5 pass. Rules named: P01 real state in each frame, P06 full frame, P10 each number has a meaning, P11 no large empty band (the bottom corners are empty for thumbs on purpose), P12 glyphs centred in shapes, P15 true claims.

**Quality score** — 1 Clarity 5 · 2 Feedback 4 · 3 Reward 4 · 4 Visual 4 · 5 Motivation 4 · 6 Mobile 4 · 7 Polish 4 · 8 Immersion 4 · 9 Text load 4 · 10 Fun 4. Nothing under 4. Caveats: the mockup was written without a render pass (no browser tool), so the builder and the main session must check the render for spacing before the build; names are cut to 4 letters upright; the monospace stand-in is wider than the Arcade font.

**New tokens/components** — `Config.ArcadeHud.Tuning.TowerStack` (field 80x86.7 AP sideways; gauge 12 segments; zone split 7 and 10; card cell 108x60; button 150x72), `Shared/TowerStackLayout` (pure numbers for the three devices), pixel sprites for blocks, head and tower icon in the screen's `COLORS` table, `Sfx` keys `StackLand`, `StackTopple`, `TurnPing`.

**Open questions for Daniel / game-designer**
1. Does `Sim/TowerStack` expose a `wobble` 0 to 1 and a topple rule? If not, the gauge shows how much of the top block's width is left (same look); the spec only says a miss ends the round.
2. Practice: every turn is yours. Confirm that the pad never reads WAIT in practice.

**Acceptance criteria**
- [ ] DROP pad 72 px or more on 3 devices; the field also drops; the pad changes face on turn change within 0.1 s.
- [ ] Field centred within 1 px; nothing in the jump or stick keep-outs on 3 devices; all gaps 9 px or more.
- [ ] Each player sees whose turn it is in 3 cues (ring, pointer, pad) and with reduced motion.
- [ ] Gauge has no timer; the red band blinks at 2 Hz at most; reduced motion has a static version.
- [ ] Result reads "You built N floors!" and names no player; practice line is the exact C7 string.
- [ ] Words in play 4; one text size; text at least 24 px at AP 3 (16 px floor).

**Mockup** — `docs/ui/tower-stack-together.html`
