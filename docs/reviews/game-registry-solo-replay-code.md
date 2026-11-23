## Code review: AR1 "Game registry and SoloReplay base" (review)
Lane: not given (no card pack found) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. The code is a clean refactor. I found no change to payouts, results cards, replay logic or score decisions. One Major is open: the card has no card pack, so it has no Test plan.

**Checks**: `scripts/check.sh --summary` fails, but not because of AR1. The 3 failed checks are in `auranames.spec` (`src/server/MogService.luau:1816`) and `hudstepaside.spec` (Main ticket button). Other sessions own those dirty files. The format failure is also in another file: `stylua --check` on all 13 AR1 files is clean. The touched specs pass: `gameregistry` 272 checks, `replaycontract` 94, `gamekit` 133. The L2 scenarios `fizzfloat` (45) and `devpool` (37) also pass.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | (no file) `docs/cards/` | The card has no card pack. Thus it has no Acceptance criteria and no `## Test plan`. The card is Risk high (StationService payouts). | A later change to the base or to `GamePayouts` has no listed L1 or L2 rows to run, and the verifier has no criteria to check against. | Write `docs/cards/game-registry-solo-replay.md`. Give it Acceptance criteria ("payouts, cards, replay and scores do not change") and Test plan rows for `gameregistry.spec`, `replaycontract.spec`, `gamecopy.spec`, `bumpernoreward.spec` and `fizzfloat.scenario`. |
| Minor | `tests/specs/gameregistry.spec.luau:105` | The payout-entry test checks only that `title` and `detail` are strings. It does not check the card text or the pool fields `done` and `half`. | A later edit that changes "Time's up!" or the detail format, or drops `done = pay.done` from `card()` (`src/server/GamePayouts.luau:20`), passes every spec. The client then loses the pool note state. | Pin the title and detail for each stub result. Check `message.done == true` and `message.half == false` for the four pool cards, and `message.done == nil` for Fizz Float (its old card had no pool fields). |
| Minor | `tests/specs/gameregistry.spec.luau:140` | The life-cycle test does not prove that the backstop calls `finish`. The backstop seconds that each game returns from `plan()` are pinned only by the file hashes in `replaycontract`. | A base change that drops `task.delay` (`src/server/SoloReplay.luau:40`) passes the spec. A client that never sends `done` then holds the cabinet with no payout. | Advance `t.clock` past the backstop in the test and check one finish. Add a row that checks `plan()` of each game returns a number. |
| Minor | `src/server/StationService.luau:158` | A registry row with payout `pooled` and no `GamePayouts.solo` entry falls through to the board-game `else` branch. That branch reads `cfg.win`, which is nil for a pool row. | A new solo game with a row but no entry calls `payMatch` with a nil base. The `gameregistry.spec` row at line 65 catches this before a commit, so this is defence in depth only. | Optional: when `row.payout == "pooled"` and `settle` is nil, `warn` and pay nothing, so the fall-through can not reach `payMatch`. |

### Refactor comparison (the task)

**Server game modules against `HEAD`.** I compared each file line by line.

| Module | start (startAt, message, backstop) | input | finish, leave, destroy | result |
| --- | --- | --- | --- | --- |
| SnackDrop | Same: `startAt = now + C.IntroSeconds` before `send`. Message `{ seed, startAt }`. Backstop `IntroSeconds + RoundSeconds + 1.5`. | Same, plus the base drops a non-table payload. | Base. The order is the same: `alive = false`, then the replay, then `ctx.finish`. | Same fields `score, caught, stuns`. The evaluator code is unchanged. |
| BasketToss | Same. Backstop `IntroSeconds + RoundSeconds + Sim.MAX_FLIGHT + 1`. | Same, plus the non-table drop. | Base, same order. | Same `score, baskets, shots`. |
| RunEscape | Same. Message `{ startAt, checksum }`. The checksum is computed after startAt, as before. Backstop `IntroSeconds + RoundSeconds + 1.5`. | Same, plus the non-table drop. | Base, same order. | Same `Sim.result(played)` with `GRACE_TICKS`. |
| FizzFloat | Same. Message `{ startAt }`. Backstop `IntroSeconds + Sim.MaxTicks / C.TickRate + 1.5`. | Same (it already dropped non-tables). | Base, same order. | Same. `result.idle = #self.inputs == 0` is kept. The `fizz-idle-pays` mutation text still matches. |
| Snake | Its own `start` (countdown, idle loop) is unchanged. `intro` is not set, and the base `start` is not used. | Its own `input` is unchanged. | Base. | Same `{ fruit = self.sim.fruit }`. |

The new non-table drop in the base `input` is not reachable from a client. `inputAllowed` (`src/server/StationService.luau:701`) already refuses a non-table payload before `match:input`. Thus no player sees a change.

**GamePayouts against the removed StationService branches.** Each entry is the same as the old branch.

| Game | Pay call | Title | Detail format | Fields | Outcome, score |
| --- | --- | --- | --- | --- | --- |
| SnackDrop | `paySnackDrop(p, score)` | "Time's up!" | same | tickets, note, done, half, replay | "done", score |
| BasketToss | `payBasketToss(p, score)` | "Time's up!" | same | same | "done", score |
| RunEscape | `payRunEscape(p, score)` | "You escaped!" or "Locked in!" | same | same | "done", score |
| Snake | `paySnake(p, fruit)` | "Game over" | "You ate %d fruit." | same | "done", fruit |
| FizzFloat | `payFizzFloat` or `{ tickets = 0 }` when idle | the same four `GameCopy.fizzFloat` titles in the same order | same | tickets, note, replay (no done or half, as before) | "idle", nil when idle, else "done", score |

The guard `if p then` stays in StationService, so a solo game with no player still pays nothing.

**Other branches.** MountainRacers now takes the branch `row.payout == "places"`, BrickBuddies takes `"levels"`, and Checkers, Mancala, FourInRow and SpellVolley stay in the `else` branch. These are the same games as the old name branches. A game type with no row also goes to `else`, as before. The spec makes every `Config.GameNames` id have a row.

**Readers by name.** `git grep` finds no other code that read the removed branches. StationService keeps three name checks: `podium` (line 295), the practice name (line 314) and `levels` (line 398). They are not payout branches, and the diff does not change them. The direct `pay*` callers in `tests/scenarios/tickets.scenario.luau` and `devpool.scenario.luau` call TicketService, which did not change.

**gamekit.spec.** The diff does not change the `GameModules` lines in StationService (lines 28 to 40). `gamekit` passes (133 checks), and its literal pattern `\t%s = require(Games.%s),` still matches.

**Mutations.** The `full-station`, `fizz-idle-pays` and `fizz-future-inputs` find strings are still present in the changed files.

### Can the new spec rows fail?

Yes, for the main rows. These faults each fail a check: a missing or duplicate registry row, a wrong kind, and a pooled row with no entry. A payout for the wrong score and a removed `GameRegistry.get(gameType)` also fail. So do a name branch for a solo game and a module that copies `finish` again. The `replaycontract` change also pins the base: an edit to `SoloReplay.luau` fails the hash check for all five games. The two gaps are the Minors above (card text and pool fields, the backstop).

### Acceptance criteria

No card pack exists, so I used the brief from the main session as the criteria.

| Criterion | Result | Where |
| --- | --- | --- |
| Per-game payouts do not change | met | `src/server/GamePayouts.luau:28-65` against the removed branches |
| Results cards do not change | met | same; title, detail and fields compared above |
| Replay logic and score decisions do not change | met | `result()` in each game module; the replay code is unchanged |
| Snake keeps its own start and input | met | `src/server/Games/Snake.luau:41-79` |
| MountainRacers, BrickBuddies and board games take the same payout branch | met | `src/server/StationService.luau:167, 228, 250` |

### Missing or untestable criteria

- No criterion says what happens when a pooled row has no `GamePayouts` entry. Today the spec catches it.
- No criterion covers the backstop seconds for each game. Today only the file hashes cover them.

### Risk checks (Risk high)

- **Value safety:** checked. Each solo game still calls its own TicketService method once, with the score that the server replayed. `finish` runs once (the base sets `alive` false before `result()`). A late message, a second `finish`, `leave` after `done` and the backstop after `destroy` pay nothing.
- **Remote abuse:** checked. The diff adds or changes no remote. `MatchInput` still goes through `inputAllowed` (type, rate and size) and the seat and match-id check.
- **Persistence:** not applicable. No `ProfileSchema` or DataService change.
- **Receipts and purchases:** not applicable. No receipt or product code changed. `GamePayouts` is now in the `bumpernoreward` reward-module list.

### Missing tests

- An L2 scenario that runs Snake, Snack Drop, Basket Toss and Run and Escape through the real StationService on the new base. Only Fizz Float has one (`tests/scenarios/fizzfloat.scenario.luau`).
- A base test for the backstop (see the Minor above).

### Test plan

No card pack, so no Test plan exists. The rows below are the tests I ran.

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| `gameregistry.spec` | L1 | yes | yes (272) |
| `replaycontract.spec` | L1 | yes | yes (94) |
| `gamekit.spec` | L1 | yes | yes (133) |
| `gamecopy.spec`, `bumpernoreward.spec` | L1 | yes | yes (full run, not in the failed list) |
| `fizzfloat.scenario` | L2 | yes | yes (45) |
| `devpool.scenario` | L2 | yes | yes (37) |

### Trends and lessons

- Trends: no trend changed what I checked. The guidance is about duels, pets, perks and analytics, and this diff touches none of them.
- Quality lessons: no row applies. The diff has no visual change, so the design review lens does not apply.

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Write the AR1 card pack with a Test plan | No pack exists | `docs/cards/game-registry-solo-replay.md` | Pack has criteria and one Test plan row per criterion |
| Pin card text and pool fields in the payout spec | Spec gap | same | `lune run tests/run gameregistry` with the new rows |
| Test the base backstop | Spec gap | same | `lune run tests/run gameregistry` |
| L2 scenarios for the four other solo games on the base | Not in scope of AR1 | same | `lune run tests/run --layer L2` |
