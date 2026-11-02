---
name: hangout-ui-style
description: Board Game Hangout's UI style guide - palette, fonts, text sizes, corner and spacing scales, button roles, panel patterns, touch sizes and motion rules, built on src/client/UI.luau. Use before building or changing any screen, HUD, menu, shop, wheel, toast, results panel or game screen, and when reviewing UI for consistency. It is the project's global design guide (what the roblox-game-ux and roblox-ui-implementation skills call design/DESIGN.md).
---

# Hangout UI style

All UI is built in code with `UI.make` and the helpers in `src/client/UI.luau`, because Rojo syncs scripts only. This guide covers the look. For layout mechanics use `roblox-ui` and `game-ui-ux`. For motion and juice use `game-feel`.

## Look
Use a warm arcade at night: deep navy-purple panels, cream text, and one gold accent for whatever matters most. Shapes are soft and rounded, to match the stylised cartoon 3D models (see the 3D modeler's `projects/board-game-hangout/style.md`). Neon colours are only for a game's identity colour, such as its cabinet glow, and (decided 2026-11-01, D1) for places a player can walk to: pink for the prize wheel, cyan for the arena, orange for the Snack Bar. Never for general chrome. **No plates on the HUD** (decided 2026-11-02): doors are filled, outlined stickers of the thing itself with a word under them, not tiles, discs or plates. HUD icons hop only on an event, never as a loop; a prize wheel never pulses.

## Text budget and immersion (added 2026-11-01: the UI was too text-heavy and too flat)
Players are 9-15, on phones, and often cannot chat. Show, don't tell.
- **Text budget** (words visible at once, not counting item or player names and numbers): the HUD at rest has no sentences and one persistent word per door, at most 6 words on any device (decided 2026-11-02; icon-only doors need a universal symbol and show their name on hover or press-and-hold); a toast or banner at most 6; a button 1 word or an icon; a menu title 3 words or fewer; a whole menu or panel at most 20. No sentence over 8 words in play. At most 3 text sizes per surface. Over budget means cut copy or use a picture, never a smaller font.
- **Every row has a visual** (icon, art, thumbnail, bar, pips). No column of text-only rows, no paragraphs in panels.
- **Immersion:** information lives in the world first (boards, cabinet screens, the prize wheel, the arena screens) and in panels second. Panels look like arcade objects (ticket stubs, marquee bulbs, cabinet bezels, neon trim from `UI.GameColors`, the ticket mascot), not flat dark rectangles. Each surface has one hero visual that is art, not text. Rewards burst and buttons answer with motion and sound. Cover-the-words test: can you tell what it is and what to do without reading?
- **Anti-patterns:** a text label where an icon would do; an emoji as final art; the same grey card for every item; instructions where a demonstration (arrow, beam, pulse) would work; explaining a reward instead of showing it.
- `ui-designer` scores Immersion and Text load and must reach 4 on both; `ui-reviewer` counts the words on the live GUI and looks at a screenshot of every surface.

## Tokens (already in `UI.luau`; add new ones there, never inline)
| Token | Value | Use |
|---|---|---|
| `UI.Colors.Panel` | `#1C1A26` | panel and modal background |
| `UI.Colors.PanelLight` | `#2C283A` | cards, rows and secondary buttons inside panels |
| `UI.Colors.Text` | `#F5F0E6` | main text |
| `UI.Colors.Muted` | `#AAA5B9` | secondary text, captions and disabled text |
| `UI.Colors.Accent` | `#FFC440` | the primary action and the ticket highlight. Use **one primary per screen** |
| `UI.Colors.Good` / `Bad` | `#5AC878` / `#E65050` | success and failure states, and destructive actions |
| `UI.Colors.Red` / `Blue` | `#E13737` / `#3278EB` | player sides in two-player games |
| `UI.Colors.Ink` / `Outline` | `#0C0A16` / `#14101E` | the arcade backdrop of a game screen; dark outlines on kit buttons and pills |
| `UI.Colors.OnAccent` / `White` | `#281E0A` / white | text on an Accent button; white text and gradients |
| `UI.Colors.Pink` / `Cyan` / `Green` / `Orange` | neon | game identity colours (`UI.GameColors`) and confetti only |
| `UI.Font` | FredokaOne | headings, buttons and numbers |
| `UI.BodyFont` | GothamMedium | body copy longer than one line |

Game screens in `Games/` may use their own art colours. Keep them together in a `local COLORS = {...}` table at the top of the file, not scattered as `Color3.fromRGB` calls.

## Scales (pick from these; the code currently uses 11 radii and about 10 text sizes)
- **Text (`MaxTextSize`):** `16` for captions, `20` for body, `26` for buttons, `34` for headings and `48` for big numbers and results. Never go below 16 on phones.
- **World signs (BillboardGui, e.g. the mog cutscene):** pixel-sized, so they stay legible at any distance. Names and callouts use `20`, plaques `26`. The one exception to the scale is the diegetic 3-2-1 countdown of the mog pick, at most `64` px, placed beside the star so it never covers a lantern or a pill.
- **Corner radius (`UI.corner`):**
  - `999` for pills: chips, badges, round buttons
  - `8` for small items: rows, cells
  - `12` for cards
  - `16` for panels and buttons (`Config.UIKit.ButtonRadius`; buttons were 12)
- **Spacing (padding and gaps):** `4`, `8`, `12`, `16` or `24` px.
- **Stroke:** `UI.stroke()` at 2 px on panels only. Don't stroke every nested frame.

## Components
- **Panels:** use `UI.panel(parent, name, maxSize, aspect?)` for every modal. It fills 92% × 88% of a phone screen and caps on larger ones. It has a title row (heading size), content, and one footer row with the actions.
- **Buttons:** one `UI.button` helper with these roles:
  - **primary:** Accent background with dark text, at most one per screen
  - **secondary:** PanelLight background with Text-coloured text and a stroke
  - **quiet:** transparent background with Muted text, for "Close" and "Back"
  - **destructive:** Bad background, which always needs a confirmation step
  - **disabled:** the role's colours at 50% transparency, and `Active = false`

  Every button needs a pressed state, plus a loading state if it waits on the server.
- **Ticket and currency display:** gold ticket icon, then the number from `UI.formatNumber`. When the value changes, count up over about 0.4 s rather than jumping.
- **Toasts:** a short message at the top centre that disappears after about 3 s and never covers a game screen's controls. Use them for rewards, not errors that need a decision.
- **Rewards and results:** show the gain clearly ("+6 tickets"), then the next goal ("12 more for an Epic spin"). See the `player-motivation` skill.

## The game UI kit (`UI.luau`, sizes in `Config.UIKit`)
Game screens, the game shell and results panels use only these parts:
- **`UI.chunkyButton(parent, opts)`:** the button for game screens. `opts.role` is `primary`, `secondary`, `quiet` or `destructive` (same meaning as above); also `text`, `icon`, `size`, `position`, `anchorPoint`, `onClick`. It has a dark outline, a lighter inner rim on its own frame, a top-light gradient, radius 16, FredokaOne and a press pop (0.94 over 0.08 s, back over 0.12 s). It is never smaller than 44 px or 16 px text. `UI.setButtonState(button, "default" | "disabled" | "loading")` sets the other states.
- **`UI.bezel(panel, gameType)`:** the dark arcade frame in the game's identity colour (`UI.GameColors`). This is the only place neon is allowed on a game screen.
- **`UI.pill(parent, icon, value)`:** a rounded readout for score, lives or time; returns `{ frame, set }`. In a shell, use `shell:addPill(icon, value)`; with pills the status line moves to the footer.
- **`UI.countdown(parent, n, onDone)`:** the 3-2-1-GO.
- **`UI.icon(name, size)`:** reads `src/client/Icons.luau`: an uploaded white PNG (`id`) or, until it is uploaded, a glyph. The set: ticket, heart, star, timer, trophy, pause, close, play, arrow, up, sound, help, flag, flame, spinner. Never use an emoji directly in a screen; add it to `Icons`.
- **Results panel:** a big number beside the ticket icon, one primary button, the rest quiet.

## Touch and layout
- **Tap targets are at least 44 px** on the shortest side on phones, with at least 8 px between them.
- Keep the bottom-left (thumbstick) and bottom-right (jump) corners free on touch devices.
- **Use scale (`UDim2.fromScale`) and constraints for layout.** Use pixel offsets only for padding and fixed small elements.
- **Size panels with constraints.** `UISizeConstraint` and `UIAspectRatioConstraint` size panels. Labels use `TextScaled` together with a `UITextSizeConstraint`, which `UI.label` already adds.
- Test every new screen in phone portrait, phone landscape, tablet and desktop with `rbx-device-simulator-lua` before calling it done.

## Device matrix (measure every UI card on these)
| Device | Viewport | Notes |
|---|---|---|
| Phone landscape (iPhone 17 Pro) | 750x381, 323 px usable height | The binding layout. A normal game panel leaves a 256x144 playfield here, so one-player games use the compact shell (`Config.UIKit.CompactHeight`): bigger panel, Forfeit in the header |
| Phone portrait | 401x778 | Playfield is letterboxed; check pills, Forfeit and touch buttons don't overlap |
| Tablet (iPad Pro 13in) | 1375x1032 | Panels cap at their max size; check nothing looks sparse or tiny |
Use `scripts/studio/measure-ui.luau` in a playtest for sizes, text height, off-screen elements and gaps under 8 px.

## Rendering gotchas (Studio)
- A rotated `CanvasGroup` renders wrongly (clips and colours break). Build rotated shapes from plain frames; clip with a still `CanvasGroup` or cover with a ring.
- `UIStroke` on a frame draws outside its bounds, so size a rim ring smaller than the disc it covers.
- Emoji glyphs render (ticket, star, timer, flame, flag) but some symbol arrows do not; use the emoji set in `Icons.luau`, never a bare symbol such as `➜`, `×` or `→` in play text.
- A button's text must fit its size: `TextScaled` with a 16 px floor wraps a word like `JUMP` in a 44 px button. Size buttons for the words.

## Motion
- **Opening and closing:** about 0.15 s, `Quad` easing, `Out` direction. Tween the panel or its `CanvasGroup`, not each child.
- **Reward pop:** about 0.25 s with `Back` easing and `Out` direction (overshoot), only for real rewards.
- **Respect reduced motion.** If `UI.reducedMotion()` (`GuiService.ReducedMotionEnabled`) is on, skip tweens, shakes, particles and count-ups and set the final values directly. Every kit helper, the results panel and the wheels already do; add it to anything else you touch.
- Avoid constant idle motion on menus. Disconnect and cancel tweens when a screen closes.

## Before building a new screen
Write a short brief in the Trello card description, the repo's equivalent of the `design/features/<slug>/design.md` file other skills mention, and get it approved. The brief covers:
- the player's goal
- which components from this guide it uses
- its states: default, empty, loading, error, locked
- its phone and desktop layouts
