# Arcade floor: prop review and the ring path's corners (2026-11-03, after Daniel's second playtest)

Daniel's two findings on the floor pass (`c9475d2`): (1) the corners of the path round the arena looked like overlapping, z-fighting slabs; (2) much of what filled the empty space looked random: couches close to couches, cushions and couches that could not be sat on, cushions beside floating clouds, a pile of basketball cases with no reason to be there. Owner `arcade-floor`.

## 1. The ring path's corners

Cause: `Aisles/Aisle_Loop_1..8` were eight 16-wide rectangles with a square cap past each end, all at the same height. At each of the eight corners two squares overlapped (about 130 square studs each, coplanar), and the caps poked up to 3.4 studs past the mitre into the floor on both sides; the spokes (entrance axis, door B, the Retro and Party walks, the video door) were rectangles lying over the ring as well. The same-colour overlap cannot z-fight visibly but the poking caps made the corners look like stacked tiles.

Fix (`VenueBlockout.aisleBlocks`, `VenueV2.buildAisles`, `VenueV2.rebuildAisles`):

| What | Before | After |
| --- | --- | --- |
| The loop | 8 rectangles with square caps, overlapping at every corner | 8 mitred legs that tile the band exactly (the area equals the octagon of apothem 84 minus the one of 68 within 0.4%), one surface |
| A spoke that ends on the loop | a rectangle with a cap that overlapped the ring and poked 2 studs into the ring's hole | stops at the ring: only the part outside the band is built |
| Corners inside a spoke (RaceApron, VideoSpine, the axis) | two overlapping squares | mitred |
| Overlaps between any two pieces | 36 pairs | 0 (each piece is cut away from the pieces before it) |
| Parts | 22 | 75 (11 rectangles, the rest wedge pairs; the raised Prize Hall copies included) |

Checked by numbers (the Studio viewport timed out on every screenshot request this session, so no standing or overhead picture of the corners was taken: **not verified by eye**): `scripts/studio/aisle-overlap-check.luau` samples 13,005 floor points round the 8 corners and the 9 junctions and finds none under two pieces; `tests/specs/aisleblocks.spec.luau` (135 checks) proves in Lune that the pieces do not overlap, cover every aisle's centre line, and stay within 1.5 half-widths of it. `floor-overlap-audit.luau`: 0 coplanar, 0 stacked plates, seamless same-colour overlaps 36 to 8 (the Lobby/Compass and Gold tips; wedge parts are not in that audit).

## 2. Every prop of the fill, one by one

Rule applied: it belongs in an arcade; it has a function (real seating, a snack stop, a fixture with a reason, a plant, a bench by the loop); it sits sensibly (4 or more clear studs between couches, one lounge to a room, two pockets of one kind 20 or more studs apart, in a room or at a wall, never in a cabinet or on an aisle). Anything that looks sittable is a real `Seat` now (22 invisible Seat parts in the couches, poufs and benches; they seat whoever touches them) or is not a seat at all (planters, vending, scoreboard). Spec: `arcadefloor.spec.luau` (397 checks).

| Zone | Prop | Verdict | Why |
| --- | --- | --- | --- |
| Sports Court | Chat Pit A (couch pair, 2 poufs, balloons) at (-18,-26) | **removed** | two couch pits 40 studs apart in one room read as a cluster of couches; a room gets one lounge |
| Sports Court | Chat Pit B at (-18,14) | **kept, now "SC_Lounge"** | the one lounge; couches 8.4 apart (5.3 clear), both couches and both poufs are real seats; balloons dropped |
| Sports Court | Bean Ring A and B (cloud puff and four poufs) | **removed** | the puff was a meaningless floating cloud and the poufs were not seats |
| Sports Court | Ball Wall (3 ball racks and 2 speakers) | **removed** | cases with no relevance in the south half of the room; the court's own landmark ball racks stand at the lanes |
| Sports Court | Score Stand (scoreboard, 2 benches) | **kept, changed** | a standing scoreboard belongs in a sports room; one watchers' bench (2 seats) faces it instead of two |
| Sports Court | Snack Stop (vending, fountain) | **kept, changed** | a stop for the players at the south wall; a bin added; the machine and the fountain stay fixtures |
| Sports Court | Planters at the south-east corner | **removed** | the Sports Court already has a planter at its bench; a second pair was a cluster of the same item and the Arcade's parts proxy (`prizehall.spec`) had no room |
| Sports Court | Bench + planter at (5,-34) | **added** | a bench on the court's east edge facing the floor (2 seats) with a planter, instead of the removed pits; fills the old middle |
| Raceway | Pit Corner (2 crate stacks, bench, rug) | **removed** | crate stacks are not tyres (the room's map calls for cartoon tyre stacks, there is no such mesh) and the corner read as lost |
| Raceway | Bean Ring at the Photo end | **removed** | cloud and unseated poufs |
| Raceway | Planters by the facade at (166,121) | **added** | the pit end gets plants; the spectator benches the plan already has stay |
| Video Alley | Chat Pit | **kept, now "VA_Lounge"** | the one lounge of the room, on the spine's quiet side; real seats |
| Video Alley | Snack Stop | **kept** | vending, fountain and a bin, north end |
| Party Room | Party Hub (rug, cloud, 3 poufs, 3 balloon clusters) | **kept, changed** | the cloud is gone; 4 poufs (real seats) form a circle round one tall balloon bunch where the Brick Buddies ring faces: a party circle |
| Loop NW corner | Bean Ring | **replaced** | a bench (2 seats) with a planter on the loop's edge: a place to wait for a friend |
| Everywhere | all `CloudPuff`, `Beanbag`, `BallRack`, `SpeakerStack` and `CrateStack` pieces | **removed** | the spec forbids them; `ArcadeFloorPlan.Templates` no longer lists them |

Result: 9 pockets (was 13), 76 parts (was 78, the 22 seat parts included), about 44,000 triangles (was 66,000). Parts and budgets after (Studio, 2026-11-03): Arcade parts 1,884 of 1,900, lights 17 (cap 18, none added), venue parts 4,730 of 5,000, placed triangles 1,065,674 (ratchet 1,100,000), streamed spawn 242,832 and plaza 244,820 (cap 250,000). Empty floor 10% (was 18% before the first pass, 7% with the pruned props); the biggest clump is 832 square studs in the Sports Court's middle.

## 3. Not verified, and open

- **No screenshots this session**: every `screen_capture` call timed out (the Studio viewport did not answer; `execute_luau` worked). The corner check and the layout are by numbers and Lune specs. A standing and an overhead look at the corners, and one look at each changed zone, is still to do (a `ui-reviewer` pass or Daniel).
- **The seats were not sat on**: Edit mode cannot play. Each Seat part was checked (class, size, facing, `CanTouch`, enabled, invisible); whether a character jumping onto a couch sits is for a playtest. A couch has a box collision, so walking into it does not sit; jumping onto it does, like a bench.
- **Couch facing** was seen in the earlier screenshots (couches face each other); the bench facing is checked by its Seat's look vector (towards the scoreboard).
- **Aisle strips are still the loudest violet shapes** (the palette spec holds their contrast); the quieter-runner question is for Daniel.
- **Dead wood in the Sports Court's middle** (832 square studs) is the biggest clump left, by the lanes' door; a stage for the reserved Bottle Splash slots when they ship.
