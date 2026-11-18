# rbxtest: a testing kit for Roblox games

The reusable half of the testing framework. It holds the test helpers, fakes, Studio audits, report templates and agent procedures that any Roblox game repo can use. The game-specific half (the runner mapping, contracts, budgets and scenarios) lives in the game's own `tests/` folder. `docs/testing.md` in the game repo explains the layers and how to run them.

## Rule: no game names in this folder

Nothing under `tools/rbxtest/` may name the game it was written in: no station types, game titles, character or venue names. Use generic words (station, match, entrant, tag, contract). `tests/specs/rbxtest_kit.spec.luau` enforces it by searching every file here for the words below and failing if one appears anywhere except inside this list. A new game replaces the list in the spec with its own identifiers.

<!-- forbidden-words:start -->
Forbidden words (case-sensitive): Mog, Arcade, Snake, Tournament, Regular, Hangout, Snack, Bagel
<!-- forbidden-words:end -->

## Layout

Directories are added by phase; `lune/` (Phase 1), `studio/`, `python/` and `skills/` (Phase 2) and `templates/` exist so far, with `.luaurc` and `typedefs/` for the type checker.

```
tools/rbxtest/
  lune/       the L2 server-integration kit (Phase 1)
    scheduler.luau        virtual clock: task.*, os.clock, os.time, GetServerTimeNow
    scenario.luau         the scenario DSL: a fake server world and scripted players
    fuzz.luau             malformed-argument generators and the remote fuzz runner
    asserts.luau          pattern matching, snapshots and diffs for scenarios
    gridworld.luau        box obstacles answering workspace Raycast / Blockcast
    fakes/                signal, instance, net, player, datastore, marketplace,
                          collection, runservice, services
  studio/     the L3 kit, run in Studio through execute_luau (Phase 2)
    bootstrap.luau        the loader: a phase per call, in Edit by loadstring, in a playtest by require
    rehearsal_core.luau   the phase runner: datamodel check, rows, one JSON part per phase
    audit.luau            result rows { id, ok, detail, numbers }, JSON-safe shaping, summary
    contract.luau         a world against a contract file: names, tags, counts by attribute
    budgets.luau          parts, lights, GUIs and an estimate of triangles per root against a budgets file
    nav.luau              reachability with PathfindingService, with ring points for targets inside props
    console.luau          the log against an allowlist with reasons and phases; line extraction
    assets.luau           asset ids in a tree and ContentProvider:PreloadAsync over them
    perf.luau             frame times, instances and memory at named camera positions
    overlap.luau          the UI overlap audit: unintended overlaps, clipped and off-screen elements, text fit; a collector for a live ScreenGui
    uicheck.luau          the automatic UI style checks: tap size, text size, contrast, default look, fonts, palette, unlabelled buttons
    (ui_driver, beacons: Phases 3 and 4)
  python/     report-receiver.py (Phase 2; studio-lock.py stays in the game's scripts/studio for now)
  templates/  test-plan.md, report.md, contract.schema.json
  skills/     studio-rehearsal/SKILL.md                            (Phase 2)
  typedefs/   analysis-only stubs for the Lune built-ins the kit requires
```

The game's adapter, which a new game writes itself:

```
tests/
  run.luau, lib/       the runner and loader mapping
  specs/               unit and data specs (layer L1)
  scenarios/           server-integration scenarios (layer L2)
  adapters/            contract.json, budgets.json, rehearsal.luau, fixtures/
                       rig_common.luau, rig_l5.luau, rig_bot.luau (the playtest rig's adapters, scripts/rig/README.md)
```

Only `tools/rbxtest/` is copied to a new game. Existing tools move into it one at a time, never in a big bang, so the commit checks stay green throughout.

## The Lune kit (L2)

Everything here runs under Lune with no engine. A game's runner installs a "world" into its module loader; the game's own server modules then run unchanged against the fakes.

- **What the game's side must provide.** A loader with `install(world)`, `uninstall()`, `containers()`, `require(path)` and a `Random` (see `tests/lib/loader.luau`), and a test object `t` with `t.loader`, `t.load`, `t.Random` and `t.test` (see `tests/lib/testkit.luau`). The world is `{ services = {name -> object}, game = {field -> value}, env = {global -> value} }`.
- **Scenario DSL.** `scenario(t, name, [options,] fn)` builds a world (virtual clock, instance tree, remotes, players, data store, marketplace, collection service, run service, workspace), installs it, runs `fn(w)` inside `t.test`, fails the test if a scheduler thread raised an error nobody claimed, and tears the world down. The full list of `w` methods is in the header of `lune/scenario.luau`.
- **Fakes.** Each file in `lune/fakes/` starts with a list of its known differences from the engine. Those lists are the input to the fidelity checks: a difference that can hide a real bug should be covered by a real-engine check (L3).
- **Fuzz.** `Fuzz.fuzzRemotes(w, remoteNames, options)` fires malformed arguments at every remote and reports errors, state changes and per-player call counts; `Fuzz.burst` spams one call and counts its effect.
- **Scheduler rules.** Time moves only when a scenario calls `w:advance(seconds)` (or a helper that waits). A function that yields must run in a scheduler thread (`w:call(fn)` does that). A busy loop that waits for the clock hangs, and the loop guard turns a runaway timer chain into an error.
- **Tested by** `tests/specs/rbxtest_lune.spec.luau` (the scheduler, instance tree, signals, remotes, players, data store, marketplace, collection, run service, fuzz and asserts) and kept honest by the mutation list in the game's `tests/mutation/`.

To use the kit in a new game: copy `tools/rbxtest/`, give the game's loader `install`/`uninstall`/`containers`, write a small adapter (service start order, builders for the world objects the services look for) and add scenarios. `docs/testing.md` has the checklist.

## The Studio kit (L3)

A scripted rehearsal runs from a Studio playtest through `execute_luau`, one **phase** per call; each phase posts its result rows to a localhost receiver. The kit is generic, the game supplies an adapter.

- **Receiver.** `python tools/rbxtest/python/report-receiver.py` listens on 127.0.0.1:34891 and serves `/kit/<name>.luau` and `/adapter/<name>` to Studio, `/sync` (hashes of the repo's scripts, to prove Studio holds the same code), `/src/<script>`, files each phase (`POST /report?run=&part=`) under `reports/<date>/<run>/` and merges a run (`/report/summary?run=`). It also holds the venue backup routes the game's older scripts use.
- **Loading.** In Edit the bootstrap is fetched and compiled with `loadstring`; the first phase (`prepare`, the adapter's) calls `rt.installKit()`, which puts the kit and the adapter into `ReplicatedStorage.RbxtestKit` as ModuleScripts, because `loadstring` is off in a playtest. In a playtest the bootstrap is `require`d from that folder (cloned, so each call is fresh). HTTP works in Edit and on the server only; a client phase files its part through `ReplicatedStorage.RbxtestRelay`, a RemoteEvent that `rt.openRelay()` creates in the first server phase. `rt.removeKit()` takes the kit away again; the adapter's closing phase checks the place is as it started. The phase `refresh` installs the kit again during a playtest, to fix an adapter without restarting.
- **Phases.** The adapter returns `{ phases = { [id] = { datamodel = "Edit" | "Server" | "Client", run = function(ctx) end, report = false? } } }`. `rehearsal_core.run` checks the datamodel, gives `ctx` (`check`, `add`, `use`, `waitFor`, `adapterJson`, `state`, `note`, `rt`), catches errors as a failed row, posts the part and answers with a few lines. The full list of `rt` members is in the header of `rehearsal_core.luau`.
- **Audits.** Each module builds rows `{ id, ok, detail, numbers }` and takes the engine through an `env` argument, so the pure parts run under Lune: `tests/specs/rbxtest_studio.spec.luau` covers them on fake trees and fake services, including the injected faults. The contract, budgets and console allowlist are JSON in the game's `tests/adapters/`; `templates/contract.schema.json` describes the contract.
- **UI audit.** `overlap.luau` and `uicheck.luau` are pure modules: `Overlap.collect(root)` reads rects from a live ScreenGui (AbsolutePosition, AbsoluteSize, Visible, transparency, TextBounds, ZIndex, the `IntendedOverlap` attribute), `Overlap.find` reports unintended overlaps between visible elements that are not ancestor and descendant (an intended one is listed apart), clipped and off-screen elements and text overflow, and `UICheck.check` takes the same rects and a token list from the game (`tests/adapters/ui-tokens.json`). The game's script `scripts/studio/overlap-audit.luau` runs them from `execute_luau` in the Client datamodel. Tested by `tests/specs/overlap.spec.luau` and `tests/specs/uicheck.spec.luau`.
- **Tested by** `tests/specs/rbxtest_studio.spec.luau` and, for the game's files, `tests/specs/adapters.spec.luau`.
- **Procedure** for an agent: `skills/studio-rehearsal/SKILL.md`.

## Templates

- `templates/test-plan.md`: the table pasted into a card pack as its `## Test plan`.
- `templates/report.md`: the format of a run report, whether it comes from a Lune run, a Studio rehearsal or a device pass.
