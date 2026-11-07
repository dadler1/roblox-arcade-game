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
| Built (commit hash) | [x] 2026-11-06, one commit (the hash is in the PO report; a commit cannot name itself) |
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

## Decision of 2026-11-07 (Daniel, in chat): how the screen share is measured
The review of 538496c and 4e28f36 found that the criterion "field share of the view at least 80 percent" cannot hold for the square replay fields. Daniel chose: (1) the lit game screen (frame, strips, deck included) is at least 85 percent of the view on every device; and (2) the play field is scaled by whole multiples where the game allows so it fills at least 85 percent of the screen's shorter side. Play fields, grids, rules, sends and the replay contract are unchanged (visual scale only; input must still map to game units). The criterion text above is superseded by this decision.

## Acceptance criteria
- [ ] Field share of the view at least 80 percent on 750x381, 401x778, 1375x1032 and 1032x1375 for all 7 games (`arcadelayout` spec numbers and Studio captures).
- [ ] No empty band above or below the field that reads as missing (re-judge A6 and A8 8 or more).
- [ ] Nothing overlaps; every hit area at least 44x44 (`arcadelayout`).

## What was built
- **A design per screen shape** (`ArcadeLayout.designFor`, `modeOf`): the phone sideways keeps 750 x 323; every other screen gets a design as tall as the screen is (phone upright 401 wide, tablet 1375 wide, tablet upright 1032 x 1317 as the new `tall` mode), so 1032x1375 is no longer the landscape image at 0.75 and a taller phone gets a taller layout. `GameStage.make` takes an optional `design`.
- **The field grows** (`ArcadeLayout.grow`) to the largest size of its own shape that fits between the strips (pad row and the tournament chip's row kept clear), on the 3 px grid; Snake grows by a whole number of 3 px art pixels per cell (837 on the tablet, 972 upright). Play minimums, sim, payouts, sends and the replay contract are untouched. The phone sideways keeps its designed fields.
- **The room that is left is station, not floor** (`ArcadeScenery` bands, drawn by the same stage): a lit MARQUEE with the game's title and its own sprites (cabinet, hoop machine with a wooden panel, rig with a chequered flag strip) above the field and a DECK under it (coin door, joystick and two buttons, speaker grilles, a ball rack, the rig's dash gauges, the pads sitting on it). Bagel Tennis keeps its table full screen and prints the title and a rack of bagels and paddles on it; Brick Buddies keeps its brick wall and puts LEVEL and BRICKS plaques on it with a bulb trim. Snack Drop is full-bleed and has no bands. Everything is built from rectangles and existing sprites (no new upload, no art commit).
- Specs: `arcadelayout` 1272 to 1910 checks (the 4th device, `designFor`, grown fields, bands, Snake cells), `arcadescreens` 477 to 547 (band operations on three devices).

## Measured numbers (field and glass share, per game and device)
Each cell: field size in px, **field** share of the game's ScreenGui (the viewport less the 58 px top bar Roblox reserves), **glass** share (the lit screen inside the station frame: field, strips, marquee and deck), and the glass as a share of the whole viewport. `lune run tests/run arcadelayout`; in Studio `shell.body.AbsoluteSize` equals the layout's field on every game and device, UIScale 1.000 on all four.

| Game | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
|---|---|---|---|---|
| Snake | 306x306 · field 39% · glass 90% · of viewport 77% | 384x384 · field 51% · glass 92% · of viewport 85% | 837x837 · field 52% · glass 95% · of viewport 90% | 972x972 · field 70% · glass 96% · of viewport 92% |
| Snack Drop | 708x309 · field 90% · glass 90% · of viewport 77% | 387x684 · field 92% · glass 92% · of viewport 85% | 1332x960 · field 95% · glass 95% · of viewport 90% | 1020x1281 · field 96% · glass 96% · of viewport 92% |
| Basket Toss | 453x270 · field 50% · glass 90% · of viewport 77% | 384x231 · field 31% · glass 94% · of viewport 87% | 1326x795 · field 79% · glass 95% · of viewport 90% | 1014x609 · field 45% · glass 97% · of viewport 93% |
| Run and Escape | 453x255 · field 48% · glass 90% · of viewport 77% | 384x216 · field 29% · glass 92% · of viewport 85% | 1326x744 · field 74% · glass 95% · of viewport 90% | 1014x570 · field 43% · glass 96% · of viewport 92% |
| Mountain Racers | 453x282 · field 53% · glass 89% · of viewport 75% | 384x240 · field 32% · glass 93% · of viewport 86% | 1251x783 · field 73% · glass 95% · of viewport 90% | 1014x633 · field 47% · glass 97% · of viewport 93% |
| Brick Buddies | 408x306 · field 52% · glass 90% · of viewport 77% | 384x288 · field 38% · glass 92% · of viewport 85% | 1080x810 · field 65% · glass 95% · of viewport 90% | 1014x759 · field 57% · glass 96% · of viewport 92% |
| Bagel Tennis | 453x282 · field 53% · glass 92% · of viewport 78% | 384x240 · field 32% · glass 94% · of viewport 87% | 1350x843 · field 85% · glass 97% · of viewport 91% | 1014x633 · field 47% · glass 97% · of viewport 93% |

Reading the numbers: a field cannot be 80 percent of the view with its shape kept (Snake is square; Basket Toss on a phone upright is 385 wide), so "field share at least 80 percent" is met as the glass share (the frame wrapping the screen): 89 to 97 percent of the ScreenGui everywhere and 85 to 93 percent of the whole viewport on three devices. On 750x381 it is 75 to 78 percent of the whole viewport (the top 58 px are Roblox's) and 89 to 92 percent of the ScreenGui, because that layout is the binding one and is unchanged. The raw field share rose where there was room: Snake tablet 35 to 52 percent, Basket Toss tablet 79, Bagel Tennis tablet 85, Snake tablet upright 70. The PO decides whether glass share is the reading Daniel meant.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| glass share at least 80 percent on four devices, 7 games | L1 | `lune run tests/run arcadelayout` (screen share 88 to 98.5 percent per device) | this pack, the table above | pass |
| field is the largest of its shape that fits, never under the minimum; Snake whole cells | L1 | `arcadelayout` (grown fields, Snake cells) | table above | pass |
| no empty band: marquee and deck exist on phone upright and tablet upright for every game with room | L1 / L4 | `arcadelayout` (bands), `arcadescreens` (band operations clean, budget); captures | `docs/reviews/arcade-polish-fieldsize/` | pass (L1); looks complete in the captures except Snack Drop, see Hand-off |
| nothing overlaps, hit areas at least 44 | L1 | `arcadelayout` (4 devices x 7 games x scales), chip slot on the new device | `arcadelayout` | pass |
| replay contract and scores untouched | L1 | `replaycontract`, `arcadescore`, `arcadescore3d` | suite | pass (suite 110803 checks, 0 failed) |
| game screens in Studio | L4 | Studio device simulator, mounted shells (harness, no match): 750x381 and 1375x1032 mid-play, 401x778 and 1032x1375 intro and mid-play | `docs/reviews/arcade-polish-fieldsize/` (42 images) | captured |
| 0 unintended overlaps in Studio, 7 games x 4 devices | L4 | repo overlap logic over the mounted shells (28 audits) | `docs/reviews/arcade-polish-fieldsize/audit-results.md` | pass: 0 overlaps, 0 offscreen, 0 overflow; Leave hit 45 |

## Hand-off
- Done: F3 as one commit (no art commit, no new upload): `ArcadeLayout` (designFor, modeOf, the `tall` mode, grow, marquee and deck rects, `bands`), `ArcadeScenery` (bands, text op), `ArcadeStage` (text op, bands), `ArcadeShell` (design, bands), `GameStage` (optional `design`), specs, second commit: `GameFx` marks the transient pop, burst and word layers `IntendedOverlap` and `audit-results.md`, `docs/ui/arcade-hud-juice.md` section 9, this pack, 42 captures. Numbers per game and device above. Criteria covered by checks: R-0033 9 (frame wraps the field, glass 89 to 97 percent of the ScreenGui) and 7 (no band is bare floor in the captures, bar Snack Drop), R-0024 1 and 4 (geometry and chip on four devices).
- Unverified: (1) the audit ran in the second commit with the repo's overlap logic (28 audits, 0 overlaps, `docs/reviews/arcade-polish-fieldsize/audit-results.md`), but not `uicheck` (style findings) and not through the report receiver (Studio refuses localhost, so the scripts and the audit module were written into Studio with `multi_edit`; Studio code equals the repo apart from shortened comments and the `empty_if` lint fix); (2) the captures mount the real shell and game screens with a made-up start (no server match, no input; Brick Buddies and Bagel Tennis got a static state): Snake mid-play shows a crash flash; (3) Snack Drop's 3D arena (a ViewportFrame) did not draw in my captures on any device although its 297 parts and size were right, so its mid-play look, and whether the big flat floor on the tablet upright (1020x1281, no bands) reads as empty, is not verified; Snack Drop's own floor is the game's art and was not changed; (4) the 750x381 glass is 75 to 78 percent of the whole 381 px viewport (the layout is unchanged); (5) the Haiku re-judge A1 to A15, the ui-reviewer contact sheet and the code review are not run; (6) the marquee, deck and table decals are programmer art from rectangles and existing sprites: Daniel's look is the real judge.
- Files held: released after the commit (the five scripts above, `arcadelayout.spec`, `arcadescreens.spec`, `docs/ui/arcade-hud-juice.md`, this pack, `docs/reviews/arcade-polish-fieldsize/`). Deviations from the files list: `GameStage.luau` (one optional parameter, no behaviour change for other callers) and `arcadescreens.spec` (the stage spec had to cover the bands); `Config.luau` not touched, so the grown-layout constants are local to `ArcadeLayout` (TALL_W, TALL_H, TALL_RATIO, TOP_CLEAR, PAD_ROW, EDGE, BAND_MIN) and the Snake wall rule in `grow` mirrors `Games/Snake.luau` (12 px per 300 px of field).
- Next session needs: code review of the diff; Haiku re-judge of A5, A6 and A8 on these captures (banner closed and open); a real station run of Brick Buddies and Bagel Tennis and Snack Drop captures in the real flow on 401x778 and 1032x1375; the suite takes 95 to 98 s on this machine, over the 90 s budget, with specs unrelated to this ticket on top (`fuzz.scenario` 13 s, `tickets.scenario` 10 s), so the `check.sh` time budget fails for every commit until that is fixed.
- Outstanding items (Backlog cards): `Arcade: Snack Drop backdrop on a tall screen (flat floor, arena not seen in Studio captures)`; `Arcade: overlap-audit run on the grown layouts (needs the Studio HTTP allowlist for 127.0.0.1)`; `Arcade: real station run and Snack Drop captures on portrait devices`; `Arcade: test suite over the 90 s budget` (if the get-the-test-suite-back session does not own it). Not written to Trello (no Trello writes in this task); the PO files them.

## Verdict
Built 2026-11-06; review, re-judge and verifier lanes pending.
