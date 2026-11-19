# Build note: card 320, bumper cars review minors (R-0044)

Owner `cleanup-320`. Offline only: no Studio, no lock, nothing pushed, published or saved. Source: `docs/reviews/bumper-fixes-314-316-code.md` (the three Minors that were not guard-rail wording) and the verifier's `docs/reviews/bumper-fixes-verify.md`.

## What changed

| Review minor | Fix |
|---|---|
| `pairState` never pruned, allocation per pair per check | The pair check now lives in `src/shared/BumperRules.luau` as a pair book (`newPairBook`, `pairsDue`, `pairsClear`, `sweepPairs`). Each sweep stamps the pairs it saw and drops the rest, so a car that was destroyed, rebuilt or left range takes its pairs with it; when the camera is out of range the book is cleared. A pair's history is two parallel arrays reused in place (no `kept` table, no `{ t, d }` sample table, no per-pair string key: pairs are keyed by the puck parts in a two-level table). `BumperDrive.checkCarPairs` reuses its car rows and builds the `"A\|B"` key only for a hit. |
| A teleport or a ghosted glide reads as a bump | Two filters in the pair step. (1) A pair whose centre distance changed by `Config.BumperCars.SparkTeleportJump` (12 studs) or more between two checks inside the closing window was moved, not driven: no burst, history restarts, and the pair is still marked touching if it is (so resting beside the neighbour later makes nothing). (2) A pair with a ghosted car (`not puck.CanCollide`: the server ghosts a car on its glide home and ghosted cars do not collide; the puck is normally collidable, the server's own audit at `BumperCarService` line 1004 relies on that) makes no burst. |
| `checkCarPairs` has no spec | The logic is pure now; `tests/specs/bumperrules.spec.luau` covers it (below). |
| Pack test plan stale, two behaviours without criteria | `docs/cards/bumper-cars.md`: Test plan statuses refreshed from the evidence (11 rows), new AC21 (free bay never held, b206822) and AC22 (spectator sparks, a96c4aa) with rows citing `docs/reviews/bumper-fixes-verify.md`. The criteria stay unticked: `built`, not `verified`. |

Commits: f48684d (the Config number), then the code commit and the docs commit (hashes in the report).

## Specs added (`lune run tests/run bumper`, 0 failed)

- A head-on bounce checked at 30, 60, 20 and 10 Hz gives one hit through the book; resting pair gives none.
- Prune: 3 cars make 3 pairs, a car leaving drops its pairs, the same two cars in the other order are still one pair, one car alone leaves no rows, `pairsClear`, and 2000 checks with a changing car list keep the history arrays near SparkClosingWindow long and the pair count at 3.
- NaN position: no hit.
- Teleport: a re-park next to a resting neighbour makes no spark; a re-park to touching followed a second later by a real bounce still makes one; a jump just under the limit is still read as a drive; the limit sits above a real bounce's one-check movement and under the rink.
- Ghost: a ghosted glide through a neighbour makes no spark; the same glide unghosted would (so the filter is what stops it); a car no longer ghosted bumps normally.
- Throttle: `pairsDue` runs the first check, skips a frame later, does not move its clock on a skip, and runs 15 to 30 times a second at 60 Hz.
- Spark cap: five pairs bumping on one check are five hits and `sparkGate` lets `SparkMaxPerSecond` of them through.

## What only the engine (or two clients) can prove

- That a ghosted puck really reads `CanCollide == false` on a spectator's client during the glide (the property replicates; the server writes it in `ghost()`; not seen in the engine). If it did not, only the teleport filter would remain and a glide past a neighbour at under 12 studs per check could still spark.
- The look and feel with two real clients: a remote driver's bump, a scrape, a car re-parked beside another, a six-car pile-up (human, Test tab; already an outstanding item in the verifier note).
- The per-check allocation saving is by construction (no table or string made once the pairs exist), not measured.

## Not done

`hint_server` in the rehearsal adapter (card 317's file). Minor 3 of the review (`FreeSitterSeconds` grace, no change needed) was left as the review says.
