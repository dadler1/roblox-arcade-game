# HUD centring audit: phase 1 findings (R-0049)
Session `hud-centring` · 2026-11-17/18 · pack `docs/cards/hud-centring-audit.md` · scope: the always-on HUD (ticket readout, shop "+", earned-today bar, doors, Goals/Gift badges, Spin! ring, tournament banner, hint line, toasts). Windows and games are later passes. No game code was changed.

**Findings: 11 (3 Major, 8 Minor).** Everything else measured is centred: icon and word of every door are on their hit box's centre (dx = 0.0 px for all 7 doors at all three sizes), the top row and the bottom row each have equal left and right margins, bottom doors share one baseline, the hint line is centred on the screen. The three Majors are visible by eye in the captures below.

## How this was captured
- Studio MCP and scripts only, no computer-use input. Device simulator: iPhone 17 Pro landscape (750x381, hud safe area 750x323), same device portrait (401x778, hud 401x720), iPad Pro M5 (1375x1032, hud 1375x974). One playtest per size under the Studio lock (three stretches), states set with `DevCommands` (`resetProfile`, `tickets`, `pool`, `gift ready`, `quest unlock/reset`, `tournament open`, `seat`/`stand`).
- Numbers come from `scripts/studio/hud-centring-audit.luau` (new, read-only; run in the Client datamodel; HUD pixels = `Hud` ScreenGui origin, which sits below Studio's top-bar inset). Touch-off layouts and the "every present set" margins come from `DoorLayout.slots(size, present, touch)` run in Lune (a throwaway script, deleted after the run).
- **The phone captures are squashed:** the Studio capture is the whole viewport scaled to 627x288 (750x381) and 288x627 (401x778), so x and y scale differ (about 0.84 and 0.76 at 750x381) and circles look flat. The tablet capture is uniform (1146x860). Read centres from the numbers, layout and overlap by eye.
- **Sync check:** Studio's `Main` script (26329 chars) differs from the repo's `Main.client.luau` (26687); `Config`, `DoorLayout`, `HudLayout`, `PoolLayout`, `TournamentLayout`, `CloseLayout`, `HudStepAside`, `Doors`, `Door`, `AuraChip`, `Progress`, `Tournament`, `FirstHint` and `UI` match the repo byte for byte (`compare-hashes` logic on those 14 scripts). `push-scripts.py` could not serve the file (the Studio HTTP allowlist only allows port 34891, held by another session's backup receiver). So the captures run the pre-corner-marks `Main`; the corner marks themselves (Goals "!", Gift "!") do show. A re-capture after phase 2 should run on a synced place.

## Captures: what I saw (every file opened with the Read tool)
Files are in `docs/reviews/hud-centring-audit-frames/`. A state is a combination because one playtest covers many dev-command states; the measured line next to each says exactly what was showing.

### 750x381 (phone landscape)
| Frame | What I saw |
|---|---|
| `750-01-idle.jpg` | Ticket pill "27" with the "+" to its right, empty earned-today pill under the pill only, four doors top right on one row, Goals over Gift left, Spin! right, hint line centred. The number sits hard against the coin and the right half of the pill is empty; the hint panel covers the Goals "!" badge. |
| `750-02-100k-spin-full.jpg` | "100K" fills about 55 percent of the pill, still left-weighted; Spin! shows the full ring (50/50) in green dashes, centred on its art; hint line sits just above Goals, badge half hidden. |
| `750-03-123k-banner.jpg` | "123K" as above. The AURA tournament banner is docked in the strip between the "+" and Help with 8 px each side, but the hint panel under it is centred on the screen, so the two stacked panels have different centres and widths (banner 29 px left of the hint). Hint top touches the banner's bottom edge. |
| `750-04-1digit-bar-part.jpg` | "5": the coin and the number sit at the far left of a 136 px pill, about two thirds of the pill is empty. Earned-today bar half full, centred on its pill. Docked Tournament banner (2-line variant, 52 tall). |
| `750-05-bar-full-gift-badge-questtoast.jpg` | Bar full with the tick at its top-right corner, Gift "!" on the Gift art. A quest-toast panel is up under the banner as an empty dark rectangle, no text, no icon, covering the Goals door. Banner text wraps with "· 0/4" starting line 2. |
| `750-06-badges-hint.jpg` | Goals "!" and Gift "!" both on the art's top-right corner; hint panel again covers the Goals badge. Spin! ring dim, 50/50. |
| `750-07-goals-gift-hidden.jpg` | Goals and Gift gone: Spin! alone at the bottom right, the whole bottom left is empty (thumbstick only). Top row unchanged. |
| `750-08-results-card.jpg` | Snack Drop results card up, HUD hidden except the ticket pill; the Tournament banner is drawn over the card's top-left corner and clips its title area. |
| `750-09-hud-returned.jpg` | HUD back after the game: all four top doors, Goals alone at the bottom left (Gift not ready), Spin! right, bar full with tick. A long hint wraps to two lines inside the same panel height; centred. |

### 401x778 (phone portrait)
| Frame | What I saw |
|---|---|
| `401-01-idle.jpg` | Pill, "+" and bar top left; the doors in a right-aligned 2x2 grid (Emotes/Style over Help/Battle); hint panel centred and wide; Goals over Gift bottom left, Spin! bottom right at 12 px margins above the thumb zone. Number hugs the coin; right half of the pill empty. |
| `401-02-123k-bar-part-gift-badge-toasts.jpg` | "123K". Two toasts cross-fading on the same spot: "Gift ready! Tap to open" under "Aura Rookie…", text on text, unreadable. Both badges on. |
| `401-03-1digit-bar-full-badges.jpg` | "5" at the far left; bar full with tick; hint centred; badges on both doors. |
| `401-04-goals-gift-hidden.jpg` | Goals and Gift gone; Spin! alone at the bottom right, left side empty above the thumbstick. |
| `401-05-banner-open.jpg` | The tournament banner is pushed to the right: its left edge is at x94, right edge 8 px from the screen edge, while the hint panel under it is centred (x40 to x360). The banner looks shoved right and the two panels have different edges. |
| `401-06-results-card.jpg` | Results card up; the banner floats over the card's top edge. (The card did not close from `("menu", "close")`, so "HUD returning" was not captured at this size.) |

### 1375x1032 (tablet / desktop size, touch on)
| Frame | What I saw |
|---|---|
| `1375-01-idle-goals-gift-hidden.jpg` | Four larger doors top right, readout 170x55 top left, hint centred, Spin! bottom right and nothing bottom left. Number "27" hugs the coin; right half of the pill is empty. |
| `1375-02-123456-bar-part-badges-questtoast.jpg` | Full "123,456" (no K on a tablet) fills the pill better but still left of centre; Goals over Gift now bottom left at 250 px in; an empty dark toast panel is centred at the top (440x52, no text). |
| `1375-03-badges-hint.jpg` | The toast gone, hint panel centred; badges on both doors; Spin! ring full. |
| `1375-04-1digit-bar-full-banner.jpg` | "5" far left; banner floating centred on the screen (not docked) with the hint panel under it; banner 420 wide, hint 360 wide, both centred, so their edges differ by 30 px each side. |
| `1032-00-tablet-portrait-idle-bonus.jpg` | Bonus: the iPad held upright (1032x1375, wide layout). Everything follows the same rules as 1375x1032; the pill and bar read as the same left-weighted pair. |

## Findings table
Severity: Major = visible by eye in a screenshot (rubric R12), Minor = measured or small. `Decision` = a design choice for Daniel, asked in chat per his rule; the rest are clear-cut and go into phase 2.

| # | Element | Size | State | Seen (what) | Measured (px off; margin L vs R) | Cause (file) | Fix | Decision needed? |
|---|---|---|---|---|---|---|---|---|
| 1 | Ticket pill: coin + number | all three | every state | Number is left-aligned next to the coin; the pill's right half is empty for short balances, so coin + number are not centred in the pill (R4) | Ink centre against the centre of the space right of the coin: "5" -34.5, "27" -27, "50" -27.5, "100K"/"123K" -15 (750); tablet "27" -37, "5" -46, "123,456" -16. Coin + number group centre against the pill centre: "5" -36 px (44 vs 80) | `UI.ticketStub` (arcade kit) lays the value `TextXAlignment.Left`; pill widths `Config.UIKit.Stubs.hud` (136) / `hudTablet` (170) | Centre the coin + number group in the pill (or centre the number in the space right of the coin) | Yes: left-aligned coin + number is a common pattern; centring changes how the counter reads |
| 2 | Hint line over Goals door | 750x381 | hint shown (first session), with or without the banner | The hint panel covers the Goals "!" badge and, with the banner open, the top of the Goals art | Hint y84-136, Goals badge y127-151, Goals art y131-193: 9 px over the badge, 5 px over the art; with the banner open the hint is y98-150, 19 px over the art. x ranges overlap (hint 195-555, Goals 200-272). 401x778 and 1375x1032: no overlap | `Doors.below()` / `DoorLayout.slots` return the bottom of the TOP doors only; the compact bottom-left column starts at y131 and the hint ignores it | The hint line and toasts clear the top of the bottom-left column when they share its x range (a layout rule in `DoorLayout`) | No |
| 3 | Tournament banner on a phone held upright | 401x778 | banner open | Banner is shoved right, not centred, not aligned with the hint panel under it | Banner x94-393, centre 243.5 against screen centre 200.5 (+43); left margin 94, right margin 8. Hint panel x40-360 | `TournamentLayout.MenuColumn = 94` keeps the banner clear of a left menu column that no longer exists (`HudLayout.dock` is not used by `Main.client`; the left dock was replaced by the doors) | Drop the column on the narrow layout; centre the banner on the screen axis between equal margins | No |
| 4 | Banner and hint panel share no axis | 750x381, 401x778, 1375x1032 | banner + hint shown | Two stacked panels with different centres and widths look sloppy | Centres 346 vs 375 (750, banner docked), 243.5 vs 200.5 (401), 687 vs 687.5 (1375); widths 272/299/420 against hint 360/320/360 | `TournamentLayout.strip` (docked, narrow, floating: three rules) vs `FirstHint` (screen-centred) | One rule: stack them on one axis and one width, or dock both | Yes: on a phone in landscape the docked banner is what keeps it clear of the "+" and the doors |
| 5 | Earned-today bar narrower than its cluster | 750x381, 401x778, 1375x1032 | always | The bar ends under the pill's right edge while the "+" hangs out to its right, so the left stack steps | Pill+"+" cluster x12-202 (190 wide); bar x12-148 (136). Tablet 235 wide against 170 | `DoorLayout.readout` sizes `poolSize` as the stub, not the cluster | Make the bar the width of the cluster, or leave the step as the design | Yes: the step may be intended (the bar is a secondary readout) |
| 6 | Lone Spin! row | all three (touch) | Goals and Gift hidden | The bottom row has one element and no counterweight; the left of the screen above the thumbstick is empty | Margins L 442 / R 200 (750); L 281 / R 12 (401); L 975 / R 250 (1375). Present: Goals+Gift (200/200), Goals alone (200/200) | `DoorLayout.slots`: Gift and Goals are optional; nothing fills the column | None needed by rule (the margin rule is edge to edge per element); a design call | Yes |
| 7 | Quest toast shell | 750x381, 1375x1032 | right after `gift ready` / quest unlock | An empty dark rounded rectangle appears under the readout/banner for about a second, no text or icon | 440x60 at x155-595 (750), 440x52 at x467-907 (1375), centred on the screen; its children were gone before a text probe could run | Unknown; likely the text fades in after the panel (`Quests`/toast code), seen twice in 5 trials | Measure text transparency over time (filmstrip) in phase 2; if confirmed, fade the panel and its text together | No (needs a 1-call recheck) |
| 8 | Overlapping toasts | 401x778 | `gift ready` then the aura toast | "Gift ready! Tap to open" and "Aura Rookie…" are drawn on top of each other, unreadable | Same spot, same size; seen once | `AuraChip` and the generic toast share one spot "the newest one wins" (comment in `Main.client`), but both were alive in the same frame | Confirm it is a one-frame cross-fade; if it lasts, hide the older toast first | No (seen once, needs recheck) |
| 9 | Banner text wrap | 750x381 | docked banner (272 wide) | "· 0/4" starts line 2 under "Tournament 1:37" | 272 px banner, 12 px side margin, Join 64 | `Tournament.luau` text uses the whole line width | Keep "1:37 · 0/4" on one line (shorter heading or smaller gap) | No |
| 10 | Banner over a results card | 750x381, 401x778 | results card up | The banner draws over the card's top-left corner | Banner y12-64 against the card top y≈36 | `Modal.hideWhileOpen(Tournament)` is for menus; the results card is not covered | Hide or move the banner under a results card (a window-pass item) | Out of scope: windows pass; filed here so it is not lost |
| 11 | Gap between pill and "+" | all three | always | Reads fine by eye | 10 px on a phone and a tablet (everything else is on the 4, 8, 12, 16, 24 scale) | `Config.Doors.PlusGap = 10` (documented: the readout swells about 8 px each side when tickets land) | Keep, or set it to 8 and let the swell overlap | Yes (tiny): documented deliberate gap |

## Measured rows (what passes)
All px, HUD pixels. "c" is a centre.

### Rows and margins (the thumb-zone inset is the stated rule)
| Row | 750x323 | 401x720 | 1375x974 |
|---|---|---|---|
| Top: readout L margin / doors R margin | 12 / 12 | 12 / 12 | 12 / 12 |
| Bottom, touch: left element L / right element R (Goals+Gift present) | 200 / 200 | 12 / 12 | 250 / 250 |
| Bottom, touch off (computed): L / R | 12 / 12 | 12 / 12 | 12 / 12 |
| Bottom, Goals+Gift hidden, touch: Spin L / R | 442 / 200 | 281 / 12 | 975 / 250 |
| Bottom doors share a baseline | y311 for Gift and Spin | y530 for Gift and Spin | y958 for Gift and Spin |
| Top doors share a baseline | y12 top, y76 bottom | rows y12-76 and y84-148 | y12-104 |
| Bottom edge gap | 12 | 190 (the touch reserve) | 16 |

### Doors (icon, word and badge against the hit box)
All seven doors at all three sizes: Art dx = 0.0 and Word dx = 0.0 from the box centre. Art/word dy: phone top doors -10 / +23, Goals+Gift -12 / +33, Spin -16 / +50; tablet top doors -14 / +34, Goals+Gift -18 / +49, Spin -18 / +68. Badge: centre dx +23 (phone) / +34 (tablet), dy -35 / -52 from the box centre: it sits on the art's top-right corner, 4 px past the art on the right and top (R-0052's corner mark). Spin! MeterTag dx = 0.0.

### Readout cluster
| Item | 750 / 401 | 1375 |
|---|---|---|
| Pill, "+" and bar tops | pill y12, "+" y12, bar y64 | y12, y12, y75 |
| Pill centre y against "+" centre y | 34 against 34 | 39.5 against 39.5 |
| Coin disc centre against the pill centre y | 34 against 34 | disc centred |
| Bar: coin icon centre y, track centre y, bar centre y | 86, 86, 86 | 102.5 |
| Gaps: pill to "+" 10 (finding 11), pill to bar 8 | 10, 8 | 10, 8 |
| Aura +N slot | not shown (AuraChip is a pulse only) | not shown |

### Hint, banner and doors gaps
| Item | 750 | 401 | 1375 |
|---|---|---|---|
| Hint line centre against screen centre | 375 / 375 | 200.5 / 200.5 | 687.5 / 687.5 |
| Banner left/right gap to "+" and first door | 8 / 8 | n/a (right of the column) | floating: 230 / 110 |
| Door-to-door gap, top row | 8 | 12 between columns (grid) | 12 |
| Goals to Gift gap | 8 | 8 | 12 |

## Not checked (and why)
- Aura chip "+N": a transient pulse and toast, not driven by a dev command in this session; not captured. The `AuraSlot` slot (`DoorLayout.readout.chipPos`) has computed positions only: 12,116 (phone) and 12,138 (tablet).
- Finished-goal tick on Goals and the "Spin! ring with a lit/unlit transition": the ring was captured empty (5/50), partial (27/50) and full (50/50), not the tick.
- "HUD returning after a game" at 401x778 and 1375x1032: the results card stayed up after `("menu", "close")`; captured at 750x381 only.
- Touch off in Studio: the simulator is touch-only. The computed layouts (above) pass at all three sizes.
- A balance of exactly 6 digits: the phone shows "100K"/"123K", the tablet "123,456"; 1-digit, 2-digit and these were captured.
- The Studio place ran an older `Main` script (see sync check).

## Decisions for Daniel (chat)
Findings 1, 4, 5, 6 and 11 are design choices; 2, 3, 7, 8, 9 are clear-cut fixes for phase 2; 10 belongs to the windows pass.

## Phase 1 status
Done: captures at three sizes, measured rows, 11 findings. Stopped. Phase 2 starts after Daniel has seen this file.

## Phase 2 status (session `hud-centring-p2`, 2026-11-18; detail in `docs/reviews/hud-centring-audit-build.md`)
| # | Status |
|---|---|
| 1 | Fixed: coin and number centred as one group (phase 2 commit) |
| 2 | Fixed: hint cut to the room above Goals, toasts in the band right of the column, both clear of the pill and bar (phase 2 commit) |
| 3 | Fixed: banner centred, menu column dropped (phase 2 commit) |
| 4 | Fixed: hint and toasts share the banner's axis and width (phase 2 commit) |
| 5 | Fixed: bar as wide as the pill-and-"+" cluster (phase 2 commit) |
| 6 | Intended, left as designed (Daniel, 2026-11-18); asserted as intended in `hudcentring.spec` |
| 7 | Fixed (R-0050): the quest cards' text drew under their own panel (Global ZIndex order); Toasts gui is Sibling now |
| 8 | Fixed (R-0050): one toast at a time, the newest takes the spot from every kind |
| 9 | Fixed: "1:43 · 0/4" stays on one line |
| 10 | Out of scope (windows pass); its own Backlog card |
| 11 | Intended, left as designed (Daniel); `Config.Doors.PlusGap` asserted |
