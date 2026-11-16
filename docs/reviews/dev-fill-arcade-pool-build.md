# Build report: dev-fill-arcade-pool (R-0048 criterion 2)

Owner `dev-fill-pool`, 2026-11-16. Pack: `docs/cards/dev-fill-arcade-pool.md`.

## What changed
- `src/server/DevCommands.luau`: `commands.pool(amount, dayOffset, games, player?)`, built by `DevCommands.poolRecord` (a record made with `PayoutRules.cleanPool` and `utcDay`, so whole numbers, inside [0, Daily], known games inside their share). It replaces `profile.arcadePool` and calls `DataService.push`. It touches no ticket balance and no aura.
  - `amount`: tickets earned today, clamped to 0..90 (default: the whole pool).
  - `dayOffset`: 0 = today, -1 = yesterday (the next payout starts a new day).
  - `games`: a game key (its full-rate share used up, so the next payout is half rate) or a table `{ Snake = 20 }`; none empties the per-game counts. Earned is raised to at least the sum of the games used.
  - New `DevCommands.run(command, ...)`: the single gate (`RunService:IsStudio()`); the hook now calls it. Outside Studio every command answers "dev commands run in Studio only" and `start()` makes no hook.
- `tests/scenarios/devpool.scenario.luau` (L2, 37 checks). A plain spec cannot load `DevCommands` (it needs the fake world), so the pack's spec became a scenario.
- `docs/studio-gotchas.md`: one line naming the command and arguments.

## Criteria
| # | Evidence |
|---|---|
| 1 | scenario: earned 90, clamp of 5000 and -7, games clamped to shares, unknown game dropped, ticket balance and `flex` unchanged |
| 2 | scenario: pushed pool through `PoolLayout.view` is done at 90 and not done at 0; yesterday's day shows today empty and the next `paySnake` pays full rate on a rolled pool; the half-rate taper pays 5 of 10 |
| 3 | scenario with `isStudio = false`: `run` is refused, pool unchanged, no hook; with `isStudio = true` the hook exists |
| 4 | diff of `docs/studio-gotchas.md` |

`scripts/check.sh` passes on the whole tree (193,094 checks).

## Not verified
Studio itself (not allowed here): the BindableFunction call path, and the client drawing the Mastery button. `sealLegacy` is not called, so a pool set to 90 leaves the old per-game cap records alone (only an older server reads them).
