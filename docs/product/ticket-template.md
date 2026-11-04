# Ticket template (the card pack plus requirement ids)

A ticket is a card pack in `docs/cards/<slug>.md`: the format `card-pipeline` writes (see `.claude/agents/card-pipeline.md`), with the four additions marked **+**. `po-tickets` briefs `card-pipeline` with these additions and checks the result; the ledger's `tickets` table points at the pack (`python scripts/ledger.py show R-0001`, and `tests/specs/ledger.spec.luau` fails when a non-retrofit pack does not name each id it cites). The Fix lane gets the short form: header, Requirements, criteria, Test plan, Status.

```
# Card pack: <title>
Slug: <slug> · Trends brief: <current | stale since YYYY-MM-DD> · Date: <YYYY-MM-DD>
Requirements: R-0013, R-0014                      <- **+** required: every id this ticket serves
Lane: <Fix | Standard | UI | Economy | Risk high> · Product lane: <ui | venue | game-design | economy | process> · Risk: <normal | high>

## Requirements covered                            <- **+** copied from the ledger, never reworded
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0013 | "all the crowd members are male" | mix at least 35% each, `crowd.spec` cases |

## Preferences and lessons applied                 <- **+** the lane's Brief slice (pasted, not linked) and the lessons rows by date and quote
<the Brief slice from docs/product/preferences/<lane>.md>
Lessons: <date and quote of each row that applies>

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [ ] |
| Approved by Daniel (in chat; record the date and the decisions) | [ ] |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/<slug>-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch                    <- **+** so the PO can plan parallelism and claims
<paths and globs; shared files (`Config.luau`, spec files, `Icons.luau`, `Catalog.luau`) are named explicitly>

## Acceptance criteria
<the card-pipeline consolidated checklist, each tagged [spec], [ui] or [economy], each mapped to a Requirements row>

## Test plan
<`tools/rbxtest/templates/test-plan.md`: Acceptance criterion | Layer | Test id or command | Evidence path | Status. The verifier runs this table.>

## Hand-off                                        <- **+** filled by the builder before it ends; the report in chat is the commit hashes and a pointer to this section
- Done: <commit hashes, what changed in one line>
- Unverified: <what, and the check that would close it>
- Files held: <claims still held; "none, released" once released>
- Next session needs: <one to three lines and the paths to read>
- Outstanding items: <Backlog card name and id for each; "none">

## Verdict
<ready to approve | needs decisions>, the 3 things Daniel most needs to know.
```
