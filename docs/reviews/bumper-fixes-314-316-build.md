# Bumper cars fixes, Backlog 314 to 316 (R-0044): build note

Owner `bumper-fixes`, 2026-11-18, offline only (no Studio, no lock, no input, nothing pushed, published or saved). One commit per card. `scripts/check.sh --summary`: 221,346 checks, 0 failed, 169 spec files. Requirement R-0044 stays `built`; none of this is `verified`.

| Card | Commit | One line |
|---|---|---|
| 316 free-bay sitter | `b206822` | A seat found occupied in a bay that is not "taken" is put out by the 5 Hz check |
| 315 spectator sparks | `a96c4aa` | Car-to-car sparks are read from positions, not `Touched` |
| 314 `bumper_bounce` after stations | `182058a` | The head-on test settles, relaunches and reports what it saw (cause NOT found) |

## 316: a sitter in a free bay (`src/server/BumperCarService.luau`, `BumperRules`, `Config.BumperCars`)

What was wrong: `checkCar` (idle, strikes) runs only for `taken`, and the one-shot `onOccupant` unseat (`Sit = false`) did not take in the engine when a script sat a player in a free or returning bay: the sitter stayed 12+ s, the car was dragged and left away from its bay.

- `guardSeat` runs every 5 Hz tick for every bay that is not `taken` and reads only the seat's `Occupant` (and the car's position): `BumperRules.intruderStep` starts a clock when the seat is first seen occupied and says "put out" after `FreeSitterSeconds` (0.6 s, above one tick, below the glide, so a normal exit is never counted). A put-out does `Sit = false`, destroys the `SeatWeld` (the engine's own way out of a seat) and moves the avatar to the nearest deck spot; the clock restarts, so a sitter that is still there is put out again until the seat is empty. Nothing a client sends is read. The count is in the audit row as `evictions`.
- The car is never moved or parked under a sitter: while `guardSeat` finds somebody, the step skips the bay (the glide's tail, the safety net and the drift rule). The glide's own `park` step now checks the seat too: if somebody sits when the glide ends it sets `parkPending` and the 5 Hz check parks the car once the seat is empty. The safety net keeps its rule (never park an occupied car); its old inline "put out first" branch is replaced by `guardSeat`, which does the same every tick.
- A free, empty car further than `HomeTolerance` (1 stud) from its bay (a sit from outside drags it) is parked again (`BumperRules.awayFromHome`).
- The 3bc4a7c idle rule is untouched (`idleStep`, position only, `taken` bays only); a `taken` bay clears its intruder clock.
- New numbers: `FreeSitterSeconds`, `HomeTolerance`.

Specs added: `bumperrules.spec` (the config relations, `intruderStep` 9 checks, `awayFromHome`); `bumpercars.scenario` (4 scenarios): a free-bay sitter whose first unseat did not take (forced with `Occupant` and a `SeatWeld` set by hand) is put out after the grace and not at once, the weld is gone, the dragged car is parked again once the seat is empty; a sitter that never leaves a returning bay is put out repeatedly and the safety net's park never runs while the seat is occupied (then parks and warns once it is empty); a glide that ends with somebody in the seat waits (`parkPending`); a driver is never put out of the seat she was given and a normal exit is not counted. Existing scenarios (stranger put out, net puts them out first, idle) pass unchanged.

Engine-only: that destroying the `SeatWeld` frees a real avatar seated by `Seat:Sit` (it is the standard way and `clearStaleWeld` already relies on it, but nobody has seen it here); whether a real avatar can touch-sit past the keep-out (`CanTouch = false` on the seat says no). I did not set `Seat.Disabled`: its effect on a seated humanoid and on `Seat:Sit` is unverified and `CanTouch = false` already blocks the touch route.

## 315: spectator sparks (`src/client/BumperDrive.luau`, `BumperRules`, `Config.BumperCars`)

What was wrong: the car-to-car spark path hung on `Touched`, which a client never gets for a car it does not simulate (0 events in 3 head-on bounces); the rail path already read positions.

- `onTouched` now serves only the local driver's own bump (`ownBump`); the spectator branch is gone.
- `checkCarPairs` (on `PreSimulation`, at most every `SparkCheckSeconds` = 0.033 s) reads every pair of watched cars that is not the local driver's, skips everything when the camera is further than `SparkRange` from the rink, and fires one burst when a pair first comes within `SparkPairGap` (0.8 stud) of touching, was closing at `BumpMinClosing` or more (read over the last `SparkClosingWindow` = 0.3 s of centre distances, so a contact between two checks, or a position that did not update, still counts), is within `SparkRange` of the camera, past the pair's `BumpCooldown` and under `SparkMaxPerSecond` (the existing gate). Six cars make 15 pairs.
- Pure helpers `BumperRules.carPairContact`, `touching`, `pairClosing`.

Specs added (`bumperrules.spec`): `carPairContact` (edge, gap, bad numbers, same spot), `pairClosing` (window, fastest closing, no negative speed, bad numbers), and a replay of a head-on bounce seen only as distances sampled at 30, 60, 20 and 10 Hz that makes exactly one burst; resting, scraping and never-near pairs make none; a second bounce two seconds later makes a second.

Engine-only: that the replicated positions of a remote driver's car are fresh enough (the rail path suggests so); the burst itself on a second real client (Test tab). The Studio MCP cannot make a second Player, so this still needs a human on the Test tab.

## 314: `bumper_bounce` right after the stations phase (`BumperCarService.bounceTest`, `tests/adapters/rehearsal.luau`)

**The cause was not found by reading, and the engine cannot be run here, so this card is a hardening plus diagnostics and NEEDS A VERIFIER RERUN.**

What the evidence says: the first bounce after the player has ridden the cars shows both cars at exactly 12 and -12 studs/s with no contact; the 2nd and later bounces, and a bounce in a fresh playtest before any ride, reverse. Exactly 12.0 after 1 s means the cars were not simulated (a free puck on the floor loses speed, as the later runs show), so the best lead is the hand-over: the cars were client-owned during the ride, were handed back to the server and anchored in `scheduleHome`, and the test unanchors them, calls `SetNetworkOwner(nil)` and sets the speed in the same breath. The first bounce's own 1 s of unanchored time is what the later ones would then benefit from. I found no server code that leaves a car anchored, ghosted or welded after `park` (`ghost`/`unghost`, `clearStaleWeld`, anchoring and tokens all check out), so I did not guess a different cause.

What changed:

- `bounceTest` first clears what a ride can leave (`unghost`, `clearStaleWeld`, motion zeroed), then `launch()` puts the cars face to face, unanchors them, hands them to the server and **waits `BounceTestSettleSeconds` (0.25 s)** before it sets the speeds.
- If after the first sample a car has covered under half the distance it should have (`BounceTestMinMove`), the launch is repeated up to `BounceTestRelaunches` (1) times and the reading says `relaunched`. A repeated launch still passes the row, with the detail "(the first launch did not take, repeated 1x)", so a green row after a relaunch is visible, not hidden.
- A failing reading now carries `movedA` and `movedB` (how far each car got toward the other: 0 means frozen, more means passed through), the network owner, "puck is anchored", "welded to an anchored part", "joined to <part outside the car>", next to the existing causes; the row text shows moved studs, the repeat and the cause.
- The row stays where it is (after `bumper_prompts`), because that is the order that failed; moving it first would only avoid the state.

Specs added: `bumpercars.scenario` (4 scenarios on an engine stand-in): a ridden pair reverses, with `relaunched` nil and both cars moved; a lost first launch is repeated once and then bounces; cars that never move give `relaunched = 1`, `movedA = movedB = 0` and a `noContact` text, and the bays are still put back; a car left ghosted or moving is cleared first. `westannex.spec`: the frozen reading's row text names how far the cars got, the repeat and the cause, and a repeated-then-bounced reading is no problem.

## What only the engine can prove (for the verifier)

1. **314:** the first `DevCommands ("bumper","bounce")` right after the whole stations phase, then the stations-phase row itself, 3 runs each; the row detail says whether the launch was repeated. If it still fails, the row now says how far the cars moved, who owns the pucks and whether the assembly is anchored or joined to something: that text is the lead. Hand-run bounces 2 to 9 must still pass in 1.3 to 1.6 s.
2. **316:** `Seat:Sit` a player into a free bay mid-glide and into a free parked bay (as the 1118 stretch did): expect the sitter on the deck within about `FreeSitterSeconds` + one tick, the weld gone, the car home, the prompt on, `evictions` in the audit; the console must have no "was still returning" warning. A normal Jump exit must show `evictions` 0.
3. **315:** two real clients on the Test tab: one drives into a second driver's car (or the rail side by side) and the spectator sees one spark burst per bump, none for a scrape or for cars resting together.
4. Not changed and still open: the real-input checks, the bump sound, the `mog_beats` timeout (Backlog 317) and flash safety (Backlog 318).
