# Preferences: ui lane

Daniel's standing preferences for screens, HUD, menus, wheels, toasts, results and game screens. The PO reads this page at session start and pastes the **Brief slice** into every ui-lane ticket brief. Daniel's corrections go into the **Corrections log** in the same turn he gives them. Sources: memory notes `ui-bar-top-roblox-games`, `feedback-ui-centred-spaced-fun`, `phone-landscape-first`; rows of `docs/quality-lessons.md` (dated, named below); `hangout-ui-style`.

## Brief slice

Paste this block into a ui-lane brief. Name the lesson rows by date and quote; do not copy their text.

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Look at it before presenting it (2026-11-18).** Daniel finds off-centre and empty elements by eye in seconds. Every ui build opens its own screenshots (three sizes) and fixes what it sees before reporting; the reviewer and the PO open them too (`docs/workflow.md`, "Look before you present"). Lessons row 2026-11-18.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise. **One style only (Daniel, 2026-11-13): every element of an arcade game screen is pixel art on one pixel grid at one pixel scale (sprites, icons, plates, bars, keys, frames and text); never mix pixel sprites with smooth vector shapes, gradients, soft shadows, glossy highlights or anti-aliased curves. Mockups are drawn from pixel maps with crisp edges, not from smooth SVG.**
- **The aura battle is a world scene, not an arcade screen (Daniel, 2026-11-12).** It shows the real player models (their hats, back items, pets and emotes) in the venue with the camera panning around them as the Mog cutscene does today: the battle is where players show their cosmetics off. No drawn or cartoon stand-in figures, no cabinet bezel, no console that fills the bottom of the screen. The UI is a light overlay on the live 3D view (Leave, Report, round score, the stop control) in the window-family sticker style, translucent where it can be, and every state is judged on a capture of the real scene. The retro arcade rule above applies to arcade games only.
- **Keyboard keys (Daniel, 2026-11-13):** never use Space as an exit, leave or confirm key: it is the jump key. Esc opens the Roblox menu and a script cannot take it over, so it is not used either; the keyboard Exit shortcut is X (gamepad B) beside an on-screen Exit button.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

## Rules Daniel has stated (with dates)

| Date | Rule |
| --- | --- |
| 2026-11-02 | Buttons must meet the polish of top Roblox games and tell the player what they do before pressing. Prototype-feeling UI is rejected. |
| 2026-11-02 | UI looked "colorless and boring", buttons "not fun to press": saturated colour in the blocks, chunky outlines, bounce. |
| 2026-11-02 | New elements are centred (measured), have appropriate negative space and feel fun for a young audience. |
| 2026-11-02 | Wherever the ticket count shows there is a plus button to the Robux purchase. |
| 2026-11-03 | Optional widgets have an exit button; the tournament pop-up sits at the top and is easy to dismiss. |
| 2026-11-04 | A readout reserves its own box; the number never shrinks below 20 px; 123,456 shows as 123K. |
| 2026-11-04 | A tooltip says something the label does not, or it does not exist. |
| 2026-11-04 | Tick, plus and cross are stickers (outlined, filled, rounded), not strokes. |
| 2026-11-04 | A player plate has a hierarchy: title large on top, score separate below. |
| 2026-11-04 | Door and sign labels say what the thing does in a child's words ("Battle"). |
| 2026-11-04 | Menu categories live in a vertical rail; no sideways scrolling. |
| 2026-11-04 | All arcade games share one art system and one shell; objectives are clear in five seconds. |
| 2026-11-04 | A battle screen shows one decision at a time (open: the live screen does not yet). |

## Decisions Daniel made (policy calls are his)

- 2026-11-03: the Spin button halo pulses while a first wheel is affordable, an exception to "a prize wheel never pulses" (`docs/ui/hud-doors.md`).
- Daniel approves mockups with the spec; the visual gate after the build is `ui-reviewer`'s, not his.

## Corrections log

Written by the PO in the turn Daniel gives the correction. Format: date, what he said (short), what changed on this page, requirement id.

| Date | Correction | Change here | Req |
| --- | --- | --- | --- |
| 2026-11-04 | (seeded from memory notes and lessons rows) | whole page | none |
| 2026-11-04 | "[the diagrams] look rudimentary ... circular shapes take away from the arcade aesthetic ... every UI component a rectangle nested in a rectangle feels unprofessional"; "study [pac-man, galaga, pong, donkey kong] ... It should all feel retro" | Brief slice: new bullet "Arcade game UI is retro"; lessons row added | R-0033 (proposed) |
| 2026-11-04 | "no need for a box that shows your own name and portrait ... don't line up all of the buttons ... at the top ... Refer to existing retro games ... negative space ... turn ring doesn't need a little face ... keep the UI simple" | Brief slice retro bullet extended (layout, no name box, simple turn ring) | R-0033 |
| 2026-11-04 | "snack drop is the best looking game UI so far, but the octagonal button ... feels out of place ... I would like the game screen to be a bigger part of the UI ... different sized texts for different UI elements of the same type feels off-putting ... some UI elements feel completely redundant, like the two images of the snake eating the apple" | Brief slice retro bullet extended (big game screen, one text size per type, no redundant elements, matching controls) | R-0033 |
| 2026-11-04 | "[v4] spacing a lot better, but the UI feels too congested on the left and right side ... distracting and the user's focus is taken away from the center of the screen" | Brief slice retro bullet extended (calm sides, focus on the centre) | R-0033 |
| 2026-11-04 | "still sporadically laid out ... not visually appealing ... Snake phone landscape: a ton of underutilized negative space ... looks like elements are flat out missing ... doesn't look complete" | Brief slice retro bullet extended (complete screens, grouped HUD) | R-0033 |
| 2026-11-12 | "this is all wrong. The aura battle shouldn't be an arcade game like everything else, it should still show the real player models and have the camera panning around them like before - its an opportunity for players to use their cosmetics and show them off." | Brief slice: new bullet "The aura battle is a world scene"; lessons row added; R-0043 mockup (console, drawn figures) rejected | R-0043 |
| 2026-11-13 | "the fix float game mockups are inconsistent style-wise and need a slight rework. It uses combinations of pixelated and non-pixelated elements. It should be consistently pixelated - as should other arcade games." | Brief slice: the retro bullet now says one pixel grid and scale, no smooth vector mixed in; lessons row added; Fizz Float mockup redrawn | R-0027 |
| 2026-11-13 | "never make space exit, make it esc, but otherwise its fine." (on the bumper cars keyboard Exit shown as Space) | Brief slice: new bullet on keyboard keys; Exit key is X; lessons row added | R-0044 |
| 2026-11-18 | "there are a lot of issues with the UI having off-center elements. These things are easily detectible if you were to just review a screenshot of the ga..." | Brief slice bullet "Look at it before presenting it"; rule in `docs/workflow.md` Visual gate; ui-reviewer R12 | none yet |
| 2026-11-25 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." "The Today 0/90 widget ... looks awkward in its positioning"; "The Plus next to the 520 tickets ... is off-center from the circle it's in"; "The spin button at the bottom of the screen is awkwardly positioned"; "The tables with board games on them are empty" | Lessons row added. Gate shots need unique codes and groups. Claude reviews every shot against `docs/ui/principles.md` before Daniel sees a build. | R-0057 to R-0063 |
