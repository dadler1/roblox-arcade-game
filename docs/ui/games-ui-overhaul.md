## UI brief: Game screens overhaul (GameShell, the ten game screens, Results, the waiting panel)
Card: Give every game screen one arcade-cabinet look that fits a phone (`games-ui-overhaul`, slices GS0-GS5) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

**Lessons applied** (`docs/quality-lessons.md`):
- **No overlap (2026-11-02):** a region map per game per device built by construction, every state checked by arithmetic, every intended layer named with its `IntendedOverlap` reason, worst-case text and numbers sized.
- **Usability and style match (2026-11-02):** rubric U1-U12 and S1-S8 answered against named reference screens.
- **Bar of top Roblox games (2026-11-01):** each game is framed as the cabinet or cafe table it came from; no default buttons, no flat grey cards.
- **Drawn icons, never text glyphs (2026-11-02, the "<" row):** chevrons, flag, crown, wind, pips and brick specials are drawn shapes; pictorial icons wait for uploads (B1).
- **Plus button (2026-11-02):** decided for Results below (no plus; D7 confirmed, with an exception to add to the lesson row).
- **Prize-wheel visibility (2026-11-02):** checked for Results, the only wheel surface here (see Reward moment).
- **Frame contrasts with what it holds (2026-11-02, wheel rim row):** the cabinet screen bezel is a darker band with a neon line, the cafe frame a wood band with a lighter lip; neither matches the face it holds.
- **Phone landscape first (memory), ask for approvals in chat (memory):** decisions and conflicts at the end.
- **Venue aesthetic map:** only the cabinet glow colour is borrowed (D5); no cream anywhere (lens Q9).

**Design lens and skill.** `frontend-design:frontend-design` was loaded in this session. I wrote the token plan first (below), revised it against the brief, then critiqued the mockup against it (Immersion section). `docs/design-review-lens.md` was run as well.

**Token plan (written before the mockup).**
| Axis | Plan |
|---|---|
| Colour | Ink `#0C0A16` (the cabinet screen and the backdrop), PanelLight `#2C283A` (player cards), Text `#F5F0E6`, Muted `#AAA5B9`, Accent `#FFC440` (tickets, the one primary button, the "You" tag only), plus each game's cabinet glow as its one neon (Lime, Cyan, Orange, Purple, Sun) or Wood `#462C1E` / WoodRim `#C48848` for cafe games. Red `#E13737` / Blue `#3278EB` are board sides only. |
| Type | FredokaOne for everything a player reads in play (names, numbers, buttons, marquee). GothamMedium only for the server's detail and note lines on Results. Game surface scale 26 / 20 / 16; flash layer 34; intro card 34 / 16 / 48; Results 48 / 26 / 16. |
| Layout | "The cabinet you sat at": phone landscape is a cabinet seen head-on (screen in the middle, two side panels holding people and controls); portrait is an upright cabinet (marquee, people, screen, control deck); tablet is a cabinet panel with a marquee header. Content is centred in each region; names left-aligned in cards. |
| Principles | 1. The play area is the hero and looks like its home. 2. People are faces, colours and pips, not sentences. 3. One gold thing per screen. 4. Motion answers events; nothing loops at rest; nothing flashes above 3 Hz. 5. Thumbs own the bottom corners; Leave lives top-right everywhere, like every menu's Close. |

*Revisions after checking the plan for defaults:*
- **(a) The ring is no longer gold.** The first draft lit the turn ring in Accent gold, which with Done and the "You" tag made three golds. The ring now uses warm cream bulbs (the marquee's incandescent look) and turns red only when urgent.
- **(b) The "VS" badge is cut.** It sat between the two player cards and carried no information (lens Q4).
- **(c) Duel cards share one row on portrait.** The first portrait draft repeated identical full-width grey cards above and below the board. Duel games now put both players in one row, left player left and right player right, so a card's position matches its paddle's side.

**Spec corrections found while checking `src/`** (the main session should fold these into the pack):
1. **Not built, confirmed:** `GameLayout`, `GameCopy`, `GameScreenFixtures`, `GameFx`, `DrawnIcons`, `GameScreenHarness` and `MenuLayout` do not exist. `ArcadeKit.formatShort` does not exist (menus-kit-pass K0-f adds it). `WheelMenu.drawIcon` exists (local, `WheelMenu.luau:74`) and is the base for `DrawnIcons`.
2. **`UI.chunkyButton` draws `opts.icon` as a text glyph** (`UI.luau:278`). A drawn flag on Leave or chevrons on Racers pads cannot show until the menus-kit-pass K0 change (icon as a child) lands. GS0 depends on it.
3. **The `destructive` role fails contrast:** white on `Bad` is 3.7:1, under 4.5:1 for 20 px text (S7). The armed Leave uses `UI.Colors.Badge` (5.3:1); the role's fill should move to `Badge` too.
4. **`UI.pill` uses TextSize 22** (`UI.luau:406`), off the scale. Game pills use 26, stepping to 20 when the value is too wide (worst cases below).
5. **`UI.countdown`** says "GO!" in caps and in Accent gold at up to 96 px. The shared intro restyles it: "Go!" at 48 in the game's identity colour, inside the marquee card.
6. **Checkers hit boxes (D3):** the spec says 44 px boxes on dark squares "never touch" because centres are 53.7 px apart. That is the straight-line distance. Square boxes on diagonal neighbours are only 38 px apart in x and in y, so 44 px squares overlap by 6x6 px. **Fix: hit circles of radius 22** (one board-wide input catcher picks the nearest legal centre within 22 px). With 36 px cells (below), the nearest legal centres are 50.9 px apart, so the circles keep 6.9 px clear.
7. **`UI.GameColors` gaps:** today it misses Snack Drop and gives Brick Buddies the gold Accent. D5 also gives two pairs the same glow: Brick Buddies and Basket Toss are both Orange, Bagel Tennis and Mountain Racers both Cyan; the marquee art tells them apart. `UI.Colors` has no Purple or Sun token yet.
8. **Sun is almost Accent:** `VenueStyle.Sun` (255, 210, 60) and Accent (255, 196, 64) are nearly the same gold. See conflict C6.
9. **Results arithmetic:** the menus-kit-pass card (400x284) cannot hold the worst server strings on portrait (see the Results map), and the verbatim notes break the text budget (C4).
10. **Tablets are touch devices:** the spec's tablet footer (64) cannot hold 88 px Jump, Blast or steer pads. Run and Escape and Mountain Racers get a 96 px deck on the tablet instead; their minimum Play sizes still fit.
11. **Toasts:** `Modal` already queues toasts (`toastWhenFree`) for menus, but it does not watch the `Game` gui or `SnackDropHud`. GS0-f needs one `Modal.watch` plus a `stepAside` call, not a new system.

**Player goal & moment** — A 9-15 year old has just sat at a cafe table or a cabinet, usually on a phone held sideways. In the next 10 seconds they want to:
- see who they are playing, whose turn it is and how long is left
- start playing with their thumbs off the board
- never leave by accident
- at the end, see what they won and what is next

They read almost nothing: faces, a lit ring, coloured chips, pips, a big board and a gold ticket.

**Trend & benchmark** —
- **Trend followed** (ui-designer guidance, `docs/trends.md`): phones first and no chat.
  - Turns, sides, captures, points and place read through a ring, colour, pips, position and sound, each with a reduced-motion version.
  - Results must read in 3 seconds on a phone recording: the gold stub with the number is the first thing you see.
- **This changed the design:** the side rails on phone landscape (thumbs and faces off the play area), and the result stub kept as the hero, with the meter's number added next to it.
- **Ignored:** pet and cosmetic guidance (not on these screens).

| Pattern (mechanic) | Rating | What it does well | What ours does better or differently |
|---|---|---|---|
| A turn timer drawn as a ring around the active player's avatar (common in mobile board and card apps) | L (observation; a hypothesis) | Whose turn and how long, without words, where your eye already is (the face) | The ring is marquee bulbs going dark one step at a time, so nothing sweeps or moves at rest. The seconds are a number badge, and the line "Your turn" stays (colour is never the only signal). One chime plays when your turn starts, and ticks come only in the last 5 seconds of your own turn |
| Action games on phones put controls in side areas next to the play area, not over it, and keep thumb zones clear | H for the principle (Roblox Creator Hub, *Adaptive design*, create.roblox.com/docs/production/publishing/adaptive-design); L for the observation | The thumb never covers the action | Every game uses one rule (rails on landscape, deck on portrait), computed by one pure module that a spec checks at three sizes. The engine's own touch controls are switched off while a game is open, so nothing doubles up |
| Leaving a live match asks first (a dialog in most mobile competitive games) | L (observation) | Stops accidental forfeits | Two taps in place: the button turns "Sure?" with a draining bar, then reverts. No modal dialog, so play is never covered |
| Flash limit | H: WCAG 2.3.1 (no more than three flashes a second) | Protects players with photosensitive epilepsy | Clamped in one place (`GameFx.blink`, `MaxFlashHz` 3). Today's three blinks over the limit (6 Hz, 4.8 Hz, 3.2 Hz) become pulses of 2 Hz or less |
| 44 pt touch targets | M (Apple Human Interface Guidelines, a platform rule) | A floor for fingers | Where 44 px squares cannot fit (Checkers on landscape), board taps use 44 px hit circles, with the arithmetic in a spec |

**Layout** — Built from `GameLayout.compute(safe, gameType, view, opts)`.
- **Modes:** **short** (safe height under 500: phone landscape), **narrow** (width under 600: portrait), **wide** (tablet).
- **Families:** **board** (Checkers, Mancala, Four in a Row), **duel** (Bagel Tennis, Brick Buddies), **solo** (Snake, Basket Toss, Run and Escape), **race** (Mountain Racers), **world** (Snack Drop).
- **Kit parts:**
  - `UI.chunkyButton`: Leave, Done, Again, Jump, Blast
  - `UI.pill`: score, time, level, target, speed
  - `UI.bulbs`: turn ring, marquee
  - `UI.neonTrim`: cabinet screen
  - `UI.tableBezel`: cafe frame
  - `UI.ticketStub`: Results
  - `UI.cabinetPanel`: Results, waiting panel, tablet shell
  - `UI.icon` and the new `DrawnIcons`

- **Phone landscape 750x323 (binding):** the screen is a cabinet seen head-on, on a full-safe-area Ink backdrop.
  - The left rail holds the people (the opponent at the top and you at the bottom on boards; the left player on the left in duels) and the pills.
  - The right rail holds Leave at the top, and the thumb control or the contextual primary at the bottom.
  - Play takes the full 307 px height (boards and square games) or the largest aspect-fit rect.
- **Phone portrait 401x720:** an upright cabinet.
  - From the top: a marquee bar (game name and bulbs, Leave on its right), the people row, Play, then the control deck (arcade) or an action row (boards).
  - Boards are centred vertically. Games with a deck are anchored to the bottom, so the deck sits under the thumbs.
- **Tablet 1375x974:** a cabinet panel (1040x900) holding:
  - a header row: cards, marquee, Leave
  - a Play box 720 tall
  - a footer of 64 (boards: hint and Done), or a deck of 96 (Run and Escape, Mountain Racers)
- **One primary action:** none in normal play (the game is the action). The only Accent buttons are Done (Checkers mid-chain) and Again or Done (Results). Leave is secondary; when armed it turns Badge-red and reads "Sure?".

**Player card anatomy** (all variants are `PanelLight`, radius 12, `UIPadding` 4 or 8, a horizontal or vertical `UIListLayout`):
| Variant | Used by | Size | Contents (in list order) |
|---|---|---|---|
| Turn, horizontal | boards (L rails 180 or more wide, P, T) | rail width x 72 (P 385, T 300) | AvatarRing 62: avatar 44 + 10 bulbs on radius 28 + SecondsBadge 24 at top-right + SideChip 18 at bottom-right, one art object. Info column: Name 20 px, 1 line, `TextTruncate` AtEnd; Status row [You tag 36x20, yours only] [Status 16 px "Your turn" / "Their turn"]; Pips row 12 px (captured pieces, Checkers only). **When the info column is under 126 px (L Four in a Row: 99), the You tag joins the end of the name row** |
| Turn, vertical | Mancala L (rail 132) | 132x146 | AvatarRing 62 centred; Name row 24 [Name, You tag]; Status 20; Pips 12 |
| Live | duels | L 132-155x104 vertical; P 188x72; T 300x72 | Avatar 44 with a 4 px side stripe in the paddle colour, Name 20, a row [Pips (points of 3, 12 px) + You tag] |
| Solo | Snake, Basket Toss, Run and Escape | L 132x104 or 205x72; P 385x72 with the pills on its right (name box 100); T 300x72 | Avatar 44, Name 20, You tag |
| Racer chip | Mountain Racers | L 132x40, P 90x72, T 148x72 | Place number 26 (L, T) or a 20 px place disc (P, declared); Avatar 32 (T 44); Name 16 (T 20), or "You" in Accent on yours |

**Layout map** — px, safe-area coordinates (`IgnoreGuiInset = false`), x, y, w, h. Margins 8 on phones, 16 on tablet; gaps 8. Every region is a list item or a sized frame that carries `LayoutRegion = "<Name>"`. Free offsets exist only inside one art object (the AvatarRing, the board art inside Play, the stub, a drawn icon).

```
Game ScreenGui (IgnoreGuiInset = false; Modal watches it: toasts queue, TouchGui and ContextActionGui off on phones)
└ GamePanel   L, P: the whole safe area (Ink). T: cabinetPanel 1040x900, centred, trim = identity colour or WoodRim
  ├ Bar        P only: Marquee (bulbs row + game name 26) | Leave            [horizontal list, Padding 8]
  ├ Header     T only: Card1 | Marquee | Card2 | Leave (solo: Card | Marquee | Pills | Leave)
  ├ LeftRail   L only: vertical list, Padding 8 (or SpaceBetween for the two board cards)
  ├ People     P only: one card, or two cards side by side (duels), or 4 racer chips
  ├ Play       aspect-fit, UIAspectRatioConstraint; inside: Bezel (neonTrim or tableBezel) + Field (game art, one object)
  ├ RightRail  L only: Leave at the top; Hint and Done, or a thumb control, at the bottom
  ├ Action     P boards: Hint (fill) | Done 160x52.   T boards: Footer 64 = Hint | Done
  ├ Deck       P arcade 140; T Run and Escape and Racers 96: the touch controls
  ├ Intro      declared layer over Play (marquee card, 3-2-1-Go)
  └ Flash      declared layer over Play (one word or two, 34 px)
```

*Phone landscape 750x323.* Width check for every row: 8 + LeftRail + 8 + Play + 8 + RightRail + 8 = 750, so rails + Play = 718. Height: rails 8..315 (307).

| Game | LeftRail | Play (Field inside) | RightRail | Rail contents (x, y, w, h) | Width sum |
|---|---|---|---|---|---|
| Checkers | 8,8,205,307 | 221,8,307,307; wood band 9.5; board 230.5,17.5,288,288 (36 px cells) | 536,8,206,307 | Card1 8,8,205,72; Card2 8,243,205,72 · Leave 622,8,120,44; Hint 536,207,206,48; Done 582,263,160,52 | 205+307+206 = 718 |
| Four in a Row | 8,8,180,307 | 196,8,358,307; band 8; grid 207,17.5,336,288 (48 px cells, 7 columns of 48x288) | 562,8,180,307 | Card1 8,8,180,72; Card2 8,243,180,72 · Leave 622,8,120,44; Hint 562,263,180,52 | 180+358+180 = 718 |
| Mancala (C2: rails 132) | 8,8,132,307 | 148,35.5,454,252; band 8; board 156,43.5,438,236 (stores 64, pits 48 across, wells 106 tall) | 610,8,132,307 | Card1 vertical 8,8,132,146; Card2 8,169,132,146 · Leave 622,8,120,44; Hint 610,271,132,44 | 132+454+132 = 718 |
| Snake | 8,8,205,307 | 221,8,307,307; trim inset 6; field 227,14,295,295 | 536,8,206,307 | Card 8,8,205,72; FruitPill 8,88,(auto, 205 max),36; BestPill 8,132,(auto),36 · Leave 622,8,120,44 | 205+307+206 = 718 |
| Bagel Tennis | 8,8,132,307 | 148,19.5,454,284; field 154,25.5,442,272 | 610,8,132,307 | TargetPill 8,8,(auto),36; Card1 8,60,132,104; TouchA1 8,172,132,143 · Leave 622,8,120,44; Card2 610,60,132,104; TouchA2 610,172,132,143 | 132+454+132 = 718 |
| Brick Buddies | 8,8,154,307 | 170,8,409,307; field 176,14,397,295 | 587,8,155,307 | LevelPill 8,8,(auto),36; Card1 8,60,154,104; TouchA1 8,172,154,143 · Leave 622,8,120,44; Card2 587,60,155,104; TouchA2 587,172,155,143 | 154+409+155 = 718 |
| Basket Toss | 8,8,132,307 | 148,25.5,454,272 | 610,8,132,307 | Card 8,8,132,104; ScorePill 8,120,(auto),36; TimePill 8,164,(auto),36 · Leave 622,8,120,44 | 718 |
| Run and Escape | 8,8,132,307 | 148,34,454,255 | 610,8,132,307 | Card 8,8,132,104; ScorePill 8,120; TimePill 8,164; Blast 8,208,132,107 · Leave 622,8,120,44; Jump 610,208,132,107 | 718 |
| Mountain Racers | 8,8,132,307 | 148,19.5,454,284 (ViewportFrame) | 610,8,132,307 | Chips 8,(8, 56, 104, 152),132,40; SteerL 8,200,132,115 · Leave 622,8,120,44; SpeedPill 610,60,(auto),36; ModePill 610,104,(auto),36; SteerR 610,200,132,115 | 718 |
| Snack Drop (world) | none | the 3D view (no frame) | none | Score 8,8,180,64; Timer 300,8,150,48; Leave 622,8,120,44; Stick 8,175,140,140 | 8..188, 300..450, 622..742: gaps 112 and 172 |

Rail heights:
- Checkers and Four in a Row: 72 + 163 + 72 = 307.
- Mancala: 146 + 15 + 146 = 307.
- Duels and Racers, right rail: 44 + 8 + 104 + 8 + 143 = 307.
- Run and Escape, left rail: 104 + 8 + 36 + 8 + 36 + 8 + 107 = 307.
- Racers, left rail: 4 x 40 + 3 x 8 + 8 + 115 = 307.

*Phone portrait 401x720* (x 8, width 385 for every row; Bar = Marquee 8,y,265,52 + Leave 281,y+4,112,44):

| Game | Stack, top to bottom (y, h) | Sum | Anchor |
|---|---|---|---|
| Checkers | Bar 27.5,52 · Card1 87.5,72 · Play 167.5,385 (board 368, cells 46) · Card2 560.5,72 · Action 640.5,52 (Hint 8,640.5,217,52; Done 233,640.5,160,52) | 665 | centred (27.5 above and below) |
| Four in a Row | Bar 55 · Card1 115 · Play 195,330 (grid 364x312, cells 52) · Card2 533 · Action 613,52 (Hint only) | 610 | centred |
| Mancala | Bar 113 · Card1 173 · Play 253,214 (pits 46 across) · Card2 475 · Action 555,52 | 494 | centred |
| Snake | Bar 97.5 · Card+pills 157.5,72 · Play 237.5,385 | 525 | centred |
| Bagel Tennis | Bar 183 · People 243,72 (Card1 8,243,188.5,72; Card2 204.5,243,188.5,72) · Play 323,241 · Deck 572,140 (TouchA, the full deck) | 529 | bottom (712) |
| Brick Buddies | Bar 135 = Marquee 8,135,187,52 (name at 20) + LevelPill 203,143,(auto, 70),36 + Leave 281,139,112,44 · People 195,72 · Play 275,289 · Deck 572,140 (TouchA) | 577 | bottom |
| Basket Toss | Bar 174.5 · Card+pills 234.5,72 · Play 314.5,231 | 371 | centred |
| Run and Escape | Bar 207 · Card+pills 267,72 · Play 347,217 · Deck 572,140 (Blast 8,572,160,140; Jump 233,572,160,140) | 505 | bottom |
| Mountain Racers | Bar 139 · Chips 199,72 (4 x 90.25, gaps 8) · Play 279,241 · Strip 528,36 (SpeedPill 8,528; ModePill 150,528) · Deck 572,140 (SteerL 8,572,188.5,140; SteerR 204.5,572,188.5,140) | 573 | bottom |
| Snack Drop | Score 8,8,180,64 · Leave 281,8,112,44 · Timer 125.5,80,150,48 · Stick 8,572,140,140 | n/a | corners |

Brick Buddies' portrait bar: 8 + 187 + 8 + 70 + 8 + 112 = 393 (the row ends at 8 + 385). Its marquee name drops to 20 px ("Brick Buddies" is 156 px, in 171), so the surface keeps 3 sizes (26 pill, 20, 16). Bagel Tennis shows no target pill on portrait: its three point pips already show the target.

*Tablet 1375x974.* The panel is 167.5,37,1040,900, and its content 179.5,49,1016,876. Header 179.5,49,1016,72. PlayBox 179.5,129,1016,720, or 688 with a deck. The Footer or Deck sits below with an 8 px gap, and the content ends at 925.

| Game | Header | Play | Footer / Deck |
|---|---|---|---|
| Boards, duels | Card1 179.5,49,300,72 · Marquee 487.5,49,272,72 · Card2 767.5,49,300,72 · Leave 1075.5,63,120,44 (300+8+272+8+300+8+120 = 1016) | Checkers 327.5,129,720,720 (cells 86) · Four 267.5,129,840,720 (cells 114) · Mancala 187.5,211,1000,556 · Bagel 187.5,176.5,1000,625 · Brick 207.5,129,960,720 | boards: Footer 179.5,857,1016,64 = Hint 179.5,857,400,64 + Done 607.5,863,160,52; duels: none (drag on the field) |
| Solo | Card 179.5,49,300,72 · Marquee 487.5,49,(fill, at least 284),72 · Pills (auto, at most 268) ending at 1067.5 · Leave 1075.5,63,120,44 | Snake 327.5,129,720,720 · Basket 187.5,189,1000,600 · Run 187.5,192,1000,562 (box 688) | Run: Deck 179.5,825,1016,96 = Blast 179.5,825,200,96 + Jump 995.5,825,200,96 |
| Racers | Marquee 179.5,49,264,72 · Chips 451.5,49,616,72 (4 x 148) · Leave 1075.5,63,120,44 | 187.5,160.5,1000,625 (box 688) | Deck: SteerL 179.5,825,300,96 · SpeedPill 540,855 · ModePill 696,855 · SteerR 895.5,825,300,96 |
| Snack Drop | Score 16,16,200,72 · Timer 612.5,16,150,56 · Leave 1239,16,120,44 · Stick 16,818,140,140 | world | none |

Vertical sum, tablet: 72 + 8 + 720 + 8 + 64 = 872 of 876; with a deck, 72 + 8 + 688 + 8 + 96 = 872.

*Minimum Play check (GG-k):*
| Game | L got / min | P got / min | T got / min |
|---|---|---|---|
| Checkers | 307x307 / 307x307 | 385x385 / 385x385 | 720x720 / 720x720 |
| Four in a Row | 358x307 / 358x307 | 385x330 / 385x330 | 840x720 / 840x720 |
| Mancala | 454x252 / 398x221 (bigger, C2) | 385x214 / 385x214 | 1000x556 / same |
| Snake | 307x307 / same | 385x385 / same | 720x720 / same |
| Bagel Tennis | 454x284 / same | 385x241 / same | 1000x625 / same |
| Brick Buddies | 409x307 / same | 385x289 / same | 960x720 / same |
| Basket Toss | 454x272 / same | 385x231 / same | 1000x600 / same |
| Run and Escape | 454x255 / same | 385x217 / same | 1000x562 / same |
| Mountain Racers | 454x284 / same | 385x241 / same | 1000x625 / same |

*Layers (one surface each, declared):*
| Layer | Rect | Built by |
|---|---|---|
| Intro (arcade) | w = min(Play.w - 16, 400), h 208, centred on Play. L: 400x208 at 175,57.5 (Snake 291x208 at 229,57.5; Brick 393 wide). P: 369x208 centred on Play (Run and Escape's Play is 217 tall: 4.5 spare each side). Snack Drop: min(safe width - 32, 400) x 208, centred on the screen | vertical list, Padding 6, UIPadding 12: Bulbs 6, Name 40 (34 px, identity colour), Pictos 64 (up to 3 cells, each at least 72x64: icon 40 + caption 20 at 16 px), Digit 56 (48 px). Total 12+6+6+40+6+64+6+56+12 = 208 |
| Plate (boards) | 240x132 centred on Play; `Active = false`; fades on the first tap or after 1.2 s | brass plate (WoodRim fill, OnAccent name at 34) |
| Flash | auto width (at most Play.w - 16), 44 tall, centred on Play at 40% of its height | one TextLabel at 34 px, `UIStroke` Outline 3 |
| Results | see the Results map | cabinetPanel |

*Results map* (GS1). The card grows past menus-kit-pass's 400x284 (C3). The content is one vertical list, top to bottom:
- Game 18, gap 2
- Title 32 (26 px), gap 2
- Detail (16 px Gotham, `AutomaticSize` Y, at most 2 lines: 22 or 44), gap 8
- Hero 72: [Stub, gap 12, Meter 64, gap 8, MeterCount 48 ("35/50" at 16)], gap 8
- Best 20 (if any)
- Note (16 px, at most 2 lines, `AutomaticSize`)
- Spacer (fill, at least 4)
- Buttons 48

| Device | Card (x, y, w, h) | Content | Worst detail | Worst sum | Spare | HUD counter (12..180, 12..60) |
|---|---|---|---|---|---|---|
| L | 192, 8, 550, 307 | 526x283 | 422 px fits 1 line | 18+2+32+2+22+8+72+8+20+40+4+48 = 276 | 7 | card starts at x 192: 12 px clear |
| P | 8, 190, 385, 340 | 361x316 | 2 lines | 18+2+32+2+44+8+72+8+20+40+4+48 = 298 | 18 | card starts at y 190: 130 px clear |
| T | 407.5, 327, 560, 320 | 536x296 | 1 line | 276 | 20 | far |

*Stub sizes* (W = clamp(value width + 91, 200, maxW), maxW = content - 132; menus-kit-pass widths at 48 px):
| Gain | Text | L (maxW 394) | P (maxW 229) | T (maxW 404) |
|---|---|---|---|---|
| 0 | "+0" | 48 px, 200 | 48, 200 | 48, 200 |
| 7 | "+7" | 48, 200 | 48, 200 | 48, 200 |
| 1,234 | "+1,234" | 48, 250 | 26, 200 | 48, 250 |
| 12,345 | "+12,345" | 48, 279 | 26, 200 | 48, 279 |
| 1,234,567 | "+1,234,567" | 48, 336 | 26, 224 | 48, 336 |

Hero row width at worst: L 336+12+64+8+48 = 468 of 526; P 224+132 = 356 of 361; T 468 of 536.

Buttons: with replay, Again (primary 200x48) + Leave (quiet 140x48), gap 16, centred; without replay, Done (primary 200x48), centred. Results' Leave does not confirm: the match is already over.

*Waiting panel* (GS1-f). A `cabinetPanel` without a plate, with marquee bulbs along its top edge; trim = identity colour or WoodRim.
| Device | Rect | Rows |
|---|---|---|
| L | 175, 215, 400, 100 | content 376x76. Row1 44: [GameDisc 44, 8, Info 204 (Name 20 / Status 16), 8, Leave 112x44]; gap 8; SeatRow 24 (seat discs 24, gap 6) |
| P | 8, 612, 385, 100 | GameDisc 36; Info 197 |
| T | 477.5, 850, 420, 108 | GameDisc 44; Info 224; SeatRow 28 |

While the panel is up (you are seated), TouchGui steps aside as it does for menus (C9), so the bottom corners are free. The panel's Leave confirms like the shell's, so Leave behaves the same everywhere.

**Intended overlaps** (the only ones; each carries `IntendedOverlap` with exactly this reason; scope as given):
| Reason string | On | Covers | Scope | When |
|---|---|---|---|---|
| `intro marquee card over the play area` | Intro / Plate | Play | GamePanel | intro, countdown, board start (1.2 s) |
| `flash words over the play area` | Flash | Play | GamePanel | flashes ("Point!", "Go again!", "Stunned!") |
| `results card over the finished game` | Results panel | the Game gui | screen | ended, until the shell closes 1.5 s later |
| `turn ring bulbs around the avatar` | Ring frame | Avatar | AvatarRing, inside | always on turn cards |
| `seconds badge on the turn ring` | SecondsBadge | Ring bulbs | AvatarRing, inside | active card |
| `side chip on the avatar ring` | SideChip | Ring bulbs | AvatarRing, inside | boards |
| `place badge on the racer avatar` | PlaceDisc | Avatar | chip, inside | P racer chips |
| `neon trim on the cabinet screen edge` | NeonTrim, NeonGlow | Field edge | Play, inside | arcade |
| `wood frame lip around the table` | WoodRim | Field edge | Play, inside | boards |
| `game art inside the play area` | Field root | everything in Play (pieces on squares, stones in pits, the ball on the court, the ghost disc, the win line) | Play, inside | always |
| `board input catcher over the board art` | BoardInput (transparent) | Field | Play, inside | boards |
| `confirm drain bar on the Leave button` | DrainBar | Leave | Leave, inside | armed |
| `marquee bulbs on the plate edge` (exists) | Bulbs | Marquee bar, Results edge, waiting panel edge | that panel | always |
| `ticket stub art: notches, perforation and value are one object` (K0) | Stub | its parts | stub, inside | Results |
| `meter dashes around the spin sticker` | MeterDash ring | sticker | Meter, inside | Results |

**Designed out (never declared):**
- a toast over a game (queued by `Modal`)
- TouchGui or ContextActionGui over the rails (switched off on phones)
- a touch button on Play (Run and Escape's JUMP and BLAST move to the rails or the deck)
- Racers labels over the 3D view (moved to the rails, strip or header)
- the Results card over the HUD counter
- a hint line over the board (hints live in the Hint region)
- the Snack Drop score card over the timer on portrait

**No-overlap check** (every pair keeps the gap shown in every state; L / P / T px):
| Pair | L | P | T | Arithmetic |
|---|---|---|---|---|
| Rail and Play | 8 | n/a | n/a | 8 + rail + 8 + Play + 8 + rail + 8 = 750 for every game |
| Bar, People, Play, Card2, Action, Deck (stack) | n/a | 8 | 8 | sums in the portrait table; the largest is 665 of 720 |
| Header, PlayBox, Footer or Deck | n/a | n/a | 8 | 72+8+720+8+64 = 872 of 876 |
| Card1 and Card2 in a rail | 163 (boards), 15 (Mancala) | n/a | n/a | 307 - 2 x 72; 307 - 2 x 146 |
| Leave and the next item | 8 (duels: Card2 at 60), 155 (Checkers Hint) | 8 (Marquee or LevelPill) | 8 (Card2 or Pills) | 52 + 8 = 60; 207 - 52 |
| Hint and Done | 8 | 8 | 28 | 207 + 48 + 8 = 263; 8 + 217 + 8 = 233; 579.5 to 607.5 |
| Pill and pill (auto width) | 8 | 8 | 8 | vertical or horizontal list, Padding 8; widths at most 132 in L rails (the fit rule below) |
| Blast and Jump | 470 (opposite rails) | 65 | 616 | 610 - 140; 233 - 168; 995.5 - 379.5 |
| SteerL and SteerR | 470 | 8 | 416 | 610 - 140; 204.5 - 196.5; 895.5 - 479.5 |
| Racers pills and steer pads (T) | n/a | n/a | 16.5 | Speed pill ends by 682, Mode by 873; SteerR starts at 895.5 (worst "Practice" at 20: 172) |
| Checkers hit circles | 6.9 | 21.1 | 77.6 | nearest legal centres are a diagonal apart: 36 x 1.414 = 50.9 (P 65.1, T 121.6), minus 44 |
| Four in a Row column strips | 0, tiling | 0 | 0 | one strip per column, each exactly the column's width: adjacent, never overlapping |
| Snack Drop Score, Timer, Leave | 112 / 172 | Timer under Score: 8 vertical | 396 / 476 | 300 - 188; 80 - 72 |
| Snack Drop Stick and anything | 103 below Score | 436 | 674 | 175 - 72 |
| Results card and HUD counter | 12 | 130 | 227 | 192 - 180; 190 - 60 |
| Results Note and Buttons | 11 at worst (spacer 4 + spare 7) | 22 | 24 | Results table |
| Intro card and Play edge | 8 at worst (Snake 291 in 307) | 8 | 8 | Play.w - 16 |

Snake's swipe has no frame: it reads `UserInputService` across the safe area, so it overlaps nothing.

*Worst-case text and numbers:*
| Text | Box | Worst | Needs (FredokaOne 0.6 em, Gotham 0.55 em) | Fits |
|---|---|---|---|---|
| Name 20 px | L Four info 99; Mancala 116; P 299; T 214 | 20-character display name | 240 | truncates with "…" (`TextTruncate` AtEnd); never scales below 20 |
| Status 16 px | 99 (L Four) | "Their turn" | 96 | yes |
| You tag + "Your turn" | 127 (L Checkers) | 36 + 4 + 86 | 126 | yes on L Checkers, P and T; on L Four (99) and Mancala (116) the tag moves to the name row and the name truncates sooner |
| Seconds badge | 24 disc | "30" at 16 | 19 | yes |
| Pill value 26 px | rail 132 | "1,234" | 10 + 24 + 6 + 72 + 12 = 124 | yes; "99,999" (86 at 26 makes the pill 138) steps to 20 (124): `ArcadeKit.fitSize` |
| Racers ModePill | rail 132 | "Practice" | at 20: 96 + 52 = 148 (too wide) | **16 px on L and P** (77 + 52 = 129); 20 on T |
| Racer chip name 16 | L 54 | any | 5 characters then "…" | truncates; "You" on yours |
| Leave / "Sure?" 20 | 120 (P 112) | icon 20 + 6 + "Leave" 60 + padding 20 | 106 | yes |
| Marquee name 26 | P 241 (265 - 24 bulb margin); T 248 | "Mountain Racers" | 234 | yes |
| Flash 34 | Play.w - 16 (smallest: L Snake 291, P 369) | "Moving hoop!" (Basket, 454 Play) | 245 | yes; "Escaped! +40" 245 in 438 |
| Intro pictogram caption 16 | 72 cell, grows | "Shoot", "Blast", "Arrows"; Brick's "Keep the ball up together" | 58; 240 | yes; the single Brick caption cell grows to 240 (the card is 393) |
| Waiting Status 16 | L 204, P 197 | "Waiting for a player" | 192 | yes (L 12 spare, P 5) |
| Results Title 26 | 361 (P) | "Practice run done!" | 281 | yes |
| Results Detail 16 Gotham | 361 (P) / 526 (L) | Run and Escape tokens line | 422 | P 2 lines, L 1 line |
| Results Note 16 Gotham | 361 / 526 | "Daily limit reached: 40 tickets a day from matches with other players." | 616 | 2 lines on both (verbatim); 1 line once mapped (C4) |

**State x device pass table** (rects never change between states, by construction: only contents change, and layers come and go):
| State | What changes | L | P | T |
|---|---|---|---|---|
| Waiting | waiting panel only (the shell is not open) | pass (400x100 inside 750x323, 8 from the bottom) | pass | pass |
| Intro / countdown (arcade) | Intro layer 208 tall over Play; bulbs chase once; digits 3, 2, 1, "Go!" | pass (208 of 255 at the smallest) | pass (208 of 217) | pass |
| Board start | Plate 240x132 for 1.2 s; Hint text in the Hint region (once per session) | pass | pass | pass |
| Your turn | Ring on your card, Status "Your turn", card lit | pass | pass | pass |
| Their turn | Ring on their card, yours dims (PanelLight at 30% transparency) | pass | pass | pass |
| Urgent (5 s or less) | Ring Bad, SecondsBadge Badge fill; tick | pass | pass | pass |
| Confirm (Leave armed) | Leave reads "Sure?", Badge fill, DrainBar 3 s | pass (same rect) | pass | pass |
| Mid-jump (Checkers) | Done visible in its reserved slot; a target ring on the next landing square; Hint (first time) | pass: Done 582..742 x 263..315 | pass: 233..393 | pass |
| Sowing (Mancala) | stones move inside the Field; counts change (16 px in pits; 26 px in stores, "48" fits 64 px stores) | pass | pass | pass |
| Win line (Four) | four discs glow, one chase | pass (inside the Field) | pass | pass |
| Stunned (Snack Drop) | star ring in the world; Flash "Stunned!" with a drawn star | pass (Flash centred, under the Timer: y 140 vs 56) | pass (Flash at y 300 vs Timer 128) | pass |
| Point, level, flash words | Flash layer | pass | pass | pass |
| Long names | truncation | pass | pass | pass |
| Big numbers (pills) | pill font steps 26 to 20 | pass | pass | pass |
| Ended | Results over the game for 1.5 s, then the game closes | pass | pass | pass |
| Results 0 / 7 / 1,234 / 12,345 / 1,234,567, with 0-2 note lines, a best line or not, replay or not | stub width and size per table | pass (276 of 283) | pass (298 of 316) | pass (276 of 296) |
| Reduced motion | same rects; no tweens | pass | pass | pass |

**States** —
| Surface | State | Looks like | Says |
|---|---|---|---|
| Waiting panel | Waiting | game disc in its trim, your avatar in seat 1, a dashed empty seat disc | game name; "Waiting for a player"; "Leave" |
| | Lobby | the seats fill with faces; the seconds count down | "Starts in" + seconds |
| | Leaving | Leave confirms ("Sure?"), then shows its spinner until the server answers | "Sure?" |
| Shell | Intro (arcade) | the cabinet's marquee: name in the glow colour, bulbs chase once, up to 3 pictograms, then 3, 2, 1, "Go!" | pictogram captions |
| | Board start | brass name plate for 1.2 s; the first-time hint in the Hint region | the game's hint (once per session) |
| | Your turn | your card lit (Accent 2 px stroke), cream bulbs ring your avatar, seconds badge | "Your turn" |
| | Their turn | the ring moves to their card; yours dims | "Their turn" |
| | Urgent | the ring red, the badge Badge-red, a tick each second (your turn only) | same |
| | Confirm | Leave turns Badge-red and reads "Sure?"; a bar drains for 3 s, then it reverts | "Sure?" |
| | Leaving (confirmed) | Leave shows its spinner; the server sends Results | none |
| | Ended | the final board stays under Results | server copy |
| | Disconnect | arrives as the server's forfeit win (Results) | server copy |
| | Empty, locked | none: a game screen cannot be empty or locked. A not-yet-converted game uses the old shell API (GS0-i) | |
| Checkers | Mid-jump | the next landing square ringed, Done appears (Accent) | "Done"; once per session "Jump again or tap Done" |
| | Illegal tap | the square nudges once (Denied); nothing changes | none |
| Mancala | Sowing | stones hop pit to pit; the last pit flashes once | "Go again!", "Capture!" |
| Four in a Row | Pressed column | the ghost disc sits in the column's top cell while the finger is down | none |
| | Win line | four discs glow white, one chase along them | none |
| Arcade | Countdown, play, flash, time's up | as the feedback map | flash words |
| Run and Escape | First gap | the Jump button pulses 3 times at 2 Hz (a static ring with reduced motion) | none |
| Snack Drop | Stunned | star ring over the catcher; the Flash with a drawn star | "Stunned!" |
| Results | Win | gold stub counts up, tickets fly to the counter, meter dashes light | server title and detail; "Again" or "Done" |
| | Loss or forfeit | muted stub "+0", no sound, the meter unchanged | server copy |
| | Big gain | the stub widens or steps to 26 (table) | |
| | Error | none: Results only displays what arrived | |

**Feedback map** (only existing `Sfx` names; `GameFx` owns every tween, with reduced motion and the 3 Hz clamp built in):
| Trigger | Visual | Sound | Motion and timing | Reduced motion |
|---|---|---|---|---|
| Any button press (Leave, Done, Jump, Blast, Again) | press pop 0.94 | `BrickPop` (0.4) | 0.08 s down, 0.12 s up | no scale; sound |
| Steer pad held | pad fill lifts to the trim colour at 70%, chevrons brighten | none (the car answers) | instant | same |
| Drag zone touched | grip lines brighten | none | instant | same |
| Intro opens | marquee card pops in; bulbs run one lap | `BrickPop` (0.3) | 0.15 s Quad Out; 0.6 s chase | card at once, bulbs lit |
| Countdown digit | digit pops | `WallBounce` (0.4, 1.0) | 1.5 to 1 over 0.25 s Back Out, 1 s each | digit at once |
| "Go!" | "Go!", then the card fades | `Point` (0.6, 1.2) | 0.6 s, fade 0.15 s | removed at once |
| Your turn begins | your card lights; the ring fills | `PaddleHit` (0.4, 1.3), once | 0.15 s Quad Out | at once |
| Ring step (every TurnSeconds / 10 = 3 s) | one bulb goes dark | none | instant (a state change, not a loop) | same |
| Urgent second (your turn) | ring Bad, badge Badge | `WallBounce` (0.4, 1.4) each second | no blink | same |
| Illegal tap (boards) | square nudges 4 px once | `Denied` (0.3) | 0.15 s | no nudge; sound |
| Leave armed | Badge fill, "Sure?", drain bar | `BrickPop` (0.4, 0.8) | bar drains linearly over `ConfirmSeconds` (3) | static bar; reverts after 3 s |
| Leave confirmed | spinner | none | spinner 1 rev/s | static hourglass |
| Move, drop, sow | piece slides, disc drops, stones hop | `BrickPop` (as today) | slide 0.15 s; drop 0.2 s Quad In; hop 0.08 s per pit | jump to the end |
| Capture, catch, token | piece pops out; a pip appears on the card | `Collect` | 0.25 s Back Out | pip at once |
| Level, line, go again | Flash word; win-line chase | `LevelUp` | Flash 0.25 s pop, holds 0.8 s; chase 0.6 s, once | steady highlight, no chase |
| Crash, stun | Flash word; star ring | `Stun` / `Explosion` | 0.25 s pop; the ring turns for the stun time | no ring motion; word only |
| Point (Bagel) | a pip lights on the scorer's card; Flash "Point!" or "Their point" | `Point` (0.7) | pip pop 0.25 s | at once |
| Warnings (Snack Drop grounded snacks and warning rings; Run and Escape safe time) | a pulse of 2 Hz or less, or a fade | as today | today's 4.8, 3.2 and 6 Hz blinks become 2 Hz pulses | steady ring |
| Results open | card pops 0.6 to 1; bulbs run one lap | none | 0.35 s Back Out | at once |
| Results payout | stub counts up; swell; tickets fly; dashes light | `Point` (0.6, 1.2) on a win; nothing on a loss | count-up 0.4 s; fly 0.5 s + 0.04 stagger; dash 0.06 s each | final values at once; settles once (GS1-e) |
| Results auto-close | none | none | after `Config.Hud.ResultsSeconds` (8) | same |

No loop runs at rest: the ring changes once every 3 s, and the urgent tick is a sound, not a blink. Nothing flashes above 3 Hz in any mode (`GameFx.blink` clamps to `MaxFlashHz`).

**Reward moment** (Results, the only one; games keep their own catch and score juice):
- **Anticipation (0 to 1.5 s):** the final board stays. The last move lands (the win line chases once, or "Time's up!" flashes), then the Results card pops over the game with one bulb lap.
- **Payoff (0.35 to about 1.4 s):**
  - The gold stub counts up to the gain (0.4 s) with `Point`.
  - Stubs fly to the HUD counter (one per 3 tickets, at most 8), and the counter swells as they land.
  - The meter lights a pink dash for every 5 earned.
- **Next goal:** the Spin! meter with its count beside it ("35/50": earned tickets toward the Basic Wheel, the same number as the HUD door), and Again. No shop link, no prize preview (see the plus decision).
- **Proportionate:** a loss shows a muted "+0" and plays nothing. Caps and repeat-opponent notes stay visible (mapped short if C4 is approved).

**Plus-button decision (D7): no plus on Results. I confirm the spec.**
- The ethics check forbids "buy prompts ... straight after a loss" and asks that purchases stay separate from play. A plus next to the result is exactly that.
- The card shows the gain stub, not the balance. The HUD counter does show the balance while tickets fly in, but its plus is already hidden while the card is open (`setHudVisible`: `plusAction.Visible = visible and not resultsOpen`), and that must stay.
- The plus lesson row (2026-11-02) lists exceptions for a turning wheel and a prize reveal. **Ask Daniel to add "on a results card"**, so the two rules agree.

**Prize-wheel visibility check (Results).** The lesson asks wheels to show what can be won. Results has no wheel and no spin, only the Spin! meter (progress toward the Basic Wheel). Its job is the next goal, so it gains its number ("35/50"). It must not show featured prizes: a prize preview straight after a match is a nudge to spin, which the ethics check rejects. **Pass, no wheel art added.**

**Copy** — every string lives in `src/shared/GameCopy.luau`. Sentence case, at most 8 words a sentence, buttons one word; no emoji, no text arrows; pictograms are drawn icons.
| Key | String | Icon |
|---|---|---|
| `shell.you` | "You" | none (Accent tag) |
| `shell.yourTurn` / `shell.theirTurn` | "Your turn" / "Their turn" (+ seconds badge, a number) | ring |
| `shell.leave` / `shell.sure` | "Leave" / "Sure?" | drawn white flag |
| `countdown` | "3", "2", "1", "Go!" | none |
| `waiting.wait` / `waiting.starts` | "Waiting for a player" / "Starts in" | seat discs |
| `checkers.hint` / `checkers.chain` / `checkers.done` | "Tap a piece, then a square" / "Jump again or tap Done" / "Done" | drawn crown on kings, check icon on Done |
| `mancala.hint` / flashes | "Tap a pit to sow" / "Go again!", "Capture!" | none |
| `four.hint` | "Tap a column to drop" | none (no "connect" wording anywhere) |
| `snake.picto` | "Swipe" (touch) or "Arrows" (keys) | swipe hand (B1) or drawn arrow keys |
| `snake.flash` | "Faster!", "Crashed!", "New best!" | none |
| `bagel.intro` / flashes | "First to 3" / "Point!", "Their point" | trophy |
| `bricks.intro` / flash | "Keep the ball up together" / "Level 2!" | multi-ball |
| `basket.picto` | "Aim", "Hold", "Shoot" | drawn chevron, timer ring, ball |
| `basket.flash` | "Shoot!", "Wind!", "Moving hoop!", "Swish!", "On fire!", "+2", "+3", "Time's up!" | wind arrows, flame (B1), a drawn "3" floor mark |
| `run.picto` / buttons | "Jump", "Blast", "Exit" / "Jump", "Blast" | drawn up chevron, bolt (B1), drawn door |
| `run.flash` | "Run!", "Bonk!", "Oops!", "Squashed!", "Checkpoint!", "Escaped! +40", "Locked in!" | none |
| `run.door` | "Exit" (door sign) | drawn door |
| `racers.picto` / pills / flashes | "Steer" / "Practice", "2nd / 4", "88 mph" / "Crash!", "Boost!", "Finish!" | drawn chevrons, flag |
| `snack.picto` / flashes | "Catch", "Dodge" / "Stunned!", "+10", "+50", "5 in a row!", "Bonk!", "Thud!", "Time's up!" | donut (B1), bowling ball (B1), drawn star ring |
| `results.again` / `results.leave` / `results.done` | "Again" / "Leave" / "Done" | none |
| `results.note.*` (only if C4 option b) | "Daily limit reached"; "No tickets: same opponent today"; "Reduced to {n}%: same opponent today"; "Daily {game} limit reached" | limit icon (a ticket under a bar) |
| Results title, detail, note | the server's strings, verbatim (D6), or the mapped notes above (C4) | game disc; star for a new best |

Keyboard hints ("Arrows") show only when `PreferredInput` is keyboard and mouse, never on touch (GG-e).

**Accessibility & no-chat check** —
| Line | Result |
|---|---|
| Tap targets at least 44 px, 8 px apart | Pass: Leave 120x44 (P 112x44), Done 160x52, Jump and Blast 132x107 (P 160x140), steer pads 132x115 (P 188x140), drag zones 132x143 (P 385x140), Four in a Row columns 48 (P 52, T 114), Mancala pits 48 (P 46), Checkers hit circles 44 (pure check) |
| Text at least 16 px | Pass: scale 16 / 20 / 26, flash 34, intro 34 / 16 / 48, Results 48 / 26 / 16; every label has `MinTextSize` 16 or more (today's `MinTextSize` 1 is gone) |
| At most 3 text sizes per surface | Pass: game surface 26 / 20 / 16 (Checkers and Four in a Row 20 / 16); Intro 34 / 16 / 48; Flash 34; Results 48 / 26 / 16 (buttons at 26); waiting panel 20 / 16 |
| Contrast at least 4.5:1 | Pass: Text on PanelLight 13:1; Muted on Ink 7:1; OnAccent on Accent 11:1; OnAccent on WoodRim (brass plate) 5.4:1; white on Badge 5.3:1 ("Sure?" and the urgent badge; never white on Bad); identity colours on Ink for names at 34 px and the marquee at 26 (the lowest, Purple, is 5.4:1) |
| Colour never the only signal | Pass: turn = ring + "Your turn" + card lit; side = chip colour + position (opponent at the top, you at the bottom; left player left) + "You" tag; urgent = red + a ticking number + sound; armed = "Sure?" + bar; win line = glow + chase |
| Reduced motion | Pass: every feedback row has a fallback; same rects |
| Flashes | Pass: nothing over 3 Hz in any mode (`GameFx.blink` clamp, spec GG-j) |
| Thumb zones | Pass: on phones the engine touch controls are off; the bottom corners hold our own controls; Leave is top-right, away from mashing thumbs |
| Gamepad and keyboard | First focus: Done when shown, else Leave; B or Esc arms Leave (a second B confirms); game keys unchanged |
| No chat, little reading | Pass: cover-the-words test below |

**Ethics check** (`player-motivation`) —
| Line | Result |
|---|---|
| No loss-framed pressure | Pass: the turn timer is gameplay; no "you lost X" copy; a loss shows a muted "+0" with no sound |
| No grinding to exhaustion | Pass: daily caps and repeat-opponent notes stay visible on Results |
| Purchases separate from play | Pass: no plus, shop link or Robux icon on any game screen or on Results; the HUD plus stays hidden while Results is open (D7) |
| No pay-to-win | Pass: presentation only |
| Paid random items | Not applicable: no wheel or odds surface here; no prize preview after a match |
| Social pressure positive | Pass: the opponent card is neutral; "Their point", never shaming; no spectator or rank comparison added |
| A 9-year-old with no Robux | Pass: pictograms, one-word buttons, the accidental-leave guard, no paid element |

**Text budget** (words visible at once; names, numbers and game names exempt; the mockup counts each frame the same way):
| Surface (device, state) | Words | Limit | What replaced the rest |
|---|---|---|---|
| Board, your or their turn (all devices) | 4 ("You", "Your turn", "Leave") | 20 | "You are red · Taken: you 3 · them 2" (8 words) became the side chip and pips; "(you)" became the tag |
| Board, first turn | 4 + 6 (Checkers hint) = 10; Mancala 9; Four in a Row 9 | 20 | Mancala's 14-word footer became a 5-word hint, shown once |
| Checkers mid-jump, first time | 4 + 5 + 1 = 10 (later 5) | 20 | the target ring demonstrates it |
| Snake play | 2 ("You", "Leave") | 20 | "Arrow keys / WASD, or swipe. 1 ticket per 5 fruit." became the intro pictogram; "Fruit: 3 · Best 9" became two pills |
| Snake intro | 2 + 2 ("Swipe", "Go!") = 4 | 20 | |
| Bagel Tennis or Brick Buddies play | 2 (+ a flash of 1-2) | 20 | 13-word and 10-word key footers became a lit drag zone |
| Brick Buddies intro | 2 + 5 + 1 = 8 | 20 | |
| Basket Toss intro | 2 + 3 + 1 = 6 | 20 | all-caps "AIM / HOLD / SHOOT" became sentence-case pictograms |
| Run and Escape play | 4 ("You", "Leave", "Jump", "Blast") + door "Exit" = 5 | 20 | |
| Racers play (practice) | 4 ("Leave", "You", "mph", "Practice") | 20 | "Practice run. Steer: A/D or arrows." became the "Steer" pictogram |
| Snack Drop play | 1 ("Leave") (+ "Stunned!") | 20 | the 13-word intro became 2 pictograms; "Score 0 / Snacks 0" became icons |
| Snack Drop intro | 1 + 2 + 1 = 4 | 20 | |
| Flash layer | at most 3 ("5 in a row!") | 6 | |
| Waiting panel | 5 ("Waiting for a player", "Leave"); lobby 3 | 6 | "Starting in 12s · more players can join" (7 words) became "Starts in" + the empty seat discs |
| Results, worst verbatim | title 3 + detail 4 + best 3 + note 11 + buttons 2 = 23 | 20 | **over** (C4), and the note is an 11-word sentence, over the 8-word limit |
| Results, worst mapped (C4 option b) | 3 + 4 + 3 + 5 + 2 = 17 | 20 | the note becomes at most 5 words and an icon |

**Immersion** —
| Surface | Hero visual (art, not text) | Diegetic link | What moves, and when | Arcade materials |
|---|---|---|---|---|
| Shell | the Play area, framed as its home | the frame is the table's wood, or the glow of the machine you sat at (D5) | the ring steps; cards light on a turn change | marquee bulbs (ring, marquee bar), neon trim, wood band |
| Checkers | the wooden board with drawn crowns | the cafe table | slides, captures | wood, brass name plate |
| Mancala | the carved board with stones | the cafe table | sowing hops | wood, stones |
| Four in a Row | the standing grid with discs | the cafe table | drops, the win-line chase | wood, glossy discs |
| Snake | a glowing snake on a dark screen grid | the lime cabinet | the snake | CRT glass, lime tube |
| Bagel Tennis | a night court with a bagel for a ball | the cyan cabinet | the rally | neon court lines |
| Brick Buddies | the rainbow brick wall | the orange cabinet | bricks pop | neon, glossy bricks |
| Basket Toss | hoop and net over a wood floor | the orange cabinet | shot arcs | net, backboard |
| Run and Escape | the corridor with the exit door | the purple cabinet | the runner | neon door sign |
| Mountain Racers | the 3D mountain road | the cyan cabinet | the race | windshield bezel |
| Snack Drop | the 3D catch floor | the Sun cabinet's floor | snacks fall | strips with Sun trim |
| Intro | the marquee card (name in neon, bulbs) | the cabinet's top marquee | one chase lap, digits | bulbs, neon type |
| Results | the gold ticket stub and the Spin! meter | tickets fly into your counter | count-up, fly, dashes | ticket stubs, bulbs |
| Waiting | the seat discs (you, an empty dashed seat) | the seats at the table | the seats fill | bulbs, trim |

- **Cover-the-words test: pass.** You see a board between two faces, a lit ring around one face, a white flag top-right, and big buttons under your thumbs with arrows and a lightning bolt. At the end there is a gold ticket and a filling pink ring.
- **Mockup critique against the token plan** (what I found, and what I changed or flagged):

| Finding | What happened |
|---|---|
| The narrow L Four in a Row card overflowed with "You" + "Your turn" | fixed by the tag rule |
| The Racers "Practice" pill overflowed the 132 px rail at 20 px | now 16 px |
| The portrait solo pills collided | they became a right-aligned list inside the card, with the name box capped at 100 |
| Basket Toss and Brick Buddies share orange, and Bagel Tennis and Racers share cyan | the marquee art and the play-area art tell them apart; accepted (D5) |
| Snack Drop's Sun trim sits next to the gold score star | C6 |
| The tablet board footer is empty except during a hint or a mid-jump | accepted: it keeps Done's place fixed |

- **Design lens on the mockup** (`docs/design-review-lens.md`):

| Question | Result |
|---|---|
| Q1 grounded | Pass: wood tables, cabinet glow, marquee bulbs, brass plate, ticket stubs; no cream |
| Q2 one hero | Pass: Play on every screen, the stub on Results |
| Q3 typography | Pass: one family in play, a 26 / 20 / 16 scale, no all caps (today's "AIM", "JUMP" and "SNACK DROP" go) |
| Q4 structure means something | Pass: the ring = turn, pips = captures or points, chip = side, stripe = paddle colour, rail side = the paddle's side; the VS badge was cut |
| Q5 motion | Pass: one orchestrated moment per phase (the intro chase, the Results payout); everything else answers an event |
| Q6 copy | Pass: sentence case, imperative hints. One finding: Results notes stay long until C4 |
| Q7 tokens first | Pass: the plan above; the critique found the gold-ring overuse and the VS badge |
| Q8 quality floor | Pass by arithmetic at three sizes; the measurement is owed by `ui-reviewer` |
| Q9 generic defaults | Watch: both players' cards are the same component. Position, side colour and the "You" tag tell them apart, not decoration. Results' stub is an object, not a number on a gradient |

**Usability and consistency self-check** (rubric in `hangout-ui-style`). Reference screens:
- `src/client/WheelMenu.luau`: the wheel list (cabinet trim, bulbs, goal meters).
- `src/client/Results.luau`: cabinet panel, marquee, big stub, chunky buttons.
- The HUD, `src/client/Door.luau` + `Main.client.luau`: stub counter, round plus, sticker meter.
- `docs/ui/menus-kit-pass.md`, for the plate, the Close position and button sizes.

| # | Answer | Matches | Tokens and parts |
|---|---|---|---|
| U1 purpose in 3 s | the board or court fills the screen between two faces; the marquee names the game | HUD doors (a picture first) | `UI.GameColors`, `tableBezel`, `neonTrim` |
| U2 one primary | no primary in play; Done (Checkers mid-chain) and Again or Done (Results) are the only Accent buttons; Leave is secondary, armed Badge-red | wheel list (gold only when you can act) | `chunkyButton` roles; `Accent` |
| U3 labelled buttons | "Leave" + flag, "Done" + check, "Jump" + up chevron, "Blast" + bolt, steer pads with chevrons; no bare "OK" | menus Close and Back | `DrawnIcons` |
| U4 44 px, 8 px, thumb reach | table above; Jump, Blast, steer and drag at the bottom of the rails or the deck; Done in the bottom-right rail | Results buttons | `Config.UIKit.MinTap` 44; thumb 88 in `GameLayout` |
| U5 nothing hidden | layout map, no-overlap table, toasts queued, TouchGui off, Results clear of the counter | Modal on menus | `LayoutRegion`, `IntendedOverlap` |
| U6 answers in 0.1 s | press pop and `BrickPop` on every button; `Denied` on illegal taps; spinner on a confirmed Leave | Results, wheel list | `PopScale` 0.94 |
| U7 every state | the states table and the state x device table | wheel brief state list | `GameScreenFixtures` |
| U8 no dead ends, focus | Leave everywhere, in the same place per mode and always confirming; Results always has a button; focus order given | menus Close top-right | |
| U9 short copy | text budget table; `GameCopy` checked by `ArcadeKit.wordCount` | wheel plate messages | |
| U10 numbers readable | pills 26 (fit rule to 20), seconds badge, stub 48 to 26, separators, a ticket icon beside every gain | HUD stub | `Config.UIKit.Stubs` |
| U11 cost known first | nothing costs anything here; Leave shows what it does before it acts ("Sure?") | | |
| U12 confirm destructive | Leave: two taps within 0.4-3 s (D4) | | `ConfirmSeconds`, `ConfirmGuard` |
| S1 tokens | `UI.Colors` Ink, Panel, PanelLight, Text, Muted, Accent, AccentDeep, OnAccent, Good, Bad, Badge, Red, Blue, Wood, WoodRim, Outline, White; new Purple and Sun; `UI.GameColors`; `UI.PlaceColors.Wheel` (meter); sizes 16 / 20 / 26 / 34 / 48; radii 999 / 8 / 12 / 16; spacing 4 / 8 / 12 / 16; game art colours in each file's `COLORS` table | | |
| S2 kit parts only | chunkyButton, pill, bulbs, neonTrim, tableBezel, ticketStub, cabinetPanel, icon, DrawnIcons. No `UI.button`. No raw `TextButton`, except the board input catcher and the drag zones, which carry no text (role `input`) | | |
| S3 matches references | cabinet trim and bulbs as on the wheel list; Results the same panel family; Leave in the Close position of menus; chunky buttons the same sizes as Results | WheelMenu, Results, menus-kit-pass | |
| S4 nothing prototype | no default buttons (End turn and Exit go), no glyph arrows (◀ ▶ × ↔ 💥 💫 ♛ go), no all caps; pending pictorial icons fall back to glyphs (GG-g blocked) | | |
| S5 neon-arcade feel | trim, bulbs, marquee, wood tables, stub | | |
| S6 shared motion and sound | press pop, reward pop 0.25 s Back Out, the Sfx in the feedback map, `UI.reducedMotion()` | | `GameFx` |
| S7 contrast and colour | see Accessibility; white text never on Bad | | `Badge` |
| S8 top-game polish | every game has a framed hero, depth (bezel, glow, gradient), controls with icons, motion on events. Remaining risk: glyph fallbacks until B1 | | |

**Quality score** (Clarity / Feedback / Reward moments / Visual appeal / Motivation without manipulation / Mobile and access / Polish and cost / Immersion / Text load):
| Screen | Cl | Fb | Rw | Va | Mo | Ma | Pc | Im | Tx | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| Shell (cards, ring, Leave) | 5 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 5 | Rw: turn start and captures are small moments; that is right for a frame |
| Checkers | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 5 | Ma: hit circles are invisible; the pure check carries them |
| Mancala | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 4 | Tx 4: many pit counts at once |
| Four in a Row | 5 | 4 | 4 | 4 | 5 | 5 | 4 | 4 | 5 | |
| Snake | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 5 | |
| Bagel Tennis | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 5 | Im needs the night court (C7) |
| Brick Buddies | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 5 | |
| Basket Toss | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 4 | Tx 4: eight flash words |
| Run and Escape | 4 | 4 | 4 | 4 | 5 | 5 | 4 | 4 | 4 | |
| Mountain Racers | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 4 | Va depends on the 3D view (not in scope) |
| Snack Drop | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 4 | |
| Results | 5 | 4 | 5 | 4 | 5 | 4 | 4 | 4 | 4 | **Tx 3 with verbatim notes (C4); 4 once mapped** |
| Waiting panel | 4 | 4 | 3 | 4 | 5 | 4 | 5 | 4 | 5 | Rw 3 justified: nothing is earned while waiting |

Notes:
- **Visual appeal is 3 on every screen while the B1 glyph fallbacks show** (fruit, donut, bowling ball, bolt, flame, star, timer): the icon styles mix. The fix is the upload, not the design.
- **Immersion and Text load are 4 or more everywhere except Results with verbatim notes.** That needs C4. If Daniel keeps the notes verbatim, Results ships at Text load 3, justified because they are policy text the server owns (D6).

**New tokens/components** (the main session adds them; never inline):
- **`src/shared/GameLayout.luau` (pure):**
  - `mode`, `family`, `compute(safe, gameType, view, opts)` and `results(safe, opts)`, returning the rects in this brief.
  - `hitCircles(play, centres)` instead of `hitBoxes` (correction 6).
  - `fitSize(text, width, sizes)` for pills (or `ArcadeKit.fitSize`).
  - Layout constants live here: margins 8 / 16, gap 8, rail minimum 132, thumb 88, card heights 72 / 104 / 146, chip 40, bar 52, deck 140 (P) / 96 (T), footer 64, intro 208, tag-in-name threshold 126.
- **`src/shared/GameCopy.luau`:** the copy table, plus `shortNote(note)` if C4 option b is approved (patterns for every `TicketService` and `StationService` note format, locked by a spec).
- **`src/shared/GameScreenFixtures.luau`:** the states table.
- **`src/client/GameFx.luau`:** pop, burst, popup, confetti, trail (pooled), move, and blink (clamped to `MaxFlashHz`), all reduced-motion aware.
- **`src/client/DrawnIcons.luau`:** chevron left, right and up; white flag; close; crown; wind arrow; pip; multi-ball; wide paddle; boom burst; check; door; star ring; arrow keys; limit.
- **New colours:**
  - **`UI.Colors.Purple`** = (160, 100, 255) and **`UI.Colors.Sun`** = (255, 210, 60), the `VenueStyle` cabinet glows.
  - **`UI.GameColors`** (GS0-e): Snake Green (= Lime), SpellVolley Cyan, BrickBuddies Orange, BasketToss Orange, RunEscape Purple, MountainRacers Cyan, SnackDrop Sun.
- **`UI.setButtonState(button, "armed")`:** Badge fill, white text, the drain bar child (declared). `ROLES.destructive.bg` becomes `Badge` (correction 3).
- **`UI.pill`:** TextSize 26 with the fit rule (steps to 20, or 16 for a word pill in a 132 rail); `MinTextSize` 16.
- **`UI.countdown`:** restyled into the intro card ("Go!", 48 px, identity colour), or replaced by `GameShell:intro(opts)`.
- **`GameShell` parts:** `playerCard(variant)`, `turnRing` (`UI.bulbs` ring: 10 bulbs, radius 28, size 6, cream lit, Bad urgent), `secondsBadge`, `sideChip`, `leaveButton` (confirm), `marquee` (bar, header), `hint` region, `deck`, `intro`, `flash`.
- **`Config.UIKit`** (from the spec): `ConfirmSeconds = 3`, `ConfirmGuard = 0.4`, `TurnBulbs = 10`, `UrgentSeconds = 5`, `MaxFlashHz = 3`, `TrailDots = 6`. **`Config.Hud.ResultsSeconds = 8`**.
- **`Icons`** (B1, white PNGs): star, timer, flame, fruit, snack (donut), bowling ball, mower, bolt, swipe hand.
- **Reused from menus-kit-pass** (K0, which ships first, D9):
  - chunkyButton draws `UI.icon` as a child, with a fixed text size
  - ticketStub clipping and growth (`opts.grow`, `maxWidth`, `stubFontSize`)
  - `ArcadeKit.formatShort`
  - `Glyph = true` on icon glyph labels (the size histogram skips pictograms)
  - the `GameDisc` pattern of the K5 game rows (Results and the waiting panel)
  - the plate's Close position, which sets Leave's position
- **Not reused:** `MenuLayout` (GameLayout is its sibling), heroBay, kitTile, rarityKey.

**Acceptance criteria** — [ui], measured with `overlap-audit.luau` and `measure-ui.luau` on 750x381 (safe 750x323), 401x778 (401x720) and 1375x1032 (1375x974), in every state the slice touches:

*GS0 Shell*
- [ ] GS0-UI-1 (GG-k, GS0-a) Every region rect equals this brief's tables within 1 px for all ten games x three devices; Play is at least the minimum table.
- [ ] GS0-UI-2 (GG-c) 0 unintended overlaps, own gui and all guis, in intro, your turn, their turn, urgent, confirm and ended; the intended pairs carry exactly the reasons in the intended-overlap table.
- [ ] GS0-UI-3 (GS0-b) Cards: a 20-character name truncates with "…" at 20 px (TextFits true, no scaling). The "You" tag shows only on yours, in the name row where the info column is under 126 px. No "(you)" in any label.
- [ ] GS0-UI-4 (GS0-c) The ring shows `ceil(10 x left / TurnSeconds)` lit bulbs. At 5 s or less the ring is Bad, the badge is Badge, and `WallBounce` plays once a second, on your turn only. `PaddleHit` plays once when your turn starts. 0 running tweens 2 s into a turn.
- [ ] GS0-UI-5 (GS0-d) Leave first tap: "Sure?" within one frame, Badge fill, contrast 5.3:1; reverts after 3 s ± 0.1; a second tap fires exactly one forfeit.
- [ ] GS0-UI-6 (GG-a) Leave is 120x44 (P 112x44) at the top-right of its mode on every game.
- [ ] GS0-UI-7 (GS0-g, GG-d) The intro card is at most Play.w - 16 wide and 208 tall, and uses only 34, 16 and 48 px; the Flash layer uses only 34.
- [ ] GS0-UI-8 (GS0-f) With a game open on a phone: `TouchGui.Enabled` and `ContextActionGui` are false, and a `Notice` fired mid-game shows only after the screen closes.
- [ ] GS0-UI-9 (GG-d, GG-b) Every game surface shows at most 3 text sizes from {16, 20, 26}; no label under 16.

*GS1 Results and waiting*
- [ ] GS1-UI-1 (GS1-a) The Results card is 550x307 at (192, 8) on L, 385x340 at (8, 190) on P, and 560x320 centred on T. The Note-to-Buttons gap is at least 4 px for gains 0, 7, 1,234, 12,345 and 1,234,567, with 0-2 note lines, with and without a best line and replay.
- [ ] GS1-UI-2 (GS1-a) The stub width and size match the stub table; the value is at least 2 px clear of the perforation.
- [ ] GS1-UI-3 (GS1-b, GS1-c) Buttons are "Again" (primary) + "Leave" (quiet), or "Done" (primary). `ShopPlus.Visible` is false while the card is up; no plus or Robux icon on the card.
- [ ] GS1-UI-4 (GS1-g) The card is at least 8 px clear of the HUD counter on all three devices.
- [ ] GS1-UI-5 (GS1-d) The worst detail and note strings fit in at most 2 lines at 16 px (TextFits true).
- [ ] GS1-UI-6 (new) The meter count ("n/50") sits beside the meter, equals the HUD Spin! door's count, and fits in 48 px.
- [ ] GS1-UI-7 (GS1-f) The waiting panel rect matches the table; at most 6 words; Leave 112x44 with the confirm; no TouchGui overlap (stepped aside).

*GS2 Board games*
- [ ] GS2-UI-1 (GS2-a) Checkers cells are 36 / 46 / 86 px. Hit circles of radius 22 sit on the legal centres, pairwise clear (pure check). A tap outside every circle plays `Denied` and changes nothing.
- [ ] GS2-UI-2 (GS2-b) Done (160x52) is visible only mid-chain, in its reserved slot. The chain hint shows once per session. Capture pips sit under the name; the crown is a `DrawnIcons` shape.
- [ ] GS2-UI-3 (GS2-c) Four in a Row columns are 48 / 52 / 114 wide. A touch press shows the ghost disc. The win line glows with one chase and no colour swap.
- [ ] GS2-UI-4 (GS2-d) Mancala pits are at least 46 px; store counts at 26, pit counts at 16; no footer text.
- [ ] GS2-UI-5 (GS2-e) The ended board stays under Results for 1.5 s (declared layer).

*GS3 Live arcade*
- [ ] GS3-UI-1 (GS3-a) L Play is 454x284 (Bagel Tennis) and 409x307 (Brick Buddies).
- [ ] GS3-UI-2 (GS3-b) Only your TouchA is live: 132x143 (Bagel L), 154x143 (Brick L), 385x140 (P). Finger Y (Bagel) or X (Brick) maps linearly onto the paddle's range.
- [ ] GS3-UI-3 (GS3-c, GS3-d) Special bricks are drawn icons; Bagel points are 3 pips per card; Brick shows a level pill (on P in the bar, its marquee name at 20); the L target pill shows a trophy and 3.

*GS4 Replay arcade 2D*
- [ ] GS4-UI-1 (GS4-c) Run and Escape Jump and Blast are 132x107 (L), 160x140 (P) and 200x96 (T), never over Play. The first-gap pulse is at most 2 Hz, 3 pulses, static with reduced motion.
- [ ] GS4-UI-2 (GS4-b) The Snake intro pictogram is "Swipe" on touch and "Arrows" on keyboard; a swipe that starts on a rail still turns the snake.
- [ ] GS4-UI-3 (GS4-d) Basket Toss: no all-caps strings; wind drawn as `DrawnIcons` arrows; a "3" floor mark drawn.

*GS5 Replay arcade 3D*
- [ ] GS5-UI-1 (GS5-b) Steer pads are 132x115 (L), 188.5x140 (P) and 300x96 (T), with drawn chevrons. Place and speed sit in the chips, pills and strip, never over the 3D view. The "Practice" pill fits its rail at 16 px.
- [ ] GS5-UI-2 (GS5-c) Snack Drop HUD rects match the table on three devices; on portrait, Score and Timer are at least 8 px apart; the intro is at most the safe width minus 32.
- [ ] GS5-UI-3 (GS5-d) Every Snack Drop blink is at most 2 Hz; "Stunned!" has a drawn star, no emoji.

**Decisions for Daniel** (my recommendation on each):
| Decision | Recommendation |
|---|---|
| D3 Checkers cells | **Change to 36 px with hit circles** (correction 6): 38 px plus a visible wood band does not fit in 307, and square boxes overlap whatever the cell size |
| D4 Leave confirm | Agree (two taps, 3 s window), extended to the waiting panel's Leave for consistency |
| D5 cabinet glow | Agree, with C6 for Snack Drop |
| D6 server copy verbatim | **Challenge** (C4) |
| D7 no plus on Results | **Confirm**, and add "on a results card" to the plus lesson's exceptions |
| D9 after menus-kit-pass K0 | Agree; GS0 needs K0's icon-as-child and fixed button text sizes |

**Conflicts with the spec:**
- **C1 Leave position.** The spec puts Leave in the portrait action row and the tablet footer. I put it **top-right in every mode** (L right rail top, P marquee bar, T header):
  - it matches every menu's Close
  - it stays out of the thumb zone where Jump and steer are mashed
  - Done gets the bottom-right to itself

  The confirm stays either way.
- **C2 Mancala rails** go from 160 to 132, so Play grows from 398x221 to 454x252 (pits 48 instead of 46). It is still above the minimum, so no spec row fails.
- **C3 Results card size.** 550x307 (L), 385x340 (P) and 560x320 (T) replace 400x284 / 369x290 / 400x290 (menus-kit-pass). Arithmetic: on P, a 2-line detail, a best line and a 2-line note need 298 px; the old card has 266.
- **C4 Results notes.** Verbatim notes reach 23 words with an 11-word sentence, against the 20-word and 8-word limits. Options:
  - (a) verbatim, and Results' Text load is 3
  - (b) **recommended:** `GameCopy.shortNote` maps each known server format to at most 5 words plus an icon (the copy table), locked by a spec over the `TicketService` and `StationService` formats, with no server change
  - (c) the B3 server card
- **C5 Hit boxes** become hit circles (correction 6); GS2-a's "boxes are disjoint" becomes "circles are disjoint".
- **C6 Snack Drop's Sun** is almost the gold Accent. Sun appears only on the marquee, the trim line and the timer ring, never as a fill or on a button. Daniel to decide whether that is enough, or whether the cabinet glow moves warmer (world art, a separate card).
- **C7 Bagel Tennis court art:** today it is a pale court (240, 248, 255). A night court (deep navy, cream lines, a glowing bagel ball) matches the Ink cabinet screen. This is an art change inside GS3.
- **C8 Steer pads** are 115 tall on L, bottom-aligned in both rails, not "the full height below the cards". The left rail's racer chips take the top, and symmetric pads read as a pair.
- **C9 Waiting panel:** TouchGui steps aside while you wait (you are seated; Leave replaces jumping up). Without it, the bottom-centre panel meets the dynamic thumbstick area on phones.
- **C10 GG-d "1 size for the flash/countdown layer":** the intro card is its own surface with 3 sizes (34 name, 16 captions, 48 digit); the Flash layer has 1.
- **C11 Portrait anchoring:** games with a deck are anchored to the bottom, not centred, so the deck is under the thumbs.
- **C12 Hints are shown once per session,** not once ever: this card has no save-data change.
- **C13 Brick Buddies on portrait** puts its level pill in the marquee bar and drops the marquee name to 20 px; Bagel Tennis shows no target pill on portrait (the pips carry the target).

**Mockup** — docs/ui/games-ui-overhaul.html
