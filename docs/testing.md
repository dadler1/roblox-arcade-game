# Testing

How this game is tested, layer by layer, and how to add a test. The plan behind it is the "rbxtest" testing framework: a reusable kit in `tools/rbxtest/` (no game names inside) plus this game's adapter in `tests/`. Only Phase 0 exists so far; rows marked **not yet** arrive with later phases.

## Principles

1. **Test at the cheapest layer that can see the bug.** Pure logic in Lune; server wiring in Lune with fakes; engine facts in one scripted Studio run; people-only things in a short runbook.
2. **A test names the risk it covers.** Every test belongs to a layer, a tag and (for cards) an acceptance criterion. A card's required layers follow its Lane and Risk.
3. **Games are built to be testable** (the testability rules below).
4. **Tests of tests.** A framework check is only trusted after a deliberately injected bug makes it fail (mutation sanity).
5. **Evidence, not narration.** Every Studio run returns a machine-readable result and writes a report with numbers; screenshots are supporting evidence only.

## Layers

| Layer | Where it runs | Catches | Exists today? |
|---|---|---|---|
| L0 Static | `scripts/check.sh` | type, lint, format (now also over `tests/`) | yes |
| L1 Unit / data | Lune | rules, sim, layout, UI math, economy | yes (`t` API upgraded in Phase 0) |
| L2 Server integration | Lune + fakes | remote validation, services, persistence, receipts, timers, tournaments | **not yet** (Phase 1) |
| L3 World and boot audit | Studio playtest, one scripted run | tags/names contract, reachability, budgets, console errors, services picking up the world | manual snippets only (`scripts/studio/`) |
| L4 Player simulation and devices | Studio playtest (UI driver) | real UI flows, first-session timings, device matrix, FPS/memory | partly (`scripts/studio/measure-ui.luau`) |
| L5 Multi-client | Studio Test tab, semi-manual | shared-state timing, spectators, joins/leaves | **not yet** |
| L6 Release smoke | checklist, mostly manual | live-only items (publish, second account) | `docs/launch-checklist.md` ST-0 to ST-15 |

## How to run each layer today

| Layer | Command |
|---|---|
| L0 | `scripts/check.sh` (add `--fix` to format first, `--summary` for a short result). Needs `~/.rokit/bin` on PATH. |
| L1 | `lune run tests/run` (all). Filters, which combine: a file-name word (`snake`), `--tag <name>`, `--layer <L1\|L2>`, `--seed <N>`, `--budget <seconds>`. |
| L2 | not yet |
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
- [ ] Write the first scenarios (L2).
- [ ] Run the identifier grep (`tests/specs/rbxtest_kit.spec.luau`) with the new game's names.
- [ ] Dry-run the kit on a throwaway toy module.

## Mutation sanity

TODO. Each layer's checks are trusted only after a deliberately injected bug makes them fail. Record the list here as the layers land:

| Layer | Injected bug | Expected failing check | Verified |
|---|---|---|---|
| L1 | a `forSeeds` body that fails on one seed | `tests/specs/testkit.spec.luau` (failing-seed report) | yes, Phase 0 |
| L2 | drop receipt idempotency | scenario 1 (receipts) | no |
| L3 | remove the `GameStation` tag at cutover | contract audit | no |
| L3 | exceed a part budget | budget audit | no |
| L3 | unreachable seat | reachability audit | no |
| L3 | add an unlisted console error | console budget | no |
| L5 | delay a cutscene beat past the spread limit | beacon spread check | no |
