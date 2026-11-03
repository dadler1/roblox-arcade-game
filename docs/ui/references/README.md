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
