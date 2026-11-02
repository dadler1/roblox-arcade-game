# rbxtest: a testing kit for Roblox games

The reusable half of the testing framework. It holds the test helpers, fakes, Studio audits, report templates and agent procedures that any Roblox game repo can use. The game-specific half (the runner mapping, contracts, budgets and scenarios) lives in the game's own `tests/` folder. `docs/testing.md` in the game repo explains the layers and how to run them.

## Rule: no game names in this folder

Nothing under `tools/rbxtest/` may name the game it was written in: no station types, game titles, character or venue names. Use generic words (station, match, entrant, tag, contract). `tests/specs/rbxtest_kit.spec.luau` enforces it by searching every file here for the words below and failing if one appears anywhere except inside this list. A new game replaces the list in the spec with its own identifiers.

<!-- forbidden-words:start -->
Forbidden words (case-sensitive): Mog, Arcade, Snake, Tournament, Regular, Hangout, Snack, Bagel
<!-- forbidden-words:end -->

## Layout

Directories are added by phase; only `templates/` and this README exist after Phase 0.

```
tools/rbxtest/
  lune/       scheduler, fakes/, scenario DSL, fuzz, asserts       (Phase 1)
  studio/     audit, contract, nav, budgets, console, perf,
              ui_driver, beacons, rehearsal_core                   (Phases 2 to 4)
  python/     studio-lock.py, report-receiver.py                   (Phase 2)
  templates/  test-plan.md, report.md, contract.schema.json
  skills/     studio-rehearsal/SKILL.md                            (Phase 2)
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

## Templates

- `templates/test-plan.md`: the table pasted into a card pack as its `## Test plan`.
- `templates/report.md`: the format of a run report, whether it comes from a Lune run, a Studio rehearsal or a device pass.
