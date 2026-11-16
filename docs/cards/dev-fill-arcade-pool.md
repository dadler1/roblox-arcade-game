# Card pack: Dev: a DevCommand that fills the arcade pool, so the Mastery window can be seen
Slug: dev-fill-arcade-pool · Trends brief: n/a (fix) · Date: 2026-11-16
Requirements: R-0048
Lane: Fix · Product lane: economy · Risk: normal · Source: Backlog card 266, `docs/reviews/overnight-merge-verify.md`

## Requirements covered
| Id | Criterion served (Daniel's verbatim words are in the ledger) | Check |
|---|---|---|
| R-0048 | criterion 2: daily pool of 90, 20 full then half, never 0, UTC; UI: Mastery window | a DevCommand sets the pool earned (and optionally the UTC day) for the calling player so a playtest can reach the full-pool state, the Mastery button and the half-rate taper |

(Daniel's words for each id are in `docs/product/ledger.json`; this pack is a fix from the verifier's finding and changes no criterion.)

## Preferences and lessons applied
No player-facing UI changes. Dev tooling only; it must be unreachable in a published server.
Lessons: none specific. Rule: DevCommands run only in Studio (see how `DevCommands` is gated today).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-16 (PO, from the verifier finding; no mockup needed, see Verdict) |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-16: fix wave plan approved in chat (three Sonnet builders in group 1, tile ticket in group 2) |
| Built (commit hash) | [x] see the commit log: subject "Add the pool DevCommand" (2026-11-16) |
| Code review (docs/reviews/dev-fill-arcade-pool-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | n/a |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
`src/server/DevCommands.luau` (a new `commands.pool(...)`, following the shape of `commands.tickets` and `commands.quest`), `tests/specs/devcommands.spec.luau` (create if no spec covers it; check `git ls-files tests/specs | grep -i dev` first). Reads and writes the profile only through `DataService` and `PayoutRules`; does not edit them. Claim `src/server/DevCommands.luau` and the spec.

## Acceptance criteria
1. [spec] `commands.pool(amount, day)` sets `arcadePool.earned` (and `games` shares when asked) for the player, clamped to the pool size, through the same functions the payout uses; it never creates tickets or aura. (R-0048.2)
2. [spec] With the pool set to 90 the client view reports `done` and the Mastery button appears; with 0 it is hidden; setting a past UTC day makes the next payout roll the pool as a new day. (R-0048.2)
3. [spec] The command refuses outside Studio, like the other DevCommands.
4. [spec] The `scripts/studio/README.md` or `docs/studio-gotchas.md` dev-command list gains one line naming the command and its arguments.

## Test plan
| Criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1, 2, 3 | L2 | `lune run tests/run devpool` (`tests/scenarios/devpool.scenario.luau`; a spec cannot load DevCommands without the fake world) | `docs/reviews/dev-fill-arcade-pool-build.md` | [x] 37 checks pass |
| 4 | review | diff | build report | [x] line in `docs/studio-gotchas.md` |

## Hand-off
- Done: `commands.pool(amount, dayOffset, games)` in `src/server/DevCommands.luau`; `DevCommands.run` (the one Studio gate, used by the hook); scenario `tests/scenarios/devpool.scenario.luau`; one line in `docs/studio-gotchas.md`. Report: `docs/reviews/dev-fill-arcade-pool-build.md`.
- Unverified: not run in Studio (not allowed for this ticket): the BindableFunction hook, the client redrawing the bar and the Mastery button from the pushed view (only `PoolLayout.view` on the pushed pool is checked).
- Files held: none after the commit.
- Next session needs: a Studio playtest: `("pool", 90)` then open the Earned today card; `("pool", 20, 0, "Snake")` then a Snake payout for the half rate.
- Outstanding items: none.

## Verdict
ready to approve. Finding 4 of `docs/reviews/overnight-merge-verify.md`. 1) Studio-only tool. 2) It unblocks seeing the Mastery window and P4's last fit fix. 3) No economy change; payout rules are untouched.
