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
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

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
| A1 | L4 | `measure-ui.luau` numbers and captures of H1 to H3 | to be set by the builder | open |
| A2 | L1 | `hudlayout` or `poollayout` spec and captures | to be set by the builder | open |
| A3 | L1 | `doorlayout` spec and captures | to be set by the builder | open |
| A4 | L4 | ui-designer copy line and captures | to be set by the builder | open |
| A5 | L1 | `doorlayout` spec | to be set by the builder | open |

## Hand-off
- Done: build 53fde9e. `scripts/check.sh` passed in the commit hook. Captures and numbers: `reports/2026-11-25/gate-hud-fixes/` (local, not in git).
- What I saw, phone landscape 750x381 (`land-ready.jpg`): the plus is centred, the Today bar spans the pill and the plus, "Ready!" shows, Goals and Gift stand in one column. The Goals badge sits 4 px under the hint line.
- What I saw, phone portrait 401x778 (`port-earn.jpg`): the icons read Help, Battle, then Emotes, Style. "Earn 18" fits. The hint covers part of the aura plate in the world.
- What I saw, tablet 1375x1032 (`tab-ready.jpg`): Spin! sits on the Jump bottom line beside Jump. All HUD rects match the brief. The ticket icon on the dark disc reads on the gold fill.
- Unverified: `measure-ui.luau` (own measure script only), overlap audit, `uicheck`, tablet and portrait after a press, hidden Gift and Goals in Studio, 123,456 tickets, motion of the ticket swell and the ring.
- Files held: none.
- Next session needs: read `docs/reviews/gate-hud-fixes-code.md` and `-ui.md`. Code verdict "fix first", 1 Major: in `DoorLayout.slots` the Spin! slot depends on the doors that show, at sizes that are not the 3 target devices. 5 Minor. UI verdict "fix first", 3 Major: F1 Spin! centre sits left of the Battle door, F2 the done tick on the full Today bar is thin and close to the plus, F3 portrait hint covers the aura plate (the card did not change the hint). Decide F1 to F3, fix, re-review at most once.
- Outstanding items (Backlog cards NOT yet logged): `Results.luau` still shows "x/50"; `uicheck.luau` rule for the drawn plus; PRIZES sign under the top icons on the tablet lobby view; the UI review findings that stay open.

## Verdict
Ready to build. Needs a ui-designer run before the build.
