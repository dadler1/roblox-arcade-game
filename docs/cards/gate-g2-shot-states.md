# Card pack: Gate G2: shot states players see and designed venue cameras
Slug: gate-g2-shot-states · Trends brief: current
Date: 2026-11-25
Requirements: R-0058
Lane: Standard · Product lane: process · Risk: normal
Agents: builder (Sonnet), code-reviewer

Plan approved by Daniel in chat on 2026-11-25 (4-part plan: research, ledger, tickets, builds). Design: No design run. The builder applies the design lens to each camera and writes the reason.

## Requirements covered
| Id | Daniel's words (verbatim when quoted) | Acceptance criterion and its check |
|---|---|---|
| R-0058 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | The results shots show a win with a ticket payout above 0. Check: capture of P1 and P2 |
| R-0058 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | The arcade shots show a game in play with a score above 0. The clash shot shows the clash panel, the opponent and the aura. Check: capture of G2, G3 and G4 |
| R-0058 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | The goals shot shows 3 goals. The wheel menu shot shows 4 wheels. Check: capture of P9 and P3 |
| R-0058 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | Each venue camera has a written reason from `docs/design-review-lens.md`: the zone hero and a prop that shows what to do. Check: one table row for each of the 8 views in the build report |
| R-0058 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | No venue camera is inside a model. No HUD control covers a venue hero or a neon sign text. Check: captures of V1 to V8 and the hud shots |
| R-0058 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | Two captures of one build give 0 changed shots. Check: `python scripts/visual-diff.py diff` on 2 sets |

## Preferences and lessons applied
Read `docs/product/preferences/process.md`, section "Brief slice". The binding points:
- Token care: Grep or line ranges, one commit for one card, Sonnet by default.
- Claim before you edit. Commit through `scripts/commit-lock.py`. No push and no publish.

Lessons: 2026-11-25 (`docs/quality-lessons.md`): "Before any build reaches Daniel, Claude reviews every gate shot itself against the eyes-on checklist".
Findings: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Rules: `docs/ui/principles.md` P01, P07, P22.

## Findings covered

`docs/reviews/gate-shots-po-eyes-2026-11-25.md`: all rows of "Wrong state in the shot". Venue rows lobby, prizehall, raceway, arcade (camera part).
Layout rows "HUD icons on top of the PRIZES neon sign text" and "a Racers steering wheel overlaps the Jump button".
Do the cameras again after the card `gate-venue-dress`, because the rooms change.
The wheel menu state needs card R-0056 (the 4th wheel, built in f73d79b).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [x] `a3b547b`, `cf0c8a5`, `1dc4f67`, `4b23a76`, `9058aa7`. A4, A5 and A6 are not all met |
| Code review (docs/reviews/gate-g2-shot-states-code.md) | [x] |
| Fixes re-reviewed | [x] `cf0c8a5` ready. `1dc4f67` ready (4 Minors). `9058aa7` code ready (4 Minors). The 1 evidence Major is A6 |
| UI checked, if UI lane | not UI lane |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [x] |

## Files this ticket will touch
- `tests/golden-shots.json`
- `scripts/studio/gate-shots.luau`
- `scripts/studio/gate-mode.luau`
- `src/server/DevCommands.luau` (new Studio-only states)
- `tests/specs/devcommands_gate.spec.luau`, `visualgate.spec.luau`
- `docs/releases/README.md`

## Acceptance criteria
- [ ] The results shots show a win with a ticket payout above 0 [ui] (R-0058)
- [ ] The arcade shots show a game in play with a score above 0. The clash shot shows the clash panel, the opponent and the aura [ui] (R-0058)
- [ ] The goals shot shows 3 goals. The wheel menu shot shows 4 wheels [ui] (R-0058)
- [ ] Each venue camera has a written reason from `docs/design-review-lens.md`: the zone hero and a prop that shows what to do [ui] (R-0058)
- [ ] No venue camera is inside a model. No HUD control covers a venue hero or a neon sign text [ui] (R-0058)
- [ ] Two captures of one build give 0 changed shots [spec] (R-0058)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L4 | capture of P1 and P2 | `docs/releases/2026-11-29-g2b/what-i-saw.md` | pass |
| A2 | L4 | capture of G2, G3 and G4 | `docs/releases/2026-11-29-g2b/what-i-saw.md` | pass |
| A3 | L4 | capture of P9 and P3 | `docs/releases/2026-11-29-g2b/what-i-saw.md` | pass |
| A4 | L4 | one table row for each of the 8 views in the build report | `docs/releases/2026-11-29-g2d/what-i-saw.md` | fail: V6 (see `docs/releases/2026-11-29-g2h/what-i-saw.md`) |
| A5 | L4 | captures of V1 to V8 and the hud shots | `docs/releases/2026-11-29-g2d/what-i-saw.md`, `docs/releases/2026-11-29-g2b/what-i-saw.md` | fail: V6, H1, H3 |
| A6 | L1 | `python scripts/visual-diff.py diff` on 2 sets | `docs/releases/2026-11-29-g2h/diff.json` | fail: 22 same, 2 changed (`wheel-menu-land`, `venue-partyroom`) |

## Hand-off
- Done: the review of `1dc4f67`, the capture steps (`4b23a76`), the fixed render level and the still motions (`9058aa7`).
- Tests: the full suite passed on `9058aa7` (231451 checks, 0 failed).
- Studio: 2 capture pairs of 24 shots. Pair g2e and g2f gave 23 same and 1 changed. Pair g2g and g2h gave 22 same and 2 changed.
- Open: A6 fails. The Basic wheel prize pictures change and the Party Room lamps were dark in 1 set. A4 fails for V6. A5 fails for V6, H1 and H3.
- Gate G3 (R-0059) must not start: G2 is not closed.
- Outstanding items: see the Backlog cards.

## Verdict
Ready to build. Run after G1. This card adds Studio-only commands and does not change live play.
