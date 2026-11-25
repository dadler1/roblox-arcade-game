# Card pack: Gate G3: Claude reviews each shot before Daniel sees a build
Slug: gate-g3-eyes-on-pass · Trends brief: current
Date: 2026-11-25
Requirements: R-0059
Lane: Standard · Product lane: process · Risk: normal
Agents: builder (Sonnet), code-reviewer

Plan approved by Daniel in chat on 2026-11-25 (4-part plan: research, ledger, tickets, builds). Design: No design run. The checklist is the design. Write it first and send it to the PO.

## Requirements covered
| Id | Daniel's words (verbatim when quoted) | Acceptance criterion and its check |
|---|---|---|
| R-0059 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | A reviewer agent checks each shot against a checklist from the findings file and `docs/ui/principles.md`. It writes one JSON file for each shot. Check: 34 findings replayed on the set `2026-11-24-finalB`: the report names the caught and the missed findings. At most 4 misses |
| R-0059 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | New measured check: a glyph centre is within 1 px of the centre of its circle. Check: planted off-centre Plus fails the audit |
| R-0059 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | New measured check: panel fill ratio. The empty band under the last element is within the limit in the principles file. Check: the shop-tab shot of `finalB` fails |
| R-0059 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | New measured check: each panel frame is inside the screen, not only the content rects. Check: the board-land shot of `finalB` fails |
| R-0059 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | New measured check: the audit flags a venue view below a mean brightness limit as dark. Check: the audit flags the partyroom shot of `finalB` and not the arcade shot |
| R-0059 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | The review page shows the findings for each shot under its code. Check: screenshot of the page |
| R-0059 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | The gate refuses "ready for Daniel" while a finding has no fix and no listed reason. Check: `visualgate.spec` case with one open finding |

## Preferences and lessons applied
Read `docs/product/preferences/process.md`, section "Brief slice". The binding points:
- Token care: Grep or line ranges, one commit for one card, Sonnet by default.
- Claim before you edit. Commit through `scripts/commit-lock.py`. No push and no publish.

Lessons: 2026-11-25 (`docs/quality-lessons.md`): "Before any build reaches Daniel, Claude reviews every gate shot itself against the eyes-on checklist".
Findings: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Rules: `docs/ui/principles.md` P01 to P25. Measured checks: P06, P11, P12, P24.

## Notes

- Each checklist line cites a rule id of `docs/ui/principles.md` or a row of `docs/reviews/gate-shots-po-eyes-2026-11-25.md`.
- P24 has no source and no calibration. Calibrate it: `venue-partyroom` must fail and `venue-arcade` must pass.
- The reviewer opens the picture. A measured line that passes does not close a line found by eye.
- Keep the cost low: one Sonnet agent for each group of shots, 4 agents for one set.
- The brightness check reads the picture file. Use the Python standard library, as `visual-diff.py` does.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [ ] |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/gate-g3-eyes-on-pass-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `scripts/visual-gate.py`
- `scripts/mockjudge/studio-audit.mjs`
- `scripts/studio/gate-measure.luau`
- `tests/golden-shots.json`
- `tests/specs/visualgate.spec.luau`
- new `docs/product/eyes-on-checklist.md`
- new `.claude/agents/shot-reviewer.md`
- `docs/releases/README.md`, `docs/workflow.md`, `docs/launch-checklist.md`

## Acceptance criteria
- [ ] A reviewer agent checks each shot against a checklist from the findings file and `docs/ui/principles.md`. It writes one JSON file for each shot [spec] (R-0059)
- [ ] New measured check: a glyph centre is within 1 px of the centre of its circle [spec] (R-0059)
- [ ] New measured check: panel fill ratio. The empty band under the last element is within the limit in the principles file [spec] (R-0059)
- [ ] New measured check: each panel frame is inside the screen, not only the content rects [spec] (R-0059)
- [ ] New measured check: the audit flags a venue view below a mean brightness limit as dark [spec] (R-0059)
- [ ] The review page shows the findings for each shot under its code [ui] (R-0059)
- [ ] The gate refuses "ready for Daniel" while a finding has no fix and no listed reason [spec] (R-0059)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L1 | 34 findings replayed on the set `2026-11-24-finalB`: the report names the caught and the missed findings. At most 4 misses | to be set by the builder | open |
| A2 | L1 | planted off-centre Plus fails the audit | to be set by the builder | open |
| A3 | L1 | the shop-tab shot of `finalB` fails | to be set by the builder | open |
| A4 | L1 | the board-land shot of `finalB` fails | to be set by the builder | open |
| A5 | L1 | the audit flags the partyroom shot of `finalB` and not the arcade shot | to be set by the builder | open |
| A6 | L4 | screenshot of the page | to be set by the builder | open |
| A7 | L1 | `visualgate.spec` case with one open finding | to be set by the builder | open |

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to build. Run after G1 and G2. It needs the final shot list.
