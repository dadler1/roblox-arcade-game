# Card pack: Panels: no empty bands, true shop badge, no wrapped buy button
Slug: gate-panel-fixes · Trends brief: current
Date: 2026-11-25
Requirements: R-0061
Lane: UI · Product lane: ui · Risk: normal
Agents: builder (Sonnet), code-reviewer, then ui-reviewer Parts 1 and 2

Plan approved by Daniel in chat on 2026-11-25 (4-part plan: research, ledger, tickets, builds). Design: Design run open: `ui-designer` writes the brief and the mockup before the build.

## Requirements covered
| Id | Daniel's words (verbatim when quoted) | Acceptance criterion and its check |
|---|---|---|
| R-0061 | PO finding: large empty space in the Results, Shop, wheel reveal and Goals panels; "Best value" on the Small pack is not true; "Buy R$ 50" wraps on a portrait phone and the Medium pack loses its name. | Each of Results, Shop, wheel reveal and Goals fits its content on 3 devices. The empty band is within the limit in the principles file. Check: layout specs and captures of P1 to P9 |
| R-0061 | PO finding: large empty space in the Results, Shop, wheel reveal and Goals panels; "Best value" on the Small pack is not true; "Buy R$ 50" wraps on a portrait phone and the Medium pack loses its name. | The wheel does not touch the panel bottom on the wheel reveal. Check: `wheellayout` spec and capture of P4 |
| R-0061 | PO finding: large empty space in the Results, Shop, wheel reveal and Goals panels; "Best value" on the Small pack is not true; "Buy R$ 50" wraps on a portrait phone and the Medium pack loses its name. | No "Best value" badge shows when the packs give the same tickets for each Robux. The badge shows only on a pack that gives more. Check: `shop` spec with equal and unequal packs |
| R-0061 | PO finding: large empty space in the Results, Shop, wheel reveal and Goals panels; "Best value" on the Small pack is not true; "Buy R$ 50" wraps on a portrait phone and the Medium pack loses its name. | "Buy R$ 50" is on one line and both pack names show in full on 401x778. Check: capture of P7 |
| R-0061 | PO finding: large empty space in the Results, Shop, wheel reveal and Goals panels; "Best value" on the Small pack is not true; "Buy R$ 50" wraps on a portrait phone and the Medium pack loses its name. | The Goals panel shows an action when it is empty. Check: capture of the locked state |

## Preferences and lessons applied
Read `docs/product/preferences/ui.md`, section "Brief slice", before the design run. The binding points:
- Phone landscape 750x381 first. Also measure 401x778 and 1375x1032.
- Centred, spaced, fun. Measure the centres of each container and icon in Studio.
- Look at your own screenshots before you report. Fix what you see.
- UI is built in code with `UI.make`. Use `hangout-ui-style` and `docs/ui/principles.md`.

Lessons: 2026-11-25 (`docs/quality-lessons.md`): "Before any build reaches Daniel, Claude reviews every gate shot itself against the eyes-on checklist".
Findings: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Rules: `docs/ui/principles.md` P11, P14, P15, P21.

## Notes

- Today both packs give 2 tickets for each Robux (`Config.luau`: 100 for 50, 300 for 150). Do not change a price in this card. A price change needs Daniel.
- `GameLayout.luau` also serves the game screens. Change only the results part.
- The Shop sells for Robux. Do not edit `ShopService` or `ProcessReceipt`.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] `docs/ui/gate-panel-fixes.md`, approved by the builder |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [x] `12dc292`, review fixes `3943c61` and `f4273c6` |
| Code review (docs/reviews/gate-panel-fixes-code.md) | [x] The first review found 5 Major. The builder fixed them in `3943c61`. |
| Fixes re-reviewed | [x] The code re-review of `3943c61` says ready (0 Blocker, 0 Major, 1 new Minor). |
| UI checked, if UI lane | [ ] UI re-review Part 1: not verified, because Studio did not run. |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [x] Trello cards 416 to 423 |

## Files this ticket will touch
- `src/client/Menus.luau`, `Quests.luau`, `WheelMenu.luau`, `Results.luau`
- `src/shared/WindowLayout.luau`, `WheelLayout.luau`, `GameLayout.luau` (results part)
- `tests/specs/shop.spec.luau`, `menulayout.spec.luau`, `wheellayout.spec.luau`, `windowlayout.spec.luau`
- `src/shared/Config.luau` (shared file: do not run at the same time as `gate-hud-fixes`)

## Acceptance criteria
- [ ] Each of Results, Shop, wheel reveal and Goals fits its content on 3 devices. The empty band is within the limit in the principles file [spec] (R-0061)
- [ ] The wheel does not touch the panel bottom on the wheel reveal [spec] (R-0061)
- [ ] No "Best value" badge shows when the packs give the same tickets for each Robux. The badge shows only on a pack that gives more [spec] (R-0061)
- [ ] "Buy R$ 50" is on one line and both pack names show in full on 401x778 [ui] (R-0061)
- [ ] The Goals panel shows an action when it is empty [ui] (R-0061)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L1 | layout specs and captures of P1 to P9 | `windowlayout`, `wheellayout`, `menulayout` specs; `reports/2026-11-29/gate-panel-fixes/` | built |
| A2 | L1 | `wheellayout` spec and capture of P4 | `reveal-land.jpg` | built |
| A3 | L1 | `shop` spec with equal and unequal packs | `tests/specs/shop.spec.luau` | built |
| A4 | L4 | capture of P7 | `shop-port.jpg` | built |
| A5 | L4 | capture of the locked state | `goals-locked-land.jpg`, `-port`, `-tab`; `goals-go-pressed-port.jpg` | built |

## Hand-off
- Done: build in commit `12dc292`. `scripts/check.sh` passed (231257 checks, 0 failed). Captures at 750x381, 401x778 and 1375x1032 in `reports/2026-11-29/gate-panel-fixes/`. The 3D view is white (Studio draw fault). The panels show correctly.
- What I saw:
  - Results: the card fits its content on 3 sizes. The meter shows "Ready!". The ring is smaller so that the tag does not cover it.
  - Shop: no badge. Both names show in full. Each Buy label is on one line.
  - Wheel reveal: the wheel is clear of the bottom. The shelf line showed "..." on the tablet. I fixed it and captured it again.
  - Goals locked: lock, reason and Go. A tap on Go closed the panel and put the pointer on a Snake seat (portrait).
  - Goals unlocked: long goals were cut on portrait. The portrait rows are now 80 px and the text wraps.
- Deviations from the brief: Results ring box 48 px with radius 21. Portrait goal rows 80 px (window 542 px). Go text up to 26 px.
- Reviews: UI Part 1 says "fix first" (`docs/reviews/gate-panel-fixes-ui.md`: 1 Blocker, 4 Major, 7 Minor). The code review (`docs/reviews/gate-panel-fixes-code.md`) was still in progress at the handover. No review fix is in the code.
- Code review result (`docs/reviews/gate-panel-fixes-code.md`): fix first, 0 Blocker, 5 Major, 4 Minor. M1 `Results.luau:230` the ticket icon in the meter tag draws under the tag. M2 `WheelLayout.luau` the wide reveal overflows at safe height 442 to about 503. M3 `GameLayout.luau:1076` low screens drop the best line or pay note. M4 `Quests.luau` set the size cap before the destroy loop. M5 `Menus.luau` the Shop layout does not follow a screen rotation.
- Open from the UI review: (B) "Regulars count" overruns the tablet goal row (`Quests.luau:738-748`). (M) the "+10" in the stub is left of centre (`Results.luau:167`, `UIArcade.luau` is not in this card's files). (M) the shelf glyph is an unreadable emoji (`Icons.luau` is not in this card's files). (M) portrait "Any 3 days" touches the goal circles. (M) unlocked Goals has about 30 words against a limit of 20.
- Unverified: overlap audit and `measure-ui`; restricted, unavailable and error states; a rematch, best line and note on Results; a reveal with a perk and a duplicate; screens below 317 px usable height; UI review Part 2.
- Files held: none.
- Next session needs: read both reviews, fix the Blocker and the Major findings in the card's files, run one re-review, tick Status, commit the review reports and this pack.
- Outstanding items (not yet Backlog cards): the out-of-file findings above; product question for Daniel: both packs give 2 tickets for each Robux, so Medium has no advantage (price or amount change in a later card); process notes for the PO: the Shop keeps 2 coral buttons (P02), and Go points to a cabinet and does not seat the player.

## Verdict
Built (`12dc292`). The review fixes are in `3943c61` and `f4273c6`. The code re-review says ready. The UI verdict is not verified. The open items are Trello cards 416 to 423. A price change is not in this card.
