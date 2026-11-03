# Mesh and material replacement plan (staged venue, after VR6)

Status: **batch 3 BUILT 2026-11-03 with VR7 (15 templates: `DJBooth`, `SpeakerStack`, `Amp`, `Keytar`, `DrumKit`, `LoungeCouch`, `LoungePouf`, `CRTCluster`, `Beanbag`, `BalloonCluster`, `CrateStack`, `ShelvingUnit`, `BallRack`, `CloudPuff`, `WaterFountain`; about 30 rolls; `PartyTable` and `MicStand` were not needed; placed triangles +104,000; docs/venue-layout-v2.md section 20)**; batch 1 BUILT 2026-11-03 in the staged venue (stages 1 to 4: surfaces, stools and bench, diner, board cafe; see the side-session report `meshes1-report.md` and commits "Stage 1" to "Stages 3 and 4" of mesh batch 1; batch 2 triangle cuts built 2026-11-03 (sections 4a to 4d; the other batch 2 items and batch 3 not started); Daniel: DinerTile diamond kept, softer ArcadeCarpet requested and done);** earlier status: **plan only, nothing built; all three batches approved by Daniel on 2026-11-02 (see section 10, Decisions): generate_mesh in Roblox Studio only (no 3D modeler), 3 rolls per asset then parts, triangle cuts only with the feel checks of section 4.** Written 2026-11-03 by agent `meshplan`; **batch 1 revised after Daniel's answers** (the nine board tables and chairs, the diner counter and stools, the cafe table sets and booths, the lobby bench, the carpet / terrazzo / floor materials are all batch 1; VR7's needs are batch 3 and built on top of batch 1) after Daniel's review of the VR6 screenshots: "there are a lot of basic objects that need to be replaced with proper meshes like the bar counter, bar stools, some of the chairs and tables, carpet, and many others."

What this is: an inventory of everything in the staged `Workspace.VenueV2` (inspected in Studio, Edit datamodel, after VR6) that is built from plain Parts but is a recognisable real-world thing or a large visible surface, a prioritised replacement plan, the rules the work follows, per-asset specs with `generate_mesh` / `generate_material` prompt drafts, the build approach, risks, a time estimate and three decisions for Daniel.

Read first (applied): `docs/quality-lessons.md` (rows 9, 10, 11, 12, 17, 24, and the new proposed row at the end of this file), `docs/arcade-redesign.md` sections 3, 5 and 6, `docs/venue-aesthetic-map.md`, `docs/design-review-lens.md`, `docs/agent-coordination.md`, the VR3 to VR6 and signs reports (which assets exist and what was rejected), the memory notes on `generate_mesh` limits.

## 0. The headline findings (what Daniel is seeing)

1. **Every floor in the staged venue is flat grey `SmoothPlastic`.** 232 zone `FloorPiece` wedges (about 218,000 sq studs) and 104 `GroundPiece` wedges (166,000 sq studs) carry a colour and nothing else. The `ArcadeCarpet` MaterialVariant exists in `MaterialService`, but it is applied only by the old venue's `Venue.upgradeArcade`; **no VenueV2 code applies it**. That is why the Arcade, the plaza, the sports court and the raceway read as grey concrete in the screenshots. The lobby is one pale colour with grout lines (the VR6 report already flagged "no terrazzo chips"). Only `MaterialService.ArcadeCarpet` exists; there are no other generated materials (the `AssistantMaterials` folder is empty).
2. **Every wall is a flat slab.** 126 `Wall_*` parts, about 111,000 sq studs of face, plain colour. The entrance tunnel (the first thing a new player walks into) is two flat pink slabs with a grey 3x10x3 box (`Landmark_TunnelTotem`) in front of them.
3. **69 cabinet stools are grey 2.4 x 0.8 x 2.4 slabs** (the stations' `Seat` parts: Snake 10, Brick Buddies 20, Run Escape 13, Snack Drop 9, Mountain Racers 8, Spell Volley 6, Basket Toss 3) next to the generated cabinets. At 5 studs they are the single most "unfinished" thing next to a good cabinet. 18 more seats are the board tables' wood boxes.
4. **The diner is part-built:** the counter (23 parts: boxes and a cylinder footrail), 6 stools (4 cylinders each), 4 round tables (11 parts each: cylinders), 2 booth tables, the back bar, checker floor (24 flat parts), wainscot.
5. **Whole zones are still grey blockout:** Show Lounge (a stage deck, a ramp and a purple box), Jam Rooms (a magenta box), Sky Climb (a green 10x62x10 box and a green cube), Back Hall (one grey cube), the Retro Corner's CRT cluster (a yellow box), the Party Room sign (an orange box), the Video Alley and Sports totems (boxes), the Champions wall (a box). 14 `Landmark_*` boxes are still opaque blockout.
6. **Triangle truth.** The `Tris` attributes on stamped models add up to **586,500** (122 models), plus 159 crowd fans at 1,800 = **286,000**, plus the arena's truss and rails, the `Fighter` shells, hoops and air hockey (no `Tris` attribute; estimate 100,000 to 150,000). The staged venue is about **0.95 to 1.0 million placed triangles against the 700k target** (section 4 says what to do about it). The biggest single lines are 8 `CabinetB` (120,000), the fans (286,000) and 17 pastel upright shells (54,000).

## 1. Inventory

Visibility: **S** = in the spawn / first-impression path or on every player's path; **C** = common (seen by most players in the first minutes); **D** = detail or a side zone. Counts are instances in the staged venue today. "Parts now" counts BaseParts. Screenshot ids are in section 9 (folder and prefix there).

### 1a. Surfaces (materials, not meshes)

| # | What | Zone(s) | Count / area | How it is built now | Vis. | Proper replacement | Template / material |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S1 | Arcade carpet (the Arcade, plaza, tunnel lip, Video Alley, Party Room, Retro Corner, Raceway, Sports Court, photo corner, Prize Hall) | arcadeNeon family | most of the 218k sq studs of zone floors | flat grey SmoothPlastic wedges (Arcade 0.32 grey; others 0.46 grey) | **S** | the existing `ArcadeCarpet` MaterialVariant applied to every Arcade-family `FloorPiece`, tinted per zone with the part Color (Carpet `#120E22` base; Plum for the Prize Hall; deep violet for the photo corner) | `MaterialService.ArcadeCarpet` (exists), apply only |
| S2 | Lobby floor (terrazzo) | Lobby | 1 wedge (40 x 478), about 19,000 sq studs, plus 47 `Floor` dressing parts (grout lines, compass, runner) | one pale `#E9E2D6`-ish colour, 23 grout line parts | **S** | `Terrazzo` MaterialVariant (Lilac base `#DAD2EE` with Pearl, LilacDeep, Magenta and Coral chips). The grout parts go (23 parts saved); runner, compass, thresholds stay | new `MaterialService.Terrazzo` |
| S3 | Food court tile floor | FoodCourt | 1 wedge (67 x 74) + 24 checker parts | white plain floor with 24 flat teal squares | C | `DinerTile` MaterialVariant: Pearl and teal checker, small tile; the 24 checker parts go (-24 parts) and the lobby-side wainscot also uses it | new `MaterialService.DinerTile` |
| S4 | Board Cafe floor | BoardCafe | 1 wedge | `Wood` material, a large natural plank texture | C | `CafePlanks` MaterialVariant in Rosewood tones (the Roblox Wood texture is tiled huge and orange; the palette says plum-leaning brown) | new `MaterialService.CafePlanks` |
| S5 | Stage floors: Show Lounge deck and ramp, arena stage, thrust, runway | ShowLounge, MogArena | StageDeck 30 x 44, Thrust 50 x 21, stage and wing decks | flat grey / violet SmoothPlastic | C (arena) / D | `StageGloss`: dark glossy stage with a faint reflective grain | new `MaterialService.StageGloss` |
| S6 | Black rubber: pit, ramps, aprons, ChallengePad | MogArena, Video Alley | pit about 3,000 sq studs | grey SmoothPlastic | C | `BlackRubber`: fine pebbled rubber with a slight sheen | new `MaterialService.BlackRubber` |
| S7 | Lane wood / court | SportsCourt | 1 wedge (47 x 26) + lane lines | grey SmoothPlastic | D | `LaneWood`: varnished maple boards | new `MaterialService.LaneWood` |
| S8 | Walls, Arcade side (dark) | Arcade, tunnel, Video Alley, Prize Hall, Back Hall | most of the 126 `Wall_*` parts | flat colour slabs | **S** | one `WallPanel` MaterialVariant (subtle vertical panel seams and a faint plaster grain), tinted per zone by Color (Wall `#1A1430`, Plum, Violet, ...). A dado band is a part strip only where a zone needs it | new `MaterialService.WallPanel` |
| S9 | Walls, daylight side (lobby, cafe, diner) | Lobby, FoodCourt, BoardCafe | the lobby's 5 shell walls, the cafe and diner walls (the wainscots are parts and stay) | flat colour (Pearl / Blush) | **S** (lobby) | the same `WallPanel` variant with a light tint (Blush, Pearl), so the 10-variant cap holds | `WallPanel` + Color |
| S10 | Columns, pilasters, truss steel | Arcade, tunnel, Raceway, Dome | 16 columns (`DomeColumn` 8, `RacewayColumn` 4, `TunnelPilaster` 2, `GoldPilaster` 2), 12 dome ring pieces | flat Trim box columns (the tunnel's two are bright pink slabs) | **S** (tunnel) / C | `BrushedMetal` MaterialVariant plus a collar and base from parts or the `Pilaster` template; neon band as a part | new `MaterialService.BrushedMetal` |
| S11 | Arena tiers and aisles | MogArena | 4 tier sectors (3 tiers each), about 125 `Bowl` parts | grey wedge slabs with cyan LED strips; fans stand on them | C | `StadiumTier`: ribbed concrete with seat rows (or a single `StadiumTier` variant); the tier fronts stay parts | new `MaterialService.StadiumTier` |

That is **10 MaterialVariants** in all (`ArcadeCarpet`, `Terrazzo`, `DinerTile`, `CafePlanks`, `StageGloss`, `BlackRubber`, `LaneWood`, `WallPanel`, `BrushedMetal`, `StadiumTier`), exactly the cap in `docs/arcade-redesign.md` section 5. Do not add an 11th; share through tint.

### 1b. Furniture and props built from plain parts

| # | What | Zone | Count | Built now (parts each) | Size | Vis. | Proper replacement | ArcadeKit template | Parts saved |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| F1 | **Arcade stool** (the `Seat` of every cabinet station) | Arcade-wide | 69 (Snake 10, Brick Buddies 20, Run Escape 13, Snack Drop 9, Mountain Racers 8, Spell Volley 6, Basket Toss 3) | 1 grey slab 2.4 x 0.8 x 2.4 on a short post (the Seat) | 2.4 wide, 1.6 tall | **S** (the plaza's 10 Snake stools are in the first view of the Arcade) | generated chunky padded stool (round or rounded-square seat, a short post, a round foot), a visual skin over the kept `Seat` (like the cabinet shells): the Seat stays transparent, same name, size and position | `ArcadeStool` (1 mesh) | 0 (the Seat stays; +69 mesh parts); gets the look |
| F2 | **Snack bar counter** | FoodCourt | 1 (30 long) | 23 parts: body, stripe, 4 seams, chrome edge, teal top, cylinder footrail, 2 caps, 3 napkin boxes, 6 sauce cylinders, soft-serve machine (3 boxes) | 30 x 4.2 x 4 | **S** (seen from the lobby gate and the hall door; Daniel named it) | counter built from **5 generated modules** (6 studs each) plus the two end caps and the teal top as parts; soft-serve machine and a napkin dispenser as small meshes. The generator failed twice at a whole counter (strategy in section 6) | `CounterModule`, `SoftServeMachine` | 23 -> about 14 |
| F3 | **Snack stools** (the SnackStool seats keep names, tags and prompt) | FoodCourt | 6 | 4 parts each (base, pole, cushion, rim): 24 cylinders | 1.9 wide, 3.4 tall | **S** (Daniel named it) | generated chrome-and-red-vinyl swivel stool, skin over the invisible kept `SnackStool1..6` | `DinerStool` | 24 -> 6 |
| F4 | Diner table + 3 stools (4 sets) | FoodCourt | 4 | 11 parts each (top, edge, post, base, sauce, 3 stools with poles): 50 parts total in `Tables` | 9.2 across | C | generated `DinerTableSet` (round teal-top table with chrome rim and 3 stools, like the accepted `CafeTableSet`) | `DinerTableSet` | 44 -> 4 |
| F5 | Diner booth tables | FoodCourt | 2 (the 4 booth seats are already generated) | 5 parts each: top, edge, post, napkins, sauce | 5.2 x 4.6 | D | `DinerBoothTable` small mesh, or leave (P3) | `DinerBoothTable` | 10 -> 2 |
| F6 | **Board tables** (Checkers, Mancala, Four in Row: the 9 game tables) | BoardCafe | 9 | 8 parts each: top box 6 x 0.4 x 5, a 1x2.4x1 square leg, two chair backs, two chair bases, 2 `Seat`s | 6 x 5 top, 3.2 tall | **C** (VR6 screenshot: floating bricks) | `BoardTable` (one table: a rectangular top with a rim, a turned pedestal) as a skin under the kept `TableTop` (the boards and pieces still sit on `TableTop`), and `BoardChair` (one chair, reused for 18 seats) as a skin over the kept `Seat1/Seat2` | `BoardTable`, `BoardChair` | 72 -> 27 meshes and 9 hidden tops |
| F6b | **Cafe table sets and party booths** (already generated and accepted in VR6) | BoardCafe | 4 `CafeTableSet` + 4 `PartyBooth` (+ 4 `DinerBooth` in the diner) | generated meshes (3 to 4 parts each); VR6 flaws: the party booth back has a smeared green bleed and orange smudges, the table base stands clear of the booth, colours were not checked against the unified palette | 7.7 x 4.9 / 7.9 x 6 | C | **batch 1 palette check**: compare each against the palette; keep what passes; re-roll in the palette what does not (booths first: they are on the cafe's west wall in the first view of the cafe); the part-built board tables sit next to them, so they must match the new `BoardTable`/`BoardChair` wood | `CafeTableSet`, `PartyBooth`, `DinerBooth` (re-roll as `*B`) | 0 |
| F7 | Benches | Lobby 8, Arcade 15, Prize Hall claw slots 6, photo corner 3 | 31 (46,500 tris) | already a generated `Bench` (3 parts), but **blue and pink** (the one off-palette piece: VR6 finding) | 3.6 x 2.4 x 1.7 | **S** (lobby) | **batch 1 (Daniel: the lobby bench is re-done in the unified palette)**: re-roll in the palette (Lilac/Violet seat, Steel and Magenta trim; a Plum variant for the Prize Hall); the generator cannot retexture, so a new roll; the lobby's 8 first, the other 23 swap to the same template in the same pass | `BenchB` | 0 |
| F8 | Bins | Lobby 3, Arcade 12 | 15 | generated `Bin` (blue) | 2 x 2.5 | C | keep; re-roll only with the benches if the palette check fails | (`Bin`) | 0 |
| F9 | Prize shelves + stock | PrizeHall | 3 units, 69 parts | wood boxes and shelves, boxes, tins and plush "shapes" as blocks and cylinders (12 per unit) | 8 wide each | C | 4 generated plush toys (a bear, a bunny, a duck, a dino; <= 500 tris each) and 2 gift-box meshes replace the block "plush"; the shelf unit itself can stay parts (P3) or become one `PrizeShelf` mesh | `PlushA..D`, `GiftBox` | 36 -> 36 meshes (look) |
| F10 | **Prize wheel (the physical one)** | PrizeHall | 1 | 22 parts (disc, rim, pegs, pointer, dais, posts, glow) | 20 across, 22 tall | **S** (the hall's centrepiece, and Daniel's "wheel" feature) | a hero frame: generated rim with bulbs, a pointer and two side posts, the face and its SurfaceGui kept as plain parts so the spin logic and the odds plinth are untouched. A hero (generate_mesh only; parts if 3 rolls fail) | `WheelFrame` (hero) | 22 -> 8 |
| F11 | Stage deck, proscenium and runway | ShowLounge | 1 stage 30 x 44 x 4, a ramp, a 3 x 30 x 44 purple box | blockout | 30 x 44 | C (Show Lounge is the west wing's anchor) | VR7: parts + `StageGloss`, a generated DJ booth and speaker stacks (section 3, batch 3) | see VR7 list | n/a |
| F12 | **Cafe shelves** | BoardCafe | 2 units, 48 parts | wood boards and 30 coloured boxes (plain colour) | 14 x 12 | D | keep; swap the boxes for 3 generated box variants if time | `GameBox` x3 | 30 -> 30 meshes (look) |
| F13 | Dice sculpture | BoardCafe | 1 (3 dice, 28 parts: cubes plus flat disc pips) | cubes | 8.4 tall | D | keep (a die is a cube; the pips are fine); add a `Plastic` bevel only if time | n/a | 0 |
| F14 | Lobby skylights | Lobby | 6 (48 parts) | frame and glass slabs | 24 x 15 each | C (overhead, always in view at spawn) | keep as parts; they read right at distance | n/a | 0 |
| F15 | Storefront gates, wayfinding blades, SNACK BAR sign | Lobby, FoodCourt | 3 gates (118 parts), 3 blades (103 parts), signs | parts: lightboxes and neon tubes | big | S | **keep**: signs are objects built correctly (lessons 13 to 15); the gate frames could take `BrushedMetal` instead of flat teal, a P3 | none | 0 |
| F16 | Facade arch, Memphis shapes, loop LEDs, gold path | Arcade | 73 + 230 + 147 + 12 parts | Neon bars and tubes | 66 wide | S | **keep**: neon is built from Neon parts by rule (glow is never baked) | none | 0 |
| F17 | Tunnel totem and the tunnel's pilasters | EntranceTunnel | 1 grey box + 2 pink slabs | 3x10x3 grey block, 2 pink wedges/slabs | 3 x 10 | **S** (first 20 seconds) | a neon pylon from parts done properly (a fluted `BrushedMetal` column, a Magenta tube band, a base) plus `WallPanel` on the tunnel walls | none (parts + S8, S10) | 3 -> about 8 (better) |
| F18 | Reserved slots (Mole Mallet, Target Gallery, Bottle Splash, Ramp Roll, Shuffle Slide, Tower Stack, spare racer rigs) | Arcade-wide | 24 translucent plates (30% see-through, 5 to 36 studs long) | one flat glass-like plate each | big flat rectangles | C (they read as empty glass squares on the floor) | become floor decals: a `Carpet` patch with a thin outline, or removed until their game exists. **Claw slots stay peach platforms with a bench**, no claw prop (aesthetic-map rule 7) | none | 24 plates become decals |
| F19 | Arena tiers and bleachers | MogArena | 4 sectors x 3 tiers | slab wedges with cyan LED lines; 159 fans stand on them | big | C | `StadiumTier` material (S11); optional `BleacherSeat` strip mesh P3 | (S11) | 0 |
| F20 | Arena mouth stanchions and ropes | MogArena | 0 built (plan said posts and rope) | none | 6 posts | D | `Stanchion` mesh (post with a rope hook) + a rope as a curved part | `Stanchion` | +6 |
| F21 | Ceiling props: skylight lights, pendant lamps, hanging Memphis | Lobby, Cafe, Diner | 12 pendants (parts: cable, shade, bulb) | cylinders | 3 to 4.4 across | D | keep; they read as lamps | none | 0 |
| F22 | CRT cluster | RetroCorner | 1 yellow box 10 x 6 x 10 | blockout | 10 x 6 | C (the corner's landmark) | `CRTCluster` hero: 6 chunky CRT sets hung back to back | `CRTCluster` | 1 -> 1 mesh (+3 cable parts) |
| F23 | Giant joystick, mascot, muncher, photo booths, vending, prize counter, cabinets, hoops, hockey | various | meshes already | n/a | n/a | n/a | **done** (VR2 to VR5); only re-rolls to cut triangles (section 4) | n/a | n/a |

### 1c. Zones that are not built yet (what VR7 will need so it is built right first time)

The aesthetic map names the prop family for each; none of it exists. These are listed in section 3 as batch 3 and should be *built with the materials of batch 1 already in place*, not on grey.

| Zone | Today | VR7 needs (props) | Surfaces |
| --- | --- | --- | --- |
| Show Lounge | StageDeck, StageRamp, a purple 3x30x44 box | proscenium arch (parts, neon), **DJ booth (hero mesh)**, speaker stacks x6, runway edge, couch terrace: **LoungeCouch x6**, **LoungePouf x8**, a disco ball (procedural spheres, a mirror-ball Material or a generated mesh), spot cans (existing `SpotCan`), truss (existing) | StageGloss, WallPanel (Purple tint), carpet on the sunken dance floor |
| Jam Rooms (2 rooms) | a magenta 10x34x2 box (`GuitarSign`) | **amp x6, speaker x4, keytar x3, drum kit x2, mic stand x2** (small meshes), acoustic wall panels (parts + material), a window (glass part) | WallPanel, carpet |
| Sky Climb | a green 10x62x10 box, a green cube; the climbing spiral exists elsewhere in code | **tower shell**: tapered tower with ledges (procedural/parts), **beacon star** (Neon parts; a generated star mesh is optional), cloud shapes x6 (`CloudPuff` mesh), perch | BrushedMetal, WallPanel (Teal) |
| Back Hall | one grey 6x6x6 cube | **crate stacks x6, shelving x4**, a locked-door look (parts) | Concrete-ish WallPanel tint |
| Retro Corner | grey floor, 9 cabinets, a yellow box | **CRTCluster hero**, beanbags x6, string bulbs (parts) | Carpet tint (Sun accents) |
| Party Room | an orange sign box, 7 cabinets | **balloon clusters x6**, bunting (parts), open party tables x3 | Carpet tint, glass walls (exist) |
| Video Alley | a violet 6x26x6 totem | light-lock baffles (parts), floor arrows (parts), haptic-style frames (parts) | BlackRubber |
| Sports Court | a cyan 4x24x4 totem | **ball racks x3**, a scoreboard (existing `Scoreboard` template, rejected for the arena but fine here), bench rows (`Bench`) | LaneWood |
| Back-of-arena Backstage and the Champions wall | a grey wall and a 40 x 10 box | control desk (parts), trophy wall: plaque rows (SurfaceGui) | WallPanel |

## 2. Prioritised batches

**P1 = batch 1:** the spawn / first-impression path and everything Daniel named. **P2 = batch 2:** common. **P3 = batch 3 (VR7) and detail.**

### Batch 1 (P1): floors, walls, the diner, the board cafe, the stools and the lobby bench

Goal: after batch 1 the first 90 seconds (spawn, lobby, tunnel, plaza, the Snake stools, the snack bar, the board cafe) contain no grey blockout and no box furniture. **Daniel's answers (2026-11-02) fixed the contents:** the nine board tables and their chairs, the bar/diner counter and stools, the cafe table sets and booths, the lobby bench in the unified palette, and the carpet, terrazzo and other floor materials are all in batch 1.

| Order | Item | What | Source | Gen. rolls (est.) |
| --- | --- | --- | --- | --- |
| 1 | S1 | Apply `ArcadeCarpet` to every Arcade-family floor (no generation: code only) | existing | 0 |
| 2 | S2, S3, S4 | `Terrazzo` (lobby), `DinerTile` (food court), `CafePlanks` (cafe) | `generate_material` | 3 to 6 |
| 3 | S8, S9, S10 | `WallPanel` (all walls, tinted), `BrushedMetal` (columns, pilasters) | `generate_material` | 2 to 4 |
| 4 | S5, S6 | `StageGloss`, `BlackRubber` (the arena and VR7 need them; cheap now) | `generate_material` | 2 to 4 |
| 5 | F17 | tunnel pylon and pilasters redone (parts + materials) | parts | 0 |
| 6 | F7 | **`BenchB` in the unified palette** (lobby 8 first, then the other 23 benches swap to it) | `generate_mesh` | 2 to 3 |
| 7 | F1 | `ArcadeStool` (x69, three colour looks from three rolls) | `generate_mesh` | 3 to 4 |
| 8 | F3 | `DinerStool` (x6): visual skins over `SnackStool1..6`, which keep their names, `SnackStool` attribute and the sit prompt | `generate_mesh` | 2 to 3 |
| 9 | F2 | **bar/diner counter**: `CounterModule` (x5) + `SoftServeMachine` | `generate_mesh` | 4 to 8 (the risky one) |
| 10 | F6 | **the nine board tables**: `BoardTable` (x9) + `BoardChair` (x18, two seat colours): keep the station names (`Checkers_1..3`, `Mancala_1..3`, `FourInRow_1..3`), `TableTop`, `Seat1`/`Seat2`, tags and sit prompts; the skin is a non-colliding visual over them | `generate_mesh` | 4 to 6 |
| 11 | F6b | **cafe table sets and party booths**: palette check, re-roll the ones that fail (the party booth's smeared back first), so they match the new board tables | `generate_mesh` | 0 to 6 |
| 12 | F4, F5 | `DinerTableSet` (x4) and `DinerBoothTable` (x2): the diner's own tables, moved up from batch 2 so the diner is finished in one go | `generate_mesh` | 3 to 5 |

Counts: **8 new mesh templates** (`BenchB`, `ArcadeStool`, `DinerStool`, `CounterModule`, `SoftServeMachine`, `BoardTable`, `BoardChair`, `DinerTableSet`, plus the cafe re-rolls that fail the palette check), about 30 rolls; **8 new materials** (about 12 rolls); 1 apply-only. Triangles: about +128,000 placed, about -9,000 for the bench swap (section 4).

### Batch 2 (P2): common furniture and the palette fix

| Item | What | Source |
| --- | --- | --- |
| F9 | `PlushA..D`, `GiftBox` for the prize shelves | `generate_mesh` |
| F10 | `WheelFrame` hero (3 rolls, then the part-built wheel stays) | `generate_mesh` |
| S7, S11 | `LaneWood`, `StadiumTier` | `generate_material` |
| F6b | cafe booth and table-set re-rolls not finished in batch 1 | `generate_mesh` |
| F18 | reserved slot plates become decals | code |
| F20 | `Stanchion` x6 for the arena mouth | `generate_mesh` |
| F8 | `Bin` re-roll only if the palette check fails | `generate_mesh` |
| Triangle cuts (only if the measured streamed-in count is over 250k, and only as the A/B and feel checks of section 4 allow) | cabinet re-rolls first on the unseen detail, the crowd fan toward 700 if the fans still read as people | `generate_mesh` |

Counts: about 7 templates (about 18 rolls), 2 materials, plus the triangle re-rolls (cabinets, crowd fan).

### Batch 3 (P3): VR7 props and detail

**These are VR7's needs, so VR7 is built right the first time:** the Show Lounge, Jam Rooms, Sky Climb and Back Hall are not built on grey; batch 1's materials are in place first and VR7 adds these props as it goes. Built together with VR7 (the Show Lounge, Jam Rooms, Sky Climb and Back Hall), so VR7 uses materials and props from the start. About 16 templates: `DJBooth` (hero), `SpeakerStack`, `Amp`, `Keytar`, `DrumKit`, `MicStand`, `LoungeCouch`, `LoungePouf`, `CRTCluster` (hero), `Beanbag`, `BalloonCluster`, `PartyTable`, `CrateStack`, `ShelvingUnit`, `BallRack`, `CloudPuff`, plus `WaterFountain` (the plan's prop list). About 35 rolls. Plus parts for the proscenium, the tower, the baffles and the bunting.

## 3. Per-asset specs and prompt drafts

### 3a. The prompt form (every mesh prompt)

> `<single clear noun phrase>, one piece. Chunky rounded stylised, flat hand-painted, no text, no logos. Colours from the palette: <the hexes for this asset>. Reference proportions: <W> wide, <H> tall, <D> deep (ratio). Closed on all sides, nothing floating, complete from the front, back, left and right, symmetric left and right. No <list the things it must not become>.`

Tool settings for each: `maxTriangles` as in the table; `size` = the target bounding box in studs; `segmentation: "explicit"` with `partNames` (max 8); run `async: true`, 2 to 3 at a time (rate limit: 5 at once produced "Too Many Requests").

**Palette (colours from the palette):** `docs/venue-palette.md` is being written by the palette agent as this plan is written and does not exist yet. **Before generation, paste the final hexes from that doc into each prompt.** Draft from `src/shared/VenuePalette.luau` (untracked, may change): Ink `#0B0914`, Carpet `#120E22`, Wall `#1A1430`, Body `#191928`, Trim `#2C2446`, Plum `#362242`, Violet `#503E82`, Lilac `#DAD2EE`, LilacDeep `#B4AAD6`, Pearl `#F4F0FA`, Blush `#F0D0CC`, Rosewood `#7C545A`, RosewoodLight `#AA786C`, RosewoodDark `#563844`, CoralDeep `#C8484C`, Steel `#BEC4DE`, Chain `#504A68`, Magenta `#FF3CC8`, Coral `#FF705C`, Peach `#FFAC70`, Pink `#FF78BE`, Lime `#50FF8C`, Sun `#FFD23C`, Purple `#A064FF`, Orange `#FF8C32`, Cyan `#3CE6FF` (thin glow lines only, never a surface), Gold `#FFC440` (tickets only). The prompts below name tokens; swap in the hexes. Sub-aesthetic per asset comes from `docs/venue-aesthetic-map.md`.

### 3b. Mesh specs (batch 1 first)

| Template | Sub-aesthetic | Size (studs) and tris | partNames | Prompt draft (palette tokens named; paste hexes) |
| --- | --- | --- | --- | --- |
| `ArcadeStool` (F1, x69) | arcadeNeon | 2.4 x 1.7 x 2.4, <= 900 tris | seat, post, foot | "An arcade stool, one piece: a fat round padded seat cushion on a short thick post and a round flat foot. Chunky rounded stylised, flat hand-painted, no text, no logos. Colours from the palette: seat Violet, post Body, foot Trim, thin Magenta piping round the seat edge. Seat top is flat and level. Closed from every side, symmetric all round. No backrest, no cushion buttons, no wheels." Two more rolls with Plum and Coral seat colours give a 3-look pool (quality lesson 12). |
| `DinerStool` (F3, x6) | diner | 1.9 x 3.4 x 1.9, <= 1,200 tris | cushion, rim, pole, foot | "A retro soda-bar swivel stool, one piece: a round red vinyl seat, a chrome rim ring round it, a slim chrome pole and a wide round chrome foot. Chunky rounded stylised, flat hand-painted, no text, no logos. Colours from the palette: seat CoralDeep, chrome parts Steel. Tall about 1.8 times its width. Closed from every side, symmetric all round. No backrest, no footrest." |
| `CounterModule` (F2, x5) | diner | 6 x 4 x 3.5 (long side 6), <= 2,500 tris | front panel, top slab, chrome rim, footrail | "A long low rectangular cabinet, one piece, 1.7 times as long as it is tall: a flat teal top slab with a chrome rim round its edge, a vertical red panelled front with one white horizontal stripe and a chrome round bar low along the front, plain closed ends and a plain closed back. Chunky rounded stylised, flat hand-painted, no text, no logos. Colours from the palette: front CoralDeep, stripe Pearl, top a soft teal, rim Steel. **No seats, no cushions, no stools, no chairs, no benches, no cutouts.**" (Describe it as a cabinet by shape; never use the words diner, booth, seat or counter in the prompt: those words produced a booth twice.) |
| `SoftServeMachine` (F2) | diner | 2.8 x 3.6 x 2.4, <= 1,500 tris | body, hood, spout | "A small soft-serve dispenser machine, one piece: a chrome box body, a red hood on top, one white nozzle at the front. Chunky rounded stylised, flat hand-painted, no text, no logos. Colours from the palette: body Steel, hood CoralDeep, nozzle Pearl. Closed from every side." |
| `BoardTable` (F6, x9) | boardCafe | 6.4 x 3.0 x 5.4, <= 1,500 tris | top, rim, pedestal, foot | "A wooden game table, one piece: a flat rectangular top with a slightly raised rim all round, one thick turned pedestal and a flat square foot. Chunky rounded stylised, flat hand-painted, no text, no logos. Colours from the palette: top RosewoodLight, rim and pedestal Rosewood, foot RosewoodDark. Closed from every side, symmetric left and right. No chairs, no board, no pieces, no drawers." (The skin stands under the kept `TableTop`; the top surface must be flat at 2.8.) |
| `BoardChair` (F6, x18) | boardCafe | 2.2 x 3.2 x 2.2, <= 1,000 tris | seat, back, legs | "A small wooden chair, one piece: a square padded seat, four short legs and a low curved backrest. Chunky rounded stylised, flat hand-painted, no text, no logos. Colours from the palette: wood Rosewood, seat Sun or Coral (two rolls, one per side colour). Closed, complete from every side." |
| `DinerTableSet` (F4) | diner | 9 x 3.4 x 9, <= 3,000 tris | table top, rim, pedestal, stools | "A round retro soda-bar table with three chrome stools around it, one piece (like the cafe table set). Teal top, chrome rim, one chrome pedestal; stools with red vinyl seats. ..." (the accepted `CafeTableSet` prompt, recoloured) |
| `BenchB` (F7) | arcadeNeon / lobby | 3.6 x 2.4 x 1.7, <= 1,200 tris | seat, back, legs | "A padded bench, one piece: a long rounded seat cushion and low backrest on two chunky dark legs. ... Colours from the palette: cushion Violet (a Plum roll for the Prize Hall), legs Body, thin Magenta piping." |
| `PlushA..D`, `GiftBox` (F9) | prizeHall | 1.2 to 1.6 each, <= 500 tris | (none: `segmentation: "none"`) | "A cute round teddy bear plush toy, one piece, ..." one animal per roll; palette tints Pink, Peach, Lime, Sun. |
| `WheelFrame` (F10, hero) | prizeHall | 20 x 22 x 3, <= 10,000 tris | rim, bulbs, pointer, posts | "A game-show prize wheel frame with NO wheel face: a thick round rim ring with a ring of round bulbs, two chunky side posts, a heavy base and a red pointer flapper at the top. ... Colours from the palette: rim Plum, bulbs Peach, posts Body, pointer Coral. The middle of the ring is empty (open)." Face stays plain parts and SurfaceGui. |
| `Stanchion` (F20) | mogStage | 0.8 x 3.2 x 0.8, <= 600 tris | post, base | "A rope stanchion post, one piece: a round base, a slim chrome pole and a round chrome knob with a hook." |

**Batch 3 (VR7) drafts** (same form, palette tokens): `DJBooth` hero (showJam, 8 x 4.5 x 4, <= 8,000 tris: "a DJ desk with two turntable platters, a mixer panel and a front panel, closed on every side, no text"; Purple and Trim with Magenta edge); `SpeakerStack` (2 x 5 x 2, <= 2,000: a tall black speaker cabinet with two round cones); `Amp` (2 x 2.2 x 1.4, <= 1,500: a guitar amplifier with a front grille and three knobs); `Keytar` (3 x 1 x 1, <= 1,500: a toy keyboard guitar, one piece); `DrumKit` (6 x 4 x 6, <= 3,000: a toy drum kit, chunky); `LoungeCouch` (7 x 2.8 x 3, <= 2,000: a curved velvet couch, Plum with Magenta piping); `LoungePouf` (2 x 1.4 x 2, <= 800); `CRTCluster` hero (10 x 6 x 10, <= 6,000: six chunky old CRT TV sets joined back to back, hung from one bracket, screens empty; Sun and Orange); `Beanbag` (3 x 2 x 3, <= 800); `BalloonCluster` (3 x 6 x 3, <= 1,500: five round balloons tied with strings, Orange, Sun, Magenta); `PartyTable` (6 x 3 x 6, <= 1,500); `CrateStack` (5 x 5 x 5, <= 1,000: three wooden crates, plain, no text); `ShelvingUnit` (6 x 8 x 2, <= 2,000: a metal storage shelf with 3 boards, a few boxes); `BallRack` (4 x 4 x 2, <= 1,500: a ball rack with six round balls, Orange and Sun); `CloudPuff` (8 x 4 x 5, <= 1,500: a soft chunky cloud, Pearl with a Lime underglow part); `WaterFountain` (2.5 x 4 x 2.5, <= 1,500).

### 3c. Material specs (`generate_material`: `baseMaterial`, `materialPattern`, `materialDescription`, `materialId`)

| Variant | baseMaterial | pattern | Description draft (palette in the words; tint with the part Color) |
| --- | --- | --- | --- |
| `ArcadeCarpet` | Carpet | exists | keep; apply only |
| `Terrazzo` | Marble (or Concrete) | Organic | "Polished terrazzo floor, pale lilac base (Lilac) with small chips in Pearl, LilacDeep, Magenta and Coral, flat and glossy, no text, tileable" |
| `DinerTile` | CeramicTiles | Regular | "Small square retro tiles in a checker of Pearl and soft teal, thin grey grout, glossy, tileable" |
| `CafePlanks` | WoodPlanks | Regular | "Warm plum-brown wooden floor planks (Rosewood), subtle grain, thin dark seams, matte varnish, tileable" |
| `StageGloss` | SmoothPlastic | Regular | "Dark glossy stage floor (Ink to Wall), faint reflective grain, very subtle plate seams, tileable" |
| `BlackRubber` | Rubber | Organic | "Black rubber gym floor with a fine pebble grain, slight sheen, tileable" |
| `LaneWood` | Wood | Regular | "Varnished light maple basketball-court boards, thin seams, tileable" |
| `WallPanel` | Plaster | Regular | "Smooth painted wall with very subtle vertical panel seams every 4 units and a faint plaster grain, neutral light grey so a tint colours it, tileable" |
| `BrushedMetal` | Metal | Regular | "Brushed steel with fine vertical streaks, neutral grey, tileable" |
| `StadiumTier` | Concrete | Regular | "Ribbed stadium concrete with shallow seat-row grooves, neutral grey, tileable" |

Materials are made neutral and tinted with the part's Color where one variant serves several zones (the part Color multiplies the colour map; **test that on one wedge before applying to all** and set `StudsPerTile` to 8 to 12 per surface so the tile size reads: a 6-stud tile on a 478-stud lobby shows its repeat).

## 4. Triangle and part budget

`docs/arcade-redesign.md` section 5: placed mesh triangles 700k for the venue, 250k streamed in at the worst view, unique 250k. **The staged venue is above 700k already: about 0.95 to 1.0M** (section 0). Studio has no per-view triangle counter; the declared `Tris` attributes are the only number, so the 250k-at-worst-view target is unmeasured. Rules for the new work:

| Class | Cap | Used for |
| --- | --- | --- |
| **Repeated props: LOW-poly, <= 3,000** (preferably <= 1,200) | stools (900 / 1,200), chairs (1,000), plush (500), stanchion (600), benches (1,200), bins (<= 1,000), amps, poufs | anything placed 10 or more times |
| Medium: <= 6,000 | table sets, booths, counter modules (2,500), couches, shelves, `CRTCluster` | placed 2 to 9 times |
| **Heroes: <= 12,000, at most 5 total** | `WheelFrame`, `DJBooth`, `CRTCluster`, `PrizeCounter` (exists, 15,000), `GiantJoystick2` (exists, 12,000) | one of a kind and on a main sightline |
| Fans | toward 700 if they still read as people (current 1,800) | 159 placed |

Batch triangle impact (placed, by `maxTriangles`):

| Batch | Adds | Cuts (re-rolls and swaps) | Net |
| --- | --- | --- | --- |
| 1 | ArcadeStool 69 x 900 = 62,100; DinerStool 6 x 1,200 = 7,200; CounterModule 5 x 2,500 + machine 1,500 = 14,000; BoardTable 9 x 1,500 = 13,500; BoardChair 18 x 1,000 = 18,000; DinerTableSet 4 x 3,000 = 12,000; DinerBoothTable 2 x 800 = 1,600; **about +128,000** | benches 31 at 1,500 -> 1,200: -9,300 (cafe re-rolls are neutral) | about +119,000 |
| 2 | plush 36 x 500 = 18,000; WheelFrame 10,000; stanchions 3,600; **about +32,000** | **only if needed, after the audit and the A/B checks:** CabinetB x8 15,000 -> 6,000: up to -72,000; Fighter (estimated 8 at 15,000) -> 6,000: up to -72,000; crowd 159 x 1,800 -> 700: up to -175,000 | up to **-288,000** |
| 3 (VR7) | about +125,000 (16 templates, see the drafts) | none | +125,000 |
| After all | | | **about 0.95M + 0.119M + 0.032M + 0.125M = 1.23M with no cuts; about 0.94M with every cut in the table** (placed: the audit number at the worst view is what is compared with 250k) |

So even with all of it, **the placed total stays near 0.9M**, not 700k, and the cuts in the Batch 2 column are **conditional**, not planned. Daniel's rule (2026-11-02): *"be very careful that the cabinet details you cut don't impact the feel of the experience"*, and the cap that counts is **250,000 triangles streamed in at the worst view**, not 700k placed. So the order is: measure first, cut only what is needed to reach 250k, cut unseen detail first, and check every cut against the current look.

**Step 1: measure the real streamed-in count.** Write `scripts/studio/mesh-audit.luau` (Edit datamodel) before any cut: it sums the triangles of every MeshPart within the streaming radius (target 384 studs, min 128) of the three worst viewpoints (spawn, the arena mouth, the plaza), using `AssetService:CreateEditableMeshAsync(Content.fromUri(MeshId)):GetFaces()` (the triangle count equals `maxTriangles`, memory note), and prints the number per viewpoint and per template. Record the numbers in the report. If all three viewpoints are at or under 250k, **no cabinet is cut at all**.

**Step 2: cut only what is needed, in this order** (cheapest to the feel first):
1. **Repeated and distant props first:** the crowd fan (159 x 1,800): re-roll toward 700 tris if the fans still read as people at the arena's viewing distances (5 and 15 studs from the tiers, and the cutscene's camera spots); the truss (16 x 4,000); the 3 `PrizeCounter` modules; the benches (already planned at 1,200).
2. **Unseen detail on the heavy cabinets:** `CabinetB` (8 x 15,000) and `Fighter` (about 8 x 15,000): ask the generator for the same look with `maxTriangles` 6,000 to 8,000 and a prompt that keeps the details players see and drops the rest (see the protocol below). Cut backs, undersides, the inside of the control deck's underside and the cabinet's far side first; keep everything within the front and 3/4 view.
3. Only then the 6,000-tri shells (`CabinetUpright`, `_pastel`, `CabinetWide`), and only if still needed. Never cut the marquee, the bezel, the deck or the coin door to save triangles.

**Cabinet re-roll protocol (A/B against the current look).** A re-rolled cabinet replaces the current one only if it passes all of this:
- **A/B screenshots** of the current shell (A) and the re-roll (B), same camera, same lighting, same station, at **5 studs and 15 studs**, each **from the front and from a three-quarter view** (a 4-image strip per distance pair), placed in one review scene next to each other. Also one at 30 studs for the silhouette.
- **Feel checklist**, each ticked for B and compared with A: marquee shape, size and glow area (the neon marquee text plate must still fit the measured sign area; `scripts/studio/sign-areas.luau` is re-run); bezel depth (a visible rim round the screen, not a flat decal); control deck (the angled deck, the joystick base and ball, the buttons count and spread, any trackball); coin door (present, recessed, with its slot); side art and silhouette (profile curve, kick-out at the base, top cap); the screen glass still lines up with the `Screen` part within 0.2 and the shell is no wider than its Body by more than 0.5 (the VR2 acceptance).
- **Reject any re-roll that loses a feature**, or that looks flatter, blobbier or smoother at 5 studs than A. A low-poly cabinet is acceptable only when A and B are not distinguishable at gameplay distance.
- Record per cabinet look: the roll number (cap 3 rolls, then keep A), the tri counts of A and B, the A/B screenshot ids and the checklist ticks, in the per-asset flaw table. Triangle savings are reported with the measured number from step 1, not the declared one.

### 4a. Batch 2 measured baseline and cut plan (meshes2, 2026-11-03; written before any cut)

**Baseline** (`scripts/studio/mesh-audit.luau` on the staged venue, 4,012 parts, 990 MeshParts, `Workspace.StreamingEnabled` on; source triangles per MeshId measured with `CreateEditableMeshAsync`):

| | placed | r96 spawn | r96 plaza | r96 arena mouth | r160 spawn | r160 plaza | r160 arena mouth |
| --- | --- | --- | --- | --- | --- | --- | --- |
| before batch 2 | 1,275,236 | 32,442 | 361,938 | 621,332 | 249,764 | 880,286 | 961,846 |

The cap that counts is 250,000 at the worst view. At r96 the arena mouth is 371k over and the plaza 112k over; spawn is fine. (The Studio place's real `StreamingMinRadius` / `StreamingTargetRadius` cannot be read from a plugin; the plan of 2026-11-01 says 128 / 384, so at 384 the whole 1.275M is resident. The r96 and r160 rows are what a device with a shorter radius keeps.)

**Every consumer, by family** (placed; the cabinet lines count mesh parts, seven to eight per shell):

| Family | Parts x tris | Placed | Share | In the arena-mouth r96 view |
| --- | --- | --- | --- | --- |
| Arena fans (CrowdFanA/B) | 159 x 1,798 | 285,916 | 22% | 285,916 (all of them) |
| Arena truss segments (`Truss`) | 32 x 3,760 | 120,320 | 9% | 120,320 |
| Cabinet shells: CabinetB 8, Fighter 8, Upright 8, Upright_pastel 9, Wide 5, Wide_pastel 5 | 43 shells | 325,000 | 25% | about 110,000 |
| Racing rigs (12 x ~1.8k per mesh), hoop machines, air hockey tables | 3 + 3 + 3 | 43,400 + 35,300 + 28,800 | 8% | outside r96 |
| Prize counters (hero, 3) | 21 x ~2k | 42,414 | 3% | outside r96 |
| Benches (old `Bench` x21, `BenchB` x8 and others) | 69 mp | 33,304 | 3% | about 12,000 |
| Stools (69 cabinet stools at ~893) | 69 | 61,700 | 5% | about 6,000 |
| Spot cans (10 cans, 3 meshes each) | 30 x 827 | 24,800 | 2% | 24,800 |
| Pilaster | 7 x 2,520 | 17,640 | 1% | 17,640 |
| Mouth rail modules | 12 x 1,402 | 16,824 | 1% | 16,824 |
| Crowd backdrop panels | 12 x 932 | 11,184 | 1% | 11,184 |
| Giant joystick (hero) | 6 x ~1,950 | 11,680 | 1% | 11,680 |
| Palm planters, bins, booths, board tables, diner set, mascot, muncher, vending, photo booth, scoreboard... | | about 190,000 | 15% | mostly outside |

**Decision order (Daniel's rule: cut only to reach the cap, unseen or repeated detail first, never what the player touches):**

1. **Fans (159, 22% of the venue).** Re-roll `CrowdFanA` to about 450 and `CrowdFanB` to 700 triangles. They are the largest single family, repeated, and seen from 15 to 80 studs. A/B first; the current fans are faceless hoodies and one-armed figures, so a lower count that reads better is the bar. Saving about 194,000 placed (all of it in the arena-mouth and most of it in the plaza view). Risk to feel: low (the animation moves one MeshPart per fan, unchanged).
2. **Truss (32 segments, 9%).** Re-roll `Truss` to about 1,000 (3 rolls); fallback with no generation: tile 16 segments of 9 studs instead of 32 of 4.5 (the plan stretches the template to its `size`, so only `TRUSS.segment` changes). Saving 88,000 (roll) or 60,000 (fallback). Risk: low (seen from below at 20 to 40 studs as a pale lattice; it must stay pale or it vanishes against the dome).
3. **Repeated decor in the arena view:** `Pilaster` 2,520 to about 1,000, `RailModule` 1,402 to about 600, `SpotCan` 827 per mesh to about 450, `CrowdBackdrop` 932 to about 500; the 21 old `Bench` (1,448) swap to the lobby's `BenchB` (846, scaled to the old footprint). Saving about 50,000 in total. Risk: low.
4. **Engineering that reduces cost without changing the audit's source count** (listed first, as asked): `RenderFidelity = Automatic` is already on all 990 MeshParts (the engine uses lower levels of detail by distance; Studio cannot count the result, so it is not claimed); `CollisionFidelity` is `Default` on all 990 although only 18 collide (setting `Box` on decor saves collision memory, not triangles; applied in the stamping helpers); one `MeshId` per template (shared memory) already holds; the 14 `Landmark_*` skyline pieces use `LevelOfDetail = StreamingMesh` at the cutover (VR9, per section 4 of `arcade-redesign.md`); culling of decor beyond about 150 studs is what `StreamingTargetRadius` already does and cannot be set by a plugin (a decision for Daniel: set it to 256 in Workspace properties). Rejected: forcing `RenderFidelity = Performance` (it lowers the shape close up too, so it changes the feel); a client script that hides fans beyond a range (the crowd is one packed view; it would pop).
5. **Cabinet shells (25%)** only if steps 1 to 3 do not reach the cap, with the A/B protocol above, and only on the unseen detail of the heavy shells (`CabinetB` 12,800, `Fighter` 9,600). My estimate before building: steps 1 to 3 bring the arena-mouth r96 view to about 300,000 and the plaza to about 250,000, so the arena mouth would still need about 50,000 from the cabinets in that radius (they hold about 110,000 there). That is a real trade against the feel; the final report says how far steps 1 to 3 got and stops there unless the numbers say otherwise.

**4b. Results, family 1: the fans and the truss (meshes2, 2026-11-03).** Staged venue rebuilt with `venue-v2.luau`, `mesh-audit.luau` re-run: placed 994,486; r96 spawn 32,442, plaza 251,752, arena mouth 340,582; r160 spawn 249,764, plaza 599,536, arena mouth 681,096. Screenshot ids below are files `mcp-Roblox_Studio-blob-<id>.jpg` in `C:\Users\danie\.claude\projects\C--Users-danie-dev-roblox-game\e71d39a8-9b01-4c65-aaf7-71919a149f09\tool-results\`.

| Asset | Before | After | Rolls | A/B evidence (ids) | Verdict |
| --- | --- | --- | --- | --- | --- |
| `CrowdFanA` | 1,796 (a faceless hoodie) | 450 (hair, face, both arms up, fists) | one batch of three (450, 700, 700); the 450 one chosen | `1793679004632-yx65lk` (row at 13 studs: three new, then old B and old A), `1793679014333-9knj8q` (3/4 at 5 studs), `1793679015166-daskyj` (from behind) | accepted: a head and raised arms read from the front, 3/4 and back, and it is livelier than the old one |
| `CrowdFanB` | 1,800 (one arm up, bald) | 700 (V arms, peace hands, open mouth) | roll 1 of the second batch; a try at 450 came out a faceless lump | same shots; the rejected 450 is in `1793679675842-z6e0z1` | accepted at 700 |
| crowd in place (159 fans) | 285,916 | 93,550 (avg 588) | | before `1793678861474-pmqpns` (stage front), `1793678860676-wrz0km` (wide); after `1793679391720-wx9x3m`, `1793679390550-zrzetq`; a full cheer at t = 1.3 s with `crowd-preview.luau` (159 of 159 fans move, 2.2 stud jump, 10% stretch): `1793679421337-bj7a9m` | the animation is unchanged and still reads |
| `Truss` | 3,760 (bolt collars, double braces) | 998 (square bays, one X brace per side, pale lilac) | 3: the first two came out blue and dark navy (off palette, rejected), the third asked for pale silver-white in words | `1793679237274-w2rdb3` (old, blue and navy rolls), `1793679369501-dd8r55` (old below, new above), close-up under the rig `1793679542431-ono5qs` | accepted: loses the bolt collars, keeps the pale lattice |

Flaw review of the new assets (front, back, side, 3/4): fans: a small sharp ear tip on one hair spike in the 3/4 of `CrowdFanA`; the whole texture takes the crowd tint (hair too), as before; no floating parts, no holes, faces point -Z. Truss: symmetric, open ends as asked, no floating parts. The replaced templates stay in `ServerStorage.ArcadeKit` as `CrowdFanA_v1`, `CrowdFanB_v1` and `Truss_v1`, so a roll back is a rename.

**4c. Results, families 2 and 3: the repeated arena decor and the CabinetB shell (meshes2, 2026-11-03).** Screenshot ids are `mcp-Roblox_Studio-blob-<id>.jpg` in the same folder as 4b. After the decor: placed 966,832, arena mouth r96 312,928, plaza r96 251,752. After CabinetB: placed 915,184; r96 spawn 32,442, plaza 238,840, arena mouth 293,394; r160 spawn 236,852, plaza 546,058, arena mouth 621,952.

| Asset | Before | After | Rolls | A/B evidence | Verdict |
| --- | --- | --- | --- | --- | --- |
| `Pilaster` (7 on the stage front) | 2,520 | 838 | 1 | `1793679682023-945uns` (new left, old right at 12 studs), in place `1793680170814-50wybc` | accepted: same violet column with a cap and a band; the band is Coral where the old one was a pale inset, no longer a pale panel |
| `SpotCan` (10 cans, 3 parts each) | 2,480 (3 meshes) | 892 (one mesh) | 2 (the first came out lying on its side with the lens turned sideways and was rejected; a failed download is not counted) | `1793679916601-bw9tkh` (rejected roll), `1793680074657-agonz9` (new left, old right), in place `1793680169589-lwn5hv` | accepted: the same boxy lamp with a round lens, a handle and four corner bolts, now Violet; the SpotLights sit on the one mesh part instead of the lens part |
| `RailModule` (12 at the arena mouth) | 1,402 | not changed | 1 (438 tris) | `1793679990327-fgthow` | rejected: thin posts, no caps, no base plinth; the mouth rail is walked past at 3 to 5 studs and the chunky posts are its look. Left as is (about 10,000 triangles not taken) |
| `CabinetB` (8 shells, all banks) | 12,798 | 6,342 | 2 (the 5,656 one lost the side art and the marquee and bezel outlines and was rejected; two further jobs failed to download and are not counted) | strips: `1793679962995-9mzyj9` (front at 15 studs: old left, rejected right), `1793679968760-mh18iw` (3/4), back view `1793679969893-o9r2qp`; accepted roll: `1793682564158-2bt3cy` (3/4 at 6 studs: old, rejected, accepted), `1793682630922-x7zgen` (front at 5 studs), side `1793682696617-d0zo8f`; in place `1793682748650-7gdisu` (front) and `1793682749835-fbtoiv` (15 studs, sign plate fitted) | accepted, see the checklist below |

CabinetB feel checklist (old shell A against the accepted roll B, at 5 and 15 studs, front and 3/4):

| Feature | A (12,798) | B (6,342) |
| --- | --- | --- |
| Marquee shape and glow | box with a blue inset border | box with a blue outline: yes; the neon `SignPlate` fills it (the sign area was re-measured with `sign-areas.luau`: A 0.80 x 0.095 at 0.905, B 0.69 x 0.107 at 0.895; `SignStyle.Areas.CabinetB` updated) |
| Bezel depth | thick, blue glow edge | thick raised bezel with a blue outline: yes |
| Control deck | angled white deck, joystick, 3 red buttons | angled cream deck, joystick, 3 red buttons: yes |
| Coin door | recessed blue-framed door | recessed steel-framed door with a window: yes |
| Silhouette | curved side, kick-out, top cap | curved side, kick-out, top cap: yes, slightly softer and smoother |
| Side art | one cyan lightning bolt | two cyan shapes (a bolt and an hourglass) instead of one bolt: present, less clean (the one loss) |
| Screen glass | `Screen` part lined up (SCREEN_DEPTH 0.52) | re-measured with a ray along the middle at 0.62 of the height (the same method gives 0.512 for A and 0.456 for the known 0.46 of `CabinetUpright`): 0.458, set to 0.46; the glass fills the bezel opening in place |
| Width | at most Body + 0.5 | placed shell 5.11 wide, scaled by `VenueKit.place` as before |

Flaw review of the accepted roll: no floating parts, closed back, no holes, front -Z; colours are palette tokens (Pink, Purple, Pearl, Cyan only as thin outlines and the side art); the side art is the flaw above. The replaced templates stay in `ServerStorage.ArcadeKit` as `Pilaster_v1`, `SpotCan_v1` and `CabinetB_v1`.

**Where the cap stands after 4c.** Spawn (r96 and r160) and the plaza (r96) are under 250,000. The arena mouth at r96 is 293,394, 43,394 over. What is left in that view: the fans 93,550, the truss 31,936, `CabinetUpright_pastel` 19,472, `Fighter` 19,196, the mouth rails 16,824, `CabinetUpright` 16,248, `CabinetB` about 16,000, the giant joystick 11,680, the crowd backdrop 11,184, the cans 8,920, the mascot 7,500. **The next trade** (not done) is to take the 43,000 from the cabinets in that radius: `Fighter` to about 6,000 (saves about 7,000 there, 28,000 placed), a second 450 fan (saves about 20,000 and drops the V-arm variety), `CrowdBackdrop` to 500 (5,000). Those are the next things to give up and each is a visible trade; stopped here for Daniel's decision.

**4d. Batch 2 items not built in this session (meshes2, 2026-11-03).** The triangle work took the session, so these remain open, in this order: the 36 prize shelf plush and gift boxes (`PlushA..D`, `GiftBox`, F9), the six arena mouth stanchions (F20), the `LaneWood` and `StadiumTier` materials (S7, S11), and the 24 reserved-slot plates as floor decals (F18). `WheelFrame` (F10) is **skipped on purpose**: the UI/UX session's card B already built the wheel's printed neon face, rim and prize pedestals (`PrizeHallDress`, commit 78df55c). The Bench to `BenchB` swap for the 21 old benches was left out because the old bench carries a Neon glow strip that `BenchB` does not have. The rehearsal of the final state passed 54 of 54 (`docs/reviews/mesh-batch2-rehearsal.md`).

**4e. Daniel's follow-up (2026-11-02 answers): the Fighter and the crowd backdrop, and the crowd's facing (meshes2, 2026-11-03).** Screenshot ids as in 4b.

| Asset | Before | Rolls | Evidence | Verdict |
| --- | --- | --- | --- | --- |
| `Fighter` (8 shells) | 9,598 | 3: 5,750 (FT1), 6,106 (FT2), 5,794 (FT3) | `1793685031592-0kylgh` (3/4: old, FT1, FT2), `1793685101722-epfjku` (front at 5 studs: old, FT1, FT2), `1793685219601-t190bz` (old, FT3, FT1) | **all three rejected, the old shell stays.** FT1: marquee plate small and thin, three buttons for the old four (two joysticks instead of one); FT2: two buttons only, thin marquee; FT3: joystick and four buttons right, but the marquee plate is a smudged green blob on a coral box (the sign plate would have no clean area to fit). Each loses a feature of the checklist, so by the protocol the old shell is kept. The saving not taken: about 3,800 per shell, 31,000 placed, about 7,700 at the arena mouth |
| `CrowdBackdrop` (12 panels) | 932 | 2: 412 and 404 | `1793684939229-dgo762` (old right, roll 1 left), `1793685124772-6e34xk` (old right, roll 2 left) | **both rejected, the old panel stays.** Roll 1 is a muddy purple with dark silhouettes (the pale crowd on blue is the screens' point); roll 2 lost the crowd and kept a fringe of hands. About 6,000 not taken |

So the arena mouth at r96 stays at **293,394** (target 250,000, 43,394 over); the placed total stays at 915,184. What is left to trade, in the order I would take it: both fan variants at 450 (about 20,000, drops the V-arm variety: Daniel said not to), the heavier cabinets of `CabinetUpright_pastel` and `CabinetUpright` (about 19,500 and 16,200 in that view), the mouth rails (16,800), the giant joystick (11,700), a lower `StreamingTargetRadius` set in the Workspace properties (not scriptable from a plugin).

**Crowd facing (Daniel's bug, same day).** Audit of the 159 staged fans (the fans' facing vector against the direction to a focus point): against the thrust's middle (what `CrowdPlan` aimed at) mean 3.88, max 7.97 degrees; against the middle of the two stage marks, where the contestants stand and the cutscene cameras look (`MogShots.context` builds its `pair` frame there), mean 4.09, max 9.86; against the rotunda centre (`layout.arena.focus`) mean 16.5, max 38.3. Worst ten before (degrees from the marks' middle): Fan_018 9.9, Fan_135 9.7, Fan_024 9.7, Fan_136 9.4, Fan_043 9.4, Fan_155 9.3, Fan_101 9.1, Fan_117 9.0, Fan_027 9.0, Fan_067 8.9. **Cause:** the plan turned each fan toward the thrust's middle and then added plus or minus 8 degrees of random jitter (`noise(i, 1)`), so every fan was a few degrees off and the crowd looked ragged from the stage; the yaw maths (`atan2(-dx, -dz)` for a mesh whose front is -Z) and the balcony and tier code were right. **Fix:** `CrowdPlan.focusPoint` is the marks' middle, `Config.ArenaCrowd.YawJitter` is 0; staged fans after the rebuild: mean 0.004, max 0.03 degrees. `crowd.spec` asserts every fan within 3 degrees of that point, derived from `layout.hooks.stageMarks`. Screenshots: from the focus point `1793684351788-xjprjl` (the west tier and the balcony row all face the camera), from the west balcony `1793684352654-pt9n8d`, wide `1793684344324-bav7t0`. Rehearsal after the fix: 54 of 54 (run 2026-11-03-055348).

**Parts:** the staged venue is 4,049 parts (budget 5,000). The plan saves: lobby grout 23, food court checker 24, diner stools 18, diner tables 44, snack counter about 9, board tables 45 (72 -> 27), tunnel 0, prize wheel 14 (if the hero is used), reserved plates 0 (turned into decals): **about 175 parts saved**, +69 stool skins +36 other skins added: net about **-70 parts**. Zone counts stay under their budgets (lobby 411 of 500; food court 216 of 250; cafe 254 of 300).

**Instancing and LOD for repeated items (stools x69, chairs x18, benches x31):**
- one template, one `MeshId`, cloned: the engine shares the mesh and texture memory, so unique-mesh cost is paid once; only placed triangles scale with the count.
- set `RenderFidelity = Automatic` on every stamp (the engine switches to lower LODs by distance; hero meshes keep `Precise` only when under 10 on screen), `CollisionFidelity = Box`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `Anchored = true`, `CastShadow = false` on all decor skins; the stations' kept parts carry the collision and the prompt.
- stamps live inside the station or dress Model, so streaming (`Atomic` stations) brings the skin with its seat. Landmark meshes use `LevelOfDetail = StreamingMesh` where the skyline matters (wheel frame, CRT cluster).
- no second hand-made LOD asset except the crowd fan (700 tris). A flat "card" LOD beyond 60 studs is only worth it if the fans are still the largest line after the re-roll.

## 5. Quality rules (Daniel's; all meshes follow these)

1. **Inspect every generated model before it is used**, from the front, back, left and right, and a three-quarter view (quality lesson 10), with `screen_capture` in a review scene (`Workspace.MeshReview`, deleted after). List its flaws in a table (floating or unattached parts, smeared or peeling textures, holes, missing sides, wrong facing, odd proportions, off-palette colours, text or logos) and **re-roll the bad ones**. Never approve on the first look. At most 3 rolls per asset: then fall back (section 6) and say so in the report.
2. **Scale to measured bounds.** The generator ignores requested proportions. Measure the template's `GetBoundingBox`, then scale uniformly to the target height or to the footprint of what it skins (stool seat top at the kept `Seat`'s top; table top flat at the `TableTop`'s top).
3. **Front is -Z.** Check the look vector of every template and store `Front = -Z`, `Tris`, `Stage = MR1`/`MR2`/`MR3`, `Hero` as attributes. The generator leaves results tilted about 34 or 45 degrees: re-orient with `PivotTo(CFrame.new(pos))` before reviewing.
4. **Fits the zone's sub-aesthetic** (`docs/venue-aesthetic-map.md`): the asset's colours come from the palette tokens listed for the zone; the diner is warm and bright, the arcade dark, the Prize Hall dark with warm neon. No cream plates, Gold only for tickets, Cyan only as a thin glow line.
5. **A skin never changes gameplay.** Seats keep their names, tags, attributes and prompts (`SnackStool1..6` and the `SnackStool` attribute, `Seat1/Seat2`, `TableTop`); the skin is anchored, non-colliding, non-querying. `contract.json`, the rehearsal's seat registration and the Snack Bar menu opening on sit must still pass.
6. **Original and clean:** no text or logos on any mesh (words are SurfaceGui), no real brands, no slot-machine or casino shapes; glow is a Neon part or a light, never baked.
7. **Hero count:** at most 5 heroes over 12,000 tris (section 4). Everything repeated is low-poly. **Generation is Roblox Studio's `generate_mesh` / `generate_material` only** (the 3D modeler is not used, Daniel 2026-11-02); 3 rolls per asset, then parts.
8. **Done means measured:** a screenshot at 5, 15 and 30 studs per family before and after, the triangle count by `Tris` attribute, the part count per zone, the sightline rays still clear (23 of 23), the rehearsal green.
9. **One roll recorded per asset** in the report: the prompt text, the roll number, the flaws and the verdict (same format as the VR6 per-asset flaw table).
10. **Triangle cuts must not degrade the feel** (Daniel, 2026-11-02). Measure the streamed-in count first and cut only to reach 250k at the worst view; cut unseen detail (backs, undersides, interiors, distant repeats) before anything the player sees up close; every re-roll that lowers a cabinet's triangles is A/B checked against the current look (screenshots at 5 and 15 studs, front and three-quarter) with the feature checklist of section 4, and is rejected if it loses a feature (marquee, bezel depth, control deck, joystick and buttons, coin door, silhouette).

## 6. Build approach

**Pattern:** the VR4 to VR6 pattern: a pure plan in `src/shared`, a dresser in `src/server`, a spec in `tests/specs`, templates in `ServerStorage.ArcadeKit` (stored in the place, not git, like the other generated meshes), all behind flags in `Config.Venue` (default false; `scripts/studio/venue-v2.luau` switches them on for the staged copy), and a count/measure script in `scripts/studio/`.

| New file | Job |
| --- | --- |
| `src/shared/SurfacePlan.luau` (pure) | maps every zone to a floor variant, a wall variant, `StudsPerTile` and a tint token from `VenuePalette`; the S1 to S11 table as data |
| `src/server/SurfaceDress.luau` | applies `MaterialVariant` + Material + Color to `FloorPiece`, `GroundPiece` and `Wall_*` parts by zone; if a variant is missing from `MaterialService`, keeps the colour and warns once (generated materials live in the place, not git: `Venue.upgradeArcade` already does the same for `ArcadeCarpet`); idempotent |
| `src/shared/FurniturePlan.luau` (pure) + `src/server/FurnitureDress.luau` | the F-list: for each seat or table, where the skin stands (offset, yaw, scale from the part's own size), and the new part lists (counter modules, DinerTableSet positions); the skins follow `VenueKit.skin` (scaled, anchored, non-colliding, Screen/Seat kept); a missing template falls back to the part-built version and warns once |
| `tests/specs/surfaceplan.spec.luau`, `furniture.spec.luau` | every zone in `ZoneAesthetics` has a floor and a wall; at most 10 variants; every kept seat name and attribute is preserved (the 69 + 6 + 18, `SnackStool1..6`); skins are inside their footprint and clear of aisles; part counts under the zone budgets; every colour is a `VenuePalette` token |
| `scripts/studio/mesh-audit.luau` | Edit datamodel: per template bounds, `Tris`, front vector, flaws prompts; per zone part and triangle counts; the streamed-in triangle sum at three viewpoints |

**Flags:** `Config.Venue.SurfaceMaterials` (batch 1 S-items), `Config.Venue.SkinSeats` (F1, F3, F6), `Config.Venue.DinerCounter` (F2, F4, F5), `Config.Venue.PropsV2` (batch 2 and 3). A flag can be switched off for a single item the same way as `Config.ArcadeSigns.Disabled` (quality lesson, "small removals use a config switch").

**Sequencing and conflicts:** the palette agent holds `LobbyPlan`, `PrizeHallPlan`, `VenueBlockout`, `VenueV2`, `ArcadeDress`, `ArenaDress`, `VenueKit`, `SignStyle`, `Config` and `docs/venue-aesthetic-map.md` right now. **Start batch 1 only after the palette commit lands**, then claim the files; the new `SurfacePlan` / `FurniturePlan` files do not clash. Generation (Studio, templates in `ArcadeKit`) can start earlier, under the Studio lock, with the palette hexes pasted from the doc once it exists.

**Studio steps per batch:** take the Studio lock for a short stretch; make the review scene; generate 2 to 3 assets at a time (`async: true`, `wait_job_finished`), review, re-roll, store in `ArcadeKit` with attributes; then `venue-v2.luau` rebuild with the flag on; run `mesh-audit.luau`, `lobby-check.luau`, the rehearsal (`studio-rehearsal` skill); back up with the venue backup (the venue-backup script does not yet save `MaterialVariant`-tinted `FloorPiece` details beyond MeshId/TextureID names: confirm "MaterialVariant names" are saved, as VR0 added). **Save the place (.rbxl) so the new `ArcadeKit` templates and `MaterialService` variants exist in the file: only Daniel can do this** (generated assets live only in the place).

## 7. Risks

| Risk | What to do |
| --- | --- |
| **The generator turns furniture into the wrong thing** (the diner counter came out as a booth seat twice). | Describe by shape, not function: avoid the words counter, diner, booth, seat in the counter prompt; "a long low rectangular cabinet, one piece" with a ratio and an explicit negative list ("no seats, no cushions, no stools, no cutouts"); set `size` to the real bounding box; use `segmentation: explicit` with part names; ask for a short module (6 studs) and tile 5 of them (the generator ignores "long": the truss came out as 16 segments); a plain closed cabinet first and detail as parts. **Fallback after 3 rolls:** keep the part-built counter body, replace only what generates well (stools, machine, napkin dispenser), and use a `Plastic`/Metal material on the edge. There is no other fallback (no 3D modeler: Daniel, 2026-11-02). |
| `generate_texture` (retexture) fails ("User is not authorized to access Asset") | Never rely on retexture; put the colours in the prompt and re-roll. This is why `BenchB` is a re-roll, not a recolour. |
| Rate limits ("Too Many Requests" at 5 async) | 2 to 3 at a time. About 1 to 3 minutes per generation. Spread the batch over a session. |
| A stool or chair skin does not match its seat (height, position) and a player sinks into it or floats | Scale to the kept Seat; measure with `execute_luau`; the sit check (`("seat", ...)` on a stool, and the Snack Bar menu opening on `SnackStool3`) is part of acceptance. |
| MaterialVariant tint/tile problems (a tint multiplies a dark texture to black; the repeat shows) | Generate neutral light materials; set `StudsPerTile` per surface; test on one wedge first; keep a colour fallback. |
| The 10-variant cap | One `WallPanel` variant for every wall (tinted); do not add an 11th. |
| Triangle budget | Section 4: cut the cabinets and fans, cap repeated props at 1,200, measure the streamed-in count before and after. |
| Generated assets belong to Daniel's user, not the group | Verified loading for the group's experience on 2026-11-02 (memory note); same for the new templates. |
| Palette churn | Prompts are written with token names; hexes pasted at generation time from the final doc; `venuepalette.spec` forbids raw `Color3.fromRGB` in dress files. |
| Studio is shared | One Studio user at a time: short stretches under the lock, release after each; Edit datamodel only; no playtest until the batch's rehearsal. |
| A generated mesh is flawed in a way the review misses | The per-asset flaw table in the report; `ui-reviewer` / `code-reviewer` check the table and three screenshots per family. |

## 8. Time and cost

Cost is Studio generation (no paid tools are used: `generate_mesh` and `generate_material` are free to use in Studio) plus Claude session time. Estimates (wall clock; one agent, one Studio user, 3 generations at a time, 1 to 3 minutes per generation, a flaw review of about 2 minutes per roll):

| Batch | Templates / materials | Rolls | Generation | Reviews and re-rolls | Code, specs, staging | Total |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 8 + 8 | about 42 | about 35 min | about 80 min | about 4 to 5 h | **about 7 hours** (one long session, or two) |
| 2 | 7 + 2 | about 22 | about 20 min | about 45 min | about 2 h | **about 3 to 4 hours** |
| 3 (VR7) | 16 + 0 | about 40 | about 35 min | about 80 min | about 6 h with VR7 itself | **about 8 hours** |
| **All** | **31 + 10** | about 100 | about 1.5 h | about 3.5 h | about 12 h | **about 18 to 19 hours** |

Generation is the cheaper half: review, scaling, placement and the rehearsal dominate. Cost in money: **0** (Studio generation only; the 3D modeler is not used: Daniel, 2026-11-02). Cost in risk: the diner counter is the only item with a real chance of failing after 3 rolls.

## 9. Evidence: screenshots taken for this plan

Edit-daylight views of the staged venue (X offset +1000), saved by the Studio MCP in `C:\Users\danie\.claude\projects\C--Users-danie-dev-roblox-game\e71d39a8-9b01-4c65-aaf7-71919a149f09\tool-results\` as `mcp-Roblox_Studio-blob-<id>.jpg`. Annotations are the offenders visible in each.

| Distance | View | Id | What is wrong |
| --- | --- | --- | --- |
| 30 | Spawn looking at the tunnel | `1793671503464-0bgoe3` | flat white lobby floor (S2); tunnel walls are flat pink slabs (S8, F17) |
| 30 | The plaza from the tunnel exit | `1793671524512-yfkruw` | the whole floor is flat grey (S1); grey columns (S10) |
| 30 | Tunnel from its lobby end | `1793671567544-javwyk` | pink slab walls, pink pilaster, the grey totem box (F17) |
| 15 | Snack bar, from 15 studs | `1793671512461-vjy5xe` | box counter (F2), cylinder stools (F3), white floor (S3), grey wall |
| 15 | Board table | `1793671517747-dvaq57` | tabletop on a brick leg, brick chairs (F6) beside the accepted generated booths |
| 5 | Snake stools next to the generated cabinets | `1793671612509-a5fmh3` | grey slabs on a post (F1) |
| 15 | Raceway cabinets | `1793671594108-zqt9pu` | grey seat slabs, grey wall, grey column |
| 15 | Show Lounge | `1793671575625-n93ykr` | blank stage deck, ramp, one purple box (F11) |
| 30 | Sky Climb tower | `1793671577725-rbg8mv` | a green box (S8, 1c) |
| 15 | Jam Rooms | `1793671585658-oz0bl0` | a magenta box, empty grey room (1c) |
| 30 | Arena tiers | `1793671583598-xiungs` | grey tier slabs, bare stage floor (S5, S6, S11) |
| 15 | Prize Hall | `1793671619814-vzgdlu` | wheel built from plain discs (F10), pink/blue benches (F7), flat plum floor |
| 15 | Retro Corner | `1793671622107-u5soj9` | yellow box for the CRT cluster (F22), grey slab seats, white translucent slot plates (F18) |
| 15 | Video Alley | `1793671614540-ouqf5y` | grey stool slabs, violet pylon box, pale floor |
| 5 | Lobby bench and planter | `1793671591575-8mw46n` | the accepted planter is good; the bench is off-palette |

## 10. Decisions (Daniel, 2026-11-02)

1. **All three batches approved, with a cap of 3 rolls per asset, then fall back to parts.** (About 100 rolls over the plan; batch 1 about 42.) Order: batch 1 first, then VR7 on top (batch 3).
2. **No 3D modeler agent at all.** `generate_mesh` / `generate_material` in Roblox Studio only, with the techniques already used (explicit part names, a size box, the style boilerplate, the flaw review, re-rolls). The diner counter's fallback is **parts plus the generated stools and machine**, not a modeler. Every earlier "3D modeler candidate" is removed from this plan.
3. **Triangle cuts only with care:** "be very careful that the cabinet details you cut don't impact the feel of the experience". So: measure the real streamed-in count at the worst views and treat **250,000** there as the cap, cutting only what is needed to reach it; cut distant, repeated or unseen detail first (the fans toward 700 tris if they still read as people; backs, undersides and interiors of cabinets); A/B every cabinet re-roll against the current look at 5 and 15 studs, front and three-quarter, with the feel checklist (marquee shape and glow, bezel depth, control deck, joystick and buttons, coin door, silhouette); reject any re-roll that loses a feature (section 4).

## 11. Proposed quality lessons (not added: `docs/quality-lessons.md` is claimed by the palette agent; add both rows when that claim is released)

| Date | Daniel said | Rule | Applies to | Check |
| --- | --- | --- | --- | --- |
| 2026-11-03 | "there are a lot of basic objects that need to be replaced with proper meshes like the bar counter, bar stools, some of the chairs and tables, carpet, and many others" | A recognisable real-world thing (a stool, a table, a counter) is never left as boxes and cylinders, and no large surface is left in the default grey: every floor and wall gets a material from its zone's sub-aesthetic, and a station's seat gets a skin like its cabinet gets a shell. A generated material that exists in the place (`ArcadeCarpet`) must be applied by the staged venue's builder, not only by the old venue's upgrade. A stage is not done while any `Landmark_*` blockout box or box furniture is visible in the zone it dresses. | art builders, `ui-reviewer`, `playtester`, `code-reviewer` on art cards | `scripts/studio/mesh-audit.luau` lists visible grey blockout parts, plain-colour floors and walls and box seats per zone (target: none for a zone marked dressed); `surfaceplan.spec` and `furniture.spec` |
| 2026-11-02 | "be very careful that the cabinet details you cut don't impact the feel of the experience" | Triangle cuts must not degrade the feel: measure the streamed-in count first and cut only to reach the cap (250k at the worst view); cut unseen detail first (backs, undersides, interiors, distant repeats); A/B every re-rolled cabinet against the current look at gameplay distance (5 and 15 studs, front and three-quarter) with a feature checklist (marquee shape and glow, bezel depth, control deck, joystick and buttons, coin door, silhouette); reject a re-roll that loses a feature. | art builders, `ui-reviewer`, `playtester`, `code-reviewer` on art cards | A/B screenshot strips and the ticked checklist in the per-asset table; `scripts/studio/mesh-audit.luau` streamed-in numbers before and after |

**4e. VR8 follow-up (2026-11-03).** Done: `LaneWood` (S7, the Sports Court floor, tint RosewoodLight) and `StadiumTier` (S11, the 124 bowl tier wedges, tint Violet) generated with `generate_material` (asset ids in the place's MaterialService; the prompts: polished maple court boards; stadium seating-tier concrete, fine speckle and expansion joints) and wired in `SurfacePlan` (ten variants, the cap, `Reserved` is empty now); the reserved-slot plates (F18) became opaque Trim pads with a half-lit Violet inset (`Lit_Reserved_*`) instead of 0.3-transparent glass: a Decal needs an image asset and `generate_texture` only re-textures meshes, so the inset is parts (28 parts in the Arcade, the claw slots keep their plain platform). Still open, in this order: the 36 plush and gift boxes (F9), the six arena mouth stanchions (F20), the palette-drift re-rolls of the crate stack, the shelving unit and the fountain (blue caps, bucket and pool water baked into the textures; the balloons are tinted Magenta in the plan), and the lounge side of the lobby and cafe wall veneers. None of the open ones was generated: the session spent its budget on the living venue and the performance pass.
