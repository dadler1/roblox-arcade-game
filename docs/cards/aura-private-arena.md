# Card pack: Casual aura battles in private rings, arena only for tournaments
Slug: aura-private-arena · Trends brief: current (review by 2026-12-31) · Date: 2026-11-03
Lane: Risk high (also adds the UI copy check and an L3 world check)
Risk: high

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-11-03 (D1 to D5 as recommended: "Approve all five"; and: "people should be able to watch tournaments in the center, but not private battles" = D3 and D4) |
| Built | [x] 2026-11-03 (Lune: specs `auraroomplan`, `aurastandin`, `mogplacement`, `firststeps`, `zoneaesthetics`, scenarios `aurarooms` 128 checks and `mog`; Studio rehearsal run 2026-11-03-112649: aura rows and tournament rows pass; found and fixed a stand-in collision bug; see docs/reviews/aura-private-arena-rehearsal.md) |
| Code review (docs/reviews/aura-private-arena-code.md, Opus + roblox-reviewer) | [x] first pass 2026-11-03: 2 Blocker, 5 Major, 6 Minor, all fixed; roblox-dev:roblox-reviewer audit: 2 High, 6 Medium fixed |
| Fixes re-reviewed | [ ] second pass running (last allowed) |
| UI checked, if UI lane (copy and fade only) | [~] Part 2 measured 2026-11-03 on phone landscape, phone portrait and tablet portrait (see Part 2 of the UI review); open: stand-in name tag (UI-7) waits for AuraTags, a two-line busy notice on portrait, reduced motion not measured, tablet landscape not measured. Part 1 (offline) done: 3 Major, 3 Minor fixed or decided (docs/reviews/aura-private-arena-ui.md); Part 2 (measuring on three devices) waits for Studio |
| Economy checked after build, if Economy lane | n/a |
| Playtested, if player-facing | [~] scripted rehearsal done 2026-11-03 (3 runs); not yet: a pet worn, a seated start, UI part 2 on three devices, a look at the ring and the stand-in at 15 studs |

## Acceptance criteria
- [ ] AC1 [spec] With no tournament in sign-up, bracket or finals, a casual battle (regular, player or practice bot) never gets layout "pad" or "stage", and no MogShow is fired for it.
- [ ] AC2 [spec] A casual battle's start message has `layout = "room"` and the claimed ring's marks. Both real avatars are inside that ring's bounds 1.5 s after `warpAt`.
- [ ] AC3 [spec] Rings are claimed and released server-side; at most `MaxRooms` (6) exist; a released ring is reused. When all are busy the start is refused with the busy notice and nobody is moved or doubled.
- [ ] AC4 [spec] A stand-in is created in the same server step the avatar leaves, at the saved spot. Anchored; every part CanCollide, CanQuery, CanTouch off; no scripts, sounds, tools, prompts or BillboardGuis; health bar off; idle animation playing.
- [ ] AC5 [spec] Exactly one stand-in per player during a ring battle, none otherwise. Removed on return (same step), leave and disconnect; after death when the avatar is put back or within `ReturnPendingSeconds` (15).
- [ ] AC6 [spec] Every exit reason (end, left, report, error, timeout, died, removing, ingame) returns the player to the saved spot (after death: spawn, then the spot). `pendingReturn` never holds a ring CFrame.
- [ ] AC7 [spec] With a fault injected (`exitPart` raises), the sweep returns an occupant within `StrandGraceSeconds` + 1 s. A non-occupant character inside a ring is sent to spawn.
- [ ] AC8 [spec] A battle past `MaxSessionSeconds` (300) ends with no result and both players return.
- [ ] AC9 [spec] A rematch stays in the same ring with no warp; the stand-ins stay.
- [ ] AC10 [spec] Against a regular, the world rig stays put with its prompt disabled, facing the stand-in. The ring clone of the rig is destroyed at release.
- [ ] AC11 [spec] A player in a ring battle cannot join a tournament ("Finish what you're doing first.").
- [x] AC12 [spec] Tournament bracket matches still use the stage, send MogShow, cheer the crowd and dim the show (rehearsal `tournament_*` pass).
- [ ] AC13 [spec] With `AuraRooms.Enabled = false` the layout is "inPlace", no ring, no stand-in (arena still empty).
- [x] AC14 [spec] Ring plan: at most 70 parts and 3 lights, shadows off, 0 SurfaceGuis, `mogStage` palette tokens only; rings more than 2,000 studs from every venue zone and 800 apart, y 0, outside `Workspace.Venue`.
- [x] AC15 [spec] After a return the player stands on the floor (root Y within 1 stud of standing height 2 s later).
- [ ] AC16 [spec] FirstHint and Quests "show me" point at the nearest free tutorial regular, else the nearest free regular, else no arrow; never the pad.
- [ ] AC17 [spec] The pet is with the player in the ring and back afterwards; an anchored pet copy stands by the stand-in.
- [ ] AC18 [spec] No `addTickets` call and no payout change; quest progress on finish unchanged.
- [ ] UI-1 [ui] Warp in and back stay within the 1.2 s warp beat; fade 0.3 s out + 0.3 s in (measured); warp back fades in 0.6 s.
- [ ] UI-2 [ui] Beat line "Aura battle!" shows once per battle; busy toast is at most 40 chars, 16 px or more, contrast 4.5:1.
- [ ] UI-3 [ui] Zero unintended overlaps at 750x381, 401x778 and 1375x1032.
- [ ] UI-4 [ui] Busy toast appears within 0.1 s, the player stays unlocked, existing Sfx name only.
- [ ] UI-5 [ui] Reduced motion: no fade or pop, same text.
- [ ] UI-6 [ui] No "arena" and no arrow in the casual hint or Quests copy; all new text says "aura".
- [ ] UI-7 [ui] Stand-in at 15 studs shows the name tag only: no badge, no opponent name.
- [ ] [economy] none: no ticket, payout, cap or product change (AC18 covers it).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 no pad/stage/MogShow for casual | L2 | `lune run tests/run aurarooms` (new `tests/scenarios/aurarooms.scenario.luau`) | check.sh output | todo |
| AC2 start message, avatars in ring | L2 | aurarooms: start | check.sh output | todo |
| AC3 claim, release, reuse, full | L1 + L2 | `auraroomplan.spec`; aurarooms: room full | check.sh output | todo |
| AC4 stand-in shape | L1 + L2 | `aurastandin.spec` (strip list, eligibility, cap); aurarooms: double exists | check.sh output | todo |
| AC5 stand-in lifetime | L2 | aurarooms: double removal (return, leave, disconnect, died) | check.sh output | todo |
| AC6 every exit returns | L1 + L2 | `mogplacement.spec` returnPlan "room"/"timeout"; aurarooms: leave mid-battle, disconnect, opponent leaves | check.sh output | todo |
| AC7 sweep, fault injection | L2 | aurarooms: stranded | check.sh output | todo |
| AC8 timeout | L2 | aurarooms: timeout | check.sh output | todo |
| AC9 rematch in ring | L2 | aurarooms: rematch | check.sh output | todo |
| AC10 regular stays, clone destroyed | L2 + L3 | `regulars.scenario`; rehearsal `standin_present` | reports/<date>-aura-private-arena/ | todo |
| AC11 no sign-up mid-battle | L2 | `tournament.scenario` new case | check.sh output | todo |
| AC12 tournaments unchanged | L3 | rehearsal `tournament_start`, `tournament_wait` | reports/2026-11-03/2026-11-03-112649 (rehearsal), docs/reviews/aura-private-arena-rehearsal.md | done (rehearsal pass) |
| AC13 kill switch | L2 | aurarooms: disabled | check.sh output | todo |
| AC14 ring plan, distances, palette | L1 + L3 | `auraroomplan.spec`, `zoneaesthetics.spec`, `venuepalette.spec`; rehearsal `ring_budget` | reports/2026-11-03/2026-11-03-112649 (rehearsal), docs/reviews/aura-private-arena-rehearsal.md | done (ring_budget pass) |
| AC15 lands on floor | L3 | rehearsal `mog_start` (extended: in ring, then back on floor) | reports/2026-11-03/2026-11-03-112649 (rehearsal), docs/reviews/aura-private-arena-rehearsal.md | done (mog_return pass) |
| AC16 hint and quest fallback | L1 + L3 | `firststeps.spec` pickRegular fallback; rehearsal FirstHint row | reports/... | todo |
| AC17 pet goes and returns | L3 | rehearsal `standin_present` | reports/2026-11-03/2026-11-03-112649 (rehearsal), docs/reviews/aura-private-arena-rehearsal.md | done (pet in ring, back 3.9 studs from the player; follow-up stretch) |
| AC18 no ticket change | L1 + L2 | source scan in `aurastandin.spec`; `tickets.scenario` unchanged | check.sh output | todo |
| NEW main arena empty with no tournament | L3 | rehearsal `arena_empty` (casual battle running, no tournament: nobody within 4 studs of stage/pad marks, no stage/pad match) | reports/2026-11-03/2026-11-03-112649 (rehearsal), docs/reviews/aura-private-arena-rehearsal.md | done (arena_empty pass) |
| NEW idle double during private battle | L3 | rehearsal `standin_present` | reports/2026-11-03/2026-11-03-112649 (rehearsal), docs/reviews/aura-private-arena-rehearsal.md | done (standin_present pass) |
| UI-1 to UI-7 | L4 | `scripts/studio/measure-ui.luau` on 750x381, 401x778, 1375x1032; screenshot of ring wide shot and stand-in at 15 studs, reviewed with design-review-lens | reports/... | todo |
| Risk high: data and receipts | L2 | n/a (DataService, ShopService, ProcessReceipt untouched); re-run all L2 after review fixes | check.sh output | todo |

Rehearsal changes: `mog_start` checks layout "room" and player inside ring; `mog_beats` keeps its pattern; `tournament_*` unchanged and must pass; new rows `arena_empty`, `standin_present`, `ring_budget`.

## Build notes (2026-11-03): where the build differs from the design above
| Design said | Build did | Why |
|---|---|---|
| AC4 / Shape: "all parts anchored" | Only `HumanoidRootPart` is anchored; every part is non-colliding, non-queryable, no touch. A pet copy is anchored whole | A fully anchored rig cannot play the idle animation or a regular's move animations (Roblox: anchored limbs ignore Motor6D animation), so the stand-in would freeze in its last pose |
| AC1: no MogShow for a casual battle | `spectate()` returns unless the match is a tournament, so a casual battle is silent in a ring and in place (rings off) | Daniel: "people should be able to watch tournaments in the center, but not private battles" |
| Ring: truss and spot cans from ArcadeKit | Plain parts from `AuraRoomPlan` (62 parts, 2 lights) | One code plan, no dependency on the kit being present far from the venue; the pack named the meshes as a preference |
| Ring wall low enough to see over | Wall 9 studs (too tall to jump: default jump is 7.2); the cameras sit inside the ring | A contestant who jumped out would fall to the destroy height |
| Hint with a free regular: 6 words | "<Name> <habit>. Tap for an aura battle!" | The habit sentence is the tutorial (what the regular always opens with); only the arena words were removed |
| Beat line "Aura battle!" | The existing Notice toast, once on the way in | No new UI component; the existing toast already meets the 16 px rule (to measure in Part 2) |
| Quests fallback | "Try an aura battle" when a mog goal has no free regular | UI brief |
| (not in the pack) | Safety added from the reviews: a dead avatar is never swept; the seat weld is destroyed before a 6,000-stud move; the ring is freed only when both players are home; the way home waits (1 s) for streaming; absolute ring lifetime 1,200 s and timeout retry every 5 s; `Config.AuraRooms.MaxRingSeconds`, `TimeoutRetrySeconds` | Opus code review and the Roblox audit |

## Verdict
Needs decisions (5, below), then ready to build as Risk high.
1. Casual battles leave the arena entirely: Relatedness drops (nobody can watch). Tournaments keep the show.
2. Risk high by judgement: it moves real avatars 6,000 studs; a stranded child is game-breaking, so there is a sweep, a 300 s timeout, a kill switch and Opus review.
3. No economy change (casual battles pay nothing today), so `economy-analyst` did not run.

## Daniel to approve
- [x] D1 (approved by Daniel, 2026-11-03, as recommended) Challenge Pad: A prop only (recommended) / B "aura battle door" / C remove
- [x] D2 (approved by Daniel, 2026-11-03, as recommended) All 6 rings busy: busy notice "All aura rings busy. Try again soon!" (recommended) / play in place in the hall
- [x] D3 (approved by Daniel, 2026-11-03, as recommended; he added: "people should be able to watch tournaments in the center, but not private battles") Can anyone watch a casual battle: nobody for now (recommended; measure, then maybe a friends-only Watch later) / friends may watch
- [x] D4 (approved by Daniel, 2026-11-03, as recommended) Arena crowd between tournaments: stays idling (recommended; "empty" means no contestants) / hidden until sign-up
- [x] D5 (approved by Daniel, 2026-11-03, as recommended) Ring look: small neon training ring in mogStage (recommended) / plain dark box

## Conflicts for Daniel
none. Notes: the sibling `docs/cards/aura-battles.md` does not exist yet (verified), so the stand-in's aura score cannot be built until it defines the score; the stand-in freezes the pre-battle value. The mockup's toast text is 20 px; the kit toast size is to be checked at build (UI-2 needs 16 px or more).

## Card spec
**Summary** The arena shows contestants only while a tournament runs (sign-up, bracket, finals). A casual aura battle, against a player or a regular, plays in a small private training ring far from the venue. A stand-in that looks like the player idles where they stood, so others see nothing about the battle.

**MDA** Mechanic: tap a regular or accept a friend's challenge; fade; battle in your own ring; fade back to where you stood. Dynamic: casual battles are quick and private; a crowd at the arena means a tournament. Aesthetic: challenge and fellowship. Autonomy up (practise without an audience, losses are private), Relatedness down (see D3).

**Trend fit** Follows "treat reservable private spaces as a hangout risk; make them open, optional and last": a ring cannot be reserved, only entered through a battle, controls stay locked by the cutscene, and it closes at the end. Player-vs-player stays friends-only (`Config.Mog.FriendsOnly = true`, verified).

**Code facts checked (src)**
| Fact | Status |
|---|---|
| Casual battles pay no tickets (MogService header "nothing pays tickets"; `conclude` calls no TicketService/addTickets). Only `QuestService.onMog` quest progress, unchanged | verified |
| `chooseLayout` returns "pad" or "inPlace"; one `padOwner`; tournament uses "stage" | verified |
| Warp only for layout "pad": `runLoop` (streamPad, placeOnMark), `warpAt`, `MogTimeline` warp beat, `MogCutscene` line 686 dissolve | verified |
| `MogScript.setFor` sends any layout except inPlace/stage to casual shot sets, written in the pair frame; `spot:` only in stage/spectator shots, so a ring needs no camera spots | verified |
| `spectate()` sends MogShow within 120 studs; ArenaCrowd cheers on MogShow and MogState | verified |
| A player in a battle cannot join a tournament (join checks `MogService.isFree`); a tournament entrant cannot start a casual battle | verified |
| Challenging a busy or seated player gives the same line, "They're busy right now." | verified |
| Challenges come from the menu player list, not a prompt on characters | verified |
| Regular's rig is a world model; RegularService tick faces `npc.opponent.Character` | verified |
| FirstHint ends for good on MogState `start`; fallback with no free tutorial regular is the pad's `RingInner`; `Quests.mogTarget` has the same pad fallback | verified |
| Pet behaviour on a 6,000-stud move; other clients' character streaming beyond 384 studs; how zone grade applies outside venue rectangles; the default idle animation id | unverified (L3) |
| `docs/cards/aura-battles.md` and an aura score above heads | not built / does not exist |

**Chosen design**
1. Arena idle: casual battles never use "pad" or "stage"; MogShow never sent for ring battles; screens, mirrors, crowd unchanged; `ArenaCrowd` ignores contestant MogState unless layout is "stage".
2. Private ring: `Workspace.AuraRooms` pool built lazily from one code plan.

| Mechanism | Verdict | Why |
|---|---|---|
| (i) build a room per battle | rejected | about 70 instances created and streamed per start; slower, more failure modes, churn |
| (ii) pool from one template | chosen | start cost is a claim and a stream; easy to cap and audit |
| (iii) separate place via TeleportService | rejected | loading screens break the cutscene and the stand-in idea; the player visibly leaves the server; a failed teleport could strand a child; costs a rejoin |
| below the map | rejected | FallenPartsDestroyHeight is -500 |

| Topic | Rule |
|---|---|
| Where | Ring i at (Origin.X + (i-1)*Spacing, 0, 0); Origin X 6,000, Spacing 1,000: over 2,000 studs from every venue zone, 800 apart, beyond the 384 target radius, so no other client streams a ring. Outside `Workspace.Venue` (never in venue backups) |
| Size and look | Floor disc 96 across (two-shot reaches MaxPairDistance 40); marks 18 apart (VR3 "3x"). Low wall ring, black roof, truss arc with 2 spot cans (ArcadeKit Truss, SpotCan), Magenta neon floor ring, thin Cyan mark glows. No signs. Sub-aesthetic `mogStage`, palette tokens only |
| Pool and full | `MaxRooms` 6 (at most 12 stand-ins). Claim at accept/tap, before MogState `start`. All busy: busy notice, nobody moved |
| Streaming | `RequestStreamAroundAsync` around the ring before the warp (existing `streamPad` code) and around the return spot before the return `PivotTo`. The arcade may stream out for the occupant |
| Camera | Casual shot sets in the pair frame; start message carries `layout = "room"` and the ring marks; no workspace search |
| Spectators | None: no MogShow, no ScreenMirror, no AmbientAudio duck |
| Rematch | `doRematch` keeps layout, marks and `m.room`; no warp; stand-ins stay |
| Authority | MogService owns the rules; clients send inputs only; claim, release and placement server-only; the client cannot name a room |
| Cleanup | finish, leave, forfeit, disconnect (`onRemoving`), death, `InGame`, report, timeout all go through `exitPart`, then the return; ring released when both are out. Rings are runtime only |
| Never trapped | Sweep every `SweepSeconds` 1: a player in a ring with no live match for more than `StrandGraceSeconds` 3 is returned (stream, PivotTo saved spot; a second failure respawns at the normal spawn). Any non-occupant character in a ring goes to spawn. `MaxSessionSeconds` 300 (renewed on rematch) ends with no result. `pendingReturn` never holds a ring CFrame. Respawn is always at a SpawnLocation |
| Kill switch | `Config.AuraRooms.Enabled = false` gives today's in-place layout, no ring, no stand-in (arena still empty) |

3. Idle stand-in

| Case | Rule |
|---|---|
| Shape | Server clone of the avatar (Archivable flip as in `launchDouble`); remove scripts, Tools, Sounds, ProximityPrompts, BillboardGuis; all parts anchored with CanCollide/CanQuery/CanTouch off; health bar off; loops the avatar's idle animation; parented to a folder outside `Venue`, no tags; the only attribute is the aura tag's (next row) |
| Timing | Created in the same server step as the warp, at the spot the player left; destroyed in the same step the avatar lands; one per player |
| Seated (bench, stool) | Saved spot is the standing floor spot 3 studs in front of the seat; the player returns there |
| Not eligible | `InGame` (cabinet) or tournament entrant (already refused, verified) |
| Death or reset | Removed when the new avatar is put back, or after `ReturnPendingSeconds` 15 |
| Leave or disconnect | Removed at once |
| Opponent a regular | World rig stays in the arcade, idles, prompt disabled (`isBusy`), faces the stand-in; the ring uses a fresh clone of the rig, destroyed at release. Regulars never warp |
| Opponent a player | Two stand-ins, each where its player stood. If one leaves, that stand-in goes at once and the other returns after the end beat (no rematch) |
| Pet | Real pet goes with the player both ways; the stand-in gets an anchored pet copy (L3 check: no pet streaking across the hall) |
| Aura score | Sibling session (2026-11-03, proposed, pending Daniel's approval of its card): `AuraTags` (client) draws the tag from attributes, so a clone copies nothing. A stand-in gets NO BillboardGui of its own; it gets the model attribute `AuraValue` (a number, same as an NPC regular) set to the pre-battle score and FROZEN until the player returns (the real `Aura` attribute changes at the end of a battle, and a live tag would show the result to others); on return the stand-in is removed anyway. Do not use `AuraOwner` (it reads the live score). Names are not final until that card is approved |
| Chat and emotes | Bubbles and emotes stay on the real avatar in the ring; others see the chat-window line only. Proximity voice is heard at the ring (accepted) |
| Privacy and safety | No badge, opponent name or result. A challenge to that player reads "They're busy right now." (as for a cabinet). Roblox report menu and in-battle Report work unchanged (real player) |
| Cap | `MaxStandIns` 12. If a clone fails, no stand-in. No name-tag-only marker (a floating name would give the battle away) |
| Phone cost | R15 clone about 15 body parts plus accessories, at most about 40 parts, no scripts or sounds |

4. Tournaments unchanged: bracket matches keep "stage", MogShow, crowd, show dim, `onDone`, `abort`. Tutorial stays `TutorialRegulars = {"PixelPete"}`; when Pete is busy the hint points at the nearest free regular. FirstHint cannot expire because of a battle (it ends on MogState start, verified).

**Challenge Pad options (D1)**
| Option | What it is | Build cost |
|---|---|---|
| A prop only | Pad stays and keeps its tag; `chooseLayout` drops the pad branch; FirstHint and Quests fall back to the nearest free regular, else no arrow | MogService (chooseLayout, padOwner), `FirstSteps.pickRegular`, `FirstHint.arenaPad`, `Quests.mogTarget`; mog.scenario pad asserts (about lines 110-114, 162, 177, 313), mogplacement.spec. DevCommands pad audit, rehearsal world row (482), contract.json stay |
| B aura battle door | Prompt on the pad starts a battle vs the tutorial regular | A plus a prompt, regular routing, and a sign (SurfaceGuis are 90 of 90, no budget); pulls new players to an empty arena |
| C remove | Delete pad geometry | A plus VenueV2/ArenaKitPlan, `Venue.luau` (4 refs), the PadSide spot, venuev2.spec, venuelayout.spec, mogshots.spec, world-phase fixture, rehearsal rows 482/532, contract.json, and re-approval of the VR3 arena look |

**Budgets row (its own, outside the 5,000 venue and 1,900 Arcade)** Aura rings: 6 x at most 70 parts (420), at most 2 lights per ring (cap 3), shadows off, 0 SurfaceGuis, 0 Beams, 0 emitters; only occupants stream them. Stand-ins: at most 12 x about 40 parts, no scripts or sounds. Add to docs/arcade-redesign.md section 5 after approval.

**Config** `Config.AuraRooms = { Enabled = true, MaxRooms = 6, Origin = Vector3.new(6000, 0, 0), Spacing = 1000, FloorDiameter = 96, MarkSpacing = 18, PartCap = 70, LightCap = 3, SweepSeconds = 1, StrandGraceSeconds = 3, MaxSessionSeconds = 300 }`; `Config.AuraStandIn = { Enabled = true, MaxActive = 12, SeatStepOutStuds = 3 }`; `MogCutscene.WarpEnabled` is replaced by `AuraRooms.Enabled` for casual play.

**Metrics** Casual battles per session (7 days before/after; a drop over 20% reconsiders D3); ring-full notices per 100 starts (above 1: raise MaxRooms); sweep returns per day (above 0 is a bug); tournament sign-ups per server-hour.

**Ethics check** Passes: losing is private; no new reward; no purchase; no pay-to-win; works for a 9-year-old with no Robux; PvP stays friends-only; the ring closes at the end, report works, nobody can be trapped.

**Quality lessons applied** (docs/quality-lessons/card-pipeline.md rows: professional visual bar; approvals in chat) plus the design's own: zone looked up in the aesthetic map first (`mogStage`, tokens only, no cream), kit pieces not grey boxes, animated crowd untouched, arcade density untouched (rings are off-venue), n/a for signs and wheels. Master `docs/quality-lessons.md` was read by the game-designer, not by me in full.

## UI brief
Copy and fade only, no new tokens, components or SurfaceGuis. Beat line on entering the ring "Aura battle!" (nothing on the way back); busy toast "All aura rings busy. Try again soon!" (36 chars); target busy keeps "They're busy right now."; hint with no free regular "Find someone to battle" (regular icon, no arrow); Quests fallback "Try an aura battle". Warp: fade out 0.3 s, cut to ring wide shot, fade in 0.3 s inside the 1.2 s warp beat; back fades in 0.6 s; reduced motion cuts. Sfx: existing names only (Collect, Point, Denied); builder swaps in whatever the current warp plays. Quality score 44/50 (nothing under 4; the ui-designer did not read the trends brief or the lessons file in full). Files: docs/ui/aura-private-arena.md and docs/ui/aura-private-arena.html.

## Economy check
no economy change. Casual battles pay no tickets today (verified in MogService header and `conclude`); this card adds no payout, cap, boost, refund or product, so `economy-analyst` was not run.

## Proposed docs/design.md changes
- Line 106: "casual one-tap challenges, played in a private aura ring".
- Line 109: "on the challenge pad (casual)" becomes "in a private aura ring (casual), while others see the player idling; the arena stage hosts tournaments only".
- Also after approval: docs/mog-cutscene.md sections 1 and 3, docs/arcade-redesign.md section 5 budget row, docs/venue-aesthetic-map.md entry `| AuraRings | mogStage | Private training rings far east of the venue: a miniature of the arena's film set (Magenta floor ring, Purple wall, Ink floor and roof, Trim edges, Cyan only as thin mark glows; truss and 2 spot cans). No signs, no cream, no countdowns. Grade keySpots. |` and `AuraRings = { sub = "mogStage", grade = "keySpots" }` in `ZoneAesthetics.luau` (the map entry comes first, before the build).

## Files the build will touch
- New: `src/shared/AuraRoomPlan.luau`, `src/shared/AuraStandIn.luau` (pure), `src/server/AuraRooms.luau`.
- Changed: `src/server/MogService.luau` (OVERLAPS the aura-rename sibling), `src/server/MogPlacement.luau`, `src/shared/MogTimeline.luau`, `src/client/MogCutscene.luau` (line 686), `src/client/ArenaCrowd.luau`, `src/client/FirstHint.luau`, `src/shared/FirstSteps.luau`, `src/client/Quests.luau`, `src/server/RegularService.luau` (OVERLAPS npc-life), `CosmeticService.luau` (pet), `DevCommands.luau`, `src/shared/Config.luau`, `src/shared/ZoneAesthetics.luau`.
- Tests: `tests/scenarios/mog.scenario.luau` (pad asserts), new `tests/scenarios/aurarooms.scenario.luau`, `tournament.scenario`, `tests/scenarios/lib/game.luau`, new specs (`auraroomplan`, `aurastandin`), `mogplacement`, `firststeps`, `zoneaesthetics`, `venuepalette`, `tests/adapters/rehearsal.luau`, `contract.json`.
- Docs after approval: design.md, mog-cutscene.md, arcade-redesign.md, venue-aesthetic-map.md.
- Suggested order: land the aura rename in MogService first, then this card, to avoid a three-way edit.

## Open questions
- Aura score above heads (sibling `aura-battles`) is not defined yet: build the stand-in score line after it, or leave a hook.
- Pet teleport over 6,000 studs, remote-character streaming and zone grade outside the venue rectangles are unverified: L3 rows must check them.
- Proximity voice is heard at the ring, not at the stand-in (accepted; confirm).
- Toast text size (mockup 20 px vs kit 16 px).

## Trello description (paste-ready)
Casual aura battles move from the central arena to private neon rings far from the venue (pool of 6, claimed server-side). The arena shows contestants only during tournaments. While away, a stand-in idles where the player stood; it reveals nothing about the battle.
Risk high: avatar placement, MogService, cutscene. No economy change.
Criteria: AC1-AC18 and UI-1 to UI-7 in the pack.
Pack: docs/cards/aura-private-arena.md
UI: docs/ui/aura-private-arena.md and .html

## NPC challenges: who can be challenged, and the take rules (2026-11-03, Daniel's playtest of the redesigned venue)

Daniel could not challenge NPCs. Cause: only the six named regulars had a `MogPrompt`; the 18 extras that fill the redesigned venue ("Walker_<Name>") were scenery by design (`Regulars.Extras`, card arcade-life-crowd), so a player walking up to the walkers they saw got no prompt. The six named regulars also wander at 10 studs/s while the prompt reaches 12 studs. Studio check: all six named had enabled prompts (`MaxActivationDistance` 12); the 18 extras had none.

Fix: every walker gets a `MogPrompt` (ActionText "Aura battle", ObjectText its name). `RegularService.challenge` accepts any walker id; the walker stops, faces the player (or the stand-in once the player is in a ring) and holds still until the battle ends, exactly as a named regular does. An extra plays a plain habit dealt by position (`Regulars.Extras`: opener, favourite, cycle, winStay, counter, mirror), has no signature and no emotes of its own (the default move animations play), and has no name tag.

| Pool | Who | Challenge | Bracket | Name tag |
|---|---|---|---|---|
| Named regulars | the six in `Regulars.List` (ids -101 to -106) | yes | yes (`RegularService.available`) | yes |
| Extras | the 18 in `Regulars.Extras` (ids -201 to -218), redesigned venue only | yes (new) | no | no |

NPC take rules (`AuraService.settleRegular`, `AuraLedger.settleVsRegular`, `AuraRules.npcPoolTake`):
- A walker never takes. Only a player's win takes from the walker's server-side pool (made on first use, keyed by the walker's id, never shown): `Config.Aura.Regulars` PoolMin 100, PoolMax 300, Floor 50, RefillAmount 10 every 600 s, TakesPerDay 3 (counted per player across all NPCs, under one NPC key).
- NPC takes are NOT gated by `Config.Aura.TakeLive` (that switch gates only takes between players, `AuraLedger.stakeText` and the stake line); they are gated by `TakePercent > 0` and the daily cap. So the extras, being challengeable, give a win the same base gain and may be taken from.
- A busy walker (`MogService.isBusy`) is refused with "They're busy right now." as before; the private rings are the same as for a named regular.

Not done here (follow-ups): the aura plate (`AuraTags`) hangs off a regular's NameTag, so an extra shows no plate; at low graphics quality `CrowdLod` hides the extras' bodies but their prompts stay, so a hidden walker can still show "Aura battle".
