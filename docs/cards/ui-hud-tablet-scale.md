# Card pack: The HUD scales by screen class on tablets, door sizes are declared, the tournament banner is top-anchored (UI-05, 06, 07, 08)
Slug: ui-hud-tablet-scale · Trends brief: n/a (fix from a review) · Date: 2026-11-07
Requirements: R-0038
Lane: UI (Fix lane, short form) · Product lane: ui · Risk: normal (touches no DataService, ShopService, ProcessReceipt or payout code)
Source: the approved UI review `docs/reviews/ui-review-2026-11-07.md` (commit c85d4fc, reviewed 8b446a0; Daniel approved the whole report on 2026-11-07). Evidence screenshots are in `docs/reviews/ui-review-2026-11-07/`. Baseline audit: `docs/reviews/ui-audit-2026-11-02.md`.

## Requirements covered
| Id | Daniel's words (full words in the ledger) | Acceptance criteria and their checks (from the ledger) |
|---|---|---|
| R-0038 | "I'd like you to do a thorough UI/UX review of each screen ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07; approved the report with "Approve all, ticket fixes"); this ticket: T5: the HUD scales by screen class on tablets and door sizes are declared (UI-05, 06, 07, 08) | (1) On 1375x1032 and 1032x1375 the top doors and the ticket pill are visibly larger than on phone, and the Spin door still reads as the main action (check: measure-ui.luau door and pill sizes per device against the new Config numbers; Daniel's eyes on the tablet contact sheet); (2) Door sizes are declared in docs/ui/hud-doors.md or equalised within 10 percent; the Close X sits 4 or 8 px inside its plate; the tournament sign-up banner is top-anchored and compact (about 60 to 80 px) (check: ui-reviewer R1, R4, R5 on 750x381 with a tournament open) |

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
Numbers are proposals the builder confirms on the contact sheet: scale by screen class from the existing class split (phone below 768 on the shorter side, tablet above; use the class names the layout files already use). Keep the phone layout exactly as it is. The Spin door stays the largest door on every class. The banner is docked, not floating mid-view: it takes the top edge's centre strip between the HUD clusters, 60 to 80 px high, with its Join button and X inside it and its 44 px tap sizes.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-07 |
| Approved by Daniel (he approved the findings and said "ticket fixes" on 2026-11-07; the design below is shown to him in the dispatch plan) | [x] 2026-11-08 (wave 1 plan approved in chat: "Approve, start now"; design numbers count as approved, Daniel may change tablet numbers on the contact sheet) |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/ui-hud-tablet-scale-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (contact sheet, 750x381, 401x778, 1375x1032 and 1032x1375; rubric R1 to R10) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/shared/HudLayout.luau`, `src/shared/DoorLayout.luau` (sizes by screen class)
- `src/shared/CloseLayout.luau` (Close X inset 4 or 8 px)
- `src/shared/TournamentLayout.luau`, `src/client/Tournament.luau` (sign-up banner placement)
- `src/shared/Config.luau` (`Config.Doors` or the HUD block: the tablet scale and the declared door sizes; shared file, name every key in the pack)
- `docs/ui/hud-doors.md` (declare the door sizes)
- Added with the PO's yes (2026-11-08): `src/client/Main.client.luau` (readout and plus by class), `src/client/UIArcade.luau` (Close X inset), and, needed by those two, `src/client/AuraChip.luau` (+N slot under the bigger readout) and `src/shared/WheelLayout.luau` (the Wheels plate)
- Specs: `tests/specs/hudlayout*.spec.luau`, `tests/specs/tournamentlayout*.spec.luau` and the door layout spec where they exist.

Run after `ui-fix-hud-stepaside` and `ui-fix-sizes-and-overflows` (shared `Config.luau`, `Doors.luau`, layout specs).

## Acceptance criteria
1. [ui] On 1375x1032 and 1032x1375 the four top doors and the ticket pill are larger than on phone (proposal: at least 1.25 times the phone size, for example doors 70x80 or more and the pill 170x55 or more) and the Spin door still reads as the main action (UI-05).
2. [ui] Door sizes are declared in `docs/ui/hud-doors.md` (Spin 108x122, Goals and Gift 72x86, top row 56x64) or the Goals and Gift column is equalised to within 10 percent of the others (UI-06).
3. [ui] The Close X sits 4 px or 8 px inside its plate (it sits 2 px from the top on a 666x48 plate) (UI-07).
4. [ui] The tournament sign-up banner is top-anchored and compact (about 60 to 80 px high), is docked under the doors' row or at the top edge, and does not cover the avatar or the aura tag on 750x381 (UI-08).
5. [spec] The new sizes and the banner anchor are asserted in the layout specs.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 | L3 + L1 | `measure-ui.luau` door and pill sizes at 1375x1032 and 1032x1375; the HUD layout spec | probe output + capture | [ ] |
| 2 | L1 | doc and `Config` agree (Grep) and the sibling-size check in the layout spec | spec output | [ ] |
| 3 | L3 | `measure-ui.luau` / audit: X offset from plate edge on Wheels panel 750x381 | probe output | [ ] |
| 4 | L3 | open a tournament (`("tournament","open")`), capture 750x381, audit with all guis | capture + audit output | [ ] |
| 5 | L1 | `lune run tests/run hudlayout tournament` | spec output | [ ] |

## Hand-off
- Done: commits `9bae164` (layout, Config, specs, declared sizes, docked banner) and the wiring commit after it (`git log --oneline -3 -- src/client/Main.client.luau`): the readout and "+" are built per screen class in `Main.client` (rebuilt on a class change, never under a results card), the aura +N slot follows the readout (`AuraChip`), the Close X sits 4 px inside every title plate (`UIArcade.cabinetPanel`, `Config.UIKit.PlateHeight` 52, `WheelLayout.PlateH` 52). UI-05 note (PO agreed): the doors already scale in `Config.Doors.Tablet` (80x92 = 1.43 times), so criterion 1 is the readout and "+" (1.25 times floor); detail and arithmetic in `docs/reviews/ui-hud-tablet-scale-build.md`.
- Screens the 52 px plate touches (verifier: check each on 750x381): every `UI.cabinetPanel` with a title: the Wheels panel (list, spin, reveal; phone-landscape pie 68 to 64 px to keep the body fitting), Results card, Waiting/seat panel, UIKitGallery. Menus.window panels (Shop, Snack Bar, Style, Quests...) have no plate and are unchanged.
- Unverified: Studio rows 1, 3 and 4 (measure-ui door/pill sizes on 1375x1032 and 1032x1375; X offset on the Wheels plate; banner with a tournament open on 750x381). The runtime rebuild of the readout on a resize is untested in the engine.
- Files held: none, released
- Next session needs: the verifier's contact sheet; `docs/reviews/ui-hud-tablet-scale-build.md`.
- Outstanding items: none from this ticket (the Results/Waiting plates, if they overflow by 4 px, would be a new card)

## Verdict
ready to approve. 1) The tablet numbers (1.25 times) are my proposal, taken from the review's measurement that doors are about 6 percent of a 1032 px screen; the builder checks them on the contact sheet and Daniel can change them there. 2) It shares `Doors.luau` territory and `Config.luau` with the HUD step-aside ticket: run it after `ui-fix-hud-stepaside`. 3) Phone layout must not change.
