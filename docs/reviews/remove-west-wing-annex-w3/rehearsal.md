# Annex W3 rehearsal (run 2026-11-17-220720, after the final grey build; run 2026-11-17-220236 before it)

Phases run (rbxtest L3, `studio-rehearsal` skill): `prepare`, `boot`, `world`, then in the first run also `stations`, `client_world`, `server_console`, `client_console`, `restore`. Not run: `living`, `regulars_press`, `mog_*`, `aura_*`, `tournament_*` (nothing W3 touches). The reports were not filed (an Assistant HTTP permission blocks the playtest datamodel from posting to the receiver), so these tables are copied from the call results. Lock taken 14:56 (backup), 15:01 (look and apply), 15:02 (rehearsal), released 15:10 (all MST, 2026-11-17).

## Rows of the final run (`world`, 21 of 23 ok)

| Row | Result | Numbers |
|---|---|---|
| boot_postcutover | pass | layout 3, 64 stations, 24 regulars |
| stations_register / stations_by_type / seats_registered | pass | 64 stations (contract 64), 94 of 94 seats registered |
| reachability | pass | all 108 targets, including `annex@-96,-40`, `skyDoorSide@-95,-84`, `door@-40,-58`, `roomEnd@-96,-78` |
| reachability_closed | pass | `backHall@-132,-150` shut behind the Sky door panel |
| west_sealed | pass | the 3 probes west of x -128 fail |
| old_names | pass | 226 texts, none reads SHOW LOUNGE, JAM ROOMS or SKY CLIMB |
| sky_panel | pass | the panel closes the 16-wide opening, solid, no plate |
| audit_problems, regulars_*, wheel, pad, hint_server | pass | |
| contract | FAIL | `Zones/BO_SportsCourt/Floor` expected, missing in the playtest; present in Edit and in all three backups; nothing in W3 touches that zone |
| budgets | FAIL | `Arcade/PadInsets` root missing (`padinsets_parts`) and `streamed_spawn_r96` 38,422 against baseline 32,442; neither is a W3 area (spawn is at the lobby) |

First run only: `station_*` 10 of 10, `client_world` 7 of 8 (`hint_client` fails: FirstHint targets `Regular_PixelPete`, not a W3 matter), `perf` worst p95 18.9 ms, consoles each fail on one line, the Studio Assistant plugin's own "plugin version changed" warning.

## Annex prompts (AC4), both runs

`DevCommands("seat", name)` runs `StationService.sitAt`, the function a Sit prompt calls: `BasketToss_4..6` and `SpellVolley_4..5` each have a `SitPrompt` on Seat1, each answered "seated" and left the player in a game (`inGame=true`, test profile `PlayerData_studio`); `Bench_1` and `Bench_2` carry a prompt and `CanTouch` false. A real E press, a tap and line of sight were not exercised.

## Door clearance

`door-clearance.luau`: 0 offenders at clearance 8.5 (before the build, after the dressed build and after the final grey build).

## Budgets measured in Edit with the rehearsal's own module (final state)

`westannex_parts` 48 (max 220), `westannex_lights` 0 (max 2), `venue_parts` 4,454 (baseline before W3 4,814), `venue_guis` 109 (max 114), `venue_triangles` 992,178, `showlounge_parts` 29 and lights 0, `jamrooms_parts` 11 and lights 0, `skyclimb_parts` 45 and lights 0, `streamed_showlounge_r160` 185,820 (old centre), `streamed_skyfloor_r160` 213,910. Re-centred on (-84, 5, -42): 356,236 (410,778 with the kit shells).
