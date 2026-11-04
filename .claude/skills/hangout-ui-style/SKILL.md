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
**One palette for the world and the UI (2026-11-02):** every `UI.Colors` entry is a token of `src/shared/VenuePalette.luau`, documented in `docs/venue-palette.md` (section "UI" has the roles, the contrast numbers and the semantic colours). Add a new colour to the palette and that page first; `tests/specs/venuepalette.spec.luau` fails a raw colour in `UI.luau` or a new raw colour in a screen. The values below are the current ones.
| Token | Value | Use |
|---|---|---|
| `UI.Colors.Panel` | `#1A1430` (palette `Wall`) | panel and modal background |
| `UI.Colors.PanelLight` | `#2C2446` (`Trim`) | cards, rows and secondary buttons inside panels |
| `UI.Colors.Border` | `#503E82` (`Violet`) | panel and card strokes (`UI.stroke()` default) |
| `UI.Colors.Text` | `#F4F0FA` (`Text`) | main text |
| `UI.Colors.Muted` | `#AAA4C8` (`Mist`) | secondary text, captions and disabled text |
| `UI.Colors.Primary` / `OnPrimary` | `#FF705C` (`Coral`) / `#0B0914` (`Ink`) | the primary action (button role `primary`). Use **one primary per screen** |
| `UI.Colors.Accent` | `#FFC440` (`Gold`) | tickets, rewards and the highlight of what matters: gold means tickets, in the world and here |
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
- **`UI.closeButton(parent, opts)`:** the X of every dismissible surface (see "Every optional surface has an X").
- **`UI.icon(name, size)`:** reads `src/client/Icons.luau`: an uploaded white PNG (`id`) or, until it is uploaded, a glyph. The set: ticket, heart, star, timer, trophy, pause, close, play, arrow, up, sound, help, flag, flame, spinner. Never use an emoji directly in a screen; add it to `Icons`.
- **Results panel:** a big number beside the ticket icon, one primary button, the rest quiet.

## Every optional surface has an X (added 2026-11-03: Daniel, "every optional widget needs an exit button, because I don't always want to reach for a button in the top corner")
**Rule: every panel, menu, modal, card, banner or pop-up that a player can open or dismiss carries a visible X at its own top-right corner**, so nobody has to travel to a button at the edge of the screen to put it away.
- **One helper:** `UI.closeButton(parent, { onClick, name?, inset?, position? })` (numbers in `src/shared/CloseLayout.luau`). A red round cap with the `close` icon, 44 px, `CloseLayout.Inset` (4) from the parent's top and right edges (`inset = 0` inside a parent that is already padded, such as `UI.panel` or a cabinet panel's content), the shared `BrickPop` tap sound and the kit's press pop. Never draw an X from a text glyph (`✕`, `×`, `X`) and never build a one-off close button.
- **Keep clear of it:** a title, heading or line in the same top row is `CloseLayout.headerWidth(...)` wide at most (use `UDim2.new(1, -CloseLayout.reserve(inset), ...)`); a button that sits beside it is at least `CloseLayout.Gap` (8) to its left. Never put another control in that corner.
- **It does what the surface's own "no" does:** closing a panel, "No thanks" on a challenge, "Cancel" on a wait, "dismiss for now" on a banner. It never commits an action, never claims a reward, and is never the only way out of a forced choice.
- **Also allowed:** swipe up on a top banner. Tap-away is for toasts only.
- **Exceptions are listed, with the reason, in the card's UI brief** (`docs/ui/dismiss-x.md` is the audit): a surface that must not be dismissed (mid-match screens, a forced confirmation, a reward being settled, a wheel while it spins: the X is disabled with `UI.setArcadeEnabled`), a notice that clears itself in about 4 s or less and offers no action (plain toasts), and a surface whose labelled in-card button already is the exit (Leave, Done).
- **Tournament and other banners** sit in the top slot right under the doors row; toasts and hints drop below a banner (`Doors.setTopExtra`); they hide themselves when what they announce is over and respect `UI.reducedMotion()`.
- **Checks:** `tests/specs/closelayout.spec.luau` (geometry and "uses UI.closeButton"), the surface's layout spec, and `overlap-audit.luau` (the X is tagged with the attribute `CloseButton`).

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
Use `scripts/studio/measure-ui.luau` in a playtest for sizes, text height, off-screen elements and gaps under 8 px, and `scripts/studio/overlap-audit.luau` for overlaps, clipping, text fit and the style checks (see "No overlap" below). Both run for every screen state on all three devices.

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

## No overlap (added 2026-11-02: Daniel saw UI elements overlapping "in weird and unpredictable ways", the prize wheel above all)
**Rule: no UI element may overlap another unless the design says so.** An intended overlap is a named layer with a reason (a badge on a card corner, a tooltip, a glow behind a hero, the reveal card over the wheel). Everything else is a defect, and a Blocker in review.
- **Layout by construction.** Place things with `UIListLayout`, `UIGridLayout`, `UIPadding`, `UISizeConstraint` and `UIAspectRatioConstraint`, so the engine keeps siblings apart. A child of a layout never gets a free `Position`. Free-floating absolute offsets are allowed only for the parts of a single art object (a wheel's rim, bulbs and hub; a badge on its card) and each such object is one declared layer.
- **Mark an intended layer** with the attribute `IntendedOverlap = "<reason>"` on the child (in code: `child:SetAttribute("IntendedOverlap", "badge on the card corner")`). The audit then lists the overlap as intended instead of failing it; the reason must match the "intended overlaps" list in the UI brief. Never mark an overlap to silence the audit.
- **One column of regions.** Divide every screen into named regions (title row, hero, body, footer) that tile the panel with at least 8 px between neighbours; nothing from the body may reach into the footer or the title row. Use `AutomaticSize` and scroll for content that grows, never a fixed height for text that can wrap.
- **Safe area.** Panels stay inside the safe area (`ScreenGui.IgnoreGuiInset = false`: phone landscape 750x323, portrait 401x720, tablet 1375x974). Keep the bottom-left and bottom-right thumb corners free on touch.
- **Long text and big numbers.** Every text has room for its worst case: a long item name (two lines), a number with separators (`1,234,567`), a longer translation. Use `TextWrapped` with a height for two lines, `TextTruncate` for a single line, or `TextScaled` with a `MinTextSize` of 16 and a wider box. Text that shrinks below 16 px is a defect, not a fit.
- **Every state.** Idle, loading, spinning or animating, result, error, empty, long text, large numbers and disabled are laid out and checked, not only the idle one. A reveal or toast that appears over a screen is a layer and is declared.
- **Tests required.** Each screen with a pure layout gets a spec like `tests/specs/hudlayout.spec.luau` or `menulayout.spec.luau`, asserting zero unintended overlaps on the three devices. Every screen state is audited by measurement on all three devices with `scripts/studio/overlap-audit.luau` (see `docs/testing.md`, layer L4), never by eye.

## Usability and consistency rubric (single source; ui-designer answers it, ui-reviewer scores it)
Score every screen and every state on all three devices. A failed line is a finding. Severity: a failure that makes the action unclear or untappable (U1, U2, U4, U5, U12) is a **Blocker**; any other failed line is a **Major**, except where it says Minor. A screen that fails the style match (S1 to S8) is a **Major**.

**Usability**
| # | Line |
|---|---|
| U1 | The screen's purpose is clear in 3 seconds, to a first-time player. |
| U2 | One obvious primary action; primary, secondary and destructive look different (button roles). |
| U3 | Every button is labelled and says what it does (a word or an icon that everyone knows); never a bare "OK" or an unmarked glyph. |
| U4 | Tap targets are at least 44 px (88 px hit boxes where the project uses them) with 8 px or more between them; the primary action is inside the thumb reach on a phone. |
| U5 | Nothing important is hidden behind, or pushed off by, another element or the safe area (see "No overlap"). |
| U6 | Every action answers within 0.1 s: pressed, loading, success and error states. |
| U7 | Every state is designed: empty, error, long text, big numbers, and disabled with a reason shown. |
| U8 | No dead ends: a clear way out or back on every screen; keyboard and gamepad focus order is sensible. |
| U9 | Copy is short, kid-friendly and consistent with the rest of the game (the text budget). |
| U10 | Numbers and rewards are readable at a glance (size, contrast, separators, the unit beside the number). |
| U11 | The first-time player knows what happens next and what it costs, before committing (odds and prices shown). |
| U12 | A mistake can be undone or confirmed: a destructive or costly action asks first. |

**Look and feel**
| # | Line |
|---|---|
| S1 | Real tokens only: `UI.Colors`, `UI.Font` and `UI.BodyFont`, the text, corner and spacing scales, `Config.UIKit` sizes (no inline colours, no off-scale sizes). The audit reports palette and font strays. |
| S2 | Kit parts only: `UI.panel`, `UI.chunkyButton`, `UI.pill`, `UI.bezel`, `UI.icon` and the arcade kit, in the roles this guide gives them. |
| S3 | It matches two or three existing reference screens at the same device, side by side: same panel treatment, title row, button placement and spacing. Name the references. |
| S4 | No prototype-looking element: no default grey Roblox button, no default font, no unstyled text, no mismatched stroke or gradient, no mixed icon styles, no emoji as final art. |
| S5 | The neon-80s arcade feel: trim, bezel, glow, one hero visual that is art, not text. |
| S6 | Motion, sound and feedback follow the shared language (`Sfx` names, the press pop, the reward pop; reduced motion respected). |
| S7 | Contrast is at least 4.5:1 for text under 24 px (3:1 above), and colour is never the only signal. |
| S8 | It meets the polish bar of the top Roblox games (memory `ui-bar-top-roblox-games`): a studio art director would ship it. |

**Automatic checks** (`scripts/studio/overlap-audit.luau`, tokens in `tests/adapters/ui-tokens.json`, code in `tools/rbxtest/studio/overlap.luau` and `uicheck.luau`): unintended overlaps, clipped and off-screen elements, text overflow (TextBounds against the label), tap targets under 44 px (U4), text under 16 px, text contrast below 4.5:1 (3:1 from 24 px; a disabled look at 40% text transparency is exempt) (S7), the engine's default button colour and font (S4), fonts and colours outside the token list (S1), and buttons with no text or image (U3). The rest of the rubric is judged by the reviewer looking at the screen.
