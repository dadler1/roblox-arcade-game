# Arcade floor pass: before / after plan (2026-11-03)

> Updated the same day after Daniel's second playtest: the pockets were pruned to 10 with real seats, and the aisle floor was rebuilt as mitred pieces. The room tables below are the first version; the current list, with a verdict for every prop, is `arcade-floor-props.md`.

Daniel's playtest of the cutover: (1) "huge empty clumps of floor", (2) station pads that look like two overlapping rectangles and random rectangles on the floor. Owner `arcade-floor`. Code: `src/shared/ArcadeFloorPlan.luau` (new, pure), `ArcadeDressPlan`, `src/server/ArcadeDress` (`dressFloor`), `VenueV2.buildSlots`, `LobbyPlan`; the saved venue: `scripts/studio/arcade-floor.luau`.

## What the floor rectangles were

| Where | What it was | What it is now |
| --- | --- | --- |
| 22 reserved slots (RampRoll x6 lanes of 6 x 36, MoleMallet, TargetGallery, TowerStack, BottleSplash, ShuffleSlide, racers 3-4) | an opaque dark plate (`Reserved_*`, 0.2 thick) with a 50% neon inset (`Lit_Reserved_*`) laid on it: two stacked rectangles per slot, six long lanes across the Sports Court | an invisible marker with the same name, size, position and attributes (the contract and the future station read them); no plate, no inset. `Arcade/PadInsets` stays as an empty folder |
| 6 claw slots (Prize Hall) | a plain warm platform with a bench (PrizeHallDress) | unchanged (deliberate: the claw machines are not built) |
| Gold chevrons (12 pairs of bars) | the two bars of each chevron were coplanar at their tip | one bar 0.04 higher |
| Loop LED dashes | 147 dashes (3 long every 6) | 110 dashes (4 long every 8): the same chase, 37 fewer rectangles, 37 parts given back to the Arcade's budget |
| Lobby floor trim | threshold LEDs 0.025 above the strips, runner edges 0.02 above the runner, compass bars at one height: 14 z-fighting pairs | 0.03 or more apart (`LobbyPlan`; the saved venue's parts are moved by name) |
| Aisle strips (22 slabs, Violet) | overlap each other at every junction (36 pairs, same colour and material) | unchanged: a same-colour overlap cannot be seen, and `venuepalette.spec` requires the strip to show against the floor (contrast 2). Listed by the audit as "seamless", not counted. A follow-up could build the network as one mitred polygon |
| Show Lounge dance floor | 16 lit tiles on one slab | unchanged: a deliberate tile grid (audit allow-list) |

Overlap audit (`scripts/studio/floor-overlap-audit.luau`, whole venue, flat floor parts):

| | Coplanar (z-fight) | Stacked plates (two visible rectangles) | Seamless same-colour overlaps | Deliberate |
| --- | --- | --- | --- | --- |
| Before, first (stricter) rule | 52 | 263 | n/a | n/a |
| Before, final rule (derived from that listing) | 14 | 22 | 36 | 16 |
| **After** | **0** | **0** | 36 | 18 |

The final rule counts only parts that differ in colour or material, both at least 1.5 studs wide and 6 square studs (a thin neon line or a small decal on a plate is not a plate). Orphan flat rectangles of 40 square studs or more: 0 before and after.

## The empty floor

`scripts/studio/arcade-empty-audit.luau` grid-samples each Arcade room in 4-stud cells and calls a cell empty when it is 12 studs or more from every prop (stations, props, columns, landmarks, benches; not the shell, floors, aisle strips or floor art). The tunnel, the arena, the Prize Hall (dressed by its own pass) and the Backstage (the contestants' tunnel, no public floor) are left out.

| Room | Area | Empty before | Empty after | What went in |
| --- | --- | --- | --- | --- |
| Sports Court | 9,120 | 2,304 (25%) | 224 (2%) | two Chat Pits (couch pairs round a rug), two Bean Rings (cloud puff and poufs), the Score Stand (standing scoreboard and two benches), the Ball Wall (ball racks and speakers), the Snack Stop (vending machine and fountain) |
| Raceway | 4,384 | 1,248 (28%) | 224 (5%) | the Pit Corner (tyre stacks, a bench) by the facade; a Bean Ring at the Photo end |
| Video Alley | 5,776 | 912 (15%) | 208 (3%) | a Chat Pit and a Snack Stop on the spine's west side |
| Party Room | 3,104 | 1,024 (32%) | 688 (22%) | the Party Hub: a rug, a cloud puff, three poufs and three balloon clusters where the Brick Buddies ring faces |
| Retro Corner / Arcade (loop corner) | 4,224 + 15,216 | 576 + 2,480 | 352 + 1,152 | a Bean Ring at the NW loop corner |
| Entrance Plaza / Photo and Rest | 6,880 + 3,520 | 960 + 128 | 944 + 16 | nothing: what is left in the plaza is the walkway the axis, the mascot and the joystick keep clear |
| **Counted total** | **52,224** | **9,632 (18%)** | **3,808 (7%)** | |
| Biggest clump | | 2,304 (Sports Court centre) | 704 (the Party Room's west, by the reserved ShuffleSlide slots) | |

Left empty on purpose: the Party Room's west (the reserved ShuffleSlide slots and the PartyWalk's end), the walkway cells of the loop and the aisles, the colonnade gap in the Raceway, and the reserved slots' footprints themselves (the pockets keep clear of every reserved footprint so no future station lands on a couch; where a slot ships, nothing needs removing). The fitter also keeps every piece out of the walls and out of rooms cut out of the Arcade polygon (code review, major 1).

## The pockets

13 pockets, 78 parts, about 66,000 placed triangles, no lights, no SurfaceGuis. A pocket is a recipe round one round rug (the single floor treatment: a 0.1 plate, no plate under it, dark tints of the room's palette); every piece is an ArcadeKit mesh the venue already uses, scaled up to 1.4x; the big pieces collide with a box (`CanQuery` off, so the regulars' leg checks and the camera ignore them). Placement is by a fitter: each pocket is put at its wanted spot and nudged (up to 9 studs) until every piece is inside its room, off the aisles, the stations with their front clearance, the reserved footprints, the columns, the landmarks, the benches and bins and the earlier pockets; the spec fails if one cannot fit (no prop can end up in a cabinet).

Not done and why: **more playable cabinets.** They would be real stations (layout banks, `VenueV2.buildStation`, the whole registration in CLAUDE.md, 59 stations / 87 seats become more) and need about 12 parts and 7,000 to 12,000 triangles each, and the Arcade has 14 parts spare after this pass. Decorative cabinets would invite kids to try them. A follow-up card: new sections of Basket Toss, Bagel Tennis and Mountain Racers copies (the layout already has the section generator), after the mesh-replacement cuts free triangles.

## Budgets after the pass (Studio, saved venue, 2026-11-03)

| Row | Cap | Before | After |
| --- | --- | --- | --- |
| `arcade_parts` (no arena, no pad insets) | 1,900 | 1,845 | 1,886 (14 spare) |
| `padinsets_parts` | 30 | 22 | 0 |
| Lights in the Arcade | 18 | 17 (14 + the arena's, as measured) | 17 |
| `venue_parts` | 5,000 | 4,519 | 4,538 by the floor pass alone (the saved venue reads 4,685 now: another session's doorway signs) |
| `venue_triangles` (stamped) | ratchet 1,035,000 to 1,100,000 (raised on purpose, see the budgets note) | 1,018,686 | 1,084,148 |
| Spawn r160 / plaza r96 streamed | 250,000 | 236,852 / 238,840 | 244,366 / 244,386 (two pockets are in range) |
| Update loops, SurfaceGuis, beams, emitters | | | unchanged (the pass adds none) |
| Stations / seats | 59 / 87 | 59 / 87 | 59 / 87 (no cabinet moved, none touched by a floor part) |

The placed-triangle ratchet is raised on purpose: 13 pockets of kit meshes add about 65,000 triangles to a venue that was already over its 700,000 target (accepted at VR7). The streamed rows stay under their 250,000 cap. Cutting triangles elsewhere (docs/mesh-replacement-plan.md) is what pays this back.

## Applying and checking

`scripts/studio/arcade-floor.luau` (Edit mode, MODE "apply" or "check") applies the pass to the saved venue and reports built against planned parts (200 of 200 on 2026-11-03: the kit's real part counts match the plan). Backups: `backups/venue-2026-11-03-180900.json` (before) and `venue-2026-11-03-181351.json` (after; the exporter skips kit MeshParts, so the pockets come back by running the script). Verify with `arcade-empty-audit.luau` and `floor-overlap-audit.luau`.
