# Card pack: Snack Tray Tilt (co-op arcade game)
Slug: game-snack-tray-tilt · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirement: R-0073 · Ticket: T7 game 2 of 4 (parent pack `docs/cards/coop-games.md`, section 1; shared rules `docs/cards/coop-shared.md`)
Lane: Game design (UI lane for the screen)
Risk: normal (new co-op game on the shared co-op rules; no `DataService`, `ShopService` or remote change)

## Status
| Step | Done |
|---|---|
| Designed (parent pack, Daniel picked it 2026-11-30) | [x] |
| UI mockup (`docs/ui/snack-tray-tilt.md`, `.html`) | [x] not rendered by eye |
| Built (sts, 2026-12-01; not run in Studio) | [x] |
| Code review (`docs/reviews/game-snack-tray-tilt-code.md`) | [ ] |
| Economy checked after build (simulator: `economy` spec, COOP_GAMES, a friends' day under the versus cap) | [x] |
| Playtested (table in PartyRoom, screen at 750x381) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## PO decisions (PO 7, 2026-12-01)
- Practice mode: a gentle server bot moves the partner axis. A BOT plaque shows it.
- For the Ends player, UP is the slide direction on that player's own screen.
- 3 snacks a tray. The pair shares 3 lives.
- The game takes the `ShuffleSlide` slot. Versus Shuffle Slide leaves the plan (parent pack).

## Acceptance criteria
- [ ] [spec] S1. `src/shared/Sim/TrayTilt.luau` is pure and deterministic (no engine physics). Same seed and inputs give the same state on client and server.
- [ ] [spec] S2. Server game with `new`, `start`, `input`, `leave`, `destroy`. Clients send tilt inputs only. The server decides trays cleared.
- [ ] [spec] S3. Registered in `GameRegistry` (kind "coop"), `StationService.GameModules`, client `GameUIs`, `Config` (`GameNames`, `SeatsRequired` 2, `Payouts.SnackTray = { perTray = 1 }`) and `HowToPlay`.
- [ ] [economy] S4. 1 ticket per tray, inside `VersusDailyCap` 60, `CoopSteps`, idle-partner gate. Practice pays from `CoopPractice`. The simulator has the game.
- [ ] [spec] S5. Player 1 tilts left and right (A/D). Player 2 tilts toward and away (W/S). Each screen shows only that player's axis.
- [ ] [spec] S6. 3 tables in the `ShuffleSlide` slots through a `Venue.add*`-style function. `venuelayout` spec passes.
- [ ] [spec] S7. No loss framing: the result says "You served N trays together!". It never names a partner who failed.
- [ ] [ui] U1. The screen follows the mockup. At 750x381 the pads are 111x84 and clear of the jump and stick zones.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| S1 | L1 | `lune run tests/run traytilt` | tests/specs/traytilt.spec.luau | pass |
| S3 | L1 | `lune run tests/run gameregistry` | tests/specs | pass |
| S2, S4 | L2 | `lune run tests/run --layer L2` (new scenario) | tests/scenarios/snacktray.scenario.luau (pair pay, idle gate, practice, forged tilts, falls, leaver, idle end, CoopSteps) | pass |
| S4 | L1 | `lune run tests/run economy` | tests/specs/economy.spec.luau | pass |
| S6 | L1 | `lune run tests/run venuelayout` | tests/specs | pass |
| U1 | L4 | `scripts/studio/measure-ui.luau` in a playtest | docs/ui/snack-tray-tilt.md (not run: no Studio in this session) | todo |

## Build notes (sts)
- S6: the tables are built by `Venue.addSnackTrayTables` into the three `Reserved_ShuffleSlide` slots; the reserved marker stays. The game id is `SnackTray`.
- U1: the pads are `GameHud.keycap` keys inside the field, in the columns beside the tray (not the shell's pads, which would break the tablet fill rule). Their numbers are not the mockup's 111x84 on every device; measure in a playtest.
- Not verified: the screen in Studio (colours, pad sizes, thumb zones, seat 2 turned view), the Sfx choice (Collect, LevelUp, Stun), art (drawn sheet `rtray`, placeholder tile `common.heart`).
