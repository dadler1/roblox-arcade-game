# Card pack: Tower Stack Together (co-op arcade game)
Slug: game-tower-stack-together · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirement: R-0073 · Ticket: T7 game 4 of 4 (parent pack `docs/cards/coop-games.md`, section 3; shared rules `docs/cards/coop-shared.md`)
Lane: Game design (UI lane for the screen)
Risk: normal (new co-op game on the shared co-op rules; no `DataService`, `ShopService` or remote change)

## Status
| Step | Done |
|---|---|
| Designed (parent pack, Daniel picked it 2026-11-30) | [x] |
| UI mockup (`docs/ui/tower-stack-together.md`, `.html`) | [x] not rendered by eye |
| Built (2026-12-01, owner `tst`) | [x] |
| Code review (`docs/reviews/game-tower-stack-together-code.md`) | [ ] |
| Economy checked after build (simulator: `TowerStack` in `COOP_GAMES`; friends and practice stay inside the ceilings) | [x] |
| Playtested (cabinet in RetroCorner, screen at 750x381) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## PO decisions (PO 7, 2026-12-01)
- `Sim/TowerStack` exposes a wobble value from 0 to 1 (the gauge shows 12 steps). The tower topples at full wobble or when a block misses.
- A perfect drop lowers the wobble by 3 gauge steps. The gauge moves only on a drop. There is no timer.
- Practice mode: every turn belongs to the solo player. The pad never reads WAIT.

## Acceptance criteria
- [ ] [spec] T1. `src/shared/Sim/TowerStack.luau` is pure and deterministic. Same seed and inputs give the same floors on client and server.
- [ ] [spec] T2. Server game (Brick Buddies pattern) with `new`, `start`, `input`, `leave`, `destroy`. The client sends the tick of a drop. The server accepts it in a slack window for lag.
- [ ] [spec] T3. Registered in `GameRegistry` (kind "coop"), `StationService.GameModules`, client `GameUIs`, `Config` (`GameNames`, `SeatsRequired` 2, `Payouts.TowerStack = { perTenFloors = 1, maxTickets = 6 }`) and `HowToPlay`.
- [ ] [economy] T4. 1 ticket per 10 floors, max 6, inside `VersusDailyCap` 60, `CoopSteps`, idle-partner gate. Practice pays from `CoopPractice`. The simulator has the game.
- [ ] [spec] T5. Turns go P1, P2, P1. A 12-bulb ring, a pointer and the DROP or WAIT pad show whose turn it is.
- [ ] [spec] T6. 3 two-seat cabinets on the `TowerStack` arc (footprint w 7) through a `Venue.add*`-style function. If `venuelayout` fails, use 2 cabinets.
- [ ] [spec] T7. No loss framing: the result says "You built N floors together!". It never names the partner whose block missed.
- [ ] [ui] U1. The screen follows the mockup. At 750x381 the DROP pad is 111x84 and clear of the jump and stick zones.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| T1 | L1 | `lune run tests/run towerstack` | tests/specs/towerstack.spec.luau | pass |
| T3 | L1 | `lune run tests/run gameregistry` | tests/specs | pass |
| T2, T4 | L2 | `lune run tests/run --layer L2` (new scenario) | tests/scenarios/towerstack.scenario.luau | pass |
| T4 | L1 | `lune run tests/run economy` | tests/specs/economy.spec.luau | pass |
| T6 | L1 | `lune run tests/run venuelayout` | tests/specs | pass |
| U1 | L4 | `scripts/studio/measure-ui.luau` in a playtest | docs/ui/tower-stack-together.md | not run (no Studio in this session) |
