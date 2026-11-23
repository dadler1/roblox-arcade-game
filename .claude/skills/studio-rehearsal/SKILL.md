---
name: studio-rehearsal
description: Board Game Hangout's scripted Studio rehearsal (rbxtest L3). One run on the post-cutover place (it does not re-run the cutover) runs the audits (stations, seats, wheel, contract, budgets, reachability, assets, zone grade, regulars, first hint, a casual mog, a tournament to its champion, the console) and files a pass/fail table. Use before a venue stage, at the VR9 cutover, and for any card that touches the venue, stations, the wheel, the regulars or the mog arena.
---

# Studio rehearsal (this game)

The generic procedure is `tools/rbxtest/skills/studio-rehearsal/SKILL.md`; this file is the game's exact sequence. The code is `tests/adapters/rehearsal.luau`; it never requires a server module (requiring `Shared.Net` from the plugin context re-creates the Remotes), it talks to the game through `game.ServerStorage.DevCommands`.

**Baseline:** the place is already past the VR9 cutover (`Config.Venue.Layout = "redesign"`, `Workspace.Venue` at LayoutVersion 2, no `Workspace.VenueV2`, `ServerStorage.Venue_Retired` present); `prepare` fails `edit_baseline` on a pre-cutover place, and neither `prepare`, `boot` nor `restore` patches Config or re-runs the cutover.

Read the `Testing in Studio` section of `CLAUDE.md` first. The rehearsal is **four stretches**, each its own lock of at most 5 minutes with its own playtest (the single run it used to be took over 5 minutes once the mog phases got long, and a call that waits near 60 s is cut off by the call tool and files nothing). Phase ids are in `code`; the plan is `Adapter.stretches` in `tests/adapters/rehearsal.luau` and the spec `rehearsal-stretches.spec` keeps this file, the plan and the 5 minute limit in step.

## The stretches

Each stretch is: lock, receiver, `prepare`, start play, `boot`, `client_attach`, its phases, `server_console`, `client_console`, stop play, `restore`, `finish`, release the lock. The times are estimates (the last run's phase times in `docs/reviews/1118-rerun-verify/rehearsal.txt`, `prepare` and the play start booked generously because unmeasured, plus 8 s a call; the spec keeps each at 255 s or less, 45 s under the lock limit); write the real wall time of each stretch in your report so the plan can be corrected.

| Stretch | Phases between `boot` and the consoles | Calls | About |
|---|---|---|---|
| **Stretch 1: world and stations** | `world`, `client_world`, `stations` | 12 | 4.0 min |
| **Stretch 2: living venue and regulars** | `living`, `regulars_press` | 11 | 4.0 min |
| **Stretch 3: casual mog** | `mog_start`, `aura_checks`, `mog_beats`, `aura_return` | 13 | 3.9 min |
| **Stretch 4: tournament** | `tournament_start`, `tournament_wait` (twice at most) | 12 | 3.9 min |

Each stretch takes its own `prepare` with `"new"` (a new run id) and files its own `report.json`; put the four tables side by side in the report. The console rows (`console_server`, `console_client`, `regulars_no_cutoff`) are filed once per stretch, so each stretch's console is audited after its own phases (the mog stretch's after a battle, the tournament's after a tournament). `client_attach` (Client, right after `boot`) attaches the client console and prints its boundary marker, so the audit window starts with the stretch; if `client_console` has to attach it itself the row `console_client` FAILs (an empty window would pass for nothing). Run a stretch alone when a card only touches that part (a mog card runs Stretch 3).

**A call is never longer than 60 s.** The call tool gives up near 60 s and the phase then files nothing, so a phase that may take longer waits a bounded time and files a FAIL row that says why: `mog_beats` waits at most 45 s (it ends when the winner moment, the last beat, is logged), `tournament_wait` at most 50 s and `regulars_press` 50 s. When a row says "call X again", make the same call again: the receiver keeps the newest row of an id, so the retry replaces the FAIL. **`living` is cut off by design**: it runs about 62 s, over the call tool's 60 s, so its call is reported as timed out while the phase finishes in Studio. Its rows are filed through the relay even then (read `reports/<date>/<run>/living.json`, or run `finish` after a few seconds: it will not flag `living` once its part is there). If the part is not there (the playtest cannot post: HTTP not configured), `living` gave no answer: copy a FAIL row `living/missing` ("call timed out, no part filed") into the table by hand, never leave a gap, and say so in the report.

**A playtest answer carries its part (888e29).** When a Server phase cannot post (the header says `REPORT NOT SAVED`), and for every Client phase, the answer ends with one line `PART <run> <phase> <json>`. Save the whole answer to a file and run `python scripts/rig/run.py ingest <file>`: it files the part as the receiver would have, with all numbers. Long failure lines are split into continuation lines that start with `     | `; no text is cut off.

**A phase that filed no part is a FAIL row.** `finish` reads which stretch the run was from the phases it holds (any one of the stretch's own phases will do, so a timed-out first phase does not hide the stretch; the receiver's table ends with `Phases filed: ...`) and files a FAIL row for every phase of that stretch that left no part (for `mog_beats` a row `mog_beats`, with the reason: its call timed out, was never made or was not posted). A run in which no phase of any stretch filed gets one FAIL row `finish/stretch_unknown`. If a playtest cannot post its parts (HTTP not configured) and you copy the rows by hand, copy a FAIL row for every phase that gave no answer; do not leave a gap.

## Before

1. `python scripts/studio/studio-lock.py acquire <owner> --wait 600 "studio rehearsal, stretch N"` (one blocking call per stretch; release it at the end of the stretch, never a polling loop; never override someone's lock). Record the time you took it.
2. `list_roblox_studios` for the `studio_id` (place "The Mog Arcade"). Check Rojo: `tasklist | grep -i rojo`. The sync check is not optional (lesson row 2026-11-14): `prepare` compares every Studio script with the repo and stops the run on a difference, and a playtester running other checks first runs `scripts/studio/studio-hashes.luau` and `compare-hashes.py` (expect `0 differ`) and refuses a stale place. If Rojo is down, `scripts/studio/push-scripts.py` pushes changed files (see `scripts/studio/README.md`); Daniel clicks Connect again later.
3. Start the receiver in the background (Bash `run_in_background`): `python tools/rbxtest/python/report-receiver.py`. Check `curl -s http://127.0.0.1:34891/ping` answers `ok`. It serves the kit and the adapter to Studio and files the reports in `reports/<date>/<run>/` (git-ignored).

## The phases (calls)

Every call is `execute_luau`, naming the phase and the run id (`prepare` is called with `"new"` and answers with `RUN <id>`). In the **Edit** datamodel (`prepare`, `restore`, `finish`):

```lua
return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34891/kit/bootstrap.luau", true))()("PHASE", "RUN")
```

In the **Server** and **Client** datamodels of the playtest (`loadstring` is off there; `prepare` installed the kit as ModuleScripts):

```lua
return require(game.ReplicatedStorage.RbxtestKit.bootstrap:Clone())("PHASE", "RUN")
```

The phase `refresh` (Server datamodel) installs the kit from the receiver again, to pick up a fixed adapter without restarting the playtest. A client phase files its part through the server datamodel, so run `boot` first.

| # | Phase | Datamodel | What it does |
|---|---|---|---|
| 1 | `prepare` | Edit | compares every Studio script with the repo (`/sync`; a difference stops the run), snapshots the place (live Venue, Venue_Retired, folders) and requires the post-cutover baseline above; Config is not patched |
| 2 | start play | | `start_stop_play` with `is_start` true |
| 3 | `boot` | Server | waits for DevCommands and the player, checks the world is already past the cutover (`boot_postcutover`), checks the saved Prize Hall against `PrizeHallPlan` (`hall_redressed`: every planned part in place and at size; it fails when the saved hall was built by older code), prints the cutover marker, waits for the stations to register, respawns at the new spawn, rebinds the tournament (`("tournament","rebind")`), restarts the regulars (`("regulars","restart")`) |
| 3b | `client_attach` | Client | in every stretch right after `boot`: attaches the client console and prints its marker, so `console_client` audits from the stretch's start (it files `client_attached`) |
| 4 | `world` | Server | `("audit")` (stations by type, seats, wheel, pad, regulars), the contract diff, `zones_anchored` (no unanchored part under `Workspace.Venue.Zones`), budgets, reachability from the spawn to every seat, the wheel, the pad, the podium and the layout's doors and alcove ends; a fresh profile and the server's view of the first-session hint |
| 5 | `client_world` | Client | the first-session hint beacon, the wheel by tag, assets, the zone grade (the Prize Hall and the loop are both the dark look: the hall within 0.2 of the loop's brightness and warmer), the wheel spun as Basic, Epic and SuperEpic, performance at three views |
| 5b | `living` | Client | VR8's living venue after the cutover, in its own call (about 2 minutes: the client call tool times out near 60 s, so it is not part of `client_world`, and the result is filed even if the call times out: read `reports/<date>/<run>/living.json`): each graded zone's room tint at its own brightness (`zone_grades`), the attract screens (at most 6 guis, one per screen, the scene changing under 10 times a second), the arena scoreboard and ribbons showing the big screen's timer, a Memphis shape turning and the shafts and dust on in the plaza, the sound beds (at most 3 Sounds in one SoundGroup, every id loaded, none louder than 0.1), and nothing drawn 300 studs from everything |
| 5c | `regulars_press` | Server (stretch 2) | R-0021: presses E on 6 walkers spread over the crowd (named and extras): the player is put 3 studs in front of one and the function the prompt's `Triggered` calls runs (`("regulars","press",6)`, rows read with `("regulars","pressResult")`); each must start a challenge or show a refusal, never nothing. About 8 s a walker, so about 50 s: if the call says "call regulars_press again", do. It calls the prompt's handler directly (no real key, tap, pad or line-of-sight press: the casual-mog Studio step covers those). `regulars_prompts` (phase `world`) only proves the prompts are usable (on, no hold, reach, words, handler); `regulars_press` is the row that counts |
| 6 | `stations` | Server | sits at one station of each of the 10 game types and starts the solo ones |
| 7 | `mog_start` | Server | `("mog","win")` against the practice bot: a casual aura battle is played in a private ring (layout `room`), so the row also waits for the player to arrive in a ring far from the venue (docs/cards/aura-private-arena.md) |
| 7b | `aura_checks` | Server | straight after `mog_start`, the same battle, still running: `arena_empty` (nobody within 12 studs of the stage or pad marks and no stage match while no tournament runs), `standin_present` (one stand-in within 3 studs of where the player stood: anchored, nothing collidable, no scripts, a name tag), `ring_budget` (rings built: at most 70 parts and 3 lights each, 0 SurfaceGuis, none inside `Workspace.Venue`, more than 2,000 studs from the arena). Read through `("aura","state")` and `("aura","budget")` |
| 8 | `mog_beats` | Client | waits at most 45 s for the winner moment, the last beat the cutscene logs (the Final panel then waits for Done, so no `end` beat follows), and checks every beat of that battle started within 25 ms of its plan (typically 15 to 22 ms at worst: the client's server-clock estimate wanders by about 20 ms). Still running or no beat line at all is a FAIL row with the reason: **call mog_beats again** (the latest row counts) |
| 8b | `aura_return` | Server | after the battle: `mog_return` (the player is back within 4 studs of where they stood and on the floor 2 s later, no stand-in left, no ring held) |
| 9 | `tournament_start` | Server | `("tournament","auto")`: sign-up, bracket (asks again until the bracket stands: the player is busy through the casual mog's 8 s rematch window and cannot join) |
| 10 | `tournament_wait` | Server | waits up to 50 s for the champion (a tournament takes 25 to 55 s); if it says "call tournament_wait again", do. Make this its own call, not one call with `tournament_start`: that once timed out |
| 11 | `server_console`, `client_console` | Server, Client | the console budget against `tests/adapters/console-allowlist.json`; the client's console is attached (and its boundary marker printed) by the first client phase of the stretch |
| 12 | stop play | | `start_stop_play` with `is_start` false |
| 13 | `restore` | Edit | compares the place and Config's `Layout` with the snapshot (nothing was patched, so nothing is put back) |
| 14 | `finish` | Edit | the receiver merges the run; files a FAIL row for each phase of the stretch that left no part (see above); the answer is the PASS/FAIL line and every failing row |

Notes on a failing run:
- `prepare` fails on `sync` when Rojo has not synced: fix that first. Do not run the Server phases on stale scripts.
- A phase that raised shows `FAIL <phase>/error` with the error; the other rows of that phase are still filed.
- The console audit fails on any error or warning that is not on the allowlist. Add to the allowlist only with a reason (the spec `adapters.spec` insists), never to silence something new.
- `mog_beats` fails "still running" or "no beat line": the first is a battle slower than 45 s (call it again), the second means the client log holds no `[MogCutscene]` line (check `mog_start` passed and that this is the stretch's own playtest). Offsets over 25 ms are a real timing finding, not a harness fault.
- If the run is abandoned half way, still stop play and run `restore`: Config must still read `Layout = "redesign"`, and `restore` checks the place.

## Motion beats

The rehearsal proves the numbers of a beat (`mog_beats`: every beat within 25 ms of its plan), not what the player sees. For a card that changes an entrance, a camera move, a bounce, a toast or a door, add the filmstrip in its own stretch after the rehearsal (`docs/testing.md`, "Filmstrips"; `scripts/studio/filmstrip.luau` plus `scripts/studio/filmstrip-sheet.mjs`), attach the sheet and the trace to the rehearsal report, and list what the strip suggests but cannot prove under "not tested". The filmstrip never replaces a row of this table, and it needs its own playtest: do not run it between phases.

## What is simulated

- The place is already cut over; the rehearsal does not run the cutover again (DevCommands `("cutover")` still exists for a pre-cutover copy but the rehearsal refuses that place). Nothing is saved.
- The tournament is real except that the player's own picks are made by the server through `MogService.devPick`, the handler a client pick reaches. The regulars pick for themselves, the cutscenes, results and Flex awards are the real ones.
- Seats are taken through `StationService`, the wheel is spun through the same remote as the client; nobody clicks a button.

## After

1. Write `docs/reviews/<slug>-rehearsal.md` from the stretches' `reports/<date>/<run>/report.json` files using `tools/rbxtest/templates/report.md`: the table (id, result, numbers), the failures with what to do, what was simulated, what was not tested, the wall time and the number of tool calls of each stretch.
2. Stop the receiver (by PID), make sure Studio is back in Edit with no device simulator set (`StopSimulationAsync()` if you used it) and `python scripts/studio/studio-lock.py release <owner>`; say in the report when you took and released the lock.

## Hazards

- Never `require` server modules from `execute_luau` (the Remotes hazard above); use DevCommands.
- Edit is unavailable while playing: `prepare` and `restore` bracket the playtest.
- One Studio user at a time, across sessions and agents.
- Studio draws nothing when its window is minimised or hidden: perf numbers and screenshots are then useless.
- A Studio restart gives a new `studio_id` and ends `rojo serve`.
- Playtests use the test data store (`PlayerData_studio`); the run resets the test profile and grants tickets there, never in the live save.
