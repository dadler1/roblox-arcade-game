# Venue redesign: the Arcade as the main building (staged plan)

Status: **approved by Daniel, 2026-11-01** (answers below). Build starts with VR0.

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

### 1a. Map (north up; not to scale, the table in 1b is authoritative)

```
z-200 +-----------+-----+---------++-----------+---------------------+---------------+
      | JAM ROOMS |BACK | SKY     || RETRO     |  BACKSTAGE          |  PARTY ROOM   |
      | [J1] [J2] |HALL | CLIMB   || CORNER    |  green room, tunnel |  BrickBuddies |
      |  (G) sign |(sec)| atrium  || SnackDrop |  CHAMPIONS wall     |  x3, glass,   |
      |           |     | (*)tower|| x3 + slots|  (faces the loop)   |  2 doors      |
z -90 +--doors----+-----+---------++====#==========north loop==========#==============+ z-130
      | SHOW LOUNGE                || S | .------- ARENA BOWL -------. | V  VIDEO      |
      |  (P) stage+runway (west)   || P | | STAGE 60x26 +2, thrust   | | I  ALLEY      |
      |  DJ booth on the stage     || O | | marks (A)(B)   screen    | | D  RunEscape  |
      |  sunken dance floor        || R | | tiers W   pit y-4  tiers E| | E  x3, Wave 1 |
      |  couch terrace +4  door B=>|| T | |      (O) challenge pad   | | O  slots x6   |
z  10 +---------+------------------+| S | '-tiers S-[mouth]-tiers S-' |               |
      | BOARD   | FOOD COURT       ||   |   balcony y16 (horseshoe)   |               |
      | CAFE    | (C) cone, counter|| x | ===== south loop ====[podium]=============== z 25
z  30 | 9 tables| 6 snack stools   |+---+--------------------------------+------------+
      | 4 party | seating          ||PRIZE HALL| ENTRANCE PLAZA          | PHOTO &    |
      | booths  | door A =========>||wheels    | Snake arc |axis| Racers | REST       |
      |   (D)   |                  ||counter   |  (M)kiosk |    |  (J)   | booths     |
z 130 +--gate---+------gate--------++claws---door======GRAND ENTRANCE=====+------------+
      |              LOBBY PROMENADE (terrazzo, palms, skylights)      S spawn         |
z 190 +----------------------------------------------------------------------------------+
     x-240    x-130             x-40     x40       x70    x100   x130   x160  x190  x240
```
Landmarks: (*) Sky tower beacon, (P) proscenium, (G) guitar sign, (D) dice, (C) cone, (J) giant joystick, (M) ticket mascot, plus the arena's centre-hung scoreboard and dome ring (the venue's skyline).

### 1b. Zones

| Zone | Rect x / z | Size | What it holds | Light |
|---|---|---|---|---|
| Lobby promenade | -240..240 / 130..190 | 480x60 | spawn (100, 3, 170) facing -z; directory; quest board (X2); storefront gates for the café, food court, Prize Hall and the Arcade's 60-wide grand entrance (x 70..130); 4-high planters between the gates | 4000K bright plus skylights |
| **Arcade** (main building) | -40..240 / -200..130 | 280x330 | everything below, ceiling 56, dark tint | dark plus neon |
| Entrance Plaza | 40..160 / 33..130 | 120x97 | attractors facing the doors: the Snake arc (3, west of the axis), Mountain Racers 2 rigs plus 2 reserved (east), giant joystick (145, 70), ticket mascot kiosk (55, 70), Top Scores wall over the doors | magenta fill |
| Prize Hall (redemption) | -40..40 / 50..130 | 80x80 | the Prize Wheels (moved from the lobby), prize counter (R4) on the west wall, **claw zone: 6 reserved slots of 8x8 on the north wall** (CLAW1), its own door to the lobby (x -20..20) and door A to the food court; bright and warm, outside the dark tint | gold, warm |
| Photo and Rest | 160..240 / 50..130 | 80x80 | 2 photo booths (R2), benches, original vending props, a Top Scores screen | soft pink |
| Sports Court | -40..10 / -138..50 | 50x188 | Basket Toss x3 against the west wall, Bagel Tennis air hockey x3, 6 Ramp Roll lane slots (X3); door B from the Show Lounge | cyan |
| Video Alley | 190..240 / -138..50 | 50x188 | upright rows: RunEscape x3, 6 Wave 1 slots (Mole Mallet, Target Gallery) | purple |
| Retro Corner | -40..60 / -200..-138 | 100x62 | Snack Drop x3, Tower Stack slots, wood-grain cabinets, dimmest corner | sun yellow |
| Party Room | 150..240 / -200..-138 | 90x62 | glass-walled room for 2-player co-op: Brick Buddies x3, Shuffle Slide slot, a party table (R7) | orange |
| Backstage | 60..150 / -200..-138 | 90x62 | contestant tunnel to the stage, green room, CHAMPIONS wall on the loop side (names of past champions only, never tallies) | dim |
| **Mog Arena** (centrepiece) | 40..160 / -112..6 | 120x118 | see 1d, dome ceiling 72 | key spots |
| Board Café | -240..-130 / 30..130 | 110x100 | 9 board tables (3 rugs of 3), 4 party booths, stacked dice (D) | 2700K warm |
| Food Court (snack bar) | -130..-40 / 10..130 | 90x120 | counter with the 6 `SnackStool` seats, cone (C), seating; the bridge from the lobby and café into the Prize Hall | 3000K |
| Show Lounge (merges Lounge, Stage, DJ) | -240..-40 / -90..10 | 200x100 | stage and runway on the west wall (Show Time, R1); the DJ plays from the stage between shows; sunken dance floor; couch terrace at +4 | dim purple |
| Jam Rooms | -240..-150 / -200..-90 | 90x110 | 2 rooms of 40x40 (R8) | pink and cyan |
| Back Hall | -150..-115 / -200..-120 | 35x80 | secret storeroom (R4) | none |
| Sky Climb | -115..-40 / -200..-90 | 75x110 | today's 17-step spiral and perch around a tower at (-78, -150), atrium ceiling 72, beacon at y 62..66 | cool green |

**Cut or merged:** the separate Balcony zone (the arena balcony takes its role); the DJ arch as its own landmark (it joins the Show Lounge stage); the lobby prize walls with about 90 plush balls (the Prize Hall shelves replace them); the 48-lamp ceiling grid with 48 PointLights (zone fills replace it); the arena's 36 silhouette parts (a textured backdrop replaces them). All 29 stations stay.

### 1c. How the Arcade is zoned like a real arcade

- **Attractors at the door.** Racers and the Snake arc are the loudest, most familiar machines, and they face the entrance. The nearest solo cabinet (Snake) is about 6 s from spawn, which keeps ONB1's "a seat within 15 s".
- **Main loop:** a 16-wide ring around the arena. Its centrelines are x 18, x 182, z 25 and z -130.
  - Genre clusters sit outside the ring, as wall rows and islands.
  - Secondary aisles are 10 wide and none is a dead end. The middle of the plaza is a 30-wide cross aisle.
- **Something at every aisle end** (no aisle ends on a blank wall):

  | Aisle | What closes it |
  |---|---|
  | West leg | the Retro Corner sign |
  | East leg | the Party Room glass |
  | North leg | the CHAMPIONS wall |
  | Entrance axis | the arena stage and its main screen |

- **Redemption is close but separate.** The Prize Hall sits beside the entrance, so it is seen on the way in and passed on the way out. It is never between a player and the first cabinet.
  - A gold floor inlay runs from the plaza to the Prize Hall. Gold is used only for tickets.
- **The party room is a closed room** with its own door, so co-op games feel like a booking.
- **The retro corner** is darker, with wood-grain cabinets and CRT glow.
- **The claw zone** has 6 slots in the Prize Hall and nowhere else, so random prizes stay next to the wheels and their odds signs, away from the skill games.
  - Until CLAW1 is approved, the slots hold benches and plants. There are no fake or non-playable claws.
- **Reserved slots.** The 20 Wave 1 and Wave 1b game slots are listed in the layout data (section 4, stage VR0). They are left empty or hold seating, never dummy cabinets.

### 1d. The Mog Arena (a bowl that works as a film set)

| Part | Spec |
|---|---|
| Bowl | rim x 40..160, z -112..-8; pit floor y -4 (x 64..136, z -86..-24); 3 seating tiers per side rising 1.33 each to y 0 at the rim; a 3.5-high glass rail on the rim. From an aisle at eye height (y 5), the stage and the contestants show above the rail, so **the arena reads from every aisle** with no wall in the way |
| Mouth | the south side opens at x 84..116, with a 1:6 ramp from y 0 down to the pit; the south tiers sit on either side of it |
| Stage | deck x 70..130, z -112..-86, top y +2 (6 above the pit); a **thrust** x 90..110, z -86..-66 into the pit. Contestant marks go on the thrust at (93, 2, -74) and (107, 2, -74). Keep **8 studs clear around the marks** with no posts, and no truss legs inside the deck footprint |
| Screens | main screen 44x24 (centre y 34, z -114) facing +z; a 4-face centre-hung scoreboard (24x14, y 46..60) over (100, -55), readable from every side; LED ribbons on the balcony fronts, facing in and out ("NEXT MOG 3:12") |
| Balcony | a horseshoe at y 16 over the outer tiers, with a south bridge across the mouth (x 40..160, z -8..6, underside 16, so players walk under it); two 1:4 ramps along the bowl's outside walls (x 28..38 and 162..172), rising south to the bridge |
| Crowd | about 150 players can stand; 36 `CrowdSpot_NN` for the NPC regulars (West, East and South sides, `Tier` 1-3); the crowd backdrop texture goes behind the top tiers |
| Lighting | per mark a key, fill and back light (6 SpotLights), 2 screen SurfaceLights and 4 bowl fills, all without shadows; a "show mode" that dims the bowl fills during a cutscene, run client-side and cued by the mog events |

**Hook map.** The arena stays `Venue.Arcade.MogArena`, a direct child, because `TournamentService` and `RegularService` look there.

| Hook | Today | New place |
|---|---|---|
| `Podium.PromptAnchor` | (132, 3.2, -4.6) | (100, 3.2, 12), at the mouth on the south loop, facing the plaza |
| `Stage` children with `Contestant` 1 and 2 | (125, 3, -35) and (139, 3, -35) | the thrust marks above |
| `Screen.Display.ScreenGui` with its labels | (132, 16, -43) | the main screen; the scoreboard and ribbons copy its labels on the client (a new `ScreenMirror` part, so TournamentService is unchanged) |
| `ChallengePad` with its `Contestant` marks | (140, 0.4, -20) | the pit floor at (100, -4, -46), with a 14-wide ring, on FirstHint's route through the mouth |
| `Crowd.CrowdSpot_NN` | 10 spots | 36 spots, same attributes |
| `CameraSpots.CameraSpot_*` with `Look` | Wide, StageFront, PadSide, Reverse | the same 4 names, moved (Wide becomes the balcony bridge centre at y 22), plus proposed Crane (over the pit, y 30), BalconyWest, BalconyEast, AisleSouth, Shoulder1, Shoulder2 and Overhead. **`docs/mog-cutscene.md` owns the final list** |
| New | none | `Backstage.Tunnel` and `NextUpMarks` (the walk-on for a cutscene) |

### 1e. Sightlines

The default view from spawn covers about ±50°. Bearings are measured from straight ahead.

| From | What is seen | Check |
|---|---|---|
| Spawn (100, 3, 170), facing -z | the grand-entrance marquee (y 30..40); through the doors, the plaza attractors, then the arena's main screen | The line to the screen centre is 9 high at the doors (the opening is 24 high) and 22.5 high at the balcony bridge (rail top 19.5). It clears both |
| Spawn | joystick, 24° right | The x 85..115 axis stays under 12 high from z 130 to -8 (the sightline corridor) |
| Spawn, turning left | the lobby storefront gates, the cone (C) and the café gate | The planters are 4 high |
| Grand entrance | stage head-on, scoreboard, Snake arc (left), racers (right), Prize Hall door (far left) | |
| Each loop leg | a lit cluster on the outer side, the bowl rail and ribbon on the inner side, an attractor at the end (1c) | |
| Food Court door A | the Prize Hall wheels, then the plaza | |

The Sky beacon can no longer be seen from spawn, because the Arcade facade blocks it. It shows from the west half of the lobby and from inside the West wing. This is an accepted trade, because spawn faces the main building. **Walk times from spawn:**

| Destination | Walk |
|---|---|
| Snake | about 6 s |
| Arena mouth | about 10 s |
| Board Café | about 18 s |
| Show Lounge | about 19 s |
| Jam Rooms (worst case) | about 27 s, or 17 s sprinting |

The rule is that main zones are 20 s or less and every zone is 28 s or less.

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
2. **Zone grade:** client-side, per zone. This extends AO1's `ArcadeLook` tint to a list of zone rectangles, each with an ambient and a `ColorCorrection` (the Arcade is dark, the Prize Hall warm, the café warm, the lobby neutral).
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
| VR1 | **Grey blockout of the whole new venue** (Art) | `VenueV2` builds every zone from `VenueLayout` in grey: shell, floors, the bowl, ramps, walls and the ceiling heights. All 29 stations are real and working (plain shells that keep `Body` and `Screen`) | every station seats and starts a match; no "cut off" warning from RegularService; a tournament runs sign-up to champion; FirstHint reaches Snake and then `ChallengePad`; the sightline raycasts in 1e pass; walk times within 2 s of 1e | `("teleport", <zone>)` for every zone; a regulars walk; 4 screenshots (spawn, entrance, a loop leg, `CameraSpot_Wide`) | the bowl scale feels wrong, so tune it here, not later | walks the blockout and approves the layout (**gate**). **Status (2026-11-01):** generator and Lune spec built (`VenueV2`, `scripts/studio/venue-v2.luau`, built at +1000 X, untagged until the VR9 cutover); not yet run in Studio. |
| VR2 | **Kit pass 1: materials and cabinet shells** (Art) | assets 1-5 generated, choosing from several candidates, retextured with one reference image per family; stored in `VenueKit` | each shell's screen-hole lines up with `Screen` within 0.2; no shell is wider than the `Body` by more than 0.5; a private publish loads them | a one-cabinet test scene and a screenshot | assets upload to Daniel's account, not the group | one private publish (**gate**, as AO1's Q3) |
| VR3 | **The arena film set** (Art) | the bowl dressed with assets 10-17; the screens, balcony, ribbons, crowd backdrop, 12 lights, the show-mode dim, and every hook in 1d | the arena has 500 parts or fewer and 12 lights or fewer; all hooks are present (one `execute_luau` listing); a raycast from each `CameraSpot` to both marks hits nothing; a tournament and a casual mog against Pixel Pete play end to end | screenshots from Wide, StageFront and AisleSouth | the cutscene doc changes the camera list (keep the spots data-driven) | approves the arena look from 3 screenshots |
| VR4 | **The Arcade floor: clusters, cabinets and signage** (Art) | cabinet shells on all 20 arcade stations; racers, hoops and air hockey meshes; the facade; the joystick; the wayfinding blades; the Memphis ceiling; the loop LEDs; the gold path; benches and bins | the Arcade (not counting the arena) has 1,900 parts or fewer and 18 lights or fewer; each marquee is readable from 30 studs on phone landscape; the spot count matches VR1; one match on each game type | `("seat", ...)` for each game; screenshots of the plaza and of Video Alley | hoop colliders must keep the `Config.BasketToss` geometry | none |
| VR5 | **Prize Hall, photo corner and the claw reserve** (Art) | wheels move into the Prize Hall (`PrizeCorner` is now found by tag); prize counter and shelves; the ticket-muncher; photo booths; the mascot; 6 empty claw slots (benches) | the wheel spins and shows its odds as before; the zone grade is warm inside the hall; there is no claw prop or "coming soon" sign | spin a Basic wheel with `("tickets", 500)`; one screenshot | wheels next to the plaza must not pull new players away from the first cabinet (FirstHint still points at Snake first) | none |
| VR6 | **Lobby promenade, food court and café** (Art) | terrazzo, planters, gates and skylights; the food court counter and the cone; the café tables, booths and dice | the snack stools open the snack menu; the 9 board tables play; the lobby has 500 parts or fewer and 8 lights or fewer | sit on a snack stool; one Checkers match against a second seat; 2 screenshots | the lobby is the first impression: phone FPS at spawn | none |
| VR7 | **Show Lounge, Jam Rooms, Sky Climb and Back Hall** (Art) | the merged stage and DJ, the dance pit, the terrace; jam rooms; the tower atrium; the storeroom | the Sky Climb still climbs (measured jumps); the West wing has 1,400 parts or fewer and 18 lights or fewer | a walk; the perch reached; 2 screenshots | the reused spiral needs re-anchoring to the new tower | none |
| VR8 | **Living venue and the performance pass** (UI) | attract screens (`ArcadeAttract`), the ceiling drift, the sound beds, the light shafts and dust, the zone grades, the scoreboard mirrors | every budget in 5 passes, counted by text; a 10-minute phone-emulator session stays above 30 FPS at the 3 worst views; one update loop at 10 Hz or less; nothing animates beyond 80 studs or at quality level 3 or below | MicroProfiler and the device simulator at phone landscape | Beams and glass overdraw on phones | none |
| VR9 | **Cutover to the live place** (Launch) | export and test the old venue's backup; publish the build copy over the live place; set `LayoutVersion` 2; retire the AO steps; update the docs | the fingerprint is recorded before and after; a live private server: all 29 stations, a tournament, wheels, snacks; saved data is untouched (the venue holds no player data) | a playtester first-session pass | a hand edit in the live place that was never copied into the build copy is lost (diff the fingerprints first) | publishes, then checks a live server (**gate**) |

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
| Parts streamed in at the worst view (phone) | n/a | 2,500 | measured at spawn, at the arena mouth and in the plaza |
| Lights | about 75 (48 ceiling, 24 arcade, zones) | **64** | Arcade 18; arena 12; Prize Hall 4; West wing 18; lobby 8; spare 4. No shadows |
| Placed mesh triangles | 0 | 700k for the venue, 250k streamed in | sum of the `Tris` attributes |
| Unique mesh triangles | 0 | 250k | `VenueKit` |
| Textures | n/a | 1024 px for at most 12 heroes, 512 px for the rest | kit check |
| MaterialVariants | 1 | 10 | |
| SurfaceGuis | about 40 | 90, and only those within 80 studs update | |
| Beams (light shafts) | 0 | 24 | |
| Particle emitters | 0 | 8: 2 ambient dust (rate 5 or less), the rest only during events | |
| Transparent parts in one view | n/a | 40 (glass rails count) | |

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
