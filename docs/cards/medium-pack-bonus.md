# Card pack: Medium ticket pack gives a bonus
Slug: medium-pack-bonus · Trends brief: current · Date: 2026-11-29
Requirements: R-0065
Lane: economy · Product lane: economy · Risk: high (the grant amount that `ProcessReceipt` gives)
Agents: builder (Opus), code-reviewer, then ui-reviewer Part 1

Decided by Daniel in chat on 2026-11-29 (PO 3 session): "Give Medium a bonus". The economy-analyst set the value (`docs/reviews/r0065-medium-bonus-economy.md`). The PO accepted it.

## Requirements covered
| Id | Daniel's words | Acceptance criterion and its check |
|---|---|---|
| R-0065 | "Give Medium a bonus" | `TicketsMedium` gives 350 tickets for 150 Robux. Small stays 100 for 50. Check: `tests/specs/shop.spec.luau` |
| R-0065 | as above | The Shop shows the tag `+50 bonus` on the Medium pack only. The tickets line says `+350 tickets`. Check: spec and captures at 3 sizes |
| R-0065 | as above | The Creator Dashboard text for Medium matches 350 tickets. Check: a `Needs Human` card for Daniel |

## PO decisions (2026-11-29)
- Value: 350 tickets at 150 Robux (+16.7%, one extra Basic spin). The Robux price does not change, so the dashboard price stays.
- Tag text: `+50 bonus`. It states a fact. No countdown and no urgency words.
- Decision 7 in `docs/cards/progression-without-a-wall.md`: the PO accepts that bought tickets fill the meter 16.7% more for each Robux on Medium. Update AC19 in that pack to match.
- Restricted accounts still see no packs.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat, 2026-11-29: "Give Medium a bonus") | [x] |
| Built (commit hash) | [x] 139feaa |
| Code review (docs/reviews/medium-pack-bonus-code.md) | [x] ready: 0 Blocker, 0 Major, 2 Minor |
| Fixes re-reviewed | [x] not needed: no Blocker or Major |
| UI checked | [x] Part 1 ready (docs/reviews/medium-pack-bonus-ui.md, 3 Minor). Captures at 3 sizes in `docs/reviews/medium-pack-bonus-shots/` |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [x] cards 435 (Needs Human), 436, 437, 438, 439 |

## Files this ticket will touch
- `src/shared/Config.luau`: `TicketsMedium` amount and the comment at lines 2425 to 2429
- The Shop tag text (find it with Grep for the old "Best value" tag in `src/client/`)
- `tests/specs/shop.spec.luau` (lines 90, 120, 152) and `tests/specs/menulayout.spec.luau` (line 246)
- `docs/design.md` (lines 93 to 96 and 246), `docs/cards/progression-without-a-wall.md` (AC19)
- Shared files: `Config.luau` and the Shop. Do not run at the same time as `aura-arcade-name`.

## Acceptance criteria
- [x] Medium gives 350 tickets for 150 Robux, Small 100 for 50 [spec] (R-0065)
- [x] Only Medium shows `+50 bonus`, and no text clips on 750x381, 401x778 and 1375x1032 [ui] (R-0065)
- [x] A purchase of Medium grants 350 tickets through `DataService.addTickets` [spec] (R-0065)
- [x] A `Needs Human` card asks Daniel to check the dashboard text for Medium (R-0065)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L1 | `lune run tests/run shop` (shop.spec: Small 100/50, Medium 350/150) | build report | pass |
| A2 | L4 | Shop captures at 3 sizes. Measured: the tag ends 91 px left of Buy at 750x381; Buy is under the words at 401x778 | `docs/reviews/medium-pack-bonus-shots/shop-750x381.jpg`, `shop-401x778.jpg`, `shop-1375x1032.jpg` | pass |
| A3 | L2 | `tests/scenarios/shop.scenario.luau` "a Medium purchase grants 350 tickets through addTickets" | build report | pass |
| A4 | manual | Trello card 435 (`Needs Human`) | build report | pass |

## Hand-off
- Files held: none (released after the close-out commit).

## Verdict
Ready to build after `aura-arcade-name` commits.
