## Code review: Tower Stack Together, part of a791e0a (review)
Lane: Build · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked.
**Verdict**: ready. 0 Blocker, 0 Major, 3 Minor.
**Checks**: `scripts/check.sh --summary`: 269926 checks, 0 failed, all passed. `lune run tests/run towerstack`: spec 1125 checks and scenario 54 checks pass.

Server authority (checked):
- `src/server/Games/TowerStack.luau:64-96`: the input reads only `tick`. It must be an integer number (NaN and fractions rejected). It must lie in `[now - PastTicks, now + SlackTicks]`. Made-up future ticks and ticks before the intro are rejected (`tick < 0`, and `Sim.drop` rejects `tick < startTick`).
- Wrong turn: `Sim.drop` returns `none` when `player ~= Sim.turn(s)`. A `none` result is not counted as a valid input, so it cannot feed the idle gate. The index comes from the seat, so a client cannot drop for the other player.
- `tick <= lastTick` is refused, so a replay or duplicate is ignored. `MaxDrops` is 120 per player. The client floor count is never read.
- The remote is the shared `MatchInput` (`StationService.luau:915`). It checks the seat and `matchId` and uses `inputAllowed` (rate limit).
- The forfeit field only forfeits the sender. It is blocked after `over`.
- Payout (`StationService.luau` "floors" branch): `perTenFloors * (floors // 10)`, capped at `maxTickets` 6. It goes through `payCoopSeat`, so `recordPair`, CoopSteps, the practice share and the idle-partner gate (`MinInputs`) apply. The leaver gets 0 and the other player is paid. Solo is practice (`CoopPractice.Games.TowerStack`).
- Idle and leave: a 45 s idle token per turn, a `MaxRoundSeconds` delay and `finish` guarded by `alive`, so there are no double finishes. A topple sets `over` and ends after `ToppleSeconds`. A leave during the topple delay still finishes once.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `src/server/Games/TowerStack.luau:77` | The tick window (`PastTicks` 30 = 1 s back) lets a client choose any tick in the last second. The client knows the seed, so a script can pick a perfect tick. | A cheating pair builds 60 floors for the 6-ticket cap. | Accepted. This is inherent to a client-timed co-op game. The cap, the daily cap and CoopSteps bound it. Optional: tighten `PastTicks` to about 12. |
| Minor | `src/client/Games/TowerStack.luau:289-301` | The client predicts the drop with its own clock. If the server rejects it (clock skew beyond `SlackTicks`), the client tower differs from the server tower. | Rare: a floor shows on the screen that the server did not count. | The result card is the server's, so no value is lost. Optional: resync from the server event stream. |
| Minor | `src/server/Games/TowerStack.luau:106-109` | A player who leaves after the topple but before the card is marked leaver and gets 0. | The player who stayed gets paid for the round. | Accepted: consistent with the other co-op games. |

**Acceptance criteria**: I did not walk the pack's list in detail (launch mode). The server rules, payout cap, practice, idle and leave paths are covered by the spec and scenario, and both pass. Needs Studio: look, feel and the two-player timing.
**Risk checks**: Risk is normal. No DataService, Shop or receipt code is touched. Ticket changes go through the StationService payout path.
**Missing tests**: none found. The spec has 1125 checks and the scenario has 54.
**Test plan**: not audited in launch mode. L0 and L1 pass. L2 (scenario) passes.
**Outstanding items**: the Studio two-player feel check (L3/L4). Optional card: tighten `PastTicks`.
