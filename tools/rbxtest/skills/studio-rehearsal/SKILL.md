---
name: studio-rehearsal
description: Run a game's scripted Studio rehearsal (the rbxtest L3 run) from a playtest and write its report. Generic procedure; the game's own steps and hooks are in its adapter (tests/adapters/rehearsal.luau) and project skill.
---

# Studio rehearsal (generic procedure)

One repeatable run replaces a hand-driven rehearsal: a playtest performs the world change under test on the playtest copy only, runs a battery of audits, and ends with a machine-readable pass/fail table. Studio cannot write files and scripts cannot call the MCP, so the run is a Luau script executed through `execute_luau`, one **phase** per call, and every phase posts its rows to a localhost receiver that files them under `reports/<date>/<run>/`.

## What the kit provides

- `tools/rbxtest/python/report-receiver.py`: serves the kit (`/kit/<name>.luau`) and the game's adapter (`/adapter/<name>`) to Studio, answers `/sync` (hashes of the repo's scripts), files each phase (`POST /report`), and merges them (`/report/summary?run=`).
- `tools/rbxtest/studio/bootstrap.luau`: the one-line loader every phase call uses.
- `rehearsal_core.luau` (the phase runner) and the audits: `audit`, `contract`, `budgets`, `nav`, `console`, `assets`, `perf`.
- The game supplies `tests/adapters/`: `rehearsal.luau` (its phases), `contract.json`, `budgets.json`, `console-allowlist.json`, and a Studio-only audit hook in its dev commands.

## Steps

1. **Take the Studio lock.** `python scripts/studio/studio-lock.py acquire <owner> "<purpose>"`; exit 1 means someone else is in Studio: wait and retry, never override. Release it when done.
2. **Studio and the sync.** `list_roblox_studios` for the `studio_id` (a restart gives a new one). Check that Rojo runs and that Studio holds the repo's code: the `prepare` phase does the comparison (`/sync`); if it reports differing scripts, fix the sync (Rojo, or the game's push script) and run `prepare` again. A playtest copies the Edit scripts when it starts.
3. **Start the receiver** in the background: `python tools/rbxtest/python/report-receiver.py`, and check `curl http://127.0.0.1:34891/ping`.
4. **Run the phases.** Each call is, in the datamodel the phase names (`datamodel_type`). In Edit:
   `return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34891/kit/bootstrap.luau", true))()("<phase>", "<run>")`
   In a playtest (`loadstring` is off; the first Edit phase installed the kit as ModuleScripts in `ReplicatedStorage.RbxtestKit`):
   `return require(game.ReplicatedStorage.RbxtestKit.bootstrap:Clone())("<phase>", "<run>")`
   The first phase (`prepare`, in Edit) is called with run `"new"` and answers with the run id; pass that id to every later call. The answer is a few lines: `ok` or `FAIL`, the id and a short detail. Edit is unavailable while playing, so the Edit phases bracket the playtest: start play with `start_stop_play`, run the Server and Client phases, stop play, run the closing Edit phases.
5. **Restore the Edit place.** The closing Edit phase puts back whatever the first one changed and compares the place with its starting fingerprint. A fail there means the place is not as it started: fix it by hand before anything else.
6. **Stop the receiver, release the lock.**
7. **Write the report** from `reports/<date>/<run>/report.json` (and its Markdown table, printed by the finish phase): one row per audit with the numbers, the failures first, what was simulated, and what could not be automated. Use `templates/report.md`.

## Hazards

- **Phases never require game modules from the plugin context.** Requiring a module that creates the game's remotes re-creates them and every later remote call hangs until the playtest restarts. Phases reach the game only through its dev hook (a BindableFunction its own scripts serve) or through plain instance reads.
- **Edit is unavailable while playing,** and play is unavailable from Edit: phases refuse to run in the wrong datamodel.
- **`execute_luau` returns only its first return value,** and attributes set on a client are not visible on the server.
- **One Studio user at a time,** across sessions and agents: take the lock before the first Studio call.
- **A hidden or minimised Studio window draws nothing:** screenshots come back blank and frame times are not meaningful.
- **A Studio restart gives a new `studio_id`** and ends any `rojo serve`.
- **The playtest copy is discarded** when play stops: nothing the run does to the world is saved. Only the Edit phases change the place, and only to restore it.

## Mutation sanity

An audit is trusted only after an injected fault makes it fail. In a playtest, change the world in the Server datamodel (remove a tag, add a wall, print an error, add parts past a budget), rerun the audit phase and check that it fails, then stop the playtest: the change vanishes with it.
