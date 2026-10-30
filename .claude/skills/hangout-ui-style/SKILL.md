---
name: hangout-ui-style
description: Board Game Hangout's UI style guide - palette, fonts, text sizes, corner and spacing scales, button roles, panel patterns, touch sizes and motion rules, built on src/client/UI.luau. Use before building or changing any screen, HUD, menu, shop, wheel, toast, results panel or game screen, and when reviewing UI for consistency. It is the project's global design guide (what the roblox-game-ux and roblox-ui-implementation skills call design/DESIGN.md).
---

# Hangout UI style

All UI is built in code with `UI.make` and the helpers in `src/client/UI.luau`, because Rojo syncs scripts only. This guide covers the look. For layout mechanics use `roblox-ui` and `game-ui-ux`. For motion and juice use `game-feel`.

## Look
Use a warm arcade at night: deep navy-purple panels, cream text, and one gold accent for whatever matters most. Shapes are soft and rounded, to match the stylised cartoon 3D models (see the 3D modeler's `projects/board-game-hangout/style.md`). Neon colours are only for a game's identity colour, such as its cabinet glow, never for general chrome.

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
| `UI.Font` | FredokaOne | headings, buttons and numbers |
| `UI.BodyFont` | GothamMedium | body copy longer than one line |

Game screens in `Games/` may use their own art colours. Keep them together in a `local COLORS = {...}` table at the top of the file, not scattered as `Color3.fromRGB` calls.

## Scales (pick from these; the code currently uses 11 radii and about 10 text sizes)
- **Text (`MaxTextSize`):** `16` for captions, `20` for body, `26` for buttons, `34` for headings and `48` for big numbers and results. Never go below 16 on phones.
- **Corner radius (`UI.corner`):**
  - `999` for pills: chips, badges, round buttons
  - `8` for small items: rows, cells
  - `12` for buttons and cards
  - `16` for panels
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

## Touch and layout
- **Tap targets are at least 44 px** on the shortest side on phones, with at least 8 px between them.
- Keep the bottom-left (thumbstick) and bottom-right (jump) corners free on touch devices.
- **Use scale (`UDim2.fromScale`) and constraints for layout.** Use pixel offsets only for padding and fixed small elements.
- **Size panels with constraints.** `UISizeConstraint` and `UIAspectRatioConstraint` size panels. Labels use `TextScaled` together with a `UITextSizeConstraint`, which `UI.label` already adds.
- Test every new screen in phone portrait, phone landscape, tablet and desktop with `rbx-device-simulator-lua` before calling it done.

## Motion
- **Opening and closing:** about 0.15 s, `Quad` easing, `Out` direction. Tween the panel or its `CanvasGroup`, not each child.
- **Reward pop:** about 0.25 s with `Back` easing and `Out` direction (overshoot), only for real rewards.
- **Respect reduced motion.** If `GuiService.ReducedMotionEnabled` is on, skip tweens and set the final values directly. The current code doesn't do this yet, so add it when touching a screen.
- Avoid constant idle motion on menus. Disconnect and cancel tweens when a screen closes.

## Before building a new screen
Write a short brief in the Trello card description, the repo's equivalent of the `design/features/<slug>/design.md` file other skills mention, and get it approved. The brief covers:
- the player's goal
- which components from this guide it uses
- its states: default, empty, loading, error, locked
- its phone and desktop layouts
