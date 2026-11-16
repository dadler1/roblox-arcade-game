# Card pack: Fix: the Earned-today card steps aside when an aura battle starts
Slug: fix-earned-card-over-battles · Trends brief: n/a (fix) · Date: 2026-11-16
Requirements: R-0043, R-0048
Lane: Fix · Product lane: ui · Risk: normal · Source: Backlog card 263, `docs/reviews/overnight-merge-verify.md`

## Requirements covered
| Id | Criterion served (Daniel's verbatim words are in the ledger) | Check |
|---|---|---|
| R-0043 | criteria 3 and 4: the battle UI and its overlay fit on four devices | the card must not sit under the overlay; measured on 750x381 and 401x778, `progressui.spec` case added |
| R-0048 | UI: the progress bar and card clean on three devices | the card is closed (or never opened) while a battle is on screen; reopens by the bar afterwards |

(Daniel's words for each id are in `docs/product/ledger.json`; this pack is a fix from the verifier's finding and changes no criterion.)

## Preferences and lessons applied
Paste this block into a ui-lane brief. Name the lesson rows by date and quote; do not copy their text.

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise. **One style only (Daniel, 2026-11-13): every element of an arcade game screen is pixel art on one pixel grid at one pixel scale (sprites, icons, plates, bars, keys, frames and text); never mix pixel sprites with smooth vector shapes, gradients, soft shadows, glossy highlights or anti-aliased curves. Mockups are drawn from pixel maps with crisp edges, not from smooth SVG.**
- **The aura battle is a world scene, not an arcade screen (Daniel, 2026-11-12).** It shows the real player models (their hats, back items, pets and emotes) in the venue with the camera panning around them as the Mog cutscene does today: the battle is where players show their cosmetics off. No drawn or cartoon stand-in figures, no cabinet bezel, no console that fills the bottom of the screen. The UI is a light overlay on the live 3D view (Leave, Report, round score, the stop control) in the window-family sticker style, translucent where it can be, and every state is judged on a capture of the real scene. The retro arcade rule above applies to arcade games only.
- **Keyboard keys (Daniel, 2026-11-13):** never use Space as an exit, leave or confirm key: it is the jump key. Esc opens the Roblox menu and a script cannot take it over, so it is not used either; the keyboard Exit shortcut is X (gamepad B) beside an on-screen Exit button.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.
Lessons: 2026-11-03 HUD overlaps and "does not look like the mockup".

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-16 (PO, from the verifier finding; no mockup needed, see Verdict) |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-16: fix wave plan approved in chat (three Sonnet builders in group 1, tile ticket in group 2) |
| Built (commit hash) | [x] see Hand-off / git log |
| Code review (docs/reviews/fix-earned-card-over-battles-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
`src/client/Main.client.luau` (where a battle start already closes other panels; near the `Progress.close()` call at the game-start path and the `Modal.watch("progress", ...)` line), `src/client/Progress.luau` (only if `Progress.setBarVisible` or a new `Progress.close` caller is needed), `tests/specs/progressui.spec.luau`. Claim `src/client/Main.client.luau`, `src/client/Progress.luau`, `tests/specs/progressui.spec.luau`. No `Config.luau` change expected.

## Acceptance criteria
1. [spec][ui] When an aura battle starts (casual, tournament, practice bot), the Earned-today card and the Mastery window close, the same way they close when a game starts. (R-0043.3, R-0048 UI)
2. [spec] While the battle is on screen the earned-today bar stays hidden through `HudStepAside` like under any other game; it returns after the Final panel closes. (R-0048 UI)
3. [ui] On 750x381 and 401x778 the Leave, Stop and meter controls do not touch or overlap any progress window at any beat (battle start, round 1, Final). Measured with `scripts/studio/measure-ui.luau` after the change. (R-0043.3, .4)
4. [spec] A spec case fails if the battle-start path no longer calls `Progress.close()`.

## Test plan
| Criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1, 2, 4 | L1 | `lune run tests/run progressui` | build report | [ ] |
| 3 | L4 | `scripts/studio/measure-ui.luau` on 750x381 and 401x778, a casual battle | `docs/reviews/overnight-merge-verify/phone750-battle-start-card-open.jpg` is the failing baseline | [ ] (verifier) |

## Hand-off
- Done: `Main.client.luau` closes the Earned-today card and the Mastery window on the battle's MogState start (casual, tournament, practice bot); the bar already hides with the Hud gui for the whole battle and returns when the cutscene finishes; spec cases in `progressui.spec` (mutation-checked). Report: `docs/reviews/fix-earned-card-over-battles-build.md`.
- Unverified: criterion 3 (Leave, Stop and meter clear of any progress window on 750x381 and 401x778 at every beat), a Studio measurement for the verifier.
- Files held: none after commit (claims released).
- Next session needs: code review, then the verifier's `measure-ui.luau` run on a casual battle.
- Outstanding items: none.

## Verdict
ready to approve. Finding 1 of `docs/reviews/overnight-merge-verify.md`. 1) A small fix, one start-of-battle hook. 2) Builders do not use Studio; the verifier re-measures. 3) No mockup: nothing new is drawn, a window closes.
