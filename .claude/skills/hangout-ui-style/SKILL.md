---
name: hangout-ui-style
description: Board Game Hangout's UI style guide - palette, fonts, text sizes, corner and spacing scales, button roles, panel patterns, door and chip rules, touch sizes and motion rules, built on src/client/UI.luau. Use before building or changing any screen, HUD, menu, shop, wheel, toast, results panel or game screen, and when reviewing UI for consistency. It is the project's global design guide (what the roblox-game-ux and roblox-ui-implementation skills call design/DESIGN.md).
---

# Hangout UI style

All UI is built in code with `UI.make` and the helpers in `src/client/UI.luau` (Rojo syncs scripts only). This guide is the look and the rules; each rule has one home here. Layout mechanics: `roblox-ui`, `game-ui-ux`. Juice: `game-feel`. The reviewer's visual rubric (R1 to R10, sibling parity, label baseline, icon weight, X on dismissibles) is in `.claude/agents/ui-reviewer.md`; the briefs that feed it are written to `docs/ui/<slug>.md` (never into Trello).

## Look
A warm arcade at night: deep navy-purple panels, cream text, one gold accent for whatever matters most, soft rounded shapes to match the cartoon 3D models. Neon is only for a game's identity colour (its cabinet glow) and for places a player can walk to (pink prize wheel, cyan arena, orange Snack Bar), never for general chrome. **No plates on the HUD:** doors are filled, outlined stickers of the thing itself with a word under them, not tiles, discs or plates. HUD icons hop only on an event, never as a loop; a prize wheel never pulses. Chunky: thick dark outlines, big radii, thick button lips, heavy rounded type with an outline (`docs/ui/references/README.md` has the eight patterns to copy).

## Principles with one screenshot test each (R-0059)
`docs/ui/principles.md` has rules P01 to P25 with sources. Use them with the rules on this page. If the two disagree, this page wins.
- **Brief:** name the rule ids that the screen must pass.
- **Build:** run the test of each named rule on your own screenshots on 3 devices before you report.
- **Review:** report each failed test with its rule id and the screenshot. The eyes-on pass on the gate shots uses the same ids.
- **Most missed (2026-11-25):** P01 real state in the shot, P06 full frame on screen, P11 no large empty band, P12 glyph centred in its shape, P15 true value claim, P10 each number has a meaning.

## Text budget and immersion (the one budget; players are 9 to 15, on phones, often without chat)
- Words visible at once, not counting item or player names and numbers: **HUD at rest: no sentences, one word under each door and no other text** (the word count equals the door count; a door never grows a second word); **toast or banner: 6 words at most**; button: 1 word or an icon; menu title: 3 words or fewer; whole menu or panel: 20; no sentence over 8 words in play; at most 3 text sizes per surface. Over budget means cut copy or use a picture, never a smaller font.
- Every row has a visual (icon, art, thumbnail, bar, pips). No column of text-only rows, no paragraphs in panels.
- Immersion: information lives in the world first (boards, cabinet screens, the wheel, the arena screens) and in panels second. Panels look like arcade objects (ticket stubs, marquee bulbs, cabinet bezels, neon trim from `UI.GameColors`), each surface has one hero visual that is art, rewards burst, buttons answer with motion and sound. Cover-the-words test: can you tell what it is and what to do?
- Anti-patterns: a label where an icon would do; an emoji as final art; the same grey card for every item; instructions where a demonstration would work; explaining a reward instead of showing it.

## The HUD set: doors, chips and icons (Daniel, 2026-11-03: sizes out of proportion, some doors labelled and some not, a thin check mark)
Neighbours are designed as one set, and the numbers live in a pure layout module (`DoorLayout`, `AuraLayout`, `CloseLayout`) so a Lune spec holds them (`tests/specs/siblingparity.spec.luau`, `iconweight.spec.luau`).
- **Every door is labelled.** One persistent word under every door; no icon-only doors (hover names are extra, never a substitute). A count or progress mark (the Spin! "20/50", a Gift tick) is a badge on the art and **never moves the label**.
- **One baseline.** Doors in a row, and doors that share an edge, put their words on one baseline (the label is the last line of each door's box).
- **Siblings match.** Chips, pills and readouts in one cluster (the ticket readout and the aura chip) share a height and width unless the brief's sibling table declares and explains a difference; sizes within 10% otherwise. A chip is sized for its content: no empty room inside it, no content touching its edge.
- **Icon weight.** Drawn icons (`client/DrawnIcons`, one 20-unit grid) fill at least 60% of their square; no stroke under 0.09 of the square; a mark that stands alone (tick, plus) is bold, at least 0.2; icons side by side look equally heavy. Never a text glyph or emoji for final art.
- **Pop-ups and banners** are compact (about 60 to 80 px), top-anchored in the slot under the doors row, never over the middle of the screen or the thumb corners; toasts and hints drop below them (`Doors.setTopExtra`).

## Tokens (in `UI.luau`; add new ones there, never inline)
Every `UI.Colors` entry is a token of `src/shared/VenuePalette.luau` (values, roles and contrast numbers: `docs/venue-palette.md`, section "UI"); `tests/specs/venuepalette.spec.luau` fails a raw colour in `UI.luau` or a screen, so add a colour to the palette and that page first. Roles: `Panel` (modal background), `PanelLight` (cards, rows, secondary buttons), `Border` (strokes), `Text` and `Muted`, `Primary` (coral, the one primary action per screen) with `OnPrimary`, `Accent` (gold: tickets and rewards only) with `OnAccent`, `Good` and `Bad`, `Red` and `Blue` (player sides), `Ink` and `Outline` (game backdrop, dark outlines), `Pink`, `Cyan`, `Green`, `Orange` (game identity colours in `UI.GameColors` and confetti only). Fonts: `UI.Font` (FredokaOne) for headings, buttons and numbers; `UI.BodyFont` (GothamMedium) for body copy over one line. Game screens in `Games/` may keep their own art colours in one `local COLORS = {...}` table at the top.

## Scales
- **Text (`MaxTextSize`):** 16 captions, 20 body, 26 buttons, 34 headings, 48 big numbers and results. Never below 16 on phones. World signs (BillboardGui) are pixel-sized: names 20, plaques 26; the mog pick's diegetic 3-2-1 is the one exception, at most 64.
- **Corner radius (`UI.corner`):** 999 pills, chips, badges, round buttons; 8 small items; 12 cards; 16 panels and buttons (`Config.UIKit.ButtonRadius`).
- **Spacing:** 4, 8, 12, 16 or 24 px. One margin of 12 round a panel, 12 between cards, 16 between a block and its button; equal gaps where items are alike.
- **Stroke:** `UI.stroke()` at 2 px on panels only.

## Components
- **`UI.panel(parent, name, maxSize, aspect?)`** for every modal: 92% x 88% of a phone screen, capped on larger ones; title row, content, one footer row of actions. Every window is a cabinet panel with an icon Close.
- **`UI.chunkyButton(parent, opts)`** (`role`: **primary** coral, one per screen; **secondary**; **quiet** for Back; **destructive**, always asks first; `UI.setButtonState(b, "default" | "disabled" | "loading")`). Dark outline, inner rim, top-light gradient, radius 16, FredokaOne, press pop (0.94 over 0.08 s); never under 44 px or 16 px text; every button has a pressed state, and a loading state if it waits on the server.
- **`UI.bezel(panel, gameType)`** (the only neon on a game screen), **`UI.pill(parent, icon, value)`** (a readout, returns `{ frame, set }`), **`UI.countdown`**, **`UI.icon(name, size)`** from `Icons.luau` (never an emoji in a screen).
- **Currency** is a dark capsule with a gold outline, the coin and the number (`UI.formatNumber`, counting up over about 0.4 s), never a gold slab. A 44 px plus beside every ticket balance opens the ticket shop (not for restricted players, while a wheel turns, on a prize reveal or a results card).
- **Toasts** disappear after about 3 s and never cover a game screen's controls. **Rewards and results** show the gain ("+6 tickets") then the next goal ("12 more for an Epic spin"): a big number beside the ticket icon, one primary button, the rest quiet (`player-motivation`).
- One-player games use the compact shell on a phone (`Config.UIKit.CompactHeight`): a normal panel leaves only a 256x144 playfield at 750x381.

## Every optional surface has an X (Daniel, 2026-11-03: "every optional widget needs an exit button")
**Every panel, menu, modal, card, banner or pop-up a player can open or dismiss has a visible X at its own top-right corner.**
- **One helper:** `UI.closeButton(parent, { onClick, name?, inset?, position? })`, numbers in `src/shared/CloseLayout.luau`: a red round cap with the `close` icon, 44 px, `CloseLayout.Inset` (4) from the parent's top and right edges (`inset = 0` inside an already padded parent), `BrickPop` tap sound, the kit's press pop. Never a text-glyph X or a one-off close button.
- **Keep clear of it:** a title in the same row is `CloseLayout.headerWidth(...)` wide at most (`UDim2.new(1, -CloseLayout.reserve(inset), ...)`); a button beside it is at least `CloseLayout.Gap` (8) away; no other control in that corner.
- **It does what the surface's own "no" does** (close, "No thanks", "Cancel", "dismiss for now"); it never commits an action or claims a reward and is never the only way out of a forced choice. Swipe up also closes a top banner; tap-away is for toasts only.
- **Exceptions are listed with a reason in the brief** (`docs/ui/dismiss-x.md` is the audit): mid-match screens, a forced confirmation, a reward being settled, a wheel while it spins (the X is disabled with `UI.setArcadeEnabled`), a notice that clears itself in about 4 s with no action, a surface whose labelled in-card button is the exit.
- **Checks:** `tests/specs/closelayout.spec.luau`, the surface's layout spec, `overlap-audit.luau` (the X carries the attribute `CloseButton`).

## Touch, layout and devices
- Tap targets at least 44 px on the shortest side with 8 px or more between them; the bottom-left (thumbstick) and bottom-right (jump) corners stay free on touch.
- Scale (`UDim2.fromScale`) and constraints (`UISizeConstraint`, `UIAspectRatioConstraint`, `UITextSizeConstraint`) for layout; pixel offsets only for padding and fixed small elements.
- Measure every UI card on all three devices:
| Device | Viewport | Notes |
|---|---|---|
| Phone landscape | 750x381 (323 px usable height) | The binding layout |
| Phone portrait | 401x778 | Playfield letterboxed; pills, Forfeit and touch buttons must not overlap |
| Tablet | 1375x1032 | Panels cap at their max size; nothing sparse or tiny |
`scripts/studio/measure-ui.luau` reports sizes, text height, off-screen elements and gaps under 8 px; `scripts/studio/overlap-audit.luau` reports overlaps, clipping, text fit and the style checks. Both run for every screen state on all three devices.

## Rendering and motion
- A rotated `CanvasGroup` renders wrongly (build rotated shapes from plain frames); `UIStroke` draws outside its frame (size a rim ring smaller than the disc it covers); some symbol glyphs do not render (use drawn icons); a button's text must fit (`TextScaled` with a 16 px floor wraps `JUMP` in 44 px).
- Open and close about 0.15 s, `Quad` `Out`, on the panel or its `CanvasGroup`; reward pop about 0.25 s, `Back` `Out`, real rewards only. With `UI.reducedMotion()` on, skip tweens, shakes, particles and count-ups (every kit helper does). No idle motion on menus; cancel tweens when a screen closes.

## Briefs
A new screen gets a brief in `docs/ui/<slug>.md` and a mockup `docs/ui/<slug>.html` from `ui-designer` (template in `.claude/agents/ui-designer.md`: sibling table, numbers that must hold, layout map, states, copy), approved by Daniel before the build. The Trello card holds a short summary and the paths only.

## No overlap (Daniel, 2026-11-02: elements overlapping "in weird and unpredictable ways")
**No UI element may overlap another unless the design says so.** An intended overlap is a named layer with a reason (a badge on a card corner, a tooltip, the reveal card over the wheel) marked `IntendedOverlap = "<reason>"` (`child:SetAttribute`), matching the brief's list; anything else is a Blocker. Never mark one to silence the audit.
- **Layout by construction:** `UIListLayout`, `UIGridLayout`, `UIPadding` and the constraints; a child of a layout never gets a free `Position`. Free offsets are for the parts of one art object (a wheel's rim and hub, a badge on its card).
- **Regions** (title row, hero, body, footer) tile the panel with 8 px or more between them; `AutomaticSize` and scroll for growing content, never a fixed height under wrapping text. **Safe area:** `ScreenGui.IgnoreGuiInset = false` (phone landscape 750x323, portrait 401x720, tablet 1375x974).
- **Long text and big numbers:** a two-line item name, `1,234,567`, a longer translation: `TextWrapped` with room for two lines, `TextTruncate`, or `TextScaled` with a 16 px floor and a wider box. Text below 16 px is a defect.
- **Every state** (idle, loading, animating, result, error, empty, long text, large numbers, disabled) is laid out and measured on three devices. **Tests required:** each screen with a pure layout gets a spec like `hudlayout.spec.luau` or `menulayout.spec.luau`, asserting zero unintended overlaps on the three devices.

## Usability and consistency rubric (single source; `ui-designer` answers it, `ui-reviewer` scores it)
A failed line is a finding. A failure that makes the action unclear or untappable (U1, U2, U4, U5, U12) is a **Blocker**; any other failed line is a **Major**.
| # | Usability |
|---|---|
| U1 | The purpose is clear in 3 seconds to a first-time player. |
| U2 | One obvious primary action; primary, secondary and destructive look different. |
| U3 | Every button and every door is labelled and says what it does (a word, or an icon everyone knows on a button that is not a door); never a bare "OK". |
| U4 | Taps at least 44 px, 8 px or more apart; the primary action is in thumb reach on a phone. |
| U5 | Nothing important is hidden behind, or pushed off by, another element or the safe area. |
| U6 | Every action answers within 0.1 s: pressed, loading, success, error. |
| U7 | Every state is designed: empty, error, long text, big numbers, disabled with a reason. |
| U8 | No dead ends: a way out or back everywhere (the X rule); sensible keyboard and gamepad focus. |
| U9 | Copy is short, kid-friendly, consistent, inside the text budget. |
| U10 | Numbers and rewards read at a glance (size, contrast, separators, unit). |
| U11 | The player knows what happens next and what it costs before committing (odds and prices shown). |
| U12 | A costly or destructive action asks first or can be undone. |

| # | Look and feel |
|---|---|
| S1 | Real tokens only: `UI.Colors`, fonts, the scales, `Config.UIKit` sizes. |
| S2 | Kit parts only (`UI.panel`, `chunkyButton`, `pill`, `bezel`, `icon`, the arcade kit), in their roles. |
| S3 | Matches two or three named reference screens side by side at the same device: panel treatment, title row, button placement, spacing. |
| S4 | No prototype look: no default Roblox button or font, no mismatched stroke or gradient, no mixed icon styles, no emoji as final art. |
| S5 | The neon-80s arcade feel: trim, bezel, glow, one hero visual that is art. |
| S6 | Motion, sound and feedback follow the shared language (`Sfx` names, press pop, reward pop; reduced motion). |
| S7 | Contrast at least 4.5:1 for text under 24 px (3:1 above); colour is never the only signal. |
| S8 | The polish bar of the top Roblox games (memory `ui-bar-top-roblox-games`): an art director would ship it. |

**Automatic checks** (`scripts/studio/overlap-audit.luau`, tokens in `tests/adapters/ui-tokens.json`, code in `tools/rbxtest/studio/overlap.luau` and `uicheck.luau`): unintended overlaps, clipped and off-screen elements, text overflow, taps under 44 px (U4), text under 16 px, contrast (S7), default button colour and font (S4), fonts and colours outside the tokens (S1), buttons with no text or image (U3). The rest is judged by looking at the contact sheet (reviewer rubric R1 to R10).
