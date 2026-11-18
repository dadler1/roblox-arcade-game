---
name: playtest-rig
description: Board Game Hangout's playtest rig (R-0054). Records motion at about 15 frames a second (shimmer, reveals, doors, toasts), runs the L5 multi-player layer (2 to 4 fake players plus one real Studio client) and plays whole loops with a bot over several seeds, filing one report with screenshot paths. Use when a card changes something that moves, when a verifier needs UI or motion evidence, for a hands-off playtest, and to find stuck states, empty panels and off-centre elements across seeds.
---

# Playtest rig

The command is `python scripts/rig/run.py`; this file is the order of the calls. Read `scripts/rig/README.md` (files and hard rules) and `docs/studio-gotchas.md` first. **No computer-use tool, ever** (Daniel games on the same machine): only the Studio MCP and scripts. Studio sits on his second monitor at BelowNormal; each stretch is at most 5 minutes.

## Choose the suite

| Suite | Use it for | Studio time |
| --- | --- | --- |
| `motion` | a card that changes an entrance, reveal, door, toast, shimmer or camera move: the strip and the sheet are the evidence for the `ui-reviewer` row RM | about 1 minute |
| `l5` | server state with players: the fakes run in Lune (2 to 4 players: join, sit, match, results, leave, tournament), then one real client in Studio (remotes reach the client, a real seat, the tournament, the console) | about 1.5 minutes |
| `bot` | a hands-off loop over seeds: walk (teleport), sit, play, spin, goals, gift, menus, a battle on even seeds; findings with screenshots | about 45 s a seed, 70 s with a battle: seeds 1 to 5 fit one stretch of about 4 minutes |
| `all` | the three, each its own stretch (`finish`, pause, `start` the next) | |

## Every stretch

1. `python scripts/rig/run.py start <suite> [--seeds 1-5] [--beat name]`: waits for the Studio lock (`--wait 600`, one blocking call), starts the receiver, sets BelowNormal and prints the calls. `list_roblox_studios` first for the `studio_id`; if a play is running that you did not start, stop and ask the PO.
2. Edit `execute_luau`: `loadstring(HttpService:GetAsync("http://127.0.0.1:34891/rig/sync-check.luau", true))()` must say `0 differ`. If it names scripts, put them right with `HttpService:GetAsync("http://127.0.0.1:34891/src/<path under src>", true)` into each script's `Source` (the receiver serves `/src/...`; `push-scripts.py`'s own port is not on the HTTP allowlist), then check again. Rojo being down is normal; say in the report which scripts you pushed.
3. Edit `execute_luau`: `.../rig/install.luau` (puts the kit and the rig adapters in `ReplicatedStorage.RbxtestKit`). `start_stop_play` `is_start` true. `python scripts/rig/run.py tick`.
4. The suite's calls (below). 5. `start_stop_play` false; Edit `install.luau` with `local MODE = "remove"` (the answer says `kit removed`).
6. Save each phase answer (Write tool, scratchpad) and `python scripts/rig/run.py ingest <file>`; then `python scripts/rig/run.py finish --calls <n> [--fakes "<the lune result line>"]`: it writes `reports/<date>/<run>/report.md` (one page), `bot-report.md` and `.json`, copies the screenshots and releases the lock. Say in your report which of the 5 minutes it used.
7. **Open every PNG** (Read tool) and write what you see. A finding is a lead; the picture decides.

## The calls per suite

Phase call: `return require(game.ReplicatedStorage.RbxtestKit.rig_common:Clone()).run("<suite>", "<phase>", "<run id>", <options>)`. The run id comes from `start`.

- **motion.** Server: put the game in the beat's state (a dev command through `game.ServerStorage.DevCommands:Invoke`). Client: paste `scripts/studio/motion.luau` with `MODE = "start"`, `BEAT`, `DURATION` (the beat's length plus 2 s, at most 10); in the same message the call that starts the beat; take no `screen_capture`. Client: `MODE = "read"` and keep the header line. Then `python scripts/rig/motion-collect.py <run> <beat> "<header>"` and `node scripts/studio/motion-sheet.mjs reports/<date>/<run>/motion/<beat> reports/<date>/<run>/<beat> --title "<beat>"`. Open the strip and the sheet; quote the fps; say what the strip cannot prove.
- **l5.** Before the stretch: `lune run tests/run rig_l5` (163 checks). In Studio: Server `("l5","l5_join")`, Client `("l5","l5_listen")`, Server `l5_sit` then `l5_leave`, Client `l5_results`, Server `("rehearsal","tournament_start")` then `("rehearsal","tournament_wait")` (ask again while it says to), Server `l5_console`, Client `l5_console_client`.
- **bot.** Server `("bot","bot_open")`; Client `("bot","bot_start", run, { seeds = { 1, 2, 3, 4, 5 } })` (returns at once, the seeds run in a thread); Client `("bot","bot_read", run, { wait = 58 })` until it says `DONE`; Server `bot_console`. The bot is a Client thread: take no `screen_capture` meanwhile. Its dev calls go through `ReplicatedStorage.RbxtestRig`, created by `bot_open` (a playtest-only instance, not game code).

## What the rig does not do (say it in the report)

- Only one real client: the Studio MCP cannot start the Test tab's local server with 2 to 4 players (`docs/studio-gotchas.md`); more players are the fakes.
- The bot does not press the real Sit prompt, click Goals or Gift, play arcade games for real (its inputs are noise) or walk; it teleports and uses the real remotes (`LeaveSeat`, `SpinWheel`, `ArcadeInput`, `QuestRequest`, `GiftClaim`) and the real Menus (`DevOpenMenu`).
- Motion: nothing under about 0.07 s, feel, sound. 15 frames a second is measured, not promised: read the header of the strip.
- A clean report is not "verified": only the verifier lane sets `verified`, with this report as evidence.

## Hazards

- The playtest datamodels cannot use HTTP (the Assistant HTTP permissions are not configured there); parts travel in the phase answers. Do not try to get round it (`rbx-permissions` skill): ask Daniel to allow `127.0.0.1:34891` for playtests if you want the answers filed by themselves.
- Never `require` server modules or `Shared.Net` from `execute_luau`; the rig talks to the game through `ServerStorage.DevCommands` only.
- Never save the place with the kit installed. Never set a `RobloxPlayerBeta` process's priority (it may be Daniel's game).
- A hit on the 5-minute limit: stop play, remove the kit, `finish`, and say so; do not extend.
