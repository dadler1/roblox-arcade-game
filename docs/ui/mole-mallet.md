## UI brief: Mole Mallet (game screen)
Card: `docs/cards/game-mole-mallet.md` (R-0073, T7 game 1) · Trends brief: current (review by 2026-12-31) · Mockup: `docs/ui/mole-mallet.html`
Not read in full (token care): `Games/SnackDrop.luau`, `GameShell.luau` (frame only), `Config.ArcadeHud` (Jump, AP, Bar, LeaveKey, TextSize). Reference patterns: pixel arcade frame of Snack Drop and `thin-ice-arcade-ui.jpg` (cabinet visible, status strip on top, one text size). Build must confirm sizes against `Config.ArcadeHud` and `ArcadeLayout.jumpKeepOut`.

**Player goal & moment** — A 9 to 15 year old taps moles for 45 s. In the first second the picture reads: hat moles pop up, tap them. One action: tap a hole.

**Trend & benchmark** (L = hypothesis, from memory, not searched)
- Whack mechanics in mobile arcades show the hit target as one big cell with a hit-stop and a number pop (L). We do the same, and add a soft dizzy star and squeak so it stays gentle.
- Combo meters that tint when broken (L). Ours turns grey and the number resets; no points are lost.
- Ticket-progress pips (goal gradient). "3 boops to the next ticket" on the result card.
Ours is better because the whole screen is one pixel grid, and every cue works with no words.

**Style (retro rule, `docs/product/preferences/ui.md`, 2026-11-13):** one pixel grid. AP = art pixel (3 phone sideways, 4 phone upright, 6 tablet). No gradients, round shapes or soft shadows. VideoAlley palette: Ink backdrop, Carpet panels, Purple trim, Lime for time and progress, Magenta for the gold mole's hat and Leave, Gold for numbers.

**Sibling table** (neighbours on this surface; sizes at AP 3)
| Element | Size WxH | Label | Icon | Outline | Source |
|---|---|---|---|---|---|
| Leave key tab (existing) | 42 in 48 tab | none (key) | key | 1 AP ink | `Config.ArcadeHud.LeaveKey` |
| Time bar | fills strip, 15 AP tall strip | none (clock-less bar) | 15 segments of 3 s | 1 AP purple | strip `Bar` 39 |
| BOOPS plaque | 114x60 | word then number, same 24 px size | none | 1 AP ink, 1 AP purple top rim | new, `Band.Plate` style |
| COMBO plaque | 114x60 | same | none | same | new |
| Ticket plaque | 114x54 | no word | ticket, 5 pips | same | new |
| Jump button (system) | 70 at right 25, bottom 20 | JUMP | - | - | `Config.ArcadeHud.Jump` |
Differences: ticket plaque is 6 px shorter than the two word plaques (it has no word row; icon 12x8 AP plus pips). Same width, same rim, same text size.

**Numbers that must hold** (testable; put them in a pure `MoleMalletLayout` so a Lune spec can assert them)
1. Hole cell at least 72 px: 78 phone sideways (26 AP), 112 phone upright (28 AP), 168 tablet (28 AP). Hit area is the whole cell, no smaller.
2. Gap between holes 3 AP: 9, 12, 18 px (never under 8). Grid 252 x 252 sideways, 360 x 360 upright, 540 x 540 tablet.
3. Grid centred: x centre = screen width / 2 within 1 px; y centre = middle of the space under the 39 px strip within 1 px (sideways grid top y 55, left x 249, right edge 501).
4. Nothing inside the jump keep-out (x 646 to 734, y 224 to 312 sideways; jump 70 + margin 9): the right plaques end at x 633 and y 178. Gap to keep-out at least 9 px.
5. Words visible in play: 2 (BOOPS, COMBO). One text size (`ArcadeHud.TextSize` 24 at AP 3, scaled by AP). Result card 12 words.
Also: side plaques 18 px (6 AP) from the grid; upright plaques row 3 x 112 wide, 12 gap; bottom 140 px upright and the bottom-left stick area sideways stay empty.

**Layout** (all by construction: UIListLayout or UIGridLayout for the grid; plaques in two list columns)
- Phone sideways 750x381 (323 usable): strip 0 to 39 (Leave tab, time bar). Grid 252 square at (249, 55). Left column: BOOPS at x 117 to 231, y 55 to 115. Right column: COMBO x 519 to 633, y 55 to 115; ticket plaque y 124 to 178. Left bottom stays free for the thumb stick; right bottom for jump.
- Phone upright 401x778 (720 usable): strip 52; plaque row y 64 to 136 (3 x 112 wide, 12 gap); grid 360 square at (20, 152); 140 px below left for thumbs. No second legend row.
- Tablet 1375x974: same as sideways at AP 6: strip 78, grid 540 at (417, 256), plaques 228 wide, 36 from the grid.

**Layout map** — regions: strip (top, full width) · stage backdrop (full) · grid (centred, parent stage, `UIGridLayout` CellSize hole, CellPadding 3 AP) · plaque columns (`UIListLayout`, padding 3 AP vertical) · card (centred over the grid for intro and result).
Intended overlaps: (1) the intro and result card cover the grid: "modal card over the field", `IntendedOverlap = "card over field"`. (2) "+1" and "+3" pops sit on their hole: `IntendedOverlap = "score pop"`. (3) key letter chip in a hole corner (keyboard only, hidden on touch): `IntendedOverlap = "key hint"`. Otherwise none.
No-overlap check: sideways grid right edge 501 vs right plaque left 519 (18); right plaque right 633 vs keep-out 646 (13); plaque bottom 178 vs keep-out top 224 (46); left plaque left 117 vs Leave tab right 48 (69). Upright: plaque bottom 136 vs grid 152 (16); grid bottom 512, free space to 720. Tablet by the same AP rule.

**Spacing and centring** — gaps 3 AP (hole), 6 AP (grid to plaque), 3 AP (plaque to plaque). Container and content centres equal (x and y) for the grid; sideways columns are mirrored about x 375. Cut: no legend and no name box. Calm sides: the cabinet bezel (2 AP purple) and a 2 AP dot pattern only.

**States**
- Idle (play): 3 to 4 moles up; time bar full; BOOPS 0, COMBO x1.
- Intro (before round): card with 3 picture cells (mole BOOP, gold mole x3, cat SHH) and one START button. Holes empty and still. 3-2-1 is a big pixel digit over the grid (max 64 px, one allowed).
- Hit: mole shows swirl eyes and 3 stars, sinks, "+1" pops. Boop count and combo tick up.
- Gold: "+3" in white, sparkles on the gold mole.
- Cat tapped: cat stays asleep (zzz), combo number goes grey and resets to x1; no points lost, no red, no buzzer.
- Result: "You booped 27 moles!", ticket icon and "+5", "3 boops to the next ticket", AGAIN (coral) and LEAVE (quiet).
- Error or disconnect: use the shell's existing banner. Empty and disabled: none (no pause, no shop).

**Dismissal** — Mid-match: the Leave key top-left is the exit (exception: arcade shells use the Leave key, not an X). Result card: LEAVE button labelled; it is the exit.

**Feedback map** (Sfx keys are proposals; the builder maps them in `Sfx.luau`, Pro Sound Effects or Daily Sounds only)
| Trigger | Visual | Sound | Motion | Reduced motion |
|---|---|---|---|---|
| Tap a hole (any) | cell presses down 1 AP, in 0.1 s or less | `BrickPop` | 0.08 s | no shift |
| Boop mole | swirl eyes, stars, "+1" rises 8 AP | `MoleSqueak` (new) | stars spin in 4 steps, 0.4 s | stars static, pop appears and fades |
| Gold mole | "+3", white sparkles | `MoleGold` (new, bright squeak) | 0.5 s | static |
| Combo up (every 3) | number steps up, gold flash 2 frames | `ComboUp` | 0.2 s | no flash |
| Cat | cat stays; combo grey; zzz | `CatPurr` (new, soft) | 0.3 s | none |
| Miss (empty hole) | nothing (no penalty) | none | none | none |
| Last 5 s | last time segments blink | tick | 2 Hz | static |
| Result | ticket icon pops in, number counts up 0.4 s | `TicketCount` or existing result sound | 0.25 s | no count-up |
Moles never get hit hard: no thud, no flash, no knock-back. They squeak, dizzy-spin and pop back down.

**Reward moment** — Anticipation: ticket plaque pips fill during play (1 pip per boop; full means +1 ticket). Payoff: result "+5" count-up, 0.4 s. Next goal: "3 boops to the next ticket". Proportionate; no loss framing, no countdown on anything paid.

**Copy** (exact)
- Play: BOOPS, COMBO (numbers: 17, x3). Intro: BOOP, x3, SHH, START. Result: "You booped 27 moles!", "+5", "3 boops to the next ticket", AGAIN, LEAVE.

**Text budget**
| Surface | Words | Limit | Replaced by |
|---|---|---|---|
| Play (any device) | 2 | 0 (HUD) / 20 panel | time bar, ticket pips, sprites |
| Intro card | 4 | 20 | three drawn cells |
| Result card | 12 | 20 | ticket icon, big number |
No sentence over 8 words (longest: 6). One text size.

**Immersion** — Hero: the 3x3 mound board with chunky pixel moles (hard hats, gold mole with magenta hat, sleepy cat). Cabinet bezel around the field. Moves: moles rise and duck in 3 or 4 steps (stepped, not smooth); nothing idle animates except moles. Cover-the-words test: passes (moles, ticket, pips, bar).

**Checks** — Accessibility: text at least 24 px with the Arcade font (16 floor); contrast cream on Carpet above 7:1; colour is never the only signal (gold mole has a hat and sparkle, cat has a different shape and zzz). No chat needed. Ethics: pass (no timer on paid items, no loss framing, no harm to moles). Rubric: U1 to U12 pass; U8 exit = Leave key; S1 tokens only (the build uses `COLORS` table mapped to VenuePalette); S3 matched to `Games/SnackDrop.luau` frame; S5 pass.
Rules named: P01 real state shown in every frame, P06 full frame, P11 no large empty band, P12 sprites centred in their cell.

**Quality score** — 1 Clarity 5 · 2 Feedback 4 · 3 Reward 4 · 4 Visual 4 · 5 Motivation 4 · 6 Mobile 4 · 7 Polish 4 · 8 Immersion 4 · 9 Text load 5 · 10 Fun 4. Nothing under 4. Caveat: the mockup uses a monospace stand-in font; builder uses the Arcade font. Right bottom of the phone upright layout is empty on purpose (jump).

**New tokens/components** — `Config.ArcadeHud.Tuning.MoleMallet` (hole 26 AP, gap 3 AP, plaque widths), `Shared/MoleMalletLayout` (pure numbers), pixel sprite maps `mole`, `goldMole`, `cat`, `dizzy` (26x26) in the client screen's `COLORS` table, `Sfx` keys `MoleSqueak`, `MoleGold`, `CatPurr`, `ComboUp`.

**Acceptance criteria**
- [ ] Hole at least 72 px on all 3 devices; gaps at least 8 px.
- [ ] Nothing in the jump keep-out; grid centred within 1 px.
- [ ] Tap answers within 0.1 s in sight and sound.
- [ ] 2 words in play, one text size, text 24 px or more at AP 3.
- [ ] Reduced-motion version works; no loss framing; result reads "You booped N moles!".
