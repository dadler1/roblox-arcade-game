# Card pack: Fix: Fizz Float gets its tile on the Earned-today pool card
Slug: fix-fizz-float-pool-tile · Trends brief: n/a (fix) · Date: 2026-11-16
Requirements: R-0048, R-0027
Lane: Fix · Product lane: ui · Risk: normal · Source: Backlog card 264, `docs/reviews/overnight-merge-verify.md`

## Requirements covered
| Id | Criterion served (Daniel's verbatim words are in the ledger) | Check |
|---|---|---|
| R-0048 | criterion 4: Fizz Float joins the pool | the card lists every game that pays through the pool; `PoolLayout.Games` includes `FizzFloat`, `poollayout.spec` covers it |
| R-0027 | its ticket payout joins the progression design (Daniel, 2026-11-15: Fizz Float pays tickets through the shared pool) | tile shows the Fizz Float name and its used-of-share count |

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
Lessons: 2026-11-04 "games share one art system"; 2026-11-13 Fizz Float mockups pixelated consistently (the tile uses the arcade icon set, drawn in code).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-16 (PO, from the verifier finding; no mockup needed, see Verdict) |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-16: fix wave plan approved in chat (three Sonnet builders in group 1, tile ticket in group 2) |
| Built (commit hash) | [x] c8af2c2 (2026-11-16, owner fix-fizz-tile) |
| Code review (docs/reviews/fix-fizz-float-pool-tile-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
`src/shared/PoolLayout.luau` (the `Games` list and the name table), `src/client/Progress.luau` (tile icon, only if a new icon is needed), `src/client/DrawnIcons.luau` or the existing icon module (only if the other tiles use one per game), `tests/specs/poollayout.spec.luau`, `tests/specs/progressui.spec.luau`. Claim these. Runs after `fix-earned-card-over-battles` (same `Progress.luau`).

## Acceptance criteria
1. [spec] `PoolLayout.Games` lists `FizzFloat` with its display name "Fizz Float" and the tile reads its full-rate share from `Config.Payouts.ArcadePool.Share.FizzFloat`. (R-0048.4)
2. [spec] The grid still fits: with six pool games the card height and tile size satisfy the existing fit rules for 750x381 (323 px usable) and 401x778; the spec checks the numbers, not only the count. (R-0048 UI)
3. [spec] A new game added to `Config.Payouts.ArcadePool.Share` and missing from `PoolLayout.Games` fails a spec (so the tile cannot be forgotten again).
4. [ui] The tile uses the same art system as its siblings (drawn icon, no emoji or text glyph) and shows the used count after a Fizz Float run in a playtest.

## Test plan
| Criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1, 2, 3 | L1 | `lune run tests/run poollayout`, `lune run tests/run progressui`, `lune run tests/run economy` | build report | [ ] |
| 4 | L4 | `scripts/studio/measure-ui.luau` on three devices | `docs/reviews/overnight-merge-verify/phone750-earned-today-card.jpg` is the baseline | [ ] (verifier) |

## Hand-off
- Done: c8af2c2. `PoolLayout.Games` and `GameNames` list `FizzFloat` / "Fizz Float" (sixth tile); `Progress.luau` already builds tiles from `PoolLayout.tiles`, so it needed no edit. Specs: Fizz Float listed, named, share 20 read from config; every `ArcadePool.Share` game must be in `Games` (criterion 3); exact card numbers (750x381: 2 rows, 284 px of 323; 401x778: 2 columns, 3 rows, 348 px); `progressui` pins that the card takes its tiles from `PoolLayout.tiles`. `poollayout` 280, `progressui` 33, `economy` 411 checks pass; the commit hook ran the whole suite. Criteria 1, 2, 3 met. Report: `docs/reviews/fix-fizz-float-pool-tile-build.md`.
- Unverified: criterion 4 (the Studio look on three devices, the tile after a Fizz Float run). Open question for the PO: criterion 4 says "drawn icon" and "used count", but the five existing tiles are text only (name plus "Full rate" / "Half rate", no icon, no count); Fizz Float matches them. No criterion was changed.
- Files held: none after release.
- Next session needs: code review, then the verifier's measure-ui pass.
- Outstanding items: decision on icons and used counts for all six tiles (see Unverified).

## Verdict
ready to approve. Finding 2 of `docs/reviews/overnight-merge-verify.md`. 1) Small data fix plus a guard spec. 2) Six tiles must still fit phone landscape. 3) Sequenced after the battle fix because both touch `Progress.luau`.
