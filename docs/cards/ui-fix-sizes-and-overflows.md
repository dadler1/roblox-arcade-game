# Card pack: Every control 44 px, every text 16 px, the audit reads clean (UI-10, 11, 12, 16, 17, 23, 26, 29, 30, 31, 35)
Slug: ui-fix-sizes-and-overflows · Trends brief: n/a (fix from a review) · Date: 2026-11-07
Requirements: R-0035, R-0036
Lane: UI (Fix lane, short form) · Product lane: ui · Risk: normal (touches no DataService, ShopService, ProcessReceipt or payout code)
Source: the approved UI review `docs/reviews/ui-review-2026-11-07.md` (commit c85d4fc, reviewed 8b446a0; Daniel approved the whole report on 2026-11-07). Evidence screenshots are in `docs/reviews/ui-review-2026-11-07/`. Baseline audit: `docs/reviews/ui-audit-2026-11-02.md`.

## Requirements covered
| Id | Daniel's words (full words in the ledger) | Acceptance criteria and their checks (from the ledger) |
|---|---|---|
| R-0035 | "I'd like you to do a thorough UI/UX review of each screen ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07; approved the report with "Approve all, ticket fixes"); this ticket: T2: every tap target is at least 44 px and every text at least 16 px (UI-10, 16, 17, 30, 35) | (1) Prizes Back, the seven Snack Bar Buy buttons, Mancala store pits and the Checkers Leave button are each 44 px or more on both axes on every device (check: audit tap check (under 44 px) reads 0 on Prizes, Snack Bar, Mancala, Checkers on all 4 devices; measure-ui.luau); (2) No text under 16 px in the Snack Bar, and the board-game hint text meets 4.5:1 contrast (check: audit text-size and contrast checks read 0 on Snack Bar and the board games) |
| R-0036 | "I'd like you to do a thorough UI/UX review of each screen ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07; approved the report with "Approve all, ticket fixes"); this ticket: T3: the audit reads clean: art layers declared, three overflows and one clip fixed (UI-11, 12, 23, 26, 29, 31) | (1) The perk legend glyph, the reveal 'Pets 0/58' text and the Quests done-row status fit their labels and no two labels overlap, on every device (check: audit overflow and text-overlap checks read 0 on Prizes, reveal and Quests); (2) The Checkers bottom board row is fully inside the frame (Tile41 Hit and Ring 100 percent visible) on 750x381, 401x778 and 1032x1375 (check: audit clipped-element check reads 0 on Checkers); (3) Board-game shell layers and Style tab-icon parts are marked IntendedOverlap so the audit reports no undeclared pair (check: audit on Checkers, Four in a Row, Mancala and Style reads 0 unintended overlaps; the arcadelayout/gamelayout specs still pass) |

## Preferences and lessons applied
Paste this block into a ui-lane brief. Name the lesson rows by date and quote; do not copy their text.

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons: 2026-11-02 "in a couple of the UI screens ... a lot of the UI elements were overlapping each other in weird and unpredictable ways. That made it look extremely unprofessional and untouched up" (no unintended overlap; every state at the project sizes, by measurement; any unintended overlap, clip or off-screen element is a Blocker); 2026-11-03 HUD overlaps and "does not look like the mockup" (see the row in docs/quality-lessons.md).

## Design (numbers that must hold)
Sizes: tap targets 44x44 minimum, text 16 px minimum (Config names). Snack Bar Buy buttons go from 163x38 (102x38 portrait) to 44 px high; the row grows to fit, the list scrolls by whole rows (the snap itself is in `ui-art-and-content`, so here only grow the rows). The Quests done row gets its own status column so "Done!" and "+4 check" never overlap. Mancala store pits are tall pits: make them at least 44 wide by changing the board's column split, not by shrinking the pit pockets below the 44 px target. The Checkers board must sit inside the frame with the bottom row fully visible: shrink the tile size one step or move the frame edge, whichever keeps the board centred; board size and rules are unchanged. `IntendedOverlap` marks follow the arcade shell's approach (see `docs/reviews/arcade-refresh-verify-2.md`, section tools).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-07 |
| Approved by Daniel (he approved the findings and said "ticket fixes" on 2026-11-07; the design below is shown to him in the dispatch plan) | [x] 2026-11-08 (wave 1 plan approved in chat: "Approve, start now"; design numbers count as approved, Daniel may change tablet numbers on the contact sheet) |
| Built (commit hash) | [x] 8f54e71 (offline: specs; Studio rows are the verifier's) |
| Code review (docs/reviews/ui-fix-sizes-and-overflows-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (contact sheet, 750x381, 401x778, 1375x1032 and 1032x1375; rubric R1 to R10) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/Menus.luau` (Prizes Back, perk legend glyph, reveal shelf label, Snack Bar rows and Buy buttons, Style tab icon marks)
- `src/client/Quests.luau` (done-row status column)
- `src/client/GameShell.luau` (undeclared shell layers, board inside the frame, hint contrast)
- `src/client/Games/Mancala.luau` (store pits), `Games/Checkers.luau` (Leave size on 1032x1375, Tile41 clip), `Games/FourInRow.luau` (layer marks)
- `src/shared/GameLayout.luau`, `src/shared/Config.luau` (named minimums, one place), `src/shared/WheelLayout.luau` if the shelf label sits there
- Specs: `tests/specs/menulayout.spec.luau`, `tests/specs/gamelayout.spec.luau`, `tests/specs/overlap.spec.luau` as needed.
- Does NOT touch `src/client/Modal.luau`, `Main.client.luau`, `Doors.luau`, `WaitingPanel.luau`, `UI.luau` or `CloseLayout.luau` (the HUD ticket `ui-fix-hud-stepaside` holds them at the same time). You own `src/shared/Config.luau` for this wave.

Run second (T2+T3). Shares `Menus.luau` and `GameShell.luau` with `ui-window-family`, `ui-art-and-content` and `ui-board-games-arcade-family`: run it before all of them.

## Acceptance criteria
R-0035
1. [ui] Prizes `Back`, the seven Snack Bar `Buy` buttons, Mancala store pits `Pit7` and `Pit14` and the Checkers `Leave` button are 44 px or more on both axes on all four devices (UI-10, 16, 30).
2. [ui] No text under 16 px in the Snack Bar (8 texts at 15 px, the hint at 13 px on portrait) and the board-game hint text reads 4.5:1 or more (UI-17, 35).
R-0036
3. [ui] The perk legend glyph, the reveal "Pets 0/58" text and the Quests done-row status fit their labels and no two labels overlap, on every device (UI-11, 12, 26).
4. [ui] The Checkers bottom board row is fully inside the frame (`Tile41` Hit and Ring 100 percent visible) on 750x381, 401x778 and 1032x1375 (UI-31).
5. [ui] Board-game shell layers and the Style tab-icon parts are marked `IntendedOverlap`; the audit reports 0 undeclared pairs on Checkers, Four in a Row, Mancala and Style, and the arcade shell stays at 0 (UI-23, 29).
6. [spec] Minimum sizes come from `Config` and the layout specs assert them for these controls, so a later change cannot shrink them.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 | L3 Studio + L1 | audit tap check (under 44 px) on Prizes, Snack Bar, Mancala, Checkers x 4 devices; `lune run tests/run menulayout` | audit output | L1 passes (menulayout, gamelayout); L3 not run |
| 2 | L3 | audit text-size and contrast checks on Snack Bar and board games | audit output | L1 contrast and size pins pass; L3 not run |
| 3 | L3 | audit overflow and text-overlap checks on Prizes, reveal, Quests | audit output | L1 models pass; L3 not run |
| 4 | L3 | audit clipped check on Checkers x 3 devices | audit output | L1 band check passes; L3 not run |
| 5 | L3 + L1 | audit overlap count on Checkers, Four in a Row, Mancala, Style; `lune run tests/run gamelayout` and `arcadelayout` still pass | audit output | L1 passes (full suite in the commit hook); L3 not run |
| 6 | L1 | `lune run tests/run menulayout gamelayout` | spec output | passes (hook ran the whole suite: 0 failed) |

## Hand-off
- Done: 8f54e71 then the review fix commit (see git log: "Review fixes for ui-fix-sizes-and-overflows"; specs pin the real call-site sizes, reveal shelf label is a fixed width checked against "Emotes 12/40", Buy text floor, drain follows rescale; 11 of 11 scratch mutations now fail) (all six criteria in code and specs; detail and the finding-by-finding table in `docs/reviews/ui-fix-sizes-and-overflows-build.md`)
- Unverified: every Studio audit row (tap, text size, contrast, overflow, clipped, overlap count on 4 devices); UI-26 root cause not reproducible offline; UI-12 longest shelf line ("Emotes 12/40") estimated at about 86 px in an 85 px column; Checkers board now a banded square (contact sheet)
- Files held: none, released
- Next session needs: verifier runs the audit on Prizes, Snack Bar, reveal, Quests, Checkers, Four in a Row, Mancala, Style x 4 devices; read the build note section "What I could not settle offline"; code review of 8f54e71 (`GameShell._leave`, `GameLayout.mancalaColumns`, `Games/Checkers.luau`)
- Outstanding items: "Reveal duplicate row fits on phone landscape"; "Phones narrower than 401 px: board controls hold 44 px on the glass" (names only; the PO logs them)

## Verdict
ready to approve. 1) Two requirements, one ticket: they share `Menus.luau`, `GameShell.luau` and the same specs, so they cannot run in parallel. 2) Three of these were already Blockers on 2026-11-02 and are still open (Snack Bar Buy, Prizes Back, perk legend glyph). 3) Board-game restyling is a separate ticket (`ui-board-games-arcade-family`) and must run after this one.
