# Card pack: Give every game screen one arcade-cabinet look that fits a phone (games-ui-overhaul)
Slug: games-ui-overhaul · Trends brief: current (review by 2026-12-31) · Date: 2026-11-02
Lane: UI
Risk: normal (slices GS4 and GS5 touch the Snake, Snack Drop, Basket Toss, Run and Escape and Mountain Racers client-replay code: review those two at Risk-high strictness, see D8)

Why normal: client presentation only. No game rules, Sim modules, physics, payouts, caps, server code, `Net` remotes, `DataService`, `ShopService`, `ProcessReceipt` or `ProfileSchema` change. **No economy change**: Results only displays what `MatchResult` carries; `economy-analyst` not run. **If a slice finds a server value must change (see blockers B3), stop: that is a separate Risk-high card.**

Quality lessons applied (`docs/quality-lessons.md`): the overlap row (layout map, no-overlap table, every state on three devices, declared `IntendedOverlap`); the usability/consistency row (`hangout-ui-style` rubric); the bar-of-top-Roblox-games row; the icon-style rows (drawn icons, one style, no text glyphs such as "<"); the plus-button row (decided for Results in D7); the prize-wheel visibility row (considered: Results has no wheel or odds surface); mobile-landscape-first (memory); ask-for-approvals-in-chat (D1-D10). The venue aesthetic map applies to world art only; the only borrowing is the cabinet glow colour (D5). Design review lens run by hand on today's screens by `game-designer` and on the mockup by `ui-designer`. The `frontend-design` skill could not be loaded by `game-designer` (no Skill tool).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-11-02, in chat: D2 side rails, D4 two-tap Leave, D7 no plus on Results, D10 icons in code now and PNGs later; then "yes, all recommended" for D1, D3, D5, D6, D8, D9 and C1 to C12. Build order: menus-kit-pass K0 first (D9), then GS0 to GS5; GS4 and GS5 get Risk-high review (D8) |
| Built | [ ] in progress: GS0 shell and GS1 Results/waiting committed (`d9103bb`, `981ac0e`, `941fc95`); image-art pass below |
| Code review (docs/reviews/games-ui-overhaul-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked after build, if Economy lane | n/a (no economy change) |
| Playtested, if player-facing | [ ] |

### Build status by slice (updated by `games-ui-assets`, 2026-11-04)
Art decision (Daniel, 2026-11-04): all game art is image assets; `docs/ui/games-asset-list.md` lists the 7 sprite sheets and 8 frames (15 uploads), `src/client/GameAssets.luau` / `GameArt.luau` are the only way screens use them. Uploads are owned by Daniel's user (the Studio MCP cannot pick the group); the steps to move them are in the asset list.

| Slice | State | Commit | Notes |
|---|---|---|---|
| GS0 shell, GS1 Results + waiting | done earlier | `d9103bb`, `981ac0e`, `941fc95` | the shell now also draws the cabinet frame (plastic bezel + neon line, or wood band) round Play and the rail skins (image art), and has `contextButton` |
| Art: sheets, frames, `GameAssets`, `GameArt`, spec | done | see git log "game art" | 15 images uploaded; `lune run tests/run gameassets` |
| GS2 Checkers, Four in a Row, Mancala | rebuilt on sprites | see git log "GS2" | checked in Studio at 750x381 (harness script mounting the real shell and game); portrait and tablet not yet measured |
| GS3 Bagel Tennis, Brick Buddies | rebuilt on sprites (court, paddles, bagel, bricks, trails pooled) | see git log "GS3" | checked in Studio at 750x381 (Play 454x284 and 409x307); rail drag zone (GS3-b), level pill and point pips (GS3-d) not done; portrait and tablet not measured. Further slices wait for `docs/cards/arcade-games-refresh.md` (Daniel to approve) |
| GS4 Snake, Basket Toss, Run and Escape | todo | | sprites exist in sheets `snake`, `balls` (hoop, backboard, ballOrange), `runner`; replay contract markers and checksum spec come first |
| GS5 Mountain Racers, Snack Drop | todo | | sheets `racers`, `snacks`; Snack Drop must be restyled to the shared cabinet look |

## Acceptance criteria
Devices: 750x381 (safe 750x323), 401x778 (401x720), 1375x1032 (1375x974). "Every state" = intro, play, your turn, their turn, urgent, confirm, ended and, where they apply, mid-jump, sowing, win line, stunned and Results. [ui] criteria are in `docs/ui/games-ui-overhaul.md` (see UI brief below); each maps to the GG/GS rows.

**GG: every screen a slice touches**
- [ ] GG-a [spec] Every tap target is at least 44x44 px in every state on all three devices. Checkers L hit boxes count; buttons are at least 8 px apart.
- [ ] GG-b [spec] Every label has `MinTextSize` of 16 or more, renders at 16 or more and reports `TextFits`.
- [ ] GG-c [spec] No unintended overlap, clipped or off-screen element in any state on any device, on the game's own gui and with every gui together (toasts, HUD counter, TouchGui). Only the declared layers (intro/countdown card, flash words, Results over the finished game, bulbs, pips) overlap.
- [ ] GG-d [spec] At most 3 text sizes per surface. The transient flash/countdown layer is its own surface with 1 size.
- [ ] GG-e [spec] All copy comes from `GameCopy` and matches the copy table. At most 20 words visible, at most 8 per sentence, buttons 1 word or an icon, sentence case, no keyboard words shown on a touch-only device.
- [ ] GG-f [spec] No emoji, text arrows or symbols in the touched source; pictograms come through `UI.icon` or `DrawnIcons`.
- [ ] GG-g [spec] **Blocked on art (B1):** every `Icons` entry these screens use has an uploaded id.
- [ ] GG-h [spec] No `UI.button`, `UI.panel` or raw `TextButton` in the touched files.
- [ ] GG-i [spec] No `Color3.fromRGB` outside the file's top `COLORS` table; identity colours come from `UI.GameColors`.
- [ ] GG-j [spec] `Games/*.luau` uses `GameFx` for motion (no `TweenService`). With reduced motion no tween, particle, shake, trail or confetti runs, and final states show at once. No blink faster than 3 Hz in any mode.
- [ ] GG-k [spec] Every rect comes from `GameLayout`; the Play rect is at or above the minimum table; region frames carry `LayoutRegion`.
- [ ] GG-l [spec] Regression: Results, the wheel list, spin and reveal, and HUD idle still show 0 unintended overlaps on all three devices after kit changes.

**GS0 Shell**
- [ ] GS0-a [spec] `GameLayout.compute` is pure (no Instances) and covers 10 games x 3 devices x views x opts. `GameShell` sizes from it, and `CompactHeight` is read only through `GameLayout.mode`.
- [ ] GS0-b [spec] Each player has a card with avatar, a one-line name with "…" truncation, a side chip, and the "You" tag on yours. No "(you)" appended to the name.
- [ ] GS0-c [spec] The active card shows the bulb ring and seconds. At `UrgentSeconds` or less the ring is red with a WallBounce tick each second. PaddleHit plays once when your turn starts. The ring is static under reduced motion.
- [ ] GS0-d [spec] Leave: the first tap arms it ("Sure?") for `ConfirmSeconds`, then it reverts. A second tap after `ConfirmGuard` and inside the window fires `MatchInput {forfeit = true}` exactly once.
- [ ] GS0-e [spec] `UI.GameColors` has all 7 arcade games, equal to `VenueStyle`'s cabinet glow (D5); board games use `tableBezel`.
- [ ] GS0-f [spec] While a game screen is open, toasts queue and show after it closes, and on phones TouchGui and ContextActionGui are disabled and restored on close.
- [ ] GS0-g [spec] One shared intro and countdown (marquee card with game name, bulbs chase, at most 3 pictograms, "3, 2, 1, Go!") in every game that counts in.
- [ ] GS0-h [spec] The Studio-only harness mounts any game and fixture state from the `DevGameScreen` attribute and fires no remote (asserted).
- [ ] GS0-i [spec] Games not yet converted still play to Results through the old shell API.

**GS1 Results and waiting**
- [ ] GS1-a [spec] Results rects from `GameLayout.results`: 0 unintended overlaps for gains 0, 7, 1,234, 12,345 and 1,234,567, with 0, 1 or 2 note lines, with and without a best line, with and without replay, on 3 devices.
- [ ] GS1-b [spec] Buttons are "Again" (primary) + "Leave" (quiet) with replay, else "Done" (primary). No "OK".
- [ ] GS1-c [spec] No plus, shop link or Robux icon on the card, and the HUD plus stays hidden while it is open (D7).
- [ ] GS1-d [spec] Title, detail and note are verbatim, at most 2 lines at 16 px or more, for every worst-case string format in `StationService` and `TicketService`, with the largest values.
- [ ] GS1-e [spec] Auto-close after `Config.Hud.ResultsSeconds`. The payout settles exactly once when closed early, with reduced motion, and on a loss.
- [ ] GS1-f [spec] The waiting panel is a kit panel with at most 6 words, the lobby number and a chunky "Leave", inside the safe area on 3 devices.
- [ ] GS1-g [spec] Results never overlaps the HUD ticket counter on any device.

**GS2 Board games**
- [ ] GS2-a [spec] Checkers: only legal squares respond, each with a hit box of at least 44 px; boxes are disjoint (pure check). A non-legal tap plays Denied and changes nothing.
- [ ] GS2-b [spec] Checkers: "Done" (primary, Context rect) shows only mid-chain. Captures show as pips; the crown is drawn.
- [ ] GS2-c [spec] Four in a Row: columns at least 44 wide on 3 devices; a touch press shows the ghost disc; the win line is a steady glow plus one chase; no "connect four" string.
- [ ] GS2-d [spec] Mancala: pits at least 44x44; store counts at 16 or more; no footer sentence. With reduced motion, sowing is instant and the final counts are equal.
- [ ] GS2-e [spec] Ended: the final board stays visible under Results (a declared layer) until the shell closes 1.5 s later.

**GS3 Live arcade (Bagel Tennis, Brick Buddies, Arcade.luau)**
- [ ] GS3-a [spec] Phone landscape Play is at least 454x284 (Bagel Tennis) and 409x307 (Brick Buddies).
- [ ] GS3-b [spec] The rail drag zone moves the paddle across the field's span; field drag and keys still work; the `sendArcade` payload shape and the 30 Hz limit are unchanged.
- [ ] GS3-c [spec] Special bricks use drawn icons. Trails are pooled at `TrailDots` per ball or fewer and off with reduced motion.
- [ ] GS3-d [spec] Bagel Tennis points show as `PointsToWin` pips per card; Brick Buddies shows a level pill.

**GS4 Replay arcade 2D (Snake, Basket Toss, Run and Escape)**
- [ ] GS4-a [spec] The replay-contract checksums are unchanged, and the `snake`, `basket` and `runescape` specs pass.
- [ ] GS4-b [spec] Snake swipe works anywhere in the safe area; the hint matches the input device.
- [ ] GS4-c [spec] Run and Escape: Jump and Blast are at least 88 px, in the rails or deck, never over Play on phones. A tap on Play still jumps. The first-gap cue is a pulse of the Jump button at 2 Hz or less, static with reduced motion.
- [ ] GS4-d [spec] Basket Toss: drawn wind arrows, 3-point mark and flame; no all-caps.
- [ ] GS4-e [spec] For one round of each game, the final in-game score equals the server's score on the Results card.

**GS5 Replay arcade 3D (Mountain Racers, Snack Drop)**
- [ ] GS5-a [spec] The replay-contract checksums are unchanged, and the `racers` and `snackdrop` specs pass.
- [ ] GS5-b [spec] Mountain Racers: hold pads are at least 88 wide and the full rail height, with drawn chevrons. Place and speed sit in the rail or strip, or are a declared layer.
- [ ] GS5-c [spec] Snack Drop: the HUD comes from `GameLayout` (family world), with 0 overlaps on portrait. The intro fits the safe width. Leave uses the shell's confirm.
- [ ] GS5-d [spec] Snack Drop blinks (grounded snacks, warning rings) run at 3 Hz or less; "Stunned!" uses a drawn icon.
- [ ] GS5-e [spec] For one round of each game, the final in-game score equals the server's Results score.

## Test plan
New pure modules `src/shared/GameLayout.luau`, `GameCopy`, `GameScreenFixtures` (see Card spec). L0 `scripts/check.sh` runs for every row. Lane UI adds the L4 device matrix. No L2 or L3 (no server or world change). GS4 and GS5 add the replay-contract checksum spec and the score-equality check. Studio rows wait for the Studio lock (B2); the build step takes the lock, runs the sync check, and audits each state at the three sizes with `overlap-audit.luau` (own gui, then all guis) and `measure-ui.luau`.

| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| GG-a taps >= 44 | L1 + L4 | `lune run tests/run gamelayout`; uicheck tap size | check output; `reports/<date>-games-ui-overhaul/uicheck.json` | todo |
| GG-b text >= 16 | L1 + L4 | `gamescreens` MinTextSize scan; uicheck TextFits | same | todo |
| GG-c no unintended overlap | L1 + L4 | `gamelayout`; `scripts/studio/overlap-audit.luau` own and all guis, per harness state | `.../overlap-<game>-<state>-<device>.json` | todo |
| GG-d <= 3 sizes | L4 | `measure-ui.luau` size histogram | `.../measure.json` | todo |
| GG-e copy budget | L1 | `gamescreens` (`GameCopy`, `wordCount`) | check output | todo |
| GG-f no glyphs in source | L1 | `gamescreens` source scan | check output | todo |
| GG-g icons uploaded | L1 | `gamescreens` Icons id list | check output | blocked (B1) |
| GG-h kit only | L1 | `gamescreens` scan | check output | todo |
| GG-i colour tokens | L1 | `gamescreens` scan | check output | todo |
| GG-j motion and flash | L1 + L4 | `gamescreens` (no TweenService); `GameFx` blink clamp unit test; `DevReducedMotion` run | check output; screenshots | todo |
| GG-k Play minimums | L1 + L4 | `gamelayout`; measured `Play` | check output; json | todo |
| GG-l regression | L4 | `overlap-audit` on Results, wheel list/spin/reveal, HUD | `.../regression.json` | todo |
| GS0-a pure layout used | L1 | `gamelayout` | check output | todo |
| GS0-b cards | L4 | harness `Checkers:yourTurn` with long names | json, screenshots | todo |
| GS0-c turn ring, sounds | L4 | harness `urgent`; console log of Sfx calls | json | todo |
| GS0-d Leave confirm | L1 + L4 | confirm-state unit test; harness tap x1, tap x2, wait | console (one MatchInput) | todo |
| GS0-e identity colours | L1 | `gamescreens` (GameColors = VenueStyle map) | check output | todo |
| GS0-f toasts, touch guis | L4 | `("seat","Snake_1")` plus a server Notice; read TouchGui.Enabled | json | todo |
| GS0-g shared countdown | L4 | each solo game via `("seat", ...)` | screenshots | todo |
| GS0-h harness sends nothing | L4 | harness run with a remote spy | console | todo |
| GS0-i old API still works | L4 | play an unconverted game to Results | notes | todo |
| GS1-a Results fits | L1 + L4 | `gamelayout` results cases; `overlap-audit` with a forced msg | check output; json | todo |
| GS1-b buttons | L4 | Results with and without replay | json | todo |
| GS1-c no plus | L1 + L4 | `gamescreens` scan of Results; read `ShopPlus.Visible` | check output; json | todo |
| GS1-d server copy fits | L1 + L4 | fixture of worst strings; TextFits | check output; json | todo |
| GS1-e auto-close, settle once | L4 | close early, reduced motion, loss | console | todo |
| GS1-f waiting panel | L4 | `("seat","Checkers_1")` alone | json | todo |
| GS1-g Results vs counter | L4 | `overlap-audit` all guis on Results | json | todo |
| GS2-a hit boxes | L1 + L4 | `gamelayout` hitBoxes; harness tap tests | check output; console | todo |
| GS2-b Done, pips, crown | L4 | harness `Checkers:midJump` | json | todo |
| GS2-c columns, ghost, line | L1 + L4 | `gamelayout`; harness `FourInRow:win` | json, screenshots | todo |
| GS2-d pits, sowing | L4 | harness `Mancala:sowing` with reduced motion | json | todo |
| GS2-e ended layer | L4 | harness `ended` with a Results fixture | json | todo |
| GS3-a court sizes | L1 | `gamelayout` | check output | todo |
| GS3-b drag zones, payload | L1 + L4 | `gamescreens` scan of `sendArcade` shape; harness drag | check output; notes | todo |
| GS3-c icons, trails | L4 | harness Bricks with specials | json | todo |
| GS3-d pips, level pill | L4 | harness states | json | todo |
| GS4-a replay contract | L1 | `lune run tests/run replaycontract`, `snake`, `basket`, `runescape` | check output | todo |
| GS4-b swipe zone, hint | L4 | `("seat","Snake_1")` on phone | notes | todo |
| GS4-c Jump and Blast | L1 + L4 | `gamelayout` TouchA/TouchB; play on phone | json | todo |
| GS4-d Basket art | L1 + L4 | `gamescreens`; screenshot | check output | todo |
| GS4-e score equality | L4 | play one round each, compare pill and Results | notes | todo |
| GS5-a replay contract | L1 | `replaycontract`, `racers`, `snackdrop` | check output | todo |
| GS5-b steer pads | L1 + L4 | `gamelayout`; play on phone | json | todo |
| GS5-c Snack Drop HUD | L1 + L4 | `gamelayout` world; `overlap-audit` portrait | json | todo |
| GS5-d blink rate | L1 | `GameFx` clamp test; `gamescreens` scan | check output | todo |
| GS5-e score equality | L4 | one round each | notes | todo |

## Verdict
Needs decisions: the spec and the UI brief agree on the anatomy, the slices and the copy, but the brief disagrees with the spec on 13 numbers and placements (C1-C13) and Daniel must settle ten decisions (D1-D10) before the build; no economy, server or save change.
1. One shared screen anatomy (player cards, turn ring, Play area, Leave with confirm) for all ten games, Results and the waiting panel; on phone landscape the cards and controls move into side rails so two-player courts go from 230x144 to 454x284 and Checkers from 228 to about 300 px.
2. Slices GS0 (shell) to GS5, each its own card and commit; GS4 and GS5 touch the client-replay code of Snake, Basket Toss, Run and Escape, Mountain Racers and Snack Drop and should get Risk-high review strictness (D8).
3. Pictorial icons (star, timer, flame, fruit, snack, bowling ball, mower, bolt, swipe hand) need upload before GG-g can pass; visual appeal scores 3 instead of 4 until then. All Studio audits wait for the Studio lock.

## Daniel to approve
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** D1 Slicing. (a) one pack, GS0-GS5 as above; (b) four slices (shell + Results, board, six arcade, Snake + Snack Drop); (c) one card. **Recommend (a):** Basket Toss, Run and Escape and Mountain Racers also replay client input, so they sit with the stricter review; each slice fits one sitting.
- [x] **Approved by Daniel in chat, 2026-11-02: (a) side rails.** D2 Phone landscape. (a) side rails, Play at full height; (b) keep header and footer. **Recommend (a):** courts go from 230x144 to 454x284.
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** D3 Checkers on landscape. (a) 36 px cells with 44 px diameter hit circles on legal squares only (the brief's fix: 44 px square boxes on diagonal neighbours overlap, and the spec's 38 px cells do not fit with a wood band); (b) ask the player to rotate; (c) pinch zoom. **Recommend (a).**
- [x] **Approved by Daniel in chat, 2026-11-02: (a) two taps.** D4 Leave confirm. (a) two taps ("Sure?" for 3 s, second tap inside 0.4 s ignored; the brief also wants it on the waiting panel); (b) hold 1 s; (c) one tap as today. **Recommend (a):** kids miss hold gestures.
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** D5 Identity colours. (a) follow the cabinet glow (Run and Escape Purple, Mountain Racers Cyan, Brick Buddies Orange, Snack Drop Sun, trim only, never a fill); (b) keep today's colours and add Snack Drop. **Recommend (a).** Note: Brick Buddies and Basket Toss share Orange, Bagel Tennis and Mountain Racers share Cyan; Sun is close to the gold Accent (C6).
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** D6 / C4 Results notes (server strings reach 23 words, one sentence of 11). (a) client maps each known server note to 5 words or fewer, checked by a spec, no server change; (b) show verbatim and accept Text load 3; (c) a server card for short structured results (Risk high). **Recommend (a).**
- [x] **Approved by Daniel in chat, 2026-11-02: (a) no plus on Results** (add "on a results card" to the plus-button lesson's exceptions in `docs/quality-lessons.md`). D7 Shop plus on Results. (a) none: no plus or shop link on the Results card or beside the counter straight after a match, and add "on a results card" to the plus-button lesson's exceptions; (b) a plus beside the counter. **Recommend (a):** no purchase prompt straight after a loss; the card shows a gain stub, not a balance.
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** D8 Review for GS4 and GS5. (a) Risk-high strictness (code-reviewer on Opus, roblox-dev:roblox-reviewer, re-review, checksum spec, score-equality check); (b) normal review plus checksum. **Recommend (a):** a silent replay mismatch zeroes payouts.
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** D9 Order with menus-kit-pass. (a) its K0 lands first (stub fit, formatShort, chunkyButton drawn-icon fix) and GS1 owns the Results layout (its C2); (b) GS0 first and owns the kit fixes. **Recommend (a).** Reused: its D1 pattern, D2 (glyph fallback until icons exist), D12 (in-game notices are plate or strip messages, not toasts), C2, C3, the K5 game-disc pattern and the plate Close position.
- [x] **Approved by Daniel in chat, 2026-11-02: (a) drawn in code now, PNGs later.** D10 Icons. (a) drawn in code now, plus Pillow PNGs through upload_image when Studio is free (Daniel confirms owner: group or user); (b) wait for the "Daniel: upload UI icons" card. **Recommend (a).** **CHANGED by Daniel, 2026-11-04: real uploaded image assets are wanted now, not only drawn shapes (icons, panel frames, bulbs, backgrounds, sprites, pictograms), and every game screen must share one style (his playtest feedback: Snack Drop looks like another game). The asset list, the style and the owner notes are in `docs/ui/games-asset-list.md`; `DrawnIcons` stays only for plain glyphs on buttons.**
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** C1 Leave position. (a) top-right in every mode, matching the menus' Close and away from the thumbs (brief); (b) portrait action row and tablet footer (spec). **Recommend (a).**
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** C2/C8 Mancala rails 132 px (board 454x252) and Mountain Racers steer pads 115 px tall on landscape. **Recommend yes.**
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** C3 Results card sizes 550x307 (landscape), 385x340 (portrait), 560x320 (tablet), replacing the menus-kit-pass sizes. **Recommend yes.**
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** C7 Bagel Tennis night court (dark) instead of the pale one, to match the cabinet screen. **Recommend yes.**
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** C9 Hide the engine touch controls while waiting at a seat. **Recommend yes.**
- [x] **Approved by Daniel in chat, 2026-11-02: the recommended option.** C12 Hints show once per session, not once ever (no save change). **Recommend yes.**

## Conflicts for Daniel
The UI brief (`docs/ui/games-ui-overhaul.md`) departs from the spec in 13 places; none breaks a pillar or the ethics check. Those that need Daniel are in the list above; the rest are corrections the brief proved by arithmetic.
- C1 Leave top-right in every mode (spec: portrait action row, tablet footer). Needs Daniel.
- C2 Mancala rails 132 instead of 160 (board 454x252). Needs Daniel.
- C3 Results card sizes. Needs Daniel.
- C4 Results notes over the word budget (23 words, an 11-word sentence). Needs Daniel (D6).
- C5 Checkers: hit circles of radius 22 with 36 px cells replace the spec's disjoint 44 px boxes and 38 px cells (GS2-a becomes "circles are disjoint"). Arithmetic: diagonal neighbour centres are 38 px apart in x and y, so the spec's 53.7 px is a straight-line distance and the boxes overlap. Fold into D3.
- C6 Snack Drop Sun is almost the gold Accent: trim only. Needs Daniel (D5).
- C7 Bagel Tennis night court. Needs Daniel.
- C8 Steer pads 115 px tall on landscape (not the full rail). Needs Daniel.
- C9 Waiting panel: engine touch controls step aside. Needs Daniel.
- C10 Text sizes: the intro card is its own surface with 3 sizes; the flash layer has 1 (clarifies GG-d).
- C11 Portrait: screens with a control deck sit at the bottom, not centred.
- C12 Hints once per session. Needs Daniel.
- C13 Brick Buddies portrait: level pill in the marquee bar, name at 20 px.
Spec corrections found in src/ by the brief: `UI.chunkyButton` draws its icon as a text glyph (`UI.luau:278`), so a drawn Leave flag or steer chevrons need menus-kit-pass K0 first (D9); the destructive button role (white on Bad) is 3.7:1, so the armed Leave uses Badge (5.3:1); `UI.pill` text is 22 px, off the size scale; `UI.countdown` shows an all-caps gold "GO!" (restyled in GS0); `UI.Colors` has no Purple or Sun token yet (add, from VenueStyle); tablets are touch screens, so Run and Escape and Mountain Racers need a 96 px control deck there. The mockup has not been opened in a browser (checked by reading code). The brief and mockup were written with no Bash tool, so they are not committed or claimed. `UI.luau`, `UIArcade.luau`, `Main.client.luau` are modified in the working tree by another session: the builder must `agent-claims check` them first.

## Card spec
(From `game-designer`; criteria and test plan consolidated above. Slices are named GS0-GS5 because G1-G4 were used by earlier kit cards.)

**Summary.** The ten game screens, the waiting panel and the Results card all move onto one layout, driven by a new pure `GameLayout` module like `WheelLayout`: player cards (avatar, name, side colour, "You" tag); a marquee-bulb turn ring on the active card that counts the turn down; a Play area, the largest region, framed like the cabinet or café table the player sat at; and one action, "Leave", which now asks to confirm. On a phone held sideways the cards and controls move into side rails, so the play area gets the full height: two-player arcade courts go from 230x144 to 454x284. Touch controls move off the play area, emoji and text glyphs become drawn icons, and every effect respects reduced motion and the 3 Hz flash limit. Rules, Sim modules, payouts, remotes and save data do not change.

**Player goal and MDA.** Mechanic: one familiar frame for every game (who is playing, whose turn and how long is left, a big play area, controls under the thumbs, one way out). Dynamic: players read state at a glance, play with thumbs off the board or court, never forfeit with one stray tap. Aesthetic: challenge plus fellowship (the opponent's face and name always visible). Needs: competence strong; relatedness OK (a versus rematch needs the server, B3); autonomy not touched.

**Trend fit.** `docs/trends.md` (last run 2026-11-01, review by 2026-12-31, not passed). Follows the ui-designer guidance "design for no chat, the first 3 minutes legible without reading, results readable in 3 seconds on a recorded phone screen": turns, sides, captures and score are shown with a ring, pips, colour and sound, not sentences. The game-designer guidance (arcade with mogs; social actions through emotes, hearts, preset lines) is respected: no chat, no social pressure added.

### Baseline: today's screens, read from the code
(A) = plain arithmetic from the code. (S) = needs a Studio measurement to confirm.

**The shell** (`GameShell.luau`), used by every game except Snack Drop:
- Panel: `UI.panel`, 0.92x0.88 of the screen, max 720x760, padding 12. Under 500 px tall it becomes "compact" (0.98x0.98) for one-player and board games only.
- Header (56 px): two plates, each 0.38 of the width, with a 48 px avatar and the name (TextScaled, Max 22, **Min 1**), " (you)" appended to your name. Status label 0.24 of the width (Max 24, **Min 1**): "Your turn  12s" or "Their turn  12s"; red at 5 s or less; the plate stroke breathes (skipped with reduced motion).
- Footer (44 px): hint label (BodyFont, Max 20, **Min 1**) and Forfeit as a destructive `chunkyButton` (96x44 compact, else 0.26 of footer width).

**Shell problems:**
1. Forfeit ends the match on one tap. Rubric U12 says a destructive action asks first (Blocker).
2. Every label has `MinTextSize` 1 (the `UI.label` default), so names, status and hints can drop below 16 px (S).
3. "(you)" eats the name's room (S).
4. On a 750x323 phone, a non-compact two-player arcade game (Bagel Tennis, Brick Buddies, a Mountain Racers race) gets a body only 144 px tall (A).
5. Nothing plays a sound when your turn starts.
6. `Modal` does not watch the `Game` gui, so toasts (`toastWhenFree`, the server's `Notice`) and the engine's TouchGui and ContextActionGui can lie over a running game (S).
7. Five different countdown treatments; the kit's `UI.countdown` is never used.
8. Identity colours do not match the cabinets the player sat at:

| Game | `UI.GameColors` (screen) | `VenueV2.STATION_GLOW` (cabinet) |
|---|---|---|
| Run and Escape | Pink | Purple |
| Mountain Racers | Green | Cyan |
| Brick Buddies | gold Accent (reserved for tickets and primary buttons) | Orange |
| Snack Drop | none (Results falls back to wood) | Sun |

9. Game screens were never audited: `docs/reviews/ui-audit-2026-11-02.md`, line 57.

**Playfield size per device** (W x H px; L = phone landscape safe 750x323, P = phone portrait 401x720, T = tablet 1375x974), all (A):

| Game | L | P | T | Controls and other findings |
|---|---|---|---|---|
| Checkers | 228 (28.5 px cells) | 369 (46) | 620 (77.5) | End turn is a raw `UI.button` at 0.34x0.09 of the board: 77x21 (L) and 125x33 (P) fail 44 px; the king crown is the "♛" glyph (may not render, S); footer "You are red · Taken: you 3 · them 2" is text where pips would do (lens Q4); slide and capture-ring motion ignores reduced motion |
| Mancala | 411x228 | 369x205 | 696x387 | Pits 52x87 / 46x78 / 88x147 pass; footer is 14 visible words; hops, "Go again!" and "Capture!" bursts ignore reduced motion |
| Four in a Row | 266x228 (38 px columns) | 369x316 (53) | 696x597 (99) | Columns fail 44 px on L; ghost preview is mouse-only (`MouseEnter`); footer "Connect four in any direction." conflicts with `design.md` (never call it Connect Four): remove; win line swaps colours every 0.18 s (2.8 Hz, at the limit); confetti ignores reduced motion |
| Snake | 228 | 345 | 620 | Five text sizes; phones are shown "Arrow keys / WASD or swipe"; sub-line box 16 px tall on L (S); swipe only on the field; fruit pulse and sparks ignore reduced motion; inline colours |
| Bagel Tennis | **230x144** | 345x216 | 696x435 | Finger drags on the court and covers the play; a trail Frame is created every 0.03 s, not gated; footer 13 words of keyboard keys; inline colours |
| Brick Buddies | **192x144** | 345x259 | 696x522 | Special bricks show "×3", "↔", "💥" as text; per-ball trails and level confetti not gated; footer 10 words of keys |
| Basket Toss | 381x228 | 345x207 | 696x418 | All-caps "AIM/HOLD/SHOOT", "3 PT", "ON FIRE!"; wind drawn as ">>>" text; score popups not gated |
| Run and Escape | 406x228 | 345x194 | 696x391 | Touch JUMP and BLAST (68x48) sit inside the course: thumbs cover the play; all-caps; "Tap JUMP!" pulse not gated; the safe-time blink runs at **6 Hz**, over the 3 Hz limit |
| Mountain Racers | solo 366x228; race **230x144** | 345x216 | 696x435 | Touch steering uses "◀ ▶" glyphs at 0.16x0.26 of the view: 37x37 in a landscape race fails 44; HUD labels sit over the 3D view; BOOST! box 10 px tall in a landscape race (S); confetti and speed lines not gated; footer shows keyboard words on phones |
| Snack Drop | full screen (own `SnackDropHud` gui) | same | same | Fixed offsets: score card 190x80 at (12,12), timer 150x56 top centre, Exit (raw `UI.button`, no confirm); the intro card is **460 wide, wider than the 401 px portrait screen** (A, Blocker); on portrait the **score card (12-202) overlaps the timer (125-275)** (A, Blocker) and Exit is 4 px from the timer; on landscape the stick (35-185) touches the hint (185-565): 0 px gap (A); "💫 Stunned!" emoji; intro is 13 words; grounded snacks blink at **4.8 Hz**, warning rings at **3.2 Hz** |
| Results | 392x284 | 369x268 | 400x290 | Portrait: note band (160-192) meets the buttons (191.6): 0.4 px overlap (A; S to confirm); server detail lines such as "Tokens 3/2/1/0 = 45 · time bonus 12 · score 57" need about 380 px against a 345 px content box (S); "Play again" is 2 words, "OK" is a bare label (U3); auto-close 8 s is an inline number; the 7-digit stub overflows (audit finding 10); the HUD plus is already hidden while the card is open |
| Waiting panel (`Main.client`) | 340x110 fixed | same | same | Raw `UI.button` "Leave"; label has Min 1 |

**States today:** Waiting = the seat panel. Countdown = five ad-hoc versions. Your/their turn = plate stroke, dim and words. Game over = board stays 1.5 s under Results (Mancala shows a banner). Forfeit = one tap, then Results "You forfeited". Disconnect = the opponent leaving arrives as a forfeit win ("X forfeited.", or "Your partner left" in Brick Buddies); there is no in-game "opponent left" moment and none is needed.

**Design lens on today's screens:** Q1 grounded partial (neon bezel and wood frame right, Snack Drop HUD flat cards); Q2 hero: play area is the hero but header/footer text competes; Q3 typography fail (5+ sizes, all caps); Q4 structure fail ("Taken: you 3 · them 2", keys spelled out); Q5 motion fail (many effects ungated, three blinks over 3 Hz); Q6 copy fail (keyboard words on phones, 14-word footers, a brand-adjacent phrase); Q7 tokens fail (inline colours in Snake, Bagel, Bricks, Racers, Snack Drop); Q8 quality floor fail (tap sizes, Snack Drop overlaps); Q9 generic defaults finding (raw `UI.button` End turn and Exit).

### Shared design language (the anatomy)
Every game screen has four regions, from existing kit parts only:
1. **Player cards** (`Card1`..`Card4`). Each is a `PanelLight` card (radius 12): avatar disc (44 px; 32 px in a Racers race), name on one line truncated with "…" at 20 px (16 minimum), a side chip in the player's colour (`UI.Colors.Red`/`Blue` on boards; paddle and car colours in arcade games), and "You" as a small accent tag on yours. Under the name sit pips that carry meaning: captured pieces in Checkers, points against `PointsToWin` in Bagel Tennis, place in Racers.
2. **Turn ring.** On the active card, a ring of `Config.UIKit.TurnBulbs` bulbs (`UI.bulbs` ring, the same part as the Spin meter) goes dark as `deadline` nears, with the seconds as a number. At `Config.UIKit.UrgentSeconds` or less the ring goes red with a tick each second. "Your turn" / "Their turn" shows as one line on the card, so colour is never the only signal. The ring replaces the breathing stroke, so nothing loops at rest.
3. **Play area** (`Play`): the largest rect, aspect-fit by `GameLayout`, framed so it belongs to where the player sat. **Café table games** (Checkers, Mancala, Four in a Row): `UI.tableBezel` wood with the WoodRim lip, cards like wooden place cards, a brass-coloured name plate on the intro card. **Cabinet games:** an `Ink` screen inset in a `UI.neonTrim` of the cabinet's glow colour (D5); the intro card is the cabinet's marquee: the game name in the glow colour with a row of `UI.bulbs` that chases once, then the shared 3-2-1-Go. Snack Drop and Mountain Racers keep their 3D views; the frame sits around a ViewportFrame (Racers) or is replaced by HUD strips over the world view (Snack Drop).
4. **One action.** "Leave" (drawn flag icon plus the word), a `chunkyButton` in quiet-destructive style, always in the same place per mode, confirms with two taps (D4). Where a game needs a contextual primary (Checkers mid-jump "Done"), that is the one Accent button on the screen, in the thumb zone.

Plus one transient layer, declared `IntendedOverlap`: the intro and countdown card, the game's flash words ("Faster!", "Point!"), the Results card over the finished game.

### Per-device layouts (starting map; `ui-designer` refines, the layout spec asserts the minimums)
Safe areas: L 750x323, P 401x720, T 1375x974. Margins 8 on phones, 16 on tablet, gaps 8.

| Mode | Structure |
|---|---|
| L (short) | **Side rails.** Left rail: player cards (opponent at top, you at bottom on boards), pills under them for solo games. Right rail: Leave at the top (120x44), the contextual primary or a thumb control at the bottom. Play takes the full height, 307 px. |
| P (narrow) | **Column.** Opponent card (385x56) above Play (385 wide), your card below, then an action row (52) or, for arcade games, a control deck (140 tall) anchored to the bottom. Column centred vertically. |
| T (wide) | **Column in a cabinet panel** (max 1040x900): header of cards (72), Play (up to 1000x720), footer (64) with Leave on the right and the contextual primary in the centre. |

**Minimum Play sizes** (W x H, asserted by the layout spec; today in brackets):

| Game | L | P | T |
|---|---|---|---|
| Checkers | 307x307 (228) | 385x385 (369) | 720x720 |
| Four in a Row | 358x307 (266x228) | 385x330 | 840x720 |
| Mancala | 398x221, rails 160 | 385x214 | 1000x556 |
| Snake | 307x307 (228) | 385x385 | 720x720 |
| Bagel Tennis | 454x284 (230x144) | 385x241 | 1000x625 |
| Brick Buddies | 409x307 (192x144) | 385x289 | 960x720 |
| Basket Toss | 454x272 | 385x231 | 1000x600 |
| Run and Escape | 454x255 (406x228) | 385x217 | 1000x562 |
| Mountain Racers | 454x284 (230x144 in a race) | 385x241 | 1000x625 |
| Snack Drop | full screen | full screen | full screen |

Rails are at least 132 px wide. Example rects on L: Checkers Play (221,8,307,307), left rail (8,8,205,307), right rail (536,8,206,307), Done (582,263,160,52). Bagel Tennis Play (148,19.5,454,284), rails (8,8,132,307) and (610,8,132,307). Snack Drop Score (8,8,180,64), Timer (300,8,150,48), Leave (622,8,120,44), Stick (8,175,140,140); intro card at most (safe width - 32) x 200.

**Touch controls on phones.** A control never sits on the Play area, except where pointing into the play is the input: Snake swipes anywhere in the safe area, rails included. Bagel Tennis and Brick Buddies drag in the player's own rail (`TouchA`) or on the field (finger Y / X maps to the field span). Basket Toss aims on the field, as today. Run and Escape: Jump (right) and Blast (left), each at least 88 px, in the rails (L) or deck (P); a tap on Play still jumps. Mountain Racers: hold pads the full height of each rail below the cards (L) or two half-width pads in the deck (P), drawn chevrons. Snack Drop: its own stick, 140 px, bottom-left. While a game screen is open, the engine TouchGui and ContextActionGui are switched off on phones and restored afterwards.

**Checkers on L.** 8 x 44 = 352 > 307, so 44 px cells are impossible. D3 recommends 38 px cells where only legal squares respond, each with a 44 px hit box centred on it. Pieces and targets stand only on dark squares, so tappable centres are at least 53.7 px apart (38 x sqrt 2) and boxes never touch. A pure check proves it.

### Copy (exact; sentence case, <= 8 words a sentence, a button is one word or an icon; names and numbers exempt)
| Where | Copy |
|---|---|
| Waiting panel | game name; "Waiting for a player"; lobby: "Starts in" + number; button "Leave" |
| Countdown, every game | "3", "2", "1", "Go!" |
| Shell | "You" (tag); "Your turn" / "Their turn" + seconds; "Leave", armed "Sure?" |
| Checkers | intro "Tap a piece, then a square"; mid-chain "Jump again or tap Done"; button "Done" |
| Mancala | intro "Tap a pit to sow"; "Go again!", "Capture!" |
| Four in a Row | intro "Tap a column to drop" (nothing else; no "connect" wording) |
| Snake | intro pictogram "Swipe" (touch) or "Arrows" (keys); "Faster!", "Crashed!", "New best!" |
| Bagel Tennis | intro "First to 3"; "Point!", "Their point" |
| Brick Buddies | intro "Keep the ball up together"; "Level 2!" |
| Basket Toss | pictograms "Aim", "Hold", "Shoot"; "Shoot!", "Wind!", "Moving hoop!", "Swish!", "On fire!", "+2"/"+3", "Time's up!"; a drawn "3" floor mark |
| Run and Escape | pictograms "Jump", "Blast", "Exit"; "Run!", "Bonk!", "Oops!", "Squashed!", "Checkpoint!", "Escaped! +40", "Locked in!"; door sign "Exit"; touch buttons "Jump", "Blast" |
| Mountain Racers | pictogram "Steer"; "Practice"; "Crash!", "Boost!", "Finish!"; "2nd / 4"; "88 mph" |
| Snack Drop | pictograms "Catch", "Dodge"; "Stunned!" (with a drawn star ring); "+10", "+50", "5 in a row!", "Bonk!", "Thud!", "Time's up!" |
| Results | buttons "Again" + "Leave" (replay) or "Done"; title, detail and note are the server's strings, verbatim (D6) |

All strings live in a new pure `src/shared/GameCopy.luau`, so a spec can count them.

### Feedback map (only existing `Sfx` names: PaddleHit, WallBounce, BrickPop, Explosion, Crunch, Point, Collect, Stun, LevelUp, Denied)
| Event | Sound and motion |
|---|---|
| Countdown number | WallBounce (0.4, 1.0) and a pop (skipped with reduced motion) |
| "Go!" | Point (0.6, 1.2) |
| Your turn begins | PaddleHit (0.4, 1.3) once; your card lights (0.15 s Quad Out) |
| Last `UrgentSeconds` | WallBounce (0.4, 1.4) each second; ring red |
| Illegal tap (boards) | Denied (0.3); no state change |
| Leave armed | BrickPop (0.4, 0.8); label swaps to "Sure?" and reverts after `ConfirmSeconds` |
| Move, drop, sow | BrickPop (as today) |
| Capture, catch, token | Collect |
| Level, line, go again | LevelUp |
| Crash, stun | Stun / Explosion |
| Results win | Point (as today); a loss plays nothing |

Reward pops are 0.25 s Back Out. No idle loops. **Reduced motion:** no pops, particles, shakes, trails, confetti or count-ups; final state set directly; sowing, drops and slides jump to their end; flashes become steady highlights. **All modes:** no blink faster than `Config.UIKit.MaxFlashHz` (3), including gameplay warnings, which become a fade or a <= 2 Hz pulse.

### Pure modules (testable like `WheelLayout`)
- **`src/shared/GameLayout.luau`**: `mode(safe)` returns short, narrow or wide; `family(gameType)` returns board, duel, solo, race or world; `compute(safe, gameType, view, opts)` returns `{ mode, family, rects }`, rects as `{name, parent, x, y, w, h, kind, intended}` (Panel, Card1-4, Ring, Play, Pills, Action, Context, TouchA, TouchB, Deck, Intro; views intro, play, confirm, ended; opts players, you, touch, context, longNames); `results(safe, opts)` returns the Results rects for any gain size, note lines, best line and replay; `hitBoxes(play, cells, tappable)` returns 44 px hit boxes (Checkers, Mancala pits). Turn states do not change rects, by construction.
- **`src/shared/GameCopy.luau`**: every in-game string.
- **`src/shared/GameScreenFixtures.luau`**: pure states per game for the harness and specs (Checkers yourTurn, theirTurn, midJump, urgent, ended; Mancala sowing, ended; Four in a Row win line; arcade seeds and timers).
- **Client, not pure:** `src/client/GameFx.luau` (pop, burst, popup, confetti, trail (pooled), move, blink, with reduced motion and the 3 Hz clamp built in; game files stop calling `TweenService`); `src/client/DrawnIcons.luau` (bar-and-disc icons generalised from `WheelMenu.drawIcon`; WheelMenu migrates later); `src/client/GameScreenHarness.luau` (Studio only: `LocalPlayer:SetAttribute("DevGameScreen", "Checkers:midJump")` from the Client datamodel mounts the real shell and module with fixture states, `ctx.send` stubbed; no server change).
- **Lune specs:** `tests/specs/gamelayout.spec.luau` (10 games x 3 devices x every view x opts via `tools/rbxtest/studio/overlap`: zero unintended overlaps, every rect inside the safe area, taps >= 44, text rects >= 16 tall, Play >= minimum table, rails >= 132, Checkers hit boxes disjoint, Results fits gains 0, 7, 1,234, 12,345, 1,234,567 with 0-2 note lines); `tests/specs/gamescreens.spec.luau` (source and data scans: no `UI.button`/`UI.panel`/raw `TextButton`; no emoji or glyphs (◀ ▶ × ↔ 💥 💫 ♛ > <, or any codepoint at U+2190 or above other than "·" and "…"); no `Color3.fromRGB` outside the file's `COLORS`; every label `MinTextSize` >= 16; no `TweenService` in `Games/*.luau`; `GameCopy` passes `ArcadeKit.wordCount` limits, sentence case, one-word buttons, no "connect four"); `tests/specs/replaycontract.spec.luau` (hashes the text between `-- REPLAY CONTRACT BEGIN/END` markers in the Snake, Snack Drop, Basket Toss, Run and Escape and Mountain Racers files).

### Slices (each its own card and commit, in build order)
| Slice | Files | Size | Blockers and dependencies |
|---|---|---|---|
| **GS0 Shell** | new `GameLayout`, `GameCopy`, `GameScreenFixtures`, `GameFx`, `DrawnIcons`, `GameScreenHarness`; `GameShell.luau`; `UI.luau` (GameColors, countdown restyle); `Main.client.luau` (toast queue, touch guis); `Config.luau` (UIKit keys) | L, one sitting | After menus-kit-pass K0 (D9). `UI.luau`, `UIArcade.luau`, `Main.client.luau` are modified in the working tree by another session: check claims first. The old shell API (`setTurn`, `addPill`, `setStatus`, `setFooter`) keeps working, so unconverted games still run. |
| **GS1 Results + waiting** | `Results.luau`, `Main.client.luau` (waiting panel) | M | Takes over menus-kit-pass C2/K0-g (Results layout). Uses K0-f `ArcadeKit.formatShort`. |
| **GS2 Board games** | `Games/Checkers.luau`, `Mancala.luau`, `FourInRow.luau` | M | none |
| **GS3 Live arcade** | `Games/SpellVolley.luau`, `BrickBuddies.luau`, `Games/Arcade.luau` | M | Server-authoritative: the `sendArcade` `{y}`/`{x}` payloads and rate do not change. |
| **GS4 Replay arcade 2D** | `Games/Snake.luau`, `BasketToss.luau`, `RunEscape.luau` | M-L | **Replay path.** First commit only adds the REPLAY CONTRACT markers and the checksum spec. |
| **GS5 Replay arcade 3D** | `Games/MountainRacers.luau`, `SnackDrop.luau` | M | **Replay path**, same procedure. Snack Drop's Leave goes through the shell's confirm and sends the same `{forfeit = true}` it sends today. |

**"Replay inputs stay identical" for GS4 and GS5**; these lines are not edited. Snake: `doStep`, `rewindWith`, `steer`, the stepping and report block; payloads `{turn}`, `{progress}`, `{done}`; `GRACE`, `PROGRESS_INTERVAL`. Snack Drop: the movement, sampling and send block; `samples` and `done`; `SAMPLE_EVERY`, `SEND_EVERY`; the evaluator. Basket Toss: `roundTime`, `ready`, `release`; the `{shot = {t, angle, power}}` payload. Run and Escape: `currentBits`, `press`, `latch`, the tick loop, `flush`. Mountain Racers: `bits()`, the tick loop, `{inputs, upTo}`. Only geometry, placement of controls and art change; moving a touch button changes which finger presses it, not what is sent.

**Blockers**
- **B1 Icon art.** Pictorial set (star, timer, flame, fruit, snack, bowling ball, mower, bolt, swipe hand) needs white PNGs. Claude can draw them with Pillow and upload with Studio MCP `upload_image` (as for the wheel wave-1 icons) once the Studio lock is free; uploads land under Daniel's user, not the group (memory `generated-assets-owner-risk`). Until then the glyph fallback renders (menus-kit-pass D2), so GG-g is blocked. The geometric set (chevrons, flag, close, crown, wind arrow, pips, multi-ball, wide, boom) is drawn in code and not blocked.
- **B2 Studio.** Every L4 row waits for the Studio lock.
- **B3 Values the server does not send** (not invented here): short structured result fields for a shorter Results detail (D6); timeouts left before an auto-forfeit (`TimeoutsToForfeit`); a versus rematch. Each would be a separate server card at Risk high.
- **B4 Two-player screens live.** L5 does not exist, so these are checked through the harness; one live two-account check by Daniel goes on a "Daniel:" card.
- No 3D mesh is needed.

**Art requests.** Drawn in code (`DrawnIcons`): chevron left/right/up, flag, close, crown, wind arrow, pip, multi-ball, wide paddle, boom burst, check. White 256 px PNGs in one style (Pillow, or Lucide/Tabler MIT), uploaded with `upload_image`: star, timer, flame, fruit, snack (donut), bowling ball, mower, bolt (blast), swipe hand. No 3D meshes. No new sounds required (a softer "your turn" chime from Pro Sound Effects optional).

**Config.** `Config.UIKit`: `ConfirmSeconds = 3`, `ConfirmGuard = 0.4`, `TurnBulbs = 10`, `UrgentSeconds = 5` (replaces the inline 5 in `GameShell`), `MaxFlashHz = 3`, `TrailDots = 6`. `Config.Hud.ResultsSeconds = 8` (replaces the inline 8 in `Results`). Layout sizes (margins, rails 132, thumb buttons 88, card heights) live in `GameLayout`, not Config, following the menus-kit-pass rule. `UI.luau`: `UI.GameColors` built from the `VenueStyle` tokens (Lime, Cyan, Orange, Purple, Sun). `Config.BoardGames.TurnSeconds` and all payout and round keys unchanged.

**Metrics.** (1) Forfeits in a match's first 10 s per 100 matches: expect -50% or more with the confirm; if total forfeits fall but turn timeouts rise, try a hold instead. (2) Finished two-player arcade matches per phone-landscape session: expect a rise with the bigger court. (3) Board-game turn timeouts per match: expect a drop with the ring and turn sound; if flat, add the timeouts-left value (server card). (4) "Again" taps per solo Results after the rename: a drop of 20% or more means revisit the copy. All from data the server already sees; a missing analytics event is a separate Tech/Data card.

**Ethics check.** Pass: no loss-framed pressure (the turn timer is gameplay); caps and diminishing-returns notes shown verbatim; no shop or plus in games or on Results (D7); no pay-to-win; no wheel or odds surface here; opponent card neutral, "Their point", no shaming copy; a 9-year-old with no Robux can use every screen (pictograms, one-word buttons, accidental-leave guard).

**How to test.** Offline: `lune run tests/run gamelayout`, `gamescreens`, `replaycontract`, `snake`, `snackdrop`, `basket`, `runescape`, `racers`, `arcadekit`, then `scripts/check.sh`. Studio (needs the lock): `python scripts/studio/studio-lock.py acquire <owner> games-ui-overhaul`, sync check; per device (device first, then orientation, before play) 750x381, 401x778, 1375x1032; drive states with `LocalPlayer:SetAttribute("DevGameScreen", "<Game>:<state>")` from the Client datamodel and live play with `DevCommands("seat", "Snake_1" | "BasketToss_1" | "RunEscape_1" | "SnackDrop_1" | "MountainRacers_1")`; toggle `DevReducedMotion`; per state run `overlap-audit.luau` (own gui, then all guis) and `measure-ui.luau`; compare in-game score with Results score (GS4-e, GS5-e); screenshots for the design-review lens; release the lock.

*Original request:* "overhaul the in-game UI screens of the existing games so they look visually appealing and professional, using good UI/UX principles." (Daniel, chat, 2026-11-02; scope as quoted by the main session.)

## UI brief
Files: `docs/ui/games-ui-overhaul.md` and `docs/ui/games-ui-overhaul.html` (mockup of all ten games, the shell, Results and the waiting panel at phone landscape, portrait and tablet; toggles for reduced motion, region outlines, short vs verbatim notes, replay).
- One anatomy for every game: player cards, a cream turn ring of marquee bulbs, a Play area framed like the table or cabinet (wood for café games, cabinet-glow neon trim on an Ink screen for arcade games), and Leave top-right with a two-tap confirm.
- Layout map with arithmetic per game and device (rails on 750x323, column on 401x720, cabinet panel on 1375x974), touch controls off the Play area, a no-overlap table with declared layers (intro/countdown, flash words, Results over the board, bulbs, pips) and every state.
- Quality scores (Clarity/Feedback/Reward/Visual appeal/Motivation/Mobile/Polish/Immersion/Text load): 4 or 5 on every screen; Immersion 4 and Text load 4 or more everywhere except Results with verbatim server notes (Text load 3, C4); Waiting panel Reward 3 (nothing earned while waiting). Visual appeal is 3 on every screen until the pictorial icons are uploaded (B1).
- Design lens: Q1-Q8 pass on the mockup, Q9 a watch item (both cards use one component). The frontend-design skill loaded for ui-designer.

## Economy check
No economy change (no payouts, caps, prices, boosts, wheels, refunds, snack prices, Robux products or round length). `economy-analyst` not run. Results only displays what `MatchResult` carries.

## Proposed docs/design.md changes
1. UI/UX, Game screens: replace the two bullets with the anatomy (player cards with the turn ring, Play area sized by `GameLayout`, Leave with confirm, one contextual primary, side rails on phone landscape, identity colour = the cabinet's glow, no toasts or engine touch controls over a game).
2. Results panel: buttons "Again" / "Leave" / "Done"; no shop link on the card; server copy verbatim.
3. UI/UX: in-game motion goes through `GameFx` (reduced motion; no flash above 3 Hz).

## Trello description (paste-ready, under 15 lines)
Games UI overhaul (UI lane, Risk normal; GS4 and GS5 reviewed at Risk-high strictness): one arcade-cabinet look for Checkers, Mancala, Four in a Row, Snake, Bagel Tennis, Brick Buddies, Basket Toss, Run and Escape, Mountain Racers, Snack Drop, the game shell, Results and the waiting panel.
Slices (own card each): GS0 shell (pure GameLayout, player cards, turn ring, Leave confirm), GS1 Results + waiting, GS2 board games, GS3 live arcade, GS4 replay arcade 2D, GS5 replay arcade 3D.
Criteria: taps >= 44 px; text >= 16 px, <= 3 sizes per surface; no emoji or text arrows; no UI.button; copy from GameCopy; no blink above 3 Hz and reduced motion respected; 0 unintended overlaps at 750x323, 401x720, 1375x974; Play minimums (e.g. Bagel Tennis 454x284 on phone landscape); replay-contract checksums unchanged.
Blocked: pictorial icon upload (Daniel owns uploaded assets); Studio audits wait for the Studio lock. No economy, server, remote or save change.
Pack: docs/cards/games-ui-overhaul.md · UI: docs/ui/games-ui-overhaul.md and .html
