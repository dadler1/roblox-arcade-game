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
| Designed (this pack) | [ ] |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/gate-panel-fixes-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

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
| A1 | L1 | layout specs and captures of P1 to P9 | to be set by the builder | open |
| A2 | L1 | `wheellayout` spec and capture of P4 | to be set by the builder | open |
| A3 | L1 | `shop` spec with equal and unequal packs | to be set by the builder | open |
| A4 | L4 | capture of P7 | to be set by the builder | open |
| A5 | L4 | capture of the locked state | to be set by the builder | open |

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to build. Needs a ui-designer run before the build. A price change is not in this card.
