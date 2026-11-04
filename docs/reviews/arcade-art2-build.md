# ART2 build note (arcade-art2), 2026-11-04

Requirement R-0024. Pack: `docs/cards/arcade-art2.md`.

## What was built
39 new sprites in seven new sheets (`hud2`, `snake2`, `snacks2`, `toss2`, `runner2`, `racers2`, `balls2`), drawn by new functions at the end of `scripts/art/arcade_sprites.py` with the existing sticker library (4.5 px Ink outline at 128 px, gradient fills, palette tokens). Existing sheets and their uploaded ids are untouched. Section 3's list is covered: Snake tail curve, 4 heading heads, golden glow, plus an elbow body segment; Snack Drop basket, stun ring, warning ring, night stage; Basket Toss 3 swish frames, crowd strip, flame trail; Run and Escape 3 door states, dust puff, stage; Mountain Racers dusk sky, road strip, speed lines, boost chevrons, finish banner; Brick Buddies 5 combo trail dots and level card; Bagel Tennis smash star; shared 4 HUD plates and 2 ring bulbs.

Choices to know: sheet text is never drawn (plates and banners have no words; code draws the label), so no font is baked into an image. Stage backdrops, sky, road and crowd carry no outline (style guide P1: 0 for backgrounds). The HUD plate colours are Coral (score), Cyan (time), Purple (level), Magenta (combo); Gold stays reserved for tickets.

## Files
- Contact sheets: `art/games/arcade2_preview.jpg` (all seven stacked) and `art/games/<sheet>_preview.jpg`.
- Sheets: `art/games/<sheet>.png`; `art/games/manifest.json` has 7 new entries (additive).
- `src/client/GameAssetData.luau` is NOT regenerated: a sheet without an uploaded id fails `gameassets.spec`. It is regenerated after the upload.

## Checks
| Criterion | Check | Result |
| --- | --- | --- |
| Sticker style, approved | looked at every sprite in the contact sheet; Daniel's approval pending | pending |
| Ids consistent | `lune run tests/run gameassets` (30 checks) | pass on the current tree (before the new sheets get ids) |

## Not verified
Nothing here has been seen in a game screen or on a phone; later tickets (K2, G3 to G5) place the sprites. Tail curve and the snake elbow are the plainest sprites and the likeliest to be redrawn.
