# Card pack: game registry and SoloReplay base (AR1)

Slug: game-registry-solo-replay. Trello card f3430a. Lane: Standard. Risk: high (StationService and payouts). Owner: c1-batch.

## Summary
A new solo game must need about 3 files, not edits in many places. This card adds one registry row for each game. It adds one shared base for the solo cabinets that the server replays. It moves the solo payout code out of `StationService`.

## Acceptance criteria
- [x] AC1 Each game has one row in `src/shared/GameRegistry.luau` with its kind and its payout kind. The name and the seats stay in `Config` and the registry reads them from there.
- [x] AC2 `StationService.payout` picks the payout path from the registry row. No branch names a solo game.
- [x] AC3 Each solo cabinet pays and shows its results card through one entry in `src/server/GamePayouts.luau`. Titles, details, pool flags and Play Again do not change.
- [x] AC4 Snake, Snack Drop, Basket Toss, Run and Escape and Fizz Float extend `src/server/SoloReplay.luau`. Their replay, their payout input and their timers do not change.
- [x] AC5 Every spec that existed before the card passes. Two specs read moved text, so they read the new file too (`gamecopy.spec`, `bumpernoreward.spec`). `replaycontract.spec` has new pinned checksums, because this is the approved X-card for those files.
- [x] AC6 A new spec checks the registry against `Config`, the payout entries against `TicketService`, and the base life cycle (start, finish once, forfeit, leave, destroy).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1, AC2, AC3 | L1 | `lune run tests/run gameregistry` | `docs/reviews/C1-economy-build.md` | pass |
| AC4 | L1 | `lune run tests/run gameregistry` and `lune run tests/run replaycontract` | same | pass |
| AC5 | L1 + L2 | `lune run tests/run` (all specs and scenarios) | same | pass |
| AC6 | L1 | mutation checks of the new rows (5 mutations, all caught) | same | pass |
| Risk high: review | review | code review by the `code-reviewer` agent (Opus) | `docs/reviews/game-registry-solo-replay-code.md` | pass after fixes |

## Not verified
- No Studio run. A solo round in Studio (sit, play, result card, Play Again) is a check for the verifier.
- Nothing in the economy changes. No payout number moved.

## Hand-off
- Done: registry, base, payout entries, specs, checklist note.
- Files held: none after the commit.
- Next: a new solo game follows `docs/ui/new-arcade-game-checklist.md`, section "Game registry".
