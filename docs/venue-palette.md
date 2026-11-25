# Venue palette: one set of colours for the whole game

Status: written 2026-11-02 by `palette` after Daniel's feedback on the VR6 screenshots: "I want you to use a more consistent color palette. Right now, the cyan has a really ugly contrast from the rest of the venue when used in the floor, on the walls, and in other places. Please pick a consistent, good looking color palette and stick to it." He added that the venue palette must also be consistent with the UI palette, so this page covers both.

**The source of truth is code:** `src/shared/VenuePalette.luau` (named tokens, roles, the floor, wall and accent tables). The venue (`VenueV2`, the dress files, `SignStyle`) and the UI (`src/client/UI.luau`, `Config.RarityColors`) read it. `tests/specs/venuepalette.spec.luau` fails when a token, a role, a contrast ratio, a source file or this page drifts. **A new colour is added to `VenuePalette` and to this page first**; it is never typed as a `Color3.fromRGB(...)` in a dress, plan or UI file.

Related: `docs/venue-aesthetic-map.md` (which zone looks like what; its palette tokens are the names below), `docs/arcade-redesign.md` section 2 (look bible), `docs/design-review-lens.md`, the `hangout-ui-style` skill, `docs/quality-lessons.md`.

## 1. The idea

**Neon 80s arcade at night:** deep ink and violet for everything big, soft lavender and blush for the daylight rooms, and a hot **magenta + coral** pair for the neon that ties every zone together. Per-game identity colours (lime, sun, purple, orange) stay small and on the machines. **Cyan is only a glow:** a thin line or a light, never a floor, a wall or a body.

Why the old venue clashed: the staged venue was a grey blockout with colour stuck on top, and each dress file picked its own hues. The lobby floor carried teal and cyan inlays and runner edges, the food court a teal checker floor and mint walls, the loop LEDs and the arch were cyan, and the Mall Teal "painted metal" framed every gate. Teal, cyan, mint and the cream and beige plaster belonged to no common set. Now every colour is a token, large surfaces use base or soft-surface tokens only, and the one cyan is a thin glow.

## 2. The tokens

Roles say where a token may go. **Large surface** (floor, wall, ceiling, rug, platform, big prop) means a `base` or `surface` token and nothing else. The "On Ink" column is the contrast ratio on Ink (the sign plate): every neon, identity, glow and ticket token passes 4.5 as lettering.

| Token | Hex | Role | Color3 | On Ink | Use |
| --- | --- | --- | --- | --- | --- |
| `Ink` | `#0B0914` | base | `Color3.fromRGB(11, 9, 20)` | 1.0 | ceilings, the ground, the deepest boards |
| `Carpet` | `#120E22` | base | `Color3.fromRGB(18, 14, 34)` | 1.0 | the Arcade floor, most floors |
| `Wall` | `#1A1430` | base | `Color3.fromRGB(26, 20, 48)` | 1.1 | walls, nested rooms' floors, sign boards |
| `Body` | `#191928` | base | `Color3.fromRGB(25, 25, 40)` | 1.1 | cabinet shells, machine bodies |
| `Trim` | `#2C2446` | base | `Color3.fromRGB(44, 36, 70)` | 1.4 | stage decks, bleachers, kiosk bases, columns |
| `Plum` | `#362242` | base | `Color3.fromRGB(54, 34, 66)` | 1.4 | warm rooms: the Prize Hall floor, the Retro Corner |
| `Violet` | `#503E82` | base | `Color3.fromRGB(80, 62, 130)` | 2.2 | mid violet: aisle strips, low walls, risers, rugs |
| `Lilac` | `#DAD2EE` | surface | `Color3.fromRGB(218, 210, 238)` | 13.6 | terrazzo-like floors and plaster of the daylight rooms |
| `LilacDeep` | `#B4AAD6` | surface | `Color3.fromRGB(180, 170, 214)` | 9.1 | grout, chips, shaded Lilac, tile checks |
| `Pearl` | `#F4F0FA` | surface | `Color3.fromRGB(244, 240, 250)` | 17.6 | white props, tile, court lines |
| `Blush` | `#F0D0CC` | surface | `Color3.fromRGB(240, 208, 204)` | 13.7 | warm light plaster (cafe, food court) |
| `Rosewood` | `#7C545A` | surface | `Color3.fromRGB(124, 84, 90)` | 3.1 | planks and furniture wood, a plum-leaning brown |
| `RosewoodLight` | `#AA786C` | surface | `Color3.fromRGB(170, 120, 108)` | 5.3 | table tops, lighter planks |
| `RosewoodDark` | `#563844` | surface | `Color3.fromRGB(86, 56, 68)` | 1.9 | legs, frames, dark wood |
| `CoralDeep` | `#C8484C` | surface | `Color3.fromRGB(200, 72, 76)` | 4.2 | vinyl and paint (the diner's red), a surface tone of Coral |
| `Steel` | `#BEC4DE` | surface | `Color3.fromRGB(190, 196, 222)` | 11.4 | chrome, brushed metal |
| `Chain` | `#504A68` | surface | `Color3.fromRGB(80, 74, 104)` | 2.4 | chains, cables, dark metal |
| `Magenta` | `#FF3CC8` | neon | `Color3.fromRGB(255, 60, 200)` | 6.3 | primary neon: the arcade, the entrance, the photo corner, edge strips |
| `Coral` | `#FF705C` | neon | `Color3.fromRGB(255, 112, 92)` | 7.3 | primary neon pair: the Prize Hall, the UI primary action |
| `Peach` | `#FFAC70` | neon | `Color3.fromRGB(255, 172, 112)` | 10.7 | the warm tint of Coral: honey and peach trims |
| `Pink` | `#FF78BE` | neon | `Color3.fromRGB(255, 120, 190)` | 8.2 | the soft tint of Magenta: the photo corner's glow |
| `Lime` | `#50FF8C` | identity | `Color3.fromRGB(80, 255, 140)` | 15.1 | Snake, Sky Climb |
| `Sun` | `#FFD23C` | identity | `Color3.fromRGB(255, 210, 60)` | 13.7 | Snack Drop, the Board Cafe lamp, the Retro Corner |
| `Purple` | `#A064FF` | identity | `Color3.fromRGB(160, 100, 255)` | 5.4 | Run Escape, ceiling rings, the Show Lounge |
| `Orange` | `#FF8C32` | identity | `Color3.fromRGB(255, 140, 50)` | 8.5 | Brick Buddies, Basket Toss, the Party Room |
| `Cyan` | `#3CE6FF` | glow | `Color3.fromRGB(60, 230, 255)` | 13.1 | the racers' and Bagel Tennis' identity, thin glow lines, a few lights; never a surface |
| `Gold` | `#FFC440` | ticket | `Color3.fromRGB(255, 196, 64)` | 12.4 | tickets only, in the world and the UI |
| `GoldDeep` | `#D99A1E` | ticket | `Color3.fromRGB(217, 154, 30)` | 8.1 | the shaded half of a ticket stub |
| `Text` | `#F4F0FA` | ui | `Color3.fromRGB(244, 240, 250)` | 17.6 | main UI text (Pearl) |
| `Mist` | `#AAA4C8` | ui | `Color3.fromRGB(170, 164, 200)` | 8.3 | muted UI text, panel strokes |

Semantic colours (UI states and fixed meanings; they keep their values, never paint a surface, and are checked on the UI panel):

| Semantic | Color3 | On the panel (Wall) | Use |
| --- | --- | --- | --- |
| `Good` | `rgb(90, 200, 120)` | 8.4 | success, done (text on it: `OnGood` `rgb(10, 40, 20)`, 7.5) |
| `Bad` | `rgb(230, 80, 80)` | 4.7 | failure, destructive |
| `Badge` | `rgb(200, 50, 60)` | 3.4 (white text on it 5.3) | count and "!" badges |
| `SideRed` / `SideBlue` | `rgb(225, 55, 55)` / `rgb(50, 120, 235)` | 4.1 / 4.2 | the two sides of a two-player game |
| Rarity `Common` `Rare` `Epic` `Legendary` | `rgb(170, 178, 189)` `rgb(64, 156, 255)` `rgb(176, 92, 255)` `rgb(255, 184, 48)` | 8.3 / 6.3 / 4.9 / 10.2 | item rarity (`Config.RarityColors`); Epic purple sits near the Purple identity colour and Legendary near Gold on purpose (the same family) |
| `HudSky`, `HudViolet` | `rgb(77, 184, 255)`, `rgb(154, 123, 255)` | 7.9 / 5.9 | sticker art of the HUD doors only |

## 3. Where each colour goes (the 60-30-10 rule)

- **About 60% base darks:** Ink, Carpet, Wall, Body, Trim, Plum, Violet. Floors, walls, ceilings, columns, decks, aisle strips, cabinet shells.
- **About 30% soft surfaces:** Lilac, LilacDeep, Pearl, Blush, the Rosewood trio, CoralDeep, Steel, Chain. The daylight rooms (lobby, food court, cafe), furniture, chrome, props.
- **About 10% neon:** Magenta and Coral (the pair), Peach and Pink (their tints), then Lime, Sun, Purple, Orange as identity accents, Cyan as a hairline glow, Gold for tickets. Tubes, bezels, sign lettering, cabinet marquees, loop LEDs.

Measured on the rebuilt staged venue (largest face of every plain part; the ground, transparent parts and meshes left out): all zones 84% base, 15% soft surface, 0.5% neon-material or accent colour; the Arcade side alone 95% base, 4.5% surface, 0.5% neon. Neon is thin by nature (tubes, strips), so by flat area it reads small; in a view it is the 10% you notice. The Arcade side keeps the "80 / 15 / 5" of the look bible in spirit; the daylight rooms turn the ratio around (light surfaces, neon only on frames).

**Cyan, exactly:** `Cyan` is a thin line or a light. Allowed: the Mountain Racers' identity glow (their marquee and the Raceway blade's thin lines), the arena's thin neon lip, nosing and screen frame, the 0.25-stud top edge of a glass pane (`GlassDress`), a few small lights, the wheel's small hub and pointer. Not allowed: a floor, wall, ceiling, rug, aisle, platform, prop body, plaster, tile or gate frame. The spec fails a line that puts the glow token on a surface material, and fails a second cyan or teal token.

## 4. Per zone: floor and accent

Floors are `VenuePalette.Floors`, walls `Surfaces.Wall` (Prize Hall: Plum; lobby and cafe: their plaster), accents `ZoneAccents` (the small colour on the gate frame, the floor strip and the landmark stand-ins). The aesthetic map's palette lists use the same names.

| Zone | Floor | Small accent | Notes |
| --- | --- | --- | --- |
| Lobby | Lilac | Magenta tubes | terrazzo-like, Violet painted metal, Pearl and Blush plaster; a bright mall at dusk |
| Arcade, Backstage, SkyClimb | Carpet | Magenta, Lime | the dark core; aisle strips Violet; loop LEDs Magenta |
| EntranceTunnel, EntrancePlaza, Raceway, PhotoRest, PartyRoom, ShowLounge, BackHall | Wall | Magenta, Pink, Orange, Purple | one step lighter than Carpet so a nested room reads |
| PrizeHall, RetroCorner, JamRooms | Plum | Coral, Sun, Magenta | the warm dark: plum floor and walls, coral and peach neon |
| SportsCourt, MogArena | Trim | Orange, Magenta | decks and courts a step up |
| VideoAlley | Ink | Purple | black-light room; Lime and Magenta glows |
| BoardCafe | Rosewood | Sun lamp | plum-leaning wood, Blush plaster |
| FoodCourt | Pearl | Coral | Pearl tile with Violet checks, CoralDeep vinyl, Blush back wall |

## 5. Allowed pairings

| Surface | May carry | Must not carry |
| --- | --- | --- |
| Carpet, Wall, Ink floors and walls | Magenta, Coral, Peach, Pink, Purple tubes and LEDs; Violet strips; identity colours on their own machines; Cyan as a 0.5-stud line at most | a glow or neon as a whole floor or wall |
| Lilac, Pearl, Blush (daylight rooms) | Violet frames and tile, Coral and Magenta tubes, CoralDeep vinyl, Rosewood furniture | Cyan, Gold, a second plaster colour in one room |
| Plum (warm rooms) | Coral, Peach, Pink, Sun, Rosewood wood | Cyan, Lime |
| Sign plates (Ink) | any neon, identity, ticket or glow token as lettering and bezel (all pass 4.5) | a flat black plate on a coloured mesh; cream |
| Gold | tickets, the ticket stub, ticket-things | decoration, floors, buttons that are not about tickets |
| Semantic colours | UI states, badges, rarity | any world surface |

### 5.1 NPC clothing and skin (card arcade-life-crowd, `src/shared/NpcLooks.luau`)

The walking NPCs (the named regulars and the extras) are dressed from the palette, like everything else:

- **Clothes** are tokens only. Tops: Coral, CoralDeep, Magenta, Pink, Peach, Sun, Lime, Purple, Orange, Lilac, Pearl, Blush, Steel. Bottoms (always base or surface): Violet, Chain, Rosewood, RosewoodDark, LilacDeep, Steel. Shoes: Pearl, Coral, Sun, Lime, Magenta, Peach, Purple, Steel. Never Cyan (glow), Gold (tickets) or a Semantic colour. Every token reads against the Arcade carpet (contrast 1.6 or more) and an outfit holds at most two loud colours (neon or identity tokens). `tests/specs/npclooks.spec.luau` checks all of it, and `venuepalette.spec` scans `Regulars.luau` and `NpcLooks.luau` for raw colours.
- **Skin** is the one documented exception: eight realistic tones in `NpcLooks.Skin` (inside `palette-exempt` markers), not a palette role and never used for anything but a body. They are dealt so each tone is used equally often.
- Nobody wears a Legendary item; extras wear Common and Rare, the named six may wear up to Epic.

## 6. UI: the same palette

`src/client/UI.luau` builds `UI.Colors` from palette tokens (no raw colours; the one exception is pure white for image tints). The table is `VenuePalette.UI`.

| UI role | Token | Hex | Notes |
| --- | --- | --- | --- |
| Panel base | `Wall` | 1A1430 | was a neutral `1C1A26` |
| Card, secondary button | `Trim` | 2C2446 | was `2C283A` |
| Border (panels, cards) | `Violet` | 503E82 | was a grey-violet `504A64`; 2.0 on the panel |
| Text | `Text` (Pearl) | F4F0FA | was cream `F5F0E6`; 15.8 on the panel |
| Muted and disabled text | `Mist` | AAA4C8 | 7.5 on the panel |
| Primary button | `Coral` with `Ink` text | FF705C | **new**: it was gold; 7.3 for the text |
| Frame, highlight | `Magenta` | FF3CC8 | brand frames |
| Season wheel trim (`UI.Colors.Season`) | `Magenta` | FF3CC8 | the fourth wheel cabinet (R-0056); 40 degrees of hue or more from the other wheels and the rarities |
| Tickets and rewards | `Gold` | FFC440 | the ticket colour in the world and the UI; `Accent` stays gold |
| Rarity | semantic group | see section 2 | contrast 4.9 to 10.2 on the panel |
| Game bezels | `GameColors` | per game | one table for the cabinets and the UI (see below) |

**Game identity colours are one table** (`VenuePalette.GameColors`): Snake Lime, Snack Drop Sun, Run Escape Purple, Brick Buddies Orange, Basket Toss Orange, Mountain Racers Cyan (their thin glow), Bagel Tennis Coral. Before, 4 of the 6 UI bezel colours disagreed with the world's cabinets (UI: Bagel Tennis cyan, Brick Buddies gold, Run Escape pink, Racers green).

### 6.1 Token-level changes made in this card

`UI.Colors` now reads the palette: Panel, PanelLight, Text, Muted, Ink, Outline, Wood, WoodRim, Pink (= Magenta), Green (= Lime), Violet, Sky, Coral moved to palette values (small shifts toward violet); `Border`, `Primary`, `OnPrimary` and `Frame` were added; `UI.GameColors` reads the shared table; the kit's primary role (`chunkyButton`) and `UI.button` use `Primary` and `OnPrimary`; `UI.stroke()` defaults to `Border`. `tests/adapters/ui-tokens.json` was updated to match.

### 6.2 Screen-level changes for the UI/UX session (not done here; it owns the screens)

1. **Primary actions use `UI.Colors.Primary` and `OnPrimary`** instead of `Accent`: Menus.luau:864-865 (the shop buy button, with its hard-coded `Color3.fromRGB(40, 30, 10)` text and the grey `Color3.fromRGB(80, 80, 90)` disabled state: use `OnPrimary` and `PanelLight` or `Muted`), Boards.luau:133 (active toggle), Mog.luau:243 and 247 (selected move, signature), MogStage.luau (Rematch). Keep `Accent` (gold) for tickets, rewards and the plus button.
2. **Panel strokes and titles:** panel borders are `Border` by default now. Strokes that use `Accent` as decoration (FirstHint.luau:118, Main.client.luau:256, Mog.luau:116 and 276, SnackDrop.luau:282-289, GameShell.luau:76) should be `Border`, or `Frame` (magenta) for the one highlighted element. Titles in `Accent` are fine on reward panels (Gift, Quests, the wheel) and should be `Text` elsewhere, so gold keeps meaning "reward".
3. **Raw colours still in screens** (the spec holds them at today's count and fails if one is added): Menus.luau:507 (a pure black scrim: use `Ink` with transparency), MogSigns.luau:40 and 172, MogStage.luau:41-44 (plinth, dim, ring off: `Trim`, `Chain`, `Wall`), Sprint.luau:41 (held tint: `Gold`), VenueWheel.luau:22 (`GOLD`: `Palette.Gold`).
4. **Game screens** (`Games/*.luau`, local `COLORS` tables) keep their art colours; their frame and bezel come from `UI.GameColors`, which now match the cabinets. When a game screen's art uses a hue near a palette token, take the token.
5. Run the overlap and usability audit and the design lens after recolouring (contrast of text on the new Primary and Panel is checked in the spec; the screens' own text sizes are not).

## 7. Audit of the old colours (before 2026-11-02)

World, large surfaces and clashing accents (file:line are the files before this change; the zone is where it showed):

| Where (zone) | Colour use | Hue | Area | Role | Verdict |
| --- | --- | --- | --- | --- | --- |
| Lobby floor | `LobbyPlan` compass ring and core, runner edges, floor strip (lines 346, 356, 358, 368), `teal` = Mall Teal (47,184,172) | teal | large inlays | floor | cyan on a floor: replaced by Violet |
| Lobby gates, skylights | `LobbyPlan` 248-250, 380-387, 396-402: posts, headers, thresholds and skylight frames in Mall Teal | teal | gate frames, 6 skylight frames, 4 thresholds | big props | replaced by Violet paint |
| Lobby shell | `LobbyDress` `FoodFront`, `FoodLoungeWall` mint (200,228,224), `CafeFront` warm plaster, `ShellLobby` lavender | mint, beige | whole walls | walls | replaced by Lilac and Blush |
| Lobby floor base | `LobbyDress.Floors.Lobby` cream terrazzo (233,226,214) | cream | the promenade | floor | Lilac |
| Food court floor | `LobbyPlan:664` checker `tealFloor` (38,140,134) | teal | a 40 x 40 patch | floor | Violet check |
| Food court | `tealTile` (60,168,160) counter top, 6 table tops, booth tops, wainscot band (`LobbyPlan` 544, 566, 614, 627, 639, 653, 669), `mintTile` back wall (559) | teal, mint | counter, tables, one wall | props, walls | Violet tile, Blush plaster |
| Arcade floor, walls, aisles, ceiling, columns, risers | `VenueV2:56-57, 464, 426` and 13 more: grey blockout (70 to 165) | grey | the whole Arcade and every other zone | floors, walls | no palette at all: now Carpet, Wall, Violet, Ink, Trim |
| Arcade loop | `ArcadeDressPlan:247` LED dashes `neonCyan` (100+ dashes) | cyan | 100+ dashes of 0.6 x 12 | floor accent | Magenta |
| Arcade facade | `ArcadeDressPlan:140, 173, 174`: middle tube and the 72-wide top and bottom frame lines | cyan | 2 x 72 studs and an arch | facade | Coral |
| Joystick light | `ArcadeDressPlan:566` | cyan | a light | glow | Magenta |
| Memphis shapes | `ArcadeDressPlan:310` | cyan | small | accent | Peach |
| Arena | `ArenaKitPlan:79, 136-139, 299` stage lip, screen frame, nosing in `neonCyan` | cyan | thin lines | accent | kept: thin glow lines (allowed) |
| Arena crowd | `ArenaDress:40` one fan tint cyan | cyan | small | clothes | Peach |
| Arena dome ring | `VenueBlockout.Accents.MogArena` cream (255,240,200) | cream | 8 x 46 x 16 translucent | wall | Violet |
| Landmark stand-ins | `VenueBlockout.Accents` (lobby teal, sports cyan, sky lime, orange, magenta, yellow blocks up to 62 studs tall) | mixed | large boxes | big props | bigger than 8 studs: Violet; smaller: the zone accent token |
| Zone data | `ZoneAesthetics` accents Cyan for videoAlley, raceway, sportsCourt; palettes listing Cyan or Teal in 9 subs | cyan | n/a | data | Purple, Cyan (raceway only, a glow), Orange |
| Stations | `VenueV2:102-104` Cyan for racers and Bagel Tennis | cyan | marquees | identity | racers keep Cyan; Bagel Tennis Coral |
| Prize wheel | `Venue.luau` hub and pointer Mall Teal (47,184,172) | teal | small | props | Cyan, small |
| Raw colours | about 190 `Color3.fromRGB` calls across `LobbyDress` (55), `PrizeHallDress` (39), `ArcadeDress` (7), `ArenaDress` (10), `SignStyle` (28, 11 of them measured mesh colours), `UI` (28), `Config` (8), others | all | n/a | n/a | none remain in the venue files except the exempt ones (white and black endpoints of the sign maths, the measured sign areas) |

Count: 34 grey-blockout surface colours in `VenueV2`, about 45 cyan or teal uses on floors, walls, props and trims (lobby 34 lines, food court, LEDs, facade), 12 mint, cream or beige wall and floor colours, plus about 150 hand-typed colours.

UI colour usage (before 2026-11-02, `UI.Colors` and where used):

| Token | Value | Hue | Where | Role | Clash with the world |
| --- | --- | --- | --- | --- | --- |
| `Panel` / `PanelLight` | 1C1A26 / 2C283A | neutral dark | every panel, card, secondary button | surface | grey-navy next to the violet world |
| `Text` / `Muted` | F5F0E6 / AAA5B9 | cream, grey | all text | text | cream is the rejected cliche (design lens 9) |
| `Accent` | FFC440 gold | gold | primary buttons (87 uses in 18 files), highlights, titles, strokes, chips, the HUD plus | action and ticket | gold means tickets in the world; as the primary button it fights the magenta and coral neon |
| `Good` / `Bad` / `Red` / `Blue` / `Badge` | semantic | green, red, blue | states, sides, badges | semantic | none (kept) |
| `Pink` `Cyan` `Green` `Orange` | neon | neon | game bezels and confetti | identity | `GameColors` disagreed with the cabinets for 4 of 6 games |
| `Wood` / `WoodRim` | 462C1E / C48848 | brown | the board-game table | surface | orange-brown next to plum-violet |
| `Violet` `Sky` `Coral` | sticker hues | | HUD doors | sticker | near-duplicates of Purple, a cyan-ish blue, Coral |
| `Config.RarityColors` | grey, blue, purple, gold | | wheel, tiles, reveal | semantic | Rare blue is the nearest to cyan (208 degrees against 186); kept, UI only |
| Stroke default | 504A64 | grey-violet | panel borders | border | slightly off the world's violet |
| Raw colours in screens | about 230 in `Games/*`, `Menus` 3, `MogStage` 3, `MogSigns` 2, others 1 | | | | `Games/*` allowed (own art); the rest ratcheted |

## 8. How to add or change a colour

1. Can an existing token do it? Use it.
2. If not, add the token to `VenuePalette.luau` with a role and a use, and a row to the table in section 2 (hex, role, Color3, contrast on Ink). `tests/specs/venuepalette.spec.luau` fails until both agree.
3. A floor, wall, ceiling, rug or platform takes a `base` or `surface` token. A neon, identity or glow token is for a thin part (a tube, strip, bezel, LED, marquee), a light, or text.
4. A new colour on a UI screen is a `UI.Colors` entry built from a token.
5. Quality lesson: `docs/quality-lessons.md` (2026-11-02, one palette for the whole venue).
