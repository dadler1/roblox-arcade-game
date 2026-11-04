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

### ART2 sheets (arcade games refresh, drawn 2026-11-04; NOT uploaded yet, awaiting Daniel's approval of `art/games/arcade2_preview.jpg`)

Seven new sheets, so the ids above stay valid. No asset id yet: `GameAssetData.luau` is regenerated only after the upload (`gameassets.spec` fails on a sheet with no id). Rebuild with `python scripts/art/make_sheets.py hud2 snake2 snacks2 toss2 runner2 racers2 balls2`.

| Sheet | Sprites (rect size) | For |
| --- | --- | --- |
| `hud2` | plateScore, plateTime, plateLevel, plateCombo (160x56: coloured plate, pictogram badge, dark number window; label and number are code), bulbRingOn, bulbRingOff (96, near white, tint with ImageColor3) | K2 `GameHud`, turn ring |
| `snake2` | headUp, headDown, headLeft, headRight, bodyCorner (elbow), tailCurve, goldGlow | Snake |
| `snacks2` | basket, stunRing, warnRing, stageNight (256x128, no outline) | Snack Drop |
| `toss2` | swish1, swish2, swish3 (hoop with net frames), crowd (384x64), flameTrail (96x64, points left) | Basket Toss |
| `runner2` | doorOpen, doorHalf, doorShut, dustPuff, stageRun (256x128) | Run and Escape |
| `racers2` | skyDusk (256x128), roadStrip (256x64, tiles sideways), speedLines (192x96, white, tintable), boostChevrons, finishBanner (256x96, no text) | Mountain Racers |
| `balls2` | trailDot1 to trailDot5 (Cream, Sun, Orange, Coral, Magenta), smashStar, levelCard (256x112, empty panel for the text) | Brick Buddies, Bagel Tennis |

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
