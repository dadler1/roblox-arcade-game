# Card pack: UI wave 1 follow-ups: seat-panel Leave, Quests done row, tournament banner over board games, Mancala store labels (F1 to F4)
Slug: ui-wave1-followups · Trends brief: n/a (fixes from a verifier run) · Date: 2026-11-08
Requirements: R-0035, R-0036
Lane: UI (Fix lane, short form) · Product lane: ui · Risk: normal (no DataService, ShopService, ProcessReceipt or payout code; board-game rules, TurnGame and remotes untouched)
Source: verifier report `docs/reviews/ui-review-wave1-verify.md` (commit a386ade), evidence `docs/reviews/ui-review-wave1-verify/` (audit-output.md and captures). Earlier: `docs/reviews/ui-review-2026-11-07.md`, packs `docs/cards/ui-fix-sizes-and-overflows.md`, `docs/cards/ui-hud-tablet-scale.md`.

## Requirements covered
| Id | Daniel's words | Acceptance criteria and checks (from the ledger) |
|---|---|---|
| R-0035 | "I'd like you to do a thorough UI/UX review of each screen ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07); "Approve all, ticket fixes"; "Yes, one fix ticket" (2026-11-08, for the four verifier findings) | (1) Prizes Back, the seven Snack Bar Buy buttons, Mancala store pits and the Checkers Leave button are each 44 px or more on both axes on every device (check: audit tap check (under 44 px) reads 0 on Prizes, Snack Bar, Mancala, Checkers on all 4 devices; measure-ui.luau); (2) No text under 16 px in the Snack Bar, and the board-game hint text meets 4.5:1 contrast (check: audit text-size and contrast checks read 0 on Snack Bar and the board games) |
| R-0036 | "I'd like you to do a thorough UI/UX review of each screen ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07); "Approve all, ticket fixes"; "Yes, one fix ticket" (2026-11-08, for the four verifier findings) | (1) The perk legend glyph, the reveal 'Pets 0/58' text and the Quests done-row status fit their labels and no two labels overlap, on every device (check: audit overflow and text-overlap checks read 0 on Prizes, reveal and Quests); (2) The Checkers bottom board row is fully inside the frame (Tile41 Hit and Ring 100 percent visible) on 750x381, 401x778 and 1032x1375 (check: audit clipped-element check reads 0 on Checkers); (3) Board-game shell layers and Style tab-icon parts are marked IntendedOverlap so the audit reports no undeclared pair (check: audit on Checkers, Four in a Row, Mancala and Style reads 0 unintended overlaps; the arcadelayout/gamelayout specs still pass); (4) With a tournament sign-up open, the banner does not cover a board game's board, Leave button or player card on any device (it docks as a chip in a free corner, or steps aside, while a board game is open) (verifier F3) (check: Studio overlap audit with all guis enabled on Checkers, Four in a Row, Mancala x 4 devices with a tournament open (`("tournament","open")`) reads 0 Tournament pairs; tournamentchip, tournamentlayout and gamelayout specs); (5) Mancala store count labels fit their stores: the audit's clipped check reads 0 on Pit7 and Pit14 on all four devices (verifier F4) (check: Studio audit clipped check on Mancala x 4 devices; gamelayout spec) |

## The four findings
- **F1 (R-0035)** Seated at a Checkers station on 1032x1375 the seat panel's `Seat/Waiting/Leave` is 84x33 (the 112x44 button scaled by the 0.75 stage). `GameShell._leave` already compensates the stage scale; the waiting panel does not (`src/client/WaitingPanel.luau:77`, rectangles from `src/shared/GameLayout.luau` `waiting`). 750x381, 401x778 and 1375x1032 already read 44 or more.
- **F2 (R-0036)** Quests with a done goal: the check badge (22x22) overlaps the star glyph (36x36) in the row icon (`src/client/Quests.luau` `iconTile`, around line 213), 1 pair on all four devices. Declare the badge `IntendedOverlap` with a reason, or move it clear of the glyph (prefer a visible fix if it reads cramped; the review's UI-26 description (Done! against +4) never overlapped).
- **F3 (R-0036, new criterion)** With a tournament sign-up open, the banner lies over the board games: 5 to 14 audit pairs on 750x381, 401x778 and 1375x1032; it covers the bottom of Leave and the player card on 401x778 and the top of the Mancala pits on 750x381. Captures: `docs/reviews/ui-review-wave1-verify/captures/401x778-mancala-banner-over-leave.jpg`, `750x381-mancala-tournament-over-board.jpg`. Arcade games already dock the banner as a one-line chip in a corner their shell reserves (`src/client/Tournament.luau` header, `src/shared/TournamentChipRules.luau`, `src/shared/ArcadeLayout.luau`); board games have no such slot. Fix: reserve a small corner slot in the board-game layout and use the chip there (preferred, same behaviour as the arcade), or step the banner aside while a board game is open. Board games are being restyled by a later ticket (`ui-board-games-arcade-family`), so keep the slot small and defined in `GameLayout`, one place.
- **F4 (R-0035/R-0036)** Mancala store count labels (62 to 73 px) are wider than the 44 to 52 px stores: audit CLIPPED 90.7 percent on `Pit7` and `Pit14` on all devices (`src/client/Games/Mancala.luau` around line 232, `storeCounts`). Fit the label to the store (text size not under 16 px: use a shorter form, a stacked count or let the count sit above the store).

## Preferences and lessons applied
Paste this block into a ui-lane brief. Name the lesson rows by date and quote; do not copy their text.

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons: 2026-11-02 "in a couple of the UI screens ... a lot of the UI elements were overlapping each other in weird and unpredictable ways. That made it look extremely unprofessional and untouched up" (every state at the project sizes by measurement; any unintended overlap, clip or off-screen element is a Blocker); 2026-11-03 HUD overlaps (see `docs/quality-lessons.md`).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-08 |
| Approved by Daniel (chat 2026-11-08: "Yes, one fix ticket") | [x] 2026-11-08 |
| Built (commit hash) | [x] 2026-11-08 (hash in Hand-off; the Studio rows are the verifier's) |
| Code review (docs/reviews/ui-wave1-followups-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (contact sheet, 750x381, 401x778, 1375x1032 and 1032x1375; rubric R1 to R10) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/WaitingPanel.luau`, `src/shared/GameLayout.luau` (F1 Leave scale; F3 board-game chip slot; F4 store label geometry)
- `src/client/Quests.luau` (F2)
- `src/client/Games/Mancala.luau` (F4), and `GameShell.luau` / `Games/Checkers.luau` / `FourInRow.luau` only as far as F3 needs the chip slot
- `src/client/Tournament.luau`, `src/shared/TournamentLayout.luau`, `src/shared/TournamentChipRules.luau` (F3)
- `src/shared/Config.luau` (named numbers only)
- Specs: `tests/specs/gamelayout.spec.luau`, `tournamentchip.spec.luau`, `tournamentlayout.spec.luau`, `quests.spec.luau`
No other writer is active on these files (tickets T4, T6, T7, T8 have not started).

## Acceptance criteria
1. [ui] The seat panel's Leave is 44 px or more on both axes on all four devices, including 1032x1375 (F1).
2. [ui] The Quests done row has no unintended overlap: the audit reads 0 on Quests with a done goal on all four devices (F2).
3. [ui] With a tournament sign-up open, no Tournament pair overlaps a board game's board, Leave or player card on all four devices (F3).
4. [ui] Mancala store count labels fit their stores (clipped check 0 on Pit7 and Pit14), text at least 16 px (F4).
5. [spec] Each fix is pinned by a spec that fails when the fix is reverted (the earlier review's mutation standard: try each on a scratch copy).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 | L1 + L3 | `lune run tests/run gamelayout`; audit tap check on the seat panel 1032x1375 | spec output (pass); audit: verifier | [x] specs, [ ] audit |
| 2 | L1 + L3 | `lune run tests/run quests`; audit on Quests with a done goal x 4 devices | spec output (pass); audit: verifier | [x] specs, [ ] audit |
| 3 | L1 + L3 | `lune run tests/run tournamentchip`, `tournamentlayout`; audit with all guis, tournament open, Checkers, Four in a Row, Mancala x 4 devices | spec output (pass); audit: verifier | [x] specs, [ ] audit |
| 4 | L1 + L3 | `lune run tests/run gamelayout`; audit clipped check on Mancala x 4 devices | spec output (pass); audit: verifier | [x] specs, [ ] audit |
| 5 | L1 | mutation per fix on a scratch copy | `docs/reviews/ui-wave1-followups-build.md` (12 reversions, every one fails its spec) | [x] |

## Hand-off
- Done: commit hash in `git log --grep ui-wave1-followups` (subject "Fix wave 1 follow-ups ..."). F1 waiting Leave grown for the stage scale; F2 Quests badge declared IntendedOverlap; F3 one chip slot per board layout in GameLayout (`C.Chip`, `TournamentChipSlot`) built by GameShell so the banner docks as the arcade chip; F4 Mancala store count label as wide as its store (`cols.count`). Specs gamelayout, quests, tournamentchip, tournamentlayout pass; mutation table in the build note.
- Unverified: every Studio row (audit tap check on the seat panel at 1032x1375, Quests done row, all-guis audit with a tournament open on three board games x 4 devices, Mancala clipped check); the visual look of the portrait chip row. The verifier's re-run closes them.
- Files held: none, released.
- Next session needs: the verifier lane: `docs/reviews/ui-wave1-followups-build.md` (what to audit); code review `docs/reviews/ui-wave1-followups-code.md` is not written yet.
- Outstanding items: "Board games: tournament chip row at the bottom of the portrait column, revisit in the arcade-family restyle"; "Waiting panel Leave: Studio capture at 1032x1375 after F1" (cards to be logged by the PO).

## Verdict
ready to approve (approved). The re-verify of R-0035 and R-0036 follows the build; R-0038 still waits for Daniel's look at the tablet captures.
