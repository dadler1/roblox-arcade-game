# Card pack: Progression without a wall (shared arcade pool, Mastery track, Wishlist meter)
Slug: progression-without-a-wall · Trends brief: current (review by 2026-12-31) · Date: 2026-11-13
Requirements: R-0048 (related: R-0047 board payouts, R-0027 Fizz Float, R-0044 and R-0045 rides, R-0046 aura move mastery)
Lane: Economy + UI (Risk high is the strictest) · Product lane: economy · Risk: high (`DataService`, `ProfileSchema`, `TicketService`, `PayoutRules`, payout paths, `WheelService`)

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0048 | "help me brainstorm a system that wont penalize players for playing a game too much but will still make progression feel meaningful" and "I would like to have a conversation around how we can keep people playing the game for longer periods of time and also incentivizing people to pay robux for tickets and other items" (Daniel, 2026-11-13) | **1.** Playing a lot never pays nothing: after the ticket caps, play still earns an uncapped per-game mastery track that pays prestige only (titles, badges, trails), with no tickets and no gameplay advantage. Check: design pack with the numbers; economy-analyst model; spec that mastery pays no tickets or aura. (AC1 to AC5) |
| R-0048 | (same) | **2.** The daily ticket ceiling becomes a weekly pool at the same weekly total (or the soft taper fallback if the pool fails review), so a long session keeps paying at the normal rate until the pool is spent; no weekly total is higher than today's. Check: economy.spec weekly rows (7 x 90 solo ceiling not exceeded); farming and collusion scenarios. (AC6 to AC12) |
| R-0048 | (same) | **3.** A published pity rule: a player picks a target item, spins and play fill a meter, a full meter guarantees the item; the rule and odds are shown before every spin and it changes no match outcome. Check: odds policy re-review (`docs/review-policy-odds.md`) before it is built; spec on the meter; UI shows the rule. (AC13 to AC17) |
| R-0048 | (same) | **4.** Fizz Float and any later game join the shared pool and the mastery track instead of owning a cap; any Robux sale stays inside the fair-first rules (convenience only, no pay-to-win, no hidden odds, nothing won is Robux-only). Check: economy-analyst and policy review; code-reviewer on Opus for DataService and ProfileSchema changes. (AC18, AC19) |
| R-0047 | Raise board-game wins by about 45 percent ("Yes, as its own card", paraphrase; not verbatim) | Own card, ships first (see Conflicts 4). Board wins Checkers 10, Mancala 10, Four in a Row 13, Spell Volley 9; versus cap 60 unchanged. Not built by this pack. |

## Preferences and lessons applied
**Economy Brief slice (`docs/product/preferences/economy.md`):**
- **Everything that changes tickets goes through `DataService.addTickets`;** payout math lives in `PayoutRules` and `TicketService`; every tunable number lives in `Config`. The server is the authority; clients send inputs only.
- **Risk high** (Opus on the code review plus `roblox-dev:roblox-reviewer`, and a re-review): `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, remotes, payout paths, Robux products.
- **`economy-analyst` runs before and after** any change to payouts, daily caps, diminishing returns, boosts, wheel costs and odds, refunds, snack prices and products; the simulator report lands in `docs/reviews/<slug>-economy.md`. Fair-first targets are warnings until the rebalance card lands (`ENFORCE_FAIR_FIRST`).
- **Wheels show what can be won:** real prizes, rarities and odds visible; paid random items follow Roblox's rules (odds disclosure) and the ethics check for a young audience. Read `docs/review-policy-odds.md`.
- **A plus button sits wherever the ticket balance shows,** so the path of least resistance is buying more tickets; the balance readout never overlaps it and shows five to seven digits (123K).
- **No pay-to-win pressure;** rewards motivate through goals and variety (`player-motivation`), not guilt, streak loss or fake urgency.
- **A game's payout is decided from a replay** for the client-replay games (Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers): any slice that changes a rule, score or payout is Risk high.

**Game-design Brief slice (`docs/product/preferences/game-design.md`):**
- **Originality and brands.** Games are original: no recreation of a specific existing game, no real brand names. The audience is young (13 to 15 and younger): run the ethics check for any reward, random or paid element; read `docs/review-policy-aura.md`, `docs/review-policy-odds.md` and `docs/review-policy-mog.md` before touching battles or wheels.
- **Naming.** Player-facing text says Aura, the game is "The Aura Arcade". Internal ids keep old names so saved data and remotes work (`mog`, Bagel Tennis is `SpellVolley`).
- **Fun is checked by a child's eye.** Streak, combo and near-miss displays only where they suit the game (Daniel, 2026-11-04); every scoring event still gets feedback. Objectives are clear in five seconds without reading; each game has a distinct hero visual; all arcade games share one shell and art system.
- **The arena** is empty unless a tournament runs; casual battles happen in a private arena and look like idling to others; people can watch tournaments, not private battles.
- **A battle screen shows one decision at a time** with an obvious clock and who is winning.
- **Social spaces come with people and seats** (a dance floor has a DJ and dancers; a lounge has sitters). NPCs can be challenged; a venue rebuild never silently drops an interaction.
- **Small removals use a config switch** (`Config.ArcadeSigns.Disabled`) so the item can return in one line.
- **Daniel decides policy and design-direction questions in the chat** (options, recommendation first), and the answer is recorded in the pack. A ticked box or silence is not approval.
- **Spec, then plan:** `game-designer` writes the card spec with Player goal and MDA, acceptance criteria, a Test plan and the trend it follows; it says which `docs/design.md` lines change.

**UI Brief slice (`docs/product/preferences/ui.md`):**
- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise. **One style only (Daniel, 2026-11-13): every element of an arcade game screen is pixel art on one pixel grid at one pixel scale (sprites, icons, plates, bars, keys, frames and text); never mix pixel sprites with smooth vector shapes, gradients, soft shadows, glossy highlights or anti-aliased curves. Mockups are drawn from pixel maps with crisp edges, not from smooth SVG.**
- **The aura battle is a world scene, not an arcade screen (Daniel, 2026-11-12).** It shows the real player models (their hats, back items, pets and emotes) in the venue with the camera panning around them as the Mog cutscene does today: the battle is where players show their cosmetics off. No drawn or cartoon stand-in figures, no cabinet bezel, no console that fills the bottom of the screen. The UI is a light overlay on the live 3D view (Leave, Report, round score, the stop control) in the window-family sticker style, translucent where it can be, and every state is judged on a capture of the real scene. The retro arcade rule above applies to arcade games only.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons applied (`docs/quality-lessons/card-pipeline.md`): 2026-11-01 "The arcade machines and assets still look like basic polygons, this doesn't look like a professional Roblox game" (UI bar; the mockup is checked against `docs/arcade-redesign.md` section 6 at build); 2026-11-02 "Ask for approvals in the chat" (every decision below goes to Daniel in chat with a recommendation, then is recorded here); 2026-11-02 wheel rows (the meter sits beside the prizes and odds); 2026-11-13 "arcade screens are pixel art on one grid" (results lines). Venue, sign and crowd lessons do not apply: no venue change.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-13 |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-13 in chat: daily shared pool of 90 with the soft taper (full rate for the first 20 tickets per game, then half, never 0) instead of the weekly pool; free play and spent tickets fill the Wishlist meter, no extra for Robux; build order serial as in the pack (P0 policy gate, P1 R-0047, P2 pool and taper, P3 Mastery, P4 UI, P5 Wishlist meter); other items as recommended (meter 10/20/40/80, play fill 1 a day, daily XP ceiling, versus daily at 60 outside the pool, one Mastery engine with the aura titles as the Aura track, UTC days, no Mastery titles on the aura plate). Visuals still need his look. |
| P1 R-0047 board payouts built (commit "Raise board-game wins about 45 percent (R-0047)"; Opus review of the diff by the PO still to do; hand-off `docs/reviews/aura-board-payouts-build.md`, numbers `docs/reviews/economy-board-payouts.md`) | [x] 2026-11-14 |
| P2 pool and taper built (cloud run 2026-11-15: baf9c84 plus review fixes b69ccc1 to 3bf1df1, 10beb0d) | [x] reviews `docs/reviews/progression-p2-economy.md`, `progression-p2-code.md`; launch step: publish with "Migrate to latest update" (`docs/launch-checklist.md` 6a) |
| P3 Mastery engine built (9cc6e2f, fixes 10beb0d); no trail items granted (art pending), no Mastery title on the aura plate | [x] review `docs/reviews/progression-p3-code.md` |
| P4 progress UI built in code (47b69a1), not seen on a device | [x] review `docs/reviews/progression-p4-ui.md`; Studio L4 measure and the ui-reviewer contact sheet still to do |
| P5 Wishlist meter, telemetry | [ ] not started: waits for the owner's policy re-review (`docs/review-policy-odds.md`) |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/progression-without-a-wall-code.md; Opus on P2, P3, P5 and P6 if built) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane (docs/reviews/progression-without-a-wall-ui.md) | [ ] |
| Economy checked, if Economy lane (after-build run; docs/reviews/progression-without-a-wall-economy.md holds the pre-build model) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Build phases (serial, one commit each; do not start the next before the last is committed and reviewed)
The pack follows the economy analyst's numbers where they disagree with the designer's first draft (Conflicts 1). Phases are renumbered to that package; the weekly window is an optional last phase P6 that exists only if Daniel overrides.

| Phase | What | Files it touches | Review |
|---|---|---|---|
| P0 | Economy run (done: `docs/reviews/progression-without-a-wall-economy.md`) and the **policy gate**: re-review `docs/review-policy-odds.md` and add a "Wishlist meter" row; P5 may not start before the row exists (AC17) | `docs/review-policy-odds.md` | policy re-review; Daniel approves the odds wording |
| P1 | R-0047 board payouts (own card; numbers 10/10/13/9, versus 60) | `src/shared/Config.luau`, `tests/specs/economy.spec.luau` | Opus (payout path) |
| P2 | Shared arcade pool and taper, `Window = "day"`, pool 90 | `src/server/PayoutRules.luau` (`takePooled`), `src/server/TicketService.luau` (`payCapped` to `payPooled`), `src/server/ProfileSchema.luau` (`arcadePool`), `src/shared/Config.luau`, `src/server/AnalyticsEvents.luau`, `src/shared/HowToPlay.luau`; `tests/specs/payout.spec.luau`, `economy.spec.luau`, `profileschema.spec.luau`, `gamecopy.spec`, `tests/scenarios/tickets.scenario.luau`, new `tests/scenarios/arcadepool.scenario.luau` | **Opus**, then re-review of fixes |
| P3 | Mastery engine, daily XP ceiling, no tickets | new `src/shared/MasteryRules.luau`, `tests/specs/mastery.spec.luau`, `tests/scenarios/mastery.scenario.luau`; `src/server/ProfileSchema.luau` (`mastery`, `titleShown`), `src/server/StationService.luau`, `src/server/TicketService.luau` (hook on counted finishes, no ticket call), `src/server/DataService.luau` (trail grant through inventory), `src/shared/Net.luau` (one update event), `src/shared/Config.luau` | **Opus**, then re-review |
| P4 | HUD pool bar, results line, Mastery strip and prestige list | `src/client/Main.client.luau`, `src/client/GameShell.luau`, `src/client/Menus.luau` (or a new client module), `src/client/Icons.luau`, `src/shared/Catalog.luau` (trails: not-wheel, not-sold), `src/shared/Config.luau` | ui-reviewer (three devices, compare to mockup); Sonnet code review |
| P5 | Wishlist meter (after the P0 gate) | new `src/shared/WishRules.luau`, `tests/specs/wishlist.spec.luau`, `tests/scenarios/wishlist.scenario.luau`; `src/server/WheelService.luau` (fill on spin, grant on full), `src/server/ProfileSchema.luau` (`wish`), the wheel screen in `src/client/Menus.luau`, `src/shared/Config.luau`, `docs/review-policy-odds.md` | **Opus**, then re-review; ui-reviewer |
| P6 (optional) | Weekly window and day guard, only if Daniel overrides Conflict 1 | `PayoutRules`, `Config`, same specs, collusion and farm scenario | Opus |

Shared files across phases: `Config.luau`, `ProfileSchema.luau`, `Menus.luau`, `economy.spec.luau`, `Icons.luau`, `Catalog.luau`: claim them per phase and release at the commit. Fizz Float (R-0027, `docs/cards/idea-robloxian-slingshot.md`) must read its payout from `Share.FizzFloat`; if it is built first, P2 adds the line.

## Files this ticket will touch
All files in the table above, plus `docs/ui/progression-without-a-wall.html` and `.md` (mockup, already written), `docs/design.md` (after approval only, see Proposed edits) and `docs/review-policy-odds.md`.

## Acceptance criteria
Reconciled with the economy report (numbers in brackets show where it changed the designer draft). Each maps to a Requirements row (R-0048.n).
- [ ] AC1 [spec] (R-0048.1) Mastery XP is granted only for counted finishes (at least 15 s, no forfeit, leave or dnf), at 10 a minute with a 600 s cap and +5 for a win, podium or personal best, halved after the 5th match with the same opponent in 24 h, never 0.
- [ ] AC2 [spec] (R-0048.1) Level n costs min(100 + 50(n-1), 600) XP with no top level; level 3 = 450 XP; badges at levels 3/10/20/35/50, titles at 10/50, trails at total levels 25/60/120.
- [ ] AC2b [economy] (R-0048.1) [new, from the economy report] A daily XP ceiling (`DailyXpFull = 1500`, then `DailyXpFactor = 0.25`, never 0) so an idle or scripted account cannot reach level 50 in 1.9 days; a dedicated honest player still gets a "done for today" moment.
- [ ] AC3 [spec] (R-0048.1) No Mastery path calls `addTickets` or changes either aura ledger (source scan plus scenario); boost and bought tickets leave XP unchanged.
- [ ] AC4 [ui] (R-0048.1) After the pool or a game's full-rate share is spent, the results screen still shows XP gained and progress toward the next level.
- [ ] AC5 [spec] (R-0048.1) AuraTitles rungs, plate text and thresholds are unchanged; the prestige list shows aura rungs, game titles and move counters from one source.
- [ ] AC6 [economy] (R-0048.2) [changed] The shared arcade pool pays at most 90 a UTC day (7 x 90 = 630 a week, the same as today's solo ceiling); versus stays 60 a day outside the pool. If Daniel overrides to the weekly window, at most 630 a calendar week and 270 a day, and the rolling 7-day figure (1,260 at guard 270 per the analyst) is stated to him.
- [ ] AC7 [spec] (R-0048.2) Each game pays full rate up to its daily share (20; Racers practice 10), then 50% rounded down with at least 1 per paying play, until the pool is spent; it never pays 0 while the pool has room.
- [ ] AC8 [economy] (R-0048.2) Casual (20 min) and board-gamer profiles earn exactly what they earn today in `economy.spec`; every first-spin target still passes (the solo-hint newcomer's Epic spin moves 19 to 15 min).
- [ ] AC9 [economy] (R-0048.2) A colluding pair stays at 120 a day and a hub at 60 (versus unchanged); a scripted farm account earns at most 630 a calendar week from the arcade.
- [ ] AC10 [spec] (R-0048.2) `Window = "day"` is the shipped mode (the soft-taper fallback R-0048.2 allows); `Window = "week"` is a Config switch that exists only if P6 is approved; switching needs no data migration.
- [ ] AC11 [spec] (R-0048.2) New profile fields default on load (reconcile); a v2 save without them loads with no loss; `VERSION` unchanged; damaged records start fresh.
- [ ] AC12 [ui] (R-0048.2) [changed] The HUD shows the pool as a bar filling toward full ("earned today" in day mode; the mockup's "week roll" is redrawn if Daniel picks the weekly window), with no countdown, no hours and no loss words; when full it points at Mastery and the rides, never at the shop; a 6-ticket payout is visibly more than 1 px of the bar.
- [ ] AC13 [spec] (R-0048.3) Spin fill = wheel cost / 50 (Basic 1, Epic 2, Super Epic 5); play fill = 1 per counted finish, at most **1** a UTC day (economy: 2 a day gives a casual 63% free fill); thresholds 10/20/40/80 by target rarity.
- [ ] AC14 [spec] (R-0048.3) A full meter grants the target exactly once (idempotent, saved before it is shown); overflow carries; the target must be unowned and in the ticket pool (no season item during its season); duplicate refunds unchanged.
- [ ] AC15 [spec] (R-0048.3) Wheel odds and roll results are identical with and without a meter (10,000-seed comparison); the meter never touches a match.
- [ ] AC16 [ui] (R-0048.3) The rule, the target and the fill are visible on the wheel screen before every spin, beside "Prizes & odds"; no shop link or buy control sits on the meter; Spin! stays unobstructed.
- [ ] AC17 [spec] (R-0048.3) The odds-policy re-review row for the Wishlist meter exists in `docs/review-policy-odds.md` before the P5 commit.
- [ ] AC18 [spec] (R-0048.4) Fizz Float (when built) pays from the shared pool with share 20 and has a Mastery track; bumper cars and the ball pit pay no tickets and have no track.
- [ ] AC19 [spec] (R-0048.4) No developer product, pass or prompt sells XP, levels, titles, trails, meter points or targets (source scan of `Config.Products` and `ShopService`); Small at 0.5 R$ a ticket and Medium 350 tickets for 150 R$ (R-0065, 2026-11-29: the PO accepts that bought tickets fill the meter 16.7% more for each Robux on Medium), no decoy, nothing won is Robux-only.
- [ ] AC20 [ui] (R-0048, all) Phone landscape 750x381 first, then 401x778 and 1375x1032: pool bar, results line, meter and Mastery strip fit with no overlap of the ticket plus button or Spin!, no text under the minimums in the brief.

## Test plan
Layers by Lane and Risk (`docs/testing.md`): L1 and L2 (Standard), L4 device matrix (UI), economy simulator report (Economy), L2 receipts and data tests plus a re-run after fixes (Risk high). L3 is not needed: no venue or world change.

| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1, AC2, AC2b | L1 | `lune run tests/run mastery` (`tests/specs/mastery.spec.luau`) | `docs/reviews/progression-without-a-wall-code.md` (test output) | todo |
| AC3 | L1 + L2 | `mastery.spec` source scan; `tests/scenarios/mastery.scenario.luau` (`lune run tests/run --layer L2 mastery`) | same | todo |
| AC4 | L4 | `scripts/studio/measure-ui.luau` on the results panel after a dev grant spends the pool | `docs/reviews/progression-without-a-wall-ui.md` | todo |
| AC5 | L1 | `lune run tests/run auratitles` unchanged plus the prestige-list case in `mastery.spec` | code review file | todo |
| AC6, AC7, AC10 | L1 | `lune run tests/run payout` (`takePooled`: day, taper, floor of 1, never 0) | code review file | todo |
| AC8, AC6 | Economy | `lune run tests/run economy` (`ENFORCE_FAIR_FIRST` rows; day-mode rows 165/175/205 and 1,195 kept) and the after-build analyst run | `docs/reviews/progression-without-a-wall-economy.md` | todo |
| AC9 | L2 | `tests/scenarios/arcadepool.scenario.luau` (pair, hub, scripted farm, 7-day sequence) plus `economy.spec` | code review file | todo |
| AC11 | L1 + L2 | `lune run tests/run profileschema` (old save, damaged record); data test that a v2 save loads | code review file | todo |
| AC12, AC16, AC20 | L4 | `measure-ui.luau` at 750x381, 401x778 and 1375x1032; contact sheet; compare images to `docs/ui/progression-without-a-wall.html` renders | `docs/reviews/progression-without-a-wall-ui.md` | todo |
| AC13, AC14 | L1 + L2 | `lune run tests/run wishlist`; `tests/scenarios/wishlist.scenario.luau` (idempotent grant, overflow, carry) | code review file | todo |
| AC15 | L1 | `wheel.spec` 10,000-seed comparison with and without a meter | code review file | todo |
| AC17, AC19 | L1 | doc and source scan inside `wishlist.spec` (policy row present; no product sells points) | code review file | todo |
| AC18 | L1 | `economy.spec` and `gamekit` rows when Fizz Float lands | code review file | todo |
| R-0047 (P1) | L1 + Economy | `lune run tests/run economy` (board wins 10, 10, 13 and 9; forfeit wins and draws unchanged; one win fits under the versus cap 60; the board gamer stays under the cap on an average day) | `docs/reviews/economy-board-payouts.md`, `docs/reviews/aura-board-payouts-code.md` | done 2026-11-14 |
| Risk high: receipts and data | L2 | purchase and `ProcessReceipt` scenarios still green after P2 and P5; `lune run tests/run --layer L2` | code review file | todo |
| Risk high: re-run | L1 + L2 | full `scripts/check.sh` and the L2 layer re-run after the Opus review fixes of each Opus phase | `docs/reviews/progression-without-a-wall-code.md` re-review section | todo |
| Player-facing | playtest | `playtester`: pass the pool in Studio, check half-rate result line, set a target, dev-fill to one point short, spin, check grant and odds list | `docs/playtests/progression-without-a-wall.md` | todo |

## Hand-off
- Done: P1 (R-0047) built 2026-11-14: board wins Checkers 10, Mancala 10, Four in a Row 13, Bagel Tennis 9 in `Config.Payouts`; caps, versus 60 and diminishing returns unchanged; `economy.spec` rows and `tickets.scenario` updated; `docs/design.md` corrected. P2 to P5 not started. New P2 baselines: casual 43.5 a day, board gamer 49.5 (not 38.5 and 34.5).
- Unverified: (the mockup `docs/ui/progression-without-a-wall.html` was written but not rendered or run through `node scripts/mockjudge/run.mjs`; every economy figure is a model output from `Economy.ASSUMPTIONS`, not telemetry)
- Files held: none (this pack's helper claims are released)
- Next session needs: this pack, `docs/reviews/progression-without-a-wall-economy.md`, `docs/ui/progression-without-a-wall.md`
- Outstanding items: (close-out writes a Backlog card per item; none yet)

## Verdict
**Needs decisions.** The package is safe and fair-first if Daniel accepts the economy analyst's changes to the first draft.
1. **The weekly pool does not hold up.** The analyst finds it pays heavy players 3 days a week instead of 7, raises non-daily heavy players' weekly income (Saturday and Sunday 180 to 540), and its rolling 7-day figure is 1,260 not 1,080. Because "no weekly total higher than today's" would fail, the pack ships the soft taper fallback R-0048.2 already allows: one shared daily pool of 90 (same weekly total), full rate 20 a game then half, never 0.
2. **The wall moves earlier, so Mastery and rides must carry it.** A rotating heavy solo player reaches 90 at minute 21 and the share of a two-hour session paying 0 goes from 70% to 84%; Mastery (uncapped, prestige only) and the rides are what fill that time. Mastery needs a daily XP ceiling or a scripted account hits level 50 in 1.9 days.
3. **The Wishlist meter is a published pity rule** and needs the odds-policy re-review before it is built; with 1 play point a day a casual player reaches a named Common in 4.6 days and a Legendary in 37 (against 72 and 528 natural), and no product may ever sell points.

## Daniel to approve
Ask in chat, one at a time, recommendation first; record the answers here.
- [ ] 1. Window: (a, recommended) ship the soft taper, a shared daily pool of 90, stop after P2; (b) weekly 630 with a day guard (analyst: breaks "no weekly total higher"); (c) rolling 7-day pool (the bar drains).
- [ ] 2. Per-game shape: (a, rec) full rate for 20 a game a day then half, never 0; (b) hard 20 per game inside the pool.
- [ ] 3. Versus: (a, rec) stays daily 60 outside the pool, both agents agree; (b) weekly 420.
- [ ] 4. R-0047: (a, rec) separate card, ships first, rates 10/10/13/9 unchanged and not folded into the pool numbers; (b) fold into P2.
- [ ] 5. Daily XP ceiling for Mastery (1,500 XP then 25%, never 0): (a, rec) yes; (b) none.
- [ ] 6. Meter: thresholds (a, rec) 10/20/40/80 with play fill 1 a day; (b) doubled; (c) a pick-your-own ticket shop instead.
- [ ] 7. Rule change for Daniel: tickets bought with Robux fill the meter the same as earned tickets (a, rec; restricted players spin with earned tickets only); (b) earned only. In both cases no product sells points, fills or targets.
- [ ] 8. Season items as targets: (a, rec) not during their season; (b) yes.
- [ ] 9. Mastery titles on the aura plate: (a, rec) a later card after an aura-policy re-review; (b) in this epic.
- [ ] 10. Rides get no Mastery track (a, rec); and move mastery (R-0046) stays a counter on the same `MasteryRules` engine, not a second XP system (a, rec).
- [ ] 11. Player-facing words: "Earned today", "Your pick", "Half", "XP" instead of pool, wishlist, taper (a, rec); or keep the system words.

## Conflicts for Daniel
1. **Weekly pool versus today's total (designer versus economy-analyst).** Designer recommended week (630, day guard 270). Analyst's model: a front-loaded week, heavy solo 270/270/90/0/0/0/0; rolling 7-day 1,260, guard 180 gives 1,170, only about 105 reaches today's 630; Basket Toss fan 140 to 630 a week. Recommendation: the daily pool (decision 1a), which is R-0048.2's own fallback. This is the one place Daniel's wording ("a weekly pool") loses.
2. **Day guard 270 withdrawn** by the analyst: it only matters in week mode.
3. **Play fill 2 a day (designer) versus 1 a day (analyst).** Analyst: 2 a day is 63% free fill for a casual. Pack uses 1.
4. **R-0047 order.** Both agents agree: separate card first. Board rates only touch versus (cap 60), which stays daily and outside the pool, so they do not change the pool numbers; board-only play now reaches the versus cap at minute 54 (was 80), so watch `versusCap`. Fizz Float: under a pool of 90 it adds a game, not income, so the earlier "+20, ceiling to 110" request in the R-0027 economy report is retired; a Fizz Float fan goes from 20 to 90 a day.
5. **Mockup versus recommendation.** The ui-designer drew a six-segment "week roll"; in day mode the bar reads "earned today" and the mockup needs a small redraw (a 6-ticket payout is under 1% of a 630 bar, under 1 px). Open UI items from the ui-designer: the "Rides" button has no destination in the spec (the mockup assumes it sets the world guide beam); the two-sentence Wishlist rule does not fit the 8-word budget so the strip uses an icon equation and policy may want the sentence itself; Mastery has 14 rail rows and only 4 fit at 750x381, so the rail scrolls vertically; one pixel scale caps result numbers at 21 px on phones. The mockup was not rendered or judged; run `node scripts/mockjudge/run.mjs docs/ui/progression-without-a-wall.html` first.
6. **Mastery: one system or two.** Both agents unify: one `MasteryRules` engine, one prestige list, one chosen title; the AuraTitles ladder (keyed to `auraBest`) appears as the "Aura" track unchanged; Brandon's move mastery (`docs/cards/aura-moves-loadout.md`, R-0046, not built) stays a per-move counter badge in the same list and its slice B XP must use `MasteryRules`. Not settled: whether Mastery titles appear on the aura plate (decision 9).
7. **Windows are not calendar days today.** Existing caps use a rolling 24 h window from the first payout (`Config.SnakeCapWindowSeconds`); the spec moves to UTC days (and weeks only if P6). Casual players are unaffected; a player who plays across midnight UTC could get two fresh daily pools within a few hours, which the analyst's collusion and farm rows must cover. Decide whether to keep the rolling 24 h window instead.
8. **Rule changes for Daniel (not decided here):** bought tickets fill the meter (decision 7); the published guarantee itself is a pity rule outside the current "Paid random items" wording; any Robux sale beyond the existing packs is not designed here and nothing in this pack adds one.

## Card spec
(game-designer, 2026-11-13, verbatim apart from line wrapping. The economy package above overrides the numbers marked in Acceptance criteria.)

## Let play keep meaning something after the ticket caps
Label: Economy
Slug: progression-without-a-wall · Requirements: R-0048 (criteria 1-4); related R-0047 · Lane: Economy + UI · Risk: high (TicketService, PayoutRules, ProfileSchema, WheelService; Opus on every phase that touches them)

**Summary** — Today a heavy solo player hits every per-game cap by minute 36, and 70% of a two-hour session pays nothing (`docs/reviews/economy-funnel-2026-11-13.md` §3). This epic swaps the per-game walls for one shared arcade pool with a gentle per-game taper, then widens it to a week. Every week pays no more than today. Play past the pool still builds an uncapped per-game Mastery track that pays only prestige. A published Wishlist meter lets a player aim at one item and get it for sure. It is split into six build cards (P1 to P6) that ship in order, and a casual player is never worse off.

**Player goal & MDA**
- Mechanic: one arcade pool shared by the solo cabinets (each game pays full rate for its daily share, then half rate, never zero); per-game Mastery XP from every counted finish; a Wishlist meter filled by spins and a little play.
- Dynamic: a long session keeps paying until the pool is spent, then keeps levelling Mastery. Players spread across games instead of being walled out of one. Item hunting becomes a plan with a visible end.
- Aesthetic: challenge (mastery) and expression (titles, trails, the item you chose); fellowship stays the main aesthetic of the venue.
- Needs: competence strong (levels, personal-best bonus), autonomy strong (choose the game, the target and the title shown), relatedness OK (the trails and titles show in the venue; no new co-op hook, which is a later card).

**Trend fit** — Follows "Favour reasons to return on separate days over longer single sessions": the day guard means a week's pool needs at least three visits. The weekly pool tests that trend by letting one long day pay more than today, so the metrics watch days-per-week. Also follows "Cosmetics and pets": no "limited" labels and no trading, so prestige trails and wishlist targets are never limited or tradable. Ignores nothing.

**Mechanics and numbers** (proposals; economy-analyst confirms them in P0)
1. *Shared arcade pool.* It covers Snake, Snack Drop, Basket Toss, Run and Escape, Racers practice, and Fizz Float when it ships (Fizz Float gets no cap of its own: R-0048.4).
   - Weekly pool: 630 = 7 x today's solo ceiling of 90. The week is the UTC week starting Monday 00:00, the same as `QuestRules` weekly goals.
   - Day guard: 270 a UTC day (3 days' worth). It is the trend's guard against marathons and spreads the pool over 3 or more visits.
   - Per-game full-rate share: 20 a UTC day (10 for Racers practice; Fizz Float 20). After that the game pays 50% (rounded down, at least 1 per paying play), still drawn from the pool. This is the "soft taper": no game ever pays 0 while the pool has room.
   - Versus stays daily at 60, outside the pool. Honest board players never reach it (78 min of pure board play), so pooling helps nobody honest, and a weekly 420 would let a colluding pair take 840 in one day. Question for the economy report: can versus pool without weakening the 120-a-pair / 60-a-hub ceilings?
2. *Window and copy rule (no loss framing).* The pool shows as "earned this week", a bar that fills, never a store that drains. No countdown and no hours are shown; at most the weekday a fresh pool starts. Nothing ever says unspent tickets are lost, because they never existed (they are earning room, not a balance). Rolling-window caveat for the analyst: the calendar-week cap holds at 630, but two back-to-back weeks can put up to about 1,080 into a 7-day rolling window (630 in the last 3 days of one week plus 2 day guards at the start of the next). The long-run average equals today's.
3. *Soft taper fallback* (the fallback if the weekly pool fails review). P2 alone, with the window set to one day: a shared daily pool of 90, the same per-game full-rate share and taper. Weekly totals equal today's exactly. P2 is shippable by itself, and the weekly pool is a Config switch on top of it (`Window = "day"|"week"`).
4. *Mastery* (R-0048.1).
   - One track per game: the 4 cabinets, Racers, Fizz Float, the 4 board games and Brick Buddies. Rides get none.
   - XP per counted finish (the `QuestRules` counted rule: at least 15 s, no forfeit, leave or dnf) = 10 per minute of match time, capped at 600 s. Add +5 for a win, a podium place or a new personal best.
   - The same opponent pays 50% XP after 5 matches in 24 h (never 0). The boost and bought tickets have no effect on XP.
   - Level n costs min(100 + 50(n-1), 600) XP, with no top level. Level 3 takes about 45 min of one game, level 10 about 5.4 h, then 1 h a level (level 50 is about 45 h).
   - Prestige rewards, never tickets or aura, never sold, never wheel prizes, never traded: a drawn in-game badge per game at levels 3, 10, 20, 35 and 50; a game title at 10 and at 50 (fixed developer text, pattern "<Game> Ace" and "<Game> Master"); three trails keyed to total Mastery (the sum of all levels) at 25, 60 and 120.
   - *Unifying with AuraTitles and move mastery:* one system called Mastery, built on one pure engine (`MasteryRules`), with one prestige list and one chosen title. The AuraTitles ladder stays keyed to `auraBest` and appears in the same list as the "Aura" track; its thresholds, policy rows PA-5.x and plate are unchanged. Move mastery (R-0046, not built) stays a per-move duplicate counter shown as a badge in the same list. Slice B progression XP must use `MasteryRules`, not a second XP system.
5. *Wishlist meter* (R-0048.3).
   - The player picks one unowned ticket-pool item as a target and can change it at any time; points are kept.
   - Spins fill 1 point per 50 tickets of wheel cost: Basic 1, Epic 2, Super Epic 5. This is the same rate on every wheel, so it adds no nudge toward pricier wheels.
   - Play fills 1 point per counted finish, at most 2 a UTC day.
   - The meter is full at Common 10, Rare 20, Epic 40 and Legendary 80 points (500 / 1,000 / 2,000 / 4,000 tickets of spins). A named item at the published odds costs 4,286 / 11,200 / 17,600 / 31,250.
   - A full meter grants the target outright on the server. This is a separate grant, not a rigged spin, so no wheel odds change.
   - Points left over carry to the next target. If a spin wins the target naturally, the points stay and the player picks again. The target is always unowned, so a guaranteed grant is never a duplicate, and duplicate refunds are unchanged.
   - Seasonal wheel (no cost or path yet): its spins fill at the same rate when it ships. Season items cannot be targets during their season and become targets when they join the ticket wheels.
   - The rule, the target, its fill and the odds list are on the wheel screen before every spin. The meter never links to the shop.
6. *Unchanged:* the daily gift (stamps, 15 a day max, outside every cap); quests (10 a day, 30 a week, outside every cap); the aura ledgers, aura caps and titles; diminishing returns, the welcome grant, wheel odds and refunds, `ArePaidRandomItemsRestricted`; all ticket changes go through `DataService.addTickets`.

**Decisions** (choices made, with reasons): the meter grants directly rather than raising odds, so odds stay true for the policy. Point fill is per ticket, removing the Basic-wheel nudge (report weakness 5). Per-game shares stay so variety keeps paying, because Basket Toss pays 13 tickets a minute against Snake's 3. Prestige uses drawn in-game badges, because Roblox badges cost Robux to make past the free quota.

Decisions for Daniel (the designer's list; the pack's reconciled list is "Daniel to approve" above): 1 Versus (a rec) daily 60 outside the pool. 2 Arcade day guard (a rec) 270. 3 Per-game shape (a rec) full 20 then half. 4 R-0047 (a rec) separate card first. 5 Order (a rec) P2 then P3 widens to a week. 6 Meter thresholds (a rec) 10/20/40/80. 7 Play fill (a rec) 1 per finish, max 2 a day. 8 Rule change: bought-ticket spins fill the meter (a rec) yes. 9 Season items not targets during their season. 10 Mastery titles on the aura plate later. 11 Rides: no track. 12 Move mastery stays a counter on `MasteryRules`.

**Config** (new or changed, designer draft; the analyst's recommended values are in "Economy check")
- `Payouts.ArcadePool = { Window = "week", Weekly = 630, DayGuard = 270, Daily = 90, TaperRate = 0.5, Share = { Snake = 20, SnackDrop = 20, BasketToss = 20, RunEscape = 20, MountainRacersPractice = 10, FizzFloat = 20 } }`; the per-game `dailyCap` / `practiceDailyCap` keys move into `Share`; `HowToPlay` reads `Share`; `Payouts.VersusDailyCap = 60` unchanged.
- `Mastery = { XpPerMinute = 10, MaxCountedSeconds = 600, BonusXp = 5, RepeatAfter = 5, RepeatFactor = 0.5, LevelBase = 100, LevelStep = 50, LevelMaxCost = 600, Badges = {3,10,20,35,50}, Titles = {10,50}, Trails = {25,60,120} }`
- `Wishlist = { TicketsPerPoint = 50, Thresholds = { Common = 10, Rare = 20, Epic = 40, Legendary = 80 }, PlayPoints = 1, PlayPointsDaily = 2, SeasonTargets = false }`
- New `ProfileSchema` fields (additive, defaults, no `VERSION` bump): `arcadePool = { week = 0, earned = 0, day = 0, dayEarned = 0 }`, `mastery = {}` (track id to XP), `titleShown = ""`, `wish = { target = "", points = 0, playDay = 0, playToday = 0 }`.

**Art requests:** three Mastery trails (bronze, silver, gold tiers), original and not a wheel item, for cosmetic-catalog; badge frames for five tiers, drawn in code (`Icons.luau`).

**Metrics:** `PayoutLimited` by reason (`taper`, `dayGuard`, `pool`, `versusCap`) and minute of visit (if more than 10% of heavy players hit the day guard every visit, revisit it); days played per week and D7/D28 against baseline (if days per week fall while session length rises, tighten the guard); share of minutes after the pool is spent that are still active play (under 20% means the prestige rewards are too weak); wishlist completion time by rarity and spins per player (if spins per player rise more than 30% with no rise in play, slow the spin fill).

**Ethics check:** no loss-framed pressure (pass; the pool fills, no countdown, never says "lost", meter points never expire); no grinding to exhaustion (pass with a guard); purchases separate from play (pass; no buy button on the meter, bar or Mastery); no pay-to-win (pass; prestige only, nothing sold); paid random items (pass, pending the P0 policy re-review; odds unchanged and shown, guarantee published before every spin, restricted path untouched, no trading); positive social pressure (pass; titles and trails opt-in, no rank shaming, no announcements); a 9-year-old with no Robux (pass; play fills the meter, a casual earns what they do today).

**How to test:** offline `lune run tests/run payout`, `mastery`, `wishlist`, `economy`, `profileschema`, and `lune run tests/run --layer L2`; in Studio a dev grant to near the pool, play one cabinet past its share and check the half-rate payout and the XP line; set a wishlist target, dev-fill to 1 point short, spin, check the grant and that the odds list is unchanged; `measure-ui.luau` at 750x381.

**Designer's checks before building:** (1) today's windows are rolling 24 h from the first payout, the spec moves them to UTC days and weeks (see Conflicts 7); (2) "7 x 90 not exceeded" only holds per calendar week in week mode (the analyst shows 1,260 rolling at guard 270); (3) keeping versus daily at 60 goes against Daniel's "one weekly pool" wording but both agents recommend it.

## UI brief
Files: `docs/ui/progression-without-a-wall.md` and `docs/ui/progression-without-a-wall.html` (28 `data-frame` frames, every capture and overlay a `data-layer`, window-family sticker style over real captures as in `docs/ui/aura-timing-clash-overlay.html`; arcade result card in pixel art on a 3 px grid, 6 px on tablet). Phone landscape 750x381 first, then 401x778 and 1375x1032.
- HUD: one continuous bar of 90 ("earned today", no words) under the ticket readout, same 136x44 size; the plus stays clear. Full state: a tick badge and a 5-word banner, then an Earned-today card with per-game full or half ticket and "Mastery" and "Rides" buttons.
- Results: pixel-art card with full, half, done-today and level-up states.
- Wheels: a "Your pick" strip with none, empty, partial, picker, won and odds-screen frames; no shop control; Spin clear.
- Mastery: rail by game, medals at 3/10/20/35/50, titles at 10/50, trails at 25/60/120, the Trophies list with title pick, an empty game.
- Quality score: 4 on every line (Immersion, Text load and Fun at 4; Motivation 5), provisional because the mockup was not rendered or run through mockjudge. Design-review-lens critique and exact copy are in the brief. Mockup needs a day-mode redraw (Conflicts 5).

## Economy check
Report: `docs/reviews/progression-without-a-wall-economy.md` (pre-build model; economy.spec still passes, 287 checks; nothing measured, all from `Economy.ASSUMPTIONS`).
- Verdict: the recommended package meets fair-first targets and is safe against farming. Casual, board gamer and newcomer first-spin times equal today's or are faster (solo-hint Epic spin 19 to 15 min). Solo ceiling 90, versus 60, pair 120, hub 60, scripted farm 630 a week.
- Window="week" should not ship (see Conflicts 1). Pool sets the wall, not the taper: rotating heavy solo player reaches 90 at minute 21; 2-hour share paying 0 goes 70% to 84%; taper rate 0.25 to 0.75 only moves it 19 to 23 min.
- Mastery pacing is real: heavy players reach total 120 at day 49 to 60 and level 50 at day 103 to 121; a casual reaches level 3 in 9 days and loses nothing. Unbounded time-based XP lets an idle or scripted account reach level 50 in 1.9 days (honest player 27): add the daily XP ceiling.
- Meter: with 1 play point a day and thresholds 10/20/40/80 a casual reaches a named Common/Rare/Epic/Legendary in 4.6 / 9.2 / 18 / 37 days against 72 / 189 / 297 / 528 natural; wheel choice not distorted; the meter fixes the catalog tail (casual 100% 2,055 days down to 568; heavy 757 down to 251) and barely moves 50%. Optional Legendary 160 gives casual 73 days. The odds policy needs the P0 row.
- R-0047: separate card first, 10/10/13/9 (board gamer 34.5 to 49.5 a day, Basic spin at 50 minutes instead of 69).
- Recommended Config: `Payouts.ArcadePool = { Window = "day", Daily = 90, TaperRate = 0.5, Share = { Snake = 20, SnackDrop = 20, BasketToss = 20, RunEscape = 20, MountainRacersPractice = 10, FizzFloat = 20 } }`; board wins 10/10/13/9, `VersusDailyCap = 60`; `Wishlist = { TicketsPerPoint = 50, Thresholds = {10,20,40,80}, PlayPoints = 1, PlayPointsDaily = 1, SeasonTargets = false }`; `Mastery` as the spec plus `DailyXpFull = 1500, DailyXpFactor = 0.25`.
- Spec rows to add or change are listed in the report: day mode keeps the 165/175/205 and 1,195 rows (week mode breaks them); `payout.spec`, `tickets.scenario`, `gamecopy.spec` and a mutation row need a rewrite for the pool. Events to add: `play` with seconds, `MatchEnd` with input counts, arcade tickets per UTC day, `PayoutLimited` with pool and taper reasons.

## Proposed docs/design.md changes
Not made; after Daniel approves.
- Economy rules, "Anti-farming": replace "daily caps on solo games" with "a shared daily arcade pool of 90 (7 x 90 = 630 a week, the old solo ceiling); each game pays full rate for its daily share (20, practice 10), then half rate, never 0; the versus cap stays 60 a day". (If Daniel picks the weekly window: "630 a UTC week, at most 270 a day".)
- Line 108: "a shared daily arcade ticket cap" becomes "a shared daily arcade pool".
- Correct the pack-size sentence ("largest pack 10 to 12 days of casual play" is 5.1 to 7.8 days) and the payout wording, with R-0047.
- New Economy bullet "Mastery": prestige-only per-game levels, a daily XP ceiling, one system with the aura titles and move counters.
- Prize wheels: a bullet for the Wishlist meter (fill, thresholds, direct grant, no odds change, shown before every spin).
- Paid random items: one line on the meter disclosure.
- UI/UX results panel: "XP and Mastery progress; the half-rate note replaces the daily-limit note."

## Trello description (paste-ready)
Progression without a wall (R-0048). Shared daily arcade pool of 90 (same weekly total) with a half-rate taper so play never pays 0 while the pool has room; uncapped per-game Mastery track paying prestige only (badges, titles, trails) with a daily XP ceiling; Wishlist meter (published pity rule, direct grant, odds unchanged); Fizz Float joins the pool. Lane Economy + UI, Risk high (Opus on P2, P3, P5).
Criteria: AC1 to AC20 in the pack; casual and board-gamer earnings unchanged; farm 630 a week, pair 120, hub 60; no product sells XP or points.
Phases: P0 policy gate, P1 R-0047 board payouts, P2 pool and taper, P3 Mastery engine, P4 UI, P5 Wishlist meter, (P6 weekly window only if overridden).
Pack: docs/cards/progression-without-a-wall.md · Economy: docs/reviews/progression-without-a-wall-economy.md · UI: docs/ui/progression-without-a-wall.html and .md
