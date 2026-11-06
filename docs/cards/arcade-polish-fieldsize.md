# Card pack: Arcade polish 3: designed portrait and tablet screens, field fills the view (F3)
Slug: arcade-polish-fieldsize · Trends brief: current (review by 2026-12-31) · Date: 2026-11-05
Requirements: R-0033, R-0024
Lane: UI (Fix lane, short form) · Product lane: ui · Risk: normal (shell and layout; the replay games' play fields and sends are not touched)
Master design: approved mockup v9 (`docs/ui/arcade-hud-juice.html`, brief `docs/ui/arcade-hud-juice.md`, style `docs/ui/arcade-retro-style.md`); rubric `docs/product/arcade-retro-rubric.md`; the verifier's findings `docs/reviews/arcade-refresh-verify.md` (the polish wave Daniel approved on 2026-11-05: "Polish wave for findings 1 to 6 and 8"). Hand-offs of the build tickets: `docs/cards/arcade-hud-juice.md`, `arcade-live-finish.md`, `arcade-replay-2d.md`, `arcade-replay-3d.md`.

## Requirements covered
| Id | Daniel's words | Criterion (from the ledger) |
|---|---|---|
| R-0033 | "The diagrams you showed me still look rudimentary. I really don't like the basic shapes being used, and the circular shapes take away from the "arcade" aesthetic. It instead looks like a kid's first game in roblox. Also, All of the buttons and panels look way too basic. Having every UI component loo..." (full words in the ledger) | (9) The game screen is the biggest part of the UI in every game, as in Snack Drop (the best-looking screen so far): a full-bleed stage with a compact HUD over it, not a small window between two panels The reference is Club Penguin's Thin Ice (docs/ui/references/thin-ice-arcade-ui.jpg): the arcade cabinet is visible around the game so the player feels inside a machine; the game screen is about 90 percent of the view; one thin status strip on top (LEVEL, progress, SOLVED) and one thin strip at the bottom (RESET, POINTS) with the same type and styling; nothing else on screen. The frame matches the station the player sits at: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (not a cabinet).; (7) Every screen looks complete and visually appealing: HUD elements are grouped into one or two clusters (not scattered), and no large region is empty so that it looks like something is missing; side and corner areas carry purposeful content (cabinet art, hero art, how-to-play or high-score panel) without changing the play field or any rule |
| R-0024 | "the arcade games' UI, look and feel, and even the objectives of some games feel bland and not exciting, and because the art style is so inconsistent between games it looks unprofessional..." (full words in the ledger) | (1) The 7 arcade screens side by side read as one arcade (same frame, plate, outline weight and type); each game scores 12 or more of 16 with no zero line; (4) 0 unintended overlaps and play minimums hold in every state on the three devices |

## Findings to fix (verifier, 2026-11-05)
- F3 Phone portrait (401x778) leaves large empty bands above and below the field in Snake, Run and Escape, Mountain Racers, Basket Toss and Snack Drop; Snake on the tablet (1375x1032) fills only about 35 percent of the view; Mountain Racers in portrait about 40 percent of the height; the portrait tablet (1032x1375) shows the landscape design scaled to about 53 percent. Evidence: `docs/reviews/arcade-refresh-verify/401x778-snake-mid.jpg`, `401x778-racers-mid.jpg`, `1375x1032-snake-mid-score1.jpg`, `1375x1032-runescape-intro.jpg`.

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
| Code review (docs/reviews/arcade-polish-fieldsize-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| Re-judge A1 to A15 (Haiku, built screens, banner closed and open) | [ ] |
| Verified by the verifier lane | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Scope
Design and build portrait and tablet layouts that are not the landscape image scaled: the station frame wraps the field at about 90 percent of the view on each device, a taller station base or top art fills portrait bands with a purpose (cabinet marquee and control deck for cabinets, hoop machine, rig, table), the field scales by whole pixel multiples where the game allows (play fields and rules unchanged), and the portrait tablet is a designed device. The field's share of the view is at least 80 percent on every device (cabinet art counts as frame, not as empty band). Record the numbers per game and device in the pack.

Order group: B (after arcade-polish-overlays: both touch ArcadeLayout). Studio: one stretch per device set (at most 5 minutes).

## Files this ticket will touch
- src/shared/ArcadeLayout.luau
- src/client/ArcadeShell.luau, src/client/ArcadeStage.luau, src/shared/ArcadeScenery.luau
- src/client/Games/*.luau only where a game positions its field itself (presentation only)
- tests/specs/arcadelayout.spec.luau, gamelayout.spec.luau
- docs/ui/arcade-hud-juice.md (record the portrait and tablet design)
Shared files (`Config.luau`, spec files) are held by one ticket at a time; claim first (`python scripts/agent-claims.py claim arcade-polish-fieldsize <paths>`).

## Acceptance criteria
- [ ] Field share of the view at least 80 percent on 750x381, 401x778, 1375x1032 and 1032x1375 for all 7 games (`arcadelayout` spec numbers and Studio captures).
- [ ] No empty band above or below the field that reads as missing (re-judge A6 and A8 8 or more).
- [ ] Nothing overlaps; every hit area at least 44x44 (`arcadelayout`).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| each criterion above | L1 / L4 | the named specs, `scripts/studio/overlap-audit.luau`, `measure-ui.luau`, Studio captures on 750x381, 401x778, 1375x1032 | `docs/reviews/arcade-polish-fieldsize-*.md` | todo |

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to dispatch (approved by Daniel on 2026-11-05).
