# Cosmetics batch 1 (candidates, not in the catalog)

Made on 2026-11-01 with Studio `generate_mesh` for the cosmetics pool: 10 items (5 Common, 3 Rare, 2 Epic), spread over pets, hats and back items. They are **not** in `src/shared/Catalog.luau` and **not** in `ReplicatedStorage.Assets.Cosmetics`. They live in `ServerStorage.CosmeticCandidates` in the "The Mog Arcade" place until the private-publish test shows generated meshes load for other players (see "Why they are held back"). The raw generations are in `ServerStorage.ArtDrafts.CosmeticBatch1Raw`.

**The place must be saved by Daniel to keep the candidates.** They only exist in the open Studio session. Claude cannot save or publish the place. The mesh and texture ids below survive anyway: every candidate can be rebuilt from them (see "Rebuilding from ids").

## The set

| id | Name | Kind | Rarity | Tris | Size at build (studs) | Worn/follow scale |
| --- | --- | --- | --- | --- | --- | --- |
| `TicketMouse` | Ticket Mouse | Pet | Common | 800 | 1.50 x 1.51 x 1.13 | pet, not scaled |
| `CupcakeHat` | Cupcake Hat | Hat | Common | 798 | 1.14 x 1.50 x 1.13 | x1.20 on a default avatar |
| `FizzCap` | Fizz Cap | Hat | Common | 800 | 1.23 x 1.10 x 1.74 | x0.96 |
| `TicketRollPack` | Ticket Roll Pack | Back | Common | 796 | 1.38 x 1.20 x 0.85 | x1.26 |
| `GiantToken` | Giant Token | Back | Common | 798 | 1.69 x 1.66 x 0.50 | x1.03 |
| `PinballHedgehog` | Pinball Hedgehog | Pet | Rare | 1,500 | 1.66 x 1.80 x 1.90 | pet, not scaled |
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

### FizzCap (Hat, Common, 800 tris)
- **Prompt:** A chunky baseball-style cap shaped like an oversized soda bottle cap: a round bright orange dome with a crimped silver ridged rim all the way around, and a short wide cyan brim at the front. (+ boilerplate)
- **Assets:** mesh `rbxassetid://137739707064348`, texture `rbxassetid://79057080946780`, published `91536445584945`.
- **Screenshot:** an orange dome cap with a cyan brim, the brim to the front. The crimped bottle-cap rim did not come through, so it reads as a bright two-tone baseball cap. Fine for a Common; the weakest match to its name.
- **Catalog entry:**
  `add({ id = "FizzCap", name = "Fizz Cap", kind = "Hat", rarity = "Common", model = "FizzCap" })`

### TicketRollPack (Back, Common, 796 tris)
- **Prompt:** A giant roll of red-and-white striped arcade tickets worn as a backpack: a fat horizontal cylinder of wound ticket paper in cream and red with a loose zigzag-torn strip hanging from the front, and two thick black shoulder straps on the flat back side. (+ boilerplate)
- **Assets:** mesh `rbxassetid://109991703829323`, texture `rbxassetid://94788004494864`, published `94522945559839`.
- **Screenshot:** from behind, a red-and-white striped drum on the shoulders with a black strap loop on top and a torn ticket strip at one side. It came out upright, not horizontal, so it reads more as a striped drum or tote than a ticket roll.
- **Catalog entry:**
  `add({ id = "TicketRollPack", name = "Ticket Roll Pack", kind = "Back", rarity = "Common", model = "TicketRollPack" })`

### GiantToken (Back, Common, 798 tris)
- **Prompt:** A giant arcade token coin carried on the back like a round shield: a thick golden-yellow disc with a raised rounded rim and a big embossed five-point star in the centre (no letters or numbers), a flat plain back side, and two thick black carrying straps on the back. (+ boilerplate)
- **Assets:** mesh `rbxassetid://87942061266309`, texture `rbxassetid://120306670754567`, published `111510301046537`.
- **Screenshot:** from behind, an orange-gold disc with a big star, held by black straps at the sides. Clear and bold. The straps were on the star's other face, so the attachment is turned 180 degrees (see "Build notes").
- **Catalog entry:**
  `add({ id = "GiantToken", name = "Giant Token", kind = "Back", rarity = "Common", model = "GiantToken" })`

### PinballHedgehog (Pet, Rare, 1,500 tris)
- **Prompt:** A chubby hedgehog pet for an arcade, whose spiky back is a glossy chrome-silver pinball dome studded with round red and cyan bumper discs and little yellow stars. Cream-coloured face with a small pink nose, two big shiny black eyes, small round ears, and four stubby orange feet. (+ boilerplate)
- **Assets:** mesh `rbxassetid://84125295032584`, texture `rbxassetid://77213071973049`, published `83572723386409`.
- **Screenshot:** a round cream hedgehog with a pink nose, brown spikes at the crown and a speckled, sprinkle-like back. The chrome pinball dome and bumpers did not come through; it reads as a cute hedgehog, not as a pinball. If the name matters, re-roll it or rename it (Sprinkle Hedgehog).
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
| FizzCap | 137739707064348 | 79057080946780 | 91536445584945 |
| TicketRollPack | 109991703829323 | 94788004494864 | 94522945559839 |
| GiantToken | 87942061266309 | 120306670754567 | 111510301046537 |
| PinballHedgehog | 84125295032584 | 77213071973049 | 83572723386409 |
| NeonTopHat | 111795601342899 | 117079717869580 | 139231722048917 |
| ClawPack | 93442576749762 | 103764532006338 | 129398280750007 |
| Scoopus | 127403459141740 | 99901764122203 | 109584457264523 |
| NeonWizardHat | 110843920847157 | 106256449004924 | 85704806676181 |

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
