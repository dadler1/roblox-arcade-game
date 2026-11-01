# Arcade overhaul: neon 80s arcade (staged plan)

> **Superseded 2026-11-01 by `docs/arcade-redesign.md`.** Daniel rejected this plan as not enough: the whole venue is now rebuilt around a larger Arcade. AO1 is built and stays in the current place until the cutover (VR9); AO2-AO8 are cancelled. The look bible and budgets below were reused where still right.

Status: **approved by Daniel, 2026-11-01** (decisions below); building starts with AO1. Nothing in it is built yet.

**Decisions (Daniel, 2026-11-01):**
- Neon 80s look, assets made by Claude with Studio's generators, the whole Arcade in stages.
- Darkness: a **client-side tint** only while a player is inside the Arcade (the rest of the venue stays bright).
- Budgets approved: Arcade at most 480 parts and 18 lights, venue light cap 42 (replacing E3's 30), joystick moves to (88, 46), build order AO1 floor and lighting, AO2 arena, then the rest.
- **Live check:** Daniel does one private publish after AO1; AO2 does not start until he confirms generated assets load and belong to the group.
- **Claws:** Daniel wants the claw machines to become **an alternative to the prize wheels**: players spend tickets for a random cosmetic from a **different pool** than the wheels. This replaces the "prize showcase" idea (Q1) and is **a new feature, not part of the overhaul**. Because tickets can be bought with Robux, a random prize for tickets is a paid-random-item feature and must follow the same rules as the wheels (odds shown, restricted-region gating, no pressure mechanics) and needs its own card (CLAW1: game-designer spec, `economy-analyst` run, policy review) **before any claw gameplay is built**. Until then AO7 only restyles the 4 claw machines (same look, still non-playable, no prompt).
Decided by Daniel today: the Arcade and the Mog Arena look "lame". The new look is a **neon 80s arcade**: dark carpet, glowing edge strips, chunky cabinets with bright marquees, floor LEDs and ceiling rings. **Claude makes every asset** with Studio's `generate_mesh`, `generate_material`, `generate_texture` and `generate_procedural_model`. There are no Creator Store models and no imports by Daniel. This replaces the CC0 Kenney and Quaternius imports that `docs/venue-plan.md` section 5 planned, **for the Arcade only**. The **whole Arcade** is rebuilt in stages, and each stage is one Trello card that can be built, tested and committed on its own.

Inputs: `docs/arcade-plan.md` (3c, 5a, 5b), `docs/venue-plan.md` (zones, art kit, budgets, blockout rules), `docs/review-policy-mog.md`, `src/server/Venue.luau` (`buildArcade`, `buildMogArena`, `ensure`).

## 1. Look bible (one page)

**The feeling:** after dark at a friendly 80s arcade. The room is dark and the machines are bright. It should look playful, never like a casino.

**Palette tokens** (one shared `VenueStyle` table, used by `Venue.luau` and the client's attract-mode code; the UI keeps `hangout-ui-style`):

| Token | Hex | Use |
|---|---|---|
| `Carpet` | `#120E22` | arcade floor base (with neon confetti in the material) |
| `Wall` | `#1A1430` | walls, ceiling, sign boards |
| `Body` | `#191928` | cabinet shells, machine bodies |
| `Trim` | `#2C2446` | stage decks, bleachers, kiosk bases |
| `Magenta` | `#FF3CC8` | arena and entrance identity, edge strips |
| `Cyan` | `#3CE6FF` | main-loop floor LEDs, arena second colour |
| `Purple` | `#A064FF` | ceiling rings, ambient wash |
| `Orange` / `Lime` / `Sun` | `#FF8C32` / `#50FF8C` / `#FFD23C` | game identity colours (Snake lime, Brick Buddies orange, Snack Drop sun, Run and Escape purple, as in `CABINET_GLOW`) |
| `Gold` | `#FFC440` | tickets only: the prize hand-off path and ticket pops |

**Colour ratio:** about 80% dark, 15% mid (purple and navy surfaces), 5% neon. Each cluster has **one** identity colour. Cabinets use their game's colour. Gold is never decoration.

**Materials**
- Meshes are flat and hand-painted with one albedo texture, no PBR (the 3D modeler's `style.md`). Shapes are chunky and rounded, with no text or logos on any mesh.
- Glow is never baked into a texture. Marquees, screens and strips are `Neon` parts or SurfaceGuis with `LightInfluence = 0`.
- There are at most **4 MaterialVariants** in the Arcade: carpet, stage floor, cabinet side laminate and lane wood.

**Lighting rules**
- Neon and the existing Bloom do the glowing. Real lights only fill clusters.
- Use **one fill light per cluster** (PointLight, range 24-32, brightness 1.5 or less). **No light ever casts shadows.**
- SpotLights are allowed in the arena only. Cabinets get no lights of their own.
- **Photosensitivity:** nothing flashes faster than 3 times a second. No full-screen strobes. Any big flash covers less than a quarter of the view.
- The Arcade's darkness comes from a client-side zone tint (stage AO1), not from the global `Lighting`, so the café and the snack bar stay bright.

**Signage**
- Text is always a SurfaceGui. Machine names use the `Arcade` font and zone signs use `FredokaOne`.
- Signs are all caps, 12 characters or fewer, light text on a dark board inside a neon tube frame of two to four Neon parts.
- Original names only. No brand look-alike logos and no lettering in generated textures.

**What makes it feel alive** (every camera view has at least one moving thing):
- attract loops on idle cabinet screens
- a floor LED chase along the main loop
- slow colour drift on the ceiling rings
- NPC regulars playing at cabinets
- the arena's big screen showing highlights between matches
- a quiet sound bed in each cluster (approved `Sfx` IDs only)
- a small gold ticket pop from the machine when a player wins

**Not allowed:** chasing bulbs around a wheel, coin-pusher or slot-machine shapes, "jackpot" words, and any countdown on paid items. A playable claw is not allowed until card CLAW1 (a random-prize machine like the wheels, with odds and the same policy gates) is approved.

## 2. Asset list

The triangle numbers are `maxTriangles` for `generate_mesh`. P1 assets are needed for the look to change at all. P2 assets finish it. P3 assets are polish.

| # | Asset | Generator | Prompt idea (plus the style.md boilerplate) | Tris | Pri | Stage |
|---|---|---|---|---|---|---|
| 1 | Arcade carpet | generate_material | dark navy carpet, small neon confetti (triangles, squiggles, dots), 80s arcade, tileable | n/a | P1 | AO1 |
| 2 | Stage floor | generate_material | glossy dark purple stage boards with a faint cyan grid | n/a | P1 | AO2 |
| 3 | Sign-up podium | generate_mesh | rounded game-show podium, big star on the front, chunky base | 2,500 | P1 | AO2 |
| 4 | Big-screen frame | generate_mesh | chunky rounded LED screen frame, 24x12, big corner bolts, no screen | 2,000 | P1 | AO2 |
| 5 | Lighting truss | generate_mesh | square stage truss beam, 30 long, cartoon, thick | 3,000 | P2 | AO2 |
| 6 | Speaker stack (x2 placed) | generate_mesh | cartoon concert speaker stack, rounded, big cones | 1,500 | P2 | AO2 |
| 7 | Cabinet shell, upright (1 seat) | generate_mesh | chunky rounded retro arcade cabinet, tall marquee box, angled control deck, flat side panels, empty screen hole | 4,000 | P1 | AO3 |
| 8 | Cabinet shell, wide (2 seat) | generate_mesh | same family, wider, two joystick sets | 5,000 | P1 | AO3 |
| 9 | Marquee backdrops (x4, one per game) | generate_texture | 80s sunset grid with stars in the game colour, no letters (512 px) | n/a | P2 | AO3 |
| 10 | Cabinet side laminate | generate_material | dark purple laminate with neon zigzag stripes | n/a | P3 | AO3 |
| 11 | Racing rig shell | generate_mesh | wide 4-seat arcade racing cabinet, low curved dash, four wheel pods | 8,000 | P2 | AO4 |
| 12 | Air hockey table | generate_mesh | chunky rounded air hockey table, raised rails, thick legs, no logos | 3,000 | P2 | AO4 |
| 13 | Hoop machine | generate_mesh | arcade basketball machine, ramp and net cage, rounded frame | 5,000 | P2 | AO4 |
| 14 | Giant joystick landmark | generate_mesh | giant arcade joystick, ball top, round base, toy-like | 6,000 | P1 | AO5 |
| 15 | Ticket mascot kiosk | generate_mesh | friendly cartoon ticket character waving, on a round kiosk | 6,000 | P2 | AO5 |
| 16 | Entrance arch | generate_procedural_model | arch frame 40 wide, 18 high, with tube channels for neon | parts (20 or fewer) | P1 | AO5 |
| 17 | Wall murals (x2) | generate_texture | synthwave mountains and grid, stars, purple and magenta, no text (1024 px) | n/a | P3 | AO7 |
| 18 | Claw machine shell (restyle; gameplay is card CLAW1) | generate_mesh | chunky glass claw machine, neon trim, empty prize bay, no text | 4,000 | P3 | AO7 |
| 19 | Lane shell (decor now, Ramp Roll later) | generate_mesh | skill-roll lane, ramp and three scoring rings, rounded rails | 4,000 | P3 | AO7 |
| 20 | Rest-nook bench | generate_mesh | rounded padded bench, neon underglow channel | 1,500 | P3 | AO7 |
| 21 | Crowd backdrop | generate_texture | flat cartoon crowd silhouettes cheering, purple on dark, no faces (1024 px) | n/a | P2 | AO8 |
| 22 | Confetti cannon prop (x2 placed) | generate_mesh | chunky cartoon confetti cannon on a tripod | 1,500 | P3 | AO8 |

Ceiling rings, floor LED strips, edge strips and sign frames stay as Neon parts, because they are cheap and recolourable.

**Kit storage.**
- Generated templates live in `ServerStorage.ArcadeKit` and MaterialVariants live in `MaterialService`. Both are saved in the place, not in git.
- Each template carries the attributes `Tris` and `Stage`.
- `Venue.luau` clones templates by name. **If a template is missing**, it keeps the part-built shape and warns once, so a fresh place and a restored backup still work.
- The backup (`scripts/backup-place.sh`, done by Daniel) must also save `ArcadeKit` and the MaterialVariants.

## 3. Budgets (mobile first)

| Budget | Today | Cap after the overhaul | How it's measured |
|---|---|---|---|
| BaseParts in `Venue.Arcade` (Parts, MeshParts and Seats, arena included) | 521 | **480**, leaving 40 spare for Wave 1 cabinets | `execute_luau`: count `IsA("BasePart")` |
| Lights in the Arcade (Point, Spot and Surface lights) | 24 (17 cabinet glows + 7 arena) | **18**: 9 cluster fills, 6 arena, 3 spare | count `IsA("Light")` |
| Arena only | 93 parts, 7 lights | **80 parts, 6 lights** | the same counts on `MogArena` |
| Placed mesh triangles in the Arcade | 0 | **200k** (about 160k planned) | sum of each MeshPart's kit `Tris` attribute |
| Unique mesh triangles | 0 | 70k | sum over `ArcadeKit` |
| Texture size | n/a | 512 px (1,024 for the murals and the crowd backdrop) | kit check |
| Particles | 0 | 2 emitters, rate 40 or less, only during an arena result | code review |
| Client animation | none | one loop at 10 Hz or less; only within 80 studs; skipped when `SavedQualityLevel` is 3 or below | code review and MicroProfiler |

**Re-cut the venue-wide light cap.** The E3 plan gave the whole venue 30 lights and the Arcade 3, but the Arcade already has 24. The proposed venue cap is **42**:
- Arcade: 18
- Lobby 4, Café 3 (was 4), Snack Bar 3, Lounge 2 (was 3), Stage 3 (was 4), Photo Corner 2, Prize Counter 2, Sky Climb 2, Jam Rooms 1, Balcony 1 (zones that are not rebuilt for the soft launch lose one light each)

Where the parts come from:
- removing the 110 carpet confetti parts and the 17 invisible `Glow` parts in AO1
- replacing the 36 silhouette `Figure` parts in the arena with one textured backdrop in AO2 or AO8
- trusses, legs and frames becoming meshes in AO2

## 4. Rules every stage keeps

1. **Upgrades are idempotent.**
   - `Venue.ensure()` calls a new `Venue.upgradeArcade(arcade)`. It reads a `LookVersion` attribute on the Arcade folder and runs each missing stage step in order (AO1 = 1, AO2 = 2, and so on), then sets the version.
   - Every step finds things by name, so running it twice changes nothing.
   - A fresh `Venue.build()` ends at the latest version.
2. **Stations are re-skinned, never recreated.**
   - These names and positions stay: `Snake_1..3`, `RunEscape_1..3`, `SnackDrop_1..3`, `BrickBuddies_1..3`, `MountainRacers_1..2`, `BasketToss_1..3`, `SpellVolley_1..3`.
   - So do their `GameType` attribute, the `GameStation` tag, `Seat1..n` and the prompt behaviour.
   - Only visual children are swapped.
3. **The regulars' contract.**
   - Every cabinet keeps an invisible collidable `Body` part: 9 tall, centred at y 4.5, the same size as today. It also keeps a `Screen` part, because `RegularService` places its play spots from those two.
   - Mesh shells are `CanCollide = false` and `CanQuery = false`.
   - Nothing collidable goes on an aisle leg between the corners in `Config.Regulars.Aisles`. The leg check is a blockcast at y 3.5, and anything taller than 0.5 counts. Floor strips are CanCollide off.
   - The pass condition: RegularService prints no "aisle corners are cut off" warning, and the number of cabinet spots matches the AO1 baseline.
4. **The arena hooks survive the rebuild.**
   - The model is still named `MogArena` and keeps the same groups: `Podium.PromptAnchor`, `Stage` with two children carrying a `Contestant` attribute, `Screen.Display.ScreenGui` with the labels `Title`, `TimerHeader`, `Timer`, `Bracket1-3`, `HighlightsHeader` and `Highlights1-2`, `ChallengePad` with its `Contestant` marks, `Crowd.CrowdSpot_NN` (`Side`, `Tier`), `CameraSpots.CameraSpot_*` (`Look`) and every `Role` attribute.
   - The positions stay within 1 stud of today's, unless Daniel approves a move.
5. **Aisles:** the main loop stays 14 studs wide and secondary aisles 10. No dead ends.
6. **No economy changes.** No stage adds a ticket source, a price, a random item or a purchase prompt.
7. **The order of a Studio test.**
   - First run `scripts/check.sh`.
   - Then run text checks with `execute_luau`: counts, hooks, `LookVersion`, and the console.
   - Then a playtest walk.
   - At most **one screenshot per view**: the spawn view, `CameraSpot_Wide`, the entrance aisle and the cluster that changed.
   - After the stage, Daniel saves the backup (Venue plus ArcadeKit).

## 5. Stages (one card each, in build order)

**AO1: Dark floor, light budget and the upgrade hook** (Label: Art)
- **What changes:**
  - The navy floor gets the generated carpet material, and the 110 confetti parts are removed.
  - About 24 cyan floor LED strips trace the main loop.
  - The ceiling rings go from 4 to 6, purple.
  - The 17 cabinet PointLights become 9 cluster fills.
  - A client-side zone tint lowers the ambient light while the player stands inside the Arcade bounds. It fades over 1 second and lives in `Config.ArcadeLook`.
  - `Venue.upgradeArcade` and the `LookVersion` attribute are added.
  - `ServerStorage.ArcadeKit` is created, holding one test mesh.
- **Acceptance:**
  - [ ] The Arcade has 430 parts or fewer and 14 lights or fewer.
  - [ ] `LookVersion` is 1.
  - [ ] Running `ensure` a second time leaves both counts unchanged.
  - [ ] Every station is present.
  - [ ] There is no RegularService cut-off warning, and the spot-count baseline is recorded in the card.
  - [ ] The café and the lobby `Lighting` look the same as before.
  - [ ] The test mesh survives a save, a reopen and a private-server join.
- **Test:**
  - A Lune spec for the pure step list: which steps run from version N, and the order is stable.
  - In Studio: the counts by text, the tint checked by reading `Lighting.Ambient` inside and outside the Arcade bounds, and one screenshot of the entrance aisle.
- **Risks:** the zone tint must not fight the photo booth or other zone lighting later. If the carpet texture is too busy, it shimmers on phones. A generated asset might not load in a live server.
- **Daniel:** do one private publish (Q3), then save the backup.

**AO2: Rebuild the Mog Arena** (Label: Art)
- **What changes:**
  - A stage-floor material goes on the deck and the pad.
  - The podium, the screen frame, the truss and two speaker stacks become meshes.
  - Magenta and cyan edge strips run around the pit and the deck lip.
  - The bleachers keep their parts but get the `Trim` colour and neon nosing.
  - The 36 figure parts become one textured backdrop per side, if the crowd texture is ready; otherwise this moves to AO8.
  - Up to 6 lights: 4 key spots, the screen's SurfaceLight and one podium light. The pad's point light is dropped.
  - Rebuilt through version 2: the old `MogArena` is destroyed and the new one built, with all the hooks from rule 4.
- **Acceptance:**
  - [ ] The arena has 80 parts or fewer and 6 lights or fewer.
  - [ ] All the hook names and attributes exist (one `execute_luau` that lists them).
  - [ ] A tournament runs from sign-up to champion, and the screen labels update.
  - [ ] The FirstHint arrow reaches `ChallengePad`.
  - [ ] Each `CameraSpot` still frames the stage.
- **Test:**
  - Hooks and counts by text.
  - `DevCommands` to force a sign-up and a casual mog against Pixel Pete.
  - Screenshots from `CameraSpot_Wide` and `CameraSpot_StageFront`.
- **Risks:** any edits Daniel made by hand to `MogArena` in Studio are lost (export a copy first). TournamentService reads the hooks once at server start, so test after a full restart.
- **Daniel:** approve the arena's look from the two screenshots.

**AO3: Cabinet shells and marquees** (Label: Art)
- **What changes:**
  - The 12 cabinets (Snake, Run and Escape, Snack Drop, Brick Buddies) get the upright or wide mesh shell.
  - Each gets a lit marquee: a Neon frame, a generated backdrop and SurfaceGui text in the game's colour.
  - Each gets a neon edge strip down the front corners.
  - `Body` (invisible) and `Screen` are kept. The `Panel` and `Glow` parts are removed.
- **Acceptance:**
  - [ ] There are 7 parts or fewer per cabinet.
  - [ ] Seats, prompts and every game start as before.
  - [ ] The RegularService spot count equals the baseline, and regulars play at the cabinets.
  - [ ] Each marquee name can be read from 30 studs on phone landscape.
- **Test:**
  - Counts and hooks by text.
  - Sit at one cabinet of each game (`("seat", "Snake_1")` and the others) and finish one match.
  - One screenshot of the Snake arc and one of the Snack Drop row.
- **Risks:** a mesh pivot or facing mistake turns screens away from the seats, so check the shell's look vector against `Screen`. A shell wider than 5 or 7 studs would narrow the 14-stud pitch.

**AO4: Racing, air hockey and hoop machines** (Label: Art)
- **What changes:** the 2 racing rigs, the 3 air hockey tables and the 3 hoop machines get mesh shells, and their colliders keep today's sizes.
- **Acceptance:**
  - [ ] Each station plays one full match (a Racers countdown, a Bagel Tennis game against a second seat or the bot, one Basket Toss round).
  - [ ] No machine grows its footprint by more than 1 stud.
  - [ ] Arcade lights are unchanged.
- **Test:** text checks, then three seated matches and one screenshot of the Sports Court.
- **Risks:** the hoop's backboard and its sway are part of the Basket Toss feel, so keep the hoop geometry the Sim expects (check `Config.BasketToss` before changing any sizes).

**AO5: Entrance plaza and signage** (Label: Art)
- **What changes:**
  - An entrance arch with a neon "ARCADE" sign at the lobby opening (x 105..145). The hanging `ARCADE` sign over the arena is removed.
  - The giant joystick landmark.
  - A ticket mascot kiosk at (130, 88), which is decoration only and takes no tickets.
  - A "Top Scores" wall over the entrance that reads the existing cabinet boards (`Config.BestScores`) and shows scores only, never mog tallies.
  - Zone signs for the clusters in arcade-plan 5a.
- **Acceptance:**
  - [ ] From the spawn, the joystick is in the default view, with a bearing under 45°, checked by a raycast from (24, 3, 132).
  - [ ] Nothing in the plaza blocks the aisle legs.
  - [ ] The Top Scores wall shows the current board values.
- **Test:** a sightline raycast and the counts by text, then one screenshot from the spawn.
- **Risks:** the planned joystick spot (90, 60) overlaps `Snake_1` at about (84, 61). See Q4.

**AO6: Attract screens and the living arcade** (Label: UI)
- **What changes:**
  - A client module, `ArcadeAttract`, makes idle cabinet screens cycle the game name, "SIT TO PLAY" and the top score.
  - Occupied screens stay still.
  - Marquees breathe slowly, the floor LEDs chase along the loop, and the ceiling rings drift in colour.
  - Sound beds per cluster (approved `Sfx` only, quiet, fading with distance).
  - A gold ticket pop at a machine after a paid win.
  - Pure timing goes in `Shared/AttractRules`, and the values go in `Config.ArcadeLook`.
- **Acceptance:**
  - [ ] There is no server traffic.
  - [ ] There is one update loop at 10 Hz or less.
  - [ ] Animation pauses when the player is more than 80 studs away and on quality level 3 or below.
  - [ ] Nothing changes faster than 3 times a second.
  - [ ] The ticket pop never plays on a loss or on a 0 payout.
- **Test:**
  - A Lune spec for `AttractRules`: cycle order, the flash-rate ceiling and the idle-versus-occupied rule.
  - In Studio: read the screen label text twice, 3 seconds apart; check the MicroProfiler frame time stays flat; record one short screenshot pair.
- **Risks:** too many SurfaceGui updates on phones, so update only the screens on screen and nearby. Sound beds can stack up with music.
- **Ethics:** pass. The pop celebrates play, no score list names losers, and nothing is paid.

**AO7: Decoration pass** (Label: Art)
- **What changes:**
  - The 4 decorative claw machines are restyled with the claw machine shell and stay non-playable (no prompt) until card CLAW1 makes them the ticket prize alternative Daniel asked for. Keep their names and a clear front so CLAW1 can add a prompt.
  - The 6 roller lanes get the lane shell and stay decoration until Ramp Roll (X3).
  - Two wall murals.
  - A rest nook with benches at (180..200, 80..100).
  - Neon wall edge strips replace the `WallStripe` parts.
  - Two 14-stud slots are reserved and marked for the Wave 1 cabinets (Mole Mallet and Target Gallery), because the arena took their band.
- **Acceptance:**
  - [ ] The Arcade has 480 parts or fewer and 15 lights or fewer.
  - [ ] There is no cut-off warning.
  - [ ] The claws show no prizes that imply odds or a purchase (empty or generic props only) until CLAW1 defines the pool.
- **Test:** counts by text, a regulars walk, and one screenshot per corner that changed.
- **Risks:** the reserved slots must not fall on the regulars' legs. Showcases must not read as a game of chance (policy, arcade-plan 5b).

**AO8: Arena show effects and the crowd backdrop** (Label: Social)
- **What changes:**
  - Client-only show cues on mog events the client already receives: key lights sweep at the reveal; at the result, confetti cannons fire and the deck strip pulses in the winner's colour.
  - The textured crowd backdrop goes in, if it was not done in AO2.
  - The bleacher NPC crowd stays with card CL1, which uses `CrowdSpot_NN`; this stage only hands the spots over.
- **Acceptance:**
  - [ ] Effects play only during a result.
  - [ ] There are 2 emitters or fewer and they stop within 3 seconds.
  - [ ] No effect sits on the loser (the policy review: no impact or harm look).
  - [ ] Nothing flashes faster than 3 Hz.
- **Test:** a casual mog against a regular with the console clear, the emitter count by text, and one screenshot at the result.
- **Ethics:** pass. The celebration is big for the winner, there is a rematch for the loser, and there are no tallies.

## 6. Economy, policy and performance summary

- **Economy:** no stage changes payouts, caps, prices or odds, so no `economy-analyst` run is needed. One exception: if AO7's showcases ever link to a purchase, they become a monetization card and need the full ethics check.
- **Policy:** no coin-pusher or slot-machine look-alikes; claw gameplay only through card CLAW1 (paid-random-item rules, odds shown). No casino lighting patterns. Photosensitive-safe flash rates. Original names and art. The arena effects keep to `docs/review-policy-mog.md` (no harm look, preset text only).
- **Performance:** the caps in section 3 are checked at the end of every stage. The playtester runs one phone-emulator pass after AO3 and after AO6. A real mid-range phone check goes into the LC1 launch card.

## 7. Open questions for Daniel

1. **Claws.** *Decided 2026-11-01: a ticket prize machine like the wheels with its own pool, built later as card CLAW1 (see the decisions at the top).* Original question: should the 4 claw machines become non-playable prize showcases, or stay as decorative claws? *Recommendation was: showcases.* A claw full of plushies reads as a game of chance in a game where tickets can be bought with Robux, and arcade-plan 5b already cut prize claws.
2. **Darkness.** Should the Arcade be darkened only for players standing inside it, with a client-side tint, or for the whole venue by lowering the global `Lighting.Ambient`? *Recommendation: the client-side tint.* Neon needs a dark room, and the café, snack bar and lobby should stay warm and bright.
3. **A live check of generated assets.** Can you do one private publish after AO1 to confirm that a generated mesh and material load in a real server and belong to Aether Sim Studio? *Recommendation: yes, before AO2 starts.* Twenty-odd assets shouldn't depend on an untested path.
4. **Joystick spot.** The venue plan put it at (90, 60), which overlaps `Snake_1`. Should it move to (88, 46)? *Recommendation: (88, 46).* It is about 37° right of the spawn's view, clears the Snake arc and the regulars' legs, and its line from the spawn passes over the 16-high x 60 wall at about 22 studs. A sightline raycast in AO5 confirms it.
5. **Budgets and order.** Do you approve an Arcade cap of 18 lights and 480 parts, a venue cap of 42 lights (replacing E3's 30), and building the arena second (AO2) rather than last? *Recommendation: yes to all three.* The arena is the launch feature you called lame, and the floor stage first frees the budget it needs.
