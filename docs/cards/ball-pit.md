# Card pack: Jump-in ball pit in the Party Room
Slug: ball-pit · Trends brief: current (review by 2026-12-31) · Date: 2026-11-13
Requirements: R-0045
Lane: Standard (venue/world adds L3; adds UI only if Daniel approves the sign, D4) · Product lane: venue · Risk: normal

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0045 | "add an interactive ball pit." (a playtester, relayed by Daniel, 2026-11-13). Daniel's choice in chat: "just jump in with effects" (no throwing, no tickets). | **c1** A ball pit players can jump into, with splash and sound effects and balls that bounce when you land; no throwing and no tickets. Check: a playtester run; Studio rehearsal capture. |
| R-0045 | (same) | **c2** The ball count is capped and the pit stays inside the stage budget on phone; a player can always leave on any side and never gets stuck. Check: the stage budget audit; a rehearsal step that walks in and out on all sides. |
| R-0045 | (same) | **c3** The placement is proposed by the designer from the venue map and approved by Daniel before it is built. Check: pack approval in chat; zone check. |

## Preferences and lessons applied
Brief slice, venue lane (pasted from `docs/product/preferences/venue.md`):
- Start from the zone in `docs/venue-aesthetic-map.md` (data `src/shared/ZoneAesthetics.luau`) before choosing colours, signs, materials or lighting. One consistent palette; no other room gets cream plates. Every visual change is also reviewed with `docs/design-review-lens.md`.
- A sign is an object (own shape, bulbs or tubes), not text on a rectangle.
- Nothing walkable hangs below `Config.Venue.DoorClearance` (8.5 studs). No two floor, wall or trim pieces share a plane.
- Every prop belongs to its room and has a function; a social space is built with its people and seats together.
- Level of detail never stops a visible thing moving.
- After any venue rebuild run an interaction audit that actually fires the interaction (the pit's rehearsal walks in, lands and walks out; it does not only check parts exist).
- The venue lives in the place file, not git: export `Workspace.Venue` to `backups/` and check the fingerprint (`scripts/studio/README.md`). Claude cannot save or publish the place; Daniel does.
- One Studio user at a time (Studio lock).
Brief slice, game-design lane (relevant): originality, no brand names; young audience, run the ethics check; Daniel decides design-direction questions in chat with options and recommendation first, and the answer is recorded in the pack; social spaces come with people and seats; small removals use a config switch.
Lessons: 2026-11-01 "The arcade machines and assets still look like basic polygons, this doesn't look like a professional Roblox game" (bar of top Roblox games; the pit surface uses a tiled ball texture plus relief balls, not flat slabs). 2026-11-02 "Ask for approvals in the chat" (D1 to D7 below go to Daniel in chat). Venue rows: 2026-11-02 one consistent palette; 2026-11-04 "Every prop belongs to its room and has a function", door clearance. 2026-11-13 R-0021 "pressing E on an NPC must start the challenge" (the audit must exercise the thing, applied here as a walk in/out and landing rehearsal).
Design review lens: run on the spec (designer); run again on the built pit.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions D1 to D7) | [x] 2026-11-13 in chat: D1 Party Room centre (200,-146); D2 remove the Party Room hub and re-hang the balloons; D3 Lime in the party bay palette; D4 neon BALL PIT sign (after a short UI pass); D5 new PitSplash sound, Daniel auditions it (fallback BrickPop at lower pitch); D6 regulars in the pit as a follow-up card; D7 one card, two commits. Rides pay no tickets (confirmed 2026-11-13). Design approved; the sign mockup, if any, still needs his look. |
| Built (commit hash) | [x] cloud branch claude/sleepy-volta-srlo7b: b2dd34c (P1), e67bfe3 (P2), d5c36cb (review fixes); not seen in the world, see docs/reviews/ball-pit-build.md |
| Code review (docs/reviews/ball-pit-code.md) | [x] 0 Blocker, 2 Major (fixed) |
| Fixes re-reviewed | [x] ready |
| UI checked, if UI lane (only if D4 sign approved) | [ ] |
| Economy checked, if Economy lane (none: no economy change) | [x] n/a |
| Playtested (docs/reviews/ball-pit-playtest.md) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- New, pure: `src/shared/BallPitPlan.luau`, `src/shared/BallPitSim.luau` (run `git ls-files` for the names before creating them).
- Shared files named explicitly: `src/shared/Config.luau` (`Config.BallPit`), `src/shared/VenueLayout.luau` (`ballPit` entry), `src/shared/ArcadeFloorPlan.luau` (drop `PR_Hub`, D2). Only if D3: `src/shared/ZoneAesthetics.luau` and `docs/venue-aesthetic-map.md` (changed together).
- Server: new `src/server/BallPitBuild.luau`, `src/server/BallPitService.luau`; `src/server/Venue.luau` (hook inside the redesign branch of `ensure`, before its early return, like `QuestBoardBuild`), `src/server/Main.server.luau`, `src/server/DevCommands.luau` (Studio storm hook).
- Client: new `src/client/BallPit.luau`; `src/client/Main.client.luau`, `src/client/Sprint.luau` (wade multiplier), `src/client/Sfx.luau` (`PitSplash`, D5).
- Tests: `tests/specs/ballpit.spec.luau`, `tests/scenarios/ballpit.scenario.luau`, `tests/specs/arcadefloor.spec.luau` (pocket count), `tests/adapters/contract.json` (`BallPit` name, tag count, 4 `walkTargets`), `tests/adapters/budgets.json`, `tests/adapters/rehearsal.luau` (`ballpit` phase).
- Docs: this pack; `docs/design.md` after approval only. Venue backup in `backups/` after the build.
- Parallelism: conflicts with the Robloxian Slingshot and bumper cars tickets on `Config.luau`, `VenueLayout.luau`, `Venue.luau`, `contract.json`, `budgets.json`: claim them per commit.

## Acceptance criteria
Mapped to R-0045 c1, c2, c3.
1. [spec] (c1) A model tagged `BallPit` exists at `Workspace.Venue.BallPit`, built by `Venue.ensure()` on the redesign layout. A second `ensure` adds nothing and the pit's part count is unchanged.
2. [spec] (c1) A jump into the pit (landing inside the kerb at `LandSpeed` or faster) gives exactly one splash for that landing: one particle burst of at most `ParticlesPerBurst` particles, one `Sfx.play("PitSplash")`, every loose ball within `SplashRadius` bounces, and every ball is back at its home spot by `SettleSeconds` + 0.1 s.
3. [spec] (c1) Another player's landing produces the same splash on every client within `HearRadius`. The `Net` remote list is unchanged and the server builds no ball parts.
4. [spec] (c1) No tickets and no rewards: 10 simulated minutes in the pit leave the balance unchanged, trigger no `addTickets`, item or quest progress, and show no prompt or purchase surface.
5. [spec] (c1, c2) Inside the kerb, walk speed is `WadeSpeedMultiplier` times normal (sprint and perk included) and an R15 avatar sinks smoothly by up to `SinkDepth` across `ShallowBand`. Height and speed are back to normal within 0.3 s of leaving, sitting, `InGame`, respawning or a move of more than 20 studs.
6. [spec] (c2) Each client creates at most `LooseBalls` balls and one ParticleEmitter. `Venue/BallPit` has at most 30 parts and 0 lights. `venue_parts` stays at or below 5,000 and `arcade_parts` does not grow.
7. [spec] (c2) With 24 characters landing every second, a client plays at most `MaxBurstsPerSecond` bursts and `MaxSoundsPerSecond` sounds per second, at most one burst per character per `CharacterCooldown`, and never more than 48 live particles. No effect changes a light or uses Neon; nothing flashes faster than 3 per second.
8. [spec] (c2) On the phone landscape profile (750 x 381) at the pit view, during that 24-character landing storm, frame time stays inside the perf audit's existing limit and within 2 ms of the same view with no storm.
9. [spec] (c2) With jump disabled, a player walks in across each of the four sides to the pit centre and back out across each side, each leg within 4 s; from each of the four inner corners the player walks out within 4 s.
10. [spec] (c2) Hemmed in by four collidable avatar-sized blockers at the deep-zone centre, a player gets out with one jump plus a move within 3 s, and height and speed are restored.
11. [spec] (c2) The kerb is 1.0 high or lower. No gap narrower than 4 studs lies between the pit and any station front, wall or prop, except the side that opens onto an aisle. Nothing over the pit or its lanes hangs lower than 15 studs, and no doorway has anything lower than `Config.Venue.DoorClearance`.
12. [spec] (c3) The approved footprint and its lanes lie inside the approved zone polygon and overlap no aisle, station, reserved slot or floor pocket. The reachability audit reaches four new walk targets, one outside each side.
13. [spec] (c3) The pack records Daniel's chat answers to D1 to D4 before the first `src/` commit of this card (status table and git log order).
14. [spec] (c3) Every pit part's colour is a token of `partyBay`'s palette (plus Lime if D3), materials are Plastic, SmoothPlastic or Fabric with only the top line in Neon, and no cream plate. `zoneaesthetics.spec` passes.
15. [ui] (c1) Only if D4 is approved: the sign is one neon plate in Orange with bezel, glow stroke and icon, readable at 30 studs and on phone landscape, bottom at 15 or higher.
16. [spec] (c1) In a playtester run, at least 4 of 5 testers enter the pit unprompted within 30 s of seeing it and each sees at least one other player's splash; nobody reports getting stuck.

## Test plan
Layers required: Standard L1 + L2; venue/world adds L3; L4 (device matrix and phone perf) added for the sign and phone budget. No economy simulator (no economy change).

| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 Built once, idempotent (c1) | L1 + L3 | `lune run tests/run ballpit`; rehearsal `ballpit_present`; contract audit | `scripts/check.sh` output; `reports/<date>-ballpit/rehearsal.json` | todo |
| 2 One splash per landing (c1) | L1 + L3 | `ballpit.spec` (`isLanding`, bounce, settle); rehearsal `ballpit_splash` with capture | `reports/<date>-ballpit/rehearsal.json`; `docs/reviews/ball-pit-frames/` | todo |
| 3 Others' landings, no remote (c1) | L1 + L3 | `ballpit.spec` (Net remote list snapshot); rehearsal `ballpit_server_parts = 0` | check output; rehearsal JSON | todo |
| 4 No tickets or rewards (c1) | L2 | `lune run tests/run --layer L2 ballpit` (10 fake minutes, balance and ledger unchanged, `BallPitVisit` logged once) | check output | todo |
| 5 Wade, sink, restore (c1, c2) | L1 + L3 | `ballpit.spec` (`sinkAt`, `speedAt`, restore triggers); rehearsal `ballpit_hip_restored` | check output; rehearsal JSON | todo |
| 6 Caps and budgets (c2) | L1 + L3 | `ballpit.spec` (parts at most 30, Config caps); stage budget audit = `budgets` audit in the rehearsal `world` phase (`tests/adapters/budgets.json` rows `ballpit_parts` max 30, `ballpit_lights` max 0, `venue_parts`, `arcade_parts`, `venue_guis`) | rehearsal JSON | todo |
| 7 Crowd throttle (c2) | L1 + L4 | `ballpit.spec` (24 characters x 60 s throttle simulation); Studio storm hook (`BallPitStorm` attribute) | check output; `reports/<date>-ballpit/storm.json` | todo |
| 8 Phone perf (c2) | L4 | `perf.luau` pit view at 750 x 381, storm on and off | `reports/<date>-ballpit/perf.json` | todo |
| 9 In and out on all sides (c2) | L3 | rehearsal `ballpit_walk` (8 legs plus 4 corners, `Humanoid:MoveTo`, jump off) | rehearsal JSON | todo |
| 10 Never stuck when hemmed in (c2) | L3 | rehearsal `ballpit_hemmed` | rehearsal JSON | todo |
| 11 Kerb, gaps, overhead (c2) | L1 + L3 | `ballpit.spec`, `venuelayout.spec`; `scripts/studio/door-clearance.luau` | check output; audit log | todo |
| 12 Zone, overlaps, reachability (c3) | L1 + L3 | `lune run tests/run venuelayout`, `adapters`, `arcadefloor`; nav audit with 4 new `walkTargets` (zone check: `ZoneAesthetics.zoneAt` is `PartyRoom` for all 4 corners) | check output; rehearsal JSON | todo |
| 13 Approval before build (c3) | L6 (process) | pack status table versus `git log` order | this pack | todo |
| 14 Palette (c3) | L1 + L3 | `lune run tests/run zoneaesthetics`, `venuepalette`, `ballpit.spec` colour check; zone screenshot | check output; frames folder | todo |
| 15 Sign (c1, only if D4) | L4 | 30-stud screenshot and device simulator at 750 x 381 | `docs/reviews/ball-pit-frames/` | todo |
| 16 Playtester run (c1) | L6 | `playtester` session | `docs/reviews/ball-pit-playtest.md` | todo |

## Hand-off
(filled by the builder before it ends)
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Needs decisions: the spec is complete and consistent (no economy, no new remote, no saved data), but nothing is built until Daniel answers D1 to D4 in chat. Three things Daniel most needs to know:
1. Recommended spot is the Party Room centre at (200, -146), 12 x 12, next to the Brick Buddies ring. It does not touch the Sports Court, the open area left of Basket Toss (Slingshot) or the west wing (likely bumper cars); it needs the Party Room hub pocket (rug, 4 poufs, balloons) removed.
2. Balls are client-only (36 per player, zero server parts, zero network cost); depth is a sink illusion (lowered hip height, 0.75x speed), the kerb is 1 stud high, and jumping always gets you out.
3. It is pure free play: no tickets, no rewards, no throwing, no new remote. Pit parts stay at or below 30 and use no lights.

## Daniel to approve
- [ ] D1 Placement: Option 1, Party Room centre (200, -146), 12 x 12 (recommended). Alternatives: Option 2 lobby west (-120, 166), 16 x 12; Option 3 Photo and Rest west strip (199, 78), 10 x 10.
- [ ] D2 Party Room hub: remove the rug and 4 poufs (recommended); re-hang the balloon bunch from the ceiling over the pit (bottom at 15 or higher); keep the bench at (184, -138) as the watchers' seat.
- [ ] D3 Fourth ball colour: add Lime to `partyBay` (recommended; the row already says "confetti colours"; changes the map, `ZoneAesthetics.luau` and the spec together). Alternative: Orange, Sun, Magenta only.
- [ ] D4 Sign: one neon "BALL PIT" plate, bottom at 15 or higher; raises `venue_guis` 114 to 115 (recommended, so the pit is found). Alternative: no sign. If approved, `ui-designer` does a short world-sign pass before build.
- [ ] D5 Sound: new Pro Sound Effects `PitSplash` that Daniel auditions (recommended). Alternative: reuse `BrickPop` at pitch 0.7, no new asset.
- [ ] D6 Regulars hopping into the pit on quiet servers: follow-up Backlog card, not in this card (recommended).
- [ ] D7 One card with two commits (P1 pit, wading, exits; P2 splash, bounce, sound); P2 becomes its own card if the build runs long (recommended).

## Conflicts for Daniel
None between agents (only game-designer ran). Open decisions are D1 to D7 above, recommendation first in each. Notes:
- `ui-designer` was not run: the pit has no control, prompt, HUD or toast. The only player-facing text is the optional sign (D4); if Daniel approves it, a short ui-designer pass and mockup (`docs/ui/ball-pit.md`/`.html`, with data-frame/data-layer marks per `docs/product/judge-v2.md`) are needed before build, and criterion 15 applies.
- `economy-analyst` was not run: no tickets, rewards, caps or products sneak in (criterion 4 tests it).
- The designer could not run `git log`; the card-pipeline grep of `src/` found no ball pit code. Builder: run `git ls-files` for `BallPit*` names and `git log --oneline -i --grep="ball pit"` before creating files.

## Card spec
(game-designer output; condensed from the full spec only in Decisions detail and Config values, which are kept as written below)

### Add a jump-in ball pit to the Party Room
Label: Social (also Art and Tech/Data; Lane: Venue/world; Risk: standard, no economy, no remote, no saved data).

**Summary.** The Party Room gets an open ball pit. Players walk or jump in, sink to their thighs in coloured balls and wade a little slower. Every landing makes a burst of ball-coloured bits, a soft plastic-ball sound, and the nearby balls bounce and settle. No throwing, tickets, reward, prompt or screen UI. A free, physical "let's go" spot beside the Brick Buddies co-op ring (R-0045).

**Player goal and MDA.** Mechanic: walk over a low soft kerb or jump in; landing splashes and you sink; wade out over any side. Dynamic: friends jump in together, chain splashes, make up their own games. Aesthetic: fellowship and playful sensation. Relatedness is the main need, autonomy strong, competence weak on purpose (no score).

**Trend fit.** Social spaces open and optional (four open sides, no booking wording); every social action works without chat; "arcade with mogs" stays the headline (side attraction). No trend entry covers ball pits, so no trend changed the spec.

**How balls react (recommended: client-only animated balls).**
| Option | Server parts | Network | Verdict |
|---|---|---|---|
| A. Each client builds its own capped set of 36 anchored balls from one fixed seed and animates a damped bounce when any character lands | 0 | 0 | Recommended |
| B. Server-built static balls, each client bounces locally | +36 to 60 (venue parts 4,814 of 5,000) | 0 | Fallback |
| C. A few unanchored server physics balls | +N, ownership churn | position replication for 24 players | Rejected |
Landing = fall speed at least `LandSpeed` that drops below `SettleSpeed` inside the kerb; bounce scales with fall speed (a 7.2-stud jump lands at about 53 studs/s, full splash). Pure maths in `src/shared/BallPitSim.luau` (Lune-tested). The bed is one non-colliding surface part with a tiled ball texture; the 36 loose balls give relief and the bounce.

**Wading without trapping anyone (recommended: sink effect).** Pit stands on the existing floor at y 0 (no cutting the saved slab). Inside the kerb the client lowers its own R15 HipHeight by up to `SinkDepth` (1.6); the opaque floor and ball surface at y 0.8 hide the legs. Root position replicates, so others see it. Sink ramps over a 1.5-stud shallow band, tweens 0.25 s, no false landing (about 6.4 studs/s, below `LandSpeed`). Back at full height before the kerb. HipHeight never below 0.5; R6 gets no sink. Walk speed x 0.75 through `Sprint.apply`; jump unchanged. Kerb 1.0 high and wide (steppable); every side a full 10-stud open edge between padded round corners; outer lanes at least 4 studs, west opens onto the 10-wide PartyWalk aisle. Restore watchdog restores height and speed within 0.3 s on leaving, sitting, `InGame`, respawn, a move over 20 studs in a frame, stream-out or script error (pcall finally). No new controls: touch, gamepad and keyboard use normal move and jump. Body-blocking: jumping clears four avatars (avatars about 5 tall, jump 7.2); the rehearsal proves it; a non-colliding group is a follow-up only if the playtest shows blocking.

**Effects.** One client ParticleEmitter moved to the landing and fired `Emit(6..12)`, lifetime 0.6 s, no light emission, not Neon. Sound only through `Sfx.play`; new `PitSplash` (Pro Sound Effects, Daniel auditions), fallback `BrickPop` pitch 0.7 (approved, Daily Sounds); sounds only for landings within `HearRadius` 45 with distance falloff (`Sfx.play` is 2D). Balls within `SplashRadius` 4 bounce to `BounceHeight` and settle by `SettleSeconds` 1.2, clamped inside the pit. Throttle per client: one burst per character per 0.6 s, at most 3 bursts and 3 sounds per second, at most 36 balls moving, live particles at most 3 x 12 x 0.6 about 22 (cap 48). Nothing flashes; no lights, no Neon in effects, no camera shake. 24 players: O(24) per frame with bounding-box reject. Level of detail: beyond `FarRadius` 120 balls update at 10 Hz; a visible bounce is never skipped.

**Colours** (zone `PartyRoom`, sub-aesthetic `partyBay`: Orange, Sun, Magenta, Wall; "glossy plastic in confetti colours"; grade `orange`). Balls Orange, Sun, Magenta, plus Lime (D3). Kerb and corner pads Wall in Fabric or SmoothPlastic with a thin steady Orange Neon line on top. Texture gaps and floor mat Wall. No cream, Gold or Cyan surfaces; no new lights (`arcade_lights` 17 of 18).

**Cleanup and reset.** No state, no server ball physics, no saved data. Balls return to seeded home spots; nothing accumulates. Client folder built when the tagged `BallPit` model streams in, destroyed on stream-out.

**Economy.** No tickets, rewards, quest progress, badge or purchase surface; nothing calls `DataService.addTickets`.

**Analytics (no new remote).** A server poll every 2 s (24 bounding-box checks) logs `Analytics.custom(player, "BallPitVisit")` once per session and `BallPitSeconds` on leave.

**Build path.** `Venue.ensure()` returns early on the redesign layout (`src/server/Venue.luau` lines 1787-1792), so `BallPitBuild.ensure(venue)` is called inside that branch before the `return` (the `QuestBoardBuild` pattern). Idempotent (skips if `Venue.BallPit` exists). Builds into its own folder `Workspace.Venue.BallPit` (arcade_parts is 1,884 of 1,900) and tags the model `BallPit`. Removes the Party Room hub pocket `PR_Hub` (builder confirms instance names in the saved venue first). Venue backup export afterwards; Daniel saves the place.

**Placement options** (redesign layout coordinates; -z north, +x east).
| | Option 1 (recommended): Party Room centre | Option 2: Lobby west, mall soft-play | Option 3: Photo and Rest, west strip |
|---|---|---|---|
| Sub-aesthetic | `partyBay` | `lobby` | `photoPop` |
| Centre, footprint | (200, -146); 12 x 12 outer (x 194-206, z -152 to -140); inside kerb 10 x 10; deep zone 7 x 7 | (-120, 166); 16 x 12 (x -128 to -112, z 160-172) | (199, 78); 10 x 10 (x 194-204, z 73-83) |
| Inside zone polygon | yes | yes | yes |
| Walk lanes | W 2.1 to the PartyWalk aisle edge (aisle x + z = 32, half-width 5), then the 10-wide aisle. S 6.8 to Buddy Lounge fronts (z -133.2). E at least 4.6 to Brick Buddies ring fronts (r 19 round (194, -144)). N 9.5 to the nearest Brick Buddies front | N 15 (z 145-160) to bench line. S 18 to wall. E/W open promenade | N/S about 5 past benches at (200, 90) and (200, 66). E 5 to VideoSpine aisle (x 209-219). W 4 to x 190 edge |
| Clashes | PartyWalk end target (190, -158) is 7.2 from the nearest corner (target radius 4); bench (184, -138) and bin (200, -131) clear. Needs `PR_Hub` removed | none (Planter3 (-135, 139), Palm11 (-150, 182), Planter10 (-60, 182), benches at -120 and -150 clear) | tight between two benches and a bin at (199, 104) |
| Door clearance (8.5) | nearest door PartyArch (164, -132) is 36 studs away; only sign and balloons overhead at 15 or more | FoodCourt gate (x -105 to -65): its 15-stud reach (z <= 145) clear | VideoSouth gate (214, 38) is 35 away |
| Budgets | own folder; venue parts about +20 (4,834 of 5,000); arcade parts go down by the hub's pieces; no streamed row in range | lobby lights 8 of 8 (none allowed); 220 from spawn, outside `streamed_spawn_r160` | own folder; small |
| Why / why not | thematic home beside the co-op ring; hub balloons move over the pit | most floor, visible on the promenade; but bright mall mutes effects and is away from the arcade | smallest and darkest; cramped |

**Config** (`Config.BallPit`; geometry centre (200, -146), size 12, zone `PartyRoom` goes in `VenueLayout` redesign as `ballPit = {...}`):
```lua
Config.BallPit = {
	Enabled = true, -- one-line removal switch
	KerbHeight = 1.0, KerbWidth = 1.0,
	SurfaceY = 0.8,
	ShallowBand = 1.5, SinkDepth = 1.6, MinHipHeight = 0.5, SinkTweenSeconds = 0.25,
	WadeSpeedMultiplier = 0.75,
	RestoreTeleportStuds = 20,
	LooseBalls = 36, BallDiameter = 0.9, Seed = 45,
	LandSpeed = 16, SettleSpeed = 2, FullSplashSpeed = 50,
	SplashRadius = 4, BounceHeight = 2.2, SettleSeconds = 1.2,
	CharacterCooldown = 0.6, MaxBurstsPerSecond = 3, MaxSoundsPerSecond = 3,
	ParticlesPerBurst = 12, MinParticles = 6, ParticleLifetime = 0.6, MaxLiveParticles = 48,
	HearRadius = 45, Volume = 0.5,
	FarRadius = 120, FarUpdateHz = 10,
	Colours = { "Orange", "Sun", "Magenta", "Lime" }, -- Lime only if D3
	MaxParts = 30, SignBottomY = 15,
	VisitPollSeconds = 2,
}
```

**Art requests.** Seamless top-down tiling texture of glossy plastic balls (Orange, Sun, Magenta, Lime if D3, Wall gaps), no text or baked glow, 512 x 512, uploaded under the group (generated-asset owner risk noted); fallback plain Wall surface with the 36 loose balls. Kerb, corner pads, floor mat are code-built parts. Balloon bunch reuses `BalloonCluster`, re-hung from the ceiling. `PitSplash` from Pro Sound Effects.

**Metrics.** Share of sessions with `BallPitVisit` (under 5% means not found: add sign or move to Option 2; over 40% with a fall in first-session matches means it pulls players from games: watch onboarding). Median `BallPitSeconds` (under 10 s means flat feel: ripples or bigger dive splash later). Client frame time under storm (over 2 ms above base: `LooseBalls` 24 or `ParticlesPerBurst` 8). Any stuck or blocked report means the non-colliding pit group follow-up.

**Ethics check.** No loss-framed pressure, no grinding, purchases separate (no purchase surface), no pay-to-win, no paid random items, positive social pressure (no throwing, no counts or ranks, leaving always possible), works for a 9-year-old with no Robux, nothing flashes faster than 3 per second. All pass.

**Quality lessons the designer applied.** Zone looked up first (`partyBay`; no cream; Lime flagged for the map first); every prop has a function (hub removal decided, bench stays, balloons re-hung); social space with seats (bench; regulars as D6); door clearance; level of detail never freezes a bounce; the rehearsal exercises the path. Design review lens run on the spec (Q1, Q5, Q8 open on Lime, Q12, Q13, Q14 open: empty on quiet servers, D6); `frontend-design` skill not available there, so the lens runs again on the built pit.

## UI brief
No screen UI: no HUD element, no toast, no prompt, no control. The player learns by seeing balls and other players splashing. Only player-facing text is the optional world sign "BALL PIT" (D4, SignStyle neon plate). `ui-designer` was not run; run a short pass (mockup `docs/ui/ball-pit.md` and `.html` with data-frame/data-layer marks, `docs/product/judge-v2.md`) only if D4 is approved. Quality-score line: not applicable (no brief).

## Economy check
No economy change. Not run through `economy-analyst`: no payouts, caps, boosts, wheels, snack prices, Robux products or round length change. Criterion 4 (L2) proves balance and ledger are unchanged.

## Proposed docs/design.md changes
- "Hub world": add a row "Party Room: Brick Buddies ring, Buddy Lounge, **ball pit** (jump in, splash, bouncing balls; free play: no tickets, no rewards, R-0045)".
- "Venue and roleplay vision", pillar 1 "Props and places, not rules": add "the ball pit is a place with no rules or rewards".
- "Economy rules": add "play attractions (ball pit) are never a ticket or reward source".
- If D3: `docs/venue-aesthetic-map.md` partyBay palette adds Lime (with `ZoneAesthetics.luau` and its spec).

## Trello description (paste-ready, under 15 lines)
Ball pit (R-0045): Party Room centre (200, -146), 12 x 12 (pending Daniel's approval, D1 to D7).
Jump in: sink effect, 0.75x wade speed, splash particles, plastic-ball sound, balls bounce and settle.
Client-only balls (36 cap), no server parts, no new remote, no tickets, no throwing.
Never stuck: 1-stud kerb, four open sides, jump always exits, restore watchdog.
Budgets: pit parts at most 30, 0 lights, venue parts at most 5,000; phone storm within 2 ms.
Tests: ballpit.spec (L1), ballpit scenario (L2), rehearsal ballpit phase + budgets audit (L3), perf storm (L4), playtester.
Pack: docs/cards/ball-pit.md. UI: sign only if D4 approved (docs/ui/ball-pit.* then).
