# Card pack: Bottle Splash Team (co-op arcade game)
Slug: game-bottle-splash-team · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirement: R-0073 · Ticket: T7 game 3 of 4 (parent pack `docs/cards/coop-games.md`, section 2; shared rules `docs/cards/coop-shared.md`)
Lane: Game design (UI lane for the screen)
Risk: normal (new co-op game on the shared co-op rules; no `DataService`, `ShopService` or remote change)

## Status
| Step | Done |
|---|---|
| Designed (parent pack, Daniel picked it 2026-11-30) | [x] |
| UI mockup (`docs/ui/bottle-splash-team.md`, `.html`) | [x] not rendered by eye; tablet keep-out boxes in the html are drawn at phone size (the brief has the right values) |
| Built (2026-12-01, owner `bst`) | [x] |
| Code review (`docs/reviews/game-bottle-splash-team-code.md`) | [x] 0 Blocker, 0 Major |
| Economy checked after build | [x] simulator row added |
| Playtested (cabinet in SportsCourt, screen at 750x381) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## PO decisions (PO 7, 2026-12-01)
- A wave ends after 8 splashes.
- A miss costs no time. This changes the parent pack, which took time off a shared clock. Reason: kind to young players, no loss framing.
- Practice mode: the pal half of each gold bottle starts lit, so a solo player can make a double.
- If the pal leaves, the round ends and pays for the waves done.

## Acceptance criteria
- [ ] [spec] B1. `src/shared/Sim/BottleSplash.luau` is pure and deterministic. Same seed and inputs give the same score on client and server.
- [ ] [spec] B2. Server game with `new`, `start`, `input`, `leave`, `destroy`. Clients send taps with a tick. The server judges the gold window (0.5 s) inside a slack window for lag.
- [ ] [spec] B3. Registered in `GameRegistry` (kind "coop"), `StationService.GameModules`, client `GameUIs`, `Config` (`GameNames`, `SeatsRequired` 2, `Payouts.BottleSplash = { perWave = 1, maxTickets = 4 }`) and `HowToPlay`.
- [ ] [economy] B4. 1 ticket per wave, max 4, inside `VersusDailyCap` 60, `CoopSteps`, idle-partner gate. Practice pays from `CoopPractice`. The simulator has the game.
- [ ] [spec] B5. Blue bottles are player 1, orange are player 2. Gold bottles need both within 0.5 s. The left plaque is always YOU.
- [ ] [spec] B6. 2 two-seat cabinets in the `BottleSplash` slots (footprint w 7) through a `Venue.add*`-style function. `venuelayout` spec passes.
- [ ] [spec] B7. No loss framing. Corks pop and water splashes. No broken glass, no buzzer, no red on a miss.
- [ ] [ui] U1. The screen follows the mockup. At 750x381 each bottle cell is at least 72 px and clear of the jump and stick zones.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| B1, B5 | L1 | `lune run tests/run bottlesplash` | tests/specs/bottlesplash.spec.luau | pass |
| B3 | L1 | `lune run tests/run gameregistry` | tests/specs | pass |
| B2, B4 | L2 | `lune run tests/run --layer L2` (new scenario) | tests/scenarios | pass |
| B4 | L1 | `lune run tests/run economy` | tests/specs/economy.spec.luau | pass |
| B6 | L1 | `lune run tests/run venuelayout` | tests/specs | pass |
| U1 | L4 | `scripts/studio/measure-ui.luau` in a playtest | docs/ui/bottle-splash-team.md | todo (Studio) |
