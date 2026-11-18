# Playtest rig report: l5 (2026-11-17-184046)

Date: 2026-11-17 · Suite: l5 · Studio stretch: 0m56s of 5m00s · MCP/tool calls: 17 · Owner: playtest-rig

## Verdict

PASS: 32 checks, 32 passed, 0 failed. fakes: rig_l5 scenario: 3 scenarios (2, 3 and 4 players), 163 checks, 0 failed.

## Environment

- Studio priority: `RobloxStudioBeta pid 33556: BelowNormal`
- The stretch ran 0m56s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts).

## Results

PASS: 32 checks, 32 passed, 0 failed, 0.0 s in the phases

| Id | Result | Detail | Numbers |
|---|---|---|---|
| l5_console_state | pass | console captured since l5_join |  |
| l5_console_server | pass | 0 errors and 1 warnings, all on the allowlist (1 lines) |  |
| l5_console_client | pass | 0 errors and 1 warnings, all on the allowlist (1 lines) |  |
| l5_hook | pass | DevCommands is up |  |
| l5_join_player | pass | a real client joined, with a character and a loaded profile |  |
| l5_players | pass | 1 real player(s) in this local server; more are on the fakes (tests/scenarios/rig_l5.scenario.luau) |  |
| l5_join_profile | pass | profile reset to a new player: tickets 20 |  |
| l5_join_free | pass | the player starts standing and not in a game |  |
| l5_leave_ready | pass | leaving Snake_1 |  |
| l5_leave_ingame_cleared | pass | InGame clears after the stand-up (answer ok) |  |
| l5_leave_prompt_back | pass | the cabinet's prompt is on again (no orphan seat) |  |
| l5_leave_free | pass | after a fresh character the player is standing, out of game and can walk |  |
| l5_leave_tickets | pass | a left cabinet pays nothing: tickets 20 then 20 |  |
| l5_results_listened | pass | listening since l5_listen |  |
| l5_client_station_states | pass | the client was told: waiting,none,playing |  |
| l5_client_station_cleared | pass | the table's 'waiting' was followed by 'none' when the player stood up |  |
| l5_client_match_start | pass | MatchStart: Snake, seat 1, seed 1088235252 |  |
| l5_client_match_result | pass | MatchResult: title 'Game over', tickets 0 |  |
| l5_client_result_unpaid | pass | a left cabinet's result pays 0 |  |
| l5_sit_table_exists | pass | table FourInRow_1 |  |
| l5_sit_table | pass | FourInRow_1: seat answer 'seated', seated true |  |
| l5_sit_prompt_off | pass | the taken seat's prompt is off while someone sits there |  |
| l5_sit_other_prompt_on | pass | the free seat's prompt stays on |  |
| l5_sit_no_match_alone | pass | one player at a two-seat table waits: InGame set, no match yet |  |
| l5_sit_table_freed | pass | standing up frees the seat and turns the prompt back on |  |
| l5_sit_cabinet_exists | pass | cabinet Snake_1 |  |
| l5_match_started | pass | Snake_1: seat answer 'seated', in game true |  |
| l5_match_running | pass | still seated and in game 3 s later |  |
| tournament_start | pass | sign-up opened, joined and closed: auto; bracket 1/4 Semi 1[waiting BiggestBoy200 |  |
| tournament_bracket | pass | 3 matches in the bracket, 3 decided |  |
| ... | | 2 more rows in report.json | |

## Not tested

- more than one real client: the Studio MCP cannot start the Test tab's local server with 2 to 4 players (docs/studio-gotchas.md); 2 to 4 players run on the fakes (`lune run tests/run rig_l5`)
- latency, replication timing and spectators between real clients
