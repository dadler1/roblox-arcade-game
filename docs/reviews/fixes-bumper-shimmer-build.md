# Build note: bumper service fixes and the Common prize shimmer (cards 303, 304, 310)

Owner `fixes-bumper-shimmer` · 2026-11-18 · tiny-fix lane, no pack · Sonnet. Requirements R-0044 and R-0051 stay `built`; nothing here is verified in the engine. No Studio and no computer-use input were used.

## A. BumperCarService (cards 303 and 304), commit `445360a`

| Item | What changed | Check |
|---|---|---|
| `bumper_bounce` row read the puck's up | `bounceTest` now reads `uprightOf(bay)` (the Seat's `UpVector.Y`, as the 5 Hz check does) for `upA` and `upB` | `adapters`, `westannex` specs unchanged; the engine row is for the verifier |
| First bounce after a rebuild showed no contact (1 run in 6) | Not reproducible offline. The reading now carries `noContact`: it names a puck with `CanCollide` off, a puck outside the car group or an anchored non-puck part, and the row prints it | `Adapter.bounceProblems` prints it; no cause is claimed |
| Quick unseat leaves a bay in `returning` 10 s+ | (Review MINOR fixed: the net puts out anyone sitting in a returning car and parks on the next tick, never teleporting an occupied car; scenario "never parks a car somebody has sat in".) Not reproduced (P4 build note, three server-side tries). Two changes: the bay records `returningAt` when it goes `returning`, and the 5 Hz check parks a bay still returning `ReturnSlackSeconds` (1.5) after `ParkDelay + ReturnSeconds`, with a `warn`; a death, a leave or a late seat before/after the release leaves the bay free | scenario "dies or leaves before the seat takes them", "a bay whose delayed park never ran is parked by the 5 Hz check", `Rules.returnOverdue` spec (bounded at 3.5 + 1.5 s, under the 10 s seen) |
| `idleStep` counted distance only | Position only, no client value is read (code review MAJOR on `445360a`: the first version gated the creep rule on `VehicleSeat.ThrottleFloat`/`SteerFloat`, which a client can fake, so it is gone along with `hasInput` and `IdleInputDeadzone`). A car that stays within 1 stud of its anchor for 60 s is released (as before), and so is a car whose widest excursion from where a 60 s window began stays under `IdleCreepStuds` (6): a 1.1 stud a minute creep is set down at the end of its second window at the latest, whatever its throttle claims. The widest excursion, not the net, so a driver circling back to the start is not set down. A pinned driver is released fairly | `bumperrules` spec (creep, circling, half a stud a second, pinned, old state shape), scenario with a claimed 0.2 throttle that must release and a really driven car that must not |
| P3 minors | `KEEPOUT_HEIGHT`, bench spots and bin spot moved into `Config.BumperCars` (`KeepOutHeight`, `BenchSpots`, `BinSpot`); head-on test gap, samples and step too (`BounceTestGap`, `BounceTestSamples`, `BounceTestStep`; speed was already `BounceTestSpeed`); `bounceTest` detects a car destroyed or rebuilt mid-test (it compares the car, not just the puck) and only restores a bay whose car is still the original; `clearStaleWeld` has a scenario (park clears a dead occupant's weld, a live driver's weld is kept); the keep-out's dependency on RegularService is asserted in a scenario (every character part is in `Players`, `Players` collides with the keep-out group) | `bumpercars.scenario` 402 checks, `bumperrinkdress`, `bumperrink`, `bumpernoreward`, mutation spec (the find text for `bumper-prompt-stays-off` kept) |

Checks run: `bumperrules` 20,142, `bumperrink` and `bumpernoreward` pass, `lune run tests/run --layer L2 bumpercars` 402; the commit hook ran the whole suite.

## B. Common prize shimmer (card 310), commit below

Common's star: peak 0.40 to 0.50 (Rare is 0.55) and a new per-tier `starScale` 1.25 (a star 25 percent bigger, capped by `StarScaleCap` 1.5; the driver applies it after the Min/Max clamp). Spec-measured lead-twinkle strength (amplitude x share) rises from about 0.17 to 0.24, below Rare's 0.27, so the order Common < Rare < Epic < Legendary holds in `prizeshimmer` S5. Flashes a second per tile unchanged (period, star count and ring untouched: at most 3), no full-area flash, reduced motion unchanged, visibility floors and S4 desync pass (`prizeshimmer` 26,240 checks). `wheel` 1,235 and `economy` 411 checks unchanged; no odds, cost or payout file touched.

## Not verified in the engine (for the verifier)

- `bumper_bounce` row with the seat probe, and whether a no-contact run now names a cause; the `noContact` text may stay "no cause found".
- A real 1 stud a minute creep release at 60 to 120 s in Studio.
- The quick unseat race itself (client-side unseat within 0.25 s): only the safety net is built.
- Common's star at 15 fps in the strips (`motion/chips-*`): not looked at; a later verifier records new strips. One caveat for the PO: with `starScale` the Common star is 25 percent larger than Rare's and 0.05 less bright, so a reviewer may find Common's star more prominent than Rare's in size; if so, give Rare the same scale (one Config line).

## Leftovers (each one line for the PO)

1. Verifier: re-run `bumper_bounce` and a 61 s creep in Studio; record a Common strip at 750x381 and 604x744 (R-0044, R-0051).
2. `Rehearsal.bounceProblems` has no spec line for the new `noContact` text (a one-line add in `westannex.spec.luau`).
3. A real two-client test (Test tab) for the quick unseat race and the spectator sparks stays open (Finding 4 of annex-bumper-verify).
