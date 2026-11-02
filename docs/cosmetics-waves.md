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

