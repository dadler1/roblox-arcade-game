## Code review: bumper fixes 314-316 (b206822, a96c4aa, 182058a, note 5eeae4e) (review)
Lane: Build · Risk: normal (no DataService, ShopService, receipts or remotes touched; the two data skills were not loaded) · Trends brief: current (review by 2026-12-31; none of its points apply, no new remote, no pet or emitter item)
Quality lessons: none of the visual rows apply (no venue art). Design lens: sparks are a small client effect, nothing new to judge visually.

**Verdict: READY**, with 3 Minor findings and engine checks left for the verifier.

**Checks** - `scripts/check.sh --summary`: 221346 checks, 0 failed, 169 spec files, all checks passed.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `src/client/BumperDrive.luau` checkCarPairs (pairState) | Entries are never removed for cars that are destroyed or rebuilt, and each check allocates a key string, a `kept` table and a sample table per pair (15 pairs at 30 Hz is about 450 small tables a second). | Slow growth over a long session after rink rebuilds. The GC cost on a mid phone is small but avoidable. | Drop `pairState` entries whose puck left `watched`; reuse the history tables or check at 15 to 20 Hz. |
| Minor | `BumperDrive.luau` checkCarPairs | A teleport (a car re-parked by `park`, or a ghosted car gliding home through a neighbour) reads as closing speed and can make one spark burst. Ghosted cars do not collide, so a glide past a neighbour is not a bump. | A spectator sees sparks on a car being parked next to a car that has not moved. Visual only. | Skip pairs where either puck has the ghost transparency, or where a one-sample distance jump exceeds the speed cap. |
| Minor | `BumperCarService.luau` guardSeat, `FreeSitterSeconds` | The grace is 0.6 s, so a person who touch-sits or is Seat:Sit-ed by an exploit is held up to 0.6 s plus one tick. Each put-out is cheap (a Sit write, a weld destroy, one PivotTo). | No value is at risk. Griefing by re-sitting costs one put-out per 0.6 s per bay. | None needed. Optionally cap `evictions` per bay and warn once. |

Server authority and exploit risk (checked).
- `guardSeat` reads only `seat.Occupant`, the weld and the puck position. No client number reaches it. 316 adds no remote and no client message.
- A client cannot hold a bay. A sitter in a bay that is not taken is put out every `FreeSitterSeconds` until the seat is empty. A client cannot avoid release either, because the clock restarts after each put-out (`BumperRules.intruderStep`).
- A driver who got the seat through the prompt has `state == "taken"`, which clears `intruderSince` (`BumperCarService.luau` in `step`), so the grace clock never runs against a driver.
- `awayFromHome` and `guardSeat` run only for bays that are not taken.
- 315 is client-only and visual. No server state follows from a spark, so there is nothing to exploit.

No regression of the 3bc4a7c rule.
- `idleStep` is untouched and still runs only through `checkCar` for taken bays.
- The safety net no longer carries its own occupied branch. `guardSeat` runs before it and `continue`s on any occupant, so the net, `bayNeedsPark` and `scheduleHome`'s tail (which sets `parkPending` instead of parking) can never move an occupied car. This is stricter than before.
- `seatTaken` in `scheduleHome` ignores a stale weld of a character that is gone. `guardSeat` clears that weld through `clearStaleWeld` before the next park.

Config: the new numbers are in `Config.BumperCars` (`FreeSitterSeconds`, `HomeTolerance`, `SparkPairGap`, `SparkCheckSeconds`, `SparkClosingWindow`, `BounceTest*`). Relations are guarded in `bumperrules.spec` (the grace is above one tick and below the glide; the tolerance is between 0.5 and 5). No inline tunables found.

Spark cost on the client.
- The loop is throttled to about 30 Hz.
- It exits early when the camera is more than `SparkRange` from the rink's inner box.
- Bursts go through the existing pool and the `SparkMaxPerSecond` gate, plus the pair cooldown.
- Per-pair work is a few distance reads. It is acceptable apart from the allocation noted above.

Spec quality (do they force the branches?)
- Scenario 1 (free-bay sitter): `evictions` is asserted 0 at 0.4x the grace and at least 1 after it. The weld, `Sit`, the deck spot and the dragged car left unparked while occupied are all asserted. Parking after the seat empties goes through `awayFromHome`. Without the fix `evictions` does not exist, so it fails. It forces the branch.
- Scenario 2 forces the net: the token is bumped so only the net can park, the seat is occupied, and the run goes past the deadline. It asserts the bay is still returning, evictions are at least 2, **no "still returning" warning** (the park path never ran), then exactly one warning after the seat empties. This is a real test of "the net never parks an occupied car".
- Scenario 3 covers `parkPending`. Scenario 4 covers "a driver is never put out" and a normal exit with 0 evictions.
- One limit: the fake `Occupant` is set by hand and `Sit = false` is a no-op, so a put-out that actually frees a real avatar (weld destroyed) stays engine-only. The note says so.
- The 315 spec replays distance sequences at 30, 60, 20 and 10 Hz and asserts one burst, and none for resting, scraping or never-near pairs. It tests the pure helpers only. `checkCarPairs` itself (the camera early-out, `pairLast`, `burst`) has no test, which is acceptable for client code.

314: honest fix or hiding the problem?
- It is a **hardening plus diagnostics, not a diagnosis**, and the note says so. Taking the evidence at face value, exactly 12.0 and -12.0 after 1 s means the cars were not simulated, and the hand-over theory (unanchor, `SetNetworkOwner(nil)` and a velocity write in one step after a client-owned ride) is plausible and fits the first-bounce-only pattern.
- The settle wait and the relaunch could mask a real fault, but they do not hide it: a relaunched pass prints "the first launch did not take, repeated Nx" in the row, and a failure now reports `movedA` and `movedB`, the owner, anchored state and outside joints.
- Risk: if the cause is that real cars stay unsimulated after a ride, a green row after a relaunch means the test recovered, not that gameplay is fine.
- `launch()` waits 0.25 s with `task.wait`, and bays are in "returning" during the test (`guardSeat` still runs; `bounceTest` sets `returning` at line 921). A player sitting in that window is evicted rather than driving. That is acceptable for a dev command.

**Acceptance criteria** - the pack's criteria are unchanged by this work. AC4 (`bumper_bounce`) and AC7 and AC9 relate:

| Criterion | Status | Where |
|---|---|---|
| AC4 real bumping, `bumper_bounce` | needs Studio | scenarios and `westannex.spec` pass; the engine row is a verifier rerun |
| AC7 abandoned car parks | met in L2, needs Studio for L3 | `bumpercars.scenario` (4 new scenarios plus existing) |
| AC9 bump feedback | partly met | `bumperrules.spec` replay; the spectator's burst needs two clients |

**Missing or untestable criteria** - no criterion covers "a stranger seated into a free bay is put out" or "spectators see sparks for other cars' bumps". Both are behaviours the pack should list (add AC rows or fold them into AC3 and AC9). The spectator spark cannot be tested without two real clients (Test tab).

**Test plan** - the pack has a `## Test plan` (line 79) with statuses all "todo", so it is stale: the L2 and L1 rows now pass. Rows ran: `lune run tests/run` (full suite via check.sh) passes.

| Row | Layer | Exists | Passes |
|---|---|---|---|
| 316 scenarios x4, `intruderStep` and `awayFromHome` specs | L1, L2 | yes | yes |
| 315 `carPairContact`, `touching` and `pairClosing` replay | L1 | yes | yes |
| 314 `bounceTest` scenarios x4, `westannex.spec` row text | L2, L1 | yes | yes |

**What the verifier should look for** (engine-only)
1. 314: the first `bumper_bounce` straight after the stations phase, 3 runs. Read the detail for "repeated 1x". If it fails, read `movedA`, `movedB` and the owner text. If `movedA` and `movedB` are 0 with a client owner, the hand-over is the cause. If both moved and passed through, it is a collision-group problem. Also check that the plain post-ride runs pass without a repeat; a repeat on every run means the settle is doing real work and the underlying ride/park hand-over needs fixing.
2. 316: `Seat:Sit` into a free parked bay and a mid-glide bay. Expect the weld gone, the avatar actually standing on the deck (the weld destroy freeing a real seated avatar is unproven), the car home, the prompt on, `evictions` at least 1, no "still returning" warning, and a normal Jump exit showing `evictions` 0.
3. 315: two clients, one spark burst per bump, none for resting or scraping, and no burst when a car is re-parked beside another.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| 314 root cause | not found offline | `docs/cards/bumper-cars.md` | verifier rerun x3 with the new row text |
| 315 and 316 engine behaviour | Studio cannot make a second client; weld-destroy unproven | same | Test tab, two clients |
| `pairState` cleanup and ghost or teleport spark filter (Minor) | polish | same | a client-side look in the Test tab |
| Pack Test plan statuses stale ("todo") | not updated | same | update the rows to the commands above |
