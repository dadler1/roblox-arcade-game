# Cosmetics batch 1 and 2 (candidates, not in the catalog)

Made on 2026-11-01 with Studio `generate_mesh` for the cosmetics pool. **Batch 1:** 10 items (5 Common, 3 Rare, 2 Epic) over pets, hats and back items; three of them were re-rolled the same day. **Batch 2** (further down): 12 cute floating pets with procedural idle animation. **Batch 3:** 10 bolder, sportier and techier pets, added because batch 2 leaned cutesy. 32 candidates in all. They are **not** in `src/shared/Catalog.luau` and **not** in `ReplicatedStorage.Assets.Cosmetics`. They live in `ServerStorage.CosmeticCandidates` (32 items) in the "The Mog Arcade" place until the private-publish test shows generated meshes load for other players (see "Why they are held back"). The raw generations are in `ServerStorage.ArtDrafts.CosmeticBatch1Raw`.

**The place must be saved by Daniel to keep the candidates.** They only exist in the open Studio session. Claude cannot save or publish the place. The mesh and texture ids below survive anyway: every candidate can be rebuilt from them (see "Rebuilding from ids").

## The set

| id | Name | Kind | Rarity | Tris | Size at build (studs) | Worn/follow scale |
| --- | --- | --- | --- | --- | --- | --- |
| `TicketMouse` | Ticket Mouse | Pet | Common | 800 | 1.50 x 1.51 x 1.13 | pet, not scaled |
| `CupcakeHat` | Cupcake Hat | Hat | Common | 798 | 1.14 x 1.50 x 1.13 | x1.20 on a default avatar |
| `FizzCap` | Fizz Cap | Hat | Common | 800 | 1.67 x 1.00 x 1.68 | x1.00 |
| `TicketRollPack` | Ticket Roll Pack | Back | Common | 800 | 0.96 x 1.27 x 1.44 (scaled 1.8x) | x1.21 |
| `GiantToken` | Giant Token | Back | Common | 798 | 1.69 x 1.66 x 0.50 | x1.03 |
| `PinballHedgehog` | Pinball Hedgehog | Pet | Rare | 1,500 | 1.74 x 1.76 x 1.90 | pet, not scaled |
| `NeonTopHat` | Neon Top Hat | Hat | Rare | 1,490 | 1.90 x 1.69 x 1.90 | x0.88 |
| `ClawPack` | Claw Pack | Back | Rare | 1,496 | 0.87 x 1.27 x 1.00 | x1.38 |
| `Scoopus` | Scoopus | Pet | Epic | 2,500 | 2.20 x 2.17 x 2.19 | pet, not scaled |
| `NeonWizardHat` | Neon Wizard Hat | Hat | Epic | 2,484 | 2.00 x 1.64 x 2.00 | x0.84 |

Budgets met: Common <= 800, Rare <= 1,500, Epic <= 2,500 (counted with `EditableMesh:GetFaces()` on each mesh). Every item passes `CosmeticAssets.problems` (no problems): welded to the root, non-colliding, massless, one part, no emitters, no lights, the right attachment. The "worn scale" column is what the wear-scale fix (commit b99b2a5) applies on top; hats come out 1.2 to 1.7 studs wide on a 1.2 stud head.

Rarity look: Common are simple and matte with 1 to 3 colours; Rare add a trim or second material; Epic have a distinct silhouette with purple accents. No lights and no emitters on any of them (none of them has a glow part or particle yet; a Rare "shine" trim or an Epic emitter can be added in Studio later without regenerating).

Colours were put in each prompt because `generate_texture` retexturing fails on these assets (User is not authorized to access Asset).

## Items

Every prompt ended with the style boilerplate: "Stylised cartoon game asset, hand-painted texture, chunky rounded proportions, soft bevelled edges, bold readable silhouette, bright saturated colours, single object, centred, no base, no background". `segmentation = none` for all (one MeshPart each; the shapes are simple enough that a segmented model would only add parts to weld).

### TicketMouse (Pet, Common, 800 tris)
- **Prompt:** A cute chubby toy mouse pet for an arcade game, standing on four little feet. Soft pastel cream-grey body with a pink nose, big round ears with pink insides, two big black bead eyes, and a long curly tail shaped like a rolled strip of red and white arcade tickets with a tiny ticket stub at the tip. (+ boilerplate)
- **Assets:** mesh `rbxassetid://133641168267866`, texture `rbxassetid://89305145860876`. Generation published-asset id not returned (this one was generated synchronously).
- **Screenshot:** reads clearly as a small grey mouse with big pink-lined ears next to an avatar at about knee height. The ticket tail is small and does not read as tickets from the front; it is a cute plain mouse.
- **Catalog entry:**
  `add({ id = "TicketMouse", name = "Ticket Mouse", kind = "Pet", rarity = "Common", model = "TicketMouse" })`

### CupcakeHat (Hat, Common, 798 tris)
- **Prompt:** A chunky cupcake worn as a hat: a pink fluted paper wrapper at the bottom with a wide flat underside, a tall swirl of mint-green frosting piled on top, colourful sprinkles, and a shiny red cherry at the peak. (+ boilerplate)
- **Assets:** mesh `rbxassetid://127109707637448`, texture `rbxassetid://115933957557430`, published `107489767886043`.
- **Screenshot:** sits flat on the head, wrapper pink, mint frosting swirl, red cherry; the silhouette is clear from across the room.
- **Catalog entry:**
  `add({ id = "CupcakeHat", name = "Cupcake Hat", kind = "Hat", rarity = "Common", model = "CupcakeHat" })`

### FizzCap (Hat, Common, 800 tris), re-rolled 2026-11-01
- **Prompt:** An oversized soda bottle cap worn as a hat, turned upside down like a shallow bowl: a wide round orange crown with a ruffled silver crimped rim of rounded teeth all the way around, a glossy bright orange top with a white bubble pattern, and a flat underside. Wide and short. (+ boilerplate)
- **Assets:** mesh `rbxassetid://95894795539825`, texture `rbxassetid://128233670246623`, published `70821397323893`. (First version: mesh `137739707064348`.)
- **Screenshot:** an orange-red dome with white bubble spots and a frilly silver rim, sitting on the head like a bottle cap. A clear improvement; it now reads as a soda cap (and a little like a mushroom cap).
- **Catalog entry:**
  `add({ id = "FizzCap", name = "Fizz Cap", kind = "Hat", rarity = "Common", model = "FizzCap" })`

### TicketRollPack (Back, Common, 800 tris), re-rolled 2026-11-01
- **Prompt:** A giant roll of arcade tickets lying on its side like a fat wheel, worn as a backpack: a thick short cylinder of wound cream paper with a bold red edge stripe on the round face, a round hole in the middle showing a brown cardboard tube, a torn zigzag strip of red-and-cream tickets trailing from the bottom, and two thick black shoulder straps on the flat back. Wide and short, much wider than tall. (+ boilerplate)
- **Assets:** mesh `rbxassetid://121024332885377`, texture `rbxassetid://101191944405074`, published `92966233875297`. (First version: mesh `109991703829323`.)
- **Screenshot:** from behind, a cream ticket roll with a brown tube hole facing outward, a torn ticket strip hanging off it and a blue backpack body with black straps behind it. It reads as a roll now. The model came out small (0.53 x 0.70 x 0.80), so the candidate was scaled up 1.8x (0.96 x 1.27 x 1.44) and its attachment turned 180 degrees so the roll face points out.
- **Catalog entry:**
  `add({ id = "TicketRollPack", name = "Ticket Roll Pack", kind = "Back", rarity = "Common", model = "TicketRollPack" })`

### GiantToken (Back, Common, 798 tris)
- **Prompt:** A giant arcade token coin carried on the back like a round shield: a thick golden-yellow disc with a raised rounded rim and a big embossed five-point star in the centre (no letters or numbers), a flat plain back side, and two thick black carrying straps on the back. (+ boilerplate)
- **Assets:** mesh `rbxassetid://87942061266309`, texture `rbxassetid://120306670754567`, published `111510301046537`.
- **Screenshot:** from behind, an orange-gold disc with a big star, held by black straps at the sides. Clear and bold. The straps were on the star's other face, so the attachment is turned 180 degrees (see "Build notes").
- **Catalog entry:**
  `add({ id = "GiantToken", name = "Giant Token", kind = "Back", rarity = "Common", model = "GiantToken" })`

### PinballHedgehog (Pet, Rare, 1,500 tris), re-rolled 2026-11-01
- **Prompt:** A round shiny silver pinball with a cute hedgehog face and tiny feet: the whole body is a mirror-silver chrome ball with red and cyan round bumper discs and yellow star stickers, short silver pin-shaped spikes along its back, a small cream face at the front with a pink nose and two big black eyes, two little round ears, and four tiny orange feet underneath. (+ boilerplate)
- **Assets:** mesh `rbxassetid://129783815367075`, texture `rbxassetid://80968206653555`, published `102104894671906`. (First version, kept in `ServerStorage.ArtDrafts.CosmeticBatch1Raw.Replaced`: mesh `84125295032584`.)
- **Screenshot:** a round cream hedgehog with a pink nose and a fan of red, teal and white pin-shaped spikes down its back. The spikes now read as pinball bumpers and pins, so it fits the name better than the first version, though the ball is not chrome.
- **Catalog entry:**
  `add({ id = "PinballHedgehog", name = "Pinball Hedgehog", kind = "Pet", rarity = "Rare", model = "PinballHedgehog" })`

### NeonTopHat (Hat, Rare, 1,490 tris)
- **Prompt:** A tall chunky top hat in deep purple with a wide glossy hot-pink band, a cyan arcade ticket tucked into the band, and a thin golden-yellow trim around the wide round brim. Flat underside, cartoon proportions. (+ boilerplate)
- **Assets:** mesh `rbxassetid://111795601342899`, texture `rbxassetid://117079717869580`, published `139231722048917`.
- **Screenshot:** a tall purple top hat with a pink band, a blue-violet buckle or ticket and a gold-yellow brim rim; sits level on the head. One of the best results.
- **Catalog entry:**
  `add({ id = "NeonTopHat", name = "Neon Top Hat", kind = "Hat", rarity = "Rare", model = "NeonTopHat" })`

### ClawPack (Back, Rare, 1,496 tris)
- **Prompt:** A miniature claw-machine backpack: a compact hot-pink cabinet box with cyan trim and a clear glass front showing a few tiny round plush prizes in yellow, green and orange, a chunky silver three-pronged claw hanging from a rail on the top, a small round yellow joystick knob on one side, and a flat plain back side with two thick straps. (+ boilerplate)
- **Assets:** mesh `rbxassetid://93442576749762`, texture `rbxassetid://103764532006338`, published `129398280750007`.
- **Screenshot:** from behind, a hot-pink box with a glass front window showing coloured prizes (green, orange, blue), a cyan side and a tiny claw. Reads as a claw-machine backpack. Attachment turned 180 degrees so the glass faces out.
- **Catalog entry:**
  `add({ id = "ClawPack", name = "Claw Pack", kind = "Back", rarity = "Rare", model = "ClawPack" })`

### Scoopus (Pet, Epic, 2,500 tris)
- **Prompt:** A cute octopus pet whose big round head is a scoop of lilac-purple ice cream with a pink strawberry drizzle, tiny rainbow sprinkles and a red cherry on top, with two large shiny eyes and a happy smile. Eight short chunky tentacles shaped like rolled tan waffle-cone pieces with purple tips, spread out as feet. (+ boilerplate)
- **Assets:** mesh `rbxassetid://127403459141740`, texture `rbxassetid://99901764122203`, published `109584457264523`.
- **Screenshot:** a purple scoop-head octopus with a red cherry, a smiling face and eight pink-and-cone tentacles. The most distinct silhouette in the set and the best Epic; purple accents as the rarity guide asks.
- **Catalog entry:**
  `add({ id = "Scoopus", name = "Scoopus", kind = "Pet", rarity = "Epic", model = "Scoopus" })`

### NeonWizardHat (Hat, Epic, 2,484 tris)
- **Prompt:** A floppy wizard hat in deep indigo-blue scattered with glowing cyan and hot-pink little pixel stars, a wide curved brim with a golden-yellow trim band and a crescent-moon buckle at the front, and a bent tip ending in a small round golden star. Flat underside. (+ boilerplate)
- **Assets:** mesh `rbxassetid://110843920847157`, texture `rbxassetid://106256449004924`, published `85704806676181`.
- **Screenshot:** a blue wizard hat with a gold band and buckle, a curled brim, small cyan and pink stars and a gold star on the bent tip. Reads well from the front; the tip curls.
- **Catalog entry:**
  `add({ id = "NeonWizardHat", name = "Neon Wizard Hat", kind = "Hat", rarity = "Epic", model = "NeonWizardHat" })`

Names are all 18 characters or fewer. Ids are stable PascalCase, unused in the current catalog. No real brand, character or franchise names (the cupcake, soda cap, token and claw machine are generic arcade and cafe objects).

Not made yet: `icon` for each item (a 512 x 512 reveal/Customize icon, see the `cosmetic-catalog` skill, step 6). The entries above leave `icon` out; add it when the items go live.

## Batch 2: floating pets with idle animation

12 cute pets that hover beside the player: 5 Common, 4 Rare, 2 Epic and 1 Legendary. Every prompt ended with the same style boilerplate as batch 1 and used `segmentation = none`. They were generated 3 at a time because 5 at once hit "Too Many Requests". Each follows the kawaii plush look the trend check asked for (big sparkly eyes, rosy cheeks, pastel colours). The donut and the UFO were re-rolled once because the first versions did not read.

| id | Name | Rarity | Tris | Size (studs) | Motion style, hover | Idle tricks |
| --- | --- | --- | --- | --- | --- | --- |
| `CloudPuff` | Cloud Puff | Common | 796 | 1.90 x 1.35 x 1.03 | Glide, hover 0.6 | Wiggle, Nod |
| `BalloonBuddy` | Balloon Buddy | Common | 800 | 1.60 x 1.62 x 1.05 | Float, hover 0.8 | Twirl, Hop |
| `PopcornBee` | Popcorn Bee | Common | 800 | 1.66 x 1.60 x 1.51 | Bounce, hover 0.4 | Hop, Wiggle |
| `BubblegumJelly` | Bubblegum Jelly | Common | 800 | 1.60 x 1.79 x 1.52 | Glide, hover 0.5 | Nuzzle, Wiggle |
| `DonutDrone` | Donut Drone | Common | 798 | 2.00 x 0.65 x 1.62 | Bounce, hover 0.4 | Twirl, Hop |
| `CandyUfo` | Candy UFO | Rare | 1,500 | 1.94 x 1.60 x 1.95 | Float, hover 0.5 | Twirl, Wiggle |
| `KiteKitty` | Kite Kitty | Rare | 1,476 | 1.80 x 2.03 x 0.58 | Glide, hover 0.8 | Nuzzle, Wiggle |
| `StarSprite` | Star Sprite | Rare | 1,498 | 1.93 x 1.79 x 1.20 | Bounce, hover 0.6 | Twirl, Nuzzle |
| `CosmicWhale` | Cosmic Whale | Rare | 1,500 | 1.60 x 1.14 x 1.60 | Glide, hover 0.5 | Nod, Nuzzle |
| `CabinetBot` | Cabinet Bot | Epic | 2,426 | 1.70 x 1.93 x 1.10 | Float, hover 0.5 | Wiggle, Hop |
| `StarBunny` | Star Bunny | Epic | 2,498 | 1.35 x 2.21 x 1.60 | Glide, hover 0.6 | Hop, Nuzzle |
| `PrizeBear` | Prize Bear | Legendary | 3,960 | 1.95 x 1.87 x 2.00 | Float, hover 0.6 | Nod, Nuzzle |

### CloudPuff (Pet, Common, 796 tris)
- **Prompt:** A cute fluffy white cloud plush pet floating in the air, with a sleepy smiling face, rosy pink cheeks, two tiny stubby cloud arms, and a small light-blue raindrop charm on its side. Kawaii plush toy style, pastel colours, big sparkly eyes. (+ boilerplate)
- **Assets:** mesh `rbxassetid://121694196972100`, texture `rbxassetid://97293260808640`, published `71066687763608`.
- **Screenshot:** A soft white cloud with a sleepy smile, pink cheeks and a blue raindrop; floats at shoulder height beside the avatar (tested on a real avatar in a playtest).
- **Catalog entry:**
  `add({ id = "CloudPuff", name = "Cloud Puff", kind = "Pet", rarity = "Common", model = "CloudPuff" })`

### BalloonBuddy (Pet, Common, 800 tris)
- **Prompt:** A cute round glossy red balloon pet floating in the air, with a happy smiling face, rosy pink cheeks, a small knotted tie at the bottom and a tiny yellow bow on top, and two small stubby arms. Kawaii plush toy style, pastel-bright colours, big sparkly eyes. (+ boilerplate)
- **Assets:** mesh `rbxassetid://77607136512550`, texture `rbxassetid://97361474455167`, published `79391264957591`.
- **Screenshot:** A glossy red heart-shaped balloon with a face, pink cheeks, little arms and a yellow bow. Very readable and cheerful.
- **Catalog entry:**
  `add({ id = "BalloonBuddy", name = "Balloon Buddy", kind = "Pet", rarity = "Common", model = "BalloonBuddy" })`

### PopcornBee (Pet, Common, 800 tris)
- **Prompt:** A cute chubby bee pet floating in the air, whose round body is a fluffy buttery popcorn kernel with yellow and soft brown stripes, two tiny cream-coloured wings, big round black sparkly eyes, rosy cheeks and a small smile. Kawaii plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://93322461242964`, texture `rbxassetid://133221211157195`, published `95232160898592`.
- **Screenshot:** A white popcorn puff on top of a yellow-and-red striped bee body with translucent cream wings. Cute and snack-themed.
- **Catalog entry:**
  `add({ id = "PopcornBee", name = "Popcorn Bee", kind = "Pet", rarity = "Common", model = "PopcornBee" })`

### BubblegumJelly (Pet, Common, 800 tris)
- **Prompt:** A cute small jellyfish plush pet floating in the air: a pastel bubblegum-pink dome head with white polka dots, big sparkly eyes, rosy cheeks, a tiny smile, and four short curly pink tentacles hanging below. Kawaii plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://136953518528520`, texture `rbxassetid://101553383640802`, published `98742360389843`.
- **Screenshot:** A pink polka-dot dome with two big eyes and curling pink tentacles. Clear silhouette; the tentacles are a little spiky up close.
- **Catalog entry:**
  `add({ id = "BubblegumJelly", name = "Bubblegum Jelly", kind = "Pet", rarity = "Common", model = "BubblegumJelly" })`

### DonutDrone (Pet, Common, 798 tris)
- **Prompt:** A cute ring-shaped donut pet floating in the air, clearly a donut with a big round hole through the middle: pink strawberry frosting with rainbow sprinkles on a golden-brown dough ring, a happy smiling face with big sparkly eyes and rosy cheeks on the front, and two tiny mint-green propeller blades on little stubs at the sides. Kawaii plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://97088392657741`, texture `rbxassetid://138894104234399`, published `112320019484865`.
- **Screenshot:** Re-rolled once (the first version was a pastel bun that did not read as a donut). Now a clear pink-frosted donut ring with sprinkles, a tiny face and two mint propeller blades. Flat and wide.
- **Catalog entry:**
  `add({ id = "DonutDrone", name = "Donut Drone", kind = "Pet", rarity = "Common", model = "DonutDrone" })`

### CandyUfo (Pet, Rare, 1,500 tris)
- **Prompt:** A cute tiny flying saucer pet in pastel silver and pink, with a clear bright light-cyan glass dome on top through which a smiling little lime-green alien blob with two big sparkly black eyes and a tiny antenna is clearly visible, a ring of round painted lights in pink, yellow and cyan around the rim, and a short rounded base. Kawaii toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://77549359937374`, texture `rbxassetid://128534018977593`, published `110946412895751`.
- **Screenshot:** Re-rolled once; it was named Snack UFO until the re-roll. A pink saucer with a mint dome, a ring of pastel lights and three little legs. The alien inside did not come through, so it is a friendly pastel saucer, hence the name Candy UFO.
- **Catalog entry:**
  `add({ id = "CandyUfo", name = "Candy UFO", kind = "Pet", rarity = "Rare", model = "CandyUfo" })`

### KiteKitty (Pet, Rare, 1,476 tris)
- **Prompt:** A cute cat-faced diamond kite plush pet floating in the air: a lilac and teal diamond-shaped body with a smiling cat face, two pointed ears, big sparkly eyes, rosy pink cheeks, whiskers, and a short ribbon tail with three small pink bows. Kawaii plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://103566858572893`, texture `rbxassetid://129524763289330`, published `77401198869890`.
- **Screenshot:** A lilac and teal diamond kite with a cat face, whiskers and a pink bow tail. One of the best: unmistakable silhouette.
- **Catalog entry:**
  `add({ id = "KiteKitty", name = "Kite Kitty", kind = "Pet", rarity = "Rare", model = "KiteKitty" })`

### StarSprite (Pet, Rare, 1,498 tris)
- **Prompt:** A cute tiny fairy sprite pet floating in the air: a big round head with two pastel pink hair buns, large sparkly eyes, rosy cheeks, a small round body in a soft star-shaped yellow dress, two pretty pink and cyan butterfly wings, and a tiny golden star wand in one hand. Kawaii chibi plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://106577066729587`, texture `rbxassetid://114849989682094`, published `90349113432820`.
- **Screenshot:** A chibi fairy with pink hair buns, a yellow dress, pink-and-cyan wings and a star wand. Very cute.
- **Catalog entry:**
  `add({ id = "StarSprite", name = "Star Sprite", kind = "Pet", rarity = "Rare", model = "StarSprite" })`

### CosmicWhale (Pet, Rare, 1,500 tris)
- **Prompt:** A cute baby whale plush pet floating in the air: a round lilac and deep navy body with a starry night pattern of tiny golden stars, a pastel pink belly, big shiny eyes, rosy cheeks, a happy smile, small round fins and a curled tail fluke. Kawaii plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://85448826720480`, texture `rbxassetid://76670385357500`, published `105784259498265`.
- **Screenshot:** A small plum-and-navy whale with a pink belly and a smile. The smallest of the Rares; the star pattern is faint.
- **Catalog entry:**
  `add({ id = "CosmicWhale", name = "Cosmic Whale", kind = "Pet", rarity = "Rare", model = "CosmicWhale" })`

### CabinetBot (Pet, Epic, 2,426 tris)
- **Prompt:** A cute little arcade cabinet robot pet hovering in the air: a chunky pastel purple mini arcade cabinet body with a round smiling pixel-style face on its glowing cyan screen, big sparkly pixel eyes and pink cheeks, a small red joystick antenna on top, two round yellow button hands, a tiny coin slot, and a small round hover pad underneath. Kawaii plush toy style, pastel colours, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://86431571715607`, texture `rbxassetid://72994429613969`, published `85582266031033`.
- **Screenshot:** Added after the market-researcher run (it replaces Aurora Jelly). A purple mini arcade cabinet with a smiling cyan screen face, a red joystick antenna, bear-like ears and little hands. Arcade-native, with the purple accents an Epic should have.
- **Catalog entry:**
  `add({ id = "CabinetBot", name = "Cabinet Bot", kind = "Pet", rarity = "Epic", model = "CabinetBot" })`

### StarBunny (Pet, Epic, 2,498 tris)
- **Prompt:** A cute plush moon bunny pet floating in the air: soft lavender fur, long floppy ears shaped like glowing crescent moons with pink insides, a cream belly, big sparkly eyes, rosy cheeks, a happy smile, tiny paws holding a small golden star, and a fluffy cloud-shaped tail. Kawaii plush toy style, pastel colours, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://126072636297792`, texture `rbxassetid://72822872123382`, published `99252407832069`.
- **Screenshot:** Planned as Moon Bunny; renamed because the ears came out as ordinary long ears. A lavender plush bunny with pink inner ears, a cream belly and a golden star in its paws. A distinct tall silhouette.
- **Catalog entry:**
  `add({ id = "StarBunny", name = "Star Bunny", kind = "Pet", rarity = "Epic", model = "StarBunny" })`

### PrizeBear (Pet, Legendary, 3,960 tris)
- **Prompt:** A cute plush teddy bear prize-mascot pet floating on a small fluffy cream cloud cushion: soft honey-caramel fur, a small shiny golden crown, a golden bow tie, a golden star medal on a red ribbon around its neck, big sparkly eyes, rosy cheeks, a big happy smile, tiny paws holding a large shiny golden prize ticket, and a few little golden stars around it. Showpiece look with gold accents. Kawaii plush toy style, pastel colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://137470951596055`, texture `rbxassetid://80556815216860`, published `121658295468211`.
- **Screenshot:** Replaces the planned Ember Phoenix (see the trend check). A honey-coloured teddy on a cream cloud with a gold crown, bow tie and star medal, holding a golden ticket. A showpiece with gold accents and a different shape from the Arcade Dragon.
- **Catalog entry:**
  `add({ id = "PrizeBear", name = "Prize Bear", kind = "Pet", rarity = "Legendary", model = "PrizeBear" })`

### Trend check (market-researcher run, 2026-11-01)
Daniel asked that every new pet follows current trends and that the market researcher is involved. `docs/trends.md` had no pet guidance, so the `market-researcher` agent did a focused run and added nine trend rows, a "Cosmetics and pets" block and policy notes (see that file). **The evidence is thin:** almost every pet source is L-rated (fan wikis, trackers, SEO pages) and the Adopt Me wiki page failed to load, so these are hypotheses to check against equip rates, not facts. What it said about this batch:
- **Kept as planned:** Cloud Puff, Balloon Buddy, Popcorn Bee, Bubblegum Jelly, Donut Drone (with a face), the UFO (friendly, no abduction beam), Kite Kitty (cats are the most repeated cute animal in 2026 pet releases, L), Star Sprite, Cosmic Whale and the bunny.
- **Swapped:** Aurora Jelly (it repeated Bubblegum Jelly's silhouette, Epic needs a distinct one, and five of the 12 were sky or space) became **Cabinet Bot**, an arcade-native Epic.
- **Changed:** the Legendary Ember Phoenix chick would have put two winged fire creatures among the four Legendaries, next to the Arcade Dragon. It became **Prize Bear**, a different shape. The phoenix chick is held for a later drop; it would be named "Ember Phoenix" because "Ember Phoenix Chick" is 19 characters.
- **Themes to favour:** arcade, snack and café first, then cosy animals and dessert-animal hybrids, sky and space sparingly. **Avoid:** meme or franchise characters, real brands, creepy-cute pets, slot or casino imagery, anything that rates players' looks.
- **Policy (H):** the paid-random-items page was updated 2026-10-30: pity systems and merge mechanics count as probability modifiers and must be shown numerically, and pet eggs are a named example. We have no pity and no merge. Rejected for this game: merge, mutation or ageing variants, trading, "retired pets rise in value" framing, hatching UI.

### Pet motion (idle animation)
The pets are single static meshes, so they are animated by code and not by keyframes (animation assets would have to be published by Daniel to the group). The system works for every pet, including the four already in the catalog.
- `src/shared/PetMotion.luau` (pure; 178 Lune checks in `tests/specs/petmotion.spec.luau`) computes the pose. `src/client/PetAnimator.client.luau` feeds it the player's velocity each frame and moves the pet's anchor. The player's client owns the pet's physics, so everyone sees the movement and each client animates only its own pet. Tunables are in `Config.PetMotion`.
- **Always on:** a bob and sway, a lazy drift for Glide pets, leaning nose-down and trailing behind when the player runs, rolling to the side when they strafe, and a springy hop when they jump.
- **Idle tricks:** once the player has stood still for 3 to 6 seconds, the pet plays a short cute trick and then waits again. The tricks are Wiggle (a happy shake), Twirl (a full spin with a little lift), Hop (two quick hops), Nod (a "yes" nod) and Nuzzle (it floats over to the player and back). Each pet has two (see the table), so every pet has an idle animation of its own. A trick never starts while the player is moving, and each one ends back at rest.
- **Styles:** Float (slow bob), Bounce (quicker and hoppier) and Glide (a lazy drift for jellies, clouds and kites).
- **How a model picks them:** attributes on the Model: `PetStyle`, `PetHover` (extra height in studs) and `PetTricks` (a comma list). They are already set on the candidates. A model without attributes gets the Float style and that style's tricks.
- **Checked in a playtest** with a candidate pet in the pet slot (Cloud Puff, then Prize Bear), read from the server: the idle bob and drift match the config (a y range of 0.54 for the Glide bob of 0.3, and an x and z drift of 0.4); a nod reached 0.23 rad of the 0.3 commanded, after raising the pet's orientation responsiveness from 12 to 45 (before that, tricks were damped to about a third); the Prize Bear's nuzzle moved it from x = 3.0 to 1.74 (toward the player) every 5 to 10 seconds; running at 16 studs/s leaned the pet 0.195 rad nose-down; and a jump kicked a hop. A screenshot showed the Cloud Puff floating at shoulder height beside the avatar. **Not verified:** how it looks to a second player over a real network, and on phones.
- **Reduced motion:** there is no setting for it yet. The motion is small (a bob under 0.4 studs, tricks under 2.5 seconds). If the Select review wants one, `Config.PetMotion.TrickEvery` and the style amplitudes are the knobs.

## Batch 3: bolder pets

Daniel's feedback on batch 2: the pets were very cute but cutesy and girly, and the game needs pets that boys will want too. These 10 pets are bolder, sportier and techier: saturated colours instead of pastel, confident looks, hover boards, visors, armour plates and gold. They sit beside the cute ones and do not replace them. 4 Common, 3 Rare, 2 Epic and 1 Legendary. Same generation method as batch 2 (`generate_mesh`, `segmentation = none`, prompts with colours in them, 3 at a time) and the same pet motion system, with two new bolder idle tricks. Prompts ended with the same style boilerplate as batch 1, but with "Bold saturated colours, cool confident expression" in place of the kawaii and pastel wording. In player-facing text these are never called "boys' pets": the brief was "bold, cool, sporty" for the artists only.

| id | Name | Rarity | Tris | Size (studs) | Motion style, hover | Idle tricks |
| --- | --- | --- | --- | --- | --- | --- |
| `SprintPup` | Sprint Pup | Common | 800 | 1.36 x 1.70 x 1.38 | Bounce, hover 0.3 | Flip, Hop |
| `HoverRex` | Hover Rex | Common | 800 | 1.50 x 1.75 x 1.83 | Bounce, hover 0.3 | Hop, Flip |
| `RivetBot` | Rivet Bot | Common | 800 | 1.39 x 1.90 x 1.39 | Float, hover 0.5 | Nod, Orbit |
| `HoverRacer` | Hover Racer | Common | 800 | 1.44 x 1.10 x 1.94 | Float, hover 0.5 | Orbit, Wiggle |
| `ShadesShark` | Shades Shark | Rare | 1,500 | 1.34 x 1.70 x 1.60 | Glide, hover 0.5 | Nod, Orbit |
| `PulseWolf` | Pulse Wolf | Rare | 1,498 | 1.29 x 1.70 x 1.93 | Bounce, hover 0.5 | Hop, Nod |
| `GamerGorilla` | Gamer Gorilla | Rare | 1,550 (two parts, 50 over budget, accepted) | 1.31 x 1.70 x 1.26 | Bounce, hover 0.4 | Hop, Wiggle |
| `MechRaptor` | Mech Raptor | Epic | 2,492 | 1.08 x 1.80 x 2.50 | Float, hover 0.5 | Flip, Orbit |
| `VoltEagle` | Volt Eagle | Epic | 2,490 | 2.11 x 1.60 x 1.33 | Glide, hover 0.8 | Orbit, Twirl |
| `TrophyTitan` | Trophy Titan | Legendary | 3,750 | 1.82 x 2.24 x 1.70 | Float, hover 0.6 | Nod, Twirl |

### SprintPup (Pet, Common, 800 tris)
- **Prompt:** A cool sporty bulldog pup pet riding a small hovering skateboard: a chunky tan and white bulldog with a confident grin, a red racing headband, a small silver spiked-stud collar, big round dark eyes, floppy ears, standing on a short black skateboard deck with glowing cyan underside lights. Bold saturated colours, cool confident expression. (+ boilerplate)
- **Assets:** mesh `rbxassetid://122454063355207`, texture `rbxassetid://125540478614337`, published `121807824981394`.
- **Screenshot:** A tan-and-white bulldog in a red headband and studded collar, riding a black hover board with cyan lights. Reads as sporty and tough but friendly. The board is slightly wide and black.
- **Catalog entry:**
  `add({ id = "SprintPup", name = "Sprint Pup", kind = "Pet", rarity = "Common", model = "SprintPup" })`

### HoverRex (Pet, Common, 800 tris)
- **Prompt:** A cool baby T-rex pet riding a small hovering hoverboard: a chunky bright green dinosaur with orange stripes down its back, a big confident toothy grin with rounded friendly teeth, big round yellow eyes, tiny arms, a thick tail, standing on a flat orange hoverboard with glowing cyan edges. Bold saturated colours, cool confident expression. (+ boilerplate)
- **Assets:** mesh `rbxassetid://76693803019512`, texture `rbxassetid://138517687007105`, published `103259909268943`.
- **Screenshot:** Planned as Pocket Rex; renamed on the researcher's advice ("Pocket" echoes a monster-catching franchise). A bright green baby T-rex with a wide grin on an orange hoverboard. The grin shows rounded teeth; the researcher preferred no teeth, so re-roll it if that matters.
- **Catalog entry:**
  `add({ id = "HoverRex", name = "Hover Rex", kind = "Pet", rarity = "Common", model = "HoverRex" })`

### RivetBot (Pet, Common, 800 tris)
- **Prompt:** A chunky boxy little robot pet hovering in the air: a rounded cobalt-blue metal body with white panels, a wide glowing orange visor with two round eyes, a small antenna with a yellow ball on top, thick stubby arms with round hands, a round hover pad glowing cyan underneath, and a bold number-free yellow stripe across the chest. Cool friendly look, bold saturated colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://137172156486438`, texture `rbxassetid://140024761790514`, published `85245671081485`.
- **Screenshot:** A cobalt-blue boxy robot with an orange visor, an antenna and a blue hover pad. Friendly and bold; the first of three robots in the set.
- **Catalog entry:**
  `add({ id = "RivetBot", name = "Rivet Bot", kind = "Pet", rarity = "Common", model = "RivetBot" })`

### HoverRacer (Pet, Common, 800 tris)
- **Prompt:** A cool little hover car pet floating in the air: a chunky rounded racing coupe in glossy bright red with two white racing stripes, a dark tinted bubble windshield, four fat black hover discs with glowing cyan rims instead of wheels, a small rear spoiler, and yellow headlights. No people, no logos, no letters or numbers. Bold saturated colours, cool look. (+ boilerplate)
- **Assets:** mesh `rbxassetid://91426575328837`, texture `rbxassetid://117153716136680`, published `88685372279604`.
- **Screenshot:** A glossy red toy race car with white stripes, a spoiler and cyan-rimmed hover wheels; no logos or people. It has no face. The researcher noted there is no evidence yet that vehicle pets sell, so treat it as a test: if it is equipped less than the others, add no more vehicles.
- **Catalog entry:**
  `add({ id = "HoverRacer", name = "Hover Racer", kind = "Pet", rarity = "Common", model = "HoverRacer" })`

### ShadesShark (Pet, Rare, 1,500 tris)
- **Prompt:** A cool little shark pet floating in the air: a chunky steel-blue shark with a white belly, a big confident grin with rounded friendly teeth, black sunglasses with orange lenses, a tall rounded dorsal fin, a thick gold chain necklace, small side fins and a strong tail fin. Bold saturated colours, cool confident look. (+ boilerplate)
- **Assets:** mesh `rbxassetid://94339885790312`, texture `rbxassetid://108199360394859`, published `127498091120628`.
- **Screenshot:** A steel-blue shark with orange-lens sunglasses, a gold chain and a tall dorsal fin, grinning. The sunglasses are the clear hero feature. Clear silhouette.
- **Catalog entry:**
  `add({ id = "ShadesShark", name = "Shades Shark", kind = "Pet", rarity = "Rare", model = "ShadesShark" })`

### PulseWolf (Pet, Rare, 1,498 tris), re-rolled without a hover base
- **Prompt:** A sleek young wolf pup pet bounding through the air in a leaping pose with its paws tucked, no base, nothing under it: dark charcoal-blue fur with bright glowing cyan stripes along its back and tail, pointed ears, bright cyan eyes, a confident closed-mouth smirk with no teeth or fangs, a fluffy chest, and a long fluffy tail streaming behind. Cool, bold look, friendly not scary. (+ boilerplate)
- **Assets:** mesh `rbxassetid://124904735689450`, texture `rbxassetid://79175139611388`, published `78904957398724`. (First version in `ArtDrafts.CosmeticBatch1Raw.Replaced`: mesh `108749243999678`.) Planned as Neon Wolf; renamed because "Neon" is a variant tier in the biggest pet game.
- **Screenshot:** a blue wolf pup trotting with pointed ears, cyan eyes and pale blue fur tufts, a closed smile and no fangs, with no base. Lighter and a little cuter than the first version; the cyan stripes are faint.
- **Catalog entry:**
  `add({ id = "PulseWolf", name = "Pulse Wolf", kind = "Pet", rarity = "Rare", model = "PulseWolf" })`

### GamerGorilla (Pet, Rare, 1,550 tris), re-rolled five times; two parts
- **History:** (1) on a hover disc, holding the controller with its buttons facing the viewer; (2) crouched, no base, controller buttons still facing out; (3) cheering with the controller overhead and a chest-hold option with a red controller, neither picked. Daniel liked the crouched one (2) best but asked that it hold the red controller from the chest-hold option, with the controller facing the gorilla "like it's playing a video game", and noticed it had a tail or two things sticking out behind (two blue spikes at the back of its feet) and that the first composition looked like it was handing the controller to someone else (the controller was turned the wrong way round).
- **What was tried to reuse the exact controller:** `segment_mesh` on the crouched gorilla and on the red-controller gorilla. It cut the controller out as a thin hollow shell with only the outer surface (no back side), so it cannot be turned to face the gorilla. So the exact mesh from that option cannot be used.
- **Final build:** a new gorilla generated empty-handed with its hands clasped at the belly, a smooth rounded back and no tail (from behind it shows only the tips of two feet; the first versions had blue spikes there), plus a separate controller mesh, a red-and-black toy gamepad (200 tris, about 0.8 studs wide) held in front of the belly. The controller is turned so its bumper edge points away from the gorilla and its buttons face the gorilla's face, tilted up 55 degrees; from the front the viewer sees the back of the controller, as if the gorilla is playing a game. The two parts are welded; the gorilla body is the PrimaryPart.
- **Prompts:** gorilla: A cool chunky gorilla pet floating in mid-air, sitting hunched forward with its legs folded forward under its belly so the feet are in front and nothing is behind it, both big hands held together at belly height palms up and empty, head tilted down to look at its hands: a big rounded dark grey-blue gorilla with a lighter blue face and chest, a red and black gaming headset with a boom microphone, a confident closed-mouth grin. Perfectly smooth rounded back and bottom, no tail, no bumps or spikes behind. Friendly not scary, bold saturated colours. No base, nothing under it, no objects in its hands. (+ boilerplate). Controller (the one used, the sixth try): A bold, simple, flat-shaded video game controller in solid red and solid black: a red rounded body and two long black handle grips curving down, a black centre panel, two black thumbsticks, a small black direction pad, four tiny round coloured buttons, and two black bumpers. Poster-like clean flat colours only, nothing busy or noisy anywhere, the back and underside are plain red with black grips. Lying flat with its top face pointing up. No logos, no letters, no numbers, no cable. Stylised cartoon game asset, clean flat painted texture, chunky rounded proportions, single object, centred, no base, no background (maxTriangles 200).
- **Controller colour history:** the first controllers (a prompt for plain red, crimson, fire-engine or stop-sign red) came out pink or rose; a two-tone tomato-red-and-black prompt gave a true red, but its texture was patchy on the underside, with random black, teal and light patches, which is what the viewer sees from the front (Daniel: "sporadic and nonsense"). A hand-built version from 14 plain parts was too blocky ("way too blocky"). The sixth try asked for "poster-like clean flat colours only" and "the back and underside plain red with black grips", and gave a clean red body with black grips. Two 150-triangle repeats of the same prompt were pinker and messier, so the 200-triangle one was kept. The earlier controllers are in `ArtDrafts.CosmeticBatch1Raw.Replaced` and `CosmeticBatch1Raw`.
- **Assets:** gorilla mesh `rbxassetid://99826519298487`, texture `rbxassetid://74833624660395`, published `88886320285226` (1,350 tris). Controller mesh `rbxassetid://120654336753963`, texture `rbxassetid://86327620541177`, published `134458049629025` (200 tris). **The total is 1,550 triangles, 50 over the Rare budget of 1,500** (the controller could not be made cleanly at 150). Daniel accepted the 50-triangle overshoot. Playtested as a following pet on 2026-11-01: the controller stays welded to the body (0 drift), it follows at 3.4 to 4.4 studs while running, and the Hop and Wiggle tricks play. Earlier versions in `ArtDrafts.CosmeticBatch1Raw.Replaced` (`GamerGorilla_v1` to `_v3`).
- **Screenshot:** a dark blue gorilla in a red headset, hunched over, looking down at a red game controller held in front of its belly with the buttons toward its face; from behind a smooth round back. The controller is a clean, strong red with black grip ends, matching the headset, with no patchy colours. From the front the viewer sees its back, held across the belly with the buttons toward the gorilla's face.
- **Catalog entry:**
  `add({ id = "GamerGorilla", name = "Gamer Gorilla", kind = "Pet", rarity = "Rare", model = "GamerGorilla" })`

### MechRaptor (Pet, Epic, 2,492 tris), re-rolled without a hover base
- **Prompt:** A cool robot raptor dinosaur pet flying through the air with two small rocket thrusters on its back, no base, nothing under it: a sleek chunky raptor made of glossy deep purple metal plating with bright cyan glowing joints and big round cyan eyes, a long curved tail with a cyan tip, small hands, strong legs tucked up, and a confident closed-mouth smile with no teeth. Friendly not scary, purple accents, bold saturated colours. (+ boilerplate)
- **Assets:** mesh `rbxassetid://132473177712744`, texture `rbxassetid://93747264237173`, published `125253498519604`. (First version: mesh `135555972081822`.)
- **Screenshot:** a purple robot raptor walking on four-toed legs with a white chest plate, cyan eyes and a cyan-tipped spike on its tail, with a closed smile and no teeth, and no base. Upright and distinct from Hover Rex.
- **Catalog entry:**
  `add({ id = "MechRaptor", name = "Mech Raptor", kind = "Pet", rarity = "Epic", model = "MechRaptor" })`

### VoltEagle (Pet, Epic, 2,490 tris)
- **Prompt:** A sporty young eagle pet soaring with wings spread wide: royal purple and deep blue feathers, a white head with a bold yellow beak, fierce-friendly bright eyes with a confident look, bright yellow lightning bolt markings on its wings and chest, strong yellow talons tucked up, and a fanned tail with a yellow bolt tip. Bold saturated colours, purple accents. (+ boilerplate)
- **Assets:** mesh `rbxassetid://83727448809530`, texture `rbxassetid://123537338821128`, published `102699678820124`.
- **Screenshot:** Planned as Thunder Eagle; renamed because "Thunder" is a real sports team name. A royal-blue eagle with a white head, a yellow beak, gold wing markings and spread wings. The widest silhouette in the set; the talons are tucked.
- **Catalog entry:**
  `add({ id = "VoltEagle", name = "Volt Eagle", kind = "Pet", rarity = "Epic", model = "VoltEagle" })`

### TrophyTitan (Pet, Legendary, 3,750 tris)
- **Prompt:** A golden trophy-shaped robot guardian pet hovering in the air: a chunky shiny gold trophy cup as its body with two big curved cup handles as arms ending in round fists, a glowing electric-blue core in its chest, a small visor face with two bright blue eyes under a golden crest, a star on its forehead, a sturdy gold base like boots with a glowing blue hover ring, and small blue energy details. Showpiece look, gold and blue, confident champion pose, friendly not scary, no letters or numbers. (+ boilerplate)
- **Assets:** mesh `rbxassetid://128573748677535`, texture `rbxassetid://126783250519266`, published `107878002259294`.
- **Screenshot:** A gold trophy-cup robot with a blue visor and a blue hover ring, handles as arms with round fists. A showpiece with gold accents and a silhouette unlike the Arcade Dragon or Prize Bear. Not called "Champion" and not tied to the tournament trophy art, so that a pet won by luck never reads as proof of skill.
- **Catalog entry:**
  `add({ id = "TrophyTitan", name = "Trophy Titan", kind = "Pet", rarity = "Legendary", model = "TrophyTitan" })`

### Trend check for the bolder pets (market-researcher run, 2026-11-01)
The `market-researcher` agent did a second focused run and extended `docs/trends.md` (three trend rows, a bold-pets block with a keep / swap / drop table, more agent guidance, open questions 8 to 10). **The evidence is weak:** the only measured source is a Roy Morgan survey of Australian Roblox players aged 6 to 13 (M) that is about game genres and not pets (boys favour action, fighting and shooter genres far more than girls; girls favour fashion, music and party), plus two developer posts (M, summary) showing big pet games shipping non-cute animals beside cute ones (a dinosaur, an eagle, tigers). It found nothing on robot, mech, vehicle, sports or gaming pets, so those are tests, not trends. All 10 were kept, with these changes, all applied:
- **Renames:** Pocket Rex to Hover Rex ("Pocket" echoes a monster-catching franchise), Neon Wolf to Pulse Wolf ("Neon" is a variant tier in the largest pet game), Thunder Eagle to Volt Eagle ("Thunder" is a sports team name).
- **Conditions:** Mech Raptor must look different from Hover Rex (it does: upright, airborne, no board); Trophy Titan must not be called "Champion" or tied to the tournament trophy art; no cannons or armed poses (none).
- **Teeth:** it prefers closed mouths and no teeth. After the re-roll the Mech Raptor, Pulse Wolf and Gamer Gorilla have closed mouths. Hover Rex and Shades Shark still show a rounded-teeth grin; re-roll them if that matters for the Mild label.
- **Theme counts:** keep no more than 3 of 10 on one theme. This batch has 3 robots (Rivet Bot, Mech Raptor, Trophy Titan) and 2 dinosaurs (Hover Rex, Mech Raptor). The first version put 7 of the 10 on a hover board, disc, pad or ring (over the researcher's limit of 3). Pulse Wolf, Gamer Gorilla and Mech Raptor were re-rolled without a base at Daniel's request, so now **4 of 10 have one** (Sprint Pup, Hover Rex, Rivet Bot, Trophy Titan), one over the limit; the other six float through their pose and the pet motion. The next batch should use other themes: arcade-native creatures (joystick, pixel, claw machine), gentle-tough animals (rhino, bear, tiger, orca, plant-eating dinosaurs), sports gear with no team colours, and space and rocket pets.
- **Avoid:** werewolves, demons, skulls, spikes, visible fangs or claws, angry brows, glowing red eyes, military armour, cannons, "dark", "shadow" or "boss" names, "alpha" or "sigma" slang, real team names, logos or colours, real car or console shapes, flags, and any gendered wording or pink and blue tile coding.
- **Measuring taste without logging gender or age:** compare equip share by pet and by style group (cute vs bold) across all players over the first 4 weeks, and read the Hover Racer as the vehicle test.
- **Economy flag:** the pool would reach 47 items with 29 pets, and 3 of the 4 Legendaries would be pets, so a Legendary roll would land on a pet 3 times in 4. `economy-analyst` has to re-run before any of this ships, or the Legendary pets move to the day-35 drop.

### Two new idle tricks
The bolder pets use two new tricks next to the existing five (all in `Config.PetMotion.Tricks`, `PetMotion.luau` and the spec): **Flip** (a forward flip with a little lift) and **Orbit** (a quick lap around its spot, radius 0.9 studs). Checked in a playtest with the Hover Rex set to only Flip and Orbit: 14 trick moves in 40 seconds; the pitch went past 1.5 rad on every flip (the Euler pitch saturates at 1.57) and an orbit swung the pet 1.6 studs sideways and 0.7 back.


## Check before they go live
- **Economy:** with all three batches the pool would grow from 15 items to 47, and 29 of the 47 would be pets (4 in the catalog now, 3 in batch 1, 12 in batch 2, 10 in batch 3). The wheels pick a rarity first and then an item uniformly within it, so more items change variety and not the odds. Against the planned 40 (16 / 12 / 8 / 4) the pool would be Common 20 (6 now + 5 + 5 + 4), Rare 14 (4 + 3 + 4 + 3), Epic 9 (3 + 2 + 2 + 2) and Legendary 4 (2 + 1 + 1), over the plan in every tier except Legendary. Pets would be about 60 percent of the pool, and 3 of the 4 Legendaries would be pets (a Legendary roll lands on a pet 3 times in 4). Run `economy-analyst` before registering, and decide with Daniel whether to launch with all of them or hold some back for later drops (for example the Legendary pets for the day-35 drop). Open question 6 in `docs/trends.md` asks the same.
- **Generated-mesh ownership** (see "Why they are held back") applies to all 32 candidates.
- **Icons:** none are made yet.

## Build notes
- **Structure:** Pets are a `Model` with a PrimaryPart `Body` (the MeshPart). Hats and back items are an `Accessory` with one `Handle` MeshPart and a `HatAttachment` or `BodyBackAttachment`. `CollisionFidelity = Box`, `CanCollide`, `CanQuery`, `CanTouch` off, `Massless` on, not anchored. Each candidate carries attributes `Rarity`, `Tris`, `MeshId`, `TextureId`, `PublishedAssetId`.
- **Facing:** every generated mesh faces -Z at identity orientation (viewed head-on from -Z, faces and brims point at the camera), so pets and hats need no rotation. Back items attach on the handle's -Z face and show their +Z side from behind (as the existing ones do); `GiantToken` and `ClawPack` are built the other way round (straps on +Z), so their `BodyBackAttachment` sits on the +Z face and is turned 180 degrees.
- **Hat attachment height:** the bottom of the hat plus 7 percent of its height, so hats sit in the hair a little, like the Checkers Crown.
- **Sizes:** hats were generated wide (1.7 to 2.0) and shrink a little at wear time; the wear-scale rule scales hats to about 1.4 head widths wide and no taller than 1.5 head heights, back items up to 1.7 studs on the longest side.
- **Checked in a playtest:** every hat and back item on a default avatar (front and back view) and the three pets next to an avatar for scale. Nothing floats, clips through the head or hangs off the back.

## Why they are held back
Every generated mesh is owned by Daniel's user account (10596657806), while the place belongs to the group Aether Sim Studio. Nobody has verified that other players can load a user-owned private mesh in a group-owned experience. Until the private-publish test with a second non-admin account passes, these stay out of the live catalog. If other players see nothing, re-upload the meshes under the group or grant the group permission, then register the items.

To go live after that: copy `ServerStorage.CosmeticCandidates.<id>` into `ReplicatedStorage.Assets.Cosmetics`, paste the entries into `Catalog.luau` under the wave heading, make the icons, and run `dev:Invoke("cosmetics")` (asset contract report). Note: `scripts/check.sh` has a catalog spec; check that the rarity mix and wheel odds still hold (the pool grows from 15 to 25: Common 6 to 11, Rare 4 to 7, Epic 3 to 5, Legendary 2 stays 2).

## Rebuilding from ids
If the place is lost: insert a `MeshPart`, set `MeshId` and `TextureID` from the table, set its `Size` from the "Size at build" column, and rebuild the Accessory/Model as in "Build notes". Mesh and texture ids (with the generation's published-asset id where it was returned):

| id | MeshId | TextureID | Published asset |
| --- | --- | --- | --- |
| TicketMouse | 133641168267866 | 89305145860876 | not returned |
| CupcakeHat | 127109707637448 | 115933957557430 | 107489767886043 |
| FizzCap | 95894795539825 | 128233670246623 | 70821397323893 |
| TicketRollPack | 121024332885377 | 101191944405074 | 92966233875297 |
| GiantToken | 87942061266309 | 120306670754567 | 111510301046537 |
| PinballHedgehog | 129783815367075 | 80968206653555 | 102104894671906 |
| NeonTopHat | 111795601342899 | 117079717869580 | 139231722048917 |
| ClawPack | 93442576749762 | 103764532006338 | 129398280750007 |
| Scoopus | 127403459141740 | 99901764122203 | 109584457264523 |
| NeonWizardHat | 110843920847157 | 106256449004924 | 85704806676181 |
| CloudPuff | 121694196972100 | 97293260808640 | 71066687763608 |
| BalloonBuddy | 77607136512550 | 97361474455167 | 79391264957591 |
| PopcornBee | 93322461242964 | 133221211157195 | 95232160898592 |
| BubblegumJelly | 136953518528520 | 101553383640802 | 98742360389843 |
| DonutDrone | 97088392657741 | 138894104234399 | 112320019484865 |
| CandyUfo | 77549359937374 | 128534018977593 | 110946412895751 |
| KiteKitty | 103566858572893 | 129524763289330 | 77401198869890 |
| StarSprite | 106577066729587 | 114849989682094 | 90349113432820 |
| CosmicWhale | 85448826720480 | 76670385357500 | 105784259498265 |
| CabinetBot | 86431571715607 | 72994429613969 | 85582266031033 |
| StarBunny | 126072636297792 | 72822872123382 | 99252407832069 |
| PrizeBear | 137470951596055 | 80556815216860 | 121658295468211 |
| SprintPup | 122454063355207 | 125540478614337 | 121807824981394 |
| HoverRex | 76693803019512 | 138517687007105 | 103259909268943 |
| RivetBot | 137172156486438 | 140024761790514 | 85245671081485 |
| HoverRacer | 91426575328837 | 117153716136680 | 88685372279604 |
| ShadesShark | 94339885790312 | 108199360394859 | 127498091120628 |
| PulseWolf | 124904735689450 | 79175139611388 | 78904957398724 |
| GamerGorilla (body) | 99826519298487 | 74833624660395 | 88886320285226 |
| GamerGorilla (controller) | 120654336753963 | 86327620541177 | 134458049629025 |
| MechRaptor | 132473177712744 | 93747264237173 | 125253498519604 |
| VoltEagle | 83727448809530 | 123537338821128 | 102699678820124 |
| TrophyTitan | 128573748677535 | 126783250519266 | 107878002259294 |

## Mog emote ideas (briefs only)
Text briefs, not animations: the animations must be made by Daniel and published to the group (Aether Sim Studio) so every player sees them. Each emote is a fixed-length clip (every player's clip is the same length), never mocking the other contestant, and skins one move slot (`MogMoves` families: `Aura` = Aura Farm, `Disrespect`, `Goofy`; an emote can also be the signature, which takes any family). Nothing here changes who wins.

| Name | Slot it skins | Look | Signature feel |
| --- | --- | --- | --- |
| Neon Moonglide | Aura (Aura Farm) | Arms folded, head tilted back; the character slides backward on tiptoe in a slow glide, then stops with one finger raised as if lit by a spotlight. | Smooth and cool; it should feel like the room dims around you. Slow ease-in, a hard stop, then a tiny head nod. |
| Jackpot Spin | Aura (Aura Farm) | A full-body spin like a slot reel that slows down, wobbles and locks with both hands out in "ta-da" jazz hands. | Anticipation, then a satisfying click. The spin starts fast and decelerates with an overshoot; a hold on the lock pose. |
| Token Flip | Disrespect | Flips an imaginary coin off the thumb, catches it behind the back, and slides it into a pocket with a smirk-free, shrugging "what can you do" gesture. | Playful sass, not an insult: confident, a little lazy. Snappy flip, a lazy catch, a slow shrug. |
| Noodle Arms | Goofy | Both arms go wobbly like cooked noodles, the character sways, and the arms tie themselves in a loose knot above the head. | Pure silliness; secondary motion on the arms with a long follow-through; ends with a bashful bow. |
| Claw Grab | Goofy (or signature) | Mimes a claw machine: one arm lowers like a claw, grabs at the air twice, misses, then triumphantly holds up an invisible plush prize and hugs it. | A small story in a few seconds: hope, a miss, a win; two quick grabs, then a big happy lift. |

A sixth, for the signature slot, if wanted: "Pretzel Pose", where the character twists into a pretzel-shaped pose with arms looped and a big grin, freezes for a beat, then untwists with a bounce.
