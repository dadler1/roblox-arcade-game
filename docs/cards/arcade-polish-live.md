# Card pack: Arcade polish 2: intro cards for Brick Buddies and Bagel Tennis, Bagel Tennis table, labels or removal of unexplained meters (F4, F5, F6)
Slug: arcade-polish-live · Trends brief: current (review by 2026-12-31) · Date: 2026-11-05
Requirements: R-0033, R-0024
Lane: UI (Fix lane, short form) · Product lane: ui · Risk: **Risk high for the Basket Toss file** (client-replay game): Opus review plus `replaycontract` mutation proof; the other two files normal
Master design: approved mockup v9 (`docs/ui/arcade-hud-juice.html`, brief `docs/ui/arcade-hud-juice.md`, style `docs/ui/arcade-retro-style.md`); rubric `docs/product/arcade-retro-rubric.md`; the verifier's findings `docs/reviews/arcade-refresh-verify.md` (the polish wave Daniel approved on 2026-11-05: "Polish wave for findings 1 to 6 and 8"). Hand-offs of the build tickets: `docs/cards/arcade-hud-juice.md`, `arcade-live-finish.md`, `arcade-replay-2d.md`, `arcade-replay-3d.md`.

## Requirements covered
| Id | Daniel's words | Criterion (from the ledger) |
|---|---|---|
| R-0033 | "The diagrams you showed me still look rudimentary. I really don't like the basic shapes being used, and the circular shapes take away from the "arcade" aesthetic. It instead looks like a kid's first game in roblox. Also, All of the buttons and panels look way too basic. Having every UI component loo..." (full words in the ledger) | (4) Nothing feels flat: every UI element pops (depth, motion or feedback) so it is fun to engage with; (11) Every element has a function: no decorative or duplicate elements (for example the same hero art on both sides) |
| R-0024 | "the arcade games' UI, look and feel, and even the objectives of some games feel bland and not exciting, and because the art style is so inconsistent between games it looks unprofessional..." (full words in the ledger) | (2) A child understands each objective in five seconds without reading; each game has a distinct hero visual |

## Findings to fix (verifier, 2026-11-05)
- F4 Brick Buddies and Bagel Tennis have no intro card (`shell:intro` is never called). Evidence: `docs/reviews/arcade-refresh-verify/750x381-brickbuddies-start-no-intro-card.jpg`, `750x381-bageltennis-start-no-intro-card.jpg`.
- F5 The Bagel Tennis table renders as large flat teal rectangles on a flat blue plane (the known `tableTile` defect): it must look like an air hockey table (rim, air holes, depth). Evidence: `750x381-bageltennis-mid-their-point.jpg`, `1375x1032-bageltennis-mid.jpg`.
- F6 Basket Toss's blue tick bar and grey power bar are unlabelled; Brick Buddies' heart and flame counters read as duplicates; the striped side columns carry no function. Evidence: `1375x1032-baskettoss-mid.jpg`, `750x381-brickbuddies-level2.jpg`.

## Preferences and lessons applied
Paste this block into a ui-lane brief. Name the lesson rows by date and quote; do not copy their text.

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons (`docs/quality-lessons.md`): 2026-11-04 retro direction, layout, focus, stage size and text size rows; 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-02 overlap audit on every state.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-05 |
| Approved by Daniel (in chat) | [x] 2026-11-05: polish wave for findings 1 to 6 and 8, as recommended |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/arcade-polish-live-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| Re-judge A1 to A15 (Haiku, built screens, banner closed and open) | [ ] |
| Verified by the verifier lane | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Scope
Add the intro cards for the two games (3 pictograms, up to 8 words, as the other five); redraw the Bagel Tennis table as a lit air hockey surface with depth (use existing sprites or a small new tile set in the retro style); give every element one function: label or remove the unexplained Basket Toss meters, show hearts and streak flame only where each says something different, drop empty side columns or put a function in them. Presentation only: `sendArcade`, `Sim/`, payouts, the replay contract and the replay-game send lines stay untouched (the Basket Toss file is a Risk-high replay file: use the replaycontract spec to prove no send, step or seed line moved).

Order group: A (parallel with arcade-polish-overlays). Studio: one stretch per device set (at most 5 minutes).

## Files this ticket will touch
- src/client/Games/BrickBuddies.luau
- src/client/Games/SpellVolley.luau (Bagel Tennis)
- src/client/Games/BasketToss.luau
- src/client/ArcadeStage.luau, src/shared/ArcadeScenery.luau (stage recipes only)
- scripts/art/ and `art/games/` only if a new table tile is needed (an upload then needs Daniel's approval of the contact sheet and one Studio stretch)
- tests/specs/arcadescreens.spec.luau, `arcadescore`/`arcadenear` as needed
Shared files (`Config.luau`, spec files) are held by one ticket at a time; claim first (`python scripts/agent-claims.py claim arcade-polish-live <paths>`).

## Acceptance criteria
- [ ] Both games show an intro card on all 3 devices (captures).
- [ ] The Bagel Tennis table reads as an air hockey table with depth (judge A3 and A1 for Bagel Tennis 8 or more on the re-judge).
- [ ] Every element has a function; no unlabelled meter; no duplicate counters (A10 8 or more).
- [ ] `replaycontract` and `arcadescore` unchanged and passing.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| each criterion above | L1 / L4 | the named specs, `scripts/studio/overlap-audit.luau`, `measure-ui.luau`, Studio captures on 750x381, 401x778, 1375x1032 | `docs/reviews/arcade-polish-live-*.md` | todo |

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to dispatch (approved by Daniel on 2026-11-05).
