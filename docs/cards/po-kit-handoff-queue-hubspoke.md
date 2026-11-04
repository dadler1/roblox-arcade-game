# Card pack: PO kit - hand-off note, visible Studio queue, hub and spoke (po-kit-handoff-queue-hubspoke)
Slug: po-kit-handoff-queue-hubspoke · Trends brief: n/a (process) · Date: 2026-11-04
Requirements: R-0030, R-0031, R-0032
Lane: Fix (short form) · Product lane: process · Risk: normal (docs plus one helper script, no game code)

## Requirements covered
| Id | Daniel's request (relayed by session `local_fadd7720`; not verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0030 | A fixed short hand-off note kept in the card pack, not in chat | Hand-off section with five fields in the ticket template, the session brief template and the verifier brief; grep |
| R-0031 | Visible Studio queue; flag holds over 5 minutes; PO checks the queue before dispatch and tells Daniel past 15 minutes | `studio-lock.py status` shows holder, purpose, age, queue and OVERLONG; scratch-copy run; rule text in four files |
| R-0032 | Hub and spoke; must-happen instructions in brief and pack; "received, doing X" reply | Rules in `docs/product/README.md`, `docs/agent-coordination.md`, `docs/workflow.md`; grep |

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-04 |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-04, read back and approved as written |
| Built (commit hash) | [x] see the PO commit message "PO kit: R-0030 R-0031 R-0032" |
| Code review (docs/reviews/<slug>-code.md) | [ ] not needed: docs and a 140-line helper, checked by a scratch-copy run |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket touches
`scripts/studio/studio-lock.py`, `docs/product/ticket-template.md`, `docs/product/verifier-brief.md`, `docs/product/README.md`, `docs/workflow.md`, `docs/agent-coordination.md`, `docs/studio-gotchas.md`, `.claude/skills/po-dispatch/SKILL.md`, `docs/product/ledger.json`.

## Acceptance criteria
- [x] [spec] R-0030 Hand-off section in the three templates.
- [x] [spec] R-0031 `status` shows holder, purpose, age and queue; OVERLONG past 5 minutes; waiters get the lock in order (scratch-copy run: alpha holds, beta and gamma wait, release, beta then gamma acquire).
- [x] [spec] R-0031 PO rule (check before dispatch, tell Daniel past 15 minutes) in README, coordination, gotchas and `po-dispatch`.
- [x] [spec] R-0032 hub and spoke, must-happen and "received, doing X" rules written.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| R-0030 sections exist | L0 | grep 'Hand-off' in the three files | check output | done |
| R-0031 queue and flag | L1 (manual) | scratch-copy run of `studio-lock.py` (three owners, a 7-minute backdated hold) | this pack, Status | done |
| R-0031, R-0032 rule text | L0 | grep 'OVERLONG' and 'Hub and spoke' | check output | done |
| Ledger valid | L1 | `lune run tests/run ledger` | check output | done |

## Hand-off
- Done: docs plus `studio-lock.py` (`status` with queue and OVERLONG, `--wait` joins a first-come queue in `.studio-queue.lock`).
- Unverified: a real two-session queue under load; the verifier lane has not seen it.
- Files held: none, released after the commit.
- Next session needs: nothing; the PO applies the rules from the next dispatch.
- Outstanding items: none.

## Verdict
Ready. Three things: the queue file is git-ignored by `*.lock`; a hold is flagged, never killed; existing packs have no Hand-off section (not retrofitted).
