# Card pack: The HUD steps aside completely under any panel (UI-01, 02, 03, 04, 09)
Slug: ui-fix-hud-stepaside · Trends brief: n/a (fix from a review) · Date: 2026-11-07
Requirements: R-0034
Lane: UI (Fix lane, short form) · Product lane: ui · Risk: normal (touches no DataService, ShopService, ProcessReceipt or payout code)
Source: the approved UI review `docs/reviews/ui-review-2026-11-07.md` (commit c85d4fc, reviewed 8b446a0; Daniel approved the whole report on 2026-11-07). Evidence screenshots are in `docs/reviews/ui-review-2026-11-07/`. Baseline audit: `docs/reviews/ui-audit-2026-11-02.md`.

## Requirements covered
| Id | Daniel's words (full words in the ledger) | Acceptance criteria and their checks (from the ledger) |
|---|---|---|
| R-0034 | "I'd like you to do a thorough UI/UX review of each screen ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07; approved the report with "Approve all, ticket fixes"); this ticket: T1: the HUD steps aside completely under any panel, on every device (UI-01, 02, 03, 04, 09) | (1) With any menu, panel or seat or waiting panel open (wheels, reveal, shop, snack, style, emotes, how to play, Quests, Gift, Aura Battles, seated at a cabinet) no HUD counter, plus button or door overlaps the panel or shows above its top edge, on 750x381, 401x778, 1375x1032 and 1032x1375 (check: Studio overlap audit (scripts/studio/overlap-audit.luau or the verify-2 probe) per screen and with all guis enabled; 0 HUD pairs in each state; contact sheet reviewed by ui-reviewer R5); (2) The Close X on every panel has an accessible name (check: audit unlabelled-button check reads 0 on the Close X; Grep of UI.closeButton for the name) |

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
Behaviour, not new art. `Modal.stepAside` already hides the counter and doors on a phone; extend it so the set is the plus button + counter + all doors on every device class, hide the doors while the seat or waiting panel is up, re-apply after a result closes, and restore the full set on close. The panel's own header already carries a counter and a plus (review UI-01). No new colours, sizes or copy. The Close X keeps its 44x44 size; it only gains an accessible name (Roblox: set the button's `Name`/`Text`-less accessible label through the property the project's UI kit uses; check `docs/studio-gotchas.md` and the kit before choosing).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-07 |
| Approved by Daniel (he approved the findings and said "ticket fixes" on 2026-11-07; the design below is shown to him in the dispatch plan) | [x] 2026-11-08 (wave 1 plan approved in chat: "Approve, start now"; design numbers count as approved, Daniel may change tablet numbers on the contact sheet) |
| Built (commit hash) | [x] 2026-11-08 (hash in Hand-off) |
| Code review (docs/reviews/ui-fix-hud-stepaside-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (contact sheet, 750x381, 401x778, 1375x1032 and 1032x1375; rubric R1 to R10) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/Modal.luau` (`stepAside` and the restore path)
- `src/client/Main.client.luau` (HUD wiring, the plus button, counter)
- `src/client/Doors.luau`, `src/client/Door.luau` (doors hide while a panel is up)
- `src/client/WaitingPanel.luau` (seat panel over the Gift and Spin doors)
- `src/shared/CloseLayout.luau` / `UI.closeButton` in `src/client/UI.luau` (accessible name for the Close X)
- Specs: add a NEW file `tests/specs/hudstepaside.spec.luau` for criterion 5; do not edit `tests/specs/menulayout.spec.luau` or `gamelayout.spec.luau` (the sizes ticket `ui-fix-sizes-and-overflows` owns them and runs at the same time). No `Config.luau` edit: another builder holds it; if a number is needed, put it in a local constant and tell the PO.

Run first (T1). It shares `Doors.luau` with `ui-hud-tablet-scale`; run that one after.

## Acceptance criteria
1. [ui] While any menu or panel is open (wheels, prizes, reveal, shop, snack, style, emotes, how to play, Quests, Gift, Aura Battles) the HUD `ShopPlus` button, ticket counter and every door are hidden or lie wholly outside the panel on all four devices; the panel's own header keeps its counter and plus (UI-01, UI-03).
2. [ui] Seated at a cabinet and waiting for a player, the seat panel does not cover the Gift or Spin door: doors hide while a seat or waiting panel is up, or the panel is lifted clear (UI-02).
3. [ui] A result arriving while a menu is open re-applies the step-aside (UI-04).
4. [ui] The Close X of every panel has an accessible name and the audit's unlabelled-button check reads 0 (UI-09).
5. [spec] A spec asserts the step-aside set covers the plus button and all doors on every device class (phone and tablet), so a new HUD element cannot be forgotten.
6. [ui] The HUD is fully restored when the panel closes, on every device (no door or counter left hidden).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 | L3 Studio | Studio overlap audit (`scripts/studio/overlap-audit.luau`, or the verify-2 probe if Studio refuses its HTTP route) on the screen's own gui and with all guis enabled, each menu state x 4 devices; 0 HUD pairs | `docs/reviews/ui-review-2026-11-07/` new captures | [ ] |
| 2 | L3 | seat at Checkers, audit on 750x381 | capture | [ ] |
| 3 | L3 | open the Aura Battles menu, fire a `MatchResult` as in the review, audit | capture | [ ] |
| 4 | L3 | audit unlabelled check on every panel | audit output | [ ] |
| 5 | L1 | new or extended spec (`lune run tests/run hudstepaside`) | spec output: 79 checks, 0 failed | [x] |
| 6 | L3 | open and close each panel, read doors and counter `Visible` after | probe output | [ ] |

## Hand-off
- Done: HUD step-aside rebuilt from the whole state on every device (counter, plus, Aura chip and every door; doors also under the seat panel; re-applied when a result arrives under a menu); the Close X gets a "Close" accessible label; new spec `hudstepaside`. Hash: 0c1d76c (plus 0e06bea, two lint fixes at HEAD). Detail: `docs/reviews/ui-fix-hud-stepaside-build.md`.
- Unverified: Studio rows 1 to 4 and 6 (audit per state x 4 devices, Checkers seat panel, forced MatchResult, unlabelled = 0 on every panel, restore probe), contact sheet by ui-reviewer, a real spin reveal, that the 94 percent transparent X label is invisible.
- Files held: none, released
- Next session needs: verifier lane; read the build notes and run the Test plan rows 1 to 4 and 6.
- Outstanding items: Backlog "Audit: read AccessibleName attribute as a button label" (optional)

## Verdict
ready to approve. 1) This is the highest-value, smallest ticket: it clears four findings (three Blockers) with one change. 2) It touches the always-visible HUD, so it gets the whole-screen contact sheet at four devices, not only an audit. 3) The reveal was opened with a dev wheel result in the review: confirm on a real spin.
