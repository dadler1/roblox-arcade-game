# The playtest rig (R-0054)

Tooling so a Claude session can playtest the game in Studio hands-off, in short stretches, while Daniel plays on the same machine. Pack: `docs/cards/playtest-rig.md`; procedure: `.claude/skills/playtest-rig/SKILL.md`; layers: `docs/testing.md` ("Motion capture", "L5 and the playtest rig").

| File | What it is |
| --- | --- |
| `run.py` | the runner: `start <motion\|l5\|bot\|all>` (takes the Studio lock, starts the receiver, sets Studio to BelowNormal, prints the calls of the stretch), `tick` (elapsed time of the 5-minute stretch, priority again), `ingest <file>` (files the parts of saved phase answers: the playtest datamodels cannot use HTTP here), `finish [--calls N] [--fakes "<line>"]` (merges the report, copies the bot's screenshots, writes `report.md`, stops the receiver it started, releases the lock), `rebuild <run>`, `status`, `--selftest` |
| `priority.ps1` | Studio processes to BelowNormal and the read-back (`-Reset` puts them to Normal). Studio only: a `RobloxPlayerBeta` process is a game Daniel may be playing and is never touched |
| `sync-check.luau` | the sync check in one Edit call (`0 differ (N scripts)`, or the scripts that differ) against the receiver's `/sync` |
| `install.luau` | Edit datamodel: puts the kit and the rig adapters (`tests/adapters/rig_common`, `rig_l5`, `rig_bot`) into `ReplicatedStorage.RbxtestKit`; MODE `remove` takes them out (never save the place with the kit in it) |
| `motion-collect.py` | copies a motion recording's frames from Studio's capture folder (`scripts/studio/motion.luau`, `docs/testing.md` "Motion capture") |

Everything the rig needs from the game is in `src/server/DevCommands.luau` (the existing Studio-gated hooks plus the read-only `botstate`); nothing is added to `src/` otherwise and no remote or service is new. `tests/specs/devcommands_gate.spec.luau` proves every command refuses outside Studio.

## One stretch, in order

`python scripts/rig/run.py start <suite>` prints the exact calls. In short: sync check (Edit), `install.luau` (Edit), start play, the suite's phases, stop play, `install.luau` with MODE `remove`, `python scripts/rig/run.py finish`. A phase call is

```lua
return require(game.ReplicatedStorage.RbxtestKit.rig_common:Clone()).run("<bot|l5|rehearsal>", "<phase>", "<run id>", <options table or nil>)
```

in the Server or Client datamodel the phase names. The answer is a few readable lines and, last, `PART <run> <part> <json>` lines. Save the answers with the Write tool and `run.py ingest <file>` files them (the receiver cannot be reached from a playtest datamodel in this Studio setup: "Assistant HTTP permissions are not configured"). Only the Edit datamodel may call the receiver.

## Hard rules

- At most 5 minutes of Studio per stretch (`run.py tick` and `finish` print the clock), the Studio lock for the whole stretch.
- No computer-use input: nothing here moves the mouse, presses a key or focuses a window. No `screen_capture` while a motion recording or the bot runs (the collector refuses a recording another capture broke).
- Never stop a play someone else started; `list_roblox_studios` first. Studio is not saved: the kit is removed before the stretch ends.
- OPEN every PNG a run produces and say what you see (`docs/workflow.md`, "Look before you present").
