# Venue plan (card E1)

> **Zone map superseded 2026-11-01 by `docs/arcade-redesign.md`** (sections 1-3 and 7 here). The roleplay content (R1-R9 spots, hidden-spot rules, verticality rules, ramps not stairs) still applies, at the new coordinates.

Status: **draft, waiting for Daniel's sign-off** (E2 and E4 start only after it). Spec: `docs/cards-2026-10-31.md#e1`. Drives E2 (art kit), E3 (lighting), E4 (rebuild) and places R1–R9, X1–X3.

**Conventions.** The coordinates are the ones `Venue.luau` uses: x -200..200, z -160..160, floor y 0, ceiling y 44. **North is -z** (the Sky Climb end) and **south is +z** (the lobby and the entrance doors). Spawn is at (24, 3, 132), facing north. Eye height is about 5. Inner walls are 16 high today. Movement uses `Config.WalkSpeed` 16 and `SprintSpeed` 26, with the default jump (about 7.2 studs high and about 8 studs of running gap at walk speed).

**Blockout rules (for the builder).**
- Build the blockout as `Workspace.Venue.VenueBlockout`, offset **+1000 on X**, so it never collides with the live venue. Each zone is a Model `BO_<name>` with a `Floor` part, so `("teleport", "BO_Stage")` works.
- Grey parts only. A landmark is one box or cylinder at its full height, tinted with the zone's neon accent.
- Each hidden spot is a 2×2×2 yellow Neon part named `R4_Spot_NN`, with a `Hint` attribute and CanCollide off.

## 1. Zone map (top-down, north up)

```
 z=-160 +-------------------+--------+----------------------+-----------------------------+ x=200
        | JAM ROOMS         | BACK   |  SKY CLIMB           |                             |
        | [Jam1][Jam2]  (G) | HALL   |    (*) pillar+perch  |                             |
 z=-110 +---doors---------- | (secret|    start pad v       |          ARCADE             |
        |                   | store) |                      |   cabinets, hoops, racers,  |
  z=-96 +-------------------+--------+---------z=-72--------+   air hockey, claws         |
        | STAGE + RUNWAY                |  LOUNGE           |                             |
        | [deck]=====runway====>        |  (A) DJ booth     |                             |
        |  (P)  over pit 1 (audience)   |  [dance pit 2]    |                             |
  z=-20 +-------------------------------+  ~~BALCONY y16~~  |                             |
        | BOARD GAME CAFE               +--z=12-------------+                             |
        |  9 game tables                |  ramp     ramp    |                             |
        |  4 party booths (west wall)   |  SNACK BAR        |  (J) joystick at 90,60      |
        |  prop counter   (D) dice      |  kitchen, counter |                             |
        |                               |  (C) cone, seats  |                             |
 z=100  +====arch=======planters========+=====arch==========+=====planters=====arch=======+
        | PHOTO CORNER      |            LOBBY              |       PRIZE COUNTER         |
        |  (K) camera, booth|  (W) wheel   S spawn  quest   |   counter, 9 prizes (T)     |
 z=160  +-------------------+------------doors--------------+-----------------------------+
      x=-200              x=-80     x=-60    x=0      x=60  x=80                          
Landmarks: W wheel, K camera, T prize tower, D dice, C cone, A DJ arch, P proscenium,
G guitar sign, * Sky beacon, J joystick.
```

## 2. Zones

Each centre and size gives the zone's floor rectangle (width is along x, depth along z). Every station keeps its name and `GameType`, and E4 moves stations rather than recreating them. The light counts add up to `Config.Venue.MaxLights` (30, from E3).

| name | centre x,z | width x depth | landmark (what, height in studs) | interactables | roleplay card | lighting |
|---|---|---|---|---|---|---|
| Lobby | 0,130 | 160x60 | Prize Wheel on its stand (22) at -45,121 | spawn pad 24,132 facing -z; prize wheel prompt (W2); quest board (X2) at 40,104; directory and Show Time repeater board at 0,102; secret #1 | R5 (the Map app reads this table), X2 | 4000K neutral + GOLD 255,210,90; 4 lights |
| PhotoCorner | -140,130 | 120x60 | Giant pop-up camera (24) at -176,146 | photo booth at -140,118 (4 pads, fixed booth camera, frame picker), opening faces +x toward the lobby | R2 | 5000K bright + NEON_PINK flash; 2 lights |
| PrizeCounter | 140,130 | 120x60 | Prize tower shelf (30) at 192,130 | counter along x 180, z 108..152, facing -x; 9 prize display stands with "owned" ticks; R4 completion hat shown here | R4 | 3500K warm + GOLD; 2 lights |
| BoardCafe | -130,40 | 140x120 | Giant stacked dice (30; lower 3 dice climbable, tops at 4, 8.5 and 13) at -184,84 | 9 board tables (Checkers, Mancala, FourInRow; existing stations); 4 party booths along the west wall x -196, z -10..70, each with a cake table and a preset sign; prop counter at -90,88 by the lobby arch | R7 | 2700K warm + NEON_ORANGE; 4 lights |
| SnackBar | 0,50 | 120x70 | Giant soft-serve cone on a pedestal (32) at -14,62 | counter and till along z 32, x -30..30, facing +z; kitchen z 15..30 with half walls (10 high), a kitchen screen and a staff clock-in door at 34,24; 4 seating clusters of 6, z 50..80; ramps to the balcony at x -54..-42 and 42..54, z 12..52 | R3, R9 | 3000K + NEON_CYAN; 3 lights |
| Lounge | 0,-30 | 120x84 | DJ booth light-ring arch (28) at 0,-64 | sunken dance floor (today's pit 2, x -24..24, z -48..-8); DJ riser (decorative, no seat); jukebox vote kiosk at 0,-54; 4 couch clusters of 6 on the pit rim | R6 | 2200K dim + NEON_PURPLE beat pulse; 3 lights |
| Balcony | 0,2 (y 16) | 120x20 | none (uses the DJ arch view) | deck at y 16 over z -8..12; glass rail 3.5 high; 2 seating clusters of 6 facing the dance floor; reached by the SnackBar ramps | R6 (viewing) | Lounge mood; 1 light |
| Stage | -130,-58 | 140x76 | Proscenium arch and marquee (34) at -199,-73 | stage deck at +4, x -200..-184, z -92..-54; runway at +4, 8 wide, x -184..-136 along z -73, crossing pit 1; audience in pit 1 (x -180..-136, z -90..-56) and on its rim; queue pad at -178,-46; Show Time countdown on the marquee; follow spotlight; reaction buttons within 40 studs | R1 | 3200K spot + NEON_PINK; 4 lights |
| JamRooms | -155,-135 | 90x50 | Neon guitar sign on the room roofs (top at 34) at -155,-114 | 2 jam rooms (today's 40×40 karaoke rooms at x0 -198 and -150, z0 -158, doors facing +z); each has a mini stage, a prop rack (mic, tambourine, keytar), a track panel and 6 audience seats | R8 | 2700K + NEON_PINK (room 1) / NEON_CYAN (room 2); 2 lights |
| BackHall | -85,-128 | 50x64 | none (secret) | storeroom with an unlocked door; secret #10; no stations | R4 | unlit; 0 lights |
| SkyClimb | 0,-116 | 120x88 | Pillar, perch and beacon star (42; the star is CanCollide off, y 38..42) at 0,-120 | existing 17-step spiral; start pad 0,-90; perch seats; perch badge trigger (reads `Step`); optional side ledge (secret #11) | R4 (perch badge) | 6500K cool + NEON_GREEN; 2 lights |
| Arcade | 130,-30 | 140x260 | Giant joystick (36) at 90,60 | existing cabinets (Snake, BrickBuddies, SnackDrop, RunEscape); Basket Toss hoops; Mountain Racers rigs; 3 Bagel Tennis air hockey tables; claw machines (decoration only); X1 boards on every cabinet; Ramp Roll lanes later (X3) | X1, X3 | 6000K dim + NEON_CYAN (plus each cabinet's glow); 3 lights |

**Voice spacing** (centre to centre; the target is at least 80):

| Pair | Distance |
|---|---|
| Lobby–SnackBar | 80 |
| SnackBar–Lounge | 80 |
| Stage–JamRooms | 81 |
| Stage–BackHall | 83 |
| Lounge–SkyClimb | 86 |
| PhotoCorner–BoardCafe | 91 |
| BoardCafe–Stage | 98 |
| Lounge–Stage | 133 |
| Lobby–PhotoCorner and Lobby–PrizeCounter | 140 |
| PrizeCounter–Arcade | 160 |

- Two pairs fall short:
  - **JamRooms–BackHall (70):** BackHall is a quiet secret.
  - **Lounge–Balcony:** the same zone on two levels.
- Edge areas can still overlap, as they do today.

**Layout changes from today** (all need sign-off; see Q1–Q3):
- The 16-high lobby wall at z 100 becomes 4-high planters with the same three arches.
- The photo booth moves from -82,-140 to PhotoCorner.
- Lounge pit 1 becomes the Stage audience pit.
- The old photo-booth corner becomes BackHall.
- The karaoke rooms are renamed Jam Rooms.

## 3. Sightlines from spawn

The spawn faces north (-z). Bearings are measured from straight ahead. A 16:9 screen shows about ±50°.

| Landmark | Top (y) | Bearing | Distance | Blocker check | In view at spawn? |
|---|---|---|---|---|---|
| Sky beacon | 42 | 5° L | 253 | the line is 24 high over the balcony (rail top 19.5) and 33.8 high over the DJ arch (28) | **yes** |
| DJ arch | 28 | 7° L | 195 | frames the beacon behind it | **yes** |
| Snack cone | 32 | 28° L | 79 | crosses the lobby planters (4 high) | **yes** |
| Arcade joystick | 36 | 42° R | 98 | crosses the x 60 wall at z 93, line 22 high against a 16-high wall | **yes** |
| Proscenium | 34 | 47° L | 303 | passes the café wall at x -60 through the z 40..64 opening | desktop edge |
| Café dice | 30 | 76° L | 211 | crosses the z 100 line at x -101, line 20 high (planters only) | turn left |
| Prize Wheel | 22 | 81° L | 70 | open lobby | turn left |
| Photo camera | 24 | 90° L | 200 | the line passes 14 studs south of the wheel | turn left |
| Prize tower | 30 | 92° R | 168 | open lobby | turn right |
| Jam guitar sign | 34 | 36° L | 303 | **tight:** the line is 18.6 high where it crosses the 16-high café wall at z 18; verify in the blockout | marginal |

Four landmarks sit in the default view, against a target of three, and every landmark can be seen from the spawn pad by turning the camera.

**Sightline corridor.** Inside x -5..30 and z -120..100, nothing solid may stand taller than 12, except:
- the balcony rail (19.5 max)
- the DJ arch (28 max)

The kitchen half walls and back-bar shelves in this strip must stay at 10 or lower.

## 4. Verticality

| Level (y) | Where | Access | Purpose |
|---|---|---|---|
| -PIT_DEPTH | Dance pit (pit 2), Stage audience pit (pit 1) | existing steps on the +z side of each pit | a dance floor seen from above; an audience on both sides of the runway |
| 0 | everything else | n/a | main floor |
| +4 | Stage deck and runway | ramp at 1:4 beside the queue pad (no stairs-only access) | Show Time walkers are seen above the crowd |
| +4 / +8.5 / +13 | Café dice steps | jump (4–4.5-stud rises) | secret #4, a kid-sized climb |
| +16 | Balcony over the north edge of the lounge | two ramps, 12 wide and 40 long (22°), from the SnackBar sides; rails on the outer edges | the mezzanine: watch the dance floor, sit in groups, see the Sky beacon |
| +19..+36 | Sky Climb spiral to the perch | jump (2-stud rises, existing) | challenge space; the perch looks out over the lounge |
| +18.5 | Jam room roofs | not reachable (the guitar sign mounts here) | n/a |

- **Ramps, not stairs**, everywhere players are expected to go, for phone movement (E4).
- The space under the balcony (lounge level, 16 clearance) is a cosy nook with one couch cluster.

## 5. Art kit

**Arcade rows superseded (2026-11-01):** the Arcade's art (cabinet shells, claws, joystick, floor) now comes from Studio's generators only, as set out in `docs/arcade-overhaul.md`. The other zones' rows are unchanged.

The sources follow the decisions already made: Studio generators or CC0 Kenney and Quaternius packs that Daniel imports into `ReplicatedStorage.Assets.Venue`. **No Creator Store.** No brand names or look-alike logos. Every mesh stays under 20k triangles.

| Item | Zone | Source | Budget (tris) |
|---|---|---|---|
| Prize Wheel model | Lobby | parts / CSG (W2, done) | n/a |
| Quest board and directory boards | Lobby | parts + SurfaceGui | n/a |
| Planters with plants (z 100 line) | Lobby | Kenney Furniture Kit (potted plants) on part boxes | 1k each |
| Giant pop-up camera | PhotoCorner | generate_mesh "cartoon instant camera, chunky, bright" | 8k |
| Photo booth shell and 4 floor pads | PhotoCorner | generate_mesh shell; pads are parts | 8k |
| 6 photo frame overlays | PhotoCorner | texture generator or Kenney CC0 shapes | n/a (2D) |
| 2 booth props (big glasses, star wand) | PhotoCorner | generate_mesh | 2k each |
| Prize counter | PrizeCounter | generate_mesh hero piece | 15k |
| Prize tower shelf | PrizeCounter | procedural model (shelf units and boxes) | parts |
| Giant stacked dice | BoardCafe | procedural model (cubes with cylinder pips) | parts |
| Café tables, chairs, sofas | BoardCafe, SnackBar | Kenney Furniture Kit | 0.5–2k each |
| Party booth benches and tables | BoardCafe | Kenney Furniture Kit; the sign is parts + SurfaceGui | 2k |
| Cake, food props, snack plates | BoardCafe, SnackBar | Kenney Food Kit | 0.5–1.5k |
| 5 free props (balloon, tray, mic, toy camera, party hat) | BoardCafe | Kenney Food/Furniture kits or generate_mesh | 2k each |
| Giant soft-serve cone and pedestal | SnackBar | generate_mesh | 6k |
| Counter, till and kitchen screen | SnackBar | parts + SurfaceGui | n/a |
| Apron and job name tag | SnackBar | parts accessory or generate_mesh | 1k |
| DJ booth and light-ring arch | Lounge | procedural model (parts + Neon ring segments) | parts |
| Jukebox vote kiosk | Lounge | generate_mesh "retro jukebox, original design" | 6k |
| Couches (clusters of 6) | Lounge, Balcony | Kenney Furniture Kit | 1.5k |
| Balcony deck, glass rail, ramps | Balcony | parts (Glass rail, Transparency 0.5) | n/a |
| Proscenium arch, marquee, spotlight truss | Stage | procedural model; spotlight cans from Quaternius CC0 props (pack to confirm) | 3k per can |
| Runway and queue pad | Stage | parts with a material-generator floor | n/a |
| Neon guitar sign | JamRooms | procedural model (parts + Neon) | parts |
| Mic, tambourine, toy keytar | JamRooms | generate_mesh or Quaternius CC0 | 3k each |
| Speakers and amps (climbable for secret #9) | JamRooms | Kenney Furniture Kit (speaker), scaled; collision boxes are parts | 1k |
| Storeroom shelves and crates | BackHall | Kenney Furniture Kit or parts | 1k |
| Beacon star | SkyClimb | parts (Neon, CanCollide off) | n/a |
| Giant joystick | Arcade | generate_mesh "giant arcade joystick, ball top" | 5k |
| Cabinet shells, one per game type (E2) | Arcade | generate_mesh | 12k each |
| Claw machine (decoration) | Arcade | generate_mesh | 10k |
| Floor materials (arcade carpet, café wood, stage boards) | all | material generator (MaterialVariant) | n/a |
| R4 collectibles (glowing game pieces) | all | parts (small meeple or die, Neon) | n/a |

## 6. Hidden spots (R4, 12 collectibles)

None of these spots is on:
- the spawn pad
- an arch or doorway
- a ramp
- a Sky Climb platform or its jump arc
- the runway
- a station seat or prompt

The builder keeps at least 6 studs of clearance from any station prompt. If a spot is blocked, move it up to 10 studs and note the change. Spot #1 is the endowed first piece, as R4 specifies.

| # | Zone | x, y, z | Hint | How it's reached |
|---|---|---|---|---|
| 01 | Lobby | 36, 2, 124 | "Say hi, it's right beside where you arrive." | floor, next to the spawn planter |
| 02 | PhotoCorner | -194, 2, 156 | "Behind the biggest camera in town." | floor, behind the camera |
| 03 | PrizeCounter | 196, 2, 104 | "Where the prize clerk would stand." | floor, behind the north end of the counter |
| 04 | BoardCafe | -188, 14, 88 | "Climb the dice in the café corner." | top of the third die (y 13) |
| 05 | SnackBar | -14, 4.5, 56 | "Walk all the way around the giant cone." | on the north side of the pedestal (3 high) |
| 06 | Balcony | -57, 17.5, -4 | "The quiet end of the balcony." | west end, beyond the ramp landing |
| 07 | Lounge | 14, 2, -70 | "Backstage at the DJ booth." | floor, behind the DJ riser |
| 08 | Stage | -197, 5.5, -90 | "Stage left, in the shadows." | north corner of the deck (+4), away from the walkers' path |
| 09 | JamRooms | -195, 9.5, -155 | "On top of a speaker in the end jam room." | amp (4) then speaker (8), in room 1's north-west corner |
| 10 | BackHall | -85, 2, -150 | "The storeroom behind the stage isn't locked." | floor, inside the storeroom |
| 11 | SkyClimb | 17.5, 20.5, -134 | "Halfway up the climb, look outward." | optional 4×4 ledge at y 19, a 3.4-stud gap from step 9 (12.1, 19, -128.8); off the 8→9 and 9→10 arcs; confirm with a measured jump |
| 12 | Arcade | 196, 2, -156 | "The darkest corner of the arcade." | floor, in the north-east corner behind the last row |

## 7. Walk-through order (blockout and E4 test)

Teleport targets are the blockout Models (`BO_<name>`), or zone folders after E4. Times are estimated walking-path lengths from spawn at 16 studs/s. The E4 rule is under 20 s at walk speed.

| Step | Teleport or walk | Check | Est. from spawn |
|---|---|---|---|
| 1 | spawn | spawn faces -z; beacon, DJ arch, cone and joystick on screen (screenshot); #01 within 15 studs | 0 s |
| 2 | walk to the Prize Wheel | prompt reachable; the wheel never blocks the camera's line to the PhotoCorner | 5 s |
| 3 | `BO_PhotoCorner` | 4 pads fit 4 avatars; #02 | 11 s |
| 4 | `BO_BoardCafe` | 9 tables and 4 booths fit with 4-stud aisles; dice climb works; #04 | 13 s |
| 5 | `BO_Stage` | deck and runway ramp walkable; runway readable from pit 1; #08 | 17 s |
| 6 | `BO_BackHall` | storeroom door reads as a door; #10 | 18 s |
| 7 | `BO_JamRooms` | both rooms enterable; #09 climb works; **worst-case time, keep the diagonal from the middle arch clear** | 19 s |
| 8 | `BO_SkyClimb` | perch reachable; #11 ledge gap is fair (measured); beacon is CanCollide off | 16 s |
| 9 | `BO_Lounge` | dance pit fits 12; DJ arch frames the beacon from spawn; #07 | 11 s |
| 10 | walk the ramp to `BO_Balcony` | 22° ramp walkable on a phone; rail stops falls; dance pit visible; #06 | 9 s |
| 11 | `BO_SnackBar` | kitchen half walls at 10 or lower (sightline corridor); #05 | 6 s |
| 12 | `BO_Arcade` | every existing station position is inside the zone; #12 | 12 s |
| 13 | `BO_PrizeCounter` | counter and 9 stands fit; #03 | 11 s |
| 14 | top-down screenshot | matches the map in section 1; voice-spacing pairs measured with `execute_luau` | n/a |

## 8. Decisions (Daniel, 2026-10-31)

1. **Lobby wall:** yes. The 16-high wall at z 100 becomes 4-high planters with the same three arches, so the three-landmark sightline from spawn works.
2. **Moves:** yes. The photo booth moves to the lobby's west wing and the prize counter takes the east wing, both by spawn. The old photo-booth corner becomes the secret BackHall.
3. **Stage audience:** yes. The Stage reuses lounge pit 1 as a sunken audience pit with the runway crossing it.
4. **Jam rooms:** keep 2 (fits the voice spacing, keeps the BackHall secret storeroom).
5. **Blockout location:** the live place at +1000 on X (delete it before publishing).

The five open questions are resolved, and Daniel approved sections 1-7 on 2026-10-31. E2-E4 can build from this plan once the CC0 packs are imported (Daniel's step).

### Confirmed and added (Daniel, 2026-11-01)
- All five layout changes in section 2 are fine: planters instead of the lobby wall, the photo booth move, the Stage audience pit, the BackHall, and Jam Rooms.
- **Arcade direction:** the Arcade should feel like a real arcade, with the machines laid out the way real arcades arrange them, and a space that feels alive. More kinds of games are wanted before launch, to give players more reasons to stay. This needs its own design pass (a layout based on real-world arcade floors, new game candidates, and how any new ticket income is balanced with sinks) before E4 builds the Arcade zone. The Arcade rows in sections 2 and 7 are provisional until then.

- **Loop and venue (2026-11-01, see `docs/arcade-plan.md` section 3c):** a Mog Arena (main stage, sign-up podium, big screen, bleachers, challenge pad) goes in the middle of the Arcade for optional tournaments. The E4 rebuild is cut down to the Arcade and the arena; the Stage, Jam Rooms, Back Hall, Lounge, Balcony and Sky Climb are not rebuilt for the soft launch (they stay as built).

## 9. Blockout status (built 2026-10-31)
- `Workspace.Venue.VenueBlockout` exists in the open Studio place, offset +1000 on X (decision 5). It holds 12 `BO_<zone>` models (a `Floor` and a `Landmark` each), a `SpawnMarker` and `R4_Spot_01..12` (yellow neon, `Hint` attribute). It is saved in the place only if Daniel saves the place, not in git. Delete it before publishing.
- Walk test passed: `("teleport", "BO_<zone>")` lands a player on the floor in all 12 zones (the Balcony at y 16).
- From the spawn marker, the snack cone, DJ arch, Sky beacon and stage marquee read as separate landmarks in the spawn-view screenshot. The lobby wall (decision 1) is not in the blockout, so the real sightline still needs checking after E4.
