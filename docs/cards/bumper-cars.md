# Card pack: Bumper cars (a free ride)
Slug: bumper-cars · Trends brief: current (review by 2026-12-31) · Date: 2026-11-13
Requirements: R-0044
Lane: UI · Product lane: venue + game-design · Risk: normal
(Risk is normal: the ride touches no DataService, ShopService, ProcessReceipt, ProfileSchema, Net remote, payout or ticket path, or Robux product. If a builder adds a Net remote, Risk becomes high and this pack must be redone. The code review still applies the Roblox security lens to the ownership and server checks.)

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0044 | "add bumper cars." | (1) Drivable bumper cars in a rink: several cars, real bumping, an easy exit, working on keyboard, touch and gamepad. Check: seats and prompt audit; a playtester run on 4 devices. AC1 to AC10. |
| R-0044 | (Daniel's choice in chat: a ride for fun, no tickets) | (2) A ride for fun with no tickets: no code path grants tickets, aura or any reward for it, so nothing is farmable. Check: a spec that the ride calls no `addTickets`; code-reviewer on the diff. AC11 to AC13. |
| R-0044 | (same) | (3) The placement is proposed by the designer from the venue map and approved by Daniel before it is built; props belong to the room; original design with no real brand names. Check: pack approval in chat; `docs/venue-aesthetic-map.md` zone check; design-review-lens. AC14 to AC20. |

## Preferences and lessons applied
Venue Brief slice (pasted from `docs/product/preferences/venue.md`):
- Start from the zone in `docs/venue-aesthetic-map.md` (data in `src/shared/ZoneAesthetics.luau`) before choosing colours, signs, materials or lighting. One consistent palette; no other room gets cream plates. Every visual change is reviewed with `docs/design-review-lens.md`.
- Real things get real meshes, not a stack of primitives. Inspect every generated model from front, back, side and 3/4. Mesh facing is -Z; 2 to 3 `generate_mesh` calls at a time.
- A sign is an object (own shape, bulbs or tubes), not text on a rectangle.
- Nothing walkable hangs below `Config.Venue.DoorClearance` (8.5 studs). No two floor, wall or trim pieces share a plane. The roof is continuous.
- Every prop belongs to its room and has a function; seats are real Seat parts a tall avatar can sit on.
- After any venue rebuild run an interaction audit that fires each prompt, not only checks it exists.
- The venue lives in the place file, not git: export `Workspace.Venue` to `backups/` and check the fingerprint. One Studio user at a time.

Game-design Brief slice (`docs/product/preferences/game-design.md`): games and rides are original, no real brand names, no recreation of a specific existing game; run the ethics check for any reward, random or paid element; fun is checked by a child's eye; social spaces come with people and seats; Daniel decides design-direction questions in the chat (options, recommendation first), and a ticked box is not approval.

UI Brief slice (`docs/product/preferences/ui.md`): controls are labelled, glossy, with sound; no icon-only buttons; centred and measured; phone landscape 750x381 first; icons drawn in code (`DrawnIcons`); built with `UI.make`, files start `--!nonstrict`; the retro arcade rule is for arcade games only, this is a venue ride HUD in the window-family sticker style.

Lessons applied: 2026-11-01 "The arcade machines and assets still look like basic polygons, this doesn't look like a professional Roblox game" (real generated meshes, art inspected from four angles); 2026-11-02 "Ask for approvals in the chat" (every open decision is a numbered question below, answered in chat and recorded here); 2026-11-13 R-0021 row (the audit fires each prompt); plus the venue rows on props, DoorClearance, real seats, and the UI rows on labelled controls and measured centres.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-13 in chat: placement Sky Climb atrium; Sky Climb tower retired now as a first slice of R-0026; new zone row bumperRink (Lime, zone id stays SkyClimb); 6 cars; free-roll with a 60 s idle release, no bump counter; door name BUMPER CARS; ticket stub stays on screen; keyboard exit X (never Space, see decisions); the Slingshot area is the Sports Court south half; rides pay no tickets. Design approved; his look at the mockup (judged with judge v2, see docs/reviews/bumper-cars-mockup-judge.md) and the 4 proposed docs/design.md edits still open |
| Built (commit hash) | [ ] |
| P0 built: Sky Climb tower retired behind `Config.Venue.SkyClimbTower = false` (commit hash in `docs/reviews/bumper-cars-p0-build.md`; saved place still holds the tower until W3) | [x] 2026-11-16 (bumper-p0) |
| P1 built (rules, plan, Config, specs; commit a6b7fed) | [x] 2026-11-13 |
| P2 built (server service, DevCommand audit, L2 scenario; commits 73ca317, 10ef06a) | [x] 2026-11-16 |
| P3 built (the rink in the world: `BumperRinkDress`, `Venue.addBumperRink`, Sky door named and open, rehearsal, contract and budget rows; code commit b08bfb0; saved place version 656, not published; backup `backups/venue-2026-11-18-132239.json`; `docs/reviews/bumper-cars-p3-build.md`) | [x] 2026-11-18 (bumper-p3-world) |
| P4 built (client drive `BumperDrive`, `BumperHudLayout`, ride HUD, hint, toast, key caps and drawn icons; server fixes for P3 findings 4 and 7; code commits ca6ca02, c7544ab and 060fbfe; saved place version 661, not published; backup `backups/venue-2026-11-18-154140.json`; `docs/reviews/bumper-cars-p4-build.md`; BumperBump is a stand-in sound, the PO picks the ID) | [x] 2026-11-18 (bumper-p4-drive) |
| P4 follow-up (Daniel's decisions in chat, 2026-11-18: "Centre the hints" and "Yes, hide them"): hint cards 80 high and centred within 1 px on every device and input (compact keyboard and gamepad cards on a phone held sideways); the idle toast stays 8 px right of the Goals column on a phone held sideways (it cannot centre: 300 wide); the Earned-today bar and the Aura chip stay hidden while riding and return on exit; brief and mockup numbers updated | [x] 2026-11-18 (bumper-p4-drive) |
| P5 (playtester on 4 devices) | [ ] |
| Code review (docs/reviews/bumper-cars-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | n/a (no economy effect, confirmed below) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- New: `src/shared/BumperRules.luau`, `src/shared/BumperRinkPlan.luau`, `src/shared/BumperHudLayout.luau`, `src/server/BumperCarService.luau`, `src/server/BumperRinkDress.luau`, `src/client/BumperDrive.luau`, `tests/specs/bumperrules.spec.luau`, `tests/specs/bumperrink.spec.luau`, `tests/specs/bumpernoreward.spec.luau`, `tests/scenarios/bumpercars.scenario.luau`, `docs/ui/bumper-cars.md` and `.html` (written).
- Shared files, named explicitly: `src/shared/Config.luau` (new `BumperCars` block), `src/client/Sfx.luau` (`BumperBump`), `src/client/Icons.luau` or `DrawnIcons` (`exit`, `car`, `stick`), `UI.luau` (`UI.keyCap`), `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/server/Venue.luau` (`addBumperRink` in `ensure`, after the `addSnackDropCabinets` pattern), `src/server/DevCommands.luau`, `src/shared/ZoneAesthetics.luau` and `docs/venue-aesthetic-map.md` (row, if approved), `src/shared/DoorwayPlan.luau`, `src/shared/WestWingPlan.luau`, `src/shared/AudioBeds.luau`, `tests/adapters/contract.json` (tags `BumperCar` 6, `BumperBay` 6; GameStation stays 59), `tests/adapters/budgets.json`, `tests/adapters/rehearsal.luau`.
- Phase P0 only if Option A: `src/server/WestWingDress.luau`, `src/shared/SkyClimbPlan.luau`, `tests/specs/skyclimb.spec.luau`.
- `docs/design.md` only after approval. Parallelism: Studio phases queue behind the aura wave and the Slingshot (R-0027) venue work; one Studio user at a time.

## Acceptance criteria
Tags: [spec] from the game-designer, [ui] from the UI brief. [economy] none (see Economy check). Ledger criterion in brackets.
- [ ] AC1 [spec] [1] Six cars stand in six bays, each with a Drive prompt. Firing every bay's prompt seats the player in that bay's car within 1 s. The prompt is off while the car is taken and on again once it is parked.
- [ ] AC2 [spec] [1] Input maps to motion on keyboard (WASD, arrows), gamepad (RT/LT, left stick) and touch (thumbstick). `BumperRules.driveTarget`: full throttle = MaxSpeed, full steer = TurnRate. In play a car reaches at least 80% of MaxSpeed within 1.5 s on each of 4 devices.
- [ ] AC3 [spec] [1] Exit works through the X key, the HUD Exit button, gamepad B and Jump (Space, touch jump, gamepad A, which always unseats). Every exit lands the player on the deck outside the rail within 0.5 s, never on the rink floor.
- [ ] AC4 [spec] [1] Real bumping: head-on at 10 studs/s or more, both cars' velocity along the contact normal reverses within 0.2 s; both stay upright (UpVector.Y at least 0.9), both drivers stay seated, no car exceeds MaxBumpSpeed.
- [ ] AC5 [spec] [1] Cars never push or fling avatars: `BumperCars` does not collide with `Players` or `Regulars`. A walker cannot get onto the rink floor (keep-out top at 9 or more). An unseated avatar on the floor is moved to the deck within 1 s.
- [ ] AC6 [spec] [1] A car outside the inset bounds, above floor +3, faster than MaxSpeed x SpeedSlack or tipped (UpVector.Y under 0.8) is put back on the next server tick. Three strikes in 20 s set the driver down on the deck.
- [ ] AC7 [spec] [1] On exit, death, reset, leaving the server or being unseated by another service, the car is back in its bay within ParkDelay + ReturnSeconds (3.5 s or less) and its prompt is on. A destroyed car is rebuilt at its bay.
- [ ] AC8 [spec] [1] A car that moves under 1 stud in IdleSeconds sets its driver down on the deck and parks.
- [ ] AC9 [spec] [1] Each bump: the driver hears `BumperBump` (ID verified as Pro Sound Effects or Daily Sounds), one spark burst from the single pooled emitter, at most 4 bursts a second, no camera shake, nothing flashing faster than 3 Hz.
- [ ] AC10 [spec] [ui] [1] While driving the HUD shows only the labelled Exit control and, on the first ride of a session, the input-type hint for 4 s. No counter, score or timer. Exit is a labelled button of 44 px or more on every device, 47 px clear of the touch thumbstick, same behaviour on every device (labelled 112x44 on phone landscape; 112x44 with an X keycap on keyboard; B disc on gamepad). The set-down toasts read "Parked up. Hop back in!" (idle) and "Car back in its bay." (strikes). The mockup passes `node scripts/mockjudge/run.mjs docs/ui/bumper-cars.html` (M1 to M8, 19 frames) and the built HUD matches it on 4 devices.
- [ ] AC11 [spec] [2] No ride module (`BumperRules`, `BumperRinkPlan`, `BumperHudLayout`, `BumperCarService`, `BumperRinkDress`, `BumperDrive`) calls `addTickets`; requires `DataService`, `TicketService`, `TicketWallet`, `PayoutRules`, `AuraService`, `AuraLedger`, `QuestService`, `GiftService`, `PerkService`, `ShopService`, `WheelService`; sets `InGame`; or adds a Net remote. `Config.Payouts`, `GameNames` and `SeatsRequired` have no BumperCars key. No car or bay is tagged `GameStation`. No Analytics event looks like a payout.
- [ ] AC12 [spec] [2] A player who drives, bumps and exits 20 times ends with the same tickets, battle aura, quest progress, daily-gift state AND passive aura ledger (`auraPassive`, `auraPassiveToday`) as a player who stood still for the same real time.
- [ ] AC13 [spec] [2] The code review of the diff confirms no reward path.
- [ ] AC14 [spec] [3] Daniel approves the placement option and questions 2 to 11 in chat; recorded in this pack before the world phase.
- [ ] AC15 [spec] [3] The zone row exists in `docs/venue-aesthetic-map.md` and `ZoneAesthetics.luau`; `zoneaesthetics` and `venuepalette` pass; every colour is a VenuePalette token, Cyan only as thin glow, no cream, no Gold.
- [ ] AC16 [spec] [3] The props table lists each prop with its function and room; none is on the must-not list or in a WestWingPlan lane; `backHall@-132,-150` and every bay stay reachable.
- [ ] AC17 [spec] [3] Nothing walkable hangs below 8.5 (truss, pictogram, door plates); the doorway audit passes.
- [ ] AC18 [spec] [3] Budgets: 120 parts or fewer (about 87 planned), 2 lights, 0 new SurfaceGuis, 0 Beams, 1 client emitter; `streamed_skyfloor_r160` 250,000 or less (now 246,020); `venue_parts` 5,000 or less (now 4,814).
- [ ] AC19 [spec] [3] Cars and props are original generated meshes with no text, logos or brand, inspected from front, back, side and 3/4; the design-review lens is run and its findings named.
- [ ] AC20 [spec] [3] The venue backup is exported after the venue change and the fingerprint checked.
- [ ] AC21 [spec] [1] A free bay is never held by a stranger (commit b206822, card 316). Somebody who sits in the seat of a bay that is not taken (a touch-sit or `Seat:Sit` into a parked car, or into a car mid-glide) is put out after `FreeSitterSeconds` (0.6 s) and the car is home with its prompt on within `ReturnSeconds` of that; the safety net never parks a car somebody sits in; a driver who got the seat through the prompt is never put out, and a normal exit counts 0 put-outs. Evidence: L2 scenarios 1 to 4 of `bumpercars.scenario` (`lune run tests/run bumpercars`); engine, `docs/reviews/bumper-fixes-verify.md` (card 316 table: put out at 0.78 s, mid-glide re-sit put out at 0.68 s, 18 forced re-sits with 0 parked samples occupied, clean exit 0 put-outs). Not covered: a real avatar touch-sitting past the keep-out (needs a real client).
- [ ] AC22 [spec] [1] Spectators see bump sparks for other cars' bumps, read from positions (commit a96c4aa, card 315; the client gets no Touched for a car it does not simulate). One burst when two watched cars first come within `SparkPairGap` while closing at `BumpMinClosing` or more, within `SparkRange` of the camera, at most `SparkMaxPerSecond` a second and one per pair per `BumpCooldown`; none for cars resting or scraping, none for a car moved by the server (a jump of `SparkTeleportJump` studs between checks) and none for a ghosted car gliding home (card 320). Evidence: L1 `bumperrules` (pair check, prune, teleport, ghost, throttle and cap cases); engine, `docs/reviews/bumper-fixes-verify.md` (card 315: 3 bumps made 3 bursts, 0 bursts in 2 s of idle). Needs two real clients (Test tab, human) for the look and the remote driver's car.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 bays seat a player | L2, L3 | `lune run tests/run --layer L2 bumpercars`; rehearsal row `bumper_prompts` (fires each prompt, checks Occupant) | `reports/<date>-bumper-cars/rehearsal.json` | L2 pass (check.sh 2026-11-19); engine `bumper_prompts` pass (P3 hand-off) |
| AC2 input to motion | L1, L4 | `lune run tests/run bumperrules` (driveTarget); device run on 4 devices | `docs/reviews/bumper-cars-devices.md` | L1 pass (check.sh 2026-11-19); device run todo |
| AC3 exit to the deck | L2, L4 | scenario `exit_to_deck`; device run (X, Space, touch jump, A, B, HUD Exit) | same | L2 pass (check.sh 2026-11-19); device run todo |
| AC4 real bumping | L1, L3 | `bumperrules` (bounce, clampSpeed); rehearsal row `bumper_bounce` (two server-owned test cars head-on via a DevCommand) | rehearsal json | L1, L2 pass; engine `bumper_bounce` 3 of 3, 6 of 6 hand bounces (`docs/reviews/bumper-fixes-verify.md`, 2026-11-18) |
| AC5 no avatar contact | L1, L3 | `bumperrink` (keep-out height, group matrix); rehearsal row `bumper_avatar` | rehearsal json | L1, L2 pass; engine `bumper_avatar` pass (P3 hand-off) |
| AC6 bounds and strikes | L1, L2 | `bumperrules` (inRink, strike); scenario `out_of_bounds` | `scripts/check.sh` output | L1, L2 pass (check.sh 2026-11-19) |
| AC7 abandoned car parks | L2, L3 | scenario `park_on_leave` (exit, death, leave, unseat); rehearsal `bumper_park` | rehearsal json | L2 pass; engine `bumper_park` pass and the 316 put-out checks (`bumper-fixes-verify.md`) |
| AC8 idle release | L1, L2 | `bumperrules` (idle); scenario `idle_release` | check output | L1, L2 pass; engine 61 s creep released at 60.5 s (`bumper-fixes-verify.md`) |
| AC9 bump feedback | L1, L4 | `bumperrules` (burst rate cap); device run (sound ID verified, no shake) | devices review | L1 pass (spark cap and the spectator replay); engine 3 bumps made 3 bursts; two real clients and the sound are todo |
| AC10 HUD matches the mockup | L4 | `node scripts/mockjudge/run.mjs docs/ui/bumper-cars.html` (not yet run: the ui-designer had no shell); judge v2 pairwise; `measure-ui.luau` on 750x381, 401x778, 1375x1032 and desktop; mockup-versus-build compare; ui-reviewer contact sheet | `scripts/mockjudge/out/bumper-cars/audit.md`, `docs/reviews/bumper-cars-ui.md` | todo |
| AC11 no reward path | L0, L1 | `lune run tests/run bumpernoreward` (source scan of requires and calls, Config keys, Net, `InGame`, QuestService.onMatch/onMog) | check output | L0, L1 pass (`bumpernoreward`, check.sh 2026-11-19) |
| AC12 no state change | L2 | scenario `no_reward` (tickets, aura, quests, gifts, passive ledger equal after 20 cycles) | check output | L2 pass (scenario `twenty rides leave a rider exactly as a player who stood still`) |
| AC13 code review | review | code-reviewer on the diff | `docs/reviews/bumper-cars-code.md` | todo |
| P0 tower retired (switch, dresser, plan filter; part of AC16/AC18 groundwork) | L1 | `lune run tests/run skyclimb` (457 checks: switch default, `withoutTower` filter, dresser with and without the tower); `westwing` | `docs/reviews/bumper-cars-p0-build.md`; Studio baselines are TODO notes in `tests/adapters/budgets.json` for W3 | [x] L1 done 2026-11-16; Studio re-baseline todo (W3) |
| AC14 placement approved | manual | chat approval recorded in this pack | `docs/cards/bumper-cars.md` | todo |
| AC15 zone row | L1 | `lune run tests/run zoneaesthetics`; `venuepalette` | check output | todo |
| AC16 props and lanes | L1, L3 | `bumperrink` (props vs lanes); reachability audit | rehearsal json | todo |
| AC17 clearance | L1, L3 | `doorway` spec; `door-clearance.luau` | rehearsal json | todo |
| AC18 budgets | L1, L3 | `bumperrink` (plan counts); `budgets.json` rows `bumperrink_parts`, `bumperrink_lights`, `streamed_skyfloor_r160`, `venue_parts` | rehearsal json | todo |
| AC19 original art and lens | L4, review | mesh-review captures (4 angles); `docs/design-review-lens.md` | `docs/reviews/bumper-cars-art.md` | todo |
| AC20 backup | L3 | `venue-backup.luau` fingerprint | `backups/` | todo |
| AC21 free bay never held | L2, engine | `lune run tests/run bumpercars` (scenarios on the free-bay sitter, the net, a driver never put out); engine run in `docs/reviews/bumper-fixes-verify.md` | `docs/reviews/bumper-fixes-verify.md` | L2 pass; engine pass 2026-11-18; real touch-sit todo |
| AC22 spectator sparks | L1, L5 | `lune run tests/run bumper` (`bumperrules`: pair check, prune, teleport, ghost, throttle, cap); two clients on the Test tab | `docs/reviews/bumper-fixes-verify.md`, `docs/reviews/cleanup-320-build.md` | L1 pass; one engine probe pass; two-client run todo (human) |
| All, on 4 devices | playtest | playtester: drive, bump, exit four ways, 4 devices | `docs/reviews/bumper-cars-playtest.md` | todo |

## Hand-off
- Done (P4, 2026-11-18): the client drive (driver-owned velocity and heading from `BumperRules.driveTarget`, client bounce, sparks, exit by Jump, X, B and the HUD button), the ride HUD with the first-ride hint and the two toasts, measured at 750x381, 401x778 and 1375x1032; the strike false-positive (Seat:Sit dragged the car to the deck; end-bay cars overlapped the rail) fixed. Details, captures and 9 findings: `docs/reviews/bumper-cars-p4-build.md`.
- Done (P3, 2026-11-18): the rink, deck, six posts and cars, canopy, pictogram, benches and bin are in the saved venue (97 parts, 2 lights); the Sky door is open and named BUMPER CARS; engine rows `bumper_prompts`, `bumper_bounce`, `bumper_avatar`, `bumper_park` pass in a playtest; backup and fingerprint filed. Details, captures and 12 findings: `docs/reviews/bumper-cars-p3-build.md`.
- Unverified (after P4): the engine's own throttle mapping on real keyboard, gamepad and touch (P4 drove with a Studio attribute), the Exit button and X/B key presses, two real players bumping, the thud (stand-in ID), the mockjudge run; 4 devices (P5), the full rehearsal (`sky_door_open`, `contract`, `reachability`, budgets), the four-angle look at the art (corner pad has no mesh), Daniel's look at the floor brightness and the lamp size.
- Files held: none after the P3 commits (claims released).
- Next session needs: this pack, `docs/ui/bumper-cars.md`, `docs/ui/bumper-cars.html`, `docs/reviews/bumper-cars-p3-build.md` (findings 1 to 4 are about the car's physics and the seat: read them before writing `BumperDrive`).
- Outstanding items: the build note's "Findings for the PO".

## Verdict
Needs decisions: the design is complete and consistent across spec, UI brief and economy check, but Daniel must pick the placement and answer 11 questions before anything is built.
1. Placement and R-0026. The recommended spot (the Sky Climb atrium) means retiring the Sky Climb tower now as a small first slice of R-0026 (status `new`), and the triangle budget there is tight (246,020 of 250,000).
2. The ride grants nothing and calls no reward code (economy-analyst: no economy effect). The only effect is that players may ride instead of playing games: tracked as a metric, not a reward.
3. The UI is small: a labelled Exit button, a 4 s first-ride hint and two neutral toasts, with no counter on purpose (a counter invites ramming). The mockup audit has not been run yet.

## Daniel to approve
- [ ] 1. Placement: Option A, Sky Climb atrium (recommended); B Lobby east end; C Jam Rooms footprint.
- [ ] 2. If A: retire the Sky Climb tower now behind a Config switch as phase P0 (recommended), or wait for all of R-0026.
- [ ] 3. New zone sub-aesthetic row `bumperRink` (Lime identity, zone id stays `SkyClimb`) (recommended).
- [ ] 4. Cars: 6 (recommended) or 8 (+8 parts, about +2,400 triangles).
- [ ] 5. Free-roll with a 60 s idle release (recommended), or 90 s rounds with a countdown.
- [ ] 6. No bump counter (recommended), or a cosmetic unsaved one.
- [ ] 7. Confirm the Slingshot area is the Sports Court's south half (x -40..10, z -50..44), so the two cards never collide.
- [ ] 8. Door name "BUMPER CARS" (recommended) or "BUMP RINK".
- [ ] 9. Does the ticket stub stay on screen while riding? (UI assumed yes; the Exit button sits top-left under it. If the doors row hides while seated, Exit moves top-right.)
- [ ] 10. Keyboard exit key is X (decided, see decisions).
- [ ] 11. The rink's rendered mockup (judge v2) and the 8 `docs/design.md` edits below.
- Later cards, not this one (log as Backlog at close-out): a 12-wide door from the Retro Corner's west wall; two NPC "demo drivers" when the rink is empty.

## Conflicts for Daniel
No agent disagreed. Open items, recommendation first:
1. Placement: recommended A. The spec's own reading of "left of the Basket Toss area" is the Sports Court south half (the Slingshot's spot) or the Show Lounge behind DoorB; no document gives coordinates, so the Slingshot area is unconfirmed (question 7). Every option avoids both readings.
2. Option A overlaps R-0026 (remove Show Lounge, Jam Rooms, Sky Climb; status `new`) and all west-wing routes pass through the Show Lounge, so the later annex card must keep that corridor. Option B is independent of R-0026 but clutters spawn and nearly fills the spawn triangle budget.
3. Stale-doc check: `Config.Venue.DressWestWing = false` yet `tests/adapters/budgets.json` counts Sky Climb parts, so the saved venue still has the room; confirm in the L3 run before P0.
4. Cosmetic: the UI brief's "Numbers that must hold" item 2 has a sloppy phrase ("y 68 on PL, PP... see layout"); Exit is at y 68 on phone landscape, tablet and desktop and y 166 on portrait. The builder follows this line, not the phrase.
5. Not run: the mockjudge audit (no shell for the ui-designer); the PO runs it before Daniel sees the mockup. The UI benchmark patterns are rated L (hypotheses).
6. Metrics to watch, not blockers: share of rides ended by idle release (over 30% lowers IdleSeconds) or strikes (over 2% means a physics fix first), time with all cars taken (over 20%: 8 cars), riders' matches per day against non-riders.

## Card spec (game-designer, quoted)
**Summary.** Six original, chunky neon bumper cars drive in a padded rink. A player walks up to a lit bay, presses Drive and is put into that bay's car. They drive with their device's normal controls, bump friends and hop out at any time onto the boarding deck. No tickets, no aura, no quests, no score. It gives friends a low-stakes thing to do together between games.

**Player goal and MDA.** Mechanic: drive with move controls; contact between cars gives a springy bounce, a spark and a thud. Dynamic: friends chase, dodge and bump; strangers join and leave freely; no score, so nobody wins by ramming. Aesthetic: fellowship first, then sensation. Needs: relatedness strong (shared space, nonverbal, visible from the deck benches), competence OK (readable steering and bounce, no progression on purpose), autonomy strong (optional, leave any time, no session cap).

**Trend fit.** Follows "Design for no chat" (bumping is a nonverbal social action). Follows "reservable private spaces are a hangout risk" (the rink is open, unreserved and visible). Neutral on "reasons to return on separate days" (no streak or reward). Watched in Metrics: "Arcade with mogs, socialising as a by-product": the ride must not pull players away from the games.

**Decisions (recommendation first)**

Exit key is X (Daniel, 2026-11-13: never Space, it is the jump key; Esc opens the Roblox menu).

A. Cars and driving. A VehicleSeat used only for input and seating, on a single-body car with no wheels, driven by constraints on the driver's client.
- Body: one generated MeshPart for the look; one collider, an upright Cylinder Part (puck) 5.6 across and 1.6 high, CustomPhysicalProperties Friction 0, Elasticity 0.6 (weight 100 each); the VehicleSeat with HeadsUpDisplay off and MaxSpeed and Torque 0; one Lime or tint Neon underglow strip.
- Motion: a LinearVelocity in Plane mode (horizontal only) with a capped MaxForce, so collisions can still push a car; an AlignOrientation keeps it upright and sets yaw from steering (it can spin on the spot, and cannot tip).
- Input comes from the engine's ControlModule through `VehicleSeat.ThrottleFloat` and `SteerFloat`: keyboard WASD and arrows; gamepad RT/LT throttle and left stick; touch the movement thumbstick for both. Exit is the HUD button, the X key or gamepad B; Jump (Space, touch jump, gamepad A) also unseats, as the engine does.
- Two engine quirks to guard: throttle can stick after the Roblox menu opens, so treat input as 0 while `GuiService.MenuOpened` is active; never bind L2/R2 elsewhere while seated.
- Rejected: a full constraint car with wheels and HingeConstraints (can tip, fiddly on phones, more parts); a custom input car without VehicleSeat (rebuilds touch and gamepad mapping plus an on-screen pad); a kinematic server-driven car (laggy steering, mushy bumps).

B. Physics ownership and server checks. On sit the server calls `SetNetworkOwner(driver)`; a parked car is anchored and server-owned. The client module `BumperDrive` runs only for the local driver, sets the constraint targets and clamps its own car's speed to MaxBumpSpeed each physics step. The server runs one 5 Hz loop over occupied cars (pure rules in `BumperRules`, at most 6 cars x 5 = 30 cheap reads a second), checking: inside the rink inset by 1.5; Y within floor +3; horizontal speed at most MaxSpeed x 1.6; upright (UpVector.Y at least 0.8). A violation is a strike: the server takes ownership, puts the car at the nearest inside point with zero velocity, and returns ownership after 0.5 s. Three strikes in 20 s set the driver down on the deck and park the car. Cars never touch avatars: a collision group `BumperCars` collides with itself and Default (floor, rail), not with `Players` or `Regulars`. While seated the client disables the FallingDown and Ragdoll states.

C. Bumping and feel. The puck's elasticity gives the engine bounce. On top, each owner's client applies `BumperRules.bounce` on contact with a car or the rail: reflect the velocity on the contact normal, add a 9 studs/s kick along the normal, a plus or minus 20 degree yaw wobble over 0.25 s, cap at MaxBumpSpeed 26, 0.3 s cooldown per pair. No camera shake. Sparks: one pooled ParticleEmitter per client (Rate 0) fired with `:Emit(8)` at the contact point, at most 4 bursts a second, lifetime 0.25 s, small Lime and Orange; spectators within 80 studs see sparks too. Emitters in the venue: about 4 today, so this makes 5 of 8. Sound: `Sfx.play("BumperBump", volume by closing speed)`, driver only; a soft rubbery thud from Pro Sound Effects or Daily Sounds; the builder picks and verifies the ID in Studio (none chosen here).

D. Count, joining, leaving, abandoned cars, avatars.
- 6 cars (a quarter of `Config.MaxPlayers` 24; about 11% of a 44 x 36 floor). 8 is the ceiling (question 4).
- Joining: each car has a home bay on the boarding deck with a post and a Drive prompt (distance 8, no line-of-sight check); the prompt is on only while the car is parked and free; triggering calls `VehicleSeat:Sit(humanoid)` on the server. Players never walk on the rink floor.
- Leaving: Jump, the HUD Exit button, gamepad B, death, reset, leaving the server, or another service unseating the player (aura battle sets `Sit = false`). On Occupant to nil the server moves the character to that bay's exit spot on the deck at once, waits ParkDelay 1.5 s, takes ownership, glides the car home ghosted (CanCollide off, 40% transparent, at most 2 s), and re-enables the prompt.
- Backstops: a missing car is rebuilt from a ServerStorage template at its bay; nothing persists across server shutdown. Idle release: a car that moves under 1 stud in 60 s sets its driver down on the deck with a neutral hint.
- Avatars: 2.5-high padded rail with a railing top at 4.5, and above it an invisible keep-out panel to 9 studs that collides only with `Players` (jump height 7.2). No walk-in gate. An avatar standing on the floor is moved to the deck within 1 s. A car cannot eject another driver (bumps do not break seat welds).

E. Rink. Inner floor 44 x 36 studs: DiamondPlate inset in the Steel token, Friction 0. Ink padded rail (Fabric) with a Lime Neon strip and generated rounded corner meshes. A boarding deck 48 x 10 on the entrance side with 6 bays at pitch 8. A truss canopy at y 18 to 20 carrying 2 lights (no shadows) and a car pictogram of neon tube parts. Free-roll recommended (no rounds, no timer), with the idle release.

F. Placement (table below). R-0027 names the Slingshot's spot only as "the open area left of the Basket Toss area"; the designer reads it as the Sports Court's south half, x -40..10, z -50..44 (invisible reserved markers for BottleSplash and RampRoll), the other reading being the Show Lounge behind DoorB. Every option avoids both. Recommendation: Option A, the Sky Climb atrium. R-0026 affects A and C (they occupy rooms R-0026 removes; all west-wing routes pass through the Show Lounge: Food Court door (-96,6) and DoorB (-40,-58)).

G. Build shape. Not a GameStation (no match, seats count, results or payout); it stays out of StationService and the contract counts. Pure Lune-testable code in `src/shared/BumperRules.luau` (`inRink`, `clampToRink`, `driveTarget(throttle, steer)`, `bounce`, `clampSpeed`, `strike`/`strikesIn(window)`, `idle`, `bayState` (`free`, `taken`, `returning`), `exitSpotFor(bay)`); data in `src/shared/BumperRinkPlan.luau` (rink geometry from VenueLayout, bays, exit spots, props table with function and room, budgets); runtime `src/server/BumperCarService.luau` wires tagged cars and bays at run time (as `SeatDress.start()` does, because the venue lives in the place file); world build `src/server/BumperRinkDress.luau` plus `Venue.addBumperRink` called from `Venue.ensure()`. No Net remote (driving is VehicleSeat input plus client ownership; exit is a local `Humanoid.Sit = false` the server sees as an Occupant change; the HUD is local), so Risk is not high. Contract: new tags `BumperCar` (6) and `BumperBay` (6); GameStation stays 59.

H. UI. Exit control plus a first-ride control pictogram gone after 4 s. No bump counter (a number invites ramming and reads as a score). See the UI brief section.

I. Ethics (audience 13 to 15 and younger): no loss-framed pressure (no streak, timer, countdown); no grinding (nothing to earn); purchases separate; no pay-to-win (identical cars); no random elements; social pressure positive (no counter, ranking, or "X bumped you" text); free for a 9-year-old with no Robux; motion pass (no camera shake, capped speeds); photosensitivity pass (small sparks; bay lamps at most 1 Hz; nothing above 3 Hz); harassment pass with limits (soft capped bumps, no knock-out, a car cannot eject a driver, no score, leave any time, NPC regulars not hit); exploit pass (server bounds, speed and upright checks, strikes, no avatar collision, nothing to farm).

**Placement options**

| | A. Sky Climb atrium (recommended) | B. Lobby east end | C. Jam Rooms footprint |
| --- | --- | --- | --- |
| Zone, floor Y, ceiling | `SkyClimb`, 0, 72 | `Lobby`, 0, 32 | `JamRooms`, 0, 16 |
| Rink, outer rail | x -94..-46, z -172..-132 (48 x 40); inner x -92..-48, z -170..-134 (44 x 36) | x 146..190, z 150..178 (44 x 28; inner 40 x 24, 5 cars) | x -234..-194, z -166..-110 (40 x 56; inner 36 x 52) |
| Boarding deck and bays | z -132..-122, x -94..-46; 6 bays at x -90 to -50, facing -z | x 138..146, bays face +x (towards spawn) | x -194..-186, bays face -x |
| Entrance | existing Sky door (-95,-90), 16 wide | open promenade | Jam door (-170,-90), 12 wide, then the hall |
| Lanes kept clear | SkyDoor lane x -105..-85, z -110..-90 (12 from the deck); BackHallDoor lane x -118..-98, z -156..-144 (4 from the rail, 20 wide); walk target `backHall@-132,-150` stays reachable | promenade z 131..150 (19 deep); RunnerLane x 86..114; Photo gate reach 15 | JamHall x -186..-151 (35 wide) |
| Clearances | truss at y 18 to 20; sign bottoms 8.5 or more; 6 studs from the east wall x -40 (keep-out); 28-stud open strip to the north | Palm9 (128,162) 10 from the deck; Planter13 (182,182) 1 stud from the rail (move it); 46 from spawn | ceiling 16, truss at 12 |
| Nearest stations | Basket Toss_3 (-31,-77.2) and the Drop Corner bank (-36,-120.3), both behind walls; by foot via DoorB | none (lobby) | none |
| Walk from spawn | about 26 s (sprint about 16) via DoorB or the Food Court | about 3 s | about 28 s (sprint about 17) |
| Budget fit | frees the tower's about 85 parts and 2 lights; `streamed_skyfloor_r160` 246,020/250,000 needs the tower's meshes removed or cars of 1,200 triangles or fewer | `lobby_lights` 8/8 (no light free); `streamed_spawn_r160` 242,832/250,000 (about 7k free) | `streamed_jamroom_r160` 75,846/250,000 (large headroom); 2 lights |
| Aesthetic | new row `bumperRink` (question 3) | daylight `lobby`: "neon only on storefront frames" (Daniel, 2026-11-02), needs an exception or un-neon cars | new row, or `showJam` (wrong props) |
| R-0026 | needs the tower retired now (question 2) | independent | needs the Jam Rooms removed now |
| Verdict | recommend | fallback if Daniel wants it near spawn | fallback if A's triangles will not fit |

**Part, light and emitter budget (Option A)**

| Item | Parts | Lights | Notes |
| --- | --- | --- | --- |
| Floor inset (DiamondPlate) | 1 | 0 | |
| Rail: 4 straights, 4 mesh corners | 8 | 0 | corners 600 triangles or fewer each |
| Railing top and Lime neon strip | 8 | 0 | |
| Keep-out panels (invisible, `Players` only) | 4 | 0 | count toward the 40 transparent parts in one view |
| Deck slab | 1 | 0 | |
| Bay posts (mesh) and lamp caps | 12 | 0 | 400 triangles or fewer each; each post carries one Drive prompt |
| Cars: body, puck, VehicleSeat, underglow | 24 | 0 | body 1,200 triangles or fewer |
| Truss canopy and 2 light housings | 6 | 2 | SurfaceLights, no shadows; replaces the Sky Climb's 2 |
| Car pictogram (neon tube parts) | 14 | 0 | no text, so no SurfaceGui |
| 2 benches (existing Bench template) and 6 Seats | 8 | 0 | real Seats with Sit prompts (`CouchSeat` tag) |
| Bin | 1 | 0 | |
| Total | about 87 (cap 120) | 2 | |

Venue parts 4,814 - about 85 (tower) + 87 = about 4,816 of 5,000. SurfaceGuis: 0 new (the budget is full at 114/114), so retext the existing SkyBlade (WestWingPlan) and the Sky doorway plates (`DoorwayPlan.Names.SkyClimb`). Beams 0. Emitters 1 (client-made).

**Config** (new block `Config.BumperCars`; no payout, ticket or aura key): `Enabled = true` (removal switch), `Cars = 6`, `MaxSpeed = 20`, `ReverseSpeed = 10`, `Accel = 30`, `TurnRate = 150`, `BumpKick = 9`, `BumpSpin = 20`, `BumpCooldown = 0.3`, `MaxBumpSpeed = 26`, `Elasticity = 0.6`, `SparkBurst = 8`, `SparkMaxPerSecond = 4`, `SparkRange = 80`, `TickHz = 5`, `SpeedSlack = 1.6`, `UprightMin = 0.8`, `Strikes = 3`, `StrikeWindow = 20`, `IdleSeconds = 60`, `ParkDelay = 1.5`, `ReturnSeconds = 2`, `PromptDistance = 8`, `RinkInset = 1.5`, `KeepOutHeight = 9`, `HintSeconds = 4`, `PartCap = 120`, `LightCap = 2`. LinearVelocity MaxForce is tuned in P4 and goes in the same block.

**Art requests.** Bumper car body: an original chunky rounded toy car, open single seat, wraparound rubber bumper ring, one albedo, no text or logos, facing -Z, 1,200 triangles or fewer, tinted per car (Lime, Orange, Magenta, Sun, Purple, Pink; never Cyan), from `generate_mesh`, inspected front, back, side and 3/4. Bay post: short, rounded, lamp cap, 400 triangles or fewer. Rink corner rail: quarter-round padded, 600 triangles or fewer. Car pictogram: neon tube parts, Lime. Benches: reuse `ArcadeDressPlan.Bench`. Sfx `BumperBump`: soft rubbery thud, ID verified by the builder.

**Phases, one sitting each, in order.** P0 (Option A only): retire the tower behind a switch and re-baseline the budget rows. P1: rules, plan, Config and specs (L1). P2: server service, DevCommand audit and L2 scenario. P3: world (rink, meshes, `Venue.addBumperRink`, contract, budgets, rehearsal rows, backup; about 5 min of Studio). P4: client drive, feel and HUD (after this pack's UI brief; L4). P5: playtester on 4 devices. Builders: Sonnet. Studio work queues behind the aura wave.

**Metrics** (Analytics.custom, never a reward): share of sessions with at least one ride and the median ride length; share of rides ended by idle release or strikes; time with all cars taken; bumps per minute per rider (near 0 means bumping is not fun: raise BumpKick).

**How to test.** Offline: `lune run tests/run bumperrules`, `bumperrink`, `bumpernoreward`, `zoneaesthetics` (one filter per run) and `lune run tests/run --layer L2 bumpercars`. Studio P3: lock, rehearsal rows `bumper_prompts`, `bumper_bounce`, `bumper_avatar`, `bumper_park`, budgets and reachability audits, backup. Studio P4: device simulator at 750x381, then portrait, tablet, desktop; drive, bump a DevCommand test pilot, exit four ways; `measure-ui.luau`. P5: playtester on 4 devices, two players in Team Test if available.

**Design-review lens (pre-build, designer).** Q1 grounded (real rinks: steel floor, padded rail, canopy; the map's Lime); Q2 hero is the cars; Q5 motion only on bumps, no shake; Q8 palette tokens only, Cyan never a surface; Q12 labels say what they do; Q13 every prop has a function (table in `BumperRinkPlan`); Q14 populated: risk, an empty rink when nobody rides (mitigations: lit parked cars, real bench seats, the later demo-driver card). `frontend-design` was not available in the designer's session.

## UI brief
Full brief `docs/ui/bumper-cars.md`, mockup `docs/ui/bumper-cars.html` (19 `data-frame` frames at 1:1: phone landscape touch driving, hint, exiting, idle and strikes toasts, keyboard and gamepad variants; phone portrait; tablet; desktop). Written by ui-designer; I did not run the judge.
- Exit: a labelled 112x44 quiet-violet candy button, sibling to the battle Leave (112 wide with an "X" keycap on keyboard, 140x55 on tablet, B disc on gamepad). Top-left under the ticket stub (the doors row takes the top-right), 47 px clear of the touch thumbstick; on portrait it moves to y 166, below the second doors row.
- First-ride hint: a wordless 96-high card for 4 s showing the input type (stick; WASD and arrows; stick and RT/LT) and a Lime car, in the slot under the doors row. Set-down toasts share that slot and are neutral: "Parked up. Hop back in!" (idle) and "Car back in its bay." (strikes).
- Sound: reuses only `BrickPop` on the Exit press; the toast and hint are silent. New for the build: DrawnIcons `exit`, `car`, `stick`; a pure `BumperHudLayout` module; `UI.keyCap`.
- Quality score: Clarity 5, Feedback 4, Reward 4 (none by design), Visual 4, Motivation 5, Mobile 5, Polish 5, Immersion 4, Text load 5, Fun 4; nothing under 4. M1 to M8 checked by arithmetic only; `node scripts/mockjudge/run.mjs docs/ui/bumper-cars.html` still has to be run.
- Not read by the designer: `docs/trends/ui-designer.md`, `docs/ui/references/README.md`; benchmark patterns rated L.

## Economy check
Verdict (economy-analyst, no simulation run): no economy effect, nothing in the design needs to change.
- No ticket, aura, quest or gift code looks at seats, zones or proximity (`PerkService.luau:44,79` reads `SeatPart` only to publish a "seated" perk context; `AuraRooms.luau:344-405` seats a stand-in in a battle room). Quest goals are fed only by `QuestService.onMatch` and `onMog` (`StationService.luau:413`, `MogService.luau:926`); there is no sit or visit-zone goal.
- Passive aura is location-independent (`AuraService.luau:135-195`, tick every 30 s, daily cap in `AuraLedger`), so riding earns what standing still earns; this already holds for AFK players.
- No `economy.spec` ASSUMPTIONS entry is needed; no Robux, boost or wheel path is added.
- Riders lose the walk and friendFinder perks while seated ("Off while seated"); correct and no gain.
- Holes for the builder: keep "seated" out of the contexts of `arcadeBonus` and `questSwap` if they are ever enabled; never set `InGame`; never call `QuestService.onMatch` or `onMog` (a new quest goal "play a ride" would need an economy review); write `bumpernoreward` with the banned list above plus `GiftService`, `PerkService.active` and payout-looking Analytics events; the `no_reward` scenario also compares `auraPassive` and `auraPassiveToday`. Metric only: bumper-car minutes per player per day and matches per day for riders against non-riders.

## Proposed docs/design.md changes
Not made; they wait for approval (question 11).
- Hub world zone table: replace the Sky Climb row with "Bumper Cars (north-west, the old Sky Climb atrium): a free ride, 6 cars, no tickets or rewards (R-0044)" (if Option A; adjust if B or C).
- "Decision 2026-11-04" paragraph: add "The Sky Climb's place goes to the bumper rink (R-0044, approved <date>); the Show Lounge stays the route to it until the annex card."
- Economy, "No tickets from exploring or roleplay": add "or rides: the bumper cars grant nothing".
- Tech and anti-exploit: add "Rides: the driver owns his car's physics; the server checks bounds, speed and tilt at 5 Hz and parks a car that breaks them; ride vehicles never collide with avatars."

## Trello description (paste-ready, under 15 lines)
R-0044 Bumper cars: a free ride, no tickets, aura or rewards (Daniel's choice). 6 original neon cars in a padded rink; VehicleSeat input, driver-owned physics, server checks at 5 Hz, cars never collide with avatars. Lane UI, Risk normal (no Net remote).
Criteria: (1) drivable on keyboard, touch, gamepad, easy exit four ways, 4-device playtest; (2) no reward path (`bumpernoreward` spec, `no_reward` scenario, code review); (3) placement approved by Daniel in chat, zone row, design-review lens, original art.
Needs Daniel: placement (recommended A, Sky Climb atrium, with a P0 slice of R-0026), questions 1 to 11.
Pack: docs/cards/bumper-cars.md. UI: docs/ui/bumper-cars.md and .html (judge not yet run).
