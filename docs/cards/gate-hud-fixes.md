# Card pack: HUD: centred Plus, one grid for chips and buttons, clear Spin meter
Slug: gate-hud-fixes · Trends brief: current
Date: 2026-11-25
Requirements: R-0060
Lane: UI · Product lane: ui · Risk: normal
Agents: builder (Sonnet), code-reviewer, then ui-reviewer Parts 1 and 2

Plan approved by Daniel in chat on 2026-11-25 (4-part plan: research, ledger, tickets, builds). Design: Design run open: `ui-designer` writes the brief and the mockup for the 3 devices before the build.

## Requirements covered
| Id | Daniel's words (verbatim when quoted) | Acceptance criterion and its check |
|---|---|---|
| R-0060 | "The Today 0/90 widget ... looks awkward in its positioning"; "The Plus next to the 520 tickets ... is off-center from the circle it's in"; "The spin button at the bottom of the screen is awkwardly positioned" | The Plus glyph centre is within 1 px of the centre of its circle on 3 devices. Check: `measure-ui.luau` numbers and captures of H1 to H3 |
| R-0060 | "The Today 0/90 widget ... looks awkward in its positioning"; "The Plus next to the 520 tickets ... is off-center from the circle it's in"; "The spin button at the bottom of the screen is awkwardly positioned" | The Today chip sits on the same grid as the ticket readout, with one shared edge and one shared gap. Check: `hudlayout` or `poollayout` spec and captures |
| R-0060 | "The Today 0/90 widget ... looks awkward in its positioning"; "The Plus next to the 520 tickets ... is off-center from the circle it's in"; "The spin button at the bottom of the screen is awkwardly positioned" | The Spin button shares an edge or a baseline with the other doors. It stays in thumb reach and clear of the Jump button. Check: `doorlayout` spec and captures |
| R-0060 | "The Today 0/90 widget ... looks awkward in its positioning"; "The Plus next to the 520 tickets ... is off-center from the circle it's in"; "The spin button at the bottom of the screen is awkwardly positioned" | A new player understands the Spin meter. Replace "50/50" with a text or a mark that says what it counts. Check: ui-designer copy line and captures |
| R-0060 | "The Today 0/90 widget ... looks awkward in its positioning"; "The Plus next to the 520 tickets ... is off-center from the circle it's in"; "The spin button at the bottom of the screen is awkwardly positioned" | The top-right icons have the same order in portrait and landscape. Check: `doorlayout` spec |

## Preferences and lessons applied
Read `docs/product/preferences/ui.md`, section "Brief slice", before the design run. The binding points:
- Phone landscape 750x381 first. Also measure 401x778 and 1375x1032.
- Centred, spaced, fun. Measure the centres of each container and icon in Studio.
- Look at your own screenshots before you report. Fix what you see.
- UI is built in code with `UI.make`. Use `hangout-ui-style` and `docs/ui/principles.md`.

Lessons: 2026-11-25 (`docs/quality-lessons.md`): "Before any build reaches Daniel, Claude reviews every gate shot itself against the eyes-on checklist".
Findings: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Rules: `docs/ui/principles.md` P04, P05, P07, P10, P12.

## Notes

The Spin meter text is set in `src/client/Door.luau` (`setMeterText`). Read `docs/ui/hud-doors.md` first.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] brief `docs/ui/gate-hud-fixes.md`; the builder session approved it |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [x] 53fde9e |
| Code review (docs/reviews/gate-hud-fixes-code.md) | [x] fix first; fixes open |
| Fixes re-reviewed | [x] e869553: code ready, UI ready for F1 and F2 |
| UI checked, if UI lane | [x] Part 1 ready. The Studio audits are a Backlog card |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [x] Trello 395 to 405 |

## Files this ticket will touch
- `src/client/Doors.luau`, `Door.luau`, `Progress.luau`, `Main.client.luau` (HUD part)
- `src/shared/DoorLayout.luau`, `HudLayout.luau`, `PoolLayout.luau`
- `tests/specs/doorlayout.spec.luau`, `hudlayout.spec.luau`, `hudcentring.spec.luau`, `poollayout.spec.luau`
- `src/shared/Config.luau` (shared file: do not run at the same time as `gate-panel-fixes`)

## Acceptance criteria
- [ ] The Plus glyph centre is within 1 px of the centre of its circle on 3 devices [ui] (R-0060)
- [ ] The Today chip sits on the same grid as the ticket readout, with one shared edge and one shared gap [spec] (R-0060)
- [ ] The Spin button shares an edge or a baseline with the other doors. It stays in thumb reach and clear of the Jump button [spec] (R-0060)
- [ ] A new player understands the Spin meter. Replace "50/50" with a text or a mark that says what it counts [ui] (R-0060)
- [ ] The top-right icons have the same order in portrait and landscape [spec] (R-0060)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L4 | `measure-ui.luau` numbers and captures of H1 to H3 | `reports/2026-11-29/gate-hud-fixes/` `measure.txt`: offset 0.00 on 3 devices | pass |
| A2 | L1 | `hudlayout` or `poollayout` spec and captures | `reports/2026-11-29/gate-hud-fixes/`, `poollayout` and `hudcentring` specs | pass |
| A3 | L1 | `doorlayout` spec and captures | `reports/2026-11-29/gate-hud-fixes/`, `doorlayout` spec | pass |
| A4 | L4 | ui-designer copy line and captures | `reports/2026-11-29/gate-hud-fixes/`, captures of "Earn 18" and "Ready!" | pass for 2 states |
| A5 | L1 | `doorlayout` spec | `doorlayout` spec | pass |

## Hand-off
- Done: build 53fde9e, fixes e869553. `scripts/check.sh` passed. Captures and numbers: `reports/2026-11-29/gate-hud-fixes/` (local, not in git).
- What I saw, phone landscape 750x381 (`land-ready.jpg`): Spin! is under Battle (centre 582), the new tick reads, the hint is close to the Goals badge.
- What I saw, phone portrait 401x778 (`port-earn.jpg`): "Earn 18" fits, the plus is centred, the hint covers the aura plate.
- What I saw, tablet 1375x1032 (`tab-ready.jpg`): Spin! is under Help (centre 1047) on the Jump bottom line, the tick is clean.
- Backlog cards logged (Trello 395 to 404): hint on the aura plate, Results "x/50", audit rule for the plus, PRIZES sign, spin meter words, HUD test pins, Gift and Goals alignment, Today bar ring, Goals badge space, tablet Sprint size.
- Both re-reviews say "ready". The last card (405) holds the Studio audits and states that nobody checked.
- Note: at 700 to 763 px wide and 700 px or more high, Spin! uses the fallback place (rule 2 of the brief). These are not target sizes.
- Files held: none.

## Verdict
Ready to build. Needs a ui-designer run before the build.
