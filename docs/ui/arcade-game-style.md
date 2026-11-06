# Arcade-game style guide: how a game screen looks

Why this exists (Daniel, 2026-11-03, after reviewing the redesigned venue): the arcade-game screens "do not follow a common style guide, several look sloppy and use basic shapes instead of meshes or assets", and he wants them poppier. `docs/ui/games-ui-overhaul.md` already fixes the **layout** of a game screen (shell, rails, player cards, Results, region maps per device). This page fixes the **look inside the Play area** and the shell's skin: one frame, one palette rule, a mandatory set of poppy elements, and a rule for when a primitive is not allowed. The per-game audit at the end is the backlog for the later game-visuals session. **This card restyles no game.**

Read with: `hangout-ui-style` (tokens, kit parts), `docs/venue-palette.md` (colours), `docs/ui/references/README.md` (what to copy), `docs/design-review-lens.md`, the `game-feel` skill (juice) and `docs/quality-lessons.md`. This page wins over a game's own old colours; the layout doc wins over this page on where things sit.

## 1. The bar

Neon 80s arcade, kids 9 to 15, original content only, phone landscape first (750x323 safe area). A game screen should look like the **screen of a cabinet you just sat at**: a lit bezel, a dark stage, bright chunky objects with dark outlines, and every event answered with a burst and a sound. If a screenshot shows only flat rectangles and circles of single colours on one flat background, it fails, whatever its layout.

## 2. The frame (bezel)

Every game screen is the same object around different art. The shell (`GameShell`, built from `GameLayout`) supplies it; a game never draws its own outer frame.

| Part | Rule | Kit |
| --- | --- | --- |
| Backdrop | Ink fills the safe area behind everything | `UI.Colors.Ink` |
| Bezel, arcade games | a darker band round the field with one neon line in the **game's identity colour** (trim 2 px, glow 6 px at 70% transparency), corner radius 16 | `UI.neonTrim`, `UI.bezel` |
| Bezel, board and cafe games | a wood band with a lighter lip (WoodRim), never the field's own colour (quality lessons: frame contrasts with what it holds) | `UI.tableBezel` |
| Marquee (portrait and tablet) | game name 26 px in the identity colour on a plate with marquee bulbs | `UI.bulbs`, `UI.cabinetPanel` |
| Field | one object inside the bezel with a 6 px inset; the game's art lives only here | the game module |
| Intro and Flash | the shell's shared layers (marquee card, 3-2-1-Go, flash words): games do not build their own | `GameShell` |

**Reference: `docs/ui/references/arcade-cabinet-1.jpg`** (Daniel, 2026-11-03). "Notice how the UI makes you feel like you are in a real arcade. The screen is at the center, but you can also see features of the arcade cabinet around the screen." Three patterns, all binding on the game-visuals session (Daniel, 2026-11-04: the fourth pattern, layered saturated art with a horizon gradient, is dropped):
1. **The screen sits inside a visible cabinet bezel**: a dark plastic surround, a rounded screen window and a slight inner shadow, not a field that fills its whole panel. This is the `neonTrim` band plus an Ink surround with an inner shadow (a dark `UIGradient` or inner stroke at the field edge).
2. **Cabinet parts show around the screen** (side panels, marquee, control-panel edge) so the player feels seated at a machine. On tablet and portrait the marquee and control deck are already the shell's; on phone landscape the rails play that part, so they get the same dark plastic skin (Ink to Carpet, a lit seam, rounded inner corners) instead of floating on the backdrop. No pixels are taken from the Play area for this.
3. **The in-game HUD is chunky, colour-coded lettering**: a coloured label plate with a white outline (SCORE, TIME and the like, one identity colour each) and a big outlined number, on one consistent top row, with secondary info (speed, stage) along the bottom. This is the look of `UI.pill` inside the field.

Anti-patterns: a raw `UI.stroke(Color3.fromRGB(...), 3-5)` as the frame (Snake, Brick Buddies, Bagel Tennis, Racers do this today), two frames on one field, a bright or white field edge, a frame in the same colour as the field.

## 3. Palette per game

Colours come from `VenuePalette` tokens; a game's **identity colour** is `VenuePalette.GameColors[gameType]` (also the cabinet marquee in the venue, so the cabinet and its screen match). The identity colour is used for the bezel line, the marquee name, the intro name, the hero accent and the burst. The stage behind it is always one of the dark base tokens (Ink, Carpet, Wall, Body, Trim, Plum, Violet). The Gold token is for tickets only; Cyan is a thin glow, never a field.

| Game (internal name) | Identity | Stage (dark) | Hero objects may use | Never |
| --- | --- | --- | --- | --- |
| Snake | Lime | Ink / Wall | Lime, Peach for fruit | Gold |
| Snack Drop | Sun | night-sky Ink to Plum | snack-specific colours on the snacks only | a bright daylight floor |
| Run and Escape | Purple | Ink to Plum, Wall ground | Lime and Mint for tokens, Coral for danger | Gold except tokens |
| Brick Buddies | Orange | Ink to Violet | one rainbow row of bricks (the identity of the game), paddles Coral and Cyan | a pale field |
| Basket Toss | Orange | Ink to Plum court | Peach, Coral, the ball in Orange | pale backboard glare over 90% white |
| Bagel Tennis (`SpellVolley`) | Coral | Ink / Carpet court | Peach bagel, Coral and Cyan paddles | the current pale blue-white court |
| Mountain Racers | Cyan (thin line only) | dusk or night sky, dark road | car colours on the cars, Magenta kerb lights | a sunny daylight sky |
| Checkers, Four in a Row, Mancala | WoodRim (cafe family) | wood on an Ink table | board colours on the board, red and blue sides | Gold frames, cream plates |

If a game needs a colour that is not in the palette, add it to `docs/venue-palette.md` first (the spec fails on strays). Games are currently allowed their own raw colours for hero art (`docs/venue-palette.md`); the target of the game-visuals session is to move the stage, bezel and text onto tokens and keep raw colours only on objects.

## 4. Mandatory poppy elements

Every game must show **all eight**. They are the rubric of the audit (section 8) and of the `ui-reviewer` screenshot pass.

| # | Element | Rule (numbers are the minimum) |
| --- | --- | --- |
| P1 | **Outline weight** | every hero object (the thing you control, the thing you chase or avoid) has a dark outline (`UI.Colors.Outline`) of 3 px at the 307 px field size (2 px for secondary objects, 0 for backgrounds). The same weight on all objects of one game |
| P2 | **Depth: shadow and light** | a soft drop shadow under each hero object (a duplicate shape in Ink at 50% transparency, offset 3 px down) and a top highlight (a `UIGradient` from white at 80% transparency to clear, or a thin lighter inner shape). No flat single-colour fills on hero objects |
| P3 | **Background layers** | at least three layers behind the play: far (sky or back wall, dark), mid (scenery or pattern, slightly lighter, parallax when the view scrolls), near (floor or grid with a lit edge). Plus one idle motion that never flashes (twinkle, drifting dots, a slow scan) |
| P4 | **Hero art** | the player object and its main target are composed art (section 5), not one rectangle or circle |
| P5 | **Particle burst** | every scoring or breaking event spawns 6 to 12 shards in the identity or object colour, 0.4 s, from one shared helper |
| P6 | **Score pop** | every point event shows "+N" in outlined type (3 px outline, 26 px) rising 24 px and fading in 0.6 s at the place it happened, bigger for bigger values; combos escalate (colour, size) |
| P7 | **Juice on contact** | squash and stretch or a 0.08 s scale pop on the object hit, a 0.1 s field nudge on a big event, and a named `Sfx` on every event (games already mostly do this). Reduced motion keeps the colour and sound change but skips motion (`GameFx.tween` does it) |
| P8 | **Type and icons** | outlined type (3 px dark stroke) at 16 px or more, no emoji and no text arrows as final art (`hangout-ui-style` S4); icons are `DrawnIcons` or uploaded images |

Limits that stay: nothing flashes faster than 3 Hz (`GameFx.blink`), at most 3 text sizes per surface, tap targets 44 px, no overlap (a burst layer is declared `IntendedOverlap = "burst particles over the play area"`).

**Shared helpers the poppy elements need** (today `burst` and `popup` are written separately in BasketToss, RunEscape, Mancala and Snake; Checkers, Four in a Row, Bagel Tennis and Brick Buddies have no score pop): `GameFx.burst(field, x, y, color, n)` and `GameFx.scorePop(field, text, x, y, color, scale)`, plus a `GameArt.sprite(parent, shape, opts)` that builds an outlined, shadowed, highlighted shape in one call. The game-visuals session builds these first, then restyles the games, so each game stops carrying its own copy.

## 5. Meshes, assets or primitives: which one

**Rule: no game screen is made only of flat boxes.** The hero objects and the world they sit in must come from the row below that fits the game.

| Kind of screen | Use | Not allowed |
| --- | --- | --- |
| GUI games (Snake, Brick Buddies, Bagel Tennis, boards) | **composed art**: 3 or more stacked shapes per hero object (body, shade, highlight, outline) built through the sprite helper; `DrawnIcons` for symbols; an uploaded image (`ImageLabel`) for characters, fruit, snacks and bricks (allowed: Daniel, 2026-11-03) | one coloured Frame as a snake segment, a brick, a paddle, a fruit; text glyphs and emoji as power-up icons |
| Side-on games with a character (Basket Toss, Run and Escape) | composed multi-part characters with outlines (they have them); a mesh in a `ViewportFrame` for the ball, hoop and runner when the 2D version looks thin | boxes for limbs with no outline |
| 3D games (Snack Drop, Mountain Racers) | **meshes**: `ArcadeKit` meshes already in the venue, or `generate_mesh` assets published through the group (pipeline: `roblox-asset-pipeline`, the `generate_mesh` limits and owner risk in the project notes); snacks, cars, trees and kerbs as meshes with one albedo | cylinders, balls and wedges standing in for a donut, a cherry, a tree or a car |
| Boards | pieces with a rim, shade and highlight, a crown as a drawn shape, stones with an outline | flat discs |

Before drawing a new shape, check `src/client/DrawnIcons.luau`, `src/client/Icons.luau` and `ServerStorage.ArcadeKit` for one that exists. A generated or uploaded asset needs Daniel's approval of the look (CLAUDE.md: original content only, no real brands).

## 6. HUD placement and the pill kit

Placement is fixed by `docs/ui/games-ui-overhaul.md` (rails on phone landscape, deck on portrait, header on tablet, Leave top-right). The look of what goes there:

| Element | Kit | Rule |
| --- | --- | --- |
| Score, time, level, target, speed | `UI.pill` | 36 px high (`Config.UIKit.PillHeight`), radius 999, the icon larger than the text, value 26 px stepping to 20 and 16 when wide, dark Ink fill, 2 px Outline; one pill per fact; the primary pill (score) in the identity colour, the rest neutral; pills sit in the rail, never over the Play area |
| Buttons (Leave, Jump, Blast, Again) | `UI.chunkyButton` | labelled with an icon and a word; Leave quiet, the one action primary |
| Player cards | the shell's turn cards | not redrawn by a game |
| Counters and popups in the field | the score pop (P6) | at the place of the event, never in the rail |

Anti-patterns: a pill with a text glyph for an icon, three golds on one screen, a label sitting on the Play area, a custom button that skips `chunkyButton`.

## 7. Review: how to check a game against this page

`ui-reviewer` takes a screenshot of the game at 750x323, 401x720 and 1375x974 in three states (waiting for the first move, mid-play, a scoring event) and scores the eight elements P1 to P8 and the frame (section 2), the palette (section 3) and the hero art rule (section 5), each 0, 1 or 2, using the table in section 8. A game that scores under 10 of 16, or 0 on any line, fails the change. Attach the contact sheet to the report.

Scores: **0** = missing, **1** = partly there or only on some objects, **2** = meets the rule on every hero object.

## 8. Audit of the eleven game modules (desk audit, 2026-11-03)

> **Retro arcade rubric (R-0033, Daniel 2026-11-04).** The seven arcade games are judged on the 15 lines A1 to A15 of `docs/product/arcade-retro-rubric.md` (retro read, silhouettes, pop, simplicity, reference layout, completeness, focus, big screen and frame, one text size per type, purpose, one control family, no overlap and aligned, breathing room, one arcade, child test). A built screen passes when an independent judge scores every line 8 or more on every game, then Daniel looks. The sticker-era scores below are history; the geometry is `shared/ArcadeLayout`, the parts are `client/GameHud`, the shell is `client/ArcadeShell`, the style notes are `docs/ui/arcade-retro-style.md`.

Scored from `src/client/Games/*.luau` and the shell (`GameShell`, committed GS0/GS1). The scores come from reading the code (outlines, gradients, layers, helpers, emoji, particles, raw colours); a screenshot pass in Studio confirms them in the game-visuals session. `Arcade.luau` is input and drawing helpers, not a screen, so it has no row.

Columns: **F** frame (section 2), **Pal** palette (3), **O** outline and depth (P1 P2), **L** layers (P3), **H** hero art (P4 and section 5), **B** burst and score pop (P5 P6), **J** juice and sound (P7), **T** type and icons (P8).

| Game | F | Pal | O | L | H | B | J | T | Total /16 | Main problems |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Run and Escape | 1 | 2 | 1 | 2 | 2 | 2 | 2 | 2 | **14** | has far and near scenery, ground, runner, crushers, drones, burst and popup, 7 sounds. Raw colours; own frame stroke; limbs are boxes |
| Basket Toss | 1 | 1 | 1 | 2 | 2 | 2 | 1 | 2 | **12** | sky, floor and steps are layered; burst and popup exist (own copy); strokes thin; own palette of 28 raw colours; pale backboard |
| Mancala | 2 | 1 | 1 | 1 | 1 | 1 | 1 | 2 | **10** | wood board is on brief; stones are plain circles; burst is text only ("Go again!"), no particles |
| Mountain Racers | 1 | 1 | 0 | 2 | 1 | 1 | 2 | 2 | **10** | daylight sky and Part primitives (wedges, cylinders for trees); no outlines; confetti only at the finish |
| Snack Drop | 1 | 1 | 1 | 2 | 1 | 1 | 2 | 0 | **9** | snacks built from cylinders and balls; hard-coded gold intro; emoji in "💫 Stunned!"; sparkles on the golden snack only |
| Checkers | 2 | 1 | 1 | 1 | 1 | 0 | 1 | 2 | **9** | pieces have shade but no outline or burst on capture; plain light and dark squares |
| Four in a Row | 2 | 1 | 1 | 1 | 1 | 0 | 1 | 2 | **9** | gold-looking frame (190, 132, 58) near the tickets-only Gold; discs flat; no win burst |
| Brick Buddies | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 0 | **8** | emoji and text glyphs ("💥", "×3", "↔") as power-up icons; bricks are shaded boxes; shard burst yes, score pop no |
| Snake | 1 | 1 | 1 | 0 | 1 | 1 | 1 | 2 | **8** | a checker grid of Frames, one background layer; segments are flat squares; burst on eating only; raw green frame |
| Bagel Tennis (`SpellVolley`) | 1 | 0 | 1 | 1 | 1 | 0 | 1 | 2 | **7** | pale blue-white court on a dark neon venue; cyan 5 px raw frame; no burst or score pop; nice bagel, flat everything else |

**Backlog order for the game-visuals session** (lowest score and most seen first):
1. Build the shared pieces: `GameFx.burst`, `GameFx.scorePop`, `GameArt.sprite`, a three-layer `GameArt.backdrop`. Move BasketToss, RunEscape, Mancala and Snake onto them.
2. Bagel Tennis: dark court, identity frame, paddle and ball depth, point burst and score pop.
3. Snake and Brick Buddies: layered backdrop, outlined segments and bricks, drawn power-up icons (remove the emoji).
4. Snack Drop and Mountain Racers: meshes for snacks, cars and trees; night or dusk lighting; remove the emoji.
5. Checkers, Four in a Row, Mancala: piece depth, capture and win bursts, wood frame lip.
6. Run and Escape and Basket Toss: tokenise colours, thicker outlines, score escalation.

Re-score each game after its change and update the table; a game below 12 of 16 is not done.

## 9. Decisions and open items (Daniel, 2026-11-03)

- **Uploaded art is allowed.** Fruit, bricks, snacks and characters may be generated, uploaded to the group and used as `ImageLabel` art; the game-visuals session shows Daniel the contact sheet of each set before it ships (original content only, no real brands).
- **References:** the first arcade-cabinet reference is in (`arcade-cabinet-1.jpg`, patterns in section 2). Still pending from Daniel: mini-game screens, doorway neon signs and glass (a second cabinet still would help).
