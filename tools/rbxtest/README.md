# rbxtest: a testing kit for Roblox games

The reusable half of the testing framework. It holds the test helpers, fakes, Studio audits, report templates and agent procedures that any Roblox game repo can use. The game-specific half (the runner mapping, contracts, budgets and scenarios) lives in the game's own `tests/` folder. `docs/testing.md` in the game repo explains the layers and how to run them.

## Rule: no game names in this folder

Nothing under `tools/rbxtest/` may name the game it was written in: no station types, game titles, character or venue names. Use generic words (station, match, entrant, tag, contract). `tests/specs/rbxtest_kit.spec.luau` enforces it by searching every file here for the words below and failing if one appears anywhere except inside this list. A new game replaces the list in the spec with its own identifiers.

<!-- forbidden-words:start -->
Forbidden words (case-sensitive): Mog, Arcade, Snake, Tournament, Regular, Hangout, Snack, Bagel
<!-- forbidden-words:end -->

## Layout

Directories are added by phase; `lune/` (Phase 1) and `templates/` exist so far, with `.luaurc` and `typedefs/` for the type checker.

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
  studio/     audit, contract, nav, budgets, console, perf,
              ui_driver, beacons, rehearsal_core                   (Phases 2 to 4)
  python/     studio-lock.py, report-receiver.py                   (Phase 2)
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

## Templates

- `templates/test-plan.md`: the table pasted into a card pack as its `## Test plan`.
- `templates/report.md`: the format of a run report, whether it comes from a Lune run, a Studio rehearsal or a device pass.
