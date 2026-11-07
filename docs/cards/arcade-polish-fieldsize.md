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

## Acceptance criteria (as decided on 2026-11-07)
- [x] The lit game screen is at least 85 percent of the view (the game's ScreenGui) on 750x381, 401x778, 1375x1032 and 1032x1375, all 7 games (`arcadelayout` asserts `screenShare >= Config.ArcadeHud.ScreenShareMin` per game and device).
- [x] The play field spans at least 85 percent of the screen's shorter side where the game allows (`arcadelayout` asserts `fieldFill >= FieldFillMin` per game on the three grown devices; the four cells that cannot are an allow-list with the reason and a floor, below).
- [ ] No empty band above or below the field that reads as missing (re-judge A6 and A8 8 or more): **open**, a Studio and re-judge call, not an L1 check.
- [x] Nothing overlaps; every hit area at least 44x44 (`arcadelayout`; Studio audit 28 runs, 0 overlaps).

## What was built
- **A design per screen shape** (`ArcadeLayout.designFor`, `modeOf`): the phone sideways keeps 750 x 323; every other screen gets a design as tall as the screen is (phone upright 401 wide, tablet 1375 wide, tablet upright 1032 x 1317 as the new `tall` mode), so 1032x1375 is no longer the landscape image at 0.75 and a taller phone gets a taller layout. `GameStage.make` takes an optional `design`.
- **The field grows** (`ArcadeLayout.grow`) to the largest size of its own shape that fits between the strips (pad row and the tournament chip's row kept clear), on the 3 px grid; Snake grows by a whole number of 3 px art pixels per cell (837 on the tablet, 972 upright). Play minimums, sim, payouts, sends and the replay contract are untouched. The phone sideways keeps its designed fields.
- **The room that is left is station, not floor** (`ArcadeScenery` bands, drawn by the same stage): a lit MARQUEE with the game's title and its own sprites (cabinet, hoop machine with a wooden panel, rig with a chequered flag strip) above the field and a DECK under it (coin door, joystick and two buttons, speaker grilles, a ball rack, the rig's dash gauges, the pads sitting on it). Bagel Tennis keeps its table full screen and prints the title and a rack of bagels and paddles on it; Brick Buddies keeps its brick wall and puts LEVEL and BRICKS plaques on it with a bulb trim. Snack Drop is full-bleed and has no bands. Everything is built from rectangles and existing sprites (no new upload, no art commit).
- Specs: `arcadelayout` 1272 to 1910 checks (the 4th device, `designFor`, grown fields, bands, Snake cells), `arcadescreens` 477 to 547 (band operations on three devices).

## Measured numbers (both measures, per game and device)
Each cell: the field in px, **screen** = the lit screen (frame, strips, marquee, deck) as a percent of the game's ScreenGui (the viewport less Roblox's 58 px top bar), **fill** = the field's extent across the screen's SHORTER side as a percent of that side (its width on a screen held upright, its height on one held sideways). Both are `ArcadeLayout.compute` results (`screenShare`, `fieldFill`), asserted per cell by `arcadelayout`; the 750x381 layout is as designed and keeps its fields (no fill target there). The glass share of the whole viewport (top bar included) is 85 to 93 percent on the three grown devices and 75 to 78 percent on 750x381.

| Game | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
|---|---|---|---|---|
| Snake | 306x306 · screen 90.3% · fill 99.0% (as designed) | 384x384 · screen 91.7% · fill 99.2% | 837x837 · screen 95.5% · fill 87.2% | 972x972 · screen 96.1% · fill 95.3% |
| Snack Drop | 708x309 · screen 90.3% · fill 100.0% (as designed) | 387x684 · screen 91.7% · fill 100.0% | 1332x960 · screen 95.5% · fill 100.0% | 1020x1281 · screen 96.1% · fill 100.0% |
| Basket Toss | 453x270 · screen 90.3% · fill 87.4% (as designed) | 384x231 · screen 94.1% · fill 99.2% | 1326x795 · screen 95.5% · fill 82.8% **allowed** | 1014x609 · screen 97.5% · fill 99.4% |
| Run and Escape | 453x255 · screen 90.3% · fill 82.5% (as designed) | 384x216 · screen 91.7% · fill 99.2% | 1326x744 · screen 95.5% · fill 77.5% **allowed** | 1014x570 · screen 96.1% · fill 99.4% |
| Mountain Racers | 453x282 · screen 88.6% · fill 93.1% (as designed) | 384x240 · screen 93.3% · fill 99.2% | 1251x783 · screen 94.9% · fill 82.1% **allowed** | 1014x633 · screen 97.0% · fill 99.4% |
| Brick Buddies | 408x306 · screen 90.3% · fill 99.0% (as designed) | 384x288 · screen 91.7% · fill 99.2% | 1080x810 · screen 95.5% · fill 84.4% **allowed** | 1014x759 · screen 96.1% · fill 99.4% |
| Bagel Tennis | 453x282 · screen 91.6% · fill 93.1% (as designed) | 384x240 · screen 93.7% · fill 99.2% | 1350x843 · screen 96.6% · fill 88.4% | 1014x633 · screen 97.3% · fill 99.4% |

Where the field cannot reach 85 percent of the shorter side (all on the tablet held sideways, where the shorter side is the height) the allow-list in `arcadelayout` holds the reason and a floor:
| Game | Reaches | Best whole multiple of the play minimum (grid steps of 3 px) | Why it cannot |
|---|---|---|---|
| Basket Toss | 82.8% (795 of 960 px) | 1.33x (1326 x 795) | the field is 1.67 wide against a screen 1.39 wide: width-limited at 1326 of 1332 px |
| Run and Escape | 77.5% (744 of 960 px) | 1.33x (1326 x 744) | the field is 1.78 wide: width-limited at 1326 px |
| Mountain Racers | 82.1% (783 of 954 px) | 1.25x (1251 x 783) | the pad row (66 px) and the tournament chip's clear (66 px) come out of the height; pads beside the field would cost width (1080 x 675 = 70%) |
| Brick Buddies | 84.4% (810 of 960 px) | 1.12x (1080 x 810) | the LEVEL and BRICKS plaques need a 126 px column each side (`BrickHud.plaqueAt`): 0.6 point short |
Snake grows in whole cells of 3 px art pixels (837 on the tablet, 972 upright; 87.2% and 95.3%); Snack Drop is full-bleed (100%). The growth is visual scale only: the games fit their drawing to the field, the sim grids, rules, sends and seeds are unchanged and input already maps through the field's own size (`replaycontract`, `arcadescore`, `arcadescore3d` pass).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| glass share at least 80 percent on four devices, 7 games | L1 | `lune run tests/run arcadelayout` (screen share 88 to 98.5 percent per device) | this pack, the table above | pass |
| field is the largest of its shape that fits, never under the minimum; Snake whole cells | L1 | `arcadelayout` (grown fields, Snake cells) | table above | pass |
| bands exist and are well formed (marquee and deck for every game with room on phone upright and tablet upright; operations inside the screen, off the field, in budget) | L1 | `arcadelayout` (bands), `arcadescreens` (band operations) | `arcadelayout`, `arcadescreens` | pass |
| no empty band reads as missing (A6, A8 at 8 or more) | L4 / judge | Studio captures on four devices, Haiku re-judge | `docs/reviews/arcade-polish-fieldsize/` | **open** (not an L1 check; captures made, re-judge not run) |
| screen share >= 0.85 and field fill >= 0.85 (allow-list for 4 cells), mutation fails | L1 | `arcadelayout` (per game and device; a halved field fails the guard, 28 cells) | table above | pass |
| nothing overlaps, hit areas at least 44 | L1 | `arcadelayout` (4 devices x 7 games x scales), chip slot on the new device | `arcadelayout` | pass |
| replay contract and scores untouched | L1 | `replaycontract`, `arcadescore`, `arcadescore3d` | suite | pass (suite 110803 checks, 0 failed) |
| game screens in Studio | L4 | Studio device simulator, mounted shells (harness, no match): 750x381 and 1375x1032 mid-play, 401x778 and 1032x1375 intro and mid-play | `docs/reviews/arcade-polish-fieldsize/` (42 images) | captured |
| 0 unintended overlaps in Studio, 7 games x 4 devices | L4 | repo overlap logic over the mounted shells (28 audits) | `docs/reviews/arcade-polish-fieldsize/audit-results.md` | pass: 0 overlaps, 0 offscreen, 0 overflow; Leave hit 45 |

## Hand-off
- Done (review fix commit, after 538496c and 4e28f36): (1) the layout computes both of Daniel's measures per game and device (`ArcadeLayout.compute`: `screenShare`, `fieldFill`; fields were already the largest of their shape that fits, so the numbers above are the best whole multiples; four tablet-sideways cells cannot reach 85 percent of the height and are on an allow-list with the reason). (2) `arcadelayout` asserts both for every cell, with the allow-list and a floor per entry, fails a stale entry, and a halved field fails the guard in all 18 grown non-full-bleed cells; a real mutation of `grow` (field halved) fails at least 20 checks. (3) The constants moved to `Config.ArcadeHud` (Tall, PadRow, Edge, BandMin, ScreenShareMin, FieldFillMin, SnakeWall); the Snake wall rule is one function (`ArcadeLayout.snakeWall`) read by `grow` and by `Games/Snake.luau`, with a spec for it. (4) Snack Drop on tall screens: the arena (fitted by its width) fills 34 percent of its view at 401x778 (projected 364 x 181 px), so the floor under it was bare; `Games/SnackDrop.luau` now draws wooden shelves of the game's own snacks there (up to 3 rows, none where the arena fills the screen, pictures only).
- Studio: the temporary audit module is deleted (checked: no `FsAuditTmp` or probe instance anywhere in the place). Re-captured with the final code: Snack Drop intro and mid-play on 401x778 and 1032x1375, mid-play on 1375x1032 and 750x381, and Snake mid-play on all four (the Snake wall rule changed). The other five games' layouts and drawing are unchanged by this commit (`compute` output identical, no change in their files), so their captures from 538496c stand.
- Unverified: **this Studio does not render ViewportFrames in captures** (an opaque red background on Snack Drop's arena frame was not drawn either; the 76 arena parts, the camera and the view rectangle are right), so Snack Drop's 3D arena itself is not in any capture; the shelves were captured (2D). The arena's projected box was measured instead. The A6 and A8 re-judge, `uicheck`, a real station match and Brick Buddies and Bagel Tennis with a second player are not run.
- Files held: released after the commit (`ArcadeLayout`, `Config` (ArcadeHud keys only), `Games/Snake.luau`, `Games/SnackDrop.luau`, `arcadelayout.spec`, this pack, the captures).
- Next session needs: the PO's re-review; the Haiku re-judge on the captures; a Snack Drop capture where ViewportFrames render (a real station on Daniel's machine).
- Outstanding items (Backlog cards): `Arcade: re-judge A6 and A8 on the grown layouts`; `Arcade: Snack Drop 3D arena capture on a machine that renders ViewportFrames`; `Arcade: Brick Buddies plaque columns (84.4 vs 85 percent on the tablet)`.

## Verdict
Built 2026-11-06, review fixes 2026-11-07; the empty-band judge call, the re-review and the verifier lane are pending.
