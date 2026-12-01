# Card pack: 90 new original pets

Requirement: R-0071 (90 new pets before launch: 58 today, 148 after). Ticket T5 of the public launch plan. Lane: game-design (art and economy also apply). Risk: medium (wheel pools change, no save data change). Builder: main session with the `cosmetic-catalog` skill. Reviews: `economy-analyst` (`docs/reviews/pets-90-economy.md`), one Studio asset check.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| PO approves the name and look list (standing rule, card 105) | [x] PO 5, 2026-11-30 |
| Batch 1 Arcade Floor: art, Catalog, commit | [x] t5, 2026-11-30 |
| Check: batch 1 pets load in a Studio play session (server clone) | [x] 4 of 15 equipped (Common, Rare, Epic, Legendary); published-server check is Daniel's |
| Batch 2 Snack Bar | [x] t5b2, 2026-11-30: 15 pets, 4 of 15 equipped in a Studio play session |
| Batch 3 Cafe Corner | [x] t5b3, 2026-12-01: 15 pets, 4 of 15 equipped in a Studio play session |
| Batch 4 Game Night | [x] t5b4, 2026-12-01: 15 pets, 4 of 15 equipped in a Studio play session |
| Batch 5 Bold and Sporty | [x] t5b5, 2026-12-01: 15 pets, 4 of 15 equipped in a Studio play session |
| Batch 6 Sky, Space and Snow | [x] t5b6, 2026-12-01: 15 pets, 4 of 15 equipped in a Studio play session |
| Economy check | [ ] |
| Studio asset check | [ ] |
| Close-out cards | [ ] |

## Summary

The Catalog has 58 pets. The pack adds 90 original pets in 6 batches of 15, so the Pet Book (T4) has 148 pets to collect at launch. Each batch has one theme so the art reads as a set. Pets are the only cosmetic after T3, so variety is the main reward of the wheels.

Mix: Common 30, Rare 27, Epic 21, Legendary 12. After: Common 50, Rare 45, Epic 34, Legendary 19 (148).

Per batch: B1 to B4 have Common 5, Rare 5 (B5 and B6: 4), Epic 3 (B5 and B6: 4), Legendary 2.

## Trend fit and rules for every pet

Source: `docs/trends.md`, "Cosmetics and pets" and "Bold, sporty and techy pets". The brief is current (review by 2026-12-31). What the trends changed in this spec:
- **Rarity by silhouette, accent colour and motion, not by size or glow.** All pets stay in the 1.5 to 2.5 stud band. Glow is only a trim (Rare: Neon trim on one small part) or one emitter (Epic and Legendary, at most 5 particles a second). The icon has the rarity glow. The model does not need a big glow.
- **One mythic per pool.** The pool has Arcade Dragon and Starlight Unicorn. No new dragon, phoenix, gryphon or unicorn. The 12 new Legendaries are 12 different shapes.
- **Theme spread.** In each batch at most 4 pets share one creature kind. In all 90 pets, no creature kind appears more than twice, and at most 4 pets stand on a hover base or board (Skate Iguana, Surf Dolphin, Chrome Stallion, Leap Springbok).
- **Bold beside cute.** Batch 5 is the bold, sporty and techy set: saturated primary colours, trim lines, confident half-lidded eyes. No team colours, no weapon.

Look rules for every prompt: big head, big eyes, one hero feature that reads at 2 studs on a phone. Mouth closed or a small smile with no teeth. No angry brow. No gambling look (no slot reels, no money, no card suits). No real brand, logo or known character. No name close to a known franchise.

## The 90 pets

Hover column: PetStyle (Float, Bounce or Glide, see `Config.PetMotion.Styles`) and PetHover in studs. Names are 18 characters or fewer. Each id was checked against every id in `src/shared/Catalog.luau` (all kinds).

### Batch 1: Arcade Floor (joystick, pixel, token, cabinet, pinball creatures)

| # | Id | Name | Rarity | Look prompt (`generate_mesh`) | Hover |
|---|---|---|---|---|---|
| 1 | JoystickNewt | Joystick Newt | Common | Round orange newt, red ball-top joystick on its head, small smile | Bounce 0.5 |
| 2 | TokenGecko | Token Gecko | Common | Round yellow gecko, gold coin stripe down its back, big eyes | Float 0.6 |
| 3 | PixelPig | Pixel Pig | Common | Pink pig built from soft square blocks, tiny curly tail | Bounce 0.5 |
| 4 | ScoreSeal | Score Seal | Common | Round blue seal with a glowing white digit patch on its belly | Float 0.7 |
| 5 | ButtonBeetle | Button Beetle | Common | Red beetle whose shell is a big round arcade button | Bounce 0.5 |
| 6 | TicketTapir | Ticket Tapir | Rare | Grey-blue tapir, long ticket strip scarf, rare-blue Neon trim on the strip | Float 0.9 |
| 7 | PrizePug | Prize Pug | Rare | Fawn pug with a tiny gold trophy cup on its head and a ribbon collar | Bounce 0.8 |
| 8 | BumperPuffin | Bumper Puffin | Rare | Puffin with a round pinball bumper belly, blue Neon ring trim | Glide 1.0 |
| 9 | RhythmRaccoon | Rhythm Raccoon | Rare | Raccoon in a dance-pad scarf of four coloured squares, headphones | Float 0.9 |
| 10 | QuarterLlama | Quarter Llama | Rare | Cream llama with a saddle made of stacked coins, one Neon coin | Float 1.0 |
| 11 | JoystickOctopus | Joystick Octopus | Epic | Purple octopus, eight arms ending in tiny joystick balls, rounded head with panel seams | Float 1.3 |
| 12 | MarqueeManta | Marquee Manta | Epic | Wide flat manta ray shaped like a cabinet marquee with a row of lit bulbs, violet trim | Glide 1.5 |
| 13 | CartSalamander | Cart Salamander | Epic | Violet salamander with a fan-shaped game cartridge frill, one slow sparkle emitter | Bounce 1.1 |
| 14 | GildedClawMoose | Gilded Claw Moose | Legendary | Gold moose, antlers shaped as two crane-claw arms, one soft aura emitter | Float 1.8 |
| 15 | HighscoreGiraffe | Highscore Giraffe | Legendary | Compact gold giraffe, long neck with stacked glowing digit panels, small crown | Float 2.0 |

### Batch 2: Snack Bar (snack-and-animal hybrids)

| # | Id | Name | Rarity | Look prompt (`generate_mesh`) | Hover |
|---|---|---|---|---|---|
| 16 | PretzelDoxie | Pretzel Doxie | Common | Brown long dog whose tail is a salted pretzel twist | Bounce 0.5 |
| 17 | NachoArmadillo | Nacho Armadillo | Common | Orange armadillo with chip-shaped shell plates, cheese-yellow belly | Float 0.6 |
| 18 | SodaHippo | Soda Hippo | Common | Round teal hippo with a straw-shaped tuft and tiny bubble dots | Float 0.7 |
| 19 | FryFinch | Fry Finch | Common | Yellow finch with a tuft of golden fries and a red tray base | Glide 0.8 |
| 20 | CottonLamb | Cotton Lamb | Common | Pink and blue cotton-candy fleece lamb, small stick under one hoof | Bounce 0.5 |
| 21 | WaffleWombat | Waffle Wombat | Rare | Tan wombat with a waffle-grid shell and a butter-yellow square on top | Float 0.9 |
| 22 | ChurroChameleon | Churro Chameleon | Rare | Cinnamon chameleon, curled sugar-swirl tail, blue Neon eye ring | Bounce 0.9 |
| 23 | SlushieYak | Slushie Yak | Rare | Fluffy yak with a red and blue swirl slushie cup between its horns | Float 1.0 |
| 24 | TacoToucan | Taco Toucan | Rare | Toucan with a folded taco-shell wing and a large orange beak | Glide 1.0 |
| 25 | ShakeCow | Shake Cow | Rare | Pink cow with a tall milkshake glass hat, cherry on top | Bounce 0.9 |
| 26 | PopcornPeacock | Popcorn Peacock | Epic | Peacock with a tail fan of popcorn kernels, purple trim, one kernel emitter | Float 1.3 |
| 27 | FizzFennec | Fizz Fennec | Epic | Big-eared fennec with soda-bubble ear tips and a bubble trail emitter | Glide 1.4 |
| 28 | PretzelPangolin | Pretzel Pangolin | Epic | Pangolin with pretzel-knot scales in rows, violet salt crystals | Float 1.2 |
| 29 | SundaeSwan | Sundae Swan | Legendary | White swan with soft-serve swirl wings and a gold cherry crown, one aura emitter | Glide 2.0 |
| 30 | CaramelCamel | Caramel Camel | Legendary | Gold caramel camel, candy-apple saddle, glossy gold humps, striped sugar blanket | Float 1.8 |

### Batch 3: Cafe Corner (cosy animals with cafe gear)

| # | Id | Name | Rarity | Look prompt (`generate_mesh`) | Hover |
|---|---|---|---|---|---|
| 31 | BiscuitBeagle | Biscuit Beagle | Common | Tan and white beagle with a biscuit in a paw-print pattern on its back | Bounce 0.5 |
| 32 | MuffinMole | Muffin Mole | Common | Small brown mole with a blueberry muffin top as a hat | Float 0.6 |
| 33 | CocoaGoat | Cocoa Goat | Common | Cocoa-brown goat with a marshmallow tuft and tiny round horns | Bounce 0.5 |
| 34 | HoneyHamster | Honey Hamster | Common | Round golden hamster holding a honey dipper, drip on its cheek | Float 0.6 |
| 35 | ChaiChinchilla | Chai Chinchilla | Common | Soft grey chinchilla with a spice-brown tea bag tag on its tail | Float 0.7 |
| 36 | BaristaBadger | Barista Badger | Rare | Badger in a green apron, small steam wisp, rare-blue Neon steam wand | Float 0.9 |
| 37 | MatchaDormouse | Matcha Dormouse | Rare | Soft green dormouse, bamboo whisk tail, cream foam cap | Bounce 0.8 |
| 38 | PastryParrot | Pastry Parrot | Rare | Parrot with croissant-curl wings and a sugar-glaze sheen | Glide 1.0 |
| 39 | KettleKoala | Kettle Koala | Rare | Grey koala with a kettle spout hat and a steam puff | Float 0.9 |
| 40 | FoamManatee | Foam Manatee | Rare | Round pale manatee with a latte-foam leaf on its back, blue Neon fin trim | Float 1.1 |
| 41 | ChandelierMoth | Chandelier Moth | Epic | Moth with lamp-shade wings that glow warm, violet crystal drops, one glow emitter | Glide 1.5 |
| 42 | TeapotSeahorse | Teapot Seahorse | Epic | Seahorse shaped like a round teapot, curled spout tail, violet porcelain pattern | Float 1.3 |
| 43 | LatteArtLynx | Latte Art Lynx | Epic | Cream lynx with a leaf pattern on its coat, tufted ears, round friendly face | Bounce 1.0 |
| 44 | BruleeTortoise | Brulee Tortoise | Legendary | Tortoise with a glossy caramel-gold sugar-crust shell, cream belly, one aura emitter | Float 1.6 |
| 45 | GildedHeron | Gilded Heron | Legendary | Compact gold heron with a teacup-shaped body and a long curled neck | Glide 2.1 |

### Batch 4: Game Night (board, dice, puzzle and story creatures)

| # | Id | Name | Rarity | Look prompt (`generate_mesh`) | Hover |
|---|---|---|---|---|---|
| 46 | CardMagpie | Card Magpie | Common | Black and white magpie with a plain card-back tail, star pattern, no suits | Glide 0.8 |
| 47 | DominoDalmatian | Domino Dalmatian | Common | Round white dalmatian with domino-dot spots, floppy ears | Bounce 0.5 |
| 48 | SpinnerHare | Spinner Hare | Common | Lime hare with a game-spinner wheel as a fluffy tail | Bounce 0.5 |
| 49 | CheckerZebra | Checker Zebra | Common | Round zebra foal with a checkerboard mane | Float 0.6 |
| 50 | MeepleFerret | Meeple Ferret | Common | Wooden tan ferret shaped like a game meeple, round head | Float 0.6 |
| 51 | KnightPony | Knight Pony | Rare | Pony shaped like a chess knight piece, rare-blue Neon mane trim | Bounce 0.9 |
| 52 | JigsawJaguar | Jigsaw Jaguar | Rare | Friendly jaguar with jigsaw-piece spots, smile with no teeth | Float 0.9 |
| 53 | TileTanuki | Tile Tanuki | Rare | Round tanuki with a leaf-top and a stack of wooden tiles on its back | Float 0.9 |
| 54 | RiddleRaven | Riddle Raven | Rare | Navy raven with a question-mark tail and a Neon eye ring | Glide 1.0 |
| 55 | QuestQuokka | Quest Quokka | Rare | Smiling quokka with a tiny map backpack and a compass charm | Bounce 0.8 |
| 56 | WizardWallaby | Wizard Wallaby | Epic | Wallaby with a tall violet star hat and a glowing staff, one star emitter | Bounce 1.2 |
| 57 | DiceDragonfly | Dice Dragonfly | Epic | Dragonfly with a white dice-dot body and four glass wings, violet edges | Glide 1.6 |
| 58 | StorybookStoat | Storybook Stoat | Epic | Stoat with a book-page cape, ribbon bookmark tail, violet cover trim | Float 1.2 |
| 59 | CrownLion | Crown Lion | Legendary | Round gentle lion, large gold crown mane, calm smile with no teeth, one aura emitter | Float 1.9 |
| 60 | GildedDodo | Gilded Dodo | Legendary | Gold dodo with a chess-crown plume and a glossy gold chest | Bounce 1.8 |

### Batch 5: Bold and Sporty (gentle-tough animals, gear and hover bases)

| # | Id | Name | Rarity | Look prompt (`generate_mesh`) | Hover |
|---|---|---|---|---|---|
| 61 | HelmetBison | Helmet Bison | Common | Round orange bison with a plain striped helmet, no team colours | Float 0.6 |
| 62 | GoggleEmu | Goggle Emu | Common | Lime emu with large sport goggles on its brow | Bounce 0.5 |
| 63 | ScarfRam | Scarf Ram | Common | Cobalt ram with rounded horns and a striped scarf | Float 0.6 |
| 64 | SkateIguana | Skate Iguana | Common | Green iguana on a small flat violet hover board | Glide 0.8 |
| 65 | KickKiwi | Kick Kiwi | Common | Round brown kiwi bird in bright orange sneakers | Bounce 0.5 |
| 66 | DashKangaroo | Dash Kangaroo | Rare | Cobalt kangaroo with a headband and a white trim stripe | Bounce 0.9 |
| 67 | BoltCheetah | Bolt Cheetah | Rare | Orange cheetah with a lightning stripe, half-lidded eyes, closed smile | Float 0.9 |
| 68 | SurfDolphin | Surf Dolphin | Rare | Blue dolphin on a short hover board, Neon wave trim | Glide 1.1 |
| 69 | VisorOstrich | Visor Ostrich | Rare | Round ostrich with a lime visor and long neck stripes | Bounce 0.9 |
| 70 | ThrusterTerrapin | Thruster Terrapin | Epic | Terrapin with plated shell and two small violet thruster nozzles | Float 1.3 |
| 71 | SummitIbex | Summit Ibex | Epic | Ibex with curled round horns, climbing rope and a violet harness | Bounce 1.2 |
| 72 | LeapSpringbok | Leap Springbok | Epic | Springbok on spring legs with a violet stripe and a headband | Bounce 1.4 |
| 73 | VisorCondor | Visor Condor | Epic | Cobalt condor with visor face and wing panels, no hooked beak | Glide 1.6 |
| 74 | ChromeStallion | Chrome Stallion | Legendary | Chrome horse on a gold hover base, gold visor, one light trail emitter | Glide 2.0 |
| 75 | ChampionOx | Champion Ox | Legendary | Gold ox with a laurel ring and a gold medal on a ribbon, calm eyes | Float 1.8 |

### Batch 6: Sky, Space and Snow (Snow Day, rockets and kites)

| # | Id | Name | Rarity | Look prompt (`generate_mesh`) | Hover |
|---|---|---|---|---|---|
| 76 | SnowGoose | Snow Goose | Common | Fluffy white goose with red mittens on its feet | Float 0.7 |
| 77 | MittenMarmot | Mitten Marmot | Common | Round brown marmot with oversized blue mittens | Bounce 0.5 |
| 78 | SatelliteSheep | Satellite Sheep | Common | Round sheep with two small dish antennae on its wool | Float 0.7 |
| 79 | KitePigeon | Kite Pigeon | Common | Grey pigeon with a diamond kite tail in two bright colours | Glide 0.9 |
| 80 | OrbitQuail | Orbit Quail | Common | Tiny round quail with a small ring around its belly | Bounce 0.5 |
| 81 | AuroraNarwhal | Aurora Narwhal | Rare | Pale narwhal with a short rounded horn and Neon green-blue ribbons | Float 1.1 |
| 82 | CometPika | Comet Pika | Rare | Round pika with goggles and a small comet tail, Neon tip | Bounce 0.9 |
| 83 | SnowYeti | Snow Yeti | Rare | Small white furry yeti with big blue eyes, scarf, rare-blue Neon snowflake | Float 0.9 |
| 84 | LunarLoris | Lunar Loris | Rare | Big-eyed loris in a round glass space helmet | Float 1.0 |
| 85 | SnowglobeLemming | Snowglobe Lemming | Epic | Lemming inside a clear dome with slow snowflakes, violet base, one snow emitter | Float 1.3 |
| 86 | PlanetPlatypus | Planet Platypus | Epic | Platypus with a ringed planet on its belly and violet ring trim | Float 1.3 |
| 87 | AuroraCaribou | Aurora Caribou | Epic | Caribou with antlers carrying violet and teal aurora ribbons | Float 1.5 |
| 88 | WindmillStork | Windmill Stork | Epic | Stork with pinwheel wings that turn slowly, violet pinwheel centres | Glide 1.6 |
| 89 | EclipsePanther | Eclipse Panther | Legendary | Gentle black panther with a gold eclipse ring behind its head, no teeth, one aura emitter | Float 1.9 |
| 90 | GoldenCometHare | Golden Comet Hare | Legendary | Gold hare with a glowing comet tail, long ears, one light trail emitter | Glide 2.0 |

Count check: Common 30, Rare 27, Epic 21, Legendary 12 (the spec checks it).

Name flags for the PO: none are known franchise names. Slang or hard words to consider: "Brulee" (a dessert word), "Quokka" and "Loris" (real animals, not characters). The PO can swap any name before art starts.

## Art pipeline (per batch)

Do the batches in order. Start a batch only when the PO approved the table and the previous batch is committed.

1. **Make the mesh.** `generate_mesh` with the look prompt, 2 to 3 jobs at a time (rate limits). One pet per job. Add the look rules above and the rarity rule (silhouette, accent colour, one hero feature) to each prompt.
2. **Inspect.** Look at 4 views (front, back, left, three-quarter) per pet. Reject a pet with teeth, an angry brow, a gambling look or a brand look. Regenerate once. If it still fails, ask the PO for a new look line.
3. **Set the model.** Size about 1.5 to 2.5 studs. `CollisionFidelity = Box`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `Massless = true`. Attributes from the table: `PetHover` (studs, at most `Config.PetMotion.MaxHover` = 3), `PetStyle` (Float, Bounce or Glide), `PetTricks` by rarity:
   - Common: `Wiggle,Nod`
   - Rare: `Wiggle,Nod,Hop,Twirl`
   - Epic: `Wiggle,Hop,Twirl,Nuzzle`
   - Legendary: `Twirl,Nuzzle,Flip,Orbit`
   Rare uses one small Neon trim. Epic and Legendary use at most one `ParticleEmitter` (5 particles a second or fewer). No `PointLight`.
4. **Place it.** Put the model under `ServerStorage.Assets.Cosmetics.<id>`. The model name equals the id.
5. **Icon.** A 512 px PNG, transparent background, three-quarter view, soft glow in the rarity colour from `Config.RarityColors` (the glow is in the icon, not on the model). Upload it and keep the asset id.
6. **Asset report.** One file for the pack, `docs/reviews/pets-90-assets.md`, with one table per batch: id, mesh asset id, icon asset id, owner, date, view check (pass or fail). Owner is "Daniel (user)" for each `generate_mesh` asset and each icon uploaded with his login. Memory note: these assets belong to Daniel's user, not the group that owns the place. Live loading of user-owned assets in the group place is not verified, so the report has a column "loads in published server" (yes, no or not tested).
7. **Gate after batch 1.** Before batches 2 to 6, publish batch 1 to a private server (Daniel publishes, nothing goes live without him) and check that the 15 pets show for another player. If they do not load, stop and ask the PO: the fix is to upload the assets to the group. Do not make 75 more pets first.
8. **Catalog.** Add the batch's entries only when its models and icons exist (below). A pet in the Catalog without a model or icon must never ship, because the wheel can roll it.
9. **Commit.** One commit per batch with the Catalog entries, the asset report rows and the spec update. A builder can use a worktree-safe claim of `src/shared/Catalog.luau` and `tests/specs/catalog.spec.luau` for each batch.

## Catalog entries and wheel pools

Shape (same as `Catalog.luau` line 62). Add a block `-- Launch pets, batch N: <theme>` after Trophy Titan, one line per pet:

```lua
add({ id = "JoystickNewt", name = "Joystick Newt", kind = "Pet", rarity = "Common", model = "JoystickNewt", icon = "rbxassetid://<icon id>" })
```

No `season`, no `test`, no `perk`, no `starter`. (Perks for new pets belong to a later card.)

Wheel pools: `Catalog.pool` gives every non-retired pet to its rarity list, and `WheelService` picks uniformly within the rarity. So new pets enter every wheel by rarity with no Config change. Wheel prices and rarity weights do not change. Per-pet odds fall (Common 70% on Basic now splits over 50 pets, not 20). The odds list must still show every prize (`docs/review-policy-odds.md`).

Season: the Season 1 wheel is closed (`Config.Season.Open = false`). No new pet has `season`. Open question for Daniel: should Batch 6 (Snow Day) debut on the Season 1 wheel first, as the trends brief suggests? The default in this pack is no, because the season wheel is closed.

Economy check: when each batch lands, and again at the end, `economy-analyst` re-runs the wheel odds with the new pool sizes and writes `docs/reviews/pets-90-economy.md`. It answers:
- spins to the first Epic and first Legendary on each wheel for a player with free tickets only;
- expected spins to complete each rarity with 50, 45, 34 and 19 pets, and whether a duplicate rule or pity rule is needed;
- how small a per-pet odds line gets and whether it still fits the odds list;
- how often a Legendary announcement fires (it depends on the rarity odds, which do not change).

## Acceptance criteria

1. The Catalog has 148 pets: Common 50, Rare 45, Epic 34, Legendary 19. The 90 new ids come from the table, with the table's name and rarity.
2. No new id clashes with an existing id of any kind. No id or name of the first 58 pets changes. Every name is 18 characters or fewer.
3. Every new pet has `kind = "Pet"`, a `model` equal to its id and an `icon` that starts with `rbxassetid://`. None has `season`, `test` or `perk`.
4. Every new pet has a model under `ServerStorage.Assets.Cosmetics.<id>` with `PetHover` (0 to 3), `PetStyle` (Float, Bounce or Glide) and `PetTricks` set, size 1.5 to 2.5 studs, and at most one `ParticleEmitter` and no `PointLight`.
5. Every new pet has a 512 px icon with a glow in its rarity colour.
6. A player can equip each new pet, and it follows the player and shows for other players (Studio, a sample of 3 per rarity per batch at least, all 90 for the model and icon check).
7. Each batch's 4-view check passed: no teeth, no angry brow, no gambling look, no brand look.
8. `docs/reviews/pets-90-assets.md` lists the mesh and icon asset ids for all 90 pets, the owner of each asset and whether it loads in a published server.
9. Every wheel can roll every rarity, and the wheel prize and odds lists show the new pets with shares that sum to 1 per wheel. Wheel prices and rarity weights are unchanged.
10. `docs/reviews/pets-90-economy.md` exists and the economy-analyst findings are answered or logged as cards.
11. The PO approved the name and look list before the first mesh job.

## Test plan

| AC | Layer | Test | Evidence |
|---|---|---|---|
| 1, 2, 3 | L1 | `lune run tests/run catalog`: the pet count is 148, rarity counts are 50, 45, 34 and 19, the 90 ids from the table all exist, ids are unique, names are 18 characters or fewer, no new pet has season, test or perk, released ids still exist | check output |
| 9 | L1 | `lune run tests/run wheel`: each wheel's prize list holds all pets of its rarities, `prizeOdds` shares sum to 1, every rarity has at least 2 pets | check output |
| 4, 5 | L3 | Studio world audit: for each id under `Catalog.Items` of kind Pet, the model exists under `ServerStorage.Assets.Cosmetics`, has the three attributes in range, size band, at most one emitter, no light; the icon id is set. A script writes one row per pet | `reports/pets-90/model-audit.md` |
| 5, 7 | L4 | Look at the 4-view images and the icon sheet per batch (a contact sheet of 15 icons) | `reports/pets-90/batch-N/` |
| 6 | L4 | Studio playtest: grant tickets with `DevCommands`, equip a sample of 3 pets per rarity per batch, check follow and motion on a phone-size view | `reports/pets-90/equip-check.md` |
| 6, 8 | L4 | Private server with a second player (Daniel publishes): the second player sees the batch 1 pets, then the rest | asset report column |
| 8 | L1 | A check that the asset report has a row for each of the 90 ids (script over the report file) | check output |
| 10 | doc | `economy-analyst` report exists | `docs/reviews/pets-90-economy.md` |

Criterion 11 is a process step: the Status table shows the PO approval before batch 1 starts.

## Config

No new or changed keys. Pools come from the Catalog.

## Metrics

- **Equip rate per pet and per batch.** If one batch is below half of the average equip rate, its theme did not land: do not make more of that theme. Bold pets (batch 5) are the test of the trends brief.
- **Spins to first Epic and first Legendary on free tickets** (from the economy check). If more than a week of free play, add a duplicate or pity rule in a new card.
- **Pet Book completion by rarity** (after T4). If almost nobody passes 30%, the wheels are too wide for the free tickets.
- **Share of wheel spins that end in a pet the player already owns.** If it passes 40% early, offer a duplicate rule.

## Ethics check

Touches rewards, so the checklist applies. Wheel spins with tickets are paid random items, because Robux buys tickets.
- [x] No loss-framed pressure: no "limited" labels, no timers, no expiring pets.
- [x] No exhausting grind: no new source of tickets, and the daily caps stay.
- [x] Purchases separate from play: no new button or prompt.
- [x] No pay-to-win: pets are cosmetic only, and no new pet has a perk.
- [x] Paid random items: the odds list shows every pet with its odds; `ArePaidRandomItemsRestricted` still applies; no trading. Pass if the economy check shows the per-pet odds fit the list.
- [x] Positive social pressure: Legendary announcements are unchanged and celebrate the winner; no shaming; no gifting change.
- [x] Works for a 9-year-old with no Robux: every pet drops from tickets earned by play. The pack makes the pool wider, so the economy check must show the free path still reaches an Epic.

## Notes and decisions

- **Decision:** 6 batches of 15 with one theme each, so the art reads as a set and the PO can approve a batch at a time. The trends cap (3 in 10 on one theme) applies to creature kinds and hover bases inside a batch, not to the batch theme itself.
- **PO decision (2026-11-30, replaces the publish gate):** batches 2 to 6 do not wait for a publish. The 58 pets that exist are also `generate_mesh` assets owned by Daniel's user, and they showed in Daniel's private test of version 728. The builder checks batch 1 in a Studio play session. Daniel's private test before the public publish checks the new pets for a second player.
- **Decision:** no perks and no season tags on the 90 pets, to keep the card small and the pools simple.
- **PO decision (2026-11-30):** batch 6 goes into the main pools at once, not the Season 1 wheel. Daniel asked for 148 pets at launch.
- **PO approval (2026-11-30):** the 90 names and looks are approved as listed. "Brulee Tortoise", "Quest Quokka" and "Lunar Loris" stay: they are plain words and real animals, not brands or characters.
- Shared files: `src/shared/Catalog.luau` and `tests/specs/catalog.spec.luau` are shared with T3 (`pets-only`) and T4. Claim them with `agent-claims.py` for each batch commit.
- Studio: take the lock with `studio-lock.py acquire <owner> --wait 600`. Do not require DataService from a Server `execute_luau` call.

UI brief: none. The Pet Book (T4) and the wheel lists already show Catalog pets.
