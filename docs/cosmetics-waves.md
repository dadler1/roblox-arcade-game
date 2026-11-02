# Cosmetics waves (the 150 plan)

Waves of new candidates for `docs/cosmetics-plan-150.md`. Same method and rules as `docs/cosmetics-batch-1.md`: Studio `generate_mesh` (segmentation none, colours in the prompt, 3 at a time), built to the asset contract, checked with `CosmeticAssets.problems`, kept in `ServerStorage.CosmeticCandidates`, **not** registered in the Catalog and not in `ReplicatedStorage.Assets.Cosmetics` until the private-publish test passes. Every prompt ended with: "Stylised cartoon game asset, hand-painted texture, chunky rounded proportions, soft bevelled edges, bold readable silhouette, bright saturated colours, single object, centred, no base, no background". Particle effects (`Fx` emitter, one per item, rate capped by rarity in `Config.CosmeticFx`) are added in Studio with Roblox's built-in sparkle texture, so nothing extra is uploaded. Back items attach on the model's +Z face turned 180 degrees so the generated front faces out. **The place must be saved by Daniel to keep the candidates**; the ids below rebuild every one.

## Wave 1 (hats and back items, Tier A first)

| id | Name | Kind | Rarity | Tris | Size (studs) | Effect |
| --- | --- | --- | --- | --- | --- | --- |
| `CatEarHeadset` | Cat Ear Headset | Hat | Rare | 1,498 | 1.56 x 1.50 x 0.65 | pink-and-white sparkles drifting up (3/s) |
| `BunnyEarHeadband` | Bunny Ear Headband | Hat | Common | 798 | 1.50 x 1.85 x 0.36 | none |
| `BearEarHeadband` | Bear Ear Headband | Hat | Common | 800 | 1.40 x 1.20 x 0.38 | none |
| `ButterflyHairClip` | Butterfly Hair Clip | Hat | Common | 800 | 1.55 x 1.10 x 0.71 | none |
| `PixelCrown` | Pixel Crown | Hat | Epic | 2,470 | 1.75 x 1.31 x 1.80 | mint-to-blue light squares raining down (5/s) |
| `TicketCrown` | Ticket Crown | Hat | Legendary | 3,948 | 1.90 x 1.37 x 1.90 | gold-to-orange confetti falling in a gentle shower (10/s) |
| `PlushBackpack` | Plush Backpack | Back | Common | 800 | 1.15 x 1.11 x 0.90 | none |
| `PixelBackpack` | Pixel Backpack | Back | Common | 800 | 0.97 x 1.08 x 0.90 | none |
| `ButterflyWings` | Butterfly Wings | Back | Rare | 1,498 | 2.21 x 2.00 x 0.44 | pink-to-lavender petals drifting down (3/s) |
| `CrystalWings` | Crystal Wings | Back | Epic | 2,500 | 2.40 x 2.00 x 0.63 | aqua-to-violet shimmer hanging in the air (5/s) |
| `StarryCape` | Starry Cape | Back | Rare | 1,498 | 0.82 x 0.90 x 0.70 | gold-to-white twinkles that hang in place (3/s) |
| `GoldenCape` | Golden Cape | Back | Legendary | 3,922 | 1.01 x 1.31 x 0.80 | gold-to-orange dust drifting off in all directions (10/s) |

### CatEarHeadset (Hat, Rare, 1,498 tris)
- **Prompt:** A pair of chunky over-ear headphones in pastel lilac worn on the head, with two pointed cat ears on top of the headband, glowing pink inner ears, a small pink bow and round soft ear cups with a tiny star on each, an open flat underside like a hat. Cute and bold. (+ boilerplate)
- **Assets:** mesh `rbxassetid://92433275918674`, texture `rbxassetid://103163455343010`, published `73618940179528`.
- **Effect:** pink-and-white sparkles drifting up (3/s)
- **Screenshot:** Lilac over-ear headphones with pointed cat ears, a pink bow and star ear cups. Very readable and cute.
- **Catalog entry:** `add({ id = "CatEarHeadset", name = "Cat Ear Headset", kind = "Hat", rarity = "Rare", model = "CatEarHeadset" })`

### BunnyEarHeadband (Hat, Common, 798 tris)
- **Prompt:** A soft pastel pink headband worn on the head with two tall floppy bunny ears with lighter pink insides folded slightly over, a small white fluffy pom at the base and a tiny bow, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://133271471460671`, texture `rbxassetid://116554096562445`, published `139140794901720`.
- **Effect:** none
- **Screenshot:** A pink headband with two tall bunny ears and little white poms. Clean silhouette.
- **Catalog entry:** `add({ id = "BunnyEarHeadband", name = "Bunny Ear Headband", kind = "Hat", rarity = "Common", model = "BunnyEarHeadband" })`

### BearEarHeadband (Hat, Common, 800 tris)
- **Prompt:** A cosy caramel-brown headband worn on the head with two round fluffy bear ears with tan inner circles and a little cream tuft in the middle, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://104121171358828`, texture `rbxassetid://114536250200062`, published `79983744783940`.
- **Effect:** none
- **Screenshot:** A caramel headband with two round bear ears and a cream tuft. Reads at a glance.
- **Catalog entry:** `add({ id = "BearEarHeadband", name = "Bear Ear Headband", kind = "Hat", rarity = "Common", model = "BearEarHeadband" })`

### ButterflyHairClip (Hat, Common, 800 tris)
- **Prompt:** A big pastel butterfly hair clip worn on the head, with large rounded pink and lavender wings with white dots, a small mint gem body in the middle and a tiny flat clip base, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://104940919224557`, texture `rbxassetid://127687508196226`, published `83311792013244`.
- **Effect:** none
- **Screenshot:** A pink and lavender dotted butterfly with a mint body and a small clip. Small and cute.
- **Catalog entry:** `add({ id = "ButterflyHairClip", name = "Butterfly Hair Clip", kind = "Hat", rarity = "Common", model = "ButterflyHairClip" })`

### PixelCrown (Hat, Epic, 2,470 tris)
- **Prompt:** A crown built from chunky pixel-art blocks worn on the head, a stepped zigzag top in bright cyan, magenta and yellow cubes with soft bevelled edges and a green gem block in front, a solid ring base, flat underside. Retro arcade look. (+ boilerplate)
- **Assets:** mesh `rbxassetid://82922488300849`, texture `rbxassetid://137641686268667`, published `100627838267700`.
- **Effect:** mint-to-blue light squares raining down (5/s)
- **Screenshot:** A cream crown with a stepped pixel-notch top, green gems and a magenta ring base. The pixel notches are subtle; it reads as a crown with a retro edge.
- **Catalog entry:** `add({ id = "PixelCrown", name = "Pixel Crown", kind = "Hat", rarity = "Epic", model = "PixelCrown" })`

### TicketCrown (Hat, Legendary, 3,948 tris)
- **Prompt:** A royal crown made of shiny golden prize tickets fanned upward like crown points, with a red velvet band, small gold trim and a big polished gold star in front. Showpiece look with gold accents, flat underside, no letters or numbers on the tickets. (+ boilerplate)
- **Assets:** mesh `rbxassetid://95924448972903`, texture `rbxassetid://113570769893010`, published `85661689750699`.
- **Effect:** gold-to-orange confetti falling in a gentle shower (10/s)
- **Screenshot:** A cream and gold crown with tall curved points, a red velvet lining and a beaded red band. A showpiece.
- **Catalog entry:** `add({ id = "TicketCrown", name = "Ticket Crown", kind = "Hat", rarity = "Legendary", model = "TicketCrown" })`

### PlushBackpack (Back, Common, 800 tris)
- **Prompt:** A soft plush backpack shaped like a round cream-coloured bear head with two round ears on top, stitched seams, a small pink nose and sleepy eyes on the front, two little paw pockets and thick padded shoulder straps, with a flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://100628071442017`, texture `rbxassetid://85408703111281`, published `75551995582934`.
- **Effect:** none
- **Screenshot:** A cream bear-head plush bag with a sleepy face and round ears. Very cute.
- **Catalog entry:** `add({ id = "PlushBackpack", name = "Plush Backpack", kind = "Back", rarity = "Common", model = "PlushBackpack" })`

### PixelBackpack (Back, Common, 800 tris)
- **Prompt:** A chunky retro pixel-art style backpack in teal with a magenta flap, a big square pixel-block pattern on the front, an orange buckle, side pockets and thick straps, with a flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://129632047984925`, texture `rbxassetid://92185991111197`, published `88372714925794`.
- **Effect:** none
- **Screenshot:** A teal backpack with a magenta flap and a pixel-block pattern. Clean and bold.
- **Catalog entry:** `add({ id = "PixelBackpack", name = "Pixel Backpack", kind = "Back", rarity = "Common", model = "PixelBackpack" })`

### ButterflyWings (Back, Rare, 1,498 tris)
- **Prompt:** A pair of large pastel butterfly wings worn on the back, spread wide, in pink, lavender and mint with soft rounded edges and white dots, joined at the centre by a small cream harness with a bow, the wings flat and the harness side plain and flat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://95261639000410`, texture `rbxassetid://95506193886910`, published `78163996777178`.
- **Effect:** pink-to-lavender petals drifting down (3/s)
- **Screenshot:** Large pink, mint and lavender butterfly wings with white dots and a thin body. The wings read from across the room.
- **Catalog entry:** `add({ id = "ButterflyWings", name = "Butterfly Wings", kind = "Back", rarity = "Rare", model = "ButterflyWings" })`

### CrystalWings (Back, Epic, 2,500 tris)
- **Prompt:** A pair of glassy crystal wings worn on the back, spread wide, made of faceted aqua and violet crystals in graceful curved feather shapes with bright white highlights, joined at the centre by a silver harness, the harness side flat. Epic purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://138868762169378`, texture `rbxassetid://115537868773519`, published `111875281487667`.
- **Effect:** aqua-to-violet shimmer hanging in the air (5/s)
- **Screenshot:** Soft blue and violet feathered wings with a white cuff harness. They came out as feathers more than crystals, but the shape and purple tips are strong.
- **Catalog entry:** `add({ id = "CrystalWings", name = "Crystal Wings", kind = "Back", rarity = "Epic", model = "CrystalWings" })`

### StarryCape (Back, Rare, 1,498 tris)
- **Prompt:** A flowing royal-blue cape worn on the back, covered in golden stars and a crescent moon pattern, with a soft golden collar and a star-shaped clasp, rounded soft folds, the inner side plain deep blue and flat at the shoulders. (+ boilerplate)
- **Assets:** mesh `rbxassetid://78811067292832`, texture `rbxassetid://112544102285700`, published `75380555562074`.
- **Effect:** gold-to-white twinkles that hang in place (3/s)
- **Screenshot:** A short royal-blue cape with tiny gold stars and a gold collar. Small as modelled (the wear scale boosts it).
- **Catalog entry:** `add({ id = "StarryCape", name = "Starry Cape", kind = "Back", rarity = "Rare", model = "StarryCape" })`

### GoldenCape (Back, Legendary, 3,922 tris)
- **Prompt:** A shiny gold hero cape worn on the back with a deep red lining visible at the folded edges, majestic soft folds, a polished gold collar and a plain gold star clasp, no letters, no emblem and no text, the inner side flat at the shoulders. Showpiece look with gold accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://71842066033570`, texture `rbxassetid://126229058716601`, published `86228314102961`.
- **Effect:** gold-to-orange dust drifting off in all directions (10/s)
- **Screenshot:** A peach-gold bell-shaped cape with a red hem and a star clasp. The colour reads peach more than gold; a candidate for a re-roll.
- **Catalog entry:** `add({ id = "GoldenCape", name = "Golden Cape", kind = "Back", rarity = "Legendary", model = "GoldenCape" })`

## Wave 2 (pets, Tier A, and a cape)

| id | Name | Kind | Rarity | Tris | Size (studs) | Effect |
| --- | --- | --- | --- | --- | --- | --- |
| `TabbyCat` | Tabby Cat | Pet | Common | 800 | 1.38 x 1.70 x 1.17 | none |
| `MiniPenguin` | Mini Penguin | Pet | Common | 800 | 1.50 x 1.61 x 1.21 | none |
| `SnackPanda` | Snack Panda | Pet | Common | 800 | 1.62 x 1.70 x 1.15 | none |
| `BobaFrog` | Boba Frog | Pet | Common | 800 | 1.13 x 1.46 x 1.50 | none |
| `Axolotl` | Axolotl | Pet | Rare | 1,500 | 1.58 x 1.50 x 1.12 | pale blue-white bubbles rising (3/s) |
| `Capybara` | Capybara | Pet | Rare | 1,490 | 1.19 x 1.60 x 1.41 | soft white steam puffs rising like a hot spring (3/s) |
| `TigerCub` | Tiger Cub | Pet | Rare | 1,500 | 1.14 x 1.70 x 1.56 | orange-to-yellow embers floating up (3/s) |
| `OrcaPal` | Orca Pal | Pet | Rare | 1,500 | 1.50 x 1.58 x 1.83 | sky-blue water droplets rising (3/s) |
| `DiscoOwl` | Disco Owl | Pet | Epic | 2,498 | 2.00 x 1.40 x 1.11 | pink and cyan glitter that spins off in every direction (5/s) |
| `LanternKoi` | Lantern Koi | Pet | Epic | 2,492 | 1.60 x 1.21 x 1.60 | warm orange-to-cream lantern glow drifting up (5/s) |
| `CosmicStag` | Cosmic Stag | Pet | Legendary | 3,976 | 1.44 x 2.40 x 1.71 | violet-to-cream star dust drifting off in a halo (10/s) |
| `BlanketCape` | Blanket Cape | Back | Common | 800 | 0.90 x 0.93 x 0.70 | none |

### TabbyCat (Pet, Common, 800 tris)
- **Prompt:** A cute chubby tabby cat pet floating in the air, orange and cream fur with darker stripes, big round green eyes, pink nose, a tiny smile, a small red collar with a gold bell, fluffy curled tail, tucked paws. Kawaii plush toy style, warm bright colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://105937145698605`, texture `rbxassetid://73179514199792`, published `87452768129854`.
- **Effect:** none
- **Screenshot:** An orange striped cat with green eyes and a red collar with a bell. Cute and instantly readable.
- **Catalog entry:** `add({ id = "TabbyCat", name = "Tabby Cat", kind = "Pet", rarity = "Common", model = "TabbyCat" })`

### MiniPenguin (Pet, Common, 800 tris)
- **Prompt:** A cute round baby penguin pet floating in the air with tiny flippers spread, a navy back and white belly, an orange beak and little orange feet, rosy cheeks, big shiny eyes, wearing a small red scarf. Kawaii plush toy style, bright colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://119049856509691`, texture `rbxassetid://104437441176612`, published `73946128739038`.
- **Effect:** none
- **Screenshot:** A navy and white penguin with a red scarf and orange feet.
- **Catalog entry:** `add({ id = "MiniPenguin", name = "Mini Penguin", kind = "Pet", rarity = "Common", model = "MiniPenguin" })`

### SnackPanda (Pet, Common, 800 tris)
- **Prompt:** A cute chubby panda pet floating in the air holding a round golden pretzel and a tiny bamboo-green snack stick, black and white fur, big dark eye patches, a happy open smile, round ears, short stubby arms and legs. Kawaii plush toy style. (+ boilerplate)
- **Assets:** mesh `rbxassetid://133843640241479`, texture `rbxassetid://81887922171086`, published `75088270483376`.
- **Effect:** none
- **Screenshot:** A happy panda holding a pretzel and a green stick. Snack-themed and clear.
- **Catalog entry:** `add({ id = "SnackPanda", name = "Snack Panda", kind = "Pet", rarity = "Common", model = "SnackPanda" })`

### BobaFrog (Pet, Common, 800 tris)
- **Prompt:** A chunky pastel mint-green frog pet floating in the air, sitting with a big closed-mouth happy smile, rosy cheeks, big round shiny eyes on top of its head, holding a cup of pink bubble tea with a wide straw, soft cream belly. Kawaii plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://121053610827356`, texture `rbxassetid://117915065436586`, published `101669801903244`.
- **Effect:** none
- **Screenshot:** A mint frog with rosy cheeks holding a pink bubble tea. Chunky and pastel, not smirking.
- **Catalog entry:** `add({ id = "BobaFrog", name = "Boba Frog", kind = "Pet", rarity = "Common", model = "BobaFrog" })`

### Axolotl (Pet, Rare, 1,500 tris)
- **Prompt:** A cute axolotl pet floating in the air, soft pink body with a lighter belly, three feathery coral-pink gills on each side of its head, a big dreamy smile, round dark eyes, rosy cheeks, tiny arms and a flat paddle tail with a pale yellow fin. Kawaii plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://75937196472504`, texture `rbxassetid://104904376602480`, published `112505640571104`.
- **Effect:** pale blue-white bubbles rising (3/s)
- **Screenshot:** A soft pink axolotl with feathery gills, closed dreamy eyes and a long tail.
- **Catalog entry:** `add({ id = "Axolotl", name = "Axolotl", kind = "Pet", rarity = "Rare", model = "Axolotl" })`

### Capybara (Pet, Rare, 1,490 tris)
- **Prompt:** A calm chubby capybara pet floating in the air, warm brown fur, a sleepy smile with eyes half closed, a small orange citrus slice balanced on its head, round ears, stubby legs tucked, a soft cream muzzle. Kawaii plush toy style, warm colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://83803031598777`, texture `rbxassetid://131722281702839`, published `100439234070748`.
- **Effect:** soft white steam puffs rising like a hot spring (3/s)
- **Screenshot:** A round brown capybara with a citrus slice on its head and steam rising. Plain pose, no props beyond the fruit.
- **Catalog entry:** `add({ id = "Capybara", name = "Capybara", kind = "Pet", rarity = "Rare", model = "Capybara" })`

### TigerCub (Pet, Rare, 1,500 tris)
- **Prompt:** A cool tiger cub pet floating in the air, bright orange fur with bold black stripes, a white muzzle and belly, round ears, big golden eyes, a closed-mouth confident smirk, chunky paws, a striped tail curled up. Bold saturated colours, cute but sporty. (+ boilerplate)
- **Assets:** mesh `rbxassetid://73819180201075`, texture `rbxassetid://126125118565850`, published `124753973052485`.
- **Effect:** orange-to-yellow embers floating up (3/s)
- **Screenshot:** A sitting tiger cub with bold stripes and a friendly closed mouth. Bold without being scary.
- **Catalog entry:** `add({ id = "TigerCub", name = "Tiger Cub", kind = "Pet", rarity = "Rare", model = "TigerCub" })`

### OrcaPal (Pet, Rare, 1,500 tris)
- **Prompt:** A cool friendly baby orca whale pet floating in the air, glossy black back and white belly with the white eye patches, a big happy closed-mouth smile, rounded flippers and a curved tail fluke, a thin cyan-blue stripe along the side. Bold colours, cute but sporty. (+ boilerplate)
- **Assets:** mesh `rbxassetid://111029667571443`, texture `rbxassetid://103647654416696`, published `117688196309122`.
- **Effect:** sky-blue water droplets rising (3/s)
- **Screenshot:** A black and white baby orca with a tall dorsal fin and a smooth smile.
- **Catalog entry:** `add({ id = "OrcaPal", name = "Orca Pal", kind = "Pet", rarity = "Rare", model = "OrcaPal" })`

### DiscoOwl (Pet, Epic, 2,498 tris)
- **Prompt:** A cute chubby owl pet floating in the air whose round body is a sparkling silver disco ball made of tiny mirror tiles, with big round glowing eyes, a small pink beak, soft purple wing tips spread, rosy cheeks, and a pair of little feather tufts on top. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://109924859289739`, texture `rbxassetid://81201289340992`, published `94778304586337`.
- **Effect:** pink and cyan glitter that spins off in every direction (5/s)
- **Screenshot:** A white and silver owl with big eyes and wide purple wings. The disco-ball tiles are faint, but the purple wings and the glitter effect read as a party owl.
- **Catalog entry:** `add({ id = "DiscoOwl", name = "Disco Owl", kind = "Pet", rarity = "Epic", model = "DiscoOwl" })`

### LanternKoi (Pet, Epic, 2,492 tris)
- **Prompt:** A cute round koi fish pet floating in the air, glossy white body with bold orange and red patches, big sparkly eyes, rosy cheeks, flowing translucent fins and a flowing tail, carrying a small glowing paper lantern in warm orange hanging from its fin. Epic look, purple and gold accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://102317898039494`, texture `rbxassetid://117261247016003`, published `138285813265053`.
- **Effect:** warm orange-to-cream lantern glow drifting up (5/s)
- **Screenshot:** A round coral and white koi with a pout and a tiny lantern at its side. Cute; the lantern is small.
- **Catalog entry:** `add({ id = "LanternKoi", name = "Lantern Koi", kind = "Pet", rarity = "Epic", model = "LanternKoi" })`

### CosmicStag (Pet, Legendary, 3,976 tris)
- **Prompt:** A gentle starlight stag pet floating in the air, soft midnight-blue fur dotted with tiny glowing stars, a cream chest, kind big eyes, a closed-mouth smile, two graceful antlers made of golden branches with small glowing star tips, slender but chunky legs tucked up, a small fluffy tail. Showpiece look with gold and violet accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://77199762849981`, texture `rbxassetid://72698200753519`, published `137129859622902`.
- **Effect:** violet-to-cream star dust drifting off in a halo (10/s)
- **Screenshot:** A tall midnight-blue stag with gold antlers, a cream heart on its chest and star dust around it. The most elegant silhouette in the set.
- **Catalog entry:** `add({ id = "CosmicStag", name = "Cosmic Stag", kind = "Pet", rarity = "Legendary", model = "CosmicStag" })`

### BlanketCape (Back, Common, 800 tris)
- **Prompt:** A cosy knitted blanket worn as a cape on the back, in soft cream and rose with a chunky checker pattern, a fluffy white collar with two round pom-pom ties at the front, soft rounded folds, the inner side plain and flat at the shoulders. (+ boilerplate)
- **Assets:** mesh `rbxassetid://113587709154933`, texture `rbxassetid://140626970119935`, published `104216027501489`.
- **Effect:** none
- **Screenshot:** A short cream and rose striped blanket cape with a fluffy collar. Small as modelled (the wear scale boosts it).
- **Catalog entry:** `add({ id = "BlanketCape", name = "Blanket Cape", kind = "Back", rarity = "Common", model = "BlanketCape" })`

## Wave 3 (hats, Tier B)

| id | Name | Kind | Rarity | Tris | Size (studs) | Effect |
| --- | --- | --- | --- | --- | --- | --- |
| `ChefToque` | Chef Toque | Hat | Common | 800 | 1.60 x 1.61 x 1.58 | none |
| `PropellerCap` | Propeller Cap | Hat | Common | 798 | 1.77 x 1.50 x 1.85 | none |
| `BucketHat` | Bucket Hat | Hat | Common | 800 | 1.90 x 1.20 x 1.89 | none |
| `PaperBoatHat` | Paper Boat Hat | Hat | Common | 760 | 2.00 x 1.21 x 1.15 | none |
| `PizzaSliceHat` | Pizza Slice Hat | Hat | Common | 794 | 1.70 x 0.31 x 1.19 | none |
| `SnowBeanie` | Snow Beanie | Hat | Common | 792 | 1.50 x 1.70 x 1.49 | none |
| `PainterBeret` | Painter Beret | Hat | Rare | 1,498 | 1.36 x 1.00 x 1.32 | pink-to-yellow paint flecks falling (3/s) |
| `AstroBubbleHelmet` | Astro Bubble Helmet | Hat | Rare | 1,500 | 1.90 x 1.85 x 1.78 | pale blue and white stars floating up (3/s) |
| `DaisyCrown` | Daisy Crown | Hat | Rare | 1,500 | 1.78 x 0.90 x 1.78 | white-to-yellow petals falling (3/s) |
| `SoftHalo` | Soft Halo | Hat | Rare | 1,498 | 0.94 x 1.30 x 0.86 | warm gold sparkles around the ring (3/s) |
| `RocketHelmet` | Rocket Helmet | Hat | Epic | 2,496 | 1.65 x 2.30 x 1.71 | orange-to-white smoke puffs rising like exhaust (5/s) |
| `JesterHat` | Jester Hat | Hat | Epic | 2,478 | 1.64 x 1.17 x 1.50 | pink-to-teal confetti falling (5/s) |

### ChefToque (Hat, Common, 800 tris)
- **Prompt:** A tall puffy white chef's toque hat with soft pleated folds, a pale blue band around the base and a tiny red heart pin, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://122372448164466`, texture `rbxassetid://106933669265037`, published `128573603448457`.
- **Effect:** none
- **Screenshot:** A tall white pleated chef's hat with a blue band and a red heart pin.
- **Catalog entry:** `add({ id = "ChefToque", name = "Chef Toque", kind = "Hat", rarity = "Common", model = "ChefToque" })`

### PropellerCap (Hat, Common, 798 tris)
- **Prompt:** A bright yellow and red baseball-style cap with a short propeller on top made of three rounded blades in blue, red and yellow on a small round post, a white front panel and a red brim, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://139111683383865`, texture `rbxassetid://91115350028294`, published `89791776907707`.
- **Effect:** none
- **Screenshot:** A yellow and red cap with a three-blade propeller on top.
- **Catalog entry:** `add({ id = "PropellerCap", name = "Propeller Cap", kind = "Hat", rarity = "Common", model = "PropellerCap" })`

### BucketHat (Hat, Common, 800 tris)
- **Prompt:** A soft pastel mint-green bucket hat with a wide floppy brim, a white band around the crown and two tiny star buttons, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://113218542980809`, texture `rbxassetid://74937407506987`, published `104850469718611`.
- **Effect:** none
- **Screenshot:** A mint bucket hat with a white band and star buttons.
- **Catalog entry:** `add({ id = "BucketHat", name = "Bucket Hat", kind = "Hat", rarity = "Common", model = "BucketHat" })`

### PaperBoatHat (Hat, Common, 760 tris)
- **Prompt:** A folded paper boat hat in crisp cream paper with a faint blue stripe and a small red flag fold, worn sideways on the head like a captain's hat, flat underside. (+ boilerplate)
- **Assets:** mesh `rbxassetid://102579730411223`, texture `rbxassetid://77774336781909`, published `114550687214083`.
- **Effect:** none
- **Screenshot:** A folded cream paper boat worn sideways.
- **Catalog entry:** `add({ id = "PaperBoatHat", name = "Paper Boat Hat", kind = "Hat", rarity = "Common", model = "PaperBoatHat" })`

### PizzaSliceHat (Hat, Common, 794 tris)
- **Prompt:** A cheesy pizza slice worn on the head pointing up: a golden-brown crust edge, bubbly melted yellow cheese, a few red pepperoni circles and small green basil leaves, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://125989449563066`, texture `rbxassetid://113123770295840`, published `93122096887621`.
- **Effect:** none
- **Screenshot:** A flat pizza slice with cheese, pepperoni and basil, lying on the head.
- **Catalog entry:** `add({ id = "PizzaSliceHat", name = "Pizza Slice Hat", kind = "Hat", rarity = "Common", model = "PizzaSliceHat" })`

### SnowBeanie (Hat, Common, 792 tris)
- **Prompt:** A chunky knitted snow-day beanie in white and icy blue with a big fluffy white pom-pom, a folded cuff with a snowflake knit pattern, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://124132086333498`, texture `rbxassetid://100990653915185`, published `72901602604195`.
- **Effect:** none
- **Screenshot:** A blue and white checker beanie with a snowflake cuff and a white pom-pom. Built for Season 1 (Snow Day).
- **Catalog entry:** `add({ id = "SnowBeanie", name = "Snow Beanie", kind = "Hat", rarity = "Common", model = "SnowBeanie" })`

### PainterBeret (Hat, Rare, 1,498 tris)
- **Prompt:** A soft burgundy artist's beret with a little stalk on top, a bright rainbow paint splat on one side and a tiny paintbrush tucked into a cream band, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://123744424128535`, texture `rbxassetid://83943975180011`, published `137878016037529`.
- **Effect:** pink-to-yellow paint flecks falling (3/s)
- **Screenshot:** A red beret with a rainbow paint stroke and a stalk.
- **Catalog entry:** `add({ id = "PainterBeret", name = "Painter Beret", kind = "Hat", rarity = "Rare", model = "PainterBeret" })`

### AstroBubbleHelmet (Hat, Rare, 1,500 tris)
- **Prompt:** A round astronaut bubble helmet worn on the head with a thick white collar ring, small blue and red knobs on the ring, a glossy glass-like dome with a soft white shine and a few small star stickers, open at the bottom to sit over a head. (+ boilerplate)
- **Assets:** mesh `rbxassetid://75622777199561`, texture `rbxassetid://129653210351380`, published `91783688210128`.
- **Effect:** pale blue and white stars floating up (3/s)
- **Screenshot:** A white astronaut helmet with a glassy dome, star stickers and red and blue knobs. Reads very well.
- **Catalog entry:** `add({ id = "AstroBubbleHelmet", name = "Astro Bubble Helmet", kind = "Hat", rarity = "Rare", model = "AstroBubbleHelmet" })`

### DaisyCrown (Hat, Rare, 1,500 tris)
- **Prompt:** A flower crown of white daisies with yellow centres, small pink blossoms and green leaves woven into a soft ring with a lilac ribbon bow at the back, open flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://109369516300964`, texture `rbxassetid://87291911619971`, published `73673502593656`.
- **Effect:** white-to-yellow petals falling (3/s)
- **Screenshot:** A ring of white daisies, pink blossoms and leaves with a lilac bow.
- **Catalog entry:** `add({ id = "DaisyCrown", name = "Daisy Crown", kind = "Hat", rarity = "Rare", model = "DaisyCrown" })`

### SoftHalo (Hat, Rare, 1,498 tris)
- **Prompt:** A glowing golden halo ring floating just above a thin cream-white headband base so it can sit on the head, the halo is a thick glossy gold ring with a soft shine and three tiny gold star sparkles around it, flat underside. (+ boilerplate)
- **Assets:** mesh `rbxassetid://73005265815654`, texture `rbxassetid://123472062559545`, published `109286774825432`.
- **Effect:** warm gold sparkles around the ring (3/s)
- **Screenshot:** A thin cream band with a small gold ring floating above. Too thin and small; a candidate for a re-roll.
- **Catalog entry:** `add({ id = "SoftHalo", name = "Soft Halo", kind = "Hat", rarity = "Rare", model = "SoftHalo" })`

### RocketHelmet (Hat, Epic, 2,496 tris)
- **Prompt:** A round glossy red helmet worn on the head with a small white and blue toy rocket standing on top, the rocket has a rounded friendly nose cone, little fins and a tiny porthole window, a chunky purple stripe around the helmet, flat underside like a hat. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://132317666437239`, texture `rbxassetid://124132476137949`, published `110048247408030`.
- **Effect:** orange-to-white smoke puffs rising like exhaust (5/s)
- **Screenshot:** A red helmet with a purple stripe and a small toy rocket on top. The rocket has a rounded nose, so it does not read as a missile.
- **Catalog entry:** `add({ id = "RocketHelmet", name = "Rocket Helmet", kind = "Hat", rarity = "Epic", model = "RocketHelmet" })`

### JesterHat (Hat, Epic, 2,478 tris)
- **Prompt:** A bright arcade jester hat with three curled floppy points in purple, teal and magenta, each ending in a round golden bell, a gold zigzag band, soft diamond patterns, no face and no clown features, flat underside like a hat. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://115320425592547`, texture `rbxassetid://129833955227552`, published `139899702232617`.
- **Effect:** pink-to-teal confetti falling (5/s)
- **Screenshot:** A purple, teal and magenta three-point hat with gold bells and a zigzag band. Some face-like patterns appear on the front; check before launch.
- **Catalog entry:** `add({ id = "JesterHat", name = "Jester Hat", kind = "Hat", rarity = "Epic", model = "JesterHat" })`

## Wave 4 (hats, Tier B continued)

| id | Name | Kind | Rarity | Tris | Size (studs) | Effect |
| --- | --- | --- | --- | --- | --- | --- |
| `SunVisor` | Sun Visor | Hat | Common | 800 | 1.56 x 0.89 x 2.00 | none |
| `GoggleCap` | Goggle Cap | Hat | Common | 800 | 1.64 x 1.24 x 1.90 | none |
| `PartyConeHat` | Party Cone Hat | Hat | Common | 794 | 1.47 x 1.82 x 1.50 | none |
| `PancakeStackHat` | Pancake Stack Hat | Hat | Common | 800 | 1.80 x 1.21 x 1.80 | none |
| `PixelHeadband` | Pixel Headband | Hat | Common | 798 | 1.02 x 0.90 x 0.22 | none |
| `CaptainHat` | Captain Hat | Hat | Rare | 1,492 | 1.90 x 1.20 x 1.93 | pale blue sea-spray flecks falling (3/s) |
| `BuilderHardHat` | Builder Hard Hat | Hat | Rare | 1,498 | 1.81 x 1.30 x 1.82 | yellow-orange sparks dropping (3/s) |
| `DinoHood` | Dino Hood | Hat | Rare | 1,500 | 1.28 x 1.80 x 1.60 | green and orange leaf bits falling (3/s) |
| `IceCreamConeHat` | Ice Cream Cone Hat | Hat | Rare | 1,500 | 1.49 x 2.05 x 1.50 | pink and mint sprinkle drops falling (3/s) |
| `RacingHelmet` | Racing Helmet | Hat | Rare | 1,500 | 1.79 x 1.65 x 2.00 | cyan speed flecks streaming back (3/s) |
| `StormCloudHat` | Storm Cloud Hat | Hat | Epic | 2,488 | 1.70 x 1.50 x 1.70 | blue raindrops falling fast (5/s) |
| `PlanetRingHat` | Planet Ring Hat | Hat | Epic | 2,498 | 1.94 x 1.70 x 1.96 | gold-to-violet orbiting sparkles (5/s) |

### SunVisor (Hat, Common, 800 tris)
- **Prompt:** A bright coral sun visor worn on the head with a wide curved brim, a white band, a thin yellow stripe and a small blue star on the front, open top, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://113127399835786`, texture `rbxassetid://70869416459102`, published `106789231843107`.
- **Effect:** none
- **Screenshot:** A coral visor with a white band and a blue star.
- **Catalog entry:** `add({ id = "SunVisor", name = "Sun Visor", kind = "Hat", rarity = "Common", model = "SunVisor" })`

### GoggleCap (Hat, Common, 800 tris)
- **Prompt:** A teal baseball cap with chunky round yellow-rimmed goggles pushed up onto the front, a white stripe and an orange goggle strap, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://113131830056741`, texture `rbxassetid://119279943162125`, published `87480208859776`.
- **Effect:** none
- **Screenshot:** A teal cap with round goggles and an orange strap.
- **Catalog entry:** `add({ id = "GoggleCap", name = "Goggle Cap", kind = "Hat", rarity = "Common", model = "GoggleCap" })`

### PartyConeHat (Hat, Common, 794 tris)
- **Prompt:** A pointed party cone hat in bright pink with yellow and cyan polka dots and zigzag stripes, a fluffy yellow pom on top and a stretchy loop strap, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://74998439263575`, texture `rbxassetid://108164999120675`, published `106737870162249`.
- **Effect:** none
- **Screenshot:** A pink and lilac zigzag party cone with a pom.
- **Catalog entry:** `add({ id = "PartyConeHat", name = "Party Cone Hat", kind = "Hat", rarity = "Common", model = "PartyConeHat" })`

### PancakeStackHat (Hat, Common, 800 tris)
- **Prompt:** A tall stack of three fluffy golden pancakes worn on the head with a square pat of butter on top and glossy maple syrup dripping down the sides, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://122441010701983`, texture `rbxassetid://70535682638589`, published `119945348950050`.
- **Effect:** none
- **Screenshot:** Three pink-gold pancakes with a butter pat.
- **Catalog entry:** `add({ id = "PancakeStackHat", name = "Pancake Stack Hat", kind = "Hat", rarity = "Common", model = "PancakeStackHat" })`

### PixelHeadband (Hat, Common, 798 tris)
- **Prompt:** A chunky pixel-art headband in teal with a big magenta and yellow pixel heart on the front and square stepped pixel-block ends, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://79337269849343`, texture `rbxassetid://121154830730056`, published `103463870872554`.
- **Effect:** none
- **Screenshot:** A pixel-art light-blue band with a pink heart. Small and thin as modelled (the wear scale enlarges it).
- **Catalog entry:** `add({ id = "PixelHeadband", name = "Pixel Headband", kind = "Hat", rarity = "Common", model = "PixelHeadband" })`

### CaptainHat (Hat, Rare, 1,492 tris)
- **Prompt:** A friendly sailor captain's hat in navy and white with gold braid, a glossy black brim and a gold star badge on the front, no skull and no bones and no anchor, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://134647862516839`, texture `rbxassetid://72188050497472`, published `104863798074489`.
- **Effect:** pale blue sea-spray flecks falling (3/s)
- **Screenshot:** A white-topped navy captain's hat with a gold star badge. No skull or anchor.
- **Catalog entry:** `add({ id = "CaptainHat", name = "Captain Hat", kind = "Hat", rarity = "Rare", model = "CaptainHat" })`

### BuilderHardHat (Hat, Rare, 1,498 tris)
- **Prompt:** A glossy yellow hard hat with a wide brim, a rounded ridge on top, a small blue star sticker and a little round flashlight on the front, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://73431044428587`, texture `rbxassetid://107488221878015`, published `99397128068615`.
- **Effect:** yellow-orange sparks dropping (3/s)
- **Screenshot:** A cream-yellow hard hat with a blue star and a round lamp. The colour is paler than asked.
- **Catalog entry:** `add({ id = "BuilderHardHat", name = "Builder Hard Hat", kind = "Hat", rarity = "Rare", model = "BuilderHardHat" })`

### DinoHood (Hat, Rare, 1,500 tris)
- **Prompt:** A cosy green dinosaur hood worn on the head with two big soft round eyes on top, a row of rounded orange back plates down the middle, a little smiling closed mouth over the forehead and soft ear flaps, open flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://118251260237050`, texture `rbxassetid://111070979031200`, published `108581413951667`.
- **Effect:** green and orange leaf bits falling (3/s)
- **Screenshot:** A friendly green dino figure with orange back plates and big eyes sitting on the head. It is a figure more than a hood.
- **Catalog entry:** `add({ id = "DinoHood", name = "Dino Hood", kind = "Hat", rarity = "Rare", model = "DinoHood" })`

### IceCreamConeHat (Hat, Rare, 1,500 tris)
- **Prompt:** An ice-cream cone hat: a golden waffle cone pointing up on the head with a big swirl of pink and mint ice cream on top, rainbow sprinkles and a red cherry, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://123343206785067`, texture `rbxassetid://91765006439984`, published `93656975553530`.
- **Effect:** pink and mint sprinkle drops falling (3/s)
- **Screenshot:** A waffle cone with pink and mint ice cream, sprinkles and a cherry.
- **Catalog entry:** `add({ id = "IceCreamConeHat", name = "Ice Cream Cone Hat", kind = "Hat", rarity = "Rare", model = "IceCreamConeHat" })`

### RacingHelmet (Hat, Rare, 1,500 tris)
- **Prompt:** A bold racing helmet in glossy blue and white with a wide orange visor, a sleek stripe along the top and a rounded chin guard, no numbers, no logos and no text, open flat underside to sit over a head. (+ boilerplate)
- **Assets:** mesh `rbxassetid://92620282991327`, texture `rbxassetid://93192837800002`, published `135336075281195`.
- **Effect:** cyan speed flecks streaming back (3/s)
- **Screenshot:** A blue and white helmet with an orange visor. No numbers or logos.
- **Catalog entry:** `add({ id = "RacingHelmet", name = "Racing Helmet", kind = "Hat", rarity = "Rare", model = "RacingHelmet" })`

### StormCloudHat (Hat, Epic, 2,488 tris)
- **Prompt:** A fluffy grey-white storm cloud worn as a hat with a small bright rainbow arc across the front, a few chunky blue raindrops hanging from the bottom edge, a soft sleepy smile with closed eyes, a flat underside like a hat. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://80334137171023`, texture `rbxassetid://95422657630390`, published `79581887742122`.
- **Effect:** blue raindrops falling fast (5/s)
- **Screenshot:** A soft grey cloud with a rainbow arc and raindrops.
- **Catalog entry:** `add({ id = "StormCloudHat", name = "Storm Cloud Hat", kind = "Hat", rarity = "Epic", model = "StormCloudHat" })`

### PlanetRingHat (Hat, Epic, 2,498 tris)
- **Prompt:** A little round violet planet with a thick tilted golden ring around it, small craters, a pair of tiny orbiting moons and a sparkly star, resting on a soft cloud base worn on the head, flat underside like a hat. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://81494384692073`, texture `rbxassetid://72648854205583`, published `70970909241179`.
- **Effect:** gold-to-violet orbiting sparkles (5/s)
- **Screenshot:** A violet planet with a gold ring on a cloud base.
- **Catalog entry:** `add({ id = "PlanetRingHat", name = "Planet Ring Hat", kind = "Hat", rarity = "Epic", model = "PlanetRingHat" })`

## Wave 5 (back items, Tier B, and three top-rarity hats)

| id | Name | Kind | Rarity | Tris | Size (studs) | Effect |
| --- | --- | --- | --- | --- | --- | --- |
| `SkateDeck` | Skate Deck | Back | Common | 800 | 0.57 x 0.87 x 0.50 | none |
| `PicnicBasket` | Picnic Basket | Back | Common | 800 | 1.15 x 1.02 x 0.90 | none |
| `Boombox` | Boombox | Back | Common | 800 | 1.10 x 1.04 x 0.70 | none |
| `RoundBookbag` | Round Bookbag | Back | Common | 800 | 0.99 x 1.14 x 0.90 | none |
| `PoolFloatRing` | Pool Float Ring | Back | Common | 798 | 0.60 x 0.17 x 0.60 | none |
| `GiantCoffeeCup` | Giant Coffee Cup | Back | Common | 800 | 1.30 x 1.31 x 0.84 | none |
| `GiantPretzel` | Giant Pretzel | Back | Common | 800 | 0.85 x 0.90 x 0.70 | none |
| `TokenSack` | Token Sack | Back | Common | 800 | 0.87 x 0.92 x 0.90 | none |
| `RocketPack` | Rocket Pack | Back | Rare | 1,500 | 1.34 x 1.83 x 0.80 | orange-to-white exhaust puffs trailing down (3/s) |
| `AuroraHood` | Aurora Hood | Hat | Epic | 2,500 | 1.80 x 1.61 x 1.66 | green-to-violet aurora ribbons rising (5/s) |
| `GalaxyTopHat` | Galaxy Top Hat | Hat | Legendary | 3,816 | 1.90 x 1.48 x 1.89 | violet-to-white star shimmer all around (10/s) |
| `MiniCabinetHat` | Mini Cabinet Hat | Hat | Legendary | 3,150 | 1.50 x 1.84 x 1.50 | gold-and-cyan pixel sparkle (10/s) |

### SkateDeck (Back, Common, 800 tris)
- **Prompt:** A skateboard deck carried on the back with its griptape side against the body: a glossy mint-green board with a bold sunburst graphic in orange and pink, chunky yellow wheels and silver trucks, two soft carry straps, no text and no logos, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://83957250898781`, texture `rbxassetid://135933681993434`, published `121878949604287`.
- **Effect:** none
- **Screenshot:** A small teal board shape on straps; it does not read clearly as a skateboard. A candidate for a re-roll.
- **Catalog entry:** `add({ id = "SkateDeck", name = "Skate Deck", kind = "Back", rarity = "Common", model = "SkateDeck" })`

### PicnicBasket (Back, Common, 800 tris)
- **Prompt:** A cosy wicker picnic basket carried on the back, woven golden-brown with a red and white checked cloth peeking out of the top, a wooden handle arch, a small baguette and a green apple sticking out, two soft shoulder straps, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://132104074131201`, texture `rbxassetid://119290790568766`, published `104191246607011`.
- **Effect:** none
- **Screenshot:** A woven basket with a checked cloth, an apple and a baguette.
- **Catalog entry:** `add({ id = "PicnicBasket", name = "Picnic Basket", kind = "Back", rarity = "Common", model = "PicnicBasket" })`

### Boombox (Back, Common, 800 tris)
- **Prompt:** A chunky retro boombox radio carried on the back: a rounded cobalt-blue body with a big silver speaker circle on each side, a small cassette window, chunky orange knobs, a bright yellow carry handle across the top and soft straps, no brand names and no text, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://119266027876473`, texture `rbxassetid://114122148478213`, published `119871477934344`.
- **Effect:** none
- **Screenshot:** A blue boombox with a silver speaker and a tan handle.
- **Catalog entry:** `add({ id = "Boombox", name = "Boombox", kind = "Back", rarity = "Common", model = "Boombox" })`

### RoundBookbag (Back, Common, 800 tris)
- **Prompt:** A soft round school bookbag in plum purple with a big rounded flap, a cream star button, a tiny yellow keychain and chunky padded shoulder straps, smooth round shape, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://78835840861177`, texture `rbxassetid://107830022148396`, published `109759123903588`.
- **Effect:** none
- **Screenshot:** A purple round bookbag with a star button and a keychain.
- **Catalog entry:** `add({ id = "RoundBookbag", name = "Round Bookbag", kind = "Back", rarity = "Common", model = "RoundBookbag" })`

### PoolFloatRing (Back, Common, 798 tris)
- **Prompt:** An inflatable pool float ring carried on the back like a big donut-shaped tube in glossy sunny yellow with a bright pink and white stripe pattern, a small shiny valve, rounded puffy shape with soft creases, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://136138078228609`, texture `rbxassetid://125147372744196`, published `116346169175625`.
- **Effect:** none
- **Screenshot:** A tiny flat pink ring lying down. Far too small and flat; a candidate for a re-roll.
- **Catalog entry:** `add({ id = "PoolFloatRing", name = "Pool Float Ring", kind = "Back", rarity = "Common", model = "PoolFloatRing" })`

### GiantCoffeeCup (Back, Common, 800 tris)
- **Prompt:** A giant cosy coffee cup carried on the back like a backpack: a big cream ceramic mug with a chunky handle, a swirl of latte art in the foam on top, a little white steam curl, a cardboard sleeve in warm orange, two soft padded straps, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://119693407664700`, texture `rbxassetid://104245929553026`, published `76981682911670`.
- **Effect:** none
- **Screenshot:** A cream mug with a coral sleeve, a latte swirl and a teal strap.
- **Catalog entry:** `add({ id = "GiantCoffeeCup", name = "Giant Coffee Cup", kind = "Back", rarity = "Common", model = "GiantCoffeeCup" })`

### GiantPretzel (Back, Common, 800 tris)
- **Prompt:** A giant soft pretzel carried on the back like a big knot-shaped backpack: golden-brown glossy twisted dough with coarse white salt crystals, a little mustard-yellow dip cup attached, two soft straps, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://128927860711715`, texture `rbxassetid://134842379125268`, published `81961422923426`.
- **Effect:** none
- **Screenshot:** A brown pretzel-shaped pack on straps. Small.
- **Catalog entry:** `add({ id = "GiantPretzel", name = "Giant Pretzel", kind = "Back", rarity = "Common", model = "GiantPretzel" })`

### TokenSack (Back, Common, 800 tris)
- **Prompt:** A chubby drawstring sack of arcade tokens carried on the back: a soft purple cloth sack tied with a gold cord at the top, a few shiny gold star-stamped tokens spilling out of the mouth, a round yellow patch on the front, two straps, no dollar signs and no money symbols, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://134806594814727`, texture `rbxassetid://105957685985620`, published `131906647005943`.
- **Effect:** none
- **Screenshot:** A purple drawstring sack with a yellow patch and gold tokens. No money symbols.
- **Catalog entry:** `add({ id = "TokenSack", name = "Token Sack", kind = "Back", rarity = "Common", model = "TokenSack" })`

### RocketPack (Back, Rare, 1,500 tris)
- **Prompt:** A chunky twin rocket booster pack carried on the back: two rounded white and red toy rockets side by side with blue nose cones, little round portholes, small flame-free silver nozzles at the bottom and a thick strap harness joining them, friendly toy look, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://114379392270607`, texture `rbxassetid://70496651864993`, published `72255317632690`.
- **Effect:** orange-to-white exhaust puffs trailing down (3/s)
- **Screenshot:** Two striped toy rockets with blue noses and portholes. Bold and clear.
- **Catalog entry:** `add({ id = "RocketPack", name = "Rocket Pack", kind = "Back", rarity = "Rare", model = "RocketPack" })`

### AuroraHood (Hat, Epic, 2,500 tris)
- **Prompt:** A cosy deep-navy knitted winter hat worn on the head with soft wavy ribbons of glowing green, teal and violet across it like northern lights, two small rounded ear flaps with tiny white stars, a silver trim edge and a fluffy pom, flat underside like a hat. Epic look, purple accents. (The first prompt, which said 'hood' and 'aurora pattern', was rejected by moderation and reworded.) (+ boilerplate)
- **Assets:** mesh `rbxassetid://71403972656212`, texture `rbxassetid://131650754050675`, published `114375866188852`.
- **Effect:** green-to-violet aurora ribbons rising (5/s)
- **Screenshot:** A navy knit hat with ribbon waves and ear flaps.
- **Catalog entry:** `add({ id = "AuroraHood", name = "Aurora Hood", kind = "Hat", rarity = "Epic", model = "AuroraHood" })`

### GalaxyTopHat (Hat, Legendary, 3,816 tris)
- **Prompt:** A grand top hat worn on the head whose crown is a swirling galaxy of deep violet, blue and magenta with sparkling white stars, a shiny gold band with a crescent moon buckle, a glossy dark-blue brim edged in gold, flat underside. Showpiece look with gold accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://115430891958527`, texture `rbxassetid://140694667816014`, published `125311355655200`.
- **Effect:** violet-to-white star shimmer all around (10/s)
- **Screenshot:** A violet galaxy top hat with a gold band.
- **Catalog entry:** `add({ id = "GalaxyTopHat", name = "Galaxy Top Hat", kind = "Hat", rarity = "Legendary", model = "GalaxyTopHat" })`

### MiniCabinetHat (Hat, Legendary, 3,150 tris)
- **Prompt:** A tiny shiny gold arcade cabinet worn on the head as a hat: a chunky miniature cabinet with a glowing cyan screen showing a smiling pixel face, a red joystick, round colourful buttons, a curved marquee top with a star, sitting on a soft ring base, flat underside. Showpiece look with gold accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://110035478813632`, texture `rbxassetid://113019318038693`, published `102016876027180`.
- **Effect:** gold-and-cyan pixel sparkle (10/s)
- **Screenshot:** A gold mini arcade cabinet on a ring base. The venue's own icon as a hat.
- **Catalog entry:** `add({ id = "MiniCabinetHat", name = "Mini Cabinet Hat", kind = "Hat", rarity = "Legendary", model = "MiniCabinetHat" })`

## Waves 6 and 7 (the last back items and pets of the mesh plan)

| id | Name | Kind | Rarity | Tris | Size (studs) | Effect |
| --- | --- | --- | --- | --- | --- | --- |
| `CozyTurtleShell` | Cozy Turtle Shell | Back | Rare | 1,500 | 0.92 x 1.13 x 0.90 | mint-to-cream sparkles drifting (3/s) |
| `RetroCassette` | Retro Cassette | Back | Rare | 1,482 | 1.19 x 1.20 x 0.45 | pink-to-blue music-note sparkles rising (3/s) |
| `BalloonBunch` | Balloon Bunch | Back | Rare | 1,500 | 0.90 x 1.23 x 0.90 | red-to-yellow confetti falling (3/s) |
| `LanternPack` | Lantern Pack | Back | Rare | 1,406 | 0.83 x 1.90 x 0.71 | orange embers rising (3/s) |
| `PinballPack` | Pinball Pack | Back | Rare | 1,480 | 0.57 x 0.84 x 0.50 | yellow-to-cyan quick sparks in every direction (3/s) |
| `PanelWings` | Panel Wings | Back | Epic | 2,494 | 1.87 x 1.35 x 0.70 | cyan-to-violet light streaks trailing back (5/s) |
| `JellyfishFloat` | Jellyfish Float | Back | Epic | 2,492 | 0.68 x 0.97 x 0.90 | lilac-to-mint glow bubbles rising (5/s) |
| `ClockworkPack` | Clockwork Pack | Back | Epic | 2,486 | 1.03 x 0.95 x 0.80 | gold-to-violet cog sparkles all around (5/s) |
| `BathDuck` | Bath Duck | Pet | Common | 800 | 1.16 x 1.60 x 1.65 | none |
| `HamsterBall` | Hamster Ball | Pet | Common | 798 | 1.70 x 1.62 x 1.64 | none |
| `EggChick` | Egg Chick | Pet | Common | 800 | 1.36 x 1.50 x 1.34 | none |
| `GentleRhino` | Gentle Rhino | Pet | Rare | 1,500 | 1.02 x 1.60 x 1.71 | cream dust puffs drifting up (3/s) |
| `SpaceCorgi` | Space Corgi | Pet | Rare | 1,500 | 1.32 x 1.80 x 1.41 | white-to-blue stardust around it (3/s) |
| `StegoBuddy` | Stego Buddy | Pet | Rare | 1,500 | 1.40 x 1.46 x 2.04 | green and orange leaf bits falling (3/s) |
| `CraneBot` | Crane Bot | Pet | Epic | 2,500 | 1.80 x 1.92 x 1.30 | cyan-to-violet pixel sparks rising (5/s) |
| `LavaLampSlime` | Lava Lamp Slime | Pet | Epic | 2,480 | 1.40 x 1.57 x 1.05 | coral-to-amber bubbles rising slowly (5/s) |
| `PixelOtter` | Pixel Otter | Pet | Epic | 2,266 | 1.03 x 1.70 x 1.56 | pink-to-teal pixel flecks rising (5/s) |
| `GoldenElephant` | Golden Elephant | Pet | Legendary | 3,992 | 1.80 x 1.67 x 1.93 | gold dust drifting off in all directions (10/s) |

### CozyTurtleShell (Back, Rare, 1,500 tris)
- **Prompt:** A cosy rounded turtle shell carried on the back: a smooth plain dome in warm honey-brown with soft cream hexagon patches and a mint-green rim, no spikes, two soft padded straps. (+ boilerplate)
- **Assets:** mesh `rbxassetid://130277723163817`, texture `rbxassetid://114482896319289`, published `86489900065976`.
- **Effect:** mint-to-cream sparkles drifting (3/s)
- **Screenshot:** A honey-brown dome shell with cream hexagons and a mint rim.
- **Catalog entry:** `add({ id = "CozyTurtleShell", name = "Cozy Turtle Shell", kind = "Back", rarity = "Rare", model = "CozyTurtleShell" })`

### RetroCassette (Back, Rare, 1,482 tris)
- **Prompt:** A giant retro audio cassette tape carried on the back like a backpack: a glossy clear-and-white shell with a big blue and pink label panel (no text), two round white spool windows with little teeth, a thin rainbow stripe, two soft straps. (+ boilerplate)
- **Assets:** mesh `rbxassetid://72711681109961`, texture `rbxassetid://124932219937999`, published `85384935625719`.
- **Effect:** pink-to-blue music-note sparkles rising (3/s)
- **Screenshot:** A cassette tape with a blue and pink label.
- **Catalog entry:** `add({ id = "RetroCassette", name = "Retro Cassette", kind = "Back", rarity = "Rare", model = "RetroCassette" })`

### BalloonBunch (Back, Rare, 1,500 tris)
- **Prompt:** A big bunch of glossy balloons attached to the back by a short ribbon: five round balloons in red, yellow, teal, pink and purple with shiny highlights and tied knots, bound by thick short ribbons to a small padded harness, friendly party look. (+ boilerplate)
- **Assets:** mesh `rbxassetid://107969634427071`, texture `rbxassetid://80537738020204`, published `90154880278011`.
- **Effect:** red-to-yellow confetti falling (3/s)
- **Screenshot:** A bunch of five bright balloons on short ribbons.
- **Catalog entry:** `add({ id = "BalloonBunch", name = "Balloon Bunch", kind = "Back", rarity = "Rare", model = "BalloonBunch" })`

### LanternPack (Back, Rare, 1,406 tris)
- **Prompt:** A big round paper lantern carried on the back on a short wooden pole: a glowing warm orange and red lantern with gold ribbed rings, a swirl pattern in cream, soft pom tassels hanging from the bottom, two soft straps. (Replaced the planned RetroCameraPack: two prompts for a camera pack were rejected by moderation.) (+ boilerplate)
- **Assets:** mesh `rbxassetid://110451398016787`, texture `rbxassetid://106363426924643`, published `83614540270754`.
- **Effect:** orange embers rising (3/s)
- **Screenshot:** An orange paper lantern on a pole with tassels.
- **Catalog entry:** `add({ id = "LanternPack", name = "Lantern Pack", kind = "Back", rarity = "Rare", model = "LanternPack" })`

### PinballPack (Back, Rare, 1,480 tris)
- **Prompt:** A mini pinball table carried on the back like a slanted board: a glossy purple playfield with round cyan, pink and yellow bumpers, two chunky orange flippers, a silver ball, a curved ramp and a star target, a wooden rim, two soft straps, no text and no numbers. (+ boilerplate)
- **Assets:** mesh `rbxassetid://73791450895705`, texture `rbxassetid://137037512984207`, published `111967584766154`.
- **Effect:** yellow-to-cyan quick sparks in every direction (3/s)
- **Screenshot:** A purple pinball playfield with bumpers and flippers. Small as modelled.
- **Catalog entry:** `add({ id = "PinballPack", name = "Pinball Pack", kind = "Back", rarity = "Rare", model = "PinballPack" })`

### PanelWings (Back, Epic, 2,494 tris)
- **Prompt:** A pair of sleek mechanical wings carried on the back, spread wide: rounded smooth cyan and violet metal panels in layered feather shapes with glowing cyan edge lines, no blades and no spikes, joined at the centre by a chunky purple harness with a glowing cyan core. Epic look, purple accents. (Renamed from MechWings on the researcher's advice.) (+ boilerplate)
- **Assets:** mesh `rbxassetid://81358443787597`, texture `rbxassetid://132882107357470`, published `120296034856370`.
- **Effect:** cyan-to-violet light streaks trailing back (5/s)
- **Screenshot:** Layered cyan and violet panel wings with a glowing core.
- **Catalog entry:** `add({ id = "PanelWings", name = "Panel Wings", kind = "Back", rarity = "Epic", model = "PanelWings" })`

### JellyfishFloat (Back, Epic, 2,492 tris)
- **Prompt:** A floating jellyfish dome carried on the back like a glowing umbrella pack: a big translucent-looking pastel violet and teal dome with glowing white spots, long soft ribbon tentacles in lilac and mint trailing down, a small harness at the top, friendly look. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://105200606422956`, texture `rbxassetid://74864720233983`, published `97995865693452`.
- **Effect:** lilac-to-mint glow bubbles rising (5/s)
- **Screenshot:** A violet and teal jellyfish dome with ribbon tentacles. Small as modelled.
- **Catalog entry:** `add({ id = "JellyfishFloat", name = "Jellyfish Float", kind = "Back", rarity = "Epic", model = "JellyfishFloat" })`

### ClockworkPack (Back, Epic, 2,486 tris)
- **Prompt:** A chunky clockwork pack carried on the back: a round brass-gold clock face with soft cream numerals-free dial marks and two big hands, three interlocking purple and gold gears on the side, a large winding key with a heart-shaped handle on top, two soft straps. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://117025789972896`, texture `rbxassetid://91391495110946`, published `70546289239902`.
- **Effect:** gold-to-violet cog sparkles all around (5/s)
- **Screenshot:** A gold clock face with purple gears and a heart-shaped key.
- **Catalog entry:** `add({ id = "ClockworkPack", name = "Clockwork Pack", kind = "Back", rarity = "Epic", model = "ClockworkPack" })`

### BathDuck (Pet, Common, 800 tris)
- **Prompt:** A cute classic yellow bath duck pet floating in the air, round glossy lemon-yellow body, a small orange beak, big shiny black eyes, rosy cheeks, a tiny curled tail tuft and little wing stubs, a small blue bubble-bath bow at its neck. Kawaii plush toy style. (Renamed from RubberDucky on the researcher's advice.) (+ boilerplate)
- **Assets:** mesh `rbxassetid://115774669044024`, texture `rbxassetid://85141171828557`, published `131688840163324`.
- **Effect:** none
- **Screenshot:** A yellow duck with a blue bow.
- **Catalog entry:** `add({ id = "BathDuck", name = "Bath Duck", kind = "Pet", rarity = "Common", model = "BathDuck" })`

### HamsterBall (Pet, Common, 798 tris)
- **Prompt:** A cute chubby hamster pet floating in the air inside a clear round plastic hamster ball with a red snap-ring, golden-orange and cream fur, big shiny eyes, rosy cheeks, puffed cheeks full of seeds, tiny paws pressed on the inside of the ball. Kawaii plush toy style. (+ boilerplate)
- **Assets:** mesh `rbxassetid://114298827532473`, texture `rbxassetid://94042590675719`, published `101877809879914`.
- **Effect:** none
- **Screenshot:** A hamster inside a clear ball with a red ring.
- **Catalog entry:** `add({ id = "HamsterBall", name = "Hamster Ball", kind = "Pet", rarity = "Common", model = "HamsterBall" })`

### EggChick (Pet, Common, 800 tris)
- **Prompt:** A cute fluffy yellow baby chick pet floating in the air sitting in the bottom half of a cracked white eggshell worn like a little boat, an orange beak, tiny wing stubs, big shiny eyes, rosy cheeks, one little feather tuft on its head. Kawaii plush toy style. (+ boilerplate)
- **Assets:** mesh `rbxassetid://100566803425009`, texture `rbxassetid://74163995265904`, published `123802902534977`.
- **Effect:** none
- **Screenshot:** A yellow chick in half an eggshell.
- **Catalog entry:** `add({ id = "EggChick", name = "Egg Chick", kind = "Pet", rarity = "Common", model = "EggChick" })`

### GentleRhino (Pet, Rare, 1,500 tris)
- **Prompt:** A gentle baby rhino pet floating in the air, soft blue-grey skin with a lighter belly, one chunky rounded horn on its nose, small round ears, big kind eyes, a closed-mouth smile, stubby legs tucked up and a tiny tail, a cosy orange scarf. Bold but friendly colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://109021178571102`, texture `rbxassetid://74100592088888`, published `102025850182894`.
- **Effect:** cream dust puffs drifting up (3/s)
- **Screenshot:** A blue-grey baby rhino with an orange scarf and a closed smile.
- **Catalog entry:** `add({ id = "GentleRhino", name = "Gentle Rhino", kind = "Pet", rarity = "Rare", model = "GentleRhino" })`

### SpaceCorgi (Pet, Rare, 1,500 tris)
- **Prompt:** A cute corgi pet floating in the air wearing a clear round bubble space helmet with a white collar ring and a tiny antenna, orange and white fur, big pointy ears, a happy open smile, a short fluffy bottom, little paws, a small silver star badge on its chest. Kawaii plush toy style. (+ boilerplate)
- **Assets:** mesh `rbxassetid://137696011770724`, texture `rbxassetid://87128244565465`, published `105420106840565`.
- **Effect:** white-to-blue stardust around it (3/s)
- **Screenshot:** An orange and white corgi in a bubble helmet with a star badge.
- **Catalog entry:** `add({ id = "SpaceCorgi", name = "Space Corgi", kind = "Pet", rarity = "Rare", model = "SpaceCorgi" })`

### StegoBuddy (Pet, Rare, 1,500 tris)
- **Prompt:** A friendly plant-eating stegosaurus pet floating in the air, soft teal-green body with a lighter cream belly, a row of big rounded orange and yellow back plates, a closed-mouth smile, big kind eyes, chunky legs tucked up and a thick tail with two soft rounded spike nubs, wearing a tiny leaf collar. Bold colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://114883060361360`, texture `rbxassetid://93296296398792`, published `103872224817528`.
- **Effect:** green and orange leaf bits falling (3/s)
- **Screenshot:** A green stegosaurus with orange plates and a leaf collar.
- **Catalog entry:** `add({ id = "StegoBuddy", name = "Stego Buddy", kind = "Pet", rarity = "Rare", model = "StegoBuddy" })`

### CraneBot (Pet, Epic, 2,500 tris)
- **Prompt:** A cute claw-machine crane robot pet floating in the air: a round lilac and teal body with a big smiling pixel face on a cyan screen, a short rail on its back with a chunky three-finger silver claw hanging from a pole on one side held open and gentle, two stubby arms, antenna with a yellow ball, no prize and no teeth. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://140032893222461`, texture `rbxassetid://72206212597755`, published `73968616625192`.
- **Effect:** cyan-to-violet pixel sparks rising (5/s)
- **Screenshot:** A blue egg-shaped robot with a screen face and an antenna ball. The claw did not come through, so it reads as a friendly little robot.
- **Catalog entry:** `add({ id = "CraneBot", name = "Crane Bot", kind = "Pet", rarity = "Epic", model = "CraneBot" })`

### LavaLampSlime (Pet, Epic, 2,480 tris)
- **Prompt:** A cute lava-lamp slime pet floating in the air: a glossy tall tear-drop body of translucent-looking pink and orange wax with rising bubble blobs inside, a smiling face with big shiny eyes and rosy cheeks, a round silver lamp cap on top and a small round gold base like a lamp foot at the bottom, two tiny arms. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://119518251881413`, texture `rbxassetid://127166280907172`, published `71070090169194`.
- **Effect:** coral-to-amber bubbles rising slowly (5/s)
- **Screenshot:** A pink blob with a purple cap and a sweet face. It reads as a slime; the lamp details are faint.
- **Catalog entry:** `add({ id = "LavaLampSlime", name = "Lava Lamp Slime", kind = "Pet", rarity = "Epic", model = "LavaLampSlime" })`

### PixelOtter (Pet, Epic, 2,266 tris)
- **Prompt:** A cute pixel-art style otter pet floating in the air, built from soft chunky cube-like blocks in warm brown and cream with a big blocky smile, square shiny eyes, a tiny pink pixel heart on its chest, a long blocky tail, holding a small teal pixel gem. Epic look, purple accents. (Replaced the planned GlitchCat, a pixel cat that echoed a famous meme cat.) (+ boilerplate)
- **Assets:** mesh `rbxassetid://84924487441374`, texture `rbxassetid://103245504488241`, published `134536875714527`.
- **Effect:** pink-to-teal pixel flecks rising (5/s)
- **Screenshot:** A blocky voxel-style brown otter with a purple accent.
- **Catalog entry:** `add({ id = "PixelOtter", name = "Pixel Otter", kind = "Pet", rarity = "Epic", model = "PixelOtter" })`

### GoldenElephant (Pet, Legendary, 3,992 tris)
- **Prompt:** A gentle golden elephant pet floating in the air: a shiny soft gold body with warm amber shading, big floppy ears with violet inner patterns, a long curled trunk holding a small glowing star, big kind eyes, a closed-mouth smile, a jewelled violet and teal headband with a gem, chunky legs tucked up, a small tassel tail. Showpiece look with gold accents. (Replaced the planned EmberPhoenix.) (+ boilerplate)
- **Assets:** mesh `rbxassetid://116226797163172`, texture `rbxassetid://97824591088117`, published `123581457139014`.
- **Effect:** gold dust drifting off in all directions (10/s)
- **Screenshot:** A gold elephant with violet ears, a gem headband and a star on its trunk.
- **Catalog entry:** `add({ id = "GoldenElephant", name = "Golden Elephant", kind = "Pet", rarity = "Legendary", model = "GoldenElephant" })`

## Wave 8 (the last 25: more headwear, wings and capes, and pets)

| id | Name | Kind | Rarity | Tris | Size (studs) | Effect |
| --- | --- | --- | --- | --- | --- | --- |
| `CowboyHat` | Cowboy Hat | Hat | Common | 798 | 1.86 x 0.97 x 2.10 | none |
| `DetectiveCap` | Detective Cap | Hat | Common | 800 | 1.60 x 1.09 x 1.90 | none |
| `SafariHat` | Safari Hat | Hat | Common | 800 | 2.10 x 1.29 x 2.10 | none |
| `FoxEarHeadband` | Fox Ear Headband | Hat | Common | 798 | 1.38 x 1.50 x 0.32 | none |
| `NinjaHeadband` | Ninja Headband | Hat | Rare | 1,474 | 1.29 x 1.10 x 1.24 | grey smoke wisps trailing back (3/s) |
| `GamerVisor` | Gamer Visor | Hat | Rare | 1,496 | 1.49 x 1.40 x 1.08 | cyan-to-pink pixel flecks rising (3/s) |
| `FlameCrown` | Flame Crown | Hat | Epic | 2,500 | 1.80 x 1.31 x 1.69 | orange-to-yellow embers rising fast (5/s) |
| `FrostCrown` | Frost Crown | Hat | Epic | 2,496 | 1.80 x 0.89 x 1.80 | ice-blue snow falling (5/s) |
| `InfinityHalo` | Infinity Halo | Hat | Legendary | 3,996 | 1.33 x 1.60 x 1.33 | gold-to-pink glitter swirling around it (10/s) |
| `GuitarCase` | Guitar Case | Back | Common | 796 | 0.70 x 1.07 x 0.70 | none |
| `FishBowlPack` | Fish Bowl Pack | Back | Common | 800 | 1.06 x 1.03 x 0.90 | none |
| `CloudSurfboard` | Cloud Surfboard | Back | Rare | 1,500 | 0.63 x 0.55 x 0.60 | pink-to-blue cloud puffs drifting (3/s) |
| `DragonflyWings` | Dragonfly Wings | Back | Rare | 1,412 | 2.34 x 1.80 x 0.35 | mint-to-gold glitter fluttering (3/s) |
| `HoloWings` | Holo Wings | Back | Epic | 2,496 | 1.40 x 1.35 x 0.50 | cyan-to-magenta glitch squares falling (5/s) |
| `AuroraCape` | Aurora Cape | Back | Epic | 2,488 | 1.13 x 0.96 x 0.80 | green-to-violet light ribbons rising (5/s) |
| `RainbowWings` | Rainbow Wings | Back | Legendary | 3,990 | 2.36 x 2.20 x 0.62 | pink-to-cyan rainbow sparkles all around (10/s) |
| `CometCape` | Comet Cape | Back | Legendary | 3,912 | 0.79 x 0.66 x 0.80 | white-gold to violet comet sparks streaming back (10/s) |
| `SleepySloth` | Sleepy Sloth | Pet | Common | 798 | 1.48 x 1.65 x 1.30 | none |
| `KitFox` | Kit Fox | Pet | Common | 800 | 1.19 x 1.60 x 1.21 | none |
| `RedPanda` | Red Panda | Pet | Rare | 1,500 | 1.34 x 1.70 x 1.28 | green and orange leaf bits falling (3/s) |
| `RoboPup` | Robo Pup | Pet | Rare | 1,500 | 1.40 x 1.64 x 1.38 | orange-to-blue sparks dropping (3/s) |
| `SparkFox` | Spark Fox | Pet | Epic | 2,494 | 1.11 x 1.70 x 1.34 | yellow-to-violet electric flecks (5/s) |
| `CrystalTurtle` | Crystal Turtle | Pet | Epic | 2,496 | 1.47 x 1.50 x 1.60 | aqua-to-pink prismatic shimmer (5/s) |
| `StarlightUnicorn` | Starlight Unicorn | Pet | Legendary | 3,994 | 1.37 x 2.30 x 2.04 | pink-to-cyan rainbow stardust (10/s) |
| `ArcadeMascot` | Arcade Mascot | Pet | Legendary | 3,670 | 1.73 x 1.94 x 1.50 | gold-to-cyan pixel sparkle rising (10/s) |

### CowboyHat (Hat, Common, 798 tris)
- **Prompt:** A friendly cartoon cowboy hat in warm tan and cream with a wide curled brim, a chunky red band with a gold star buckle and a small feather, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://93707805110131`, texture `rbxassetid://138474856721570`, published `110631664700815`.
- **Effect:** none
- **Screenshot:** A tan cowboy hat with a red band and a star buckle.
- **Catalog entry:** `add({ id = "CowboyHat", name = "Cowboy Hat", kind = "Hat", rarity = "Common", model = "CowboyHat" })`

### DetectiveCap (Hat, Common, 800 tris)
- **Prompt:** A cosy detective flat cap with a small button on top in olive green and brown houndstooth check, a short front brim and a tiny magnifier-lens badge on the side, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://104958734412649`, texture `rbxassetid://132747081287046`, published `87715269151995`.
- **Effect:** none
- **Screenshot:** A checked flat cap with a button and a small lens badge.
- **Catalog entry:** `add({ id = "DetectiveCap", name = "Detective Cap", kind = "Hat", rarity = "Common", model = "DetectiveCap" })`

### SafariHat (Hat, Common, 800 tris)
- **Prompt:** A sandy safari hat with a wide round brim and a tall soft crown, a chunky orange band with a leaf pattern, two tiny side air holes and a small green parrot feather, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://135222431652377`, texture `rbxassetid://116705275923818`, published `84428098979045`.
- **Effect:** none
- **Screenshot:** A sandy wide-brim hat with an orange leaf band.
- **Catalog entry:** `add({ id = "SafariHat", name = "Safari Hat", kind = "Hat", rarity = "Common", model = "SafariHat" })`

### FoxEarHeadband (Hat, Common, 798 tris)
- **Prompt:** A soft headband worn on the head with two pointed fluffy fox ears in bright orange with cream inner tufts and dark brown tips, a little white fluff at the base, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://107538426736367`, texture `rbxassetid://85180751473026`, published `110197012034455`.
- **Effect:** none
- **Screenshot:** A headband with two orange fox ears.
- **Catalog entry:** `add({ id = "FoxEarHeadband", name = "Fox Ear Headband", kind = "Hat", rarity = "Common", model = "FoxEarHeadband" })`

### NinjaHeadband (Hat, Rare, 1,474 tris)
- **Prompt:** A cool martial-arts style headband worn on the head in deep navy with a shiny silver metal plate on the front engraved with a plain swirl, two long cloth tails trailing behind in navy with a red stripe, no weapons, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://129889294350831`, texture `rbxassetid://133033934447659`, published `104477773670454`.
- **Effect:** grey smoke wisps trailing back (3/s)
- **Screenshot:** A navy headband with a silver plate and two cloth tails. No weapons.
- **Catalog entry:** `add({ id = "NinjaHeadband", name = "Ninja Headband", kind = "Hat", rarity = "Rare", model = "NinjaHeadband" })`

### GamerVisor (Hat, Rare, 1,496 tris)
- **Prompt:** A chunky gamer headset with a wide glowing visor worn on the head: a matte black and purple band, a curved cyan screen visor across the front showing two happy pixel eyes, big round ear cups with magenta light rings, a small boom microphone, flat underside like a hat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://111533842862859`, texture `rbxassetid://113524111300436`, published `72087860235657`.
- **Effect:** cyan-to-pink pixel flecks rising (3/s)
- **Screenshot:** A black and purple headset with a cyan visor and magenta rings.
- **Catalog entry:** `add({ id = "GamerVisor", name = "Gamer Visor", kind = "Hat", rarity = "Rare", model = "GamerVisor" })`

### FlameCrown (Hat, Epic, 2,500 tris)
- **Prompt:** A cartoon crown of friendly stylised flames worn on the head: a golden ring base with five rounded flame tongues in orange, red and yellow, a glowing ruby gem in the front, soft rounded shapes, flat underside. Epic look, purple accents on the base. (+ boilerplate)
- **Assets:** mesh `rbxassetid://118136060764577`, texture `rbxassetid://89487571724196`, published `128159581361396`.
- **Effect:** orange-to-yellow embers rising fast (5/s)
- **Screenshot:** A gold ring crown with rounded flame tongues and a ruby.
- **Catalog entry:** `add({ id = "FlameCrown", name = "Flame Crown", kind = "Hat", rarity = "Epic", model = "FlameCrown" })`

### FrostCrown (Hat, Epic, 2,496 tris)
- **Prompt:** A frosty crown of ice crystals worn on the head: a silver-white ring base with tall faceted icy-blue crystal points of different heights, a big snowflake gem in front, small icicles hanging from the base, soft glow, flat underside. Epic look, purple accents on the gem. (+ boilerplate)
- **Assets:** mesh `rbxassetid://124881661954437`, texture `rbxassetid://120340578553704`, published `75702845716164`.
- **Effect:** ice-blue snow falling (5/s)
- **Screenshot:** An icy crown with crystal points and a snowflake gem.
- **Catalog entry:** `add({ id = "FrostCrown", name = "Frost Crown", kind = "Hat", rarity = "Epic", model = "FrostCrown" })`

### InfinityHalo (Hat, Legendary, 3,996 tris)
- **Prompt:** A radiant golden double halo worn above the head: two thick glossy gold rings crossing in a figure-eight loop with tiny star gems along them, a soft cream-white cushion base so it sits on the head, a faint rainbow shine on the gold, thick and chunky and clearly visible, flat underside. Showpiece look with gold accents. (A thicker replacement idea for the thin SoftHalo.) (+ boilerplate)
- **Assets:** mesh `rbxassetid://136572765210719`, texture `rbxassetid://117234945173087`, published `73869049941212`.
- **Effect:** gold-to-pink glitter swirling around it (10/s)
- **Screenshot:** Two crossing gold rings on a cream cushion.
- **Catalog entry:** `add({ id = "InfinityHalo", name = "Infinity Halo", kind = "Hat", rarity = "Legendary", model = "InfinityHalo" })`

### GuitarCase (Back, Common, 796 tris)
- **Prompt:** A chunky guitar case carried on the back like a rounded backpack: a glossy tangerine-orange hard case in the shape of a fat guitar body with cream stitching, silver latches, a chunky black handle and two soft straps, no brand marks and no text, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://105430570920350`, texture `rbxassetid://80030492526872`, published `94380245836932`.
- **Effect:** none
- **Screenshot:** An orange guitar-shaped case with latches.
- **Catalog entry:** `add({ id = "GuitarCase", name = "Guitar Case", kind = "Back", rarity = "Common", model = "GuitarCase" })`

### FishBowlPack (Back, Common, 800 tris)
- **Prompt:** A round glass fishbowl backpack carried on the back: a big clear round bowl with soft blue water, a happy orange goldfish, a little green plant and pebbles, a pale-yellow lid ring, two chunky padded straps, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://80527595840797`, texture `rbxassetid://125254897098415`, published `100117954941023`.
- **Effect:** none
- **Screenshot:** A round bowl with a goldfish and a plant.
- **Catalog entry:** `add({ id = "FishBowlPack", name = "Fish Bowl Pack", kind = "Back", rarity = "Common", model = "FishBowlPack" })`

### CloudSurfboard (Back, Rare, 1,500 tris)
- **Prompt:** A small fluffy white cloud shaped like a surfboard carried on the back: a smooth rounded board-shaped cloud with a pink and baby-blue stripe, a soft sleepy smile face on the front, tiny sparkles, two soft straps, flat plain back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://115716782545959`, texture `rbxassetid://116522755990284`, published `134940530262048`.
- **Effect:** pink-to-blue cloud puffs drifting (3/s)
- **Screenshot:** A small cloud with a sleepy face. Small as modelled; a candidate for a re-roll.
- **Catalog entry:** `add({ id = "CloudSurfboard", name = "Cloud Surfboard", kind = "Back", rarity = "Rare", model = "CloudSurfboard" })`

### DragonflyWings (Back, Rare, 1,412 tris)
- **Prompt:** A pair of delicate dragonfly wings worn on the back, spread wide: four long rounded translucent-looking wings in mint, aqua and soft gold with fine vein patterns and little shimmering spots, joined at the centre by a slim mint harness with a gem, the harness side flat. (+ boilerplate)
- **Assets:** mesh `rbxassetid://98507152143145`, texture `rbxassetid://85477999874509`, published `119516453710346`.
- **Effect:** mint-to-gold glitter fluttering (3/s)
- **Screenshot:** Four long mint and gold wings.
- **Catalog entry:** `add({ id = "DragonflyWings", name = "Dragonfly Wings", kind = "Back", rarity = "Rare", model = "DragonflyWings" })`

### HoloWings (Back, Epic, 2,496 tris)
- **Prompt:** A pair of hologram-style wings worn on the back, spread wide: layered rounded wing shapes made of glowing cyan and magenta light panels with a bright white grid pattern and rounded pixel-block feather tips, joined at the centre by a slim silver harness with a glowing core, the harness side flat. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://74995143409079`, texture `rbxassetid://137037653697308`, published `140198694154055`.
- **Effect:** cyan-to-magenta glitch squares falling (5/s)
- **Screenshot:** Cyan and magenta panel wings.
- **Catalog entry:** `add({ id = "HoloWings", name = "Holo Wings", kind = "Back", rarity = "Epic", model = "HoloWings" })`

### AuroraCape (Back, Epic, 2,488 tris)
- **Prompt:** A flowing cape worn on the back in deep midnight blue shifting into green, teal and violet ribbons of soft light across its folds like northern lights, tiny white stars, a silver collar with a snowflake clasp, soft rounded folds, the inner side plain and flat at the shoulders. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://119199362736744`, texture `rbxassetid://74177188918338`, published `128043100725465`.
- **Effect:** green-to-violet light ribbons rising (5/s)
- **Screenshot:** A midnight-blue cape with green and violet light ribbons.
- **Catalog entry:** `add({ id = "AuroraCape", name = "Aurora Cape", kind = "Back", rarity = "Epic", model = "AuroraCape" })`

### RainbowWings (Back, Legendary, 3,990 tris)
- **Prompt:** A magnificent pair of rainbow wings worn on the back, spread wide: big layered feathers shading smoothly from red through orange, yellow, green and blue to violet, each with a glossy white highlight, golden tips and a few tiny stars, joined at the centre by a golden harness with a heart gem, the harness side flat. Showpiece look with gold accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://117955942437898`, texture `rbxassetid://72056122872720`, published `94755842063941`.
- **Effect:** pink-to-cyan rainbow sparkles all around (10/s)
- **Screenshot:** Big layered rainbow feather wings with a gold harness.
- **Catalog entry:** `add({ id = "RainbowWings", name = "Rainbow Wings", kind = "Back", rarity = "Legendary", model = "RainbowWings" })`

### CometCape (Back, Legendary, 3,912 tris)
- **Prompt:** A grand comet-tail cape worn on the back: a deep violet cape with a glowing white-gold comet shape in the middle whose long sparkling tail sweeps down the folds in blue and magenta, tiny stars all over, a golden collar with a star clasp, soft rounded folds, the inner side plain and flat at the shoulders. Showpiece look with gold accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://77699050140593`, texture `rbxassetid://115279547757798`, published `79696262660033`.
- **Effect:** white-gold to violet comet sparks streaming back (10/s)
- **Screenshot:** A violet cape with a comet. Small as modelled.
- **Catalog entry:** `add({ id = "CometCape", name = "Comet Cape", kind = "Back", rarity = "Legendary", model = "CometCape" })`

### SleepySloth (Pet, Common, 798 tris)
- **Prompt:** A cute sleepy sloth pet floating in the air hanging relaxed with long soft arms, shaggy cream and brown fur, a sweet half-closed-eyes smile with a tiny round dark mask pattern, a small green leaf in one hand, pink cheeks. Kawaii plush toy style. (+ boilerplate)
- **Assets:** mesh `rbxassetid://92069465667306`, texture `rbxassetid://98815747632890`, published `129548904111672`.
- **Effect:** none
- **Screenshot:** A golden-brown sloth with a leaf.
- **Catalog entry:** `add({ id = "SleepySloth", name = "Sleepy Sloth", kind = "Pet", rarity = "Common", model = "SleepySloth" })`

### KitFox (Pet, Common, 800 tris)
- **Prompt:** A cute fox kit pet floating in the air, bright orange fur with a cream chest and tail tip, big pointy ears with dark tips, a cheeky closed-mouth smile, big shiny amber eyes, a fluffy curled tail, a tiny blue scarf. Kawaii plush toy style. (+ boilerplate)
- **Assets:** mesh `rbxassetid://81166563905069`, texture `rbxassetid://73323513889579`, published `131184575595914`.
- **Effect:** none
- **Screenshot:** An orange fox with a blue scarf.
- **Catalog entry:** `add({ id = "KitFox", name = "Kit Fox", kind = "Pet", rarity = "Common", model = "KitFox" })`

### RedPanda (Pet, Rare, 1,500 tris)
- **Prompt:** A cute red panda pet floating in the air, russet-red and cream fur, a ringed bushy tail curled up, white-tipped ears, a masked cream face with a tiny black nose and a happy closed-mouth smile, big shiny eyes, holding a green bamboo leaf. Kawaii plush toy style. (+ boilerplate)
- **Assets:** mesh `rbxassetid://137243118016320`, texture `rbxassetid://121610670969084`, published `83992037165059`.
- **Effect:** green and orange leaf bits falling (3/s)
- **Screenshot:** A red panda holding a bamboo leaf.
- **Catalog entry:** `add({ id = "RedPanda", name = "Red Panda", kind = "Pet", rarity = "Rare", model = "RedPanda" })`

### RoboPup (Pet, Rare, 1,500 tris)
- **Prompt:** A friendly robot dog pet floating in the air: a chunky silver and bright orange metal puppy with round glowing blue eyes and a wagging antenna tail with a yellow tip, a smiling closed mouth, floppy panel ears, a red collar with a gold heart tag, rounded paws with tiny cyan joint rings, no weapons. Cool, bold look, friendly not scary. (+ boilerplate)
- **Assets:** mesh `rbxassetid://89212629804660`, texture `rbxassetid://89360513202528`, published `110496294061265`.
- **Effect:** orange-to-blue sparks dropping (3/s)
- **Screenshot:** A white and coral robot puppy with blue eyes. Cuter than bold.
- **Catalog entry:** `add({ id = "RoboPup", name = "Robo Pup", kind = "Pet", rarity = "Rare", model = "RoboPup" })`

### SparkFox (Pet, Epic, 2,494 tris)
- **Prompt:** A cool electric fox pet floating in the air, sleek bright yellow and violet fur with glowing cyan stripe markings, big pointed ears with lightning-shaped tips, a confident closed-mouth smirk, big glowing eyes, a long bolt-shaped tail with a glowing tip, chunky paws. Epic look, purple accents, friendly not scary. (+ boilerplate)
- **Assets:** mesh `rbxassetid://115414255737520`, texture `rbxassetid://133927300600541`, published `97552139230697`.
- **Effect:** yellow-to-violet electric flecks (5/s)
- **Screenshot:** A sleek cream and violet fox with purple boots. One of the bolder pets.
- **Catalog entry:** `add({ id = "SparkFox", name = "Spark Fox", kind = "Pet", rarity = "Epic", model = "SparkFox" })`

### CrystalTurtle (Pet, Epic, 2,496 tris)
- **Prompt:** A cute crystal turtle pet floating in the air with a shell made of faceted glowing aqua, violet and pink crystals, a soft teal body, a kind closed-mouth smile, big shiny eyes, rosy cheeks, little flippers tucked in, tiny sparkling gems on its head. Epic look, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://96249044019763`, texture `rbxassetid://118716592198005`, published `97400444590343`.
- **Effect:** aqua-to-pink prismatic shimmer (5/s)
- **Screenshot:** A mint turtle with a pale crystal shell.
- **Catalog entry:** `add({ id = "CrystalTurtle", name = "Crystal Turtle", kind = "Pet", rarity = "Epic", model = "CrystalTurtle" })`

### StarlightUnicorn (Pet, Legendary, 3,994 tris)
- **Prompt:** A magical starlight unicorn pet floating in the air: a glossy white body with a flowing rainbow mane and tail in pink, violet, blue and mint, a spiral golden horn with a tiny star on its tip, big shiny kind eyes, a closed-mouth smile, golden hooves, little gold stars on its flank, graceful chunky proportions. Showpiece look with gold accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://71102280425617`, texture `rbxassetid://78267820011047`, published `140334805638367`.
- **Effect:** pink-to-cyan rainbow stardust (10/s)
- **Screenshot:** A white unicorn with a pastel rainbow mane and a gold horn.
- **Catalog entry:** `add({ id = "StarlightUnicorn", name = "Starlight Unicorn", kind = "Pet", rarity = "Legendary", model = "StarlightUnicorn" })`

### ArcadeMascot (Pet, Legendary, 3,670 tris)
- **Prompt:** A cheerful arcade machine mascot pet hovering in the air: a chubby deep-purple arcade cabinet body with a big glowing cyan screen showing a happy pixel smile, a golden marquee crown on top with a star, two round gold hands waving, a red joystick and round yellow buttons on the front, small boots with a glowing blue hover ring, cute showpiece look, gold and purple accents. (The planned ArcadeColossus prompt was rejected by moderation and softened to a mascot.) (+ boilerplate)
- **Assets:** mesh `rbxassetid://96687695352834`, texture `rbxassetid://73152650090694`, published `73345350021398`.
- **Effect:** gold-to-cyan pixel sparkle rising (10/s)
- **Screenshot:** A purple arcade cabinet with a smiling screen, waving hands and a hover ring. The venue's own mascot.
- **Catalog entry:** `add({ id = "ArcadeMascot", name = "Arcade Mascot", kind = "Pet", rarity = "Legendary", model = "ArcadeMascot" })`

## Re-rolls of 2026-11-02

Four weak items were generated again with `generate_mesh` and replaced in `CosmeticCandidates` (the old versions are kept in `ServerStorage.ArtDrafts.CosmeticBatch1Raw.Replaced`). The ids and rarities stay the same.

| Id | Published asset id | Mesh / texture | Tris | Result |
| --- | --- | --- | --- | --- |
| SkateDeck | 129309383826712 | 111830245538127 / 93197691438934 | 792 | A mint board with a sunburst and yellow wheels; clearly a skateboard now. Small (0.24 x 0.19 x 0.60), enlarged by the wear scale |
| PoolFloatRing | 71482060226112 | 129694739278364 / 125066072608474 | 800 | A pink and cream striped donut tube; reads as a float ring. Still small (0.60 x 0.19 x 0.60) |
| SoftHalo | 131536803034568 | 72798157974239 / 101870711971145 | 1500 | A thick cream band with gold star gems and two floating cream-gold rings; much bigger and clearer. The rings are paler than asked |
| GoldenCape | 86228314102961 replaced by 83809569088882 | 97425108131748 / 123954603162260 | 3972 | A gold cape with a white fur collar and a red lining; gold, not peach. Folded shape is small (0.56 x 0.42 x 0.80) |

The first three keep their particle emitter (copied from the old version). Not re-rolled: CraneBot (no claw), the optional teeth on HoverRex and ShadesShark.
