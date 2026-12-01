# Card pack: Shared co-op rules (CoopSteps, idle-partner gate, practice mode)
Slug: coop-shared · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirement: R-0073 · Ticket: T7 shared work (parent pack `docs/cards/coop-games.md`)
Lane: Economy
Risk: high (changes `StationService` payout paths and the diminishing-returns rule; Opus code review and a re-review)

## Status
| Step | Done |
|---|---|
| Designed (parent pack; PO 5 decisions 2026-11-30) | [x] |
| Built (2026-12-01, owner `cs`) | [x] |
| Code review on Opus (`docs/reviews/coop-shared-code.md`) | [x] |
| Fixes re-reviewed | [ ] |
| Economy checked after build (simulator: `coopFriends` and `coopPracticeFarm` profiles hold the ceilings) | [x] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## What
The rules that the 3 co-op games (Snack Tray Tilt, Bottle Splash Team, Tower Stack Together) share. No game is built here. Source of every number: `docs/reviews/coop-games-economy.md`, findings 2, 5, 6, 8 and "Recommended Config changes".

## Acceptance criteria
- [ ] [spec] C1. `Config.DiminishingReturns.CoopSteps` = 6 full, 4 half, then 0. `StationService` uses it for games of kind "coop" in `GameRegistry` (Brick Buddies too). Versus games keep `Steps`.
- [ ] [spec] C2. Idle-partner gate: in a co-op round, a player with no valid input gets 0 tickets. The partner with input gets the normal pay. The server counts inputs. The client sends nothing new.
- [ ] [spec] C3. Practice mode: one player can start a co-op game alone. It pays from pool key `CoopPractice` (Share 10), half the co-op tickets rounded down, and only for progress (at least 1 unit). It writes no pair record and does not touch `VersusDailyCap`.
- [ ] [spec] C4. Co-op rounds stay inside `VersusDailyCap` 60. `ArcadePool.Daily` stays 90. No ceiling rises.
- [ ] [spec] C5. All tickets go through `DataService.addTickets`. No change to `DataService`, `ShopService` or `ProcessReceipt`.
- [ ] [economy] C6. The simulator knows `CoopPractice` and the co-op payout shapes (`Economy.ASSUMPTIONS`, `basePayout`, `isVersus`) so the 3 games can add rows. `lune run tests/run economy` passes.
- [ ] [spec] C7. A practice round shows a soft line before the start: "Practice: half tickets. Bring a friend for full tickets." No loss framing.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| C1 | L1/L2 | `lune run tests/run coop` (spec and scenario) | tests/specs/coop.spec.luau, tests/scenarios/coop.scenario.luau | pass |
| C2, C3, C4 | L2 | `lune run tests/run coop` (Brick Buddies as the sample game; it lists itself in `Config.CoopPractice.Games` only inside the scenario) | tests/scenarios/coop.scenario.luau | pass |
| C5 | review | code-reviewer on Opus | docs/reviews/coop-shared-code.md | pass |
| C6 | L1 | `lune run tests/run economy` | tests/specs/economy.spec.luau | pass |
| C7 | L1 (copy), L4 (screen) | `lune run tests/run coop` checks the server message and copy; `WaitingPanel` shows the line above the panel | tests/specs/coop.spec.luau | copy pass; screen not checked in Studio |

## Notes from the build
- A lone player starts practice after `Config.CoopPractice.WaitSeconds` (20) only for a game listed in `Config.CoopPractice.Games`. Each new co-op game adds itself when one player can play it. Brick Buddies does not (its paddles keep to one half each).
- The idle gate needs `Config.CoopPractice.MinInputs` (3) valid inputs. A game returns true from `input` or `arcadeInput` for an input that changed something.
- `CoopPractice` has no tile on the pool card (spec exempts it). The results note shows it.
