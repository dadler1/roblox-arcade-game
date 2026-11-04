# Card pack: Show Lounge couches (big enough, real seats, and people on them)
Slug: show-lounge-couches · Trends brief: current · Date: 2026-11-03
Lane: Standard (venue/world; no UI, no economy, no save data) · Risk: medium (seat prompts, rigs)
Owner: npc-life · Agents run: none of the design agents (scope fixed by Daniel's request); `code-reviewer` after the build.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (a: all 14 in the Show Lounge AND every other couch, cushion or pouf in the venue, in chat 2026-11-03; b to d: recommendations stand unless he says otherwise) | [x] |
| Built | [ ] |
| Code review | [ ] |
| Studio rehearsal (new `lounge_*` rows), venue backup | [ ] |
| Commit | [ ] |

## The problem
The Show Lounge's couches are the `LoungeCouch` mesh (5.21 x 2.40 x 2.43 native) stamped at height 3.0 (about 6.5 wide, 3.0 deep): two normal avatars side by side with no room, a tall avatar's knees go through the front, and they are one decorative MeshPart: nobody can sit on them. Daniel noticed the stage area with a bunch of couches in the same room as the Show Lounge.

Couches in `WestWingPlan` (all `LoungeCouch`, Show Lounge zone unless noted): `TerraceCouch1..4` (the +4 terrace, east wall, x -44.2, facing the stage), `VIPCouchE1..4` and `VIPCouchW1..4` (north wall, z -87.3; the west four stand beside the stage), `BayCouchA/B` (south-west bay). Not in the Show Lounge, so not in this card: `JamCouch1..3` (Jam Rooms) and `HallCouch1..3` (the hall).

## Scope widened by Daniel (2026-11-03)
He answered decision (a) with: "all 14 in the show lounge and anywhere else that there are couches/cushions". Inventory (stamps of `LoungeCouch`, `LoungePouf`, `Beanbag`, `CloudPuff`): Show Lounge terrace 4 + north wall 8 + bay 2 couches and 6 poufs; Jam Rooms `JamCouch1..3` and `JamPouf`; the Jam hall `HallCouch1..3`, `HallPouf`; the Arcade's floor pockets in `ArcadeFloorPlan` (`chatPit`: 2 couches + 2 poufs, `beanRing`: 4 poufs, `partyHub`: 3 poufs) which belong to the `arcade-floor` session (asked in chat to coordinate: I add a shared pure `SeatPlan` module and they adopt it or release the lines). Not couches, so left alone unless Daniel says otherwise: the 31 benches, the diner and party booths, bar stools and the cabinets' own seats.

## Design
- **Size from the tallest avatar.** A pure `CouchPlan.dimensions(cfg)` computes the couch from `Config.Couch` (`TallestAvatarHeight` 6.2 studs, `WidestAvatarWidth` 2.4, `HipHeight` 2.4): seat cushion top at 1.9 above the floor (so the seated hips of the tallest avatar clear), cushion depth 3.0 (thighs on the cushion), 2.9 studs per person (three people per couch), backrest top at 4.2, total width 8.9 for a three-seater (up from about 6.5), arms 0.5. The couch mesh is uniformly scaled to `height` (as now), so the plan sets the stamp height from the cushion/back ratio of the template (measured once in Studio and stored in `WestWingPlan.Kit`). The footprint, `LoungePouf` table spacing and walk lanes are re-checked against the room (`westwing.spec` keeps its lane checks).
- **Real seats.** Each seat position gets an invisible `Seat` part (`Disabled = true`, so walking past never sits you) and a `ProximityPrompt` "Sit" (the project's seat-prompt style from `StationService`) that calls `Seat:Sit(humanoid)` on the server; the player stands up with jump as usual; the seat is `CanCollide = false`, `Transparency = 1`, not queried. Couch bodies keep one Box collider as now.
- **People on them.** The lounge gets a small cast of extras (aisle-walker rigs, `NpcLooks` outfits, no prompt/tag/challenge): **4 sitters** (stock R15 sit animation `rbxassetid://2506281703`, same as the bench sitters; seated on the seats nearest the stage, never on a seat a player is in or next to) and **4 lingerers** who stand or slowly orbit the stage area (a small waypoint loop around the stage steps and the front of the terrace, with a pause and an idle animation at each stop; `Humanoid:MoveTo`, so they animate through the stock walk/idle ids). Total 8 rigs, at most 4 walking at once; parts about 160 (own budget `LoungeCrowdBudget`).
- **Yielding.** A sitter whose seat a player approaches within 6 studs, or a lingerer that a player walks into, steps away (the existing `RegularRules.shouldYield` rule, reused). Seat prompts hide while the seat is taken.
- **Arcade couches.** `arcade-floor` (local_d8c7de4b) owns couches inside the Arcade zone: this card does not touch any. The Party Room's Buddy Lounge couches are Arcade; not touched.

## Acceptance criteria
1. Each Show Lounge couch has seats at least 2.9 studs apart, a cushion top between 1.7 and 2.1 studs above its floor and a depth of at least 2.8 (spec checks the numbers computed from the config for the tallest avatar).
2. Every seat is a real `Seat` with a prompt; sitting puts the avatar's torso within 1 stud of the cushion centre and its legs do not pass through the couch (L3 check with a scripted humanoid at height scale 1.05).
3. Couches do not overlap tables, poufs, the terrace steps, walls or each other, and the lanes from door A to the Sky door, the Jam door, Door B and the stage ramp stay clear (the `westwing.spec` lane checks pass at the new sizes).
4. Sitters occupy only free seats; a seat with a player in it is never taken; a sitter yields (spec on the pure rule; scenario).
5. Lingerers never stand in a keep-out shape (stage ramp, doors, lane corridors); at most 4 walk at the same time.
6. Rig parts at most `LoungeCrowdBudget` (about 160); nothing animates beyond 80 studs or at quality 3 or lower.
7. Venue backup exported after the place change; `scripts/studio/westwing-check.luau` numbers updated in `docs/arcade-redesign.md`.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 dimensions | L1 | `lune run tests/run couch` | check output | todo |
| AC2 seats | L3 | rehearsal `lounge_seats` (scripted sit) | rehearsal.json | todo |
| AC3 layout | L1 | `lune run tests/run westwing` | check output | todo |
| AC4 sitters | L1 + L2 | `couch.spec`, scenario | check output | todo |
| AC5 lingerers | L1 + L3 | `couch.spec`; rehearsal `lounge_crowd` | rehearsal.json | todo |
| AC6 budget, LOD | L3 | `budgets.json` `lounge_crowd_parts` | rehearsal.json | todo |
| AC7 backup | L3 | `scripts/studio/README.md` steps | `backups/` | todo |

## Decisions for Daniel
a. **Which couches.** All fourteen in the Show Lounge (terrace 4, north wall 8 of which 4 stand beside the stage, bay 2) [recommended]; or only the ones next to the stage (the four west VIP couches and the bay).
b. **Seat size.** Three-seater 8.9 wide, cushion 1.9 high, backrest 4.2 for the tallest avatar [recommended].
c. **People.** 4 sitters and 4 lingerers [recommended].
d. **Sit interaction.** A "Sit" prompt on each seat (so walking past does not sit you) [recommended]; or auto-sit on touch like a Roblox default seat.

## Dependencies and conflicts
- `WestWingPlan.luau`/`WestWingDress.luau`/`westwing.spec.luau` are mine for this card (claim before build). The couch stamps' `height` param changes, the `LoungeCouch` template itself is shared with Arcade, Jam Rooms and the Hall and is not edited.
- Shares the rig builder and `RegularRules` with `RegularService` and the dance card (`dance-floor-life`): build this one second, after the dance card extracts the builder.
