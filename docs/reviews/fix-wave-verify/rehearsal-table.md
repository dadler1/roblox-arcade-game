# Scripted rehearsal on the post-cutover place (pack fix-rehearsal-adapter-post-cutover), 2026-11-16/17

Run ids 2026-11-17-034855 (full run) and 2026-11-17-035452 (rerun of `living` and `mog_beats`), owner `verifier-fix-wave`, Studio id 1dde1cd8-56cd-4fb9-99bf-94eda29c9716, code = main at bad574d (sync: repo=265 studio=265 differ=0 in `prepare`, again in `restore`). Receiver PID 34928, stopped afterwards. Lock taken and released per stretch (three stretches: sync + checks 1 and 2, checks 3, this run; the first stretch ran past 5 minutes because the playtest broke once, see `studio-results.md`). Wall clock of the full run: 340 s by the receiver; about 34 tool calls in total because the Server and Client playtest datamodels could not file their reports.

**How the table was made.** In the playtest the Server datamodel answered `REPORT NOT SAVED: Assistant HTTP permissions are not configured` for every phase, so only `prepare` and `restore` reached the receiver (`finish`: "PASS: 8 checks, 8 passed" counts those two phases only). The rows below are copied from each phase's call result.

| Phase | Row | Result | Numbers |
| --- | --- | --- | --- |
| prepare (Edit) | sync, edit_baseline, edit_no_leftovers, config_patched, kit_installed | pass (5/5) | Venue 7462:1818662556, VenueV2 absent, Venue_Retired 1847:173805308, Layout redesign: the adapter accepts the post-cutover baseline (the fix works) |
| boot (Server) | boot_hook, boot_player, boot_postcutover, stations_register, respawn_at_spawn, tournament_rebind, regulars_restart | pass (7/7) | 59 stations, 87 of 87 seats, 24 regulars; spawned 3.8 studs from Lobby/Spawn |
| world (Server) | stations_by_type, seats_registered, wheel, pad, regulars, regulars_stats, regulars_parts, regulars_prompts, regulars_looks, regulars_far_moves, regulars_tiers, regulars_facing, regulars_collide, regulars_keepout, audit_problems, contract, reachability, hint_server | pass (18) | 59 stations (contract 59), 99 of 99 targets reachable, 412 regular parts (budget 480) |
| world (Server) | **budgets** | **FAIL** | the visible part of the answer (the line is cut off at about 300 characters): `Arcade/PadInsets` root is missing; `streamed_spawn_r96` meshTriangles 38,422 against baseline 32,442 (max 250,000); `showlounge_parts` 205 against baseline 157 (max 380); more rows were cut off. See "Findings" |
| client_world (Client) | hint_client, wheel_client, assets, zone_grade, wheel_Basic, wheel_Epic, wheel_SuperEpic, perf | pass (8/8) | 352 assets all loaded; Prize Hall 1.40 vs loop 1.30 both dark; worst p95 18.0 ms (Studio at 15 fps, not a measure) |
| living (Client, rerun, 62 s) | zone_grades, attract_active, mirrors_active, ambience_active, audio_beds, living_range | pass (6/6) | 14 rooms; 6 attract guis; 10 mirror guis; audio beds at most 0.1; 0 drawn 300 studs from everything. The first run's call timed out at 60 s; the rerun was started with `task.spawn` and read afterwards |
| regulars_press (Server) | regulars_press | pass | 6 walkers pressed (4 extras), all started a challenge |
| stations (Server) | station_BasketToss ... station_Snake (10 types) | pass (10/10) | each of the 10 game types seated; the solo ones in game. There is no Fizz Float station row (no FizzFloat cabinet in the venue) |
| mog_start (Server) | mog_start | pass | casual battle vs the practice bot, layout room, in ring 1 |
| aura_checks (Server) | arena_empty, standin_present, ring_budget | pass (3/3) | 62 of 70 parts, 2 lights, 0 guis, ring 5,900 studs from the arena |
| mog_beats (Client) | **mog_beats** | **FAIL** (both runs) | 16 beats, worst 33 ms, three sweeps over 25 ms (+33, +32, +33); the row waits 90 s for a final `end` or `exit` beat that never logs: the last beat is `winner`, the Final panel (Rematch, Done) stays until Done is pressed and the cutscene's `finish` writes no beat. Studio at 15 fps (66 ms frames) makes the 25 ms tolerance unfair, but the missing `end`/`exit` beat fails the row regardless |
| aura_return (Server) | mog_return | pass | back 0.0 studs, 0 stand-ins, 0 rings held |
| tournament_start (Server) | tournament_start | pass | bracket 1/4 Semi 1 [waiting ...] |
| tournament_wait (Server) | tournament_bracket, tournament_champion, tournament_flex | pass (3/3) | 3 matches decided; champion Joystick Jo after 26 s; player placed semi, +10 Flex |
| server_console | console_server, regulars_no_cutoff | pass (2/2) | 0 errors, 1 warning on the allowlist |
| client_console | **console_client** | **FAIL** | one unlisted warning: `[Roblox][sabuiltin_Assistant...ExecuteLuauActions] The execute_luau changed camera type. Resetting from Custom back to Scriptable`. It comes from the Studio assistant's `execute_luau` wrapper being called while the cutscene camera was Scriptable (here `mog_beats` ran during the battle); it is not game output |
| restore (Edit) | config_restored, edit_place_unchanged, sync_after | pass (3/3) | Layout still redesign, place unchanged, scripts equal the repo |
| finish (Edit) | | "PASS: 8 checks" | counts only prepare + restore (the others were not filed) |

Total: 72 rows seen, 69 pass, 3 fail (budgets, mog_beats, console_client).

## Rows that still depend on the old flow
- `mog_beats`: waits for `end`/`exit` in the `[MogCutscene]` lines (`tests/adapters/rehearsal.luau`, `P.mog_beats`), written for the pre-clash battle that closed itself after an 8 s rematch window. The timing-clash Final panel waits for Done, so the row cannot finish unless a client presses Done (or the adapter ends the battle). Fails on its own, whatever the offsets are.
- `budgets`: root `Arcade/PadInsets` (and its `padinsets_parts` row) belongs to the pre-redesign Arcade; the baselines in `tests/adapters/budgets.json` (for example `streamed_spawn_r96` 32,442, `showlounge_parts` 157) have not moved with the venue that is live now. Needs a re-baseline decision from the venue owner; not an adapter bug.
- `client_console`: the allowlist has no entry for the Studio assistant's camera-type warning; the same line appeared in the first run (right after `mog_beats`).
- Report filing: the Server and Client playtest datamodels could not reach the receiver (`Assistant HTTP permissions are not configured`), so every `reports/<date>/<run>/` file except `prepare.json` is missing and `finish` cannot compute the true pass/fail; the table above is from the call outputs.

## What was not tested
Full rows list of `budgets` (output cut at about 300 characters; the adapter should write long failure text to the receiver or split it per row); a Fizz Float station (does not exist); the tournament with a real client pick; a physical device.
