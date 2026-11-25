# Card pack: Gate G1: shot codes and groups on the review page
Slug: gate-g1-shot-codes · Trends brief: current
Date: 2026-11-25
Requirements: R-0057
Lane: Standard · Product lane: process · Risk: normal
Agents: builder (Sonnet), code-reviewer

Plan approved by Daniel in chat on 2026-11-25 (4-part plan: research, ledger, tickets, builds). Design: No design run. The code table below is the design.

## Requirements covered
| Id | Daniel's words (verbatim when quoted) | Acceptance criterion and its check |
|---|---|---|
| R-0057 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | Each golden shot has a unique short code and a group. Groups are HUD (H), Panels (P), Games (G) and Venue (V). Ids do not change. Check: `lune run tests/run visualgate` fails on a missing or double code |
| R-0057 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | The review page shows the code large on each picture, with the group and the device. Check: `python scripts/visual-gate.py selftest` and a screenshot of the page |
| R-0057 | "I want to come up with a plan to make sure that you review these yourself with these things in mind before sending me new versions in the future." | The page orders the shots by group. A shot code in the viewer title matches the picture. Check: screenshot of the page and the viewer |

## Preferences and lessons applied
Read `docs/product/preferences/process.md`, section "Brief slice". The binding points:
- Token care: Grep or line ranges, one commit for one card, Sonnet by default.
- Claim before you edit. Commit through `scripts/commit-lock.py`. No push and no publish.

Lessons: 2026-11-25 (`docs/quality-lessons.md`): "Before any build reaches Daniel, Claude reviews every gate shot itself against the eyes-on checklist".
Findings: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Rules: `docs/ui/principles.md`.

## Shot codes

| Group | Codes in order |
| --- | --- |
| HUD | H1 hud-land, H2 hud-port, H3 hud-tab |
| Panels | P1 results-land, P2 results-tab, P3 wheel-menu-land, P4 wheel-reveal-land, P5 wheel-reveal-tab, P6 shop-land, P7 shop-port, P8 shop-tab, P9 goals-land |
| Games | G1 board-land, G2 arcade-land, G3 arcade-port, G4 clash-land |
| Venue | V1 lobby, V2 arcade, V3 raceway, V4 prizehall, V5 boardcafe, V6 foodcourt, V7 partyroom, V8 videoalley |

The code `G1` is a shot code. The card name "Gate G1" is not a shot code.
A new shot gets the next free number in its group. A code is never used again.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [ ] |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/gate-g1-shot-codes-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `tests/golden-shots.json` (new fields `code`, `group`)
- `scripts/visual-gate.py`
- `tests/specs/visualgate.spec.luau`
- `docs/releases/README.md`

## Acceptance criteria
- [ ] Each golden shot has a unique short code and a group. Groups are HUD (H), Panels (P), Games (G) and Venue (V). Ids do not change [spec] (R-0057)
- [ ] The review page shows the code large on each picture, with the group and the device [ui] (R-0057)
- [ ] The page orders the shots by group. A shot code in the viewer title matches the picture [ui] (R-0057)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L1 | `lune run tests/run visualgate` fails on a missing or double code | to be set by the builder | open |
| A2 | L4 | `python scripts/visual-gate.py selftest` and a screenshot of the page | to be set by the builder | open |
| A3 | L4 | screenshot of the page and the viewer | to be set by the builder | open |

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to build. Do this card first. G2 and G3 edit the same files.
