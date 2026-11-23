## Code review: card 6bf58e, StationService rate limit on MatchInput and ArcadeInput (review)
Lane: not given (no card pack found under `docs/cards/`) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. There are 0 Blockers, 1 Major and 3 Minors. The guard is correct and the tests catch the main mutations. But the MatchInput burst is too small for a network stall, and the server then drops reliable game input without a sign.

**Checks**: `lune run tests/run remoteguard` passes (45 checks, 2 files). `scripts/check.sh --summary` fails, but not because of this diff. The fail is a type error in `src/client/UI.luau:593` ("Key 'glyph' not found"). That file has changes from another agent. All 222,004 test checks pass.

**Trends**: the brief tells the reviewer to "check that remote validation also covers any new share hooks". Because of this, I looked for other remotes that feed `match:input` or `match:arcadeInput`. I found none (see Risk checks).

**Quality lessons applied**: none of the code-reviewer rows apply. They are about art, meshes and floors, and this diff has no visual change. The design review lens is not necessary, because nothing visual changed.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | `src/shared/Config.luau` (`Config.RemoteGuard.MatchInput`, `Burst = 40`); `src/server/StationService.luau:770-778` | MatchInput is a reliable event. When the network stalls, the client queues its messages. When the network comes back, all the queued messages come to the server in one frame, with the same `os.clock()`. The bucket then lets through only 40 of them and drops the remainder. No message tells the client, and no log records it. | Mountain Racers sends `{ inputs, upTo }` 10 times a second (`src/client/Games/MountainRacers.luau:42,567`). A mobile stall of more than 4 s puts more than 40 messages in one frame. The server drops the batches after the 40th. The input changes in those batches go missing (`src/server/Games/MountainRacers.luau:70-83` only adds what it gets). The server replay then does not agree with the client: the honest racer can crash or lose on the server and get a smaller payout. Snake has the same risk (`report` at `src/client/Games/Snake.luau:217,241,369`, about 6 to 10 a second at speed): a dropped `turn` changes the server replay. Snack Drop, Run Escape and Fizz Float send 4 times a second and break after a stall of about 10 s. | Make `Burst` hold at least 10 s of the fastest reliable sender (for example `Burst = 120`). The size cap already limits the cost of one message, so the extra burst is cheap. Add a spec line that pins `MatchInput.Burst >= 10 * (1 / MountainRacers SEND_EVERY)`, or move the client `SEND_EVERY` values into `Config` so that the spec can read them. Add a scenario: 60 Mountain Racers batches in one instant all get through. Optional: log a dropped MatchInput once per player per match, so that live drops are visible. |
| Minor | `src/server/StationService.luau:832-833` | The limiter clears its keys on `PlayerRemoving`, and that is correct. But no test covers it. | If a later edit removes the two `clear` lines, every test still passes. One bucket table per player that left then stays in memory for the life of the server. That is a slow leak on a long-running server. | In `remoteguard.scenario.luau`, make Ann leave, then assert that `matchLimiter` and `arcadeLimiter` hold no key for her. This needs a test hook, for example `StationService._limiterSizes()`. Or check that a player who joins again gets a full bucket. |
| Minor | `tests/scenarios/remoteguard.scenario.luau:93-126` | The scenario tests honest play at the client send rate for ArcadeInput (150 calls at 30 Hz). It does not do the same for MatchInput. | A later edit can lower `MatchInput.PerSecond` below the real reliable send rate (Mountain Racers at 10 Hz plus a forfeit). The only guard is the spec line `PerSecond >= 10` (`remoteguard.spec.luau:69`), and 10 is exactly the Mountain Racers rate, with no margin. | Add a scenario case: Mountain Racers sends at 10 Hz for 30 s, with a forfeit at the end, and no call is dropped. Make the spec bound `PerSecond >= 2 * 10`. |
| Minor | `src/server/Games/Snake.luau:66-68` (not in this diff) | Audit M2 also asks to reject a fractional `turn.step`. The code still accepts `5.0001`, `5.0002` and so on as new keys. The rate limit slows this growth to 20 keys a second, but it does not stop it. | A seated exploit client sends 20 fractional turns a second and no `progress`. The match stays alive, because `lastMessage` is refreshed. `self.turns` then grows by about 72,000 keys an hour for as long as the player stays seated. | Require `turn.step % 1 == 0` in `Snake:input`, with a spec line. The Config comment names card dea276 for the per-game caps. If dea276 owns this fix, record it there. |

**Acceptance criteria**: I found no card pack. So I used the audit test row for M2 (`docs/reviews/security-audit-2026-11-15.md:101`) as the criteria.

| Criterion (audit M2 test row) | Status | Where |
| --- | --- | --- |
| 10,000 messages from one seat: the extra messages are dropped | met | `remoteguard.scenario.luau:44-48` (ArcadeInput), `:84-88` (MatchInput) |
| A 100,000-entry table is dropped before game code reads it | met | `remoteguard.scenario.luau:98-106`; `RemoteGuard.withinSize` stops early (`remoteguard.spec.luau:76-99`) |
| A second player is not slowed | met | `remoteguard.scenario.luau:59-64`, `:118-121` |
| Normal play still pays | met | `remoteguard.scenario.luau:93-126` (30 Hz arcade), `:128-142` (Four in Row win after a flood) |
| The server frame stays under budget | needs Studio | Lune cannot measure the frame time. The walk stops at 1,200 values, so the cost of one message has a limit. |
| Snake rejects a fractional `turn.step`; per-game caps on `#inputs` and `#samples` | not met (not in this diff) | See the Minor above. This is possibly in the scope of card dea276. |

**Missing or untestable criteria**: (1) No criterion covers a reliable burst after a network stall. This is the Major. (2) No criterion says what the player sees when the server drops input. At the moment, the player sees nothing. (3) No criterion covers limiter cleanup on leave.

**Risk checks**
- **Value safety**: tickets do not change in this diff. The only value path is indirect. After a stall, the server drops reliable input, and the replay can pay an honest player less (the Major). The guard cannot give extra value, because it only drops calls.
- **Remote abuse**: both remotes check the seat and the `matchId` before they take a token (`StationService.luau:806-808`, `:818-820`). The guard drops a non-table payload before it takes a token. It drops an oversized table after it takes a token, which is correct. A remote table cannot carry a metatable or a cycle, so the walk always ends.
- **Depth and keys**: the depth limit is 4, and the largest honest payload (`{ samples = { { t, x, y } } }`) has depth 3. Each bucket key is the `Player` from `OnServerEvent`, so one client cannot drain the bucket of another player. **Bypass**: only `StationService.luau:814` and `:825` call `match:input` and `match:arcadeInput` (grep of `src/server`). `LeaveSeat` and `PlayAgain` do not feed game input.
- **The 1,200-value cap**: Snack Drop sends about 3 samples a batch (`SAMPLE_EVERY = 0.1`, `SEND_EVERY = 0.25`). That is about 13 values. Run Escape, Fizz Float and Mountain Racers add an entry only when the held buttons change. They flush every 0.1 s to 0.25 s, so a batch holds tens of values at most.
- **Small payloads**: Basket Toss, Checkers, Four in Row, Mancala and Snake send fewer than 10 values. No client sends a full replay at the end. The cap is safe by a factor of more than 20.
- **ArcadeInput rates**: Bagel Tennis and Brick Buddies send only when `sendAcc >= 1/30`, and `sendAcc` resets to 0. So the rate is at most 30 Hz at any frame rate. The bucket allows 45 a second with a burst of 60. ArcadeInput is unreliable, and the server uses only the newest paddle target. So a drop after a stall does no harm.
- **Persistence and receipts**: not touched. The diff does not change `ProfileSchema`, `DataService.addTickets`, `ProcessReceipt` or `PolicyService`.
- **Memory**: one bucket for each seated player that sends input. `PlayerRemoving` clears the buckets (`StationService.luau:832-833`). A late event after the player leaves stops at the `seatedAt` check, because `leave` clears `seatedAt` (`:135`). So the handler does not make the bucket again.

**Missing tests**: limiter cleanup on leave, honest MatchInput at the Mountain Racers rate, and a reliable burst after a stall. These are the three Minors and the Major above.

**Mutation strength**: the scenario catches an `allow` that always returns true (the flood counts). It catches a removed size check (the 100,000-entry table) and an unguarded arcade path (the arcade flood). It does not catch removed `clear` calls.

**Test plan**: no card pack, so there is no `## Test plan`. The audit row asks for an L2 scenario and specs.

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| Token bucket and size walk | L1 `tests/specs/remoteguard.spec.luau` | yes | yes (26 checks) |
| Flood, huge table, second player, normal play | L2 `tests/scenarios/remoteguard.scenario.luau` | yes | yes (19 checks) |
| Snake fractional step and per-game caps | L1 | no | not applicable |
| Server frame budget under flood | L3 or L4 | no | needs Studio |

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Raise `MatchInput.Burst` to cover a 10 s stall, and add a stall-burst scenario | Major in this review | none (card 6bf58e has no pack) | A scenario sends 60 Mountain Racers batches in one instant and all of them reach `input` |
| A test for limiter cleanup on leave | Minor | none | A scenario asserts no bucket remains after `PlayerRemoving` |
| Snake rejects a fractional `turn.step`; per-game `#inputs` and `#samples` caps | Not in this diff (audit M2 rest, possibly card dea276) | none | `snake.spec` rejects `turn.step = 5.5`; specs for the per-game caps |
| `scripts/check.sh` type error in `src/client/UI.luau:593` | Another agent's change, not this card | none | `scripts/check.sh --summary` is green |
| A pack with acceptance criteria and a Test plan for card 6bf58e | No pack exists for a Risk high card | `docs/cards/<slug>.md` | The pack lists the criteria and the L1 and L2 rows above |

**Resolution (b-batch):** The Major is fixed: MatchInput is now 30 a second with a burst of 120. The spec pins both numbers and a scenario sends 100 queued batches at once. The cleanup on leave has no test (Minor, left open). The Snake fractional step is a replay-contract edit and stays open.
