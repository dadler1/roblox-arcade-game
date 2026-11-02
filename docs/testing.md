# Testing

How this game is tested, layer by layer, and how to add a test. The plan behind it is the "rbxtest" testing framework: a reusable kit in `tools/rbxtest/` (no game names inside) plus this game's adapter in `tests/`. Phases 0 (the L1 upgrades) and 1 (the L2 server-integration harness) exist; rows marked **not yet** arrive with later phases.

## Principles

1. **Test at the cheapest layer that can see the bug.** Pure logic in Lune; server wiring in Lune with fakes; engine facts in one scripted Studio run; people-only things in a short runbook.
2. **A test names the risk it covers.** Every test belongs to a layer, a tag and (for cards) an acceptance criterion. A card's required layers follow its Lane and Risk.
3. **Games are built to be testable** (the testability rules below).
4. **Tests of tests.** A framework check is only trusted after a deliberately injected bug makes it fail (mutation sanity).
5. **Evidence, not narration.** Every Studio run returns a machine-readable result and writes a report with numbers; screenshots are supporting evidence only.

## Layers

| Layer | Where it runs | Catches | Exists today? |
|---|---|---|---|
| L0 Static | `scripts/check.sh` | type, lint, format (also over `tests/` and `tools/`) | yes |
| L1 Unit / data | Lune | rules, sim, layout, UI math, economy | yes (`t` API upgraded in Phase 0) |
| L2 Server integration | Lune + fakes | remote validation, services, persistence, receipts, timers, tournaments | yes (Phase 1: `tests/scenarios/`, the kit in `tools/rbxtest/lune/`) |
| L3 World and boot audit | Studio playtest, one scripted run | tags/names contract, reachability, budgets, console errors, services picking up the world | manual snippets only (`scripts/studio/`) |
| L4 Player simulation and devices | Studio playtest (UI driver) | real UI flows, first-session timings, device matrix, FPS/memory | partly (`scripts/studio/measure-ui.luau`) |
| L5 Multi-client | Studio Test tab, semi-manual | shared-state timing, spectators, joins/leaves | **not yet** |
| L6 Release smoke | checklist, mostly manual | live-only items (publish, second account) | `docs/launch-checklist.md` ST-0 to ST-15 |

## How to run each layer today

| Layer | Command |
|---|---|
| L0 | `scripts/check.sh` (add `--fix` to format first, `--summary` for a short result). Needs `~/.rokit/bin` on PATH. |
| L1 | `lune run tests/run` (L1 and L2 together). Filters, which combine: a file-name word (`snake`), `--tag <name>`, `--layer <L1\|L2>`, `--seed <N>`, `--budget <seconds>`. |
| L2 | `lune run tests/run --layer L2` (all scenarios), or a file-name word such as `shop` or `tournament.scen`. Same flags as L1; `--seed N` reruns one seed of a seeded scenario. |
| L3 | by hand with the scripts in `scripts/studio/` (see its README) under the Studio lock: `python scripts/studio/studio-lock.py acquire <owner> <purpose>` |
| L4 | `scripts/studio/measure-ui.luau` on phone landscape (750x381), phone portrait (401x778) and tablet (1375x1032); the `playtester` and `ui-reviewer` agents drive the rest |
| L5 | not yet |
| L6 | `docs/launch-checklist.md` |

`scripts/check.sh` (L0 and L1) runs before every commit through the commit hook. The Lune suite has a time budget of 90 seconds (`Testkit.SUITE_BUDGET_SECONDS`); the run fails if it goes over, and the summary lists the five slowest specs.

## How to add a test (L1)

1. Put a file in `tests/specs/<name>.spec.luau` that returns `function(t) ... end`. Load game modules with `t.load("src/shared/Rules/Foo.luau")`.
2. Use the `t` API (full list in the header of `tests/lib/testkit.luau`):

| Call | Use |
|---|---|
| `t.check(label, condition)` / `t.equal(label, actual, expected)` | the basics |
| `t.deepEqual(label, actual, expected)` | tables by value; a failure names the path, such as `.rows[2].name` |
| `t.near(label, a, b, eps)` | numbers within a tolerance |
| `t.throws(label, fn, pattern?)` | the function must raise an error (matching the pattern) |
| `t.test(name, fn)` | a named block; failures and crashes inside are prefixed `[name]` |
| `t.tag("economy", ...)`, `t.layer("L2")` | declare the spec's tags and layer on top-level lines with literal strings; the runner reads them from the source for `--tag` and `--layer` (a spec is L1 unless it says otherwise) |
| `t.forSeeds(label, count, fn)` | property-style loop: `fn(seed, rng)` for seeds 1..count; stops at the first failing seed and prints `lune run tests/run <spec> --seed N` to rerun just that seed |

3. Under `--seed N` a spec runs only that seed, so checks that aggregate over all seeds (a distinct-count, "the fuzz ran") should be skipped with `t.singleSeed or ...`.
4. Put a per-seed assertion inside `forSeeds` (even `t.check(("seed %d is clean"):format(seed), ...)`) so a failure is attributed to a seed. A counter checked only after the loop cannot name one.
5. Test the tests: the `t` features themselves are specified in `tests/specs/testkit.spec.luau`, which builds nested runs with `Testkit.new` and asserts on the failures they record.
6. Run `lune run tests/run <name>`, then `scripts/check.sh`. Type checking covers `tests/` too: `tests/.luaurc` maps `@lune/*` to the stubs in `tests/typedefs/lune/` (Lune never reads them) and mutes the style lints (shadowing, unused names) for test code; real type errors still fail the check.

## L2: server-integration scenarios

A scenario runs the game's real server modules (`DataService`, `ShopService`, `StationService`, `TournamentService`, `MogService`, `RegularService` and the rest) in Lune against fakes of the engine, on a virtual clock, with scripted players. It catches what unit specs cannot see: remote handlers, services talking to each other, timers, persistence and purchases. The fakes live in `tools/rbxtest/lune/` (no game names inside); this game's scenarios and its helpers live in `tests/scenarios/`.

### Writing a scenario

1. Create `tests/scenarios/<name>.scenario.luau`. It returns `function(t)`; start with `t.layer("L2")` and `t.tag(...)` (the runner treats a file in `tests/scenarios/` as L2 and reads tags from the source).
2. Open a scenario with the DSL. `Game` is this game's adapter (`tests/scenarios/lib/game.luau`):

```lua
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("shop")
	scenario(t, "a purchase is granted once", { isStudio = true }, function(w)
		Game.start(w, { "Analytics", "DataService", "ShopService" }) -- the real services, in server order
		local ann = Game.join(w, "Ann") -- joins and lets the profile load
		local decision = w:deliverReceipt(ann, productId, "p1") -- a Robux purchase reaches ProcessReceipt
		w:expect("granted", w.market.isGranted(decision))
		w:advance(60) -- virtual seconds: timers run in order
	end)
end
```

3. The world `w` (full list in the header of `tools/rbxtest/lune/scenario.luau`): `w:join/leave`, `w:fire(player, remote, ...)` (a client fires a RemoteEvent), `w:invoke(player, remote, ...)` (a RemoteFunction), `w:advance(seconds)`, `w:call(fn)` (run a function that yields), `w:events(player?, remote?)` and `w:lastEvent` (everything the server fired), `w:warnings(pattern?)` (the game's `warn` output), `w:expect*`, `w:expectError(pattern)`, `w:gridWorld()`, `w:closeServer()` (BindToClose), and the fakes themselves: `w.datastore`, `w.market`, `w.players`, `w.collection`, `w.net`, `w.scheduler`, `w.policy`.
4. Options: `isStudio` (default false, a live server), `seed`, `latency` (data store seconds per call), `jobId`, `epoch`, `services`, `echo = true` to print the game's `print` and `warn` while debugging. `scenario.forSeeds(t, name, n, fn)` runs a scenario once per seed through `t.forSeeds` (a failing seed is named and rerun with `--seed`).
5. A scenario fails if any scheduler thread raised an error that it did not claim with `w:expectError`: a handler that throws is a failure even when every assertion passes.
6. Build world objects from fake instances in `Game` (stations, the mog arena); never build the venue. Keep a scenario under about a second: the whole L2 layer takes about 5 s of the 90 s suite budget.

### The fakes and where they differ from the engine

Each fake file starts with a list of known differences; read it before trusting a result that depends on the engine. The ones that matter most:

| Fake (`tools/rbxtest/lune/`) | Stands in for | Main differences |
|---|---|---|
| `scheduler.luau` | `task.*`, `os.clock`, `os.time`, `workspace:GetServerTimeNow` | no frames: `task.wait()` waits 1/60 s; time moves only on `advance`; a loop guard errors after 500000 timers in one advance; a thread's error is recorded, not printed |
| `fakes/instance.luau` | `Instance`, `Model`, parts, `ProximityPrompt`, `BindableEvent` | any property can be read or written (an unknown one reads as nil); no physics; signals run handlers immediately in connection order |
| `fakes/net.luau` | `RemoteEvent`, `UnreliableRemoteEvent`, `RemoteFunction` | arguments are copied as the network does (functions and cycles are refused at the sender); no limits, no drops; `InvokeServer` with no handler raises |
| `fakes/player.luau` | `Players`, `Player`, characters, `Humanoid`, `Seat` | instant characters at (0, 5, 0); `Sit = false` takes effect on the next step; no avatar loading; `Kick` removes at once; walking is not simulated |
| `fakes/datastore.luau` | `DataStoreService` | a simple budget (N calls per M seconds) instead of the engine's queue; JSON-style validation; atomic `UpdateAsync` that raises if the callback yields; no versions or key listing |
| `fakes/marketplace.luau` | `MarketplaceService` | nothing delivers a receipt by itself: a test calls `deliverReceipt`, `redeliver` or `deliverAgain`; a callback that errors or hangs counts as NotProcessedYet |
| `fakes/collection.luau` | `CollectionService` | only `AddTag` raises "instance added"; `GetTagged` lists tagged instances wherever they are |
| `fakes/runservice.luau` | `RunService` | all frame signals fire together at a fixed 1/60 s, and only while something is connected |
| `fakes/services.luau` | `HttpService`, `PolicyService`, `AnalyticsService`, `Workspace` | deterministic GUIDs; policy from a table; analytics calls are recorded, not sent |
| `gridworld.luau` | workspace `Raycast`, `Blockcast`, `GetPartBoundsInBox` | axis-aligned boxes on a flat floor, no rotation or terrain |
| `fuzz.luau` | (a generator) | malformed values for any remote; see below |

A fake is only trusted for what it models. The plan's fidelity check (an L3 real-engine run for the riskiest differences: receipt delivery order, DataStore throttling and yields, `Sit` timing) is still to do in Phase 2.

### Remote fuzz

`Fuzz.fuzzRemotes(w, remoteNames, options)` fires malformed arguments (nil, wrong types, NaN, huge and negative numbers, empty and 20,000-character strings, deep and wide tables, instances, and near-misses of a valid call with one argument replaced, dropped or added) at every remote for every player in each world state the scenario prepares, and reports errors raised in server threads, snapshot changes that should not happen, and per-player call counts. `tests/scenarios/fuzz.scenario.luau` runs it over every remote in `src/shared/Net.luau` (about 26,000 calls) in three states: idle with a tournament sign-up open, mid-play (two matches and a mog running) and a player whose profile has not loaded. It asserts that no error escapes, no balance, inventory or Flex changes on a malformed call, nobody is kicked, and that bursts of challenges, sign-ups, picks, reports and requests have the bounded effect their throttles promise.

### Seams in game code

None were needed in Phase 1: every service already reaches the engine through `game:GetService`, starts its work in `start()` and keeps time through `os.clock`, `os.time` and `task`. The loader (`tests/lib/loader.luau`) gained `Loader.install(world)` and `Loader.uninstall()`, which replace the engine globals and service lookups for the modules a scenario loads, plus a bytecode cache. Modules loaded without a world behave exactly as before.

### Known gaps (follow-ups)

- `RegularService` runs fully (six regulars from fake rigs, the aisle graph checked against a box world), but walking is not simulated: `Humanoid:MoveTo` only records its target, so wandering paths are not tested.
- The mog's camera, cannon and animations run against fake instances: the scenarios confirm the server schedule and the messages, not what a player sees (that is L3 and L4).
- `Venue`, the dress modules, `DevCommands` and cosmetic asset loading are not exercised.
- `TicketService.payCapped` does not validate its score: a NaN score would turn the cap record into NaN, which the data store refuses to save. Scores come from server-side replays, so a client cannot reach it; unscheduled.

## Testability rules for game code

- Services reach engine services only through `game:GetService`, so a fake can stand in for them.
- No work at module top level: a module can be loaded under Lune without starting anything.
- Time goes through one clock (`os.clock`, `workspace:GetServerTimeNow`), so a virtual clock can drive it.
- Where a service hides a local function behind state, expose a restart or test entry point, and record the seam change in the card.
- World objects are found by tag and name contract (`GameStation` plus `Seat1`/`Seat2`, and so on), not by position or child order.
- Studio-only hooks (the audit command in `DevCommands`) stay behind `RunService:IsStudio()`; the place build contains no test-only remotes.
- Pure rules live in `src/shared` (Rules/Sim) or a pure server module, with a Lune spec.

## Test plan per card

A card pack (`docs/cards/<slug>.md`) has a `## Test plan` table from `tools/rbxtest/templates/test-plan.md`: acceptance criterion, layer, test id or command, evidence path, status. `game-designer` fills the criteria; `card-pipeline` adds the required layers from the card's Lane and Risk:

| Lane / Risk | Required layers |
|---|---|
| Fix | L1 |
| Standard | L1 + L2 |
| UI | + L4 (device matrix) |
| Economy | + the economy simulator report |
| Risk high | + L2 receipts and data tests, and a re-run after fixes |
| Venue / world | + L3 |

`playtester` records results against the rows; `code-reviewer` checks that the plan exists and the listed tests pass; `ui-reviewer` fills the device-matrix rows. A run report follows `tools/rbxtest/templates/report.md`.

## Bootstrap a new game

TODO (Phases 1 to 5). Placeholder checklist; each item is filled in when its phase lands:

- [ ] Copy `tools/rbxtest/` into the new repo.
- [ ] Write `tests/run.luau` and a loader mapping for the new `default.project.json`.
- [ ] Write `tests/adapters/contract.json` (required names and tags per layout version) and `budgets.json`.
- [ ] Add a Studio-only `DevCommands` audit command that returns the documented JSON shape.
- [ ] Write the first scenarios (L2): the kit is `tools/rbxtest/lune/`; start the new game's adapter from `tests/scenarios/lib/game.luau` (service order, station and arena builders, profile helpers).
- [ ] Run the identifier grep (`tests/specs/rbxtest_kit.spec.luau`) with the new game's names.
- [ ] Dry-run the kit on a throwaway toy module.

## Mutation sanity

Each layer's checks are trusted only after a deliberately injected bug makes them fail. For L2 this is a runnable list: `lune run tests/mutation/run` (about 15 s) applies 13 one-line bugs to a throwaway copy of the repo, one at a time, runs the scenario file that should notice and requires the named scenario to fail. `tests/mutation/README.md` explains the runner and records the last run; `tests/specs/mutation.spec.luau` keeps the list in step with the code (every changed line must still exist exactly once). Run it after changing a scenario, a fake or the code a mutation touches, and add a mutation whenever a scenario is written for a bug class that has none.

| Layer | Injected bug | Expected failing check | Verified |
|---|---|---|---|
| L1 | a `forSeeds` body that fails on one seed | `tests/specs/testkit.spec.luau` (failing-seed report) | yes, Phase 0 |
| L2 | drop receipt idempotency | `shop.scenario`: "a duplicate delivery of a granted purchase grants nothing more" | yes, Phase 1 |
| L2 | grant tickets twice; confirm a receipt without a save | `shop.scenario` | yes, Phase 1 |
| L2 | skip the daily cap | `tickets.scenario`: "versus tickets stop at the daily cap ..." | yes, Phase 1 |
| L2 | let a player sit in a taken seat of a running match; make a turn timer fire early | `stations.scenario` | yes, Phase 1 |
| L2 | let a tournament skip the final; let Duels-off players sign up | `tournament.scenario` | yes, Phase 1 |
| L2 | remove a remote type check | `fuzz.scenario`: "no malformed call to any remote raises ..." | yes, Phase 1 |
| L2 | accept a pick for any read | `mog.scenario` | yes, Phase 1 |
| L2 | break the session lock; keep the lock on the final save | `data.scenario` | yes, Phase 1 |
| L2 | RegularService ignores walls on an aisle leg | `regulars.scenario` | yes, Phase 1 |
| L3 | remove the `GameStation` tag at cutover | contract audit | no |
| L3 | exceed a part budget | budget audit | no |
| L3 | unreachable seat | reachability audit | no |
| L3 | add an unlisted console error | console budget | no |
| L5 | delay a cutscene beat past the spread limit | beacon spread check | no |
