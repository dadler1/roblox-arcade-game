# Card pack: Fizz Float (the Robloxian Slingshot idea, rewritten) and a bank of three in the Sports Court
Slug: idea-robloxian-slingshot · Trends brief: current (review by 2026-12-31) · Date: 2026-11-13
Requirements: R-0027
Lane: Risk high (Economy + UI + Venue) · Product lane: game-design · Risk: high (new payout path in `TicketService`, new `ProfileSchema` field)

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0027 | "area to left of basketball area is pretty open, could fit another game there. There are some game ideas in the backlog, make it a point to add those in soon." | R-0027.1: the Robloxian Slingshot goes through the new-arcade-game kit to an approved pack (design, mockup judged with judge v2, economy check) and is built, replay contract and server authority as the other client-replay games. Check: `docs/ui/new-arcade-game-checklist.md` rows and `lune run tests/run gamekit`; the pack's approval; economy-analyst report. |
| R-0027 | (same) | R-0027.2: its station stands in the open area left of the Basket Toss area with a seat, a prompt and a score board, and the venue backup is exported after the venue change. Check: interaction audit and the stations rehearsal rows; `scripts/studio/venue-backup.luau` fingerprint. |

Daniel chose the Robloxian Slingshot as the first backlog game (Trello "Game idea: Robloxian Slingshot"). This pack proposes building it as the original rewrite "Fizz Float" (D1). Nothing here is built or approved.

## Preferences and lessons applied
Brief slice, game-design lane (pasted): games are original, no real brand names, run the ethics check on any reward; player text says Aura; fun is checked by a child's eye, streak/combo/near-miss only where they suit the game, every scoring event still gets feedback, objectives clear in five seconds, a distinct hero visual per game, one shared shell and art system; Daniel decides policy and design-direction questions in chat (options, recommendation first), a ticked box is not approval; the spec names the trend it follows and the `docs/design.md` lines that change.
Brief slice, venue lane (pasted): start from the zone in `docs/venue-aesthetic-map.md`; a sign is an object (own shape), one name on every machine of a bank, a bank is never one cabinet look; nothing walkable below `Config.Venue.DoorClearance` (8.5); every station that has a score has a board; after any venue change run an interaction audit that FIRES the prompt, and export `Workspace.Venue` to `backups/` and check the fingerprint; one Studio user at a time.
Lessons (applied): 2026-11-02 "Ask for approvals in the chat" (decisions below go to chat); 2026-11-02 dense, sectioned arcade with several cabinet looks per game (wall bank at pitch 9, three looks); 2026-11-02 "a sign on a frame must not cover or hide the frame"; 2026-11-04 doors and lintels not hanging low (sign at 16 up, clearance audit); 2026-11-04 scoreboards above every scored game (board per station); 2026-11-04 "arcade games feel bland" (retro rubric, five-second test); 2026-11-04 "I could not challenge the NPCs" and 2026-11-13 "if i hit e on them nothing happens" (the audit fires the prompt); 2026-11-01 "basic polygons" (mesh-quality bar for cabinets and sign). Design review lens: findings in the UI brief (pip ladder density, tier colours, hex versus palette names).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-13 in chat: D1 original Fizz Float (not the slingshot as pitched); D2 1-seat cabinet replayed from a seed; D3 changed: no own cap of 20 for now, Fizz Float ships with scores and boards only and its ticket payout joins the progression system (R-0048, pack progression-without-a-wall); D4 bank of 3 on the Sports Court west wall north of Door B; D5 two tickets FF-1 then FF-2; D6 Pink; tablet fill exception 67 percent accepted. Design approved; his look at the pixel-art mockup still open |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/idea-robloxian-slingshot-code.md; Opus + roblox-reviewer, Risk high) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (judge v2 on mockup and built screen, ui-reviewer R11/R12, device matrix) | [ ] |
| Economy checked after build | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
Two build tickets (D5). FF-1 the game; FF-2 the venue bank (needs `Config.GameNames.FizzFloat` first).
- FF-1 new: `src/shared/Sim/FizzFloat.luau`, `src/server/Games/FizzFloat.luau`, `src/client/Games/FizzFloat.luau`, `tests/specs/fizzfloat.spec.luau`, `tests/scenarios/fizzfloat.scenario.luau`, retro sheet `rfizz` in `art/games/`.
- FF-1 shared (name in the claim): `src/shared/Config.luau`, `GameCopy.luau`, `VenuePalette.luau`, `GameLayout.luau`, `ArcadeLayout.luau` (split steer plate, D4), `AttractPlan.luau`, `FurniturePlan.luau`, `GameAssetData.luau`, `src/client/Icons.luau`, `HowToPlay.luau`, `Main.client.luau`, `src/server/StationService.luau`, `TicketService.luau`, `ProfileSchema.luau`, `AnalyticsEvents.luau` (`GAME_TYPES`), `art/games/manifest.json`; specs `gamekit`, `replaycontract`, `economy`, `tests/lib/economy.luau`.
- FF-2: `src/shared/VenueLayout.luau`, `src/server/VenueV2.luau` (`CABINET_GAMES`, `KIT_SHIFT`, export `addStation`), `VenueKit.luau`, `src/shared/ArcadeSignPlan.luau`, specs `venuelayout`, `arcadedress`, `arcadefloor`, `tests/adapters/contract.json` (59 to 62), `tests/adapters/rehearsal.luau`, new `scripts/studio/add-fizzfloat-bank.luau`, `docs/venue-aesthetic-map.md` (after approval).
- No Net remote is added.

## Acceptance criteria
- [ ] [spec] R-0027.1: Daniel approves this pack in chat (design, mockup judged with judge v2, economy report) before any build.
- [ ] [spec] R-0027.1: `lune run tests/run gamekit` passes with `ALLOW` still empty (A1-A12, B1-B6); `replaycontract` has a `FizzFloat` entry and `GAMES` includes it.
- [ ] [spec] R-0027.1: Same seed and inputs give the same score on client and server across 200 seeds; a bot at 4 taps a second reaches every plate on each seed; taps above `MaxTapsPerSecond` add no power and a macro never outscores the fair bot.
- [ ] [spec] R-0027.1: After release, hold adds no lift until a jelly pad refills; at most `MaxBounces` per launch; a plate pays once per run; the counter pays 0; no run exceeds 110 points (derived from Config); a round ends within `IntroSeconds` + 3 launches + 1 s even with no input.
- [ ] [spec] R-0027.1: Malformed, out-of-order, future or over-limit events raise no error and change no balance; a client-sent score changes nothing; perks and cosmetics change no score; seeds are server-issued per match.
- [ ] [spec] R-0027.1: No slingshot, umbrella, source-minigame name, glass bottle, cork or creature target in code, assets or copy; nothing flashes over 3 Hz; no screen offers a purchase.
- [ ] [ui] R-0027.1: Judge v2 passes every frame (M1-M8) and scores 8+ on every line A1-A15 of `docs/product/arcade-retro-rubric.md`, first on the mockup, then on the built screen; `arcadelayout`, `arcadescreens`, `gamecopy` pass.
- [ ] [ui] R-0027.1: Lit screens 708x311, 387x684, 1333x962; fields 450x270, 369x222, 1089x654 (5:3 within 1 px; fill 85% of the short side on phones, declared `data-min-fill 67` on tablet); landscape columns 129 | 450 | 129 within 1 px; action key 111x84 or larger, steer keys 54x48 or larger, Leave 45 px hit, PLAY AGAIN 44 px high or more, 9 px between modules.
- [ ] [ui] R-0027.1: All text 24 px in the mockup and none under 16 px; at most 20 words on any frame; exactly 6 plates labelled by value, at most 2 jelly pads, at most 12 arc dots, 3 rack slots; at most 160 live and 40 transient instances.
- [ ] [ui] R-0027.1: No brightness change above 3 Hz (hand cue at most 2 Hz); every press answers within 0.1 s; every scoring event has a burst, a pop and a named `Sfx` (3+ names); no tween outside `GameFx.tween`; the bubble holds only the avatar headshot (mascot fallback); results chips plus bonus equal the server score; no shop link.
- [ ] [ui] R-0027.1: Controls reachable on 750x381, 401x778 and 1375x1032 (`measure-ui.luau`, `overlap-audit.luau`); 4 of 5 new testers land on a plate in their first run without How to Play.
- [ ] [economy] R-0027.1: `Config.Payouts.FizzFloat = { pointsPerTicket = 8, dailyCap = 20 }`, paid only through `payCapped` with its own `fizzFloat` record; `AnalyticsEvents.GAME_TYPES` gains `FizzFloat`.
- [ ] [economy] R-0027.1: `economy.spec` asserts `soloDailyCapTotal == 110`, a max run of 110 points (13 tickets, below the cap) and the ceiling totals 185 / 195 / 225 / 1335 (four hard-coded totals that otherwise fail without a hint).
- [ ] [economy] R-0027.1: Fizz Float is in the grinder mixes (grinder day 1 = 110; boosted grinder at most 110) and not in `FirstSteps.Games` (first spin stays 14 min mixed, 6 min solo); median rate at most the hinted-games average, best-run rate at most Basket Toss's median.
- [ ] [economy] R-0027.1: An idle round (no accepted input) pays 0 and does not count for quests or the gift.
- [ ] [economy] R-0027.1: After the build, the economy-analyst re-runs with measured values; if the median is 56 points or more, raise `pointsPerTicket` to 10.
- [ ] [spec] R-0027.2: `layout.stations` holds FizzFloat_1..3 at the placement below, inside `SportsCourt`, overlapping no aisle, wall or slot, 3 studs from the Door B gate; three different cabinet looks and one marquee name; the bank sign is a shaped object with every part 8.5 or more above the floor.
- [ ] [spec] R-0027.2: Each station has the `GameStation` tag, `GameType`, `Seat1` and an enabled sit prompt; firing the prompt seats the player and starts a match at once; Play Again works.
- [ ] [spec] R-0027.2: Each station has a score board (`FizzFloat` in `Config.BestScores.Games` and `Units`; the board appears within 50 studs).
- [ ] [spec] R-0027.2: The saved place has 62 stations, every seat registered; the venue backup is exported and its fingerprint recorded after the venue change.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| Kit rows A1-A12, B1-B6 (R-0027.1) | L0/L1 | `lune run tests/run gamekit` | `docs/reviews/idea-robloxian-slingshot-code.md` | todo |
| Replay contract entry (R-0027.1) | L1 | `lune run tests/run replaycontract` | same | todo |
| Determinism, reachability, tap cap, bubble, ends, 110 cap (R-0027.1) | L1 | new `tests/specs/fizzfloat.spec.luau` (200 seeds) + mutation entry (remove the tap cap) | same | todo |
| Server authority, malformed input, idle round pays 0 (R-0027.1) | L2 | new `tests/scenarios/fizzfloat.scenario.luau`, `lune run tests/run --layer L2` | same | todo |
| Cap, ceiling 110, totals, first-spin baseline (R-0027.1) | L1 | `lune run tests/run economy`; economy-analyst report before and after | `docs/reviews/idea-robloxian-slingshot-economy.md` | todo |
| `fizzFloat` field default and cap record (Risk high) | L2 | data and `payCapped` scenarios; re-run after fixes | code review | todo |
| Mockup frames, rubric A1-A15 8+ (R-0027.1) | L4 | `node scripts/mockjudge/run.mjs docs/ui/idea-robloxian-slingshot.html` (PO runs; mockup never rendered yet) | `docs/reviews/idea-robloxian-slingshot-judge.md` | todo |
| Built screen rubric; five-second contact sheet (R-0027.1) | L4 | ui-reviewer R11/R12 + judge v2 | `docs/reviews/idea-robloxian-slingshot-ui.md` | todo |
| Three devices, no overlap, text 16 px+ (R-0027.1) | L4 | `measure-ui.luau`, `overlap-audit.luau` on every state | same | todo |
| Placement fit, count 62, distinct looks (R-0027.2) | L1 | `venuelayout`, `arcadedress`, `arcadefloor`, `furnitureplan` specs | `docs/reviews/idea-robloxian-slingshot-venue.md` | todo |
| Board per station in range (R-0027.2) | L1/L2 | `scoreboardplan` spec | same | todo |
| Stations register; prompt fires and seats (R-0027.2) | L3 | `studio-rehearsal` `stations_register` (floor 62) + prompt-fires row; interaction audit | same | todo |
| Sign at 8.5+ (R-0027.2) | L3 | `scripts/studio/door-clearance.luau` | same | todo |
| Backup exported, fingerprint (R-0027.2) | L3 | `scripts/studio/venue-backup.luau` | `backups/` | todo |
| New testers, soak (R-0027.1) | L4/L6 | feature playtest, `docs/launch-checklist.md` | `docs/reviews/idea-robloxian-slingshot-playtest.md` | todo |

## Hand-off
- Done: (builder fills)
- Unverified: (builder fills)
- Files held: (builder fills)
- Next session needs: this pack, `docs/cards/idea-robloxian-slingshot-spec.md`, `docs/ui/idea-robloxian-slingshot.html` and `.md`, `docs/reviews/idea-robloxian-slingshot-economy.md`, `docs/ui/new-arcade-game-checklist.md`
- Outstanding items: (builder fills)

## Verdict
Needs decisions (D1 to D6). Three things Daniel most needs to know: (1) the pitched slingshot is a near copy of an existing Roblox minigame, so this pack builds an original rewrite, Fizz Float, and he must approve the swap; (2) it adds a payout path and a save field (Risk high) and raises the solo daily ceiling from 90 to 110 (the shared arcade cap is unbuilt and would then be set to 110); (3) the live layout is "redesign", so the bank is added by an Edit-mode Studio script, not `Venue.ensure()`, and Daniel saves the place afterwards.

## Daniel to approve
- [ ] D1 Fizz Float rewrite, not the pitched slingshot (recommended: yes)
- [ ] D2 Cabinet shape, not an avatar arena (recommended: cabinet)
- [ ] D3 Own cap 20, ceiling 110 (recommended: yes)
- [ ] D4 Placement and the UI kit change (recommended: yes)
- [ ] D5 Two tickets, FF-1 then FF-2 (recommended: yes)
- [ ] D6 Colour: Pink rather than Magenta (recommended: Pink)

## Conflicts for Daniel
Each is asked in chat with the recommendation first.
- **D1 Name and theme.** Recommend Fizz Float (original rewrite; theme, view, controls, scoring all changed; only the abstract launch, lift, steer, land order remains). Alternative: build the pitch as written (a near copy of an existing minigame, against the originality rule and trends guidance) or drop the jelly bounce too (further from the source, loses a fun beat). Daniel's request names the pitch, so the swap needs his yes.
- **D2 Shape.** Recommend a 1-seat cabinet replayed from a seed. An avatar arena cannot be replayed (up to 24 physics avatars, trust and part budget). "Launch together" is a later 1-4 seat card only if metrics justify it.
- **D3 Timing and cap.** Recommend an own daily cap of 20 now (ceiling 110, +22%; only full-cap players notice; first spin unchanged). Alternatives: share the `basketToss` record (Fizz Float pays 0 after two Basket Toss plays and the limit note names the wrong game) or wait for the unbuilt shared `ArcadeDailyCap` (delays R-0027 behind AR1 and AR2). This contradicts the shared-cap direction in design.md; conditions from the economy-analyst: the ceiling 110 is asserted as an explicit number, AR2 is later set to 110 not 90, no other solo game gets its own record before AR2, an idle round pays 0.
- **D4 Placement.** Recommend the Sports Court west wall north of Door B (below), keeping one BottleSplash hold at (-37.5, -19.5). "Left of the basketball area" is read as +z viewed from the court mouth or from in front of the Basket Toss cabinets; the other open floor (x -28..8) has no wall, so backs would face the loop. Also confirm a kit change: the three controls (steer left, steer right, shake/hold) do not fit `ArcadeLayout`'s one key per side, so the UI brief adds a split steer plate to `ArcadeLayout`. The designer notes the Sports Court map lists hoops, lanes and air hockey; "launch cabinets" would be added to its props cell. R-0026 (Show Lounge removal) borders this wall.
- **D5 Delivery.** Recommend two tickets: FF-1 the game (Risk high), FF-2 the bank, sign, board and backup after FF-1's approval and economy sign-off (the layout spec requires a registered game for every station).
- **D6 Identity colour.** The spec says Magenta; the UI designer proposes Pink because Magenta is already the Arcade and Lobby zone colour and the 20 plate's gold competes with ticket gold. Not settled between the agents; recommend Pink (the UI reason is concrete, and the bank is a neighbour of coral and orange cabinets). The bank sign accent follows.
- **Smaller UI points, flagged for Daniel's yes:** the launch result strip is the can rack on screen and the results card (same four chips); the old two-step Forfeit is dropped because the retro shell has only the Leave key (a confirm would change every arcade game); the tablet field cannot reach 85% of the short side, so `data-min-fill 67` is declared as for the Basket Toss anchor; the pip ladder on the fizz tube is dense and needs a phone check.
- Ledger wording: criterion text for R-0027 contains the pitch's name; once D1 is approved, reword it to "Fizz Float" (the PO owns the ledger).

## Card spec
Verbatim from the game-designer in `docs/cards/idea-robloxian-slingshot-spec.md` (a working file kept with this pack: summary, MDA, trend fit, design rules, originality verdict, shape, placement, how stations reach the saved place, cap options, build cost, art requests, Config, metrics, ethics check, how to test). The parts the decisions turn on:

**Placement** (yaw facing = (sin yaw, cos yaw)). Basket Toss stands at x -31, z -98..-77, yaw 60. Open floor: x -30..10, z -50..-22. Door B aisle x -40..24, z -63..-53 (gate x -40, z -58, width 12).

| Station | x | z | yaw | Footprint (w5, back 2, front 7) | Seat1 |
|---|---|---|---|---|---|
| FizzFloat_1 | -37.5 | -46.5 | 90 | x -39.5..-30.5, z -49..-44 | (-32.3, -46.5) |
| FizzFloat_2 | -37.5 | -37.5 | 90 | z -40..-35 | (-32.3, -37.5) |
| FizzFloat_3 | -37.5 | -28.5 | 90 | z -31..-26 | (-32.3, -28.5) |

Pitch 9; back 2.5 off the wall; 3 studs from the Door B gate; 17 from the `SC_Score` pocket; over 20 from Basket Toss_3; looks via `VenueKit.variantFor` (CabinetUpright, CabinetUpright_pastel, CabinetB); bank sign "bubble" shape at (-39, 16, -37.5), width 24, yaw 90, `ArcadeSignPlan.Shapes` 7 to 8.

**Saved place.** `Config.Venue.Layout` is "redesign"; `Venue.ensure()` returns early for it (the `addSnackDropCabinets` path does not run; the CLAUDE.md line is stale for this layout). Add `VenueV2.addStation(root, slot)` (idempotent, tags `GameStation`), `FizzFloat` in `CABINET_GAMES`, and an Edit-mode Studio script `scripts/studio/add-fizzfloat-bank.luau` that dresses the bank and removes one BottleSplash marker. Counts: `contract.json` 59 to 62 (`"FizzFloat": 3`), `venuelayout.spec` expected tables, rehearsal floor 62, `FurniturePlan` seats 69 to 72, reserved holds 28 to 27.

## UI brief
Updated by the ui-designer to the retro kit: `docs/ui/idea-robloxian-slingshot.md` and `docs/ui/idea-robloxian-slingshot.html`. Summary: 11 landscape, 9 portrait and 9 tablet frames plus a `world-bank` frame, each a `data-frame` that is the lit screen at 1:1 with `data-layer` marks on the intro card, results card, dim layers and hand cue, no `data-skip`, no emoji. Landscape field 450x270 between two 129 px columns (left: SCORE plaque, can rack that doubles as the launch strip, steer plate; right: Leave tab, fizz tube, SHAKE/HOLD key); all text 24 px. The world frame shows the "bubble" sign, three cabinet looks and a top-3 board. Quality score (design scores, to be corrected by the audit): Clarity 4, Feedback 4, Reward 4, Visual 4, Motivation 5, Mobile 4, Polish 4, Immersion 4, Text load 5, Fun 4; nothing under 4. The mockup has never been rendered or run through `mockjudge`, so expect the first judge run to find fixes. The old GameShell panel, `UI.scoreStrip`, wide panel and two-step Forfeit are dropped. Run: `node scripts/mockjudge/run.mjs docs/ui/idea-robloxian-slingshot.html`.

Pixel art (Daniel, 2026-11-13): every part of the screens is pixel art on one grid (art pixel 3 px on the phones, 6 px on the tablet, Arcade 5x7 pixel font, 25-swatch palette, no gradient, blur, curve or soft shadow; rule in `docs/ui/idea-robloxian-slingshot.md`, "Pixel rule"). The game's own retro sheet `rfizz` (arcade kit rule A10, at least 8 sprites) is to be cut from the mockup's pixel maps as they are.

## Economy check
Verdict: approve with changes (`docs/reviews/idea-robloxian-slingshot-economy.md`). Own cap 20 makes the solo ceiling 110 (+22%); only full-cap players are touched (catalog 80% moves from 222 to 182 days with no quests); 110 crosses the Epic price 100, so a maxed day (about 46 minutes) buys one Epic spin (Minor). At `pointsPerTicket` 8 and 1 minute a play: slow 24 pts = 3 tickets (cap in 7 plays); median 40 = 5 (4 plays); good 70 = 8 (3 plays); best 110 = 13 (2 plays); Snake 3, Snack Drop 6.4, Run and Escape about 8.5, Basket Toss 13 a minute, so Fizz Float never outpays a cabinet. First spin unchanged (14 and 6 minutes) if it stays out of `FirstSteps.Games`. Max run 110 holds because a launch scores one plate (plate values sum to 120); the build must derive it from Config and confirm what `FullTableBonus` means. Trap: four totals in `economy.spec` (165, 175, 205, 1195) become 185, 195, 225, 1335. Abuse: cap plus server replay bound it; guards are fresh server seeds and idle rounds not counting as "done" for `QuestRules.counts`. Recommended Config: `Config.Payouts.FizzFloat = { pointsPerTicket = 8, dailyCap = 20 }`, `ProfileSchema.fizzFloat = { t = 0, earned = 0 }`, `FizzFloat` in `AnalyticsEvents.GAME_TYPES`. Re-run after the build with measured values.

## Proposed docs/design.md changes (not made)
- Games table: add Fizz Float; game count 10 to 11; solo daily ceiling 90 to 110 until the shared arcade cap (AR2), which is then set to 110.
- Legal and IP avoid list: a line for the pitched minigame (its name stays in the Trello card only).
- `docs/arcade-plan.md`: 5b a one-game "launch" row in Wave 1b; section 6 and risk 7 ceiling 110.
- `docs/venue-layout-v2.md` section 6 (stations) and `docs/venue-aesthetic-map.md` (Sports Court props: launch cabinets).
- CLAUDE.md: the "Venue.ensure adds later stations" line is stale for the "redesign" layout.

## Trello description (paste-ready)
Fizz Float (R-0027): original launch-and-float arcade cabinet replacing the pitched Robloxian Slingshot; 3 launches, about 1 minute, replayed on the server from a seed.
Bank of 3 on the Sports Court west wall north of Door B, with a bank sign and score boards. Saved venue: added by an Edit-mode Studio script, backup exported.
Risk high: new payout path and ProfileSchema field; own cap 20 a day (solo ceiling 90 to 110).
Criteria: gamekit and replaycontract pass; 200-seed determinism; judge v2 8+ on A1-A15; 3 devices; 62 stations, prompts fire, boards, backup fingerprint.
Pack: docs/cards/idea-robloxian-slingshot.md (spec file alongside). UI: docs/ui/idea-robloxian-slingshot.md and .html. Economy: docs/reviews/idea-robloxian-slingshot-economy.md.
