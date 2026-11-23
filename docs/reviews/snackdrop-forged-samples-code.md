## Code review: card 0562b6, Snack Drop forged-sample tests (review)
Lane: not given (no card pack found for 0562b6) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict** — fix first. The new tests are good, but they do not cover one real exploit path in `addSamples`.

**Checks** — `scripts/check.sh --summary`: 221919 checks, 0 failed, 175 spec files. The format check fails on files in `scripts/studio/` that other agents changed (for example `clash-fx-trace.luau`, `hud-check.luau`). `stylua --check tests/specs/snackdrop.spec.luau` is clean. `lune run tests/run snackdrop`: PASS (30 checks).

Trend that changed what I checked: "remote validation also covers any new hooks". I traced `MatchInput` from the remote to `addSamples`. Quality lessons applied: none (no visual change).

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/server/Games/SnackDrop.luau:68 | `maxStep = PlayerSpeed * 1.1 * dt + 0.3`. The fixed `+ 0.3` is given to each sample, also when `dt` is close to 0. | A forger sends 20 samples with `t` steps of 1e-6 s. Each sample moves 0.3 studs, so the player moves 6 studs in about 0 s. The honest client uses 550 of the 2000 samples (`SAMPLE_EVERY = 0.1`), so about 1450 samples remain, which is about 435 studs of free moves. The floor is 36 x 22 studs. The forger can jump to each landing snack and get a higher score and more tickets. | Give the 0.3 slack once per batch, or require a minimum `t - lastT` (for example 0.05 s, a new `Config.SnackDrop` value). Another fix: limit the total path length to `PlayerSpeed * 1.1 * t + 0.3`. |
| Major | tests/specs/snackdrop.spec.luau:157 | The only speed test uses `dt = 1` s. No test sends many samples with a very small `dt`. | The Major above passes all 30 checks. | Add a test: 50 samples at `t = 1 + i * 1e-6` that move toward a far point. Check that the final point is at most `PlayerSpeed * 1.1 * 1 + 0.3` from the start. |
| Minor | tests/specs/snackdrop.spec.luau:176-182 | "forged samples never score more than the honest run" compares one forged path with one seed. The forged path aims at the walls (`x * 1e6`), so it is weak and nearly always passes. It does not test the teleport path. | A server change that lets forged paths score more can still pass this check. | After the fix, build the forged path from the small-`dt` sample trick above and compare with the honest score. |
| Minor | src/server/Games/SnackDrop.luau:58-61 | The loop stops only when 2000 samples are kept. Bad entries (strings, old times) are not counted, so the loop reads the full table. `MatchInput` has no rate limit (StationService.luau:789). | A client sends large tables of junk entries many times a second. Each call reads all entries. Roblox limits the remote payload size, so the cost has a limit, but it is server work for nothing. | Count the entries read and stop after a limit (for example 200 per batch, in `Config`). Rate-limit `MatchInput` for each player. |
| Minor | tests/specs/snackdrop.spec.luau:110 | `onFloor` uses the number `1.0`, a copy of `TIME_SLACK`. | If `TIME_SLACK` changes, the helper checks the wrong limit. | Export the value or read it from `Config`. |
| Minor | tests/specs/snackdrop.spec.luau:135-139 | `5` and `nan` both have the label "of type number". | Two checks have the same name, so a failure is hard to find. | Add the value to the label. |

Paths that I checked and found safe:
- A non-table payload: `StationService.luau:794` stops it before `input()`. A non-table `samples` value: `addSamples` line 54 returns.
- Negative zero: `-0 > 0` is false and `-0 == 0`, so it acts as 0. No problem.
- NaN or infinite time: line 65 rejects them (`t > lastT` is false for NaN, and `t <= now + 1` is false for inf).
- Infinite position: `Sim.clampToFloor` gives a finite point. NaN position: rejected by `x == x`.
- Out-of-order or future time and samples past the end of the round: rejected. The tests cover these paths.
- Mutations: the six mutations in the brief are a good proof that these checks can fail. The new tests have no check that cannot fail.

**Acceptance criteria** — no card pack was given or found, so I cannot mark criteria.

**Missing or untestable criteria** — no criterion says "a batch of very close samples cannot move the player faster than the run speed".

**Risk checks**
- Value safety: the score sets the tickets. The 0.3 slack for each sample lets a forger inflate the score (Major).
- Remote abuse: types and ranges are checked. There is no rate limit and no limit on entries read per batch (Minor).
- Persistence: not touched.
- Receipts and purchases: not touched.

**Missing tests** — the small-`dt` sample test (see above).

**Test plan** — no pack, so there is no Test plan. The L1 tests in this diff exist and pass.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Remove the 0.3 slack for each sample in `addSamples` | Source change, out of scope for a test-only diff | none | new small-`dt` test passes |
| Limit entries read per batch and rate-limit `MatchInput` | Source change | none | spec with a 100k-entry junk batch stops early |
| Repo-wide format failure in `scripts/studio/*.luau` | Files that other agents own | none | `scripts/check.sh` green |

**Resolution (b-batch):** The Major needs an edit to `src/server/Games/SnackDrop.luau`, which is a replay-contract file. Card 0562b6 forbids that edit. Card a5a6c5 edits the file and the contract hashes on purpose, so the fix and its small-step test move to a5a6c5.
