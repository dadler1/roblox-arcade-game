# Game screen image assets (card games-ui-overhaul)

**Decision (Daniel, 2026-11-04): the game screens are made of real uploaded images, not only drawn rectangles and circles.** This reverses D10 ("icons drawn in code now, PNGs later"): the PNGs are wanted now. `DrawnIcons` stays for plain geometric glyphs (chevrons, flag, tick) on buttons; everything that is a *thing* in a game (pieces, fruit, snacks, bricks, bagels, the runner, frames, bezels, bulbs, burst shards) is a sprite.

Read with `docs/ui/arcade-game-style.md` (the look), `docs/venue-palette.md` (colours) and `docs/ui/games-ui-overhaul.md` (layout).

## How it is built

| Piece | File | What it does |
| --- | --- | --- |
| Art code | `scripts/art/stickerlib.py`, `sheet_common.py`, `sheet_boards.py`, `arcade_sprites.py`, `images_frames.py` | Pillow drawing at 4x, one style (below). `python scripts/art/make_sheets.py [sheet]` writes `art/games/<sheet>.png`, `img_<name>.png` and `manifest.json` (needs Pillow in a venv) |
| Art output | `art/games/*.png` | the sheets and frames that were uploaded, plus `*_preview.jpg` contact sheets |
| Ids | `art/games/ids.json` | every uploaded asset id and the owner note. The only place ids are written by hand |
| Generated data | `src/client/GameAssetData.luau` | `python scripts/art/gen_gameassets.py` turns manifest + ids into Luau (sheet ids, sprite rects, 9-slice rects). Do not edit by hand |
| Module | `src/client/GameAssets.luau` | `sprite(sheet, name)`, `image(name)`, `names()`; returns nil when an id is missing |
| Builders | `src/client/GameArt.luau` | `sprite`, `setSprite`, `nine`, `cabinet`, `railSkin`, `burst`, `scorePop`; a missing image becomes a Violet stand-in so a screen never breaks |

Screens never write an asset id. To change a picture: edit its drawing function, run `make_sheets.py`, upload the PNG (steps below), put the new id in `ids.json`, run `gen_gameassets.py`.

## The style (so every sheet matches)

Sticker style, drawn by `stickerlib.Sprite`: a **4.5 px Ink outline at 128 px** (scaled with the sprite), a thinner inner outline per part, a vertical gradient on every fill, a lit top edge, a shaded bottom edge and one soft gloss spot, palette tokens only (`VenuePalette` colours: Coral, Sun, Cyan, Lime, Purple, Orange, Pink, Magenta, Peach, Mint, Violet; Gold only for coins and crowns that mean tickets or kings). Corner radii are generous (about 30% of the width). Frames are untinted dark plastic (Carpet to Trim) with a Violet lit seam; the neon line is white and takes the game's identity colour through `ImageColor3`. Sprites are centred in their cell with the outline inside it; the sheet cell is 128 px, wide or tall sprites use their own rectangle.

## Ownership and licence

All art is original, drawn in code for this game (no real brands, no third-party art, no AI-generated imagery), so there is nothing to attribute. Uploaded with the Studio MCP `upload_image` on 2026-11-04. That tool cannot choose a group: the uploads are owned by Daniel's Roblox user (BiggestBoy20001, id 10596657806), not by the group Aether Sim Studio. All 15 load in Studio (`ContentProvider` status Success). Images are not permission-locked the way meshes are, and the same user-owned-asset case was already verified for the generated meshes (memory `generated-assets-owner-risk`), but nobody has yet seen them in a published version from a second account. To move them to the group (plain steps, about 5 minutes): open Roblox Studio on the place, View > Asset Manager > Images, click Bulk Import, choose the 15 files in `art/games/` (`common.png`, `boards.png`, `balls.png`, `snake.png`, `snacks.png`, `runner.png`, `racers.png`, `img_*.png`), and make sure the **Aether Sim Studio** group is the owner shown at the top of Asset Manager (switch with the person/group icon). Then give Claude the 15 new ids, which go into `art/games/ids.json`.

## Sheets and images

Sprite names are the keys of `GameAssets.sprite(sheet, name)`. Rects are in `GameAssetData.luau`.

| Sheet / image | Asset id | Sprites | Used by |
| --- | --- | --- | --- |
| `common` (1024x512) | 72216629016155 | star, timer, flame, bolt, swipe, crown, check, cross, chevLeft/Right/Up/Down, flag, bulbOn, bulbOff, spark, shardWhite/Coral/Sun/Cyan, puff, coin, heart, pipOn, pipOff, windArrow, threeMark, ringGlow, dot, confettiPink/Lime/Cyan | every game: pictograms, pips, burst shards, intro icons |
| `boards` (1024x384) | 110945403501377 | manRed, manDark, kingRed, kingDark, tileLight, tileDark, hintRing, holeEmpty, discRed, discBlue, stoneCoral/Sun/Cyan/Lime/Magenta/Purple, pebble* (small) | Checkers, Four in a Row, Mancala |
| `balls` (1024x512) | 90549997659254 | bagel, bagelSesame, paddleCoral/Cyan/Sun, ballCream, ballOrange, brickCoral/Orange/Sun/Lime/Cyan/Purple/Pink, brickMulti, brickWide, brickBoom, hoop, backboard | Bagel Tennis, Brick Buddies, Basket Toss |
| `snake` (1024x512) | 138363109003929 | head, bodyA, bodyB, tail, apple, orange, cherry, grape, starFruit, goldApple | Snake |
| `snacks` (1024x512) | 103857855342178 | donut, cookie, cupcake, pizza, icecream, donutGolden, bowling, mower | Snack Drop |
| `runner` (1024x512) | 102914676189769 | stand, run1, run2, jump, bonk, token1/2/3, crusher, droneBlue, droneRed, door, checkpoint, platform | Run and Escape |
| `racers` (1024x128) | 128537477709971 | carCoral/Cyan/Lime/Purple, pine, rock, kerbMagenta, kerbSun | Mountain Racers |
| `bezelPlastic` (96, slice 36) | 112099298772333 | the cabinet's dark plastic surround with an inner shadow | the Play frame, arcade games |
| `bezelNeon` (96, slice 36) | 101160110723051 | white neon line, tinted with the identity colour | the Play frame, arcade games |
| `woodBand` (96, slice 36) | 73372012059891 | cafe table wood surround with a lit lip | the Play frame, board games |
| `railSkin` (72, slice 24) | 127859502089786 | dark plastic side panel | phone side rails |
| `plate` (64x40, slice 16) | 97603080748624 | chunky HUD label plate, tinted | in-field labels |
| `pit` (64, slice 24) | 71993704857810 | a carved hole for Mancala pits and stores | Mancala |
| `backdropNight` (256x128) | 100695799976960 | Ink to Plum sky with stars and a skyline | far layer of arcade fields |
| `floorGrid` (128x64) | 114987893754720 | lit-edge floor grid | near layer of arcade fields |

### ART3 retro sheets (ticket arcade-retro-art, drawn 2026-11-05, approved by Daniel in chat the same day, uploaded and registered 2026-11-05)

Daniel reversed the sticker style on 2026-11-04 (R-0033): the arcade games are classic retro pixel art, the v9 mockup is the target. ART2 (`f47ed4e`) and its sheets are superseded; the older sticker sheets above stay in use until the new ids are wired, then are removed from the `GameAssets` mapping.

**Pixel rules.** 1 AP (art pixel) = 3 px; every sprite is drawn on the AP grid and saved with each AP baked to a 3 x 3 px block, so every size is a multiple of 3. Show them with `ResampleMode = Pixelated` and sizes that are multiples of 3 px. The palette is the 16 tokens of `docs/ui/arcade-retro-style.md` (Void, Night, Plum, Blue, Cyan, Lime, Sun, Orange, Red, Pink, Violet, Peach, Paper, Steel, Brown, Forest) plus mixes toward Void or Paper for shading and dim stage tiles; at most 3 hues per sprite. Slabs (keycaps, tabs, frames, cards) have a 1 AP Void outline, a lit top-left edge, a shaded bottom-right edge and a hard 1 AP shadow; object sprites are shaded by palette steps with their own Void pixels (eyes, holes, seams). Stage tiles are already 30 to 45 percent dimmer than the field, so screens place them without tinting. Object sprites are 8 x 8 AP (24 px) unless the name carries a size; digits are Paper with a Void shadow and take a tint.

Uploaded with `upload_image` (35 files, all load in Studio, `ContentProvider` Success), owned by Daniel's Roblox user until his bulk import to the group (same steps as above, 35 files: the 9 `r*.png` sheets and the 26 new `img_*.png`); the ids are in `art/games/ids.json` and `GameAssetData.luau` is regenerated. The sticker sheets above are still in the data until the screens use the new ids. Build: `python scripts/art/make_sheets.py retro` (Pillow venv, see above) writes the sheets `art/games/r*.png`, the 9-slice pictures `img_*.png`, the contact sheets `art/games/*_preview.jpg` (`retro_preview.jpg` = everything stacked, `rscenes_preview.jpg` = the seven screens assembled from the assets at 1:1) and the staging manifest `art/games/retro_manifest.json`. `--register` (done) merged them into `manifest.json` (the unused ART2 entries were dropped from it), then `python scripts/art/gen_gameassets.py`.

| Sheet | Sprites (AP size) | For |
| --- | --- | --- |
| `rhud` | stat icons iStar iClock iFlame iCrown iBolt iCar iTrophy iHeart iPadCyan iPadRed iFlag iTick iX (7x7); hand, arrowR (8x8); x5, plus; pad icons padBolt padJump padLeft padRight padMove (16x16); burst (21x21), sparkle; digits d0 to d9, dPlus, dTimes, dColon, dDash, dBang (6x8); bulbOn, bulbOff, bulbOffDim (3x3); keycaps padUp/Hover/Down (35x20, cyan), leaveUp/Hover/Down (11x11, red with X) | every game: HUD strips, pads, Leave, callouts, turn ring bulbs |
| `rsnake` | headR/D/L/U, tailR/D/L/U, bodyA, bodyB, apple, orange, cherry, grape, starFruit, goldApple, goldGlow (12x12), wallBlock and wallBlockMoss (4x4), stage: grassA, grassB (dim), bush, tree, mush, flower, rock | Snake |
| `rsnacks` | donut, cookie, cupcake, pizza, icecream, donutGolden, bowling, stunSpark, warn, mower (16x8), basket and basketStun (16x8), stage: wallStripe, floorA, floorB | Snack Drop |
| `rtoss` | hoop, hoopSwish1/2/3 (16x8 to 16x11), backboard (18x14), ball, ballSmall (5x5), flameTrail, stage: netTile, woodA, woodB, crowd | Basket Toss |
| `rrunner` | stand, run1, run2, jump, bonk, token1/2/3, crusher, droneBlue, droneRed, doorOpen, doorHalf, doorShut, checkpoint, platform, dustPuff, stage: moonA, moonB, crater, planet (16x16), ridge (56x15), stars (64x24) | Run and Escape |
| `rracers` | carRed, carCyan, carLime, carViolet, crash, boost, exhaust, pine, post, rock, kerbA, kerbB, roadDash, finishBanner (24x4), stage: grassBandA/B, hills, pineDim | Mountain Racers |
| `rbricks` | brickRed, Orange, Yellow, Green, Cyan, Pink, Violet (8x4), brickSteel, brickSteelHit, brickBoom, brickWide (16x4), ball (3x3), paddleCyan, paddleRed (16x3), trail1 to trail5, smashStar (15x15), shard, stage: wallRed ... wallViolet (dim bricks) | Brick Buddies |
| `rbagel` | bagel, bagelSesame, paddleCyanH/RedH (16x3), paddleCyanV/RedV (3x16), smashStar, hitSpark, centerDash, cornerMark, goalSlotL/R (3x16), creaseL/R (12x25), stage: tableTile | Bagel Tennis |
| `rframes` | coinDoor (14x10), gaugeTile, gaugeTileDim (6x1, tile it along the racing rig rail), rivet | station parts that are not stretched |

9-slice pictures (name, size in AP, slice borders in AP l/t/r/b): `frameCabinet` (15x5, 7/2/7/2), `frameCabinetTall` (15x11, 7/2/7/8, portrait base with the coin door), `frameHoop`, `frameRig` (4 AP rail), `frameTable` (3 AP wood rim), each cabinet and rig frame with a matching `...Stripe` image (grey, tint with ImageColor3 to the identity colour); strips `barTop`, `barBottom` (13 AP tall), tabs `tabTopL/R`, `tabBottomL/R` (cut corner), `introCard`, `ribbon` (tint), `ringFrame`, and the keycap family `keyPrimary`, `keyQuiet`, `keyClose` each Up, Hover, Down (15x15, slice 5/7/5/6). The slice rects are in px in `retro_manifest.json`.

Not decided here: the retro palette names Plum, Steel and Sun clash with different `VenuePalette` values, so the 16 hexes live in `scripts/art/retrolib.py` and `docs/ui/arcade-retro-style.md` for now (open item for the PO).

## Per game: which art, and how far it is applied

| Game | Slice | Art used | Status |
| --- | --- | --- | --- |
| Shell (every game) | GS0 | `bezelPlastic` + `bezelNeon` or `woodBand` around Play, `railSkin` behind the rails | see the status table in `docs/cards/games-ui-overhaul.md` |
| Checkers, Four in a Row, Mancala | GS2 | `boards`, `common` (pips, ringGlow, dot, shards), `pit`, `woodBand` | see the card |
| Bagel Tennis, Brick Buddies | GS3 | `balls`, `common`, `backdropNight` | see the card |
| Snake, Basket Toss, Run and Escape | GS4 | `snake`, `balls`, `runner`, `common` | see the card |
| Mountain Racers, Snack Drop | GS5 | `racers`, `snacks`, `common` | see the card |

## Not yet made

Mountain Racers kerb and sky art beyond the three sprites, a dark Bagel Tennis court texture (the court uses `backdropNight` and `floorGrid` until then), Snack Drop's catcher character and a night backdrop for its 3D stage. Add them as new functions in `arcade_sprites.py`, upload, and list them here.
