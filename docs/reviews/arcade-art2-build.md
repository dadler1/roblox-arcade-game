# ART2 build note (arcade-art2), 2026-11-04

**SUPERSEDED 2026-11-04** by R-0033 (Daniel reversed the sticker style; retro arcade look, ticket `arcade-retro-art`). Nothing was uploaded and no Studio lock was taken. The generator code is in git (f47ed4e); the sheet PNGs and previews were never committed (untracked in `art/games/`, regenerable with the command below).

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

## Pipeline, for the next ticket to reuse
- Pillow in a venv (`python -m venv <dir>; <dir>/Scripts/pip install Pillow`); no other dependency.
- `scripts/art/stickerlib.py` is the sticker-style drawing kit (`Sprite`: parts with gradient, lit and shaded edges, gloss, Ink outline; 4x supersampling). A retro look needs a different kit (hard pixel edges, flat palette steps) next to it, not edits to it.
- `scripts/art/arcade_sprites.py`: `SHEETS` maps a sheet name to `[(sprite name, function returning a PIL image)]`; `pack()` shelf-packs 1024 px wide rows into a power-of-two height and returns the rects. ART2 adds seven sheets with `SHEETS.update(...)` at the end of the file.
- `python scripts/art/make_sheets.py <sheet ...>` writes `art/games/<sheet>.png`, `<sheet>_preview.jpg` and the additive `manifest.json`; with all seven ART2 names it also writes `arcade2_preview.jpg` (stacked contact sheet).
- Upload and ids (not done here): `upload_image` under the Studio lock, ids into `art/games/ids.json`, then `python scripts/art/gen_gameassets.py`. `gameassets.spec` fails on any manifest sheet without an id, so regenerate `GameAssetData.luau` only after the upload.
- Commit gotcha: `commit-lock.py run ... -- art/games` did not add the new files inside the directory; list new PNGs by path.
