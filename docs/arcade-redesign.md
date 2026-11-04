# Venue redesign: the Arcade as the main building (staged plan)

Status: **approved by Daniel, 2026-11-01** (answers below). Build starts with VR0.

**Status update 2026-11-04 (workflow clean-up, `docs/cards/playtest-feedback-2026-11-04.md`):** the redesigned venue is the live layout since VR9 (`79cd9ee`, `Config.Venue.Layout = "redesign"`). Decisions since this plan was approved: (1) the game is **The Aura Arcade** and the duel an aura battle (text only, `a4d0155`; ids and saved keys keep "mog"); casual battles run in private rings and the arena stage is for tournaments only (`eefa76f`); (2) **the Show Lounge, the Jam Rooms and Sky Climb are to be removed** and replaced by a small arcade annex like the other annexes (Daniel, 2026-11-04; queued behind the roof, now done; no card yet, so sections 1b, 4 (VR7) and 5 (the `showlounge_parts`, `jamrooms_parts` and Sky Climb rows) describe them as built until that card lands: Trello Backlog card 111); (3) the HUD was rebalanced (Spin! bottom right with a halo, Goals above Gift, the door "Arena" is now "Battle"); (4) every doorway keeps 8.5 studs clear (`Config.Venue.DoorClearance`); (5) the roof is continuous (`ae68b65`, then `666d4e3` RoofPlan and `a9d8e90` applied to the saved venue: audit 0 uncovered cells, 0 open wall joints, 0 sky points; the place still has to be saved and published); (6) the games UI refresh uses one set of image assets, which reverses decision D10 of `games-ui-overhaul` (icons in code now, PNGs later). Sections 5c and 5d record the crowd and floor passes. Open: the arena crowd is still two male fan meshes (`docs/cards/arena-crowd-diversity.md`); no visual gate has been closed for the HUD, the aura plate or the Style menu (card 116).

**Answers (Daniel, 2026-11-01):**
- **Where to rebuild: in the LIVE place, after a backup** (not in a copy). So every stage starts with a fresh `venue-backup.luau` export and a saved place, the new venue is built beside the old one (the +1000 X blockout rule) until the VR9 cutover, and the live venue stays playable until then. `Venue.ensure()` still never rebuilds a whole venue in a live server.
- **Size, theme and merging: yes to all** (480 x 390 venue, 280 x 330 Arcade, 80s mall theme, Show Lounge merge, Balcony dropped for the arena balcony, wheels and prize counter inside the Arcade, spawn facing the Arcade entrance).
- **Hero assets:** Studio generation only for now (detailed prompts, 12-20k triangles, named parts, best-of candidates); decide on paid 3D-modeler credits after the first private publish. Test result 2026-11-01: a detailed prompt with 15k triangles and 7 named parts is far better than a short prompt at 4k (see `ServerStorage.ArcadeKit.CabinetB`).
- Claws: reserved zone only; gameplay is card CLAW1 (paid-random rules).
- The remaining questions in section 7 take the plan's recommendations unless Daniel says otherwise. Replaces `docs/arcade-overhaul.md` (AO1 is built and stays in the old place, but AO2-AO8 are cancelled) and the zone map in `docs/venue-plan.md` sections 1-3 and 7. Nothing in this plan is built yet.

**Daniel's decisions (2026-11-01):**
1. The arcade and the Mog Arena are too small and too basic. Make them larger, with the feel of a real-world arcade, "entirely different from what it is now".
2. The whole venue is rebuilt around the arcade, which becomes the main building. The café, snack bar, lounge, stage, jam rooms, sky climb, photo corner, prize counter and lobby all stay as features, but they may be moved, resized or merged.
3. The look is a neon 80s arcade with a polished Roblox look: layered lighting, signage, props, ceiling and floor detail, and atmosphere.
4. The mog becomes a directed interactive cutscene (`docs/mog-cutscene.md`, being written in parallel), so the arena is built as a film set.
5. A prize-claw zone is reserved for CLAW1, a ticket prize option alongside the wheels. It needs its own card, published odds and the same policy gates as the wheels.
6. Claude makes the assets with Studio's generators. Hero pieces may go to the 3D modeler. Only one agent uses Studio at a time.

**Theme in one line:** *a neon 80s mall arcade at night.* The lobby is a mall promenade (terrazzo floor, palms, skylights, a storefront per zone). The Arcade is the big anchor store at its head, with a sunken arena bowl in the middle. The café and food court stay warm and bright, so the neon reads as special.

Coordinates use the same rules as before: north is -z, floor y 0, walk 16 and sprint 26 studs/s. **New footprint:** x -240..240 and z -200..190 (480 x 390, 1.46x today). The Arcade grows from 140 x 260 to **280 x 330, about 2.5x** today's area.

## 1. Master plan

> **Revised 2026-11-01 (layout v2, game-designer), after Daniel: "make sure that the layout resembles a real arcade and isn't just a giant square."**
>
> **What changed:**
> - 1a-1e are rewritten. The axis-aligned rectangles are gone:
>   - the main loop is an octagon round an octagonal arena rotunda;
>   - zones are hexagons, wedges, L-shapes and bays;
>   - the clusters are arcs, chevrons, herringbones and a racing fan.
> - New spaces: a low entrance tunnel that opens into an atrium, a Raceway and a dark Video Alley behind a light-lock.
> - Level changes: the Prize Hall is raised and the balcony is reached by ramps.
>
> **What did not change:** the 480 x 390 limit, the 280 x 330 Arcade box, all 29 station names, every reserved slot, the Prize Hall by the entrance, the bowl as a film set, and the stage marks, screen and pad.
>
> **Where the numbers live:** `docs/venue-layout-v2.md` is authoritative for coordinates (zones as polygons, aisles, walls, columns, cabinet rows and arcs, the rotunda, hooks, walk times and the hand checks). It also lists the changes needed in `VenueLayout.luau` and its spec.
>
> The old rectangle plan below the line is replaced, not kept.

### 1a. Map (north up; roughly 5 studs per column and 10 per row; `docs/venue-layout-v2.md` is authoritative)

```
       x-240        -150 -118     -40      0     44        100       156  176 192  214    240
z-200    /-----------+----+---------+--------------+-------------------+----------------\
        / JAM ROOMS  |BACK| SKY     | RETRO CORNER |    BACKSTAGE      |   PARTY BAY      \
       |  [J1]  [J2] |HALL| CLIMB   |  low, 14 high|  green room       |  glass, open      \
       |     (G)     |    | (L) (*) |  6 cabinets  |  tunnel v (under  |  arch, no door    |
z-150  |             |    | tower   |  arc round   +--CHAMPIONS wall---+  BB arc + shuffle |
       |             +----+         |  the (CRT)    \  ====N loop====  /  echelon     ___/|
z-118  |                  |         +------.  \arch\/                \/ /arch/______/    |
z -90  +--gate------------+---------+SPORTS '.  \ NW  .--screen--.  NE \ |VIDEO ALLEY    |
       | SHOW LOUNGE                | hoops //  \  / /  STAGE    \ \  /  |(dark, 14 high)|
       |  (P) stage + runway, west  | ////     W| | (  thrust    ) |E    | N arm  ///    |
       |  sunken dance floor   B <==|====== ===|=|=( ( PIT (O) ) )=|=====|=lock> RunEsc )|
       |  couch terrace +4          | air      | |  (tiers  tiers) |     | S arm  \\\    |
       |                            | hockey   SW \  '--mouth--'  / SE   |    spine |    |
z   6  +-------+--gate--+----------.+ //       \  \_[bridge]_/  /      +---door---+----|
       | BOARD  /|  FOOD COURT     | lanes ////  \==S loop=(pod)=/   RACEWAY: fan | PHOTO|
z  44  | CAFE  / |  (C) curved     +----------+   PLAZA (atrium 40) o of 4 rigs  | &REST|
       | (D)     |  counter,       | PRIZE HALL |  Snake   |axis| (j) o  facing   | nook |
       | 3 rugs  |  6 stools       | +1.2, claw |   arc    |    | (m)    the      |      |
z  94  | of 3    |  door A <=======|= ring (W) ==gold door=+====+ apron  plaza   |      |
z 130  +--gate---+--gate-----------+---door----+--\ TUNNEL /--------------------+-door-+
       |                  LOBBY PROMENADE (terrazzo, palms, skylights)   S spawn          |
z 190   \--------------------------------------------------------------------------------/
```
Key: `o` colonnade columns, (j) giant joystick, (m) ticket mascot, (W) prize wheels, (pod) podium, (O) challenge pad, (CRT) hanging CRT cluster, (*) Sky beacon, (P) proscenium, (G) guitar sign, (D) dice, (C) cone. The venue's NW and NE corners and its lobby corners are cut at 45 degrees.

### 1b. Zones (v2: polygons; exact points in `docs/venue-layout-v2.md` section 1)

| Zone | Shape and place | What it holds (v2) | Ceiling | Light |
|---|---|---|---|---|
| Lobby promenade | strip z 130..190, cut corners | spawn (100, 3, 170) facing -z; storefront gates for the café, food court, Prize Hall, Photo and the 72-wide tunnel lip under a curved canopy prow | 32, skylights | 4000K |
| Entrance tunnel (new) | funnel, 72 wide at the lobby to 30 at z 109 | the pinch: magenta tube ribbons, Top Scores over the lip | **18 to 16** | magenta |
| Entrance plaza | hexagon x 48..152, z 26..109 | the Snake arc (west, facing the tunnel mouth); the RaceApron loop round an island with the giant joystick (124, 60) and the ticket mascot (118, 80); the gold crossroads at (100, 94) | **40, atrium** | magenta fill |
| Raceway (new) | bay east of the plaza behind a 4-column colonnade | Mountain Racers 2 rigs plus 2 reserved, in a fan facing the plaza; a start gantry | 24 | racing blue |
| Photo and Rest | pentagon nook in the SE corner | photo booths (R2), benches, vending props; the Video Alley spine passes through to its lobby door | 16 | soft pink |
| Prize Hall | hexagon beside the tunnel, **floor +1.2** | the wheels at (4, 74) inside a **ring of 6 claw slots** (CLAW1); a curved prize counter (R4) on the west wall; a gold door on the 45-degree glass storefront; a lobby door and door A | 22 | gold, warm |
| Sports Court | heptagon on the west side | Basket Toss x3 in a sawtooth on the west wall; air hockey x3 in a herringbone; 6 Ramp Roll lanes at 45 degrees facing the loop's SW leg; 2 Bottle Splash slots; door B | 36 | cyan |
| Retro Corner | alcove wedge in the NW behind a partial wall with an arch | Snack Drop x3 and Tower Stack x3 in one arc round a hanging CRT cluster | **14** | sun yellow |
| Backstage | chamfered box on the north | tunnel under the north loop to the stage, green room, CHAMPIONS wall facing the loop | 20 | dim |
| Party Room | heptagon glass bay in the NE corner | Brick Buddies x3 in an arc, 3 Shuffle Slide slots in an echelon; an **open archway, no door** | 20, glowing | orange |
| Video Alley | dark capsule room on the east, light-lock entrance | RunEscape x3 in an arc facing the light-lock; Mole Mallet (north arm) and Target Gallery (south arm) in chevrons; a spine aisle | **14, black** | black light |
| **Mog Arena** | octagonal rotunda round (100, -58) | see 1d | **dome 72** | key spots |
| Board Café | pentagon (dice corner cut at 45 degrees) | 9 board tables (3 rugs of 3, unchanged), 4 party booths, dice (D) | 36 | 2700K |
| Food Court | heptagon with a 45-degree notch | a curved counter with the 6 `SnackStool` seats, cone (C); door A to the Prize Hall | 30 | 3000K |
| Show Lounge | non-convex, wraps the food court's notch | stage and runway on the west wall, DJ, sunken dance floor (-1.2), couch terrace (+4); door B | 34 | dim purple |
| Jam Rooms | pentagon on the venue's cut NW corner | 2 rooms of 40 x 40 (R8) | 16 | pink and cyan |
| Back Hall | box (a storeroom stays a box) | secret storeroom (R4) | 12 | none |
| Sky Climb | L-shape | the spiral and perch round the tower at (-78, -150), beacon y 62..66 | 72 | cool green |

**The Arcade** is the polygon (-40,-200) (210,-200) (240,-170) (240,130) (-40,130): its box is still 280 x 330, with the NE corner cut. The floor between zones (the loop, the gap round the rotunda) is Arcade floor with the dark tint.

**Cut or merged:** the separate Balcony zone (the arena balcony takes its role); the DJ arch as its own landmark (it joins the Show Lounge stage); the lobby prize walls with about 90 plush balls (the Prize Hall shelves replace them); the 48-lamp ceiling grid with 48 PointLights (zone fills replace it); the arena's 36 silhouette parts (a textured backdrop replaces them). All 29 stations stay.

### 1c. How the Arcade is zoned like a real arcade

*(v2, 2026-11-01.)* These are principles borrowed from real arcades, not copies of any one venue. The sources are listed at the end of this section.

- **The guest walks a loop, so build a racetrack, not a grid.**
  - Retail and arcade planners put the main path as a loop, with the draws placed along it. Here the loop is an **octagon** (16 wide, flats x 24 / 176 and z 18 / -134) round an **octagonal rotunda**, so each leg turns 45 degrees and no leg shows the whole floor.
  - Spokes at 45 degrees lead off the loop into alcoves. The leg ends are listed in `docs/venue-layout-v2.md` section 9.
- **A pinch, then a reveal.**
  - The entrance is a short, low tunnel: a funnel from 72 to 30 wide, with the ceiling dropping from 18 to 16. It opens into a **40-high atrium plaza**, and past that the **72-high dome**.
  - The tunnel is straight on purpose. From spawn it frames the arena screen like a keyhole, with the joystick peeking past one side.
  - The side wings (Snake on the left, the Raceway on the right) only appear as you step out. A winding tunnel would have hidden the attractor that spawn has to show (onboarding: face the first goal).
- **Attractors at the door, the cleanest machines first.** The Snake arc sits 6.6 s from spawn and faces the tunnel mouth. The racers stand in a lit fan behind a colonnade, the brightest corner of the plaza.
- **Rooms within rooms.** No bank of machines is a plain wall row; the clusters are:
  - a chevron of hoops and herringbone air hockey;
  - lanes at 45 degrees facing the loop (a real skee-ball bank faces the main aisle);
  - curved arcs facing a focal point (Snake, the Retro CRT, Brick Buddies, RunEscape, the claw ring);
  - echelons (shuffle tables);
  - two chevron arms in the dark room.

  Partial walls (the Retro arch, the light-lock baffles), a colonnade and the dome columns divide the floor without closing it.
- **Different rooms feel different (zoning by activity):**
  - the raised Prize Hall (dimmed to match the arcade since 2026-11-02: see VR5);
  - the low, cosy Retro alcove (14 high);
  - the black Video Alley behind a light-lock (its "VR-style dark room");
  - the glowing glass Party bay;
  - the tall Sports Court (36);
  - the dome.
  
  Japanese game centres use whole floors for one kind of game. Here the "floors" are alcoves with their own ceiling and light.
- **Level changes:**
  - the sunken pit (-4) and the stage (+2);
  - the balcony horseshoe at 16, reached by two ramps (one 45-degree bend each, open underneath with glass sides so they don't block the bowl), plus the **bridge** over the mouth that players walk under;
  - the Prize Hall is up two steps (+1.2).
- **Redemption is close but separate, and seen on the way out.** Operators disagree on whether the counter goes at the back or by the exit. We follow "on the exit route, visible from the play floor":
  - the Prize Hall is beside the tunnel, behind a 45-degree glass storefront with a gold door;
  - the claws ring the wheels, so every random prize stands next to the odds signs;
  - it is never between a new player and Snake.
- **Something at every aisle end.** Every straight run ends on a lit feature, never a blank wall: the stage, the Retro arch, the CHAMPIONS wall, the Party glass, the Video neon, the Raceway gantry and the lane marquees.
- **A playground, not a maze.** Casino "maze" design (low ceilings, short sightlines, hidden exits) is built to disorient. We take the opposite "playground" model, because the audience is young:
  - tall landmarks seen from everywhere (the dome ring, the scoreboard, the joystick);
  - every alcove's way out is visible from inside it;
  - wayfinding blades at every loop corner.
- **The party room is an open bay** with an archway and no door, so it never reads as a bookable private space (`docs/trends.md`: private spaces push the game toward the 16+ hangout label).
- **The retro corner** is the dimmest and lowest room, with wood-grain cabinets round a hanging CRT cluster.
- **The claw zone** has 6 slots in the Prize Hall and nowhere else, so random prizes stay next to the wheels and their odds signs, away from the skill games.
  - Until CLAW1 is approved, the slots hold benches and plants. There are no fake or non-playable claws.
- **Reserved slots.** The 20 Wave 1 and Wave 1b game slots are listed in the layout data (section 4, stage VR0). They are left empty or hold seating, never dummy cabinets.

### 1d. The Mog Arena (a bowl that works as a film set)

| Part | Spec |
|---|---|
| Bowl *(v2)* | an **octagonal rotunda** centred (100, -58). The rim is an octagon of apothem 56 (flats x 44..156, z -114..-2) and the pit an octagon of apothem 32 (64 x 64, y -4). 3 tiers of 8 rise 1.33 each on every side except the stage and the mouth, with a 3.5-high glass rail on the rim. 8 dome columns stand on the rim vertices, and the dome rises to 72 with an LED ring. From any loop leg at eye height (y 5) the stage shows above the rail, so **the arena reads from every aisle** |
| Mouth *(v2)* | x 86..114 on the S flat, a 1:6 ramp of 24 down to the pit |
| Stage *(v2)* | a hexagonal deck under the screen (`docs/venue-layout-v2.md` 7), top y +2, with wing stairs up from the NW and NE tiers. The **thrust** is x 75..125, z -90..-69 (VR3: widened from x 90..110 so the contestants stand 3x as far apart; its back corners sit on the wing stairs); the marks are (79, 2, -77) and (121, 2, -77), **42 apart** (was 14, at (93, 2, -74) and (107, 2, -74)), with 8 studs clear round them |
| Screens | the main screen is unchanged (44 x 24, centre y 34, z -114, facing +z). The scoreboard is centred over (100, -58). Ribbons are 40 wide on the balcony's inner faces |
| Balcony *(v2)* | an octagonal **horseshoe** (apothem 48..57, deck top 16, rail top 18.5) over the W, SW, S, SE and E sides, open toward the stage. Its S side is the **bridge** over the mouth (x 76..124, z -10..-1), which players walk under. Two 1:4 ramps on apothem 62 rise from the loop's W and E flats at z -82 and bend 45 degrees onto the diagonals, landing at y 16. They are open underneath with glass sides |
| Crowd | about 150 players can stand; 36 `CrowdSpot_NN` for the NPC regulars (West, East and South sides, `Tier` 1-3); the crowd backdrop texture goes behind the top tiers. **VR3 adds a fan crowd** (up to 160 animated MeshParts, its own budget, see the VR3 row and section 5) |
| Lighting | per mark a key, fill and back light (6 SpotLights), 2 screen SurfaceLights and 4 bowl fills, all without shadows; a "show mode" that dims the bowl fills during a cutscene, run client-side and cued by the mog events |

**Hook map.** The arena stays `Venue.Arcade.MogArena`, a direct child, because `TournamentService` and `RegularService` look there.

| Hook | Today | New place |
|---|---|---|
| `Podium.PromptAnchor` | (132, 3.2, -4.6) | *(v2)* (118, 3.2, 6): at the mouth's east jamb, on the apron between the rim and the S loop, facing the plaza. It moved off x 100 so it blocks neither the mouth nor the AisleSouth shot |
| `Stage` children with `Contestant` 1 and 2 | (125, 3, -35) and (139, 3, -35) | the thrust marks above |
| `Screen.Display.ScreenGui` with its labels | (132, 16, -43) | the main screen; the scoreboard and ribbons copy its labels on the client (a new `ScreenMirror` part, so TournamentService is unchanged) |
| `ChallengePad` with its `Contestant` marks | (140, 0.4, -20) | the pit floor at (100, -4, -46), with a 22-wide ring (VR3, was 14) and its two marks 18 apart (was 6), on FirstHint's route through the mouth |
| `Crowd.CrowdSpot_NN` | 10 spots | 36 spots, same attributes |
| `CameraSpots.CameraSpot_*` with `Look` | Wide, StageFront, PadSide, Reverse | the same 4 names, moved (Wide becomes the balcony bridge centre at (100, 22, -6) in v2; the other v2 moves are in `docs/venue-layout-v2.md` 8), plus proposed Crane (over the pit, y 30), BalconyWest, BalconyEast, AisleSouth, Shoulder1, Shoulder2 and Overhead. **`docs/mog-cutscene.md` owns the final list** |
| New | none | `Backstage.Tunnel` and `NextUpMarks` (the walk-on for a cutscene) |

### 1e. Sightlines

The default view from spawn covers about ±50°. Bearings are measured from straight ahead.

| From | What is seen | Check |
|---|---|---|
| Spawn (100, 3, 170), facing -z *(v2)* | the canopy prow and marquee; through the tunnel, the main screen framed by the pinch like a keyhole | The line to the screen centre is 9.1 high at the lip (lintel 18), 11.2 at the pinch (16), 20.5 over the S loop (soffit 32) and 22.5 at the bridge (rail 18.5). It clears all four. 77% of the screen and 73% of the scoreboard show from spawn |
| Spawn | the joystick, 12° right, peeking past the pinch's right pilaster | it crosses z 109 at x 113.3, inside the 85..115 opening |
| Spawn, turning left | the lobby storefront gates, the cone (C) and the café gate | The planters are 4 high |
| Tunnel mouth (the reveal) | stage and dome ahead; Snake arc 41° left; gold door 63° left; joystick 26° right; the racers 65-77° right as you step out | the lines to the rigs pass at least 10 from every colonnade column |
| Each loop leg | a lit cluster on the outer side; the bowl rail, the ribbons and the glass ramps on the inner side; a lit feature ahead at the 45° turn (1c) | |
| Food Court door A | along the gold PrizeWalk: the counter, the wheels, then the gold door framing the plaza | |

The Sky beacon can no longer be seen from spawn, because the Arcade facade blocks it. It shows from the west half of the lobby and from inside the West wing. This is an accepted trade, because spawn faces the main building. **Walk times from spawn:**

| Destination | Walk (v2, computed in `docs/venue-layout-v2.md` 11) |
|---|---|
| Snake | 6.6 s |
| Racers (Raceway) | 8.2 s |
| Arena mouth | 10.3 s |
| Prize wheels | 10.9 s |
| Board Café | 18.0 s |
| Video Alley | 18.4 s |
| Sports Court | 19.4 s |
| Show Lounge | 19.6 s |
| Party Room (alcove) | 24.8 s, or 15.3 s sprinting |
| Retro Corner (alcove) | 25.5 s, or 15.7 s sprinting |
| Jam Rooms (worst case) | 27.2 s, or 16.7 s sprinting |

The rule is that main zones are 20 s or less and every zone is 28 s or less. The four original targets (6, 10, 18 and 27 s) still hold within 1 s.

**Sources for 1c (principles only, no brands copied):**
- [Pinnacle, amusement game floor strategies](https://grouppinnacle.com/amusement-game-floor-strategies/): place draws on the paths guests already walk; the first view sets the tone; avoid dead zones; light contrast steers traffic.
- [Unis, redemption counter setup guide](https://shop.unistechnology.com/blogs/news/redemption-counter-setup-guide-how-to-design-stock-and-optimize-your-fec-s-most-profitable-square-footage): put the counter on the exit route.
- [Betson, well-merchandised redemption](https://www.betson.com/?p=50084): make the prize wall visible from the game rows.
- [IAAPA education session](https://iaapa.org/news-funworld/expo-2025-edusession-effective-arcade-operation): guests move in loops.
- [Auburn, racetrack aisle networks](https://etd.auburn.edu/handle/10415/1479): retail racetrack aisles.
- [japan.travel, game centers](https://www.japan.travel/en/guide/game-centers/) and [Namco Akihabara](https://www.kanpai-japan.com/tokyo/namco-akihabara): one game type per floor.
- [Gizmodo on casino design](https://gizmodo.com/how-casinos-use-design-psychology-to-get-you-to-gamble-1667182023) and [e-architect](https://e-architect.com/articles/the-changing-face-of-casino-design): maze versus playground design; we use the playground model.
- Round1 listings ([Chandler](https://www.chandleraz.gov/news-center/round1-bowling-arcade-coming-chandler-fashion-center), [Lincoln](https://classcub.com/provider/round1-bowling-arcade-lincoln-ne)): the mall-anchor mix of a prize room, VR and party rooms.

Most of these are industry or vendor pages, so treat them as practice, not evidence.

## 2. Look bible v2

**Palette.** The `VenueStyle` tokens from AO1 stay: Carpet, Wall, Body, Trim, Magenta, Cyan, Purple, the game colours, and Gold for tickets only. The new tokens:

| Token | Hex | Use |
|---|---|---|
| `Terrazzo` | `#E9E2D6` | the lobby floor base, with pink, teal and black chips |
| `Mall Teal` | `#2FB8AC` | lobby trims and gates |
| `Warm Wood` | `#7A5438` | café |
| `Diner Red` | `#C8323C` | food court |
| `Ink` | `#0B0914` | ceilings in the Arcade |

The Arcade keeps the ratio of 80% dark, 15% mid and 5% neon. The West wing turns it around: light surfaces with neon only as accents.

**Materials.** There are 10 MaterialVariants or fewer:

| Material | Where |
|---|---|
| Arcade carpet | the Arcade floor (AO1's) |
| Terrazzo | the lobby |
| Stage gloss | the stage and thrust |
| Black rubber | the pit and the ramps |
| Café planks | the café floor |
| Food-court checker | the food court floor |
| Cabinet laminate | cabinet sides |
| Lane wood | the Ramp Roll lanes |
| Brushed metal | rails and trusses |
| Acoustic tile | the café ceiling |

Meshes are flat and hand-painted with one albedo map. There is no text or logo in any mesh or texture, and glow is never baked into a texture.

**Lighting layers.** Each layer is cheap on its own; together they make the look.
1. **Global:** Future lighting, ClockTime night, gentle `Atmosphere` haze for depth, and the existing Bloom.
2. **Zone grade:** client-side, per zone. This extends AO1's `ArcadeLook` tint to a list of zone rectangles, each with an ambient and a `ColorCorrection` (the Arcade is dark, the Prize Hall dark with a warmer tint (Daniel, 2026-11-02), the café warm, the lobby neutral).
3. **Practicals:** Neon marquees, screen SurfaceLights and floor LEDs do the visible glowing.
4. **Fills:** one shadowless PointLight per cluster.
5. **Keys:** SpotLights in the arena and on the Show Lounge stage only.
6. **Fake light shafts:** Beam objects with a soft gradient under ceiling spots and the dome ring, at most 24. They give volume for almost no cost.
7. **Accents:** underglow on cabinets and benches, and a cove strip on the ceiling edges.

No light casts shadows. Nothing flashes faster than 3 times a second, and no full-screen strobes.

**Signage.**

| Sign type | Where and how |
|---|---|
| Storefront sign | one per zone gate, hung on chains, as a lightbox with a neon tube frame |
| Wayfinding blades | double-sided, hung over the loop corners: "ARENA ↑", "PRIZES ←", "PARTY →" |
| Cabinet marquees | in the game's colour |
| Ribbon boards | on the arena balcony |
| Posters | framed original poster art: generated textures without letters, with the titles as SurfaceGui |

- All text is SurfaceGui: the `Arcade` font for machines and `FredokaOne` for zones.
- Zone signs are 12 characters or fewer.
- Names are original only.

**Ceilings.**

| Zone | Ceiling |
|---|---|
| Arcade | exposed black ceiling at 56; a truss grid with hanging Memphis-style neon shapes (triangles and squiggles) over the clusters; ceiling rings over the loop corners |
| Arena | a dome opening to 72 with an LED ring lantern |
| Lobby | skylight panels at 32 |
| Café | acoustic tiles at 36 |
| Show Lounge | a light-batten grid |

**Floors.**

| Zone | Floor |
|---|---|
| Arcade | cosmic carpet; a cyan LED chase on the loop; the gold path to the Prize Hall; a black rubber apron in front of every machine (a cue for where to stand) |
| Lobby | terrazzo with a compass inlay at the spawn |
| Food court | checker tiles |
| Café | planks with rugs |

**Props (dressing, not interactive):**
- benches
- bins
- a ticket-muncher counting machine in the Prize Hall
- original vending machines
- water fountains
- stanchion posts and rope at the arena mouth
- speaker stacks
- cable trays
- palm planters
- the film-set dressing: a camera dolly on a short rail and a crane arm (both decor), and a control desk in Backstage

**Ambient life** (at least one moving thing in every view):
- attract loops on idle screens
- the loop LED chase
- the ceiling colour drift
- NPC regulars playing and walking
- highlights on the scoreboard between mogs
- a quiet sound bed per cluster (approved `Sfx` only)
- a ticket pop on a paid win
- slow dust in 2 light shafts

**Never:** slot-machine or coin-pusher shapes, chasing bulbs around a wheel, "jackpot" words, casino red and gold, countdowns on anything paid.

## 3. Asset list

"Tris" is `maxTriangles` for `generate_mesh`. In the Source column, **GM** is generate_mesh, **GT** generate_texture (retexture with a reference image, Quality mode), **MAT** generate_material, **PROC** generate_procedural_model and **3DM** the 3D modeler agent (only with paid Tripo credits, Q5). Every mesh prompt gets the same style boilerplate:

> chunky rounded stylised, flat hand-painted, no text, no logos, segmented parts: body / trim / screen-hole

| # | Asset | Hero? | Source | Prompt direction | Tris | Pri | Stage |
|---|---|---|---|---|---|---|---|
| 1 | Arcade carpet (exists, AO1) | filler | MAT | dark navy, small neon cosmic shapes | n/a | P1 | VR2 |
| 2 | Terrazzo | filler | MAT | cream terrazzo, pink, teal and black chips | n/a | P1 | VR2 |
| 3 | Stage gloss, black rubber, checker, planks | filler | MAT | one prompt each | n/a | P1 | VR2 |
| 4 | Upright cabinet shell | **hero** | GM then GT | tall marquee box, angled control deck, empty screen hole | 6k | P1 | VR2 |
| 5 | Wide cabinet shell (2 seats) | **hero** | GM then GT | the same family, wider, two control sets | 7k | P1 | VR2 |
| 6 | Wood-grain retro cabinet | hero | GT on #4 | the same mesh, a walnut laminate texture | n/a | P2 | VR4 |
| 7 | Racing rig | **hero** | GM | low curved dash, 2 seat pods, big hood | 12k | P1 | VR4 |
| 8 | Hoop machine | hero | GM | ramp, net cage, rounded frame (colliders keep the Sim sizes) | 8k | P2 | VR4 |
| 9 | Air hockey table | hero | GM | raised rails, thick legs | 4k | P2 | VR4 |
| 10 | Arena stage, proscenium and thrust kit | **hero** | GM and parts | stepped deck fascia, light-box edges | 15k | P1 | VR3 |
| 11 | Centre-hung scoreboard | **hero** | GM | 4-sided screen cube, chunky bolts, empty faces | 6k | P1 | VR3 |
| 12 | Main screen frame | hero | GM | chunky LED frame 44x24, no screen | 3k | P1 | VR3 |
| 13 | Bowl rail section | filler | GM | glass rail module with a rounded metal cap | 1k | P1 | VR3 |
| 14 | Bleacher tier module | filler | PROC | stepped bench module with nosing channels | parts | P1 | VR3 |
| 15 | Lighting truss and spot can | filler | GM | square truss 30 long; a cartoon spot can | 3k and 1k | P1 | VR3 |
| 16 | Camera dolly and crane (decor) | filler | GM | cartoon film camera on a dolly; a crane arm | 4k | P2 | VR3 |
| 17 | Crowd backdrop | filler | GT | flat cheering silhouettes, purple on dark, no faces | 1024 px | P2 | VR3 |
| 18 | Arcade facade marquee | **hero** | PROC and parts | a 60-wide arch with tube channels | parts | P1 | VR4 |
| 19 | Giant joystick | **hero** | GM | ball top, round base, toy-like | 8k | P1 | VR4 |
| 20 | Ticket mascot kiosk | hero | GM | friendly ticket character on a round kiosk (decor) | 8k | P2 | VR5 |
| 21 | Prize counter | **hero** | GM (3DM if Q5) | curved glass counter, shelves behind | 15k | P1 | VR5 |
| 22 | Prize shelf and boxes | filler | PROC | shelf units with generic boxes and plush shapes | parts | P2 | VR5 |
| 23 | Claw machine shell (gameplay is CLAW1) | **hero** | GM (3DM if Q5) | glass claw cabinet, neon trim, empty bay | 8k | P3 | after CLAW1 |
| 24 | Photo booth | hero | GM | curtained booth, rounded roof | 6k | P2 | VR5 |
| 25 | Vending machine (original) | filler | GM then GT | chunky machine, plain snack shapes, no labels | 2k | P3 | VR5 |
| 26 | Bench with underglow channel | filler | GM | rounded padded bench | 1.5k | P2 | VR4 |
| 27 | Bin and stanchion | filler | GM | cartoon bin; post with a rope hook | 0.8k | P3 | VR4 |
| 28 | Memphis ceiling shapes | filler | PROC | triangles, squiggles, rings as Neon parts | parts | P2 | VR4 |
| 29 | Wayfinding blade | filler | GM | hanging double-sided sign blade with chains | 1k | P2 | VR4 |
| 30 | Palm planter | filler | GM | terrazzo planter with a stylised palm | 3k | P2 | VR6 |
| 31 | Storefront gate | hero | PROC | open arch frame on posts with a sign box | parts | P1 | VR6 |
| 32 | Giant soft-serve cone | hero | GM | cone on a pedestal | 6k | P2 | VR6 |
| 33 | Café table set and party booth | filler | GM | round table with two chairs; curved booth | 3k | P2 | VR6 |
| 34 | Snack counter | hero | GM | diner counter, chrome edge, 6 stool bases | 8k | P2 | VR6 |
| 35 | Show Lounge proscenium with the DJ booth | hero | PROC and GM | arch and marquee; a DJ desk | 8k | P2 | VR7 |
| 36 | Jam room amp, speaker and keytar | filler | GM | cartoon amp; a speaker; a toy keytar | 2k each | P3 | VR7 |
| 37 | Sky tower shell and beacon star | hero | PROC | tower with ledges; Neon star | parts | P3 | VR7 |
| 38 | Wall murals (x3) | filler | GT | synthwave grid, mountains, mall at night, no text | 1024 px | P3 | VR8 |

**VR4 asset status (2026-11-02).** Each generated mesh was looked at from the front, the back and the side before use.

| # | Asset | Result |
|---|---|---|
| 4, 5 | Upright and wide cabinet shells | in use (VR2): `CabinetUpright`, `CabinetUpright_pastel`, `CabinetB`, `Fighter`, `CabinetWide`, `CabinetWide_pastel`; closed backs, complete from three sides |
| 6 | Wood-grain retro cabinet | not made: `generate_texture` retexture fails on these meshes (see the generated-assets note); the look pool carries 4 upright looks instead |
| 7 | Racing rig | in use: `RacingRig` and `RacingRig_pastel` (two seats each). A racing station seats four, so it wears **two** rigs side by side |
| 8 | Hoop machine | `HoopMachine` in use as a visual skin (12 tall, stands in the station's footprint, 0.39 wider than its 6-wide cage); the station's parts keep their size, place and collision |
| 9 | Air hockey table | `AirHockey` in use as a visual skin (5.9 x 7.8, the table's 10-long box is invisible but collides as before) |
| 18 | Arcade facade marquee | parts: three neon tube channels in a 66-wide arch (20 bars each) on posts, and the sign band |
| 19 | Giant joystick | `GiantJoystick` rejected (a stray bolt, a bare white shaft, no controls); `GiantJoystick_pastel` is complete but soft; **`GiantJoystick2`** (re-rolled, six buttons and a cyan ring) accepted, 2x scale on the island, two invisible colliders |
| 26 | Bench | `Bench` generated and accepted (complete from three sides; the underglow strip is too thin to show, so it is not lit) |
| 27 | Bin | `Bin` generated and accepted; no stanchion made |
| 28 | Memphis ceiling shapes | parts: Neon bars (triangle 4, squiggle 5, ring 7 parts with their cable) |
| 29 | Wayfinding blade | parts, not a mesh: each section has its own themed sign (shape, bulb border, text plate, pixel icon; 41 to 60 parts, two SurfaceGuis), see `docs/venue-layout-v2.md` section 17 |

**VR5 asset status (2026-11-02).** Each generated mesh was looked at from the front, the back and the side before use.

| # | Asset | Result |
| --- | --- | --- |
| 21 | Prize counter | `PrizeCounter` accepted: a straight 8-wide counter with a closed glass-rail case and a back shelf unit, complete from three sides (plain closed back). It is not curved, so three modules stand in a gentle arc (6 degrees a step) |
| 20 | Ticket mascot kiosk | `TicketMascot` accepted: a ticket-stub head with a face on both sides, stub body, round striped kiosk; the arms are tiny stubs (no wave) and it generated squat (7 x 7.2), so it is scaled 1.5x |
| 24 | Photo booth | `PhotoBooth` accepted: dome roof, pleated curtain, bench and lens inside, closed back and sides; the blank light panel above the opening is covered by a text panel |
| 25 | Vending machine | `VendingMachine` accepted: complete, closed back, no labels |
| (new) | Ticket muncher | `TicketMuncher` accepted: a monster-shaped machine with googly eyes, an open mouth, a ticket chute and a wood base; its display generated as a 0.2-high sliver, so the "TICKETS" tally board is a part on the wall |
| 22 | Prize shelf and boxes | parts, as planned |
| 23 | Claw machine shell | not made: no claw prop until CLAW1 is approved |

**Kit storage:** templates go in `ServerStorage.VenueKit`, a rename of `ArcadeKit` that keeps the old name as an alias. Each template has `Tris`, `Stage` and `Hero` attributes. A missing template falls back to the part-built shape and warns once.

## 4. Build stages

Every stage follows the same rules:
- Each stage is one Trello card and one commit.
- Run `scripts/check.sh` first.
- Then do the text checks with `execute_luau`: counts, hooks, `LayoutVersion`, the console.
- Then a playtest walk.
- Take at most one screenshot per view that changed.
- Only one Studio agent at a time.
- **No stage changes the economy:** no new ticket source, price, random item or purchase prompt.
- From VR1 on, the work happens in the **build copy** of the place (Q1). The live place is not touched until VR9.

| # | Card (label) | What changes | Acceptance (summary) | Studio test | Risks | Daniel |
|---|---|---|---|---|---|---|
| VR0 | **Layout as data, and a streaming-safe venue** (Tech/Data) | See VR0 below | See VR0 below | live place: today's venue still has all 29 stations, regulars walk, the wheel spins | the backup format change | none |
| VR1 | **Grey blockout of the whole new venue** (Art) | `VenueV2` builds every zone from `VenueLayout` in grey: shell, floors, the bowl, ramps, walls and the ceiling heights. All 29 stations are real and working (plain shells that keep `Body` and `Screen`) | every station seats and starts a match; no "cut off" warning from RegularService; a tournament runs sign-up to champion; FirstHint reaches Snake and then `ChallengePad`; the sightline raycasts in 1e pass; walk times within 2 s of 1e | `("teleport", <zone>)` for every zone; a regulars walk; 4 screenshots (spawn, entrance, a loop leg, `CameraSpot_Wide`) | the bowl scale feels wrong, so tune it here, not later | walks the blockout and approves the layout (**gate**). **Approved by Daniel, 2026-11-02**, after one change (pack the arcade denser: done, see `docs/venue-layout-v2.md` section 15). **Status (2026-11-01):** generator and Lune spec built for layout v2 (`VenueV2`, `scripts/studio/venue-v2.luau`; polygons, wall polylines, tier sectors, tunnel trench; built at +1000 X, untagged until the VR9 cutover); not yet run in Studio. |
| VR2 | **Kit pass 1: materials and cabinet shells** (Art) | assets 1-5 generated, choosing from several candidates, retextured with one reference image per family; stored in `VenueKit` | each shell's screen-hole lines up with `Screen` within 0.2; no shell is wider than the `Body` by more than 0.5; a private publish loads them | a one-cabinet test scene and a screenshot | assets upload to Daniel's account, not the group | one private publish (**gate**, as AO1's Q3) |
| VR3 | **The arena film set** (Art) | the bowl dressed with assets 10-17; the screens, balcony, ribbons, crowd backdrop, 12 lights, the show-mode dim, and every hook in 1d | the arena has 500 parts or fewer and 12 lights or fewer; all hooks are present (one `execute_luau` listing); a raycast from each `CameraSpot` to both marks hits nothing; a tournament and a casual mog against Pixel Pete play end to end | screenshots from Wide, StageFront and AisleSouth | the cutscene doc changes the camera list (keep the spots data-driven) | approves the arena look from 3 screenshots (**approved by Daniel 2026-11-02 after two changes: an animated crowd and the contestants 3x as far apart**). **Status (2026-11-02):** built in the staged copy behind `Config.Venue.DressArena` (`src/shared/ArenaKitPlan.luau` is the placement plan, `src/server/ArenaDress.luau` builds it, `tests/specs/arenadress.spec.luau` tests it; 443 arena parts, 12 lights, all 63 hook paths present, all 22 camera rays clear; the balcony rail now opens and drops to a knee-high rail at `CameraSpot_BalconyWest` and `_BalconyEast`, and at the two ramps). New ArcadeKit templates: `Pilaster`, `Truss`, `RailModule`, `SpotCan`, `Dolly`, `Crane`, `CrowdBackdrop`, `ArenaScoreboard`. The generator's stage fascia and screen frames were rejected (holes, an open front, a filled pane, wrong proportions), so those are built from parts. Tournament and casual mog tests wait for the cutover (the staged copy is untagged). **VR3 follow-up (2026-11-02, Daniel):** (1) an animated crowd of 159 fans (`CrowdPlan`, `CrowdMotion`, `ArenaDress.dressCrowd`, client `ArenaCrowd`; the arena is 452 parts without the crowd, 12 lights); (2) the contestants stand 3x as far apart: stage marks 14 -> 42, pad marks 6 -> 18, thrust 20 -> 50 wide, pad ring 14 -> 22, and `MogShots` pulls pair-framed two-shots back until both fit. **How the crowd animates:** the client module `ArenaCrowd` finds the fans by the `ArenaCrowd` tag on the `Fans` Model, which `VenueV2.cutover` adds from the Model's `CutoverTag` attribute (the Model is inside the arena group, so the rename of `MogArena_Staged` to `MogArena` does not matter). Until the cutover nothing is tagged and the module is inert. One shared loop at 10 Hz, only fans within 80 studs of the camera, nothing at graphics quality 3 or below, cheers on the `start`, `reveal` and `over` messages of the existing `MogShow` and `MogState` remotes (no new server traffic). **VR3 follow-up (2026-11-03, Daniel: "The mog arena in the center should be empty if a mogging tournament isn't currently happening. Other individual mogging battles should happen in a private arena session somewhere else, but it should look like the player is idling"; approved the same day):** the arena stage, pad and big screen show contestants only during a tournament. A casual aura battle (against a regular, a friend or the Studio practice bot) is played in a private ring (`AuraRoomPlan`, `AuraRooms`, `Config.AuraRooms`): up to 6 rings built lazily at X 6000 and up, 1,000 studs apart, y 0, outside `Workspace.Venue`, a neon miniature of the film set (see the Aura rings budget row in section 5). The challenge pad stays as a prop; FirstHint and the Quests "show me" arrow point at a free regular and never at the arena. Nobody can watch a casual battle (no `MogShow`, so no crowd cheer, show dim or mirror); a tournament is still watchable. A stand-in (a still copy of the avatar with their name tag) idles where the player stood while they are away; a regular's real rig stays where it was and a clone of it fights in the ring. All rings busy: "All aura rings busy. Try again soon!" and nobody is moved. Never trapped: a 1 s sweep sends anyone in a ring without a battle home, a battle past 300 s ends with no result, and `Config.AuraRooms.Enabled = false` plays casual battles in place. Card pack: `docs/cards/aura-private-arena.md`. |
| VR4 | **The Arcade floor: clusters, cabinets and signage** (Art) | cabinet shells on all 20 arcade stations; racers, hoops and air hockey meshes; the facade; the joystick; the wayfinding blades; the Memphis ceiling; the loop LEDs; the gold path; benches and bins | the Arcade (not counting the arena) has 1,900 parts or fewer and 18 lights or fewer; each marquee is readable from 30 studs on phone landscape; the spot count matches VR1; one match on each game type | `("seat", ...)` for each game; screenshots of the plaza and of Video Alley | hoop colliders must keep the `Config.BasketToss` geometry | approves the Arcade floor from the screenshots (**accepted by Daniel 2026-11-02 except the signs, redone: see the follow-up**). **Status (2026-11-02):** built in the staged copy behind two flags. `Config.Venue.DressStations` (`VenueKit`): shells on all 50 dressable stations (42 cabinets from 4 upright and 2 wide looks, the 2 racing stations with two rigs each, 3 hoop machines and 3 air hockey tables as visual skins that keep every part of the builders' stations; the 9 board tables are not dressed). `Config.Venue.DressArcade` (`src/shared/ArcadeDressPlan.luau` is the placement plan, `src/server/ArcadeDress.luau` builds it, `tests/specs/arcadedress.spec.luau` tests it): the 66-wide facade arch and sign band, 7 hanging signs (one per section plus the Raceway and the Sports Court, which have `layout.roomSigns`), the giant joystick on its island, 44 Memphis neon shapes, 147 loop LED dashes, 6 gold chevrons to the Prize Hall's gold door, 15 benches and 12 bins. `scripts/studio/venue-v2.luau` switches both flags on. Measured in Studio: all 23 sightline and camera rays clear; screens within 0.16 of the shell glass; no shell wider than its Body. **Cabinet marquees are not readable at 30 studs on a phone in landscape** (capitals 3 to 8 px; accepted by Daniel: the signs carry the names). **Signs follow-up (Daniel: "just text on a rectangle"):** the 7 signs are now themed arcade signs (`src/shared/ArcadeSignPlan.luau`): a shape of their own, a marquee bulb border, a neon-lettered text plate and a pixel icon each; the bulb borders chase on the client only (`src/client/ArcadeSigns.luau`, `src/shared/SignMotion.luau`, `Config.ArcadeSigns`: one loop at 10 Hz, 5 steps a second, within 80 studs, off at graphics quality 3 or below, no server traffic; staged signs wait for the cutover tag). **The Sports Court basketball sign is switched off for now (Daniel, 2026-11-02): `Config.ArcadeSigns.Disabled = { SportsCourt = true }`; delete that entry to bring it back (its sign code, its `layout.roomSigns` entry and its spec stay).** The Arcade without the arena is 1,541 parts (299 of them signs; budget 1,900) and 8 lights (18); SurfaceGuis in it 62. The one-match-per-game-type playtest waits for the cutover (the staged copy is untagged). **Approved by Daniel, 2026-11-02** (signs: themed section blades, then neon cabinet marquees; short marquee names; basketball sign off). |
| VR5 | **Prize Hall, photo corner and the claw reserve** (Art) | wheels move into the Prize Hall (`PrizeCorner` is now found by tag); prize counter and shelves; the ticket-muncher; photo booths; the mascot; 6 empty claw slots (benches) | the wheel spins and shows its odds as before; the zone grade inside the hall is the dark look with a warmer tint (it was "warm", bright, until 2026-11-02); there is no claw prop or "coming soon" sign | spin a Basic wheel with `("tickets", 500)`; one screenshot | wheels next to the plaza must not pull new players away from the first cabinet (FirstHint still points at Snake first)  **Status (2026-11-02):** built in the staged copy behind `Config.Venue.DressPrizeHall` (`src/shared/PrizeHallPlan.luau` is the placement plan, `src/server/PrizeHallDress.luau` builds it, `tests/specs/prizehall.spec.luau` tests it; `scripts/studio/prizehall-check.luau` prints the Studio numbers). The wheel is `Venue.buildPrizeWheel`'s own, moved to (4, 74) in `Arcade/PrizeHall/PrizeCorner` with a dais, posts and sign; the staged model carries a `CutoverTag` that becomes the `VenueWheel` tag at the cutover. The six `Reserved_Claw` slots are peach platforms with a bench each (no claw prop, no sign). New ArcadeKit templates: `PrizeCounter` (3 modules on the west wall), `TicketMascot`, `TicketMuncher`, `PhotoBooth`, `VendingMachine`. Shelves, stock, banner, lamps, wheel dressing and the backdrop are parts. The mascot stands at its layout landmark in the plaza island, not in the hall. Measured in Studio: the Arcade without the arena 1,541 -> 1,757 parts (budget 1,900), lights 8 -> 14 (18), SurfaceGuis 62 -> 75 in the Arcade (venue 76 of 90); 23 of 23 sightline and camera rays clear. The wheel spin, the warm zone grade and FirstHint wait for the cutover (the staged copy is untagged). **Update 2026-11-02 (Daniel: "I think it's a good idea to dim the prize hall to match the arcade. Just make sure the aesthetic of the prize room matches the aesthetic of the arcade"): the Prize Hall is now NEON, not cream.** Dark plum floor and walls, coral, peach and honey neon trim, neon sign plates (every Prize Hall sign is the cabinets' plate: navy, glowing bezel, pixel lettering; the cream theme is reserved and unused), a coral neon tube frame and floor line on the gold door, and three spot lights (wheel, counter, shelves). `ArcadeLook` no longer excludes the hall: it is a tinted room of the dark look (`Config.ArcadeLook.Rooms.PrizeHall`, ambient (88, 58, 82), brightness 1.4; the Arcade is (62, 52, 92) at 1.3; grade `darkWarm`). Measured in Studio (staged copy): the Arcade without the arena 1,765 (at the start of this pass; the older 1,757 baseline predated other work) -> 1,781 parts (+16 from this restyle: 1 plinth glow, 2 sign glows, 3 counter floor lines, 6 shelf edges, 4 for the gold door; budget 1,900), lights 14 -> 17 (18), SurfaceGuis 76 (90, unchanged). The generated counter keeps its own cream and coral and gets coral neon floor lines. **Photo corner (Daniel, same day: dim it into the same neon family):** dark violet floor, a deep violet selfie backdrop in a hot-pink neon frame, a hot-pink floor line across the doorway, a hot-pink neon frame on the PHOTOS door sign whose plate is now a deep magenta (`tint`) with bigger letters (`fill`) instead of reading as a black rectangle, and the booth plates sized to their mesh sign area with bigger letters (8 px to about 11 px capitals at 15 studs); the booths, vending machines and benches keep their own pink meshes and the PHOTOS plates stay neon magenta; grade `darkPink` (it is inside the dark look already). Hall brightness stays 1.4 against the arcade's 1.3 (Daniel's answer); the lobby stays a bright mall at dusk. Map and decisions: `docs/venue-aesthetic-map.md`. | none **Approved by Daniel, 2026-11-02:** the Prize Hall and the photo corner were dimmed into the neon family at his request, the neon signs look good, and the ticket mascot stays on the plaza island (placement left to Claude's judgement: it is the first thing players see and ties to tickets). |
| VR6 | **Lobby promenade, food court and café** (Art) | terrazzo, planters, gates and skylights; the food court counter and the cone; the café tables, booths and dice | the snack stools open the snack menu; the 9 board tables play; the lobby has 500 parts or fewer and 8 lights or fewer | sit on a snack stool; one Checkers match against a second seat; 2 screenshots | the lobby is the first impression: phone FPS at spawn | none **Built 2026-11-03 (b38f1f2, e4b584e; staged copy). Approved by Daniel as the base, 2026-11-02**, pending the unified palette pass and the real-mesh pass (bar counter and stools, board tables, chairs, carpet, lobby bench; docs/mesh-replacement-plan.md). Budgets approved: lobby 500 parts / 8 lights, food court 250 / 4, board cafe 300 / 5. |
| VR7 | **Show Lounge, Jam Rooms, Sky Climb and Back Hall** (Art) | the merged stage and DJ, the dance pit, the terrace; jam rooms; the tower atrium; the storeroom | the Sky Climb still climbs (measured jumps); the West wing has 1,400 parts or fewer and 18 lights or fewer | a walk; the perch reached; 2 screenshots | the reused spiral needs re-anchoring to the new tower | none **Status (2026-11-03):** built in the staged copy behind `Config.Venue.DressWestWing` (`WestWingPlan`, `SkyClimbPlan`, `WestWingDress`; details and numbers in `docs/venue-layout-v2.md` section 20). The Show Lounge has the merged stage and DJ booth, a proscenium with its plate, a dance floor under a mirror ball and a couch terrace; the Jam Rooms three rooms with kits, amps, speakers, keytars and `JAM n` signs; the Sky Climb a 72-high atrium with a tower, beacon star, fountain and clouds and the re-anchored 24-step spiral (a scripted character reaches the perch; the jump maths is `tests/specs/skyclimb.spec.luau`); the Back Hall (which got a door) shelving, crates and ball racks; and all 14 visible `Landmark_*` boxes are replaced (12 here, the facade band and the arena screen frame are the backing of lit boards). 15 new templates. Measured: the four rooms 432 parts and 9 lights (850 / 9 of the west wing's 1,400 / 18; with the food court and the cafe 817 / 18), SurfaceGuis 87 -> 90, streamed in at r160 at most 246,020. **Approved by Daniel, 2026-11-03** (accepted: placed triangles 1.02M with the streamed-in cap of 250,000 met at the West wing views and the arena mouth accepted at 293,394; the Sky Climb perch is climb-only, not path-planned for NPCs; the 90-part landmark row sits outside the Arcade budget). |
| VR8 | **Living venue and the performance pass** (UI) | attract screens (`ArcadeAttract`), the ceiling drift, the sound beds, the light shafts and dust, the zone grades, the scoreboard mirrors | every budget in 5 passes, counted by text; a 10-minute phone-emulator session stays above 30 FPS at the 3 worst views; one update loop at 10 Hz or less; nothing animates beyond 80 studs or at quality level 3 or below | MicroProfiler and the device simulator at phone landscape | Beams and glass overdraw on phones | none **Status (2026-11-03): built in the staged copy, inert until the cutover.** See section 5b (the VR8 summary table) and `docs/venue-audio.md`, `docs/phone-test.md`. |
| VR9 | **Cutover to the live place** (Launch) | export and test the old venue's backup; publish the build copy over the live place; set `LayoutVersion` 2; retire the AO steps; update the docs | the fingerprint is recorded before and after; a live private server: all 29 stations, a tournament, wheels, snacks; saved data is untouched (the venue holds no player data) | a playtester first-session pass | a hand edit in the live place that was never copied into the build copy is lost (diff the fingerprints first) | publishes, then checks a live server (**gate**) | **Status (2026-11-03): cutover applied to the open place, not yet saved or published by Daniel.** Backups first (`backups/venue-2026-11-03-141525.json` verified by restore, `backups/place-2026-11-03-141746.rbxl`). The saved staged Prize Hall was older than the code (a playtest redress changed 6774 to 6759 instances), so it was rebuilt in Edit mode and matched the playtest redress exactly (6759 / 1760570226); then `VenueV2.cutover(..., { retireOld = true })` (4519 parts moved by -1000, 59 stations, wheel and pad tagged, LayoutVersion 2, old venue in `ServerStorage.Venue_Retired`). Both steps are in `scripts/studio/vr9-cutover.luau`. `Config.Venue.Layout` is now `"redesign"` (a world can pin the old one with the ReplicatedStorage attribute `VenueLayout`; the Lune scenarios do). The first playtest after the cutover showed 73 stations: with a matching `LayoutVersion`, `Venue.ensure()` ran the old venue's upgrade steps (the "AO steps") inside the new venue; they are retired (ensure returns early unless the layout is "current"). Second playtest: 59 stations, 87 of 87 seats, 0 flagged, no problems, spawn at Lobby/Spawn, 24 regulars. Left: Daniel saves and publishes, then a live private-server pass; then delete `Venue_Retired` from ServerStorage. **Published and the live private-server pass passed (Daniel, 2026-11-03).** Daniel then found the venue had no roof: the `Ceiling_*` slabs were built at Transparency 0.85, so the real sky and sun showed through. `Config.Venue.CeilingTransparency` (0) now drives `VenueV2.buildCeilings`, and `scripts/studio/roof-solid.luau` applied it to the saved venue (176 slabs; no shadow, no collision, so lighting and the camera are unchanged). The arena's glass walls still show the sky through their windows. **Full roof (2026-11-03):** the opaque slabs were still only patches (the Arcade had a ring round the loop and nothing else; the rotunda had a dome over its inner octagon; walls stopped short of their roofs). `Shared/RoofPlan` now builds a continuous roof for the whole footprint and `VenueV2.buildRoof` places it, applied to the saved venue by `scripts/studio/roof-apply.luau`: audit before and after in `docs/reviews/full-roof-audit.md` (cells under no roof 823 to 0, open wall joints 152 to 0, open roof steps 466 to 0, head-height points that see sky 1,191 of 2,743 to 0). The Sky Climb, the Lobby skylights and the arena glass are named there as sealed, not open. Left: save and publish again; then delete `Venue_Retired`.

**VR0 in full** (Tech/Data):
- **What changes:**
  - A pure `Shared/VenueLayout.luau` holds the zone rectangles, the main loop, the aisle nodes, the station slots (name, GameType, CFrame), the reserved slots, the hook positions and the zone-grade rectangles.
  - `Config.Regulars.Aisles` and `Config.ArcadeLook` bounds are read from it.
  - Client code finds things by tag and keeps working under streaming: FirstHint and Boards use the tag-added signal, and VenueWheel finds the wheel by a `VenueWheel` tag instead of the `Lobby.PrizeCorner` path.
  - RegularService searches the Arcade's descendants, not only its direct children.
  - `venue-backup.luau` also saves MeshPart (MeshId, TextureID), SurfaceAppearance and MaterialVariant names.
  - `Venue.ensure()` reads `LayoutVersion` and never rebuilds a whole venue in a live server: it only warns on a mismatch.
- **Acceptance:**
  - [ ] A Lune spec shows that no station slot overlaps a loop or aisle rectangle.
  - [ ] Every aisle node links within `LinkDistance`, and the graph is connected.
  - [ ] Every station name from today is in the slot list exactly once.
  - [ ] The walk-time estimates match 1e.
  - [ ] A backup restore with a MeshPart gives the same fingerprint.
  - [ ] Today's live venue behaves exactly as before.

**VR0 built (2026-11-01):** `Shared/VenueLayout` holds the layouts (`Config.Venue.Layout` stays `"current"` until VR9), `tests/specs/venuelayout.spec.luau` proves the offline acceptance items, and the client finds the wheel and the challenge pad by tag. Still to check in Studio: the live venue's wheel, FirstHint and regulars, and a backup round trip with a MeshPart.

**Streaming (decided in this plan):**
- **Settings:**
  - `StreamingEnabled` on
  - StreamingMinRadius 128 and TargetRadius 384
  - `StreamOutBehavior` set to Opportunistic
- **Model streaming modes:**
  - Stations are `Atomic`, so a seat and its prompt arrive together.
  - The arena groups that the client reads (`Podium`, `ChallengePad`, `Screen`, `CameraSpots`) are `Persistent`.
  - Landmarks (the dome ring, the joystick, the tower, the cone, the facade) use `LevelOfDetail = StreamingMesh`, so the skyline stays when they are streamed out.
- **When to switch it on:** after VR0's code changes, in VR1, so every later stage is tested with streaming on.

## 5. Budgets (mobile first)

| Budget | Today | Cap | Split |
|---|---|---|---|
| BaseParts, whole venue | about 1,600 | **5,000** | Arcade 1,900; arena 500; West wing 1,400; lobby 500; shell and ceilings 300; spare 400 |
| Arena crowd (VR3, apart from the arena's 500) | 0 | **160** anchored, non-colliding, non-queried MeshParts, no lights | `Config.ArenaCrowd.Budget`; `Workspace.VenueV2.Arcade.MogArena_Staged.Fans` (159 now) |
| **Aura rings** (own row, 2026-11-03; outside the 5,000 and the 1,900) | 0 | **6 rings x 70 parts at most (420), at most 3 lights each, 0 SurfaceGuis, 0 Beams, 0 emitters, shadows off** | `Config.AuraRooms` (`PartCap`, `LightCap`, `MaxRooms`); `Workspace.AuraRooms`, built on first claim; a ring is more than 2,000 studs from every venue zone, so only its two contestants ever stream it in (and the venue streams out for them). Rehearsal row `ring_budget` |
| **Aura plates and chip** (client GUI, own row, 2026-11-03; no parts, no lights) | 0 parts | **at most 8 plates alive (a pool in `PlayerGui.AuraTags`), about 30 instances each = about 240 after the 2026-11-03 plate redo (glow, band, title, sparkle of 11, number, word; +5 for a plate with a shield), all small GuiObjects in one CanvasGroup each, nothing animated at rest (was 11 each = 88), a chip and its slot about 25; one 4 Hz `Heartbeat` loop; plates off at graphics quality 3 or below except your own; none past 80 studs (a regular's within 35); hidden for everyone during a battle cutscene** | `Config.Aura.Tag` (`Pool`, `DeclutterHz`, `OffQualityMax`, `MaxDistance`); `AuraTags.stats()` and `AuraChip.stats()`; `auratags.spec` and `auralayout.spec` |
| **Aura stand-ins** | 0 | at most 12 (two per ring), about 40 parts each, no scripts, no sounds, no guis | `Config.AuraStandIn.MaxActive`; `Workspace.AuraStandIns`; rehearsal row `standin_present` |
| Parts streamed in at the worst view (phone) | n/a | 2,500 | measured at spawn, at the arena mouth and in the plaza |
| Lights | about 75 (48 ceiling, 24 arcade, zones) | **64** | Arcade 18; arena 12; Prize Hall 4; West wing 18; lobby 8; spare 4. No shadows |
| Placed mesh triangles | 0 | 700k for the venue, 250k streamed in | sum of the `Tris` attributes |
| Unique mesh triangles | 0 | 250k | `VenueKit` |
| Textures | n/a | 1024 px for at most 12 heroes, 512 px for the rest | kit check |
| MaterialVariants | 1 | 10 | |
| SurfaceGuis | about 40 | 90, and only those within 80 studs update; **114 since 2026-11-03** (+24 for the doorway signs, one plate each, `MaxDistance` 140; approved by Daniel, 2026-11-03) | |
| Beams (light shafts) | 0 | 24 | |
| Particle emitters | 0 | 8: 2 ambient dust (rate 5 or less), the rest only during events | |
| Transparent parts in one view | n/a | 40 (glass rails count) | |

**Measured at VR5 (2026-11-02, Studio, staged copy; after the neon restyle the Arcade without the arena is 1,781 parts and 17 lights):** the Arcade without the arena is 1,757 parts (budget 1,900; the Prize Hall dressing is 216 of them, the wheel's 23 included), 14 lights (18; 6 added: the wheel's Glow, the counter, the shelves, the muncher pocket, the photo corner and the mascot), 75 SurfaceGuis in it (the venue is 76; budget 90). The whole staged venue is 3,223 parts and 26 lights. No budget was raised.

**Measured at VR4 (2026-11-02, Studio, staged copy):** the Arcade without the arena is 1,541 parts after the signs follow-up (budget 1,900; 299 are signs; the Sports Court sign is off), 9 lights (18), 64 SurfaceGuis (the 49 marquees, 14 blade labels and the facade's; the venue's budget is 90 in all, so the later stages have about 25 more). The whole staged venue is 3,007 parts and 20 lights. No budget was raised.

## 5b. VR8 summary: every budget, counted by text (2026-11-03)

Five passes, each a text count, none a screenshot: **(1)** the static counts of the staged venue after the cutover in the rehearsal's `world` phase (`tools/rbxtest/studio/budgets.luau` against `tests/adapters/budgets.json`: parts, lights, SurfaceGuis, placed triangles); **(2)** the triangles streamed in at the worst views (the same tool, `scripts/studio/mesh-audit.luau` for the stamps); **(3)** what the client makes at run time (attract guis, mirror guis, beams, emitters, Sounds), counted in the rehearsal's `living` phase and along the route; **(4)** run-time proxies over a 10-minute scripted camera route through the six worst views in a cutover playtest on the iPhone 17 Pro landscape device simulator (instances, primitives, memory, frame times); **(5)** the animation rules, by `tests/specs/attract.spec`, `ambience.spec` and `audiobeds.spec` (source scans: one loop per module, 10 Hz or less, range, quality gate, layout gate) and the `living` rows. Everything below was measured on the cutover copy of the staged venue (Studio, one PC); the frame rate is NOT a phone's.

| Budget | Cap | Measured | Pass | Where it is counted |
| --- | --- | --- | --- | --- |
| BaseParts, whole venue | 5,000 | 4,533 | 1 | `venue_parts` |
| Roof (`Shell`: `Ceiling_*` slabs, `RoofHeader_*`, `RoofStep_*`; `Shared/RoofPlan`) | 200 (spec `roofplan`) | 197: 120 slab parts (65 boxes, 47 one-wedge triangles, 4 triangles) and 77 fascias (19 headers, 58 steps); it replaced 194 (176 slabs and 18 markers), so `venue_parts` moves by +3 (full roof, 2026-11-03: `docs/reviews/full-roof-audit.md`) | 1 | `venue_parts` (the roof has no row of its own); the plan is counted by `roofplan.spec.luau` |
| Arcade parts (without the arena and the pad insets) | 1,900 | 1,886 (14 spare; was 1,853 before the floor pass, section 5d) | 1 | `arcade_parts` |
| Reserved pads' lit insets (`Arcade/PadInsets`, one per reserved slot, 6 claw ones removed by the Prize Hall dressing) | 30 | 0 (the reserved slots are invisible markers since the floor pass, section 5d) | 1 | `padinsets_parts` |
| Arena parts / crowd | 500 / 160 | 432 / 159 | 1 | `arena_parts`, `crowd_parts` |
| Lobby / Food Court / Board Cafe | 500 / 250 / 300 | 372 / 128 / 257 | 1 | `lobby_parts` and the rest |
| Show Lounge / Jam Rooms / Sky Climb / Back Hall | 380 / 200 / 210 / 60 | 157 / 137 / 105 / 42 | 1 | `showlounge_parts` and the rest |
| Landmarks folder | 90 | 80 | 1 | `landmarks_parts` |
| Lights (all rows: Arcade 18, arena 12, lobby 8, food court 4, cafe 5, lounge 4, jam 2, sky 2, back hall 1) | 64 | each row at its cap or under; whole venue 55 at VR7, VR8 adds none (shafts are Beams, not Lights) | 1 | `*_lights` |
| SurfaceGuis, built into the venue | 114 | 114 (90 + 24 doorway signs, 2026-11-03; the VR8 plates are still tube lettering) | 1 | `venue_guis` |
| SurfaceGuis the client makes (attract pool 6, mirror faces 10; only within range) | 16 (the pool and the mirrors) | at most 6 + 2 along the route (all 10 mirror faces at the arena); 98 in all at the arena mouth | 3, 4 | `living`, route |
| Beams (light shafts) | 24 | 11 built (plaza 4, arena mouth 3, lobby 4); 9 on at most; 2 in the lobby view | 3 | `ShaftPlan`, `ambience_active` |
| Particle emitters (dust) | 8 (2 ambient, rate 4) | 2 built, 2 on in the plaza | 3 | `ambience_active` |
| Audio instances | 3 Sounds playing, 4 alive at most, + 1 SoundGroup (+ 1 low-pass effect in the Jam Rooms) | 3 Sounds + 1 SoundGroup in the rehearsal (2 at the arcade gate; a bed fading out makes a 4th for about 4 s), every id loaded; music layers added 2026-11-03 (APM Music, approved by Daniel) | 3 | `audio_beds` |
| Placed mesh triangles | 700k target, ratchet 1,100,000 (was 1,035,000) | 1,084,148 (over the 700k target, as accepted at VR7; +65k from the floor pass's pockets) | 1 | `venue_triangles` |
| Triangles streamed in (cap 250,000) at the 7 views | 250,000 (arena mouth ratchet 300,000) | spawn r160 244,366 (was 238,852); plaza r96 244,386 (was 239,340); arena mouth r96 **293,394 (accepted over the cap)**; Show Lounge 233,130; Sky Climb floor 246,020; Back Hall 223,512; a Jam Room 75,846 | 2 | `streamed_*` |
| Instance count, one client | no cap set | 61,400 at every view (61,365 to 61,483) | 4 | route (`Stats.InstanceCount`) |
| Primitives | no cap set | 4,681 (constant) | 4 | route |
| Memory (Studio total, includes the editor) | no cap set | 2,991 to 3,141 MB over 10 minutes, no growth (3,053 at the end); **not comparable to a phone** | 4 | route (`Stats`) |
| Frame time at the six views over 10 minutes | 30 FPS = 33.3 ms | every view 16.7 ms average (vsync at 60), worst p95 18.2 ms, worst frame 26.9 ms, **0.00% of frames over 33 ms**, in a PC on a phone-sized viewport | 4 | route |
| Light shaft overdraw (screen touched by a beam, one layer deep, additive) | no cap set; the risk is on phones | plaza 22%, arena mouth 31%, spawn 0%, inside the plaza shafts 3% (before narrowing: 32% and 41%) | 3 | projected quads, 64 x 36 grid |
| Update loops | 10 Hz or less, one per module | ArcadeAttract 10 Hz, CeilingDrift 5 Hz, ScreenMirrors 2 Hz, LightShafts 2 Hz, AmbientAudio 10 Hz, ArenaCrowd 10 Hz, ArcadeSigns 10 Hz: one `Heartbeat` connection each; the attract scene changes 6.0 times a second (measured) | 5 | specs, `attract_active` |
| Range and quality | nothing beyond 80 studs or at quality 3 or below | attract 60, mirrors 80, drift 80, shafts 80 (and not inside 12 studs of a shaft), beds within 30 studs of a zone; each loop is gated at quality 3 or below (one bed only for the audio); 0 guis, beams or emitters 300 studs from everything | 5 | specs, `living_range` |

**How it behaves where it animates.** Attract screens (cabinets with a Screen part: Snake, Snack Drop, Run and Escape, Brick Buddies, Mountain Racers; Basket Toss, Bagel Tennis and the board games have none): the six nearest idle cabinets within 60 studs play a loop of their game at 6 steps a second with a blinking PRESS START, each offset by its own name so a bank does not move in step. The arena scoreboard (4 faces) and the three ribbons copy the big screen's title, countdown and bracket by event, within 80 studs. The Memphis ceiling shapes turn up to 12 degrees on their cables (a 28 s sway) and breathe 40% toward a neighbouring palette colour (a 24 s breath) within 80 studs. Shafts and dust: the plaza, the arena mouth and the lobby's skylights. Sound beds: `docs/venue-audio.md`. All of it is inert until the cutover (`Config.Venue.Layout == "redesign"`).

**What is NOT verified.** A real phone's frame rate: the Studio tools cannot throttle a PC, the route ran at vsync (every frame 16.7 ms) so it shows no headroom either way, and the numbers above that matter on a phone (fill rate, memory, thermal) are only proxies. `docs/phone-test.md` is the five-step manual test for Daniel. The sound beds were chosen from the library's descriptions and have not been listened to. The beam look and the attract look were seen only in Studio at night lighting.


## 5c. Arcade crowd (arcade-life-crowd, 2026-11-03)

The aisle walkers grew from 6 to 24 (6 named, 18 scenery extras) in the redesigned arcade. Measured in the rehearsal and a 10-minute route (`docs/reviews/arcade-life-crowd-rehearsal.md`): BaseParts in `Workspace.Regulars` 412 (budget 480, `AisleWalkPlan.Tuning.PartBudget`); at most 8 walking and 16 animated (caps `MaxWalking`, `MaxAnimated`); one server loop at 4 Hz (`Config.Regulars.TickSeconds`); one client loop (`CrowdLod`, 2 Hz, only at graphics quality 1 to 3); server heartbeat 60 Hz with 0 frames over 33 ms; client instances 66,745 to 66,769 (no growth). Triangles: a rig body cannot be measured from Studio (estimate 1.6 to 4 thousand each), accessories about 13,000 for all 24; the plaza's crowding cap is 3 because the plaza streams 239,340 of 250,000. Phone frame rate is not measured. No other budget in section 5 moved.

## 5d. Arcade floor pass (2026-11-03, after the cutover playtest)

Daniel: the Arcade's floor had huge empty clumps, and the reserved pads looked like two overlapping rectangles. The pass (`docs/reviews/arcade-floor-plan.md`; code `Shared/ArcadeFloorPlan`, `ArcadeDress.dressFloor`, `VenueV2.buildSlots`; the saved venue `scripts/studio/arcade-floor.luau`): 9 pockets of existing kit meshes with real seats (22 invisible `Seat` parts in couches, poufs and benches) and single round rugs fill the empty rooms (empty floor 18% to 10% by `scripts/studio/arcade-empty-audit.luau`, biggest clump 2,304 to 832 square studs; the first version had 13 pockets, 7% and clouds, racks and crates, and was pruned after Daniel's playtest, `docs/reviews/arcade-floor-props.md`); the aisle floor is mitred, non-overlapping pieces (`VenueBlockout.aisleBlocks`, `scripts/studio/aisle-overlap-check.luau`); the reserved slots are invisible markers; the loop's LED dashes are 4 long every 8 (147 to 110 parts); the whole-venue overlap audit reads 0 z-fighting pairs and 0 stacked plates. Budgets: Arcade parts 1,884 of 1,900, no light, loop, SurfaceGui, beam or emitter added; placed triangles rose by 44k (ratchet 1,100,000). No cabinet was added or moved: 59 stations, 87 seats.

## 6. What Studio generation can and cannot do

**What it can do:**
- chunky, stylised single props (cabinets, a joystick, a cone, a mascot) that read well under neon in a dark room
- clean tileable floor materials
- retexturing a mesh family against one reference image, so a set looks related
- simple modular structure from procedural models

With strong lighting, that is enough for **a good front-page Roblox hangout look**: stylised, colourful and readable.

**What it cannot do (and what to do about it):**

| Weakness | What to do |
|---|---|
| exact dimensions, symmetry and crisp hard edges | scale meshes to measured sizes, and keep every gameplay surface (Body, Screen, seats, hoop, rails) as plain parts with the mesh as a non-colliding skin |
| text, logos and fine detail | SurfaceGui for every word; Neon parts for every glow line |
| a consistent style across 38 assets | one style boilerplate, one reference image per family, several candidates per asset and keep the best; retexture rather than regenerate |
| clean pivots and facing | check every template's look vector against its `Screen` in a spec-like `execute_luau` |
| large architecture (walls, the bowl, the dome) | build it from parts and procedural modules; generators are for props, not rooms |
| the last 20% of hero polish | at most 5 heroes (prize counter, claw shell, racing rig, scoreboard, joystick) go to the 3D modeler or a hand pass, only with commercial rights (Q5) |

**How the quality bar rises:**
1. **Lighting does most of the work:** the dark tint, practicals, shafts and grade.
2. **Kitbashing:** one hero mesh plus part-built neon, screens and trims, recoloured per game through segmented parts, so 20 cabinets come from 3 meshes.
3. **Density with discipline:** props cluster at the edges and the aisles stay clean.
4. **Motion:** attract screens and the LED chase make a modest mesh feel alive.
5. **One reviewed screenshot per view per stage,** compared with the look bible, before the next stage starts.

**Honest limit:** this will not match the best front-page games built by hand in Blender. It can look professional and cohesive, and that is the target.

## 7. Open questions for Daniel

1. **Where the rebuild happens.** Build in a copy of the place (a local `.rbxl`, or a second place in the same group experience) and publish it over the live place at VR9, or rebuild in the live place after a backup? *Recommendation: the copy.* The live place stays playable and restoring it is trivial; the cost is one manual publish.
2. **Size and walk times.** The Arcade at 280 x 330 (2.5x today) in a 480 x 390 venue, with the worst walk about 27 s (the Jam Rooms). Should it be bigger or smaller? *Recommendation: this size.* A real arcade feels big through density, ceiling height and the bowl, not distance, and every extra 50 studs adds about 3 s to every trip.
3. **The theme and the merges.** Should the umbrella be "neon 80s mall arcade at night" (a promenade lobby with storefronts), with the Lounge, Stage and DJ merged into one Show Lounge, the Balcony zone dropped in favour of the arena balcony, and the wheels, prize counter and photo booths moved inside the Arcade? *Recommendation: yes to all.* It gives one story to the look and frees parts and lights for the arena.
4. **The spawn view.** Should spawn face the Arcade's grand entrance (the arena screen is in view, but the Sky beacon is not)? *Recommendation: yes.* The Arcade is now the main building and the first cabinet is about 6 s away.
5. **Hero assets.** Should up to 5 hero pieces be paid for through the 3D modeler (Tripo needs paid credits for commercial rights), or should the venue stay generate_mesh-only? *Recommendation: start generate_mesh-only, and decide after VR2's private publish,* by comparing the cabinet shell with the bar set in section 6.
