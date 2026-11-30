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
| Designed (this pack) | [ ] |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [x] offline parts only, see git log "R-0058" |
| Code review (docs/reviews/gate-g2-shot-states-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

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
| A1 | L4 | capture of P1 and P2 | to be set by the builder | open |
| A2 | L4 | capture of G2, G3 and G4 | to be set by the builder | open |
| A3 | L4 | capture of P9 and P3 | to be set by the builder | open |
| A4 | L4 | one table row for each of the 8 views in the build report | to be set by the builder | open |
| A5 | L4 | captures of V1 to V8 and the hud shots | to be set by the builder | open |
| A6 | L1 | `python scripts/visual-diff.py diff` on 2 sets | to be set by the builder | open |

## Hand-off
- Done: the offline parts. The new DevCommands `results`, `snakepose` and `aurapose` make the states. The goals shot unlocks 3 goals. `gate-mode.luau` has the modes `armclash`, `armsnake` and `thaw`. Each venue camera has a fixed anchor (comment on Trello card 375) and a reason row in `docs/releases/README.md`, section "Venue cameras". The old venue masks are gone, except the common mask.
- Tests: `scripts/check.sh --fix` passed (230904 checks, 0 failed) before the commit. `devcommands_gate.spec` covers the win payout, the Snake seed, 3 goals and 4 wheels. `visualgate.spec` makes sure that each eye is in its zone and outside each station.
- Unverified: all criteria in Studio. On 2026-11-29 Studio drew the 3D view white, so the builder made no capture. Nobody ran `gate-mode.luau`, `aurapose` with a real regular, or the 8 cameras. There are no "What I saw" lines and no visual diff. The spec checks only stations, not props, so a camera can still be inside a model.
- Files held: none after the commit.
- Next session needs: a Studio window that draws. Capture 2 sets, run `python scripts/visual-diff.py diff`, open each shot and write 1 "What I saw" line. Tune the cameras and add masks only where the 2 sets differ.
- Outstanding items: see the Backlog cards.

## Verdict
Ready to build. Run after G1. This card adds Studio-only commands and does not change live play.
