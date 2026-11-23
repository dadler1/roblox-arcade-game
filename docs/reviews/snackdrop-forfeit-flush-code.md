## Code review: card a5a6c5, Snack Drop forfeit flush and small-step slack (review)
Lane: Fix (no card pack in `docs/cards/`) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. One Blocker: the new L2 scenario fails on some seeds, so `scripts/check.sh` is red. The source changes are correct. I found no exploit and no loss of value.

**Checks**: `scripts/check.sh --summary` FAILS: 222597 checks, 2 failed, 182 spec files. Both failures are in `tests/scenarios/snackdropforfeit.scenario.luau`. `lune run tests/run snackdrop` alone passes (47 checks). `lune run tests/run snackdropforfeit --seed 3` fails the same 2 checks. Seeds 1, 2 and 4 to 8 pass. `lune run tests/run replaycontract` passes (94 checks).

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | tests/scenarios/snackdropforfeit.scenario.luau:22-44, 89-90 | `plan()` picks the first reachable snack by distance and time only. It does not run the path through the Sim evaluator. On seed 3 (and on the seed of the full run) the planned path does not catch the snack, so both `withFlush` and `without` score 0. Then "caught the snack" and "a bare forfeit lost it" both fail. The likely cause is a ball or mower stun on the path (`Sim/SnackDrop.luau:241, 256`), or a catch that another rule blocks. | The commit hook runs the full suite and blocks every commit from every agent while this file is in the tree. | In `plan()`, run `Sim.evaluator(schedule, pos)` on the full path and on the path cut at `endTime - 0.3`. Keep a snack only when the full path catches it with 0 stuns and the cut path does not. Then test with `--seed 1` to `--seed 20`. |
| Minor | tests/scenarios/snackdropforfeit.scenario.luau:95-107 | The test "samples that ride with a forfeit still pass every check" asserts only that a result exists and that no handler raised. It does not check the teleport `{ 400, 0, 0 }` or the NaN sample. | If a later change lets forfeit samples skip `addSamples`, this test still passes. | Assert that the score is 0, or read the game's `points` and check that the last point is within `PlayerSpeed * 1.1 * dt + 0.3` of the start. |
| Minor | tests/scenarios/snackdropforfeit.scenario.luau:111-118 | The Main wiring check is a plain-text search (`takePending`, `payload.samples = pending`). It catches a removal. It does not catch a send of the forfeit before the samples are attached, or a wrong `matchId` guard. | A refactor that keeps the strings but sends `{ forfeit = true }` first passes. | Accept as L0. Add an L3 rehearsal row (Leave in Snack Drop, check the server path length) to close it. |
| Minor | src/server/Games/SnackDrop.luau:67 | The slack is now `0.3 * min(1, dt / 0.1)`. The client moves `16 * frameDt` per frame (`src/client/Games/SnackDrop.luau:661-662`), but it stamps samples with `GetServerTimeNow` (`:636-637, 677`). The first frame after the start moves a full frame of distance, but only part of that frame is after `startAt`. With a 0.1 s frame hitch at the start, the first sample is at about t = 0.01 with a step of 1.6 studs. The server allows 0.21 (before: 0.48). | The basket lags up to 1.4 studs behind for about 0.3 s at the round start, or after a server-clock correction. It recovers by 0.46 studs per sample. No snack lands that early, so the score effect is very small. The economy report (finding 2) agrees for normal frames. | Optional: on the client, do not count the part of the first frame that is before the start (`sampleAcc += math.min(dt, t)` on that frame), or keep a floor such as `math.max(0.05, ...)`. No change is required for this card. |

**Questions from the brief, with answers**
- **Honest play and the slack.** Honest movement is at most `16 * dt` and the server allows `17.6 * dt` plus the slack. `SAMPLE_EVERY = 0.1` (`:39`) and `sampleAcc = 0` (`:675`) make the frame gap between samples at least 0.1 s, so honest samples get the full slack. Stun: the client does not move while stunned (`:661`), so stun needs no slack. The only small effects are the first sample and clock corrections (Minor row 4).
- **Payload size and rate.** `pending` holds the samples of at most one `SEND_EVERY` (0.25 s), so 2 or 3 samples (about 12 values). The limit is `MaxPayloadValues = 1200` (`Config.luau:1312`). The forfeit with samples is one `MatchInput` call, one token of the 120 burst. No change.
- **Abuse of the flush.** `SoloReplay:input` (`SoloReplay.luau:46-53`) calls `accept`, which calls `addSamples`, before `finish`. Forfeit samples get the same type, NaN, order, `now + TIME_SLACK`, `RoundSeconds + 0.5`, speed and `MAX_SAMPLES` checks as any batch. A cheater could already send a batch and then a forfeit, so the flush gives no new power.
- **Main's callback.** `Main.client.luau:450` uses the controller only when `current.matchId == matchId`. It calls `takePending` only when the controller has it. When `current` is nil or is another game's controller, it sends a bare forfeit as before. `ArcadeShell.luau:273` calls `onForfeit` inside the Activated handler. Snack Drop's own `leaveNow` runs in `task.defer` (`SnackDrop.luau:185-189`), so Main's forfeit with samples always goes first. The later bare forfeit arrives after `alive = false` and changes nothing. `takePending` returns nil after the round ends (`:834`), so the end-of-round flush (`:794-797`) is not sent twice.
- **Tests that can fail.** The tiny-step spec (`snackdrop.spec.luau:162-173`) fails with the old constant 0.3 (1450 * 0.3 studs) and with `POS_SLACK = 0` (the `t.near` check). It does not catch a smaller `SLACK_FULL_DT`, which is acceptable.

**Acceptance criteria**: no card pack, so I used the brief.
| Criterion | Status | Where |
| --- | --- | --- |
| Pending samples ride with the forfeit | met | `Main.client.luau:447-455`, `SnackDrop.luau (client):832-840` |
| A burst of tiny steps cannot teleport | met | `SnackDrop.luau (server):67`, spec `:162-169` |
| Honest 0.1 s samples keep the full slack | met | spec `:171-173` |
| The flush catches the last snack in a real leave | needs Studio, and the L2 proof is flaky | scenario `:85-92` (Blocker) |

**Missing or untestable criteria**: no criterion covers the round-start lag (Minor row 4). No criterion covers the redundant bare forfeit from Snack Drop's own `leaveNow`.

**Risk checks**
- Value safety: no ticket, Flex, item or Robux path changes. The payout input is the replayed score. The flush can only restore up to 0.25 s of honest movement (economy report finding 1).
- Remote abuse: no new remote. `MatchInput` keeps its limiter and size guard (`StationService.luau:700-707, 740`). Forfeit samples are checked like any batch.
- Persistence: no `ProfileSchema` or DataStore change.
- Receipts and purchases: not touched.
- I could not load the `roblox-security-economy` and `roblox-datastore-persistence` skills: no Skill tool is in this session. I did the checks from the code.

**Missing tests**: an assertion in the second scenario that the forged forfeit samples are cut (Minor row 2).

**Test plan**: the card has no pack, so it has no `## Test plan`.
| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| Tiny-step burst and full slack at 0.1 s | L1 `snackdrop.spec.luau` | yes | yes |
| Server hash pinned | L1 `replaycontract.spec.luau` | yes | yes |
| Forfeit flush keeps the last catch | L2 `snackdropforfeit.scenario.luau` | yes | no (seed 3, full suite) |
| Forged samples in a forfeit are cut | L2 same file | yes, weak | yes |
| Leave in Studio sends the samples | L3 | no | n/a |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Make the forfeit scenario seed-proof | Blocker above | none | `scripts/check.sh` green, and `--seed 1` to `20` pass |
| L3 row: Leave in Snack Drop keeps the last samples | needs Studio | none | rehearsal row, server path length at forfeit |
| Optional: first-frame sample lag | Minor, no score effect seen | none | spec that the first sample after a 0.1 s hitch is not cut |

**Trends**: the brief is current. No trend changed what I checked (no new remote, no capture, no paid-random path).
**Quality lessons**: I read `docs/quality-lessons/code-reviewer.md`. No row applies (no art, sign, wheel or arena change). **Design review lens**: not applicable, no visual change.

**Resolution (b-batch):** The Blocker is fixed. The scenario now replays each candidate path with the shared sim and keeps it only if the whole path catches a snack with no stun and the bare forfeit does not. It also fixes the server seed with math.randomseed, so every --seed passes. The STE lint of the two reports for this card still shows flags (long sentences); they are not rewritten.
