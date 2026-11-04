# UI references from top Roblox games (Daniel, 2026-11-02)

Daniel supplied three screenshots as the standard to build against. Every `ui-designer` and `ui-reviewer` brief names which of these
patterns it uses. The files sit beside this note.

| File | What it shows |
| --- | --- |
| `top-game-1.png` | A pet game's Shop window (light-blue panel, a tilted title tab with a cart icon, a red X, a green "Unlock" button per row, a grey "Odds" button under it, offer banners down the left, a countdown tag) |
| `top-game-2.webp` | The same game's HUD: currency counters as white ribbons with big icons at the top right, a column of big labelled sticker buttons down the right edge (Shop, Dress Up, Guide, Friends) with a red "!" badge, an action prompt at the bottom |
| `top-game-3.png` | A second game's Shop: a teal panel with a tilted title tab, chunky tab buttons (the selected one lit), item cards with a tilted tag ("Robux · Best deal"), a big tan buy button with the price, a red X |

## What makes them work (the patterns to copy, not the colours)

1. **Colour has a meaning.** Green is buy or go, red is close, grey is secondary or info, blue or teal is the frame. One look at a window
   tells you what to press. Ours: coral primary, violet secondary, red close, and nothing else competing.
2. **Everything is chunky.** Thick dark outlines (3 to 4 px), big corner radii, thick bottom lips on buttons, heavy rounded type with an
   outline or drop shadow so it reads on any colour. Text is large and sits on a coloured block, never loose on the panel.
3. **The title is an object.** A tilted tab or ribbon that overhangs the panel edge, carrying a big icon and the window name. It makes
   the window feel built, not drawn.
4. **Cards are blocks of colour with big art.** Each item is a bright card: a large picture, a one-line name or benefit, one button.
   Rows are not grey rectangles with small text.
5. **Tilted tags add life.** Small ribbons set a few degrees off square carry the offer words ("Best deal", "Popular", countdowns) and
   badges (a red "!" dot, a count). Nothing is perfectly aligned and square.
6. **The price is part of the button.** A currency icon and the number sit inside the buy button, big.
7. **HUD buttons are stickers.** A big icon with its word under it in outlined type, no panel behind it, stacked in a column on the
   screen edge, with a badge when something is waiting. Counters are ribbons or pills with the icon larger than the text.
8. **Negative space is tight but even.** Cards touch in a regular grid with a small, equal gap; panels have an even, small margin; the
   big shapes carry the weight, not empty room.

## How we adapt them (our world is a dark neon arcade, not a daylight park)

- Keep the dark violet panels: they match the venue. Put the saturated colour in the **blocks inside them**: item cards, tab buttons,
  the title tab, buy buttons, ribbons. The frame is a neon trim in the window's colour.
- Palette tokens only (`UI.Colors`, `VenuePalette`). Meaning colours: Primary (coral) buy or go, Secondary (lit violet) other actions,
  `Bad` red close, Good green only for "done" states, Accent gold only for tickets.
- Outlined type: white or cream text with a thick dark `UIStroke` on every title, price and button word.
- Tilted tags: `Rotation` of 3 to 6 degrees on ribbons and tabs; they are art, declared `IntendedOverlap` where they overhang a panel.
- Never copy their art or layouts exactly (CLAUDE.md: games are original); take the principles above.

## The library by category (added 2026-11-03, card style-guides)

Every `ui-designer` brief and every `ui-reviewer` report names the reference it was built and judged against, by the file in the "Reference" column. A category without a reference has to be filled in before work in it starts: **Daniel chooses the images** (the agents cannot judge taste for him); only images he supplies or approves go in this folder, and nothing is copied exactly (CLAUDE.md: games are original). Each reference lists the **three patterns to copy**.

| Category | Reference | Three patterns to copy | Status |
| --- | --- | --- | --- |
| HUD corners | `top-game-2.webp` | 1. currency counters as ribbons or pills with an icon larger than the text; 2. a column of labelled sticker buttons on one edge, no panel behind, a red badge when something waits; 3. one action prompt at the bottom, the thumb corners kept clear | have |
| Door rows (the HUD sticker row) | `top-game-2.webp` (the right-hand column) | 1. every sticker has an icon **and** its word; 2. equal size and equal spacing along the row; 3. the badge or count sits on the corner and never moves the label | have (a closer still of a row of equal labelled stickers would help) |
| Pop-ups and windows | `top-game-1.png`, `top-game-3.png` | 1. a tilted title tab that overhangs the panel; 2. a red round X on the panel's top-right corner; 3. colour-block cards with one big button each | have |
| Arcade cabinets (in the venue, and the screen frame in a game) | `arcade-cabinet-1.jpg` (Daniel, 2026-11-03: a retro racing game shown inside a real cabinet, from a Yakuza game) | 1. the game screen sits centred inside a visible cabinet bezel (dark plastic surround, rounded screen window, slight inner shadow) instead of filling the whole panel; 2. parts of the cabinet show around the screen (side panels, marquee, control-panel edge) so the player feels seated at a machine; 3. the HUD is chunky, outlined, colour-coded lettering: TIME, SCORE and LAP as coloured plates with white outlines and big numbers on one top row, speed and stage along the bottom | have (one still; Daniel supplies more) |
| Mini-game screens | none yet | to fill: a poppy field with layered background, outlined chunky objects, and a score pop and burst on every point | **pending: Daniel** |
| Doorway neon signs | none yet | to fill: a lit tube frame, a sign naming the room beyond, readable at a distance in the dark | **pending: Daniel** |
| Glass | none yet | to fill: a tinted pane with a lit edge and a band, clearly not an open doorway | **pending: Daniel** |

How to add one: save the still as `docs/ui/references/<category>-<n>.png` (or `.webp`), add its row above with the three patterns, and note in one line which of ours it informs (`docs/ui/arcade-game-style.md` for game screens, `docs/venue-visual-guide.md` for the venue). Do not commit images that came from a source Daniel has not approved.

- `thin-ice-arcade-ui.jpg` (Daniel, 2026-11-04): Club Penguin's Thin Ice. The model for arcade game screens: the cabinet is visible around the game, the game fills about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style. Requirement R-0033.
