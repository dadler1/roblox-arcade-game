# Venue layout v2: the non-rectangular arcade (data for coders)

Status: **draft for Daniel, 2026-11-01; packed (density pass) 2026-11-02, see section 15.** Replaces the rectangles of the `"redesign"` layout in `src/shared/VenueLayout.luau` and the zone table in `docs/arcade-redesign.md` 1b. Nothing here is built. The prose, map and rationale are in `docs/arcade-redesign.md` section 1; this file holds the numbers.

## 0. Conventions

- North is -z, floor y 0, walk 16 and sprint 26 studs/s, `Config.Regulars.LinkDistance` 52.
- A point is `{ x, z }`. A **polygon** is a list of points in order, closed implicitly. Polygons may be non-convex; containment is boundary-inclusive (EPS 1e-6).
- A station `cf` is `{ x, y, z, yaw }` exactly as today: the front (+Z, screen and player side) points along `(sin yaw, cos yaw)`.
- An **aisle** is a polyline with a width. Each leg becomes an oriented rectangle: half the width either side, and a square cap of half the width past each end (the same rule as today's `aisleRects`, now at any angle). Every turn is a multiple of 45 degrees.
- Shorthand used below: `u = x + z` and `v = x - z`. A 45-degree line is `u = const` or `v = const`.
- The arena centre (the focus) is **(100, -58)**. Octagons are "regular-ish": integer flats, 45-degree chamfers.

## 1. Shell and zones

```lua
shell = { {-210,-200}, {-40,-200}, {-40,-176}, {206,-176}, {232,-150}, {232,130}, {240,130}, {240,170}, {220,190}, {-220,190}, {-240,170}, {-240,-170} }, -- the Arcade's north wall is z -176, its east wall x 232
bounds = { x0 = -240, x1 = 240, z0 = -200, z1 = 190 }, -- bounding box, unchanged
zones = {
	Lobby          = { {-240,130}, {240,130}, {240,170}, {220,190}, {-220,190}, {-240,170} },
	Arcade         = { {-40,-176}, {206,-176}, {232,-150}, {232,130}, {-40,130} },          -- bbox 272 x 306 (was 280 x 330)
	EntranceTunnel = { {64,130}, {136,130}, {115,109}, {85,109} },                         -- funnel 72 -> 30
	EntrancePlaza  = { {85,109}, {115,109}, {152,72}, {152,26}, {48,26}, {48,72} },         -- atrium hexagon
	Raceway        = { {136,130}, {190,130}, {190,54}, {206,38}, {152,38}, {152,72}, {115,109} },
	PhotoRest      = { {190,130}, {232,130}, {232,38}, {206,38}, {190,54} },
	PrizeHall      = { {-40,130}, {64,130}, {85,109}, {48,72}, {48,44}, {-40,44} },        -- floor +1.2
	SportsCourt    = { {-40,44}, {48,44}, {48,18}, {10,-20}, {10,-96}, {-12,-118}, {-40,-118} },
	RetroCorner    = { {-40,-176}, {44,-176}, {44,-150}, {0,-106}, {-12,-118}, {-40,-118} },
	Backstage      = { {44,-176}, {156,-176}, {156,-160}, {146,-150}, {54,-150}, {44,-160} },
	PartyRoom      = { {156,-176}, {206,-176}, {232,-150}, {232,-142}, {214,-124}, {172,-124}, {156,-140} },
	VideoAlley     = { {192,-104}, {200,-112}, {232,-112}, {232,30}, {224,38}, {200,38}, {192,30} },
	MogArena       = { {72,-125}, {128,-125}, {167,-86}, {167,-30}, {128,9}, {72,9}, {33,-30}, {33,-86} }, -- apothem 67
	BoardCafe      = { {-240,34}, {-156,34}, {-130,60}, {-130,130}, {-240,130} },
	FoodCourt      = { {-130,130}, {-40,130}, {-40,30}, {-64,6}, {-128,6}, {-156,34}, {-130,60} },
	ShowLounge     = { {-240,-90}, {-40,-90}, {-40,30}, {-64,6}, {-128,6}, {-156,34}, {-240,34} },
	JamRooms       = { {-210,-200}, {-150,-200}, {-150,-90}, {-240,-90}, {-240,-170} },
	BackHall       = { {-150,-200}, {-118,-200}, {-118,-120}, {-150,-120} },              -- a storeroom stays a box
	SkyClimb       = { {-118,-200}, {-40,-200}, {-40,-90}, {-150,-90}, {-150,-120}, {-118,-120} }, -- L
},
```

19 zones (was 17): `EntranceTunnel` and `Raceway` are new. The floor between zones (the loop, the gap round the rotunda, the wedge between the Sports Court and the loop) belongs to `Arcade` only.

| Zone | Shape | Area (approx) | Old area |
|---|---|---|---|
| Entrance tunnel | trapezoid funnel | 1,070 | (none) |
| Entrance plaza | hexagon | 7,260 | 11,640 |
| Raceway | non-convex heptagon | 4,870 | (in the plaza) |
| Photo and Rest | pentagon nook | 3,740 | 6,400 |
| Prize Hall | hexagon, raised | 8,810 | 6,400 |
| Sports Court | heptagon | 9,570 | 9,400 |
| Retro Corner | non-convex hexagon, alcove | 4,500 | 6,200 |
| Party Room | heptagon bay | 3,320 | 5,580 |
| Video Alley | chamfered capsule | 5,900 | 9,400 |
| Mog Arena rotunda | octagon | 14,900 | 14,160 |
| Backstage | chamfered strip | 2,810 | (in the arena) |
| Arcade (whole polygon) | pentagon, chamfered NE | 82,900 | 91,950 before the density pass |

## 2. Floors, ceilings and level changes

| Zone or part | Floor y | Ceiling | Note |
|---|---|---|---|
| Lobby | 0 | 32, skylights | canopy prow over the tunnel lip, y 18..30, segments (56,130) (68,137) (84,140) (116,140) (132,137) (144,130) |
| Entrance tunnel | 0 | **18 at z 130, sloping to 16 at z 109** | the pinch |
| Entrance plaza | 0 | **40** | the atrium reveal |
| Raceway | 0 | 24 | start gantry over the fan, y 14..20 |
| Photo and Rest | 0 | 16 | |
| Prize Hall | **+1.2** | 22 | 2 risers of 0.6 at every door, full door width |
| Loop ring | 0 | 30 (32 over the south flat) | a soffit between the zones and the dome |
| Rotunda | rim 0, pit -4, tiers -2.67 / -1.33 / 0, stage +2 | **dome 72**, LED ring 56..72 | |
| Balcony and bridge | deck top 16 | (under the dome) | rail top 18.5 |
| Sports Court | 0 | 36 | |
| Retro Corner | 0 | **14** | low and cosy; the CRT cluster hangs at y 7..13 |
| Video Alley | 0 | **14**, black | |
| Party Room | 0 | 20, glowing panel ceiling | |
| Backstage | 0 | 20 | tunnel floor dips to -3 under the north loop |
| Board Café / Food Court | 0 | 36 / 30 | |
| Show Lounge (REMOVED (R-0026, 2026-11-18): the west annex stands in its east half) | 0; dance floor -1.2; couch terrace +4 | 34, light battens | zone kept in the layout, sealed |
| Jam Rooms (REMOVED (R-0026, 2026-11-18)) / Back Hall / Sky Climb (the bumper rink's atrium, R-0044) | 0 | 16 / 12 / 72 | |

Regulars stay on floors of 1.2 or lower: `RegularService.legClear` blockcasts y 1.5..5.5, so the Prize Hall's +1.2 does not block a leg. No aisle node is in the pit, on the stage, on a ramp or on the balcony.

## 3. Aisles

```lua
aisles = {
	{ name = "Loop", width = 16, closed = true, -- octagon, apothem 76 round the focus
	  points = { {68,18}, {132,18}, {176,-26}, {176,-90}, {132,-134}, {68,-134}, {24,-90}, {24,-26} } },
	{ name = "EntranceAxis", width = 20, points = { {100,130}, {100,94}, {100,40}, {100,18} } },
	{ name = "PrizeWalk",    width = 12, points = { {100,94}, {-40,94} } },             -- the gold path; crosses the gold door (70,94)
	{ name = "RaceApron",    width = 10, points = { {100,40}, {146,40}, {146,72}, {124,94}, {100,94} } },
	{ name = "DoorB",        width = 10, points = { {24,-58}, {-40,-58} } },
	{ name = "RetroWalk",    width = 10, points = { {46,-112}, {12,-146} } },          -- spoke, through the arch (26,-132)
	{ name = "PartyWalk",    width = 10, points = { {149,-117}, {190,-158} } },        -- spoke, through the arch (164,-132)
	{ name = "VideoDoor",    width = 10, points = { {176,-58}, {214,-58} } },          -- through the light-lock
	{ name = "VideoSpine",   width = 10, points = { {214,-104}, {214,-58}, {214,130} } },
},
doors    = { {100,130}, {-40,94}, {-40,-58}, {214,130} }, -- aisle ends at a doorway
roomEnds = { {12,-146}, {190,-158}, {214,-104} },         -- aisle ends inside an alcove (new, see 14)
```

| Aisle | Width | Legs (length) | Junctions (exactly on the other line) |
|---|---|---|---|
| Loop | 16 | 4 flats of 64, 4 diagonals of 62.2 | (100,18) S flat; (24,-58) W flat; (46,-112) NW leg, u = -66; (149,-117) NE leg, v = 266; (176,-58) E flat |
| EntranceAxis | 20 | 36, 54, 22 | (100,94) and (100,40) are waypoints of RaceApron and PrizeWalk |
| PrizeWalk | 12 | 140 | |
| RaceApron | 10 | 46, 32, 31.1, 24 | both ends on the axis |
| DoorB | 10 | 64 | |
| RetroWalk | 10 | 48.1 | |
| PartyWalk | 10 | 58.0 | |
| VideoDoor | 10 | 38 | (214,-58) is a VideoSpine waypoint |
| VideoSpine | 10 | 46, 188 | |

- Every width is 10 or more, and the loop is 16. Every leg longer than 52 (the axis's 54, PrizeWalk 140, DoorB 64, the loop flats 64 and diagonals 62.2, PartyWalk 58, VideoSpine 188) is cut by `aisleNodes` into pieces of 51.9 or less. No leg needs a manual node.
- **Loop band edges** (used in the checks): the outer edge of the W flat is x 16 and of the E flat x 184; the S flat is z 10..26 and the N flat z -142..-126. On the diagonals the outer edge is SW v = 38.69, SE u = 161.31, NW u = -77.31 and NE v = 277.31; the inner edges sit 11.31 the other way. The square caps poke at most 3.4 past a mitred corner (worst case, to x 12.68 at z -26 and -90, x 187.31 at z -26 and -90, and z 29.31 at x 68 and 132, z -145.31 at x 68 and 132).
- **Dead ends:** the open hall has none. The three spokes into alcoves end inside the room at a lit focal point, on purpose (an alcove is a room, as in a real arcade). They are listed as `roomEnds`.

## 4. Walls and openings

Heights are above the local floor. "Glass" is a transparent part with a 1-high kick plate; it counts in the transparent budget (arcade-redesign 5).

| Wall | From -> to | Height | Openings (centre, width along the wall) |
|---|---|---|---|
| Arcade facade | (-40,130) -> (240,130) | 48 | Prize Hall lobby door (12,130) 40; tunnel lip (100,130) 72 (lintel 18); Photo door (214,130) 24 |
| Tunnel west / east | (64,130) -> (85,109); (136,130) -> (115,109) | 18 | none; magenta tube ribbons on both faces |
| Prize Hall storefront | (85,109) -> (48,72) | glass 12, bulkhead to 22 | **gold door** (70,94), 18 (from (63.64,87.64) to (76.36,100.36)) |
| Prize Hall / plaza | (48,72) -> (48,44) | 22 | none (the back of the Snake arc) |
| Prize Hall north | (48,44) -> (-40,44) | 22 | none |
| Prize Hall west (= Food Court east) | (-40,44) -> (-40,130) | 22 | Door A (-40,94), 14 |
| Sports Court west (= Show Lounge east) | (-40,-118) -> (-40,44) | 30 | Door B (-40,-58), 12 |
| Sports Court east edge | (10,-96) -> (10,-20) | 4 (planter benches) | (10,-58), 12, for DoorB |
| Sports Court lane ends | (48,18) -> (10,-20) | 1 (lane bumper rail) | open: the lanes face the loop |
| Retro face | (44,-150) -> (0,-106) | 14 | **Retro arch** (26,-132), 16 (from (20.34,-126.34) to (31.66,-137.66)) |
| Retro / Sports | (0,-106) -> (-12,-118) -> (-40,-118) | 14 | none |
| Retro / Backstage | (44,-176) -> (44,-150) | 20 | none |
| Sky Climb east (outside the Retro Corner) | (-40,-200) -> (-40,-176) | 72 | none; the Retro west wall (-40,-176) -> (-40,-118) is 14 |
| Arcade north and east shell | (-40,-176) -> (206,-176) -> (232,-150) -> (232,130) | 20 | none; the facade (above) still runs on to x 240 for the lobby's corner |
| CHAMPIONS wall | (54,-150) -> (146,-150), chamfers to (44,-160) and (156,-160) | 20 | none at grade (the tunnel runs under the loop) |
| Party Room glass | (156,-140) -> (172,-124) -> (214,-124) -> (232,-142) | glass 12 | **open archway** (164,-132), 14, no door leaf; (156,-176) -> (156,-140) is solid 20 |
| Video Alley west | (200,-112) -> (192,-104) -> (192,30) -> (200,38) | 14 | **light-lock** (192,-58), 12 |
| Back Hall east (VR7) | (-118,-200) -> (-118,-120) | 12 | **door** (-118,-150), 8 wide and 9 high, from the Sky Climb atrium (the storeroom had no door before) |
| Light-lock baffles | (192,-64) -> (204,-64); (192,-52) -> (204,-52) | 14 | a 12-wide, 12-long bent-light corridor; the arms are hidden until x 204 |
| Video Alley north / south | (200,-112) -> (232,-112); (200,38) -> (224,38) -> (232,30) | 14 | south door (214,38), 12 |
| Raceway / Photo | (190,130) -> (190,54) -> (206,38) | 16 | none |
| Raceway / plaza | (152,72) -> (115,109) and (152,72) -> (152,38) | none | colonnade (section 5) |
| Rim rail | the rim octagon (section 7) | glass 3.5 | the mouth x 86..114 on the S flat; the stage edge on the N flat |
| Balcony rail | the horseshoe's inner and outer edges | 2.5 (top 18.5) | ramp landings |
| Mouth side walls | x 86 and x 114, z -26 -> -2 | 3.5 | none |

## 5. Columns

| Set | Centres | Size | Height | Why |
|---|---|---|---|---|
| Dome columns (8) | (76.86,-112) (123.14,-112) (154,-81.14) (154,-34.86) (123.14,-4) (76.86,-4) (46,-34.86) (46,-81.14) | 3 x 3 | 72 | at apothem 54 on the rim vertices; hold the dome ring; the S pair also carries the bridge. All are more than 8 from both marks |
| Raceway colonnade (4) | (128,108) (144,92) on u = 236; (155,60) (155,44) | 2.5 round | 24 | a room within a room without a wall; the sightlines in 12 pass between them |
| Gold door pilasters (2) | (62.5,86.5) (77.5,101.5) | 2.5 | 22 | frame the Prize Hall door; outside the PrizeWalk band |
| Tunnel pilasters (2) | (85,109) (115,109) | 3 | 16 | the pinch |

## 6. Stations and reserved slots

Two generators replace the hand-placed loops. Footprints are unchanged (`VenueLayout.footprints`).

- **arc** `{ c = {x,z}, r, psi = {...} }`: each slot sits at `c - r * (sin psi, cos psi)` with `yaw = psi`, so every front faces the centre `c`. Two neighbours of width `w` with front reach `f` are clear when the angle step is at least `2 * atan((w/2) / (r - f))`. Each arc below is checked against that rule.
- **row** `{ start = {x,z}, step = {dx,dz}, count, yaw }`: slot n sits at `start + (n-1) * step`.

```lua
-- name prefix, gameType, zone, generator, (wave for reserved)
Snake          = arc { c = {75,80},   r = 18, psi = { 15, 45, 75 } },               -- EntrancePlaza; faces the tunnel mouth
MountainRacers = arc { c = {113,82},  r = 60, psi = { -98.8, -81.2 } },             -- Raceway fan, stations 1-2 (step 17.6: 18.4)
Reserved_MountainRacers (3, 4, wave "racer") = arc { c = {113,82}, r = 60, psi = { -116.4, -63.6 } },
SnackDrop      = arc { c = {0,-146},  r = 24, psi = { -5, 16.6, 38.2 } },           -- RetroCorner, round the hanging CRT cluster (r 24, step 21.6: 9.0)
Reserved_TowerStack (1b) = arc { c = {0,-146}, r = 24, psi = { 59.8, 81.4, 103 } },
BrickBuddies   = arc { c = {194,-144}, r = 26, psi = { -22.8, -45, -67.2 } },        -- PartyRoom (step 22.2: 10.0)
Reserved_ShuffleSlide (1b) = row { start = {165,-171.5}, step = {0,9}, count = 3, yaw = 90 },   -- a bank along the west wall, facing east
RunEscape      = arc { c = {197,-58}, r = 32, psi = { -75, -90, -105 } },            -- VideoAlley, facing the light-lock
Reserved_MoleMallet (1)    = row { start = {199,-90}, step = {0,8}, count = 3, yaw = 45 },  -- north arm chevron
Reserved_TargetGallery (1) = row { start = {199,-40}, step = {0,8}, count = 3, yaw = 135 }, -- south arm chevron
BasketToss     = row { start = {-31,-98}, step = {0,10.4}, count = 3, yaw = 60 },    -- SportsCourt, sawtooth on the west wall (9.0 across the lanes)
SpellVolley    = row { start = {-6,-99},   step = {0,12.7}, count = 3, yaw = 45 },   -- herringbone (9.0 across the lanes)
Reserved_BottleSplash (1b) = row { start = {-36,-44}, step = {0,10}, count = 2, yaw = 120 },
Reserved_RampRoll (1)      = row { start = {29.27,26.73}, step = {-4.95,-4.95}, count = 6, yaw = 135 }, -- lanes face the SW loop leg
Reserved_Claw (claw)       = arc { c = {4,74}, r = 24, psi = { -60, -36, -12, 12, 36, 60 }, y = 1.2 }, -- PrizeHall ring round the wheels
-- Checkers, Mancala, FourInRow: unchanged (three rugs of three in the Board Café, today's code)
```

Resolved coordinates (x, z, yaw), rounded to 3 places as `r3` does:

| Slot | 1 | 2 | 3 |
|---|---|---|---|
| Snake | 70.341, 62.613, 15 | 62.272, 67.272, 45 | 57.613, 75.341, 75 |
| MountainRacers | 172.294, 91.179, -98.8 | 172.294, 72.821, -81.2 | |
| Reserved racers 3, 4 | 166.743, 108.678, -116.4 | 166.743, 55.322, -63.6 | |
| SnackDrop | 2.092, -169.909, -5 | -6.857, -169, 16.6 | -14.842, -164.861, 38.2 |
| TowerStack | -20.743, -158.072, 59.8 | -23.73, -149.589, 81.4 | -23.385, -140.601, 103 |
| BrickBuddies | 204.075, -167.968, -22.8 | 212.385, -162.385, -45 | 217.968, -154.075, -67.2 |
| ShuffleSlide | 165, -171.5, 90 | 165, -162.5, 90 | 165, -153.5, 90 |
| RunEscape | 227.910, -66.282, -75 | 229, -58, -90 | 227.910, -49.718, -105 |
| MoleMallet | 199, -90, 45 | 199, -82, 45 | 199, -74, 45 |
| TargetGallery | 199, -40, 135 | 199, -32, 135 | 199, -24, 135 |
| BasketToss | -31, -98, 60 | -31, -87.6, 60 | -31, -77.2, 60 |
| SpellVolley | -6, -99, 45 | -6, -86.3, 45 | -6, -73.6, 45 |
| BottleSplash | -36, -44, 120 | -36, -34, 120 | |
| RampRoll 1-3 | 29.27, 26.73, 135 | 24.32, 21.78, 135 | 19.37, 16.83, 135 |
| RampRoll 4-6 | 14.42, 11.88, 135 | 9.47, 6.93, 135 | 4.52, 1.98, 135 |
| Claw 1-3 (y 1.2) | 24.785, 62, -60 | 18.107, 54.584, -36 | 8.990, 50.524, -12 |
| Claw 4-6 (y 1.2) | -0.990, 50.524, 12 | -10.107, 54.584, 36 | -16.785, 62, 60 |

Counts: 29 stations; reserved 12 Wave 1 (RampRoll 6, MoleMallet 3, TargetGallery 3), 8 Wave 1b (TowerStack 3, BottleSplash 2, ShuffleSlide 3), 2 racers, 6 claws. All as before.

**Arc spacing checks.** Snake: step 30, needs 28.3 (r 18, f 7, w 5). Racers: step 17.6, needs 17.4 (r 60, f 7.5, w 16; the pitch is 18.4). Retro: step 21.6, needs 20.4 (r 24, f 7, w 5; the pitch is 9.0). BrickBuddies: step 22.2, needs 20.9 (r 26, f 7, w 7; the pitch is 10.0). RunEscape: step 15, needs 11.4. Claws: step 24, needs 22.6 (r 24, f 4, w 8). **Row checks:** BasketToss is 9.0 apart across its 6-wide lane; SpellVolley 9.0 across 6; BottleSplash 8.7 across 5; RampRoll 7.0 across 6; Video arms 5.66 across 5; ShuffleSlide 9.0 across 6 (3 clear).

## 7. The arena rotunda

```lua
arena = {
	focus = { x = 100, y = -4, z = -58 },
	rim = { {76,-114}, {124,-114}, {156,-82}, {156,-34}, {124,-2}, {76,-2}, {44,-34}, {44,-82} }, -- apothem 56, y 0
	pit = { {86,-90}, {114,-90}, {132,-72}, {132,-44}, {114,-26}, {86,-26}, {68,-44}, {68,-72} },  -- apothem 32, y -4
	pitY = -4, rimY = 0, tierCount = 3, tierRise = 4 / 3, tierDepth = 8,
	stageDeck = { {76,-114}, {124,-114}, {140,-98}, {140,-90}, {60,-90}, {60,-98} }, stageY = 2,
	thrust = { x0 = 75, x1 = 125, z0 = -90, z1 = -69 }, -- VR3: was x 90..110, z -90..-66; its back corners sit on the wing stairs
	mouth = { x0 = 86, x1 = 114, z = -2, rampRun = 24 },        -- 1:6 from y 0 down to the pit's S flat
	balconyY = 16, -- deck top; rail top 18.5; open over the NW, N and NE sides (stage and screen)
	balcony = { {43,-81.61}, {43,-34.39}, {76.39,-1}, {123.61,-1}, {157,-34.39}, {157,-81.61},
	            {148,-77.88}, {148,-38.12}, {119.88,-10}, {80.12,-10}, {52,-38.12}, {52,-77.88} }, -- apothem 48..57
	bridge = { x0 = 76, x1 = 124, z0 = -10, z1 = -1 },          -- the balcony's S side, over the mouth
	balconyRamps = { -- 10 wide on apothem 62, 1:4, open underneath with glass sides
		West = { { 38, 0, -82 }, { 38, 12.62, -31.51 }, { 47.55, 16, -21.96 } },
		East = { { 162, 0, -82 }, { 162, 12.62, -31.51 }, { 152.45, 16, -21.96 } },
	},
	tierSectors = {
		West      = { {44,-82}, {68,-72}, {68,-44}, {44,-34} },
		East      = { {156,-82}, {132,-72}, {132,-44}, {156,-34} },
		SouthWest = { {44,-34}, {68,-44}, {86,-26}, {86,-2}, {76,-2} },
		SouthEast = { {156,-34}, {132,-44}, {114,-26}, {114,-2}, {124,-2} },
		WingWest  = { {44,-82}, {60,-98}, {60,-90}, {86,-90}, {68,-72} }, -- wing stairs up to the deck
		WingEast  = { {156,-82}, {140,-98}, {140,-90}, {114,-90}, {132,-72} },
	},
	markClearRadius = 8,
	dome = { y0 = 56, y1 = 72, ringApothem = 54 },
	columns = "section 5, dome columns",
}
```

- **Pit** 64 x 64 (was 72 x 62), an octagon. The thrust (VR3) reaches from the deck's front edge (z -90) to z -69 and is 50 wide (x 75..125); the pad ring (22 wide, z -57..-35) is 12 clear of it.
- **Tiers** run 8 deep on all sides except the stage (north) and the mouth. The west, east and diagonal tiers sit at y -2.67, -1.33 and 0.
- **Rotunda vs loop:** the rim is at apothem 56, the ramps at 57..67 and the loop's inner edge at 68.

**Crowd spots** (36, `CrowdSpot_01..36`, numbered in this order):
- West: tier t at x = 68 - (t - 0.5) * 8 (64, 56, 48) for z -70, -62, -54, -46. East: x mirrored (200 - x).
- South (on the SW and SE diagonals): tier t on the line v = 112 - (t - 0.5) * 8 * sqrt 2, at u = 32 and 52. SE is mirrored.

| Tier | SW spots | SE spots | y |
|---|---|---|---|
| 1 | (69.172,-37.172) (79.172,-27.172) | (130.828,-37.172) (120.828,-27.172) | -2.667 |
| 2 | (63.515,-31.515) (73.515,-21.515) | (136.485,-31.515) (126.485,-21.515) | -1.333 |
| 3 | (57.858,-25.858) (67.858,-15.858) | (142.142,-25.858) (132.142,-15.858) | 0 |

Every spot is inside the rim, outside the pit and outside the mouth (the nearest is 6.8 from the mouth wall).

## 8. Hooks

| Hook | v1 redesign | **v2** |
|---|---|---|
| `Podium.PromptAnchor` | (100, 3.2, 12) | **(118, 3.2, 6)**, yaw 0: the mouth's east jamb, on the apron between the rim and the loop, off the spawn axis so it blocks neither the mouth nor the AisleSouth shot |
| Stage marks | (93,2,-74) (107,2,-74) | **(79,2,-77) (121,2,-77)**, 42 apart (VR3: 3x the 14 before; Daniel) |
| `Screen.Display` | (100,34,-114) 44 x 24 yaw 0 | unchanged |
| Scoreboard mirror | (100,53,-55) | **(100,53,-58)**, 24 x 14, 4 faces |
| Ribbons | W (44,14,-55), E (156,14,-55), S (100,14,-1), 60 wide | **W (52,14,-58), E (148,14,-58), S (100,14,-10), 40 wide** (the balcony's inner faces) |
| `ChallengePad` | (100,-4,-46), ring 14, marks (97 / 103, -4, -46) | centre unchanged; **ring 22, marks (91 / 109, -4, -46)**, 18 apart (VR3: 3x the 6 before) |
| Tunnel | (100,0,-150) (100,-3,-130) (100,2,-104) | **(100,0,-156)** (100,-3,-134) (100,2,-104) |
| NextUpMarks | (93,2,-100) (107,2,-100) | **(79,2,-100) (121,2,-100)** (VR3: straight behind the new marks) |
| Wide | (100,22,-1) | **(100,22,-6)**, the bridge centre |
| StageFront, PadSide, Reverse, Crane, Overhead | | unchanged |
| Shoulder1 / Shoulder2 | (91,-1.5,-41) look (104,-2.5,-47) / (109,-1.5,-41) look (96,-2.5,-47) | **(85,-1.5,-41) look (110,-2.5,-47) / (115,-1.5,-41) look (90,-2.5,-47)** (VR3: still 6 behind and 5 toward the audience of each pad mark) |
| BalconyWest / East | (44,20,-60) / (156,20,-60) | **(48,20,-58) / (152,20,-58)**, look (100,2,-74) |
| AisleSouth | (100,5,28) | unchanged; it now looks under the bridge and through the mouth with nothing in the way |

## 9. Gates, landmarks and focal points

```lua
gates = {
	Arcade     = { x = 100, z = 130, width = 72 },   -- tunnel lip; the pinch at z 109 is 30
	PrizeHall  = { x = 12,  z = 130, width = 40 },
	PrizeEast  = { x = 70,  z = 94,  width = 18 },   -- gold door, on the 45-degree storefront
	DoorA      = { x = -40, z = 94,  width = 14 },
	DoorB      = { x = -40, z = -58, width = 12 },
	FoodCourt  = { x = -85, z = 130, width = 40 },
	BoardCafe  = { x = -185, z = 130, width = 40 },
	Photo      = { x = 214, z = 130, width = 24 },
	ShowLounge = { x = -96, z = 6,   width = 24 },   -- moved from (-85,10): the food court's north edge is now z 6
	JamRooms   = { x = -170, z = -90, width = 12 },
	RetroArch  = { x = 26,  z = -132, width = 16 },
	PartyArch  = { x = 164, z = -132, width = 14 },
	VideoLock  = { x = 192, z = -58, width = 12 },
	VideoSouth = { x = 214, z = 38,  width = 12 },
},
landmarks = {
	Joystick = { x = 124, z = 60 },       -- peeks through the right side of the pinch from spawn
	TicketMascot = { x = 118, z = 80 },   -- inside the RaceApron island
	PrizeWheels = { x = 4, z = 74 },      -- centre of the claw ring
	CRTCluster = { x = 0, y = 10, z = -146 }, -- hangs y 7..13, no floor footprint (regulars' legs stay clear); the centre of the Retro arc
	RacewayGantry = { x = 172, y = 17, z = 82 },
	DomeRing = { x = 100, y = 64, z = -58 },
	SkyTower = { x = -78, z = -150 },
},
```

**What closes each view** (a lit feature at the end of every straight run, on the outside of each 45-degree turn):

| Run | Looking | Closed by |
|---|---|---|
| Entrance axis | north | the stage, the main screen, the dome ring |
| Loop S flat, westbound | west | the Ramp Roll lane marquees (the bank faces the SW leg) |
| Loop SW leg, NW-bound | NW | the Sports Court hoop sawtooth and the Door B portal |
| Loop W flat, northbound | north | the **Retro arch** sign at (26,-132) |
| Loop NW leg, NE-bound | NE | the CHAMPIONS wall |
| Loop N flat, eastbound | east | the Party Room's glowing glass face |
| Loop NE leg, SE-bound | SE | the Video Alley neon over the light-lock |
| Loop E flat, southbound | south | the Raceway start gantry |
| Loop SE leg, SW-bound | SW | the plaza, the tunnel's inner marquee (the way out) and the gold door |
| RetroWalk | NW | the CRT cluster |
| PartyWalk | NE | BrickBuddies_2 and the glowing back wall |
| VideoDoor | east | RunEscape_2, head-on |
| PrizeWalk | west | the gold door, then the wheels and the prize counter |
| RaceApron | east | the four rigs |
| DoorB | west | the Show Lounge proscenium |

## 10. Zone grades

The grade list is the zone polygons in this order (the last match wins): Lobby `neutral`, BoardCafe `warm`, FoodCourt `warm`, ShowLounge `dimPurple`, JamRooms `pinkCyan`, BackHall `none`, SkyClimb `coolGreen`, Arcade `dark`, EntranceTunnel `magenta`, Raceway `racingBlue`, PrizeHall `darkWarm`, PhotoRest `darkPink` (dimmed with the Prize Hall, 2026-11-02; it is inside the dark look and has no tint of its own), SportsCourt `cyan`, VideoAlley `blackLight`, RetroCorner `sunYellow`, PartyRoom `orange`, Backstage `dim`, MogArena `keySpots`. The plaza has no entry, so it stays `dark`. Nothing is excluded from the dark look any more (`arcadeExclude` is empty): since Daniel's decision of 2026-11-02 the Prize Hall is dimmed to match the arcade, and its **polygon** is a tinted room of the look (`arcadeRooms.PrizeHall`: ambient (88, 58, 82) at brightness 1.4 against the Arcade's (62, 52, 92) at 1.3; `Config.ArcadeLook.Rooms`).

**VR8 (2026-11-03): every graded zone has its tint.** `Config.ArcadeLook.RoomTints` has one entry for each zone whose grade has a look of its own, built from palette tokens at the Arcade's dark violet and stated in decibel-free numbers (ambient colour, brightness): EntranceTunnel (magenta, 1.3), Raceway (racingBlue, a hint of cyan light, 1.3), PrizeHall (darkWarm, 1.4), SportsCourt (cyan, the brightest of the night family, 1.5), RetroCorner (sunYellow, cosy, 1.2), PartyRoom (orange, 1.4), VideoAlley (blackLight, near black, 1.0), Backstage (dim, 1.1), MogArena (keySpots, 1.15; the show-mode dim does the rest), ShowLounge (dimPurple, 1.15), JamRooms (pinkCyan, 1.2), SkyClimb (coolGreen night, 1.4), and the daylight pair BoardCafe and FoodCourt (warm, bright, 1.8, under the Lobby's own 2.0). Not tinted, on purpose: the Lobby (`neutral`: the venue's own bright lighting, the approved "bright mall at dusk"), the Back Hall (`none`), the plaza and the plain Arcade (`dark`), and the photo corner (`darkPink`: dimmed with the Prize Hall, no tint of its own). The Prize Hall at 1.4 against the Arcade's 1.3 is unchanged. `ArcadeLook.state` makes a tinted room count as inside the look even outside the Arcade's box, so the west wing and the cafe get their grade; the fade is the same one second with the same 3-stud hysteresis everywhere, so a doorway is one fade between two tints. `arcadelook.spec` checks the zone map against the tints (every graded zone has one, every night room is dark and at most 1.5, the daylight rooms are warm and brighter than the Arcade, nothing overlaps) and the rehearsal's `living` phase stands in each room and reads the brightness back (`zone_grades`).

## 11. Walk times (walk 16, sprint 26)

Paths are straight lines through the listed points. Every segment was checked to stay on the floor: no wall, footprint or column is in the way.

```lua
walk = { tolerance = 1, targets = {
	{ name = "Snake",       gameType = "Snake", via = { "Arcade" },                    seconds = 6 },  -- 105.1 studs, 6.6 s
	{ name = "ArenaMouth",  at = {100,6},       via = { "Arcade" },                    seconds = 10 }, -- 164.0, 10.3 s
	{ name = "BoardCafe",   at = {-185,130},    via = {},                              seconds = 18 }, -- 287.8, 18.0 s
	{ name = "ShowLounge",  at = {-96,6},       via = { "FoodCourt" },                 seconds = 19 }, -- 313.8, 19.6 s
	{ name = "JamRooms",    at = {-170,-90},    via = { "FoodCourt", "ShowLounge" },   seconds = 27, sprintSeconds = 17 }, -- 435.0, 27.2 s / 16.7 s
	{ name = "PrizeWheels", at = {4,74},        via = { "Arcade", {100,94}, "PrizeEast" }, seconds = 11 }, -- 175.0, 10.9 s
	{ name = "Raceway",     gameType = "MountainRacers", via = { "Arcade", {115,109} }, seconds = 8 }, -- 121.0, 7.6 s
	{ name = "SportsCourt", gameType = "BasketToss", via = { "Arcade", {100,40}, {56,6}, {24,-26}, {24,-58} }, seconds = 19 }, -- 312.1, 19.5 s
	{ name = "VideoAlley",  gameType = "RunEscape", via = { "Arcade", {115,109}, {150,30}, {176,-26}, {176,-58}, {214,-58} }, seconds = 18 }, -- 293.8, 18.4 s
	{ name = "RetroCorner", gameType = "SnackDrop", via = { "Arcade", {100,40}, {56,6}, {24,-26}, {24,-90}, {46,-112}, {12,-146} }, seconds = 25, sprintSeconds = 16 }, -- 395.5, 24.7 s / 15.2 s
	{ name = "PartyRoom",   gameType = "BrickBuddies", via = { "Arcade", {115,109}, {150,30}, {176,-26}, {176,-90}, {149,-117}, "PartyArch" }, seconds = 25, sprintSeconds = 15 }, -- 389.4, 24.3 s / 15.0 s
} },
```

| Destination | v1 redesign | **v2** | Rule |
|---|---|---|---|
| Snake (first solo cabinet) | 6 s | **6.6 s** | 15 s or less (ONB1) |
| Arena mouth | 10 s | **10.3 s** | main zone, 20 or less |
| Board Café | 18 s | **18.0 s** | main |
| Show Lounge | 19 s | **19.6 s** | main |
| Jam Rooms (worst case) | 27 s / 17 s | **27.2 s / 16.7 s** | every zone 28 or less |
| Prize wheels | (not listed) | 10.9 s | main |
| Racers | (about 4 s) | 7.6 s | main |
| Sports Court | (about 20 s) | 19.5 s | main |
| Video Alley | (about 19 s) | 18.4 s | main |
| Retro Corner | (about 27 s) | 24.7 s / 15.2 s (the density pass moved the bank 12 studs nearer; the target is now 25) | alcove, 28 or less |
| Party Room | (about 28 s) | 24.3 s / 15.0 s | alcove, 28 or less |

All four existing targets stay inside the spec's 1 s tolerance with the targets unchanged. The racers are 4 s further away because they moved off the entrance into the Raceway.

## 12. Sightlines (eye height 5)

| From | Line | Check |
|---|---|---|
| Spawn (100,5,170) to the main-screen centre (100,34,-114) | slope 0.102 | y 9.1 at the tunnel lip (lintel 18); 11.2 at the pinch (16); 20.5 over the S loop (soffit 32); 22.5 at the bridge's outer edge and 23.4 at its inner edge (rail 18.5). **Clear** |
| Spawn to the screen top (y 46) | | 13.8 at the pinch (16), so the whole top edge shows |
| Spawn to the screen bottom (y 22) | | the bridge rail hides it below y 27.4, so **77% of the screen** shows from spawn, framed by the pinch like a keyhole |
| Spawn to the scoreboard (y 46..60) | | the pinch lintel cuts it at y 56.2, so 73% shows; it shows in full from the tunnel mouth |
| Spawn to the joystick (124,60) | 12.3 degrees right | crosses the pinch at x 113.3, inside the 85..115 opening: it **peeks** past the right pilaster |
| Tunnel mouth (100,109) | | Snake arc 41 degrees left; gold door 63 degrees left; joystick 26 degrees right; stage straight ahead; the racers appear 65-77 degrees right as you step out (the reveal) |
| Tunnel mouth to MountainRacers_1 / _2 | | crosses the colonnade (u = 236) at (135.1,100.9) and (152.8,83.2), at least 10.0 from any column. **Clear** |
| Any loop leg | | the rim rail is 3.5 and the ramps are glass over open undersides, so the bowl and its ribbons show from every leg |
| Door A, eastbound | | the PrizeWalk through the hall: the counter, the wheels 20 off the line, then the gold door frames the plaza |

## 13. Hand checks: footprints vs aisles, walls and each other

Margins are the nearest gap in studs; 0 would be touching, and overlap means a negative gap. Every check passes. The tightest are marked **tight**.

| Cluster | Nearest aisle edge | Gap | Zone wall | Gap |
|---|---|---|---|---|
| Snake arc | PrizeWalk z 88 (S3 front z 79.57); axis x 90 (S1 front x 74.57) | 8.4; 15.4 | plaza NW diagonal (S3 back corner) | 1.27 **tight** |
| Racer fan | RaceApron (Reserved_MountainRacers_4) | 5.5 | the facade z 130 (rig 3) | 13.3 |
| Ramp Roll lanes | loop SW outer edge v 38.69 (lanes v 28) | 7.6 (standing room facing the loop) | court z 44 (z 41.58) | 2.4 |
| SpellVolley | DoorB z -63 (table 3 at -64.08) | 1.08 **tight** | court NE chamfer v 106 (table 1 at 104.24) | 1.24 |
| BasketToss | DoorB z -63 (hoop 3 at -65.15) | 2.15 | west wall x -40 (-39.0) | 1.0 |
| BottleSplash | DoorB z -53 (-49.67) | 3.33 | west wall (-38.98) | 1.02 |
| Retro arc | RetroWalk end cap (SnackDrop_1) | 12.6 | north shell z -176 (SnackDrop_1); Retro west wall (TowerStack_2) | 3.9 **tight**; 13.9 |
| BrickBuddies | PartyWalk end cap (BrickBuddies_1) | 4.2 | the NE chamfer (BrickBuddies_2) | 3.1 |
| ShuffleSlide | PartyWalk band (ShuffleSlide_3's front corner) | 1.7 **tight** | west wall x 156 (157) | 1.0 |
| RunEscape arc | VideoDoor and spine x 219 (fronts 220.5 / 222) | 1.5 | east wall x 232 (back 231) | 1.0 |
| MoleMallet arm | spine x 209 (205.72); light-lock baffle z -64 (-67.28) | 3.28; 3.28 | NW chamfer | 12.7 |
| TargetGallery arm | baffle z -52 (-46.72) | 5.28 | west wall x 192 (195.82) | 3.82 |
| Claw ring | PrizeWalk z 88 (67.46) | 20.5 | north wall z 44 (45.78) | 1.78 |
| Podium (4 x 4 at (118,6)) | axis x 110; loop z 10 | 6; 2 | rim | 4 |
| Joystick r 6 / mascot r 4 | RaceApron | 9 / 5.2 | | |
| Gold-door pilasters | PrizeWalk band | 0.25 **tight** (deliberate: they frame the band) | | |

**Slots against each other:** the smallest gaps are the racing rigs (0.25 at the front corners of the fan), the claws (0.49 at the fronts), the BrickBuddies (0.45 at the fronts), the Video arms (0.66) and the Ramp Roll lanes (1.0). All other gaps are larger.

## 14. Changes needed in code (for the main session; not done here)

**`src/shared/VenueLayout.luau`**
1. Add polygon helpers: `inPolygon(poly, x, z)` (ray cast, boundary-inclusive), `polygonBox`, `polygonArea` and `isSimple`. Keep `inRect` for `"current"`.
2. Zones become polygons. Add `floorY` per zone (default 0; PrizeHall 1.2) and the `shell` polygon. `bounds` stays as the box.
3. `slotInside(layout, slot, poly)` uses `inPolygon` on the 4 corners. Rename `slotOverlapsRect` to `slotOverlapsPolygon`; the convex SAT already handles rotated rectangles.
4. Replace `aisleRects` with `aislePolygons`: each leg as an oriented rectangle with square caps, returned as `{ name, aisle, corners }`.
5. `aisleNodes`:
   - drop the `"aisle legs must run along x or z"` assert;
   - the junction test becomes "the point lies on the segment" (cross product within 1e-6 times the length, and the dot product strictly inside);
   - add an assert that every turn is a multiple of 45 degrees.
   Leg cutting is unchanged.
6. Add a `roomEnds` list beside `doors`.
7. Add the `arc` and `row` generators (section 6) in `buildRedesign`. They replace the hand loops; the café rugs stay as they are.
8. Arena, hooks, gates, landmarks, focal points and grades as in sections 7-10. `gradeAt` uses `inPolygon`. `arenaFocus` moves to z -58.
9. Make `arcadeBounds` the Arcade polygon's box (Config keeps a rectangle). `arcadeExclude` becomes `{ zones.PrizeHall }` as a polygon, see the next item.
10. `walk.targets[].via` takes gate names or `{ x, z }` points.

**`src/shared/ArcadeLook.luau`:** accept polygon `Exclude` entries, with `Margin` applied as an inset along the edge normal. Today the code is rectangle-only. Without this the Prize Hall's box (x -40..85) would turn the tunnel and the plaza's NW corner bright.

**`RegularService` / `RegularRules`:** no change. All nodes are on floors of 1.2 or lower, and the blockcast spans y 1.5..5.5. The longer graph (about 70 nodes) is still pairwise in `buildGraph`, about 2,400 pair checks once at start.

**`Venue` builder (VR1):** build floors from the convex pieces of each polygon (a Part plus a WedgePart pair per 45-degree chamfer), and walls as one rotated Part per segment with gaps at the openings. This adds about 150 parts, inside the 300-part shell budget.

**`tests/specs/venuelayout.spec.luau`**

| Lines (today) | Change |
|---|---|
| 77-97 | Zones are polygons: at least 3 points, simple, positive area, every vertex inside `shell`. The zone count is 19. The inside-the-Arcade list gains `EntranceTunnel` and `Raceway` (all vertices in the Arcade polygon). The Arcade's box is 280 x 330. The spawn is in the Lobby polygon. `arcadeBounds` equals the Arcade box |
| new | No two zone polygons overlap (2-stud grid sample), except the Arcade parent and its children |
| 99-113 | Widths are at least 10 and from {10, 12, 16, 20}; the loop is 16. The loop is an 8-point octagon with every turn 45 degrees, flats on x 24 and 176 and z 18 and -134, centred on (100, -58). New: every turn of every aisle is a multiple of 45 degrees, and every junction lies exactly on the other line |
| 115-122 | `aislePolygons` corners are inside `shell` |
| 137 | The message reads "the loop's sides are 64 and 62"; the longest leg is still in (30, 52] |
| 141-148 | `walkable` uses `inPolygon` over the aisle polygons |
| 172-191 | A degree-1 node is fine if it is a door or a `roomEnd`. Each `roomEnd` is inside RetroCorner, PartyRoom or VideoAlley |
| 240 | `s.cf.y == floorY(zone)` instead of 0 |
| 243-251 | Containment is polygon-based; the overlap is against aisle polygons |
| 272-279 | Claws: in the PrizeHall, 8 x 8, 24 (within 0.01) from `landmarks.PrizeWheels`, facing it (within 0.5 degrees), y 1.2. The "north wall" check goes |
| 285-319 | `via` points; the targets of section 11; the "every zone within 28 s" and "main zones within 20 s" checks (main: Snake, ArenaMouth, BoardCafe, ShowLounge, PrizeWheels, Raceway, SportsCourt, VideoAlley) |
| 337-340 | The podium is at (118, 3.2, 6), yaw 0 |
| 346 | The thrust starts at the deck's front (the deck polygon's max z, -90) and ends inside the pit (z1 at most the pit's max z) |
| 361, 366 | The pad is inside the pit polygon; the mouth is x 86..114 |
| 378 | Every crowd spot is inside the rim polygon, outside the pit polygon and outside the mouth ramp |
| 393-394 | Wide is at (100, 22, -6) on the bridge; Crane is over the pit polygon |
| 401-405 | The tunnel's end and the next-up marks are inside the stage-deck polygon |
| 406-410 | The rim is inside the MogArena polygon. "Clears the loop": rim apothem 56 + 12 is at most the loop's inner apothem 68 |
| 418 | The "no zone" point becomes (-238, -198), outside the shell's cut corner (today's (-240, 20) now lies on the Show Lounge's edge) |
| 421-431 | ArcadeLook: bright at (0, 70); the step test moves to the gold door: dark at (76, 94), bright at (64, 94) |
| new | The sightline math of section 12: the spawn-to-screen line clears the lip (18), the pinch (16), the soffit (32) and the rail (18.5) |

## 15. The density pass (2026-11-02): pack and shrink

Daniel's note on the grey blockout: *machines should pack more densely, like a real arcade, without compromising gameplay.* He chose "Pack and shrink". Layout data only; the arena, its hooks, the loop, the aisle widths, the entrance, the west wing, every footprint and every front clearance are as they were. 29 stations and 28 reserved slots keep their names and games.

**Banks.** Every cluster is now about 9 studs centre to centre for 5-wide cabinets (10 for the 7-wide BrickBuddies, 18 for the 16-wide racing rigs), with the same generators:

| Cluster | Before | After | How |
|---|---|---|---|
| Snake (plaza) | 9.3 | 9.3 | unchanged |
| Racers, 4 rigs (Raceway) | 19.4 | 18.4 | r 56 -> 60, step 17.6 degrees, centre (113,82); the fan needs r 60 so the 16-wide rigs do not meet at the front |
| SnackDrop + TowerStack, 6 (Retro) | 9.0 | 9.0 | r 26 -> 24, centre moved south 12 to (0,-146) |
| BrickBuddies, 3 (Party) | 13.0 | 10.0 | r 30 -> 26, centre (194,-144) |
| ShuffleSlide, 3 (Party) | 14.1 | 9.0 | a bank along the west wall facing east, not an echelon |
| BasketToss, 3 (Sports) | 14.0 | 10.4 in z (9.0 across the lanes) | |
| SpellVolley, 3 (Sports) | 17.0 | 12.7 in z (9.0 across the lanes) | |
| BottleSplash, 2 | 10.0 | 10.0 | unchanged |
| RunEscape 8.35, Mole and Target 8.0, Ramp Roll 7.0, Claw 10.0 | | | already as packed as their footprints allow |

**Shrink.** The Arcade's north wall moved from z -200 to -176 and its east wall from x 240 to 232 (the NE chamfer is now 26 instead of 30). The shell, the Arcade, Retro Corner, Backstage, Party Room, Photo and Rest and the Video Alley follow it; the Sky Climb gets a short east wall for the 24 studs the Arcade no longer covers. The Lobby, the west wing, the Prize Hall, the Sports Court (bounded by the west wing and the loop), the plaza and the Raceway (bounded by the facade and the plaza) are unchanged.

| Measure | Before | After |
|---|---|---|
| Arcade polygon | 91,950 | 82,894 (-9.8%) |
| Arcade floor per slot (48 slots) | 1,916 | 1,727 |
| Rooms that hold slots, per slot (the nine rooms) | 1,033 | 922 |
| Retro Corner / Party Room / Video Alley / Photo and Rest / Backstage | 6,520 / 5,468 / 7,104 / 4,472 / 5,500 | 4,504 / 3,324 / 5,904 / 3,736 / 2,812 |
| Whole shell | 185,900 | 176,844 |

The venue box is still 480 x 390 (the lobby and the west wing set it); the Arcade box is 272 x 306 (was 280 x 330).

**Spec numbers changed on purpose** (`tests/specs/venuelayout.spec.luau`): the Arcade box 272 x 306; the resolved coordinates of MountainRacers_1, _2, Reserved_MountainRacers_3, _4, SnackDrop_1, Reserved_TowerStack_3, BrickBuddies_3, Reserved_ShuffleSlide_3, BasketToss_3 and SpellVolley_2; the Retro Corner walk target 26 -> 25 s (24.7 s measured; the bank is nearer). New checks: bank spacing across the cabinets' width (0.5 to 4.1), the playable pitch limits, no lone reserved slot, and the area ceilings above.

**Not done, on purpose:** the Raceway, the Prize Hall and the Sports Court do not shrink (their walls are the facade, the west wing or the loop); pulling their polygons in would only hand the floor to the Arcade's own floor. The Video Alley's south end (z -10..38) and the Photo nook are still mostly spine and booths; shrinking them needs the spine (x 214) and the Photo door (214,130) to move, which touches the aisles.

## 16. More playable copies (2026-11-02): sections

Daniel: the arcade "hardly feels arcadey". Decision: more playable copies, sectioned like a real arcade. Layout data only, in "redesign" (the live "current" venue keeps its 29 stations). 30 more stations of the four cabinet games, numbered on from the first ones, each in a **section**: a themed area of one game in its room, made of banks. A bank is a wall bank (one row against a wall), an island (two rows back to back, origins 4 studs apart, each facing its aisle) or a ring (the arc round a landmark going on). A row never mixes two games. Footprints, front clearances, the arena, hooks, loop, aisles, entrance, west wing and the 28 reserved slots are unchanged; no reserved footprint was taken. The checks are the old ones (inside the room, off the aisles, no overlap, no wall crossing) and every added cabinet passes them with its whole 7-stud front.

| Section (`layout.sections`) | Game | Room | Added | Banks | Sign hook (x, y, z, width, yaw) |
| --- | --- | --- | --- | --- | --- |
| Snake Square | Snake_4-10 | Entrance Plaza | 7 | wall of 3 on the Prize Hall wall (x 50, z 48.5 to 66.5, facing east); island of 2 + 2 back to back at z 36.5 / 40.5, x 62 and 71 (fronts north and south); the original pod stays on the axis | 66, 20, 40.5, 28, 0 |
| Drop Corner | SnackDrop_4-9 | Retro Corner | 6 | ring of 3 round the CRT cluster (r 24, psi -26.6, -48.2, -69.8, pitch 9.0); wall of 3 on the south wall (z -120.3, x -36 to -18, facing north) | 0, 11, -174.5, 24, 0 |
| Escape Alley | RunEscape_4-13 | Video Alley | 10 | east wall: 3 north (z -107.5 to -89.5) and 5 south (z -39.5 to -3.5), facing west at x 228.3; west wall: 2 (z -12.5, -3.5, x 194.5, facing east), across the spine from the east bank | 214, 11, 4, 18, 0 |
| Buddy Lounge | BrickBuddies_4-7 | Party Room | 4 | wall of 4 on the south glass (z -126.2, x 180 to 210, pitch 10, facing north), just inside the arch | 195, 14, -126, 24, 180 |
| Buddy Nook | BrickBuddies_8-10 | Photo and Rest | 3 | wall of 3 on the east wall (x 229.5, z 50 to 70, pitch 10, facing west) | 231, 11, 65, 24, -90 |

Per game after the pass: Snake 10, SnackDrop 9, RunEscape 13, BrickBuddies 10 (was 3 each); racers 2, Bagel Tennis 3, Hoops 3 and the nine board tables unchanged. 59 stations; 78 slots in the Arcade (with the 28 reserved: 48 before). Raceway, Sports Court and the Board Cafe keep their own games; the Backstage and the Prize Hall hold no cabinets (Backstage is the contestants' tunnel, the Prize Hall keeps its claw slots).

**Checks that moved on purpose.** Walk to the Retro Corner 25 -> 24 s (sprint 16 -> 15; 23.9 s measured: the Drop Corner ring reaches the aisle end), to the Party Room 25 -> 22 s (sprint 15 -> 14; 22.1 s measured: the Lounge bank stands inside the arch). The bank-spacing check now skips the cabinet back to back with another (the other row of an island). The station counts (29 -> 59), the Arcade slot count (48 -> 78) and the pitch limit for RunEscape (9.1) are new. New checks: the sections (unique names, a real room, sign hook inside the room and under its ceiling, the banks' cabinets exist, are one game and one room, are in one section only), every added copy is in a section, the numbers run on without a gap, islands are back to back 4 studs apart, every room with stations holds a bank.

**Not changed:** the first-hint chain (Snake first, then the Challenge Pad: the original Snake pod is still the nearest to the tunnel), the walk targets to the plaza, Raceway, Sports Court and Video Alley (the added cabinets are further from the entrance than the first ones).

## 17. Wayfinding blades for every room (VR4, 2026-11-02)

Every entry of `layout.sections` has a sign hook (section 16); VR4 hangs one double-sided blade on each. The Raceway and the Sports Court have no section (a section is a themed area of added copies of one cabinet game), so they get `layout.roomSigns`: the same entry shape (`name`, `gameType`, `zone`, `sign = { x, y, z, width, yaw }`, `banks = {}`) plus an `accent`. Every entry of both lists now has an `accent`, the identity colour of its blade.

| Blade | Room (ceiling) | Hook (x, y, z, width, yaw) | Accent |
| --- | --- | --- | --- |
| Snake Square | Entrance Plaza (40) | 66, 20, 40.5, 28, 0 | lime |
| Drop Corner | Retro Corner (14) | 0, 11, -174.5, 24, 0 | sun |
| Escape Alley | Video Alley (14) | 214, 11, 4, 30, 0 | purple |
| Buddy Lounge | Party Room (20) | 195, 14, -126, 30, 180 | orange |
| Buddy Nook | Photo and Rest (16) | 231, 11, 65, 24, -90 | orange |
| Raceway (`roomSigns`) | Raceway (24) | 149, 15, 96, 24, -90 | cyan |
| Sports Court (`roomSigns`) | Sports Court (36) | 16, 18, 6, 30, 90 | red |

**The Sports Court sign is not built for now** (`Config.ArcadeSigns.Disabled = { SportsCourt = true }`; its `roomSigns` entry stays and is still checked as data). The Raceway blade hangs over the approach to the rigs, facing the plaza (west), 6 clear of the start gantry's end (x 155) and 5 from the colonnade column at (144, 92); the Sports Court blade hangs at the mouth of the court beside the loop's SW leg, facing the loop. **VR4 follow-up (Daniel: "text on a rectangle, not a sign at an arcade"):** each sign is now a themed arcade sign (`src/shared/ArcadeSignPlan.luau`): its own shape (Snake Square a pill, Drop Corner a clipped-corner ticket with a perforation, Escape Alley an arrow with caution chevrons, Buddy Lounge a stepped theatre arch, Buddy Nook a scalloped awning, Raceway a checker-edged board, Sports Court a ball and a hoop), a marquee bulb border, a dark text plate with glow-stroked neon lettering and a drop shadow, a colour edge light under it, and a pixel icon (a snake and its apple, falling candy blocks, a runner, two figures holding hands, two hearts, a checkered flag with a speed dial, a ball with a hoop). The widths of Escape Alley (18), Buddy Lounge (24), the Raceway (20) and the Sports Court (24) grew to 30, 30, 24 and 30 so the bigger icons leave the name its room; positions and heights are unchanged. A sign is at most 4.6 tall (3.6 under the 14-high ceilings, 5.2 for the awning), its chains (2 or 4) reach the ceiling, its lowest edge is 8 or more above the floor. Spec (`tests/specs/arcadedress.spec.luau`): one blade per entry, a unique name of 12 characters or fewer, an accent from the palette, the hook and both ends of the blade inside the room, a chain of at least 1 under the ceiling.

## 18. The Prize Hall, the photo corner and the ticket mascot (VR5, 2026-11-02)

Built in the staged copy behind `Config.Venue.DressPrizeHall` (`src/shared/PrizeHallPlan.luau` is the placement plan, `src/server/PrizeHallDress.luau` builds it, `tests/specs/prizehall.spec.luau` tests it). Coordinates are layout coordinates; the hall's floor is +1.2 and its ceiling 22.

| Piece | Where | What |
| --- | --- | --- |
| Prize wheel | disc centre (4, 10.6, 74), `layout.landmarks.PrizeWheels` | `Venue.buildPrizeWheel`'s own wheel (Wheel, Pointer, Glow, WheelPromptPart with the "Open / Prize Wheels" prompt, WheelVersion 2), moved here: `Arcade/PrizeHall/PrizeCorner`. The disc faces +z (the lobby door). While staged the model has `CutoverTag = VenueWheel` and no tag; `VenueV2.tagLandmarks` adds the tag at the cutover. The prompt part stands at (4, 3.2, 83.5) on the dais edge. The disc is 9.4 above the floor (13 in the lobby) so the pointer (top 20.7) clears the ceiling of 22 |
| Wheel dressing | round dais r 10, rug r 17, two posts at x -6.8 and 14.8, a back plate and ring, a plinth with "ODDS SHOWN BEFORE EVERY SPIN" and the "Sign" board ("PRIZE WHEELS") | parts; `Sign` is the name the client's VenueWheel writes a Legendary winner on, so it stays in the PrizeCorner model |
| Claw ring | the six `Reserved_Claw_1..6` slots (r 24 round the wheel) | each plate keeps its name and attributes (`Reserved`, `GameType = "Claw"`, `Wave`) and becomes a plain peach platform with one `Bench` on it facing the wheel. No claw prop, no sign |
| Prize counter | three `PrizeCounter` modules in a gentle arc on the west wall, centre (-35, 65), yaw 84 / 90 / 96 | generated mesh (each 9.7 x 13.2 x 8), a "PRIZES" panel on each, hidden colliders |
| Prize shelves | three units on the plaza wall (x 47), z 49.6 / 58.7 / 67.8 | parts: base, back, sides, valance, three boards, 12 boxes / tins / plush shapes each |
| Ticket muncher | (-35.5, 113), facing east, in the south-west pocket | generated `TicketMuncher` mesh (a monster-shaped counting machine) and a "TICKETS" tally board on the wall above it |
| Hall | north wall (z 45) | warm wainscot and a neon trim, the "PRIZE HALL" banner at x -27, five hanging lamps; the hall's walls (north, west, plaza side) and floor are recoloured warm |
| Photo booths | the blockout's PhotoBooth landmarks (202, 115) and (226, 115), curtains toward the spine | generated `PhotoBooth` (7.6 x 11.3 x 7.9), a "PHOTOS" panel each; a hanging "PHOTOS" sign over the door at (214, 124), a "SMILE!" backdrop on the east wall (231, 98), two more benches, two `VendingMachine`s at (193.6, 124) and (193.6, 118.4); the floor is soft pink |
| Ticket mascot | the layout's `TicketMascot` landmark (118, 80), in the RaceApron island of the plaza (not in the Prize Hall) | generated `TicketMascot` 10.8 tall, facing the tunnel mouth (it has a face on both sides), a pink halo on the floor |

The blockout's own boxes for these (Landmark_PrizeWheels, Landmark_PhotoBooth1/2, Landmark_TicketMascot) go invisible; the booths and the mascot keep their collision, the wheel's box stops colliding. Nothing in the game code finds a ticket counter or muncher by name (the "ticket counter" is the HUD), so there were no names to keep for them; the one thing found by tag is the wheel's PrizeCorner. Hints, the plaza, the wheel logic and the economy are unchanged.

## 19. The lobby promenade, the food court and the board cafe (VR6, 2026-11-02)

Built in the staged copy behind `Config.Venue.DressLobby` (`src/shared/LobbyPlan.luau` is the placement plan, `src/server/LobbyDress.luau` builds it, `tests/specs/lobby.spec.luau` tests it, `scripts/studio/lobby-check.luau` prints the Studio numbers). Coordinates are layout coordinates. Each zone's dressing is one Model in its own folder (`Lobby/LobbyDress`, `FoodCourt/FoodCourtDress`, `BoardCafe/BoardCafeDress`). Sub-aesthetics: `lobby` (bright mall at dusk, neon only on the storefront frames), `diner` (red and teal neon, chrome, tile) and `boardCafe` (warm wood, lamps, amber neon); every sign is a neon plate, nothing is cream.

| Piece | Where | What |
| --- | --- | --- |
| Floor | the lobby (480 x 60) | terrazzo recolour with 20-stud grout lines; a 14-wide welcome runner from the spawn (z 176) to the tunnel lip (z 133) with teal edges and five magenta chevrons; a compass inlay under the spawn (the SpawnLocation goes invisible, nothing else about it changes); two promenade lines |
| Storefront gates | the layout's `BoardCafe` (-185), `FoodCourt` (-85), `PrizeHall` (12) and `Photo` (214) gates on the lobby's north wall (z 131) | two Mall Teal posts and a header, a neon tube frame round the opening in the destination's identity colour (cafe amber, diner red, Prize Hall coral, photo magenta); the three rooms each get their own crown: a stepped pediment and lanterns, a red-and-white striped awning with a sawtooth valance, two tall fins and a row of dashes; a navy lightbox sign with the room's pixel icon (dice, soft-serve cone, gift box) and a neon text plate; the photo door is frame only (its PHOTOS sign is VR5's) |
| Thresholds | each gate, and the tunnel lip | a 6-stud floor strip: Mall Teal on the lobby half, the destination's trim on the other half, an LED line in its identity colour between (docs/venue-aesthetic-map.md section 5, rules 1 and 2). The Prize Hall's strip starts at z 134.2, beyond its two risers; the lip's is teal / carpet navy / magenta, under VR4's facade arch (the arch is the lip's frame and canopy, so no prow is added) |
| Blades | over the approach to each gate (x -185, -85, 12; z 150; y 20), faces east and west | BOARD CAFE (stepped crown, amber), FOOD COURT (pill, red), PRIZES (end bars, coral): a navy lightbox, tube frame, the destination's icon and a neon plate on both faces, two chains to the 32-high ceiling |
| Skylights | six, x -190 to 210, z 160, y 31.85 | dusk lavender and peach panels in Mall Teal frames |
| Planters, benches, bins | the promenade | 14 planters (8 `PalmPlanter` palms in terracotta pots, 6 `PalmPlanterB` fan palms in terrazzo boxes; heights 8.4 to 12, 14 different turns), 8 benches against the north wall between the gates, 3 bins; the palms flank the tunnel lip and the spawn's runner and leave x 86 to 114 free |
| Counter | against the food court's east wall, x -49.8 to -45.8, z 43 to 73 | built from parts (the generator made booth seats twice): red vinyl panels with a white stripe, chrome edge, teal top, footrail, napkins, sauces and a soft-serve machine; two collidable end caps close the strip behind it; a back bar with shelves and a mint tile wall; the blockout's `SnackCounter` box stays underneath as the collider |
| Stools | the blockout's `SnackStool1..6` at x -53, z 46.75 to 69.25 | the Seats stay exactly where they are with the `SnackStool` attribute (what the client's `Main.client` finds to open the snack menu), invisible under a chrome-and-red cushion; they now face +x, toward the counter (the blockout had them facing away) |
| SNACK BAR sign | the east wall over the counter, x -41.5, z 58, y 13.6 | a lightbox 18 x 4.6 with a red tube, a teal inner tube and the cone icon |
| Cone | the blockout's landmark spot (-100, 60), seen through the food gate | `SoftServeCone`, 22 tall on a 9.2 pedestal with its own collider, a red neon ring on the floor and a pink light |
| Booths, tables, checker | west wall (x -125, z 76 and 114), the middle of the room | two pairs of `DinerBooth` seats facing across a table, four round tables with stools and sauce, a checker patch of 24 teal tiles on the white floor, pendant lamps |
| Doors | Door A (-40, 94) and the cafe door (-130, 95) | Door A: a coral tube frame on the diner side and a red floor line (the hall's side is coral too, rule 5); the cafe door: an amber frame on the cafe side and a red one on the food court side |
| Cafe | the three rugs under the three rugs of tables | one rug per game (concentric discs, a checker, a ring of pits or a 3 x 3 of discs in the middle so they read apart), each with a pendant lamp and an amber light; the board tables only change colour (wood tops, dark wood legs and chairs, mustard and terracotta cushions) and keep their names, seats and places |
| Cafe props | the north wall, the west wall, the corners | two shelf units of board-game boxes (plain colour faces) with an amber glow, the dice sculpture in the north-west corner (three stacked dice with pips on the faces that look into the room), four `PartyBooth` booths on the west wall, four `CafeTableSet` tables fitted to clear floor, a wood wainscot, the BOARD CAFE window sign on the north wall |

**Budgets (measured in Studio, staged copy):** Lobby 411 parts (500), 8 lights (8); FoodCourt 216 parts, 4 lights; BoardCafe 254 parts (including the nine tables), 5 lights; SurfaceGuis 76 -> 87 of 90 (11 text plates); the whole staged venue 4,049 parts. The food court and the cafe take 250 / 4 and 300 / 5 from the west wing's allowance (`tests/adapters/budgets.json`).

**New ArcadeKit templates** (generate_mesh, each seen from front, back, side and 3/4): `PalmPlanter`, `PalmPlanterB`, `SoftServeCone`, `PartyBooth`, `CafeTableSet`, `DinerBooth`. The first `SoftServeCone` had a floating collar and a loose cherry and was re-rolled; two counter attempts came out as booth seats, so the counter is parts and the second one became `DinerBooth`.

**Blockout fixes found on the way:** `VenueV2.buildRisers` built every riser 90 degrees off (a 40-long bar along z at the Prize Hall's lobby door instead of a 2.5-deep step across it); the part is now `(d, top, w)`. The riser parts of the hall's lobby door and Door A are the hall's plum.

## 20. The west wing's back rooms and the last landmarks (VR7, 2026-11-03)

> **REMOVED (R-0026, 2026-11-18): the Show Lounge (stage, DJ booth, dance floor, couch terrace), the Jam Rooms and the Sky Climb tower are gone from the saved venue and from the code.** A small arcade annex (3 Basket Toss, 2 Bagel Tennis, two benches, a bin; zone `WestAnnex`, `WestAnnexPlan`) stands in the lounge's east half, and the bumper rink (R-0044, `BumperRinkPlan`) fills the Sky Climb atrium. The rows for those rooms in the table below, the DJ, the dancers and the lounge and Jam music describe what was built on 2026-11-03 and no longer exists; the zone polygons stay in the layout (sealed) until a layout version bump. The Back Hall and the landmark stand-ins are unchanged.

Built in the staged copy behind `Config.Venue.DressWestWing` (`src/shared/WestWingPlan.luau` and `SkyClimbPlan.luau` are the placement plans, `src/server/WestWingDress.luau` builds them, `tests/specs/westwing.spec.luau` and `skyclimb.spec.luau` test them, `scripts/studio/westwing-check.luau` prints the Studio numbers and `scripts/studio/skyclimb-test.luau` walks the climb with a scripted character). Coordinates are layout coordinates. Each room's dressing is one Model in its folder (`ShowLounge/ShowLoungeDress`, `JamRooms/JamRoomsDress`, `SkyClimb/SkyClimbDress`, `BackHall/BackHallDress`); the nine landmark stand-ins of other rooms are in `Landmarks/<Zone>Landmarks`. Sub-aesthetics: `showJam` (Show Lounge, Jam Rooms), `skyClimb`, `backHall`; no cream, no Gold.

**One layout change:** the storeroom had no door (`BackHallWalls`, x -118, was solid on all sides). It now has an 8-wide, 9-high opening at (-118, -150) from the Sky Climb atrium.

| Room | What is there |
| --- | --- |
| Show Lounge | the stage (the blockout's deck, x -240..-210, top 4) with velvet drapes, a fan of nine neon rays behind the **DJ booth** (hero mesh, 6.6 tall, facing the room), four speaker stacks, two amps, a keytar on a stand and a lit lip; the **proscenium** (two pillars, a header, a neon tube frame, ten marquee bulbs and the room's name on a neon plate, 36 x 4); two 8-tall PA stacks beside it; the **dance floor** (x -192..-140, z -58..2: a slab, a 4 x 4 grid of violet and plum pads and magenta and purple edges) under a mirror ball; the **couch terrace** (+4: x -80..-41, z -46..-4, three steps, four couches facing the stage, two tables, poufs, a lamp); couches along the north wall and a conversation set in the south-west bay; dark veneers on the pale food court and cafe walls that face the room; two door blades on the north wall (JAM ROOMS, SKY CLIMB). Clear lanes: from door A to the Sky door, the Jam door, Door B and the stage ramp |
| Jam Rooms | a hall (x -189..-151) with a runner, lit edges, waiting couches, a guitar sign (cell icon) and two speakers; three rooms (JAM 1 to 3, each with a doorway, a glass band, a rug, a drum kit, two amps, two speakers, a keytar on a stand, a mic stand, a couch, a pouf and acoustic foam panels) with tube-lettered `JAM n` over each doorway; a thin cyan glow line on the west wall |
| Sky Climb | the 72-high atrium closed by upper wall bands; the tower (shaft r 8.5 with four belts and lime rings, flare, the perch deck r 10 at y 50, a beacon post and the **beacon star**: two crossed planes of lime and pearl bars and a core, with a light); the spiral (below); the plaza disc with a lime ring, chevrons from the south door, a fountain (`WaterFountain` in a basin) at its foot; three clouds and sixteen stars on the walls |
| Back Hall | four shelving units on the west wall, six crate stacks, two ball racks, a roller-shutter look on the north wall, a ceiling pipe, a lane line and one dim stencil sign (`STORE`, tube lettering in Violet Neon, no glow colour) |
| Landmark stand-ins | the Raceway gantry (a pearl beam with a black check), the Sports Court's scoreboard totem with three ball racks, the Video Alley pylon (12 tall: the blockout box was 26 in a 14 room), the Retro Corner's arch sign and its `CRTCluster` with two beanbags, the Party Room's balloon sign with three `BalloonCluster`s south of its glass, the Backstage's CHAMPIONS board with five plaques. The facade band and the arena's screen frame stay as the backing of the lit boards in front of them |

**The climb** (`SkyClimbPlan`, re-anchored from the old `Venue.buildSkyClimb` to `layout.landmarks.SkyTower`): a start pad on the floor south of the tower, then 24 steps (8 along the spiral, 7 out from the tower, 0.8 thick, centre radius 13.5, 50 degrees apart: 3.3 turns, 14 studs between turns) each 2 studs above the last (tops 2 to 48), and the perch deck at 50 with its edge touching the last step. Every step is a Violet or Plum tread with a lime nose and carries `Step = n`. With the engine's jump (JumpHeight 7.2, gravity 196.2, walk 16) a jump 2 up covers 7.97 studs; the widest gap is 1.20 (the start pad to step 1) and the tallest rise 2.0, so the tightest link uses 15% of its reach (the spec allows 50%, and 50% of the jump height as rise). Head room above every step is at least 9.8. A scripted character (`scripts/studio/skyclimb-test.luau`, Client datamodel of a playtest) climbed all 24 steps at the walk speed and stood on the perch deck (foot y 50.25) in 20.8 s. **PathfindingService cannot plan the climb** (4 or 5 of the 23 step-to-step links fail at every agent radius from 0.5 to 2, even with 8 x 7 treads and 1.2-stud gaps), so the perch is not a rehearsal walk target; the scripted climb is its evidence.

**Budgets (Studio, staged copy):** Show Lounge 148 parts and 4 lights (380 / 4), Jam Rooms 137 and 2 (200 / 2), Sky Climb 105 and 2 (210 / 2), Back Hall 42 and 1 (60 / 1): 432 parts and 9 lights of the four rooms' 850 and 9, so with the food court (128 / 4) and the cafe (257 / 5) the west wing's dressing is 817 parts and 18 lights of 1,400 and 18. Landmarks 80 parts. SurfaceGuis 87 -> 90: three plates (the proscenium and the two door blades); every other word is tube lettering from thin Neon parts, a stroke font in the plan. Streamed in at r160: Show Lounge 233,130, a Jam Room 75,846, the Sky Climb floor 246,020, the Back Hall 223,512 (cap 250,000). Placed triangles 915,184 -> 1,018,686.

**New ArcadeKit templates** (generate_mesh, each seen from front, back, side and 3/4; stored with `Tris`, `Stage = MR3`, `Front = -Z`): `DJBooth`, `SpeakerStack`, `Amp`, `Keytar`, `DrumKit`, `LoungeCouch`, `LoungePouf`, `CRTCluster`, `Beanbag`, `BalloonCluster`, `CrateStack`, `ShelvingUnit`, `BallRack`, `CloudPuff`, `WaterFountain`. Rejected rolls are in the VR7 report.
