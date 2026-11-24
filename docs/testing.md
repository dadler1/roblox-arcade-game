# Testing

How this game is tested, layer by layer, and how to add a test. The plan behind it is the "rbxtest" testing framework: a reusable kit in `tools/rbxtest/` (no game names inside) plus this game's adapter in `tests/`. Phases 0 (the L1 upgrades), 1 (the L2 server-integration harness) and 2 (the L3 scripted Studio rehearsal) exist; the playtest rig (motion capture, L5, the bot) came with R-0054.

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
| L3 World and boot audit | Studio playtest, one scripted run | tags/names contract, reachability, budgets, console errors, services picking up the world | yes (Phase 2: `tools/rbxtest/studio/`, `tests/adapters/`, the `studio-rehearsal` skill) |
| L4 Player simulation and devices | Studio playtest (UI driver) | real UI flows, first-session timings, device matrix (overlaps, clipping, text fit, style), FPS/memory | partly (`scripts/studio/measure-ui.luau`, `scripts/studio/overlap-audit.luau`; motion beats: the filmstrip, `scripts/studio/filmstrip.luau` and `filmstrip-sheet.mjs`, see "Filmstrips") |
| L5 Multi-client | 2 to 4 fake players in Lune plus one real Studio client, hands-off | joins, sits, matches, results, leaves and a tournament with several players (server state); remotes really reaching a client | yes: `scripts/rig/run.py l5` (the playtest rig, "L5 and the playtest rig" below) |
| L6 Release smoke | checklist, mostly manual | live-only items (publish, second account) | `docs/launch-checklist.md` ST-0 to ST-15 |

## How to run each layer today

| Layer | Command |
|---|---|
| L0 | `scripts/check.sh` (add `--fix` to format first, `--summary` for a short result). Needs `~/.rokit/bin` on PATH. |
| L1 | `lune run tests/run` (L1 and L2 together). Filters, which combine: a file-name word (`snake`), `--tag <name>`, `--layer <L1\|L2>`, `--seed <N>`, `--budget <seconds>`. |
| L2 | `lune run tests/run --layer L2` (all scenarios), or a file-name word such as `shop` or `tournament.scen`. Same flags as L1; `--seed N` reruns one seed of a seeded scenario. |
| L3 | the `studio-rehearsal` skill (`.claude/skills/studio-rehearsal/SKILL.md`): four stretches of 10 to 12 `execute_luau` and play calls, each under its own Studio lock (`python scripts/studio/studio-lock.py acquire <owner> <purpose>`) and each estimated at under 4.5 minutes (the plan is `Adapter.stretches`, kept under the 5 minute limit by `rehearsal-stretches.spec`). The older one-off snippets stay in `scripts/studio/` (see its README). |
| L4 | the device matrix: open every menu and every state of every screen the card touches, and run `scripts/studio/overlap-audit.luau` (overlaps, clipped and off-screen elements, text overflow, tap targets, contrast, default look, fonts and palette) and `scripts/studio/measure-ui.luau` on phone landscape (750x381), phone portrait (401x778) and tablet (1375x1032); zero unintended findings passes. A motion beat (entrance, camera move, bounce, toast, door) is recorded as a filmstrip ("Filmstrips" below). The `playtester` and `ui-reviewer` agents drive it |
| L5 | `lune run tests/run rig_l5` (2, 3 and 4 fake players, 163 checks) and `python scripts/rig/run.py start l5` (one real client, about 1.5 minutes of Studio; `.claude/skills/playtest-rig/SKILL.md`) |
| L6 | `docs/launch-checklist.md` |

`scripts/check.sh` (L0 and L1) runs before every commit through the commit hook. The Lune suite has a time budget of 90 seconds (`Testkit.SUITE_BUDGET_SECONDS`); the run fails if it goes over, and the summary lists the fifteen slowest specs. The budget is wall-clock time. `lune run tests/run` runs the files in parallel (6 child processes, `lune run tests/run --worker <file>`, heaviest first; `--jobs N` changes the count, `--serial` runs them one by one in one process, which is what to use when debugging a spec's own output). Parallel the suite takes about 11 s; serial it takes 45 to 100 s depending on machine load, so the serial time is the real cost of the specs. Keep new specs cheap (a bounding-box test before a polygon test, 50 to 100 seeds in a `forSeeds` loop rather than 1,000).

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

## Layout specs and the UI audit (layers L1 and L4)

Daniel's feedback of 2026-11-02 (`docs/quality-lessons.md`): UI elements overlapped each other on the click-through screens, the prize wheel most. The rule is that nothing overlaps unless the design names it, and it is tested twice.

1. **Each screen has a layout spec (L1).** Like `tests/specs/hudlayout.spec.luau` and `tests/specs/menulayout.spec.luau`, it resolves the screen's layout from the same numbers the code uses, on phone landscape, phone portrait and tablet, for every state (idle, spinning, result, long text), and asserts zero unintended overlaps, nothing off-screen and nothing clipped (`Overlap.layout` resolves `UDim2` scale and offset, padding, size and aspect constraints; `Overlap.find` does the check). Prefer a pure layout function in `src/shared` that the screen calls and the spec tests (as `HudLayout` does). A screen built inline with absolute offsets, like the `Menus.luau` wheel screens, gets a spec that models the code and pins the constants it copies from the source, so a change to the screen fails the spec; say so in the spec's header. A known defect is listed in the spec's `KNOWN` table with its audit reference and is deleted when it is fixed.
2. **Every state is audited on a device (L4).** `scripts/studio/overlap-audit.luau` runs in the Client datamodel with the screen open and prints the overlap findings and the style findings; the install snippet and the three device settings are in its header and in `scripts/studio/README.md`. The pass is zero unintended overlaps, clipped, off-screen or overflowing items. An intended layer carries the attribute `IntendedOverlap = "<reason>"` (see `hangout-ui-style`, "No overlap").
3. **The finder and the style checks are tested offline.** `tests/specs/overlap.spec.luau` (stacked siblings, a declared layer, parent and child, a clipped child, scrolled-out rows, off-screen, text overflow, the collector on fake nodes) and `tests/specs/uicheck.spec.luau` (contrast, tap size, default look, unlabelled buttons, fonts, palette, and the token list kept equal to `UI.Colors`). The kit code is `tools/rbxtest/studio/overlap.luau` and `uicheck.luau`; the game's token list is `tests/adapters/ui-tokens.json`.

Contrast uses the WCAG ratio of the text colour against the nearest opaque background: 4.5:1 for text under 24 px, 3:1 from 24 px (ratios chosen to match the style guide's 4.5:1 rule); a disabled look (text 40% transparent or more) is exempt.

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

- `RegularService` runs fully (six regulars from fake rigs, the aisle graph checked against a box world, a venue of another layout version that makes it wait), but walking is not simulated: `Humanoid:MoveTo` only records its target, so wandering paths are not tested; the trips, tiers, yield and meetings are tested as pure logic in `regulars.spec`, where a walker is at any time (`WalkClock`: same inputs same place, continuous, never off its line, a trip from a place goes through the place's own corner) in `walkclock.spec`, and the walkers' outfits in `npclooks.spec`. That every walker keeps moving at near, mid and far distances is measured in Studio with `scripts/studio/walker-clock-check.luau`. The 24-walker crowd and its keep-out shapes, budgets and outfits are audited in the rehearsal (`regulars`, `regulars_stats`, `regulars_parts`, `regulars_prompts`, `regulars_looks`, `regulars_tiers`, `regulars_far_moves`, `regulars_keepout`).
- The mog's camera, cannon and animations run against fake instances: the scenarios confirm the server schedule and the messages, not what a player sees (that is L3 and L4).
- `Venue`, the dress modules, `DevCommands` and cosmetic asset loading are not exercised.
- `TicketService.payPooled` (was payCapped) does not validate its score: a NaN score would turn the cap record into NaN, which the data store refuses to save. Scores come from server-side replays, so a client cannot reach it; unscheduled.

## L3: the scripted Studio rehearsal

One run replaces the hand-driven cutover rehearsal of 2026-11-02: it starts from the saved place after the VR9 cutover (`Config.Venue.Layout = "redesign"`, `Workspace.Venue` at LayoutVersion 2, no `Workspace.VenueV2`, `ServerStorage.Venue_Retired` present), runs the audits in a playtest and files a machine-readable pass/fail table. It does not run the cutover. A place from before the cutover fails the `edit_baseline` row. Studio cannot write files and scripts cannot call the MCP, so the run is Luau executed through `execute_luau`, one **phase** per call, by an agent following the `studio-rehearsal` skill. Each phase posts its rows to a localhost receiver (`tools/rbxtest/python/report-receiver.py`), which files them in `reports/<date>/<run>/` (git-ignored) and merges them into `report.json` and a Markdown table.

### Pieces

| Where | What |
|---|---|
| `tools/rbxtest/studio/` (the kit, no game names) | `bootstrap` (the loader), `rehearsal_core` (the phase runner), `audit` (result shaping), `contract`, `budgets`, `nav`, `console`, `assets`, `perf` |
| `tools/rbxtest/python/report-receiver.py` | serves the kit and the adapter to Studio, `/sync` (hashes of the repo's scripts), files the reports; it also holds the venue backup routes (`scripts/studio/backup-receiver.py` now starts it) |
| `tests/adapters/` (this game) | `rehearsal.luau` (the phases), `contract.json`, `budgets.json`, `console-allowlist.json`, `fixtures/` |
| `src/server/DevCommands.luau` | the Studio-only hooks: `("audit")`, `("cutover")`, `("tournament","auto")` with `"result"` and `"rebind"`, `("regulars","restart")`, `("hint")` |
| `src/client/FirstHint.luau` | a Studio-only beacon: the `FirstHintTarget` attribute on the LocalPlayer |

### The phases

`prepare` (Edit: compares every Studio script with the repo, snapshots the place, requires the post-cutover baseline above and installs the kit as ModuleScripts in `ReplicatedStorage.RbxtestKit`; Config is not patched), then in the playtest `boot` (the `boot_postcutover` row confirms the baseline, the `hall_redressed` row compares the saved hall with the plan, then respawn, tournament rebind, regulars restart), `world` (the game's audit, contract, budgets, reachability, the server's view of the hint), `client_world` (hint beacon, wheel by tag, assets, zone grade, three wheel spins, perf at three views), `stations`, `mog_start` and `mog_beats`, `tournament_start` and `tournament_wait`, `server_console` and `client_console` (the phases are split into four stretches, see the skill; a phase that waits is bounded under the call tool's 60 s and files a FAIL row with the reason, and `finish` files a FAIL row for a phase that left no part); then stop and `restore` (the place and Config's `Layout` compared with the snapshot; nothing was patched, so `restore` never writes Config) and `finish`.

### What each audit covers

| Audit | Checks | Source of truth |
|---|---|---|
| contract | 167 required names, the tag counts, the stations per game type and the layout version | `tests/adapters/contract.json`, kept equal to `VenueLayout` by `adapters.spec` |
| budgets | parts, lights and GUIs for the Arcade (arena left out), the arena (crowd left out), the crowd and the venue; a baseline per budget catches growth | `budgets.json` (the numbers of `docs/arcade-redesign.md` section 5) |
| reachability | `PathfindingService` from the spawn to every seat, the wheel, the pad, the podium, and the layout's doors and alcove ends (97 targets: 90 plus 4 doors and 3 alcove ends from `contract.json` `walkTargets`). A prop cannot be walked into, so a target counts when a ring of points within its use distance can be | `nav.luau` |
| hall | the saved Prize Hall must match what current code builds: every part of `PrizeHallPlan.build` (name, centre, size) must stand in `Workspace.Venue.Arcade` (row `hall_redressed`, in `boot`). The place file is not in git, so this is the only check that sees a hall built by older code. One pass over about 300 parts, no rebuild. Pure logic in `Adapter.hallExpected` and `Adapter.hallProblems`, tested by `rehearsal-hall.spec` | `PrizeHallPlan` (`src/shared`) |
| console | any error or warning not on the allowlist fails; every entry needs a reason; some are allowed before the cutover only | `console-allowlist.json` |
| assets | `ContentProvider:PreloadAsync` over every asset id in the venue (on the client) | `assets.luau` |
| perf | frame times, instances and memory at three views (a Studio playtest is not a phone: the limit is generous) | `perf.luau` |
| the game's own | stations and seats as `StationService` registered them, the wheel and its prompt, the pad, the regulars, the first hint (server and client), a seat at each game type, the wheel spun as Basic, Epic and SuperEpic, the zone grade, a casual mog's beat log, a tournament to its champion | `rehearsal.luau` |

### What is simulated

- The run does not perform the cutover and does not redress the hall: it tests the saved post-cutover hall as it is, and nothing is saved. The `hall_redressed` row fails when that hall differs from `PrizeHallPlan` (a hall built by older code), so a stale saved hall no longer passes unnoticed. Config is never changed, so an old copy of the file cannot undo a change that Rojo synced during the run. The `("cutover")` hook stays in `DevCommands` for the VR9 cutover itself.
- The tournament is real except that the player's picks are made by the server through `MogService.devPick`, the handler a client pick reaches. The regulars pick for themselves.
- Nobody clicks: seats are taken through `StationService`, the wheel is spun through the client's remote.

### Seams in game code (Phase 2)

`RegularService.devRestart` (Studio only: stop the loop, destroy the rigs, build again), `TournamentService.devRebind` (the marks, the screen and the prompt belong to the arena found at start; `start` and the rebind share `bindWorld`) and `MogService.devPick`; `DevCommands` gained the hooks above. All are no-ops outside Studio.

### Hazards

- Never `require` server modules from `execute_luau`: it re-creates the Remotes. Use `ServerStorage.DevCommands`.
- `loadstring` and HTTP work in Edit; in a playtest `loadstring` is off (so `prepare` installs the kit as ModuleScripts) and HTTP works on the server only (a client files its part through `ReplicatedStorage.RbxtestRelay`, which the server datamodel creates).
- Edit is unavailable while playing; one Studio user at a time; a hidden Studio window draws nothing.
- A server-side stand-up does not free a character whose physics a client owns, so the `stations` phase respawns the character between stations.
- Run `tournament_start` and `tournament_wait` as two calls: one call that did both timed out in the MCP once.

### Known noise and defects the run reports

- `ContentId 203785492` (asset type mismatch, from the Rojo plugin) and `81504106` (not found): allowlisted.
- Before the cutover the build warns that the saved venue is layout 1. `RegularService` no longer builds against it: it prints one `waiting for the redesign venue` line and builds when the cutover has put a matching venue in place (so there is no cut-off warning before the cutover either; the allowlist entry stays for a real one in the old venue).
- Not done in Phase 2: the L3 fidelity checks for the L2 fakes (receipt delivery order, DataStore throttling and yields). `Sit` timing is exercised by the `stations` phase.
- Every beat of the casual mog must start within 25 ms of its plan. The `suspense` beat used to be 55 to 70 ms late (the server sent the plan at the moment the beat was due); `Config.MogCutscene.RevealLeadSeconds` now plans it 0.15 s after the read resolves. The client's server-clock estimate wanders by about 20 ms inside a run, so the worst beat is typically 15 to 22 ms.

## Filmstrips (layer L4: seeing motion)

A playtest through the Studio MCP reads state, presses keys and takes single screenshots; a single screenshot cannot show a camera move, a bounce or a window opening. The filmstrip gives a motion beat two records: a **text trace** sampled every 0.1 s (what the code did) and a **contact sheet** of screenshots (what it looked like, about one frame a second). Both are measured on one clock, so each frame is labelled with the trace state at its moment. It suggests; it does not prove that something feels good (`.claude/agents/playtester.md`, "motion and feel notes").

| Piece | What it does |
|---|---|
| `scripts/studio/filmstrip.luau` | `execute_luau`, Client datamodel, during a playtest. Config block at the top (`MODE`, `BEAT`, `DURATION`, `STEP`, `UI`). MODE `start` records in a background thread and returns at once; MODE `read` returns the trace; MODE `stop` ends it early. It samples the camera (position, yaw, pitch, field of view, type, subject), the animation tracks of the avatars near the camera, the Sounds that start (name, volume, time position), the ScreenGuis that appear or go, and the position and size of the UI elements named in `UI`. Only what changed is printed, so a quiet beat is a few lines |
| `scripts/studio/filmstrip-sheet.mjs` | Node 22+ and Chrome, no packages: `node scripts/studio/filmstrip-sheet.mjs <frames-dir> <trace.txt> <out.png> [--title t] [--lag 580] [--max 12]`. At most 12 frames in a grid (time, camera, field of view, followed UI, events since the frame before) and a timeline of trace ticks, events and frames; a tick with no frame near it was not seen |

**The loop** (about 6 calls, one Studio stretch of well under 5 minutes; take the lock and run the sync check first, `docs/studio-gotchas.md`):

1. Start the playtest. Put the game in the state the beat needs (a dev command from the Server datamodel: `("seat", ...)`, `("teleport", ...)`, `("resetProfile")`).
2. **One message** with these calls, in this order: (a) `execute_luau` (Client) with `filmstrip.luau`, `MODE = "start"`, `BEAT`, `DURATION` (the beat's length plus 2 s), `UI = { ... }`; (b) the call that starts the beat (`execute_luau` Server with `game.ServerStorage.DevCommands:Invoke(...)`, e.g. `("mog", "win")` or `("menu", "shop")`, or `user_keyboard_input`); (c) N `screen_capture` calls with distinct `capture_id`s, N = (DURATION - 1.5) / 0.8, at most 12. They run one after the other, so each returns when its frame was taken.
3. `execute_luau` (Client) with `MODE = "read"`: the trace text (it waits for the recording to end). Save it with the Write tool as `<beat>.trace.txt`.
4. Every `screen_capture` result says `source: ...\mcp-Roblox_Studio-blob-<epochMs>-<id>.jpg`: copy those files into one folder (the file name carries the capture time; keep it) next to the report (use `reports/` or `docs/reviews/<card>-playtest/`; the JPGs are 100 to 400 KB each, so commit only the sheet and the trace).
5. `node scripts/studio/filmstrip-sheet.mjs <folder> <trace.txt> <sheet.png> --title "<beat>"`. Look at the sheet.
6. Stop the playtest and release the lock.

**What was measured** (2026-11-14, one machine, the arcade, 1566x753 viewport; more in `docs/studio-gotchas.md`):

| Thing | Measured | So |
|---|---|---|
| Trace step | 0.110 s achieved for 0.10 asked, longest gap 0.12 s, also while screenshots were being taken | ask for 0.1; about 9 samples per second |
| Screenshot rate | one frame per 0.54 to 1.07 s, mean 0.84 s over two runs of 10 frames (18 gaps; an idle burst of 4 gave 0.41 to 0.67 s), about 1.2 frames per second | design for **0.8 s between frames**; ask for no more than 12 per beat |
| Screenshot lag | the picture is about 0.58 s older than the stamp in the file name (constant to 0.02 s over 4 frames) | the sheet subtracts `--lag 0.58` |
| First frame | arrives about 0.7 s after the beat started | the **first 0.7 s of any beat is never in the strip**; the trace has it |
| Calls overlapping | a `screen_capture` sent while an `execute_luau` is still running times out (3 of 4 did when the trace blocked for its 3 s) | the recorder runs in its own thread; never block |
| Beat start | the beat reaches the game about 1.3 s after the recorder (two calls in a row) | the trace starts quiet; the sheet shows it |

**What the strip shows well:** the order and look of camera shots (framing, what is in view), HUD and window states (which buttons and banners are on screen), lighting and floor effects changing between frames, a character's pose and outfit, and, in the trace, the exact times, positions and field of view of every camera move, when sounds start and at what volume, which animation tracks start and stop, and when a window or toast appears (position and size within 0.1 s).

**What it misses:** the first 0.7 s of a beat; anything shorter than about a second between two frames (a 0.3 s dolly cut shows its start and end frame, not the middle); small or fast effects (particles, a bounce, a pulse: the trace has no transparency, particle or part-motion sampling, only camera, avatar tracks, sounds and the named UI elements' position and size); sound itself (only that it started); and feel (rhythm, anticipation and weight read differently on a moving picture). When a beat is faster than the strip, say so in the report instead of reading it as smooth.

**Gotchas:** `AbsolutePosition` of a UI element does not include the top-bar inset (about 58 to 61 px) when the ScreenGui has `IgnoreGuiInset = false`, so a trace position is that much above where the element is in the screenshot. `UI = { "Menus" }` follows the first element inside a ScreenGui, which is how a window is followed. Avatars are chosen once, at the start, by distance from the camera: in a cutscene that moves the camera far away, the avatars near the old camera are the ones traced. A second recording cannot start while one runs: call `MODE = "stop"`.

**Example:** `docs/reviews/filmstrip-example/` holds a sheet and a trace of the casual mog (`("mog", "win")`) and of the shop window opening, with a note on what each showed and missed (`README.md` there).

## Motion capture (layer L4: seeing motion at 10 frames a second or more)

The filmstrip above sees about one frame a second. The motion capture (rig phase P1, R-0054) records **real frames of the game view at about 15 a second** (measured 15.1 fps, longest gap 0.076 s, `docs/reviews/playtest-rig-motion-sample/`), so a shimmer, a reveal, a door or a toast can be judged as motion. Use it for a beat that moves; keep the filmstrip when the beat also needs a camera, sound or animation trace (the two run together: both stamp `t0` in epoch ms).

| Piece | What it does |
| --- | --- |
| `scripts/studio/motion.luau` | `execute_luau`, Client datamodel, during a playtest. Config block (`MODE`, `BEAT`, `DURATION`, `STEP`, `CLOCK`). MODE `start` records in a background thread and returns at once; MODE `read` returns a header (`t0`, `frames`, `fps`, `firstId`, `lastId`) and one line per frame; MODE `stop` ends it early. It asks `CaptureService:CaptureScreenshot` for a frame every 0.06 s without waiting for the one before |
| `scripts/rig/motion-collect.py` (or `GET /motion/finish?...` on the receiver) | copies the engine's PNGs from `%LOCALAPPDATA%\Roblox\tmp-capture-storage` to `reports/<date>/<run>/motion/<beat>/frame-NNNN.png` and writes `frames.json` (each frame's time from its file's modification time). It accepts up to 3 skipped capture file numbers (the engine skips one now and then) and leaves out a capture taken more than 1 s after the recording ends; it refuses a recording another capture interrupted |
| `scripts/studio/motion-sheet.mjs` | `<prefix>.strip.png` (every frame, ten to a row, time-labelled: read this as motion) and `<prefix>.sheet.png` (12 large frames, with a `--trace` from `filmstrip.luau` the UI state and events under each); `--selftest` checks the layout |
| `scripts/frames-from-video.mjs` | `node scripts/frames-from-video.mjs <video> <out-dir>` turns a screen recording (kid playtest, `docs/playtest-kids.md`) into one PNG for every 2 seconds, a `frames.json` and the same two sheets as `motion-sheet.mjs`. Chrome decodes the video, so it reads H.264 MP4 and WebM. An iPhone HEVC file can fail: the tool stops with exit code 3. `--selftest` records a 3 s WebM in Chrome and extracts the frames |

**The loop** (about 5 calls, inside one Studio stretch; lock and sync check first):
1. Start the playtest and put the game in the state the beat needs (dev commands, Server datamodel).
2. `execute_luau` (Client) with `motion.luau`, `MODE = "start"`, `BEAT`, `DURATION` (the beat's length plus 2 s; the file in `reports/` is about 0.45 MB a frame, so keep it under 10 s); then, in the same message, the call that starts the beat. **Take no `screen_capture` while it records** (the collector refuses a recording another capture broke).
3. `execute_luau` (Client) with `MODE = "read"`: the header line. `python scripts/rig/motion-collect.py <run> <beat> "<header line>"`.
4. `node scripts/studio/motion-sheet.mjs reports/<date>/<run>/motion/<beat> <where>/<beat> --title "<beat>"`. **Open both PNGs** and say what you see, frame by frame, and what the strip cannot prove (anything under about 0.07 s, feel, sound, the first 0.14 s).

Why not `screen_capture`: 1.2 frames a second and 0.58 s of lag. Why not an `EditableImage`: the engine refuses to turn a capture's `rbxtemp://` id into one, so the PNGs are copied by the host (`docs/studio-gotchas.md`, "Motion capture timing facts"). Whether a minimised or fully covered Studio window gives blank frames was not tried: look at the frames (the rig's first step is to open one).

## L5 and the playtest rig

The playtest rig (R-0054, `scripts/rig/README.md`, skill `playtest-rig`) is three suites behind one runner, `python scripts/rig/run.py start <motion|l5|bot|all>`, each run in one Studio stretch of at most 5 minutes with Studio at BelowNormal and no computer-use input. Python cannot call the Studio MCP, so "one command" is the runner plus the skill: the runner owns the lock, the receiver, the priority, the clock and the report, the session makes the 8 to 12 MCP calls the runner prints.

| Suite | What it covers | Where | Measured (2026-11-17, `docs/reviews/playtest-rig-sample-run.md`) |
| --- | --- | --- | --- |
| `motion` | real frames of a beat at about 15 a second, strip and sheet | `scripts/studio/motion.luau`, `motion-sheet.mjs` ("Motion capture" above) | 15.0 to 15.1 fps, longest gap 0.09 s |
| `l5` | 2 to 4 players: join, sit, match, results, leave, tournament, asserted on server state; and one real client: remotes reach it, a real seat, the tournament, the console | fakes: `tests/scenarios/rig_l5.scenario.luau`; engine: `tests/adapters/rig_l5.luau` | fakes 163 checks in 0.4 s; real client 32 checks, 56 s of Studio |
| `bot` | a loop per seed (profile, 2 to 3 cabinets, spin, goals, gift, five menus, a battle on even seeds) with detectors for stuck, softlock, empty panel, off-centre and console errors; each finding takes a screenshot | `tests/adapters/rig_bot.luau`, `rig_common.luau` (seed model and detectors, `tests/specs/rig.spec.luau`) | 5 seeds, 0 crashes, 4 minutes 6 seconds of Studio |

**What L5 does not cover.** The Studio MCP cannot start the Test tab's local server with 2 to 4 players (`start_stop_play` has only `is_start`; `StudioTestService` has no clients; the Test tab needs a click), so more than one *real* client is not possible hands-off: Daniel decided on 2026-11-18 that L5 is the fakes (the same server code with fake players, `docs/testing.md` "L2") plus one real client. Latency and replication between several real clients, and spectators, are not covered. Fakes differ from the engine as listed under L2.

**The detectors** (all pure, `tests/adapters/rig_common.luau`; a planted fault of each kind is in `tests/specs/rig.spec.luau`): `stuck` (no progress for 20 s), `softlock` (seated or InGame after a stand-up, a dead or frozen character), `empty-panel` (a window of at least 200 by 50 px with no text and no image), `off-centre` (a window more than 8 px from the screen's centre, a label more than 8 px from its button's centre), `console` (errors and warnings not on `console-allowlist.json`). A finding is a lead: open its screenshot.

**Dev hooks.** The rig adds one read-only command, `("botstate")`, to `src/server/DevCommands.luau`, behind the same `RunService:IsStudio()` gate as every command; `tests/specs/devcommands_gate.spec.luau` runs every command with `IsStudio` false and expects the refusal, and fails when a hook is defined outside the `commands` table. The bot's `RbxtestRig` RemoteFunction is made by the rig's own phase in the playtest copy, never by game code.

**HTTP.** The playtest datamodels cannot use HTTP in this Studio setup (the Assistant HTTP permissions are not configured there, only Edit may call the receiver), so a phase's answer carries its report part (`PART <run> <part> <json>`) and `run.py ingest` files it.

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
- [ ] Add a Studio-only `DevCommands` audit command that returns the documented JSON shape (see `commands.audit` in `src/server/DevCommands.luau`), plus whatever hooks the rehearsal needs (a cutover, a restart for each service that caches the world).
- [ ] Write `tests/adapters/rehearsal.luau` (the phases), `console-allowlist.json` (every entry with a reason) and the project skill that lists the phases; the kit's `skills/studio-rehearsal/SKILL.md` is the generic procedure.
- [ ] Write the first scenarios (L2): the kit is `tools/rbxtest/lune/`; start the new game's adapter from `tests/scenarios/lib/game.luau` (service order, station and arena builders, profile helpers).
- [ ] Run the identifier grep (`tests/specs/rbxtest_kit.spec.luau`) with the new game's names.
- [ ] Dry-run the kit on a throwaway toy module.

## Mutation sanity

Each layer's checks are trusted only after a deliberately injected bug makes them fail. For L2 this is a runnable list: `lune run tests/mutation/run` (about 15 s) applies 18 one-line bugs to a throwaway copy of the repo, one at a time, runs the scenario file that should notice and requires the named scenario to fail. `tests/mutation/README.md` explains the runner and records the last run; `tests/specs/mutation.spec.luau` keeps the list in step with the code (every changed line must still exist exactly once). Run it after changing a scenario, a fake or the code a mutation touches, and add a mutation whenever a scenario is written for a bug class that has none.

| Layer | Injected bug | Expected failing check | Verified |
|---|---|---|---|
| L1 | a `forSeeds` body that fails on one seed | `tests/specs/testkit.spec.luau` (failing-seed report) | yes, Phase 0 |
| L2 | drop receipt idempotency | `shop.scenario`: "a duplicate delivery of a granted purchase grants nothing more" | yes, Phase 1 |
| L2 | grant tickets twice; confirm a receipt without a save; confirm a purchase though `DataService.addTickets` refused the tickets (`grant-ignores-refusal`) | `shop.scenario` | yes, Phase 1 |
| L2 | skip the daily cap | `tickets.scenario`: "versus tickets stop at the daily cap ..." | yes, Phase 1 |
| L2 | let a player sit in a taken seat of a running match; make a turn timer fire early | `stations.scenario` | yes, Phase 1 |
| L2 | let a tournament skip the final; let Duels-off players sign up | `tournament.scenario` | yes, Phase 1 |
| L2 | remove a remote type check | `fuzz.scenario`: "no malformed call to any remote raises ..." | yes, Phase 1 |
| L2 | accept a pick for any read | `mog.scenario` | yes, Phase 1 |
| L2 | break the session lock; keep the lock on the final save | `data.scenario` | yes, Phase 1 |
| L2 | RegularService ignores walls on an aisle leg | `regulars.scenario` | yes, Phase 1 |
| L2 | remove the solo-game score guard in `TicketService` | `tickets.scenario`: "invalid scores pay nothing and leave the cap record valid" | yes, ticket-score guard |
| L2 | remove the non-finite guard in `DataService.addTickets`; let `BoardService.record` store an infinite score; trust a damaged daily-cap record | `tickets.scenario`: "no ticket route can put NaN or infinity into a balance", "a leaderboard score that is not finite ...", "damaged cap records in a save are repaired ..." | yes, ticket-score guard |
| L2 | a bumper car driver is not put on the deck; the Drive prompt stays off after a ride; strikes never set the driver down; a taken car can be retaken | `bumpercars.scenario` (also the `no_reward` comparison of twenty rides against a player who stood still) | yes, bumper cars P2 |
| L3 | remove the `GameStation` tag at cutover | contract audit (`GameStation: expected 59, got 58`) and `stations_by_type` | yes, Phase 2 (in a playtest) |
| L3 | exceed a part budget (400 parts added to the Arcade) | budget audit (`arcade_parts parts = 2157 (max 1900) OVER BUDGET`) | yes, Phase 2 |
| L3 | unreachable seat (a wall enclosure around one seat) | reachability audit (`1 of 89 unreachable: Checkers_2.Seat1`) | yes, Phase 2 |
| L3 | add an unlisted console error and warning | console budget (`2 unlisted`) | yes, Phase 2 |
| L3 | a cut-off warning after the cutover | console budget and `regulars_no_cutoff` | yes, Phase 2 |
| L2 | a venue of another layout makes the crowd wait, with no warning | `regulars.scenario` | yes |
| L3 | 24 walkers, aisle graph whole, spots for every game, parts, prompts, looks, tiers and keep-out | `regulars`, `regulars_stats`, `regulars_parts`, `regulars_prompts`, `regulars_looks`, `regulars_tiers`, `regulars_far_moves`, `regulars_keepout` | yes, arcade-life-crowd |
| L3 | the same faults at the logic level, on fake trees | `tests/specs/rbxtest_studio.spec.luau`, "mutations: every injected fault is caught by its audit" | yes, always in `check.sh` |
| L5 | delay a cutscene beat past the spread limit | beacon spread check | no |
