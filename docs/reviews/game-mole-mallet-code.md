## Code review: game-mole-mallet (R-0073) (review)
Lane: Games · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed the checks.

**Verdict** — fix first (one Blocker: the replay contract spec fails).

**Checks** — `scripts/check.sh --summary`: FAIL. 236650 checks, 9 failed, all in `replaycontract.spec.luau` and all for MoleMallet. `lune run tests/run molemallet`: PASS (molemallet.spec 238 checks, molemallet.scenario 41 checks).

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | tests/specs/replaycontract.spec.luau (MoleMallet entry) | The replay contract has no recorded markers or checksums for MoleMallet (Sim, server game, SoloReplay, Config.MoleMallet, Config.Payouts.MoleMallet, client contract lines). 9 checks fail, so the commit hook blocks. | The commit cannot land. The contract guards the score and payout path, so it must be recorded on purpose. | Record the contract for MoleMallet in the same way as the other replay games. Re-run `scripts/check.sh`. |
| Minor | src/client/Games/MoleMallet.luau:272-274 | The client sets `shell.streakCount = 0` directly, then calls `shell:streak(0)`, to avoid the break buzzer. It reaches into shell internals. | A change to the shell's streak code can bring the buzzer back, or break the cat path, with no failing test. | Add a shell option (for example `shell:resetStreak()`) and a spec. Needs Studio to confirm no buzzer. |
| Nit | src/client/Games/MoleMallet.luau:59-62 and src/server/Games/MoleMallet.luau:17 | Both sides fall back to seed 1 when no seed arrives. The client only warns. | If a match ever starts without a seed, every round has the same schedule. Not exploitable for value (the 50-boop cap still holds), but predictable. | Fine now. Optionally fail the start without a seed. |

**Server authority (checked, no finding).**
- The server reads only `{ t, hole }` from the client. It drops non-tables, NaN (`t == t`), negative `t`, `t > RoundSeconds`, `t > now + TimeSlack`, fractional, out-of-range and non-number `hole`, and taps closer than `MinTapGap` to the last accepted tap (src/server/Games/MoleMallet.luau:45-57). `inf` fails `t <= RoundSeconds`.
- The caps are `MaxTaps` 400 and `MaxBatch` 100. `done` and `forfeit` end the run once (SoloReplay `alive` flag). A forged early `done` only shortens the replay (`upTo = roundTime + Grace`, clamped).
- Score comes from `Sim.replay` on the server's own seed. A mole or cat counts once (`hit[index]`). The best a forged list can do is `Sim.maxScore`, and pay is capped by `maxBoops` 50 (10 tickets). `payMoleMallet` also guards NaN and non-numbers (src/server/TicketService.luau:148-152).
- The pooled payout goes through `payPooled`, so ticket changes go through `DataService.addTickets`. `ArcadePool.Share` has MoleMallet 20 (Config.luau:678).
- A bot that knows the seed can tap perfectly. This is the same exposure as the other replay games. The cap bounds it.

**Client/server agreement (checked, no finding).** The client stamps `t` to the millisecond (client :293) with the same `MinTapGap` test as the server (`t < lastTapT + MinTapGap` against `t >= last + MinTapGap`). It checks `0 <= t <= RoundSeconds` and `#pending + s.taps >= MaxTaps`. It sends a batch every 0.25 s (at most about 4 taps, far under `MaxBatch`), and sends the final batch with `done` at round end. The server grace of 0.5 s covers taps in flight. Client and server both build the schedule from `Sim.schedule(seed)`.

**Payout and idle (checked).** 1 ticket per 5 boops, max 50 boops. `idle` means zero accepted taps: pays 0, returns "idle" and is not a finished match (GamePayouts.luau MoleMallet). A cat gives 0 points and resets the combo without a buzzer (Sim.tap, client :269-274).

**Acceptance criteria** — not checked against the pack line by line. The caller named the focus areas. Server authority, agreement, payout, idle and the cat path are met in code (see above). Cabinet look, sounds, the "no buzzer" feel and the Venue cabinet need Studio.

**Missing or untestable criteria** — none found beyond the Studio items above.

**Missing tests** — none for the Sim, server and payout. The two specs pass. The missing piece is the replay contract record (Blocker).

**Test plan** — card has a `## Test plan` heading. L0 fails (replay contract). L1 `molemallet.spec` and L2 `molemallet.scenario` exist and pass. L3 and L4 left to the Studio agents.

**Outstanding items** — | Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Cat combo reset without buzzer | Needs the engine | docs/cards/game-mole-mallet.md | Studio L4 run: tap a cat after a combo and hear no buzzer |
| Shell streak reset API | Minor cleanup | docs/cards/game-mole-mallet.md | A spec on the shell reset |
