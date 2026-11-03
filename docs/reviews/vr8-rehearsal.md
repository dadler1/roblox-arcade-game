# VR8 rehearsal (run 2026-11-03-081920, owner vr8)

`studio-rehearsal` on the cutover copy of the staged venue after stages 1 to 6: **PASS, 60 of 60 checks**, 259 s wall clock, 188.8 s in the phases, about 20 tool calls (the long `living` client phase, 62 s, returns a timeout to the tool and is read from `reports/<date>/<run>/living.json`; the run ends with PASS all the same).

| id | result | detail |
| --- | --- | --- |
| sync | pass | Studio scripts equal the repo |
| edit_baseline | pass | live Venue 1847:1241467962, staged VenueV2 6774:291733132, Config layout current |
| edit_no_leftovers | pass | no temp instances |
| config_patched | pass | Studio Config.Venue.Layout is redesign until restore |
| kit_installed | pass | 13 kit modules and files installed in ReplicatedStorage.RbxtestKit (removed again by restore) |
| boot_hook | pass | DevCommands is up |
| boot_player | pass | player, character and profile are ready |
| boot_precutover | pass | configured layout redesign, venue layout nil, 29 stations, 6 regulars |
| hall_redressed | pass | hall redressed |
| cutover | pass | cutover: 4519 parts moved by -1000, venue is now Venue |
| stations_register | pass | 59 stations, 87 of 87 seats registered after the cutover |
| respawn_at_spawn | pass | spawned 5.7 studs from Lobby/Spawn at y 4.5 |
| tournament_rebind | pass | TournamentService found the new arena |
| regulars_restart | pass | restart restarted, 6 regulars (expected 6) |
| stations_by_type | pass | 59 stations (contract 59) |
| seats_registered | pass | 87 seats, 87 registered, 0 flagged |
| wheel | pass | wheel Workspace.Venue.Arcade.PrizeHall.PrizeCorner, prompt 'Open / Prize Wheels' |
| pad | pass | pad Workspace.Venue.Arcade.MogArena.ChallengePad, ring true |
| regulars | pass | 6 regulars, 6 rigs |
| audit_problems | pass | the game's audit lists no problems |
| contract | pass | the world matches the contract |
| budgets | pass | 31 budgets within limits |
| reachability | pass | all 99 targets reachable |
| hint_server | pass | stage cabinet, nearest free cabinet Snake_3 (Snake) of 59 |
| hint_client | pass | FirstHint targets 'Snake_3' (Snake) |
| wheel_client | pass | found at 4, 11.319690704345703, 79.4000015258789 |
| assets | pass | 342 distinct assets in 1218 instances, all loaded |
| zone_grade | pass | Prize Hall brightness 1.40 (ambient 0.369412, 0.19451, 0.279216, 0.24 warmer than the loop), arcade loop 1.30 (ambient 0.243137, 0.192157, 0.392157): both dark |
| wheel_Basic | pass | spin returned true  |
| wheel_Epic | pass | spin returned true  |
| wheel_SuperEpic | pass | spin returned true  |
| perf | pass | 3 views sampled, worst p95 18.1 ms |
| zone_grades | pass | 14 rooms checked, each at its own brightness |
| attract_active | pass | 6 attract guis (pool 6), one per screen: true, the scene changes 6.0 times a second (limit 10) |
| mirrors_active | pass | 10 mirror guis (budget 10), 10 show the big screen's timer '0:21' |
| ambience_active | pass | a Memphis bar moved 0.00 studs (colour 0.85098, 0.298039, 0.870588 -> 0.92549, 0.266667, 0.827451); 9 of 11 beams and 2 of 2 emitters are on in the plaza (budgets 12 beams, 2 emitters) |
| audio_beds | pass | at the spawn the mall bed plays true; at the arcade gate 2 beds (budget 3) in 1 SoundGroup, 2 of 2 loaded with a length over 5 s, none louder than 0.1: ArcadeHum=0.019, MallMurmur=0.026 |
| living_range | pass | 0 attract or mirror guis and 0 beams or emitters on 300 studs above the spawn (must be 0); the Memphis shape rests |
| station_BasketToss | pass | BasketToss_1: seat answer 'seated', seated true, in game true |
| station_BrickBuddies | pass | BrickBuddies_1: seat answer 'seated', seated true (needs a second seat to start) |
| station_Checkers | pass | Checkers_1: seat answer 'seated', seated true (needs a second seat to start) |
| station_FourInRow | pass | FourInRow_1: seat answer 'seated', seated true (needs a second seat to start) |
| station_Mancala | pass | Mancala_1: seat answer 'seated', seated true (needs a second seat to start) |
| station_MountainRacers | pass | MountainRacers_1: seat answer 'seated', seated true (needs a second seat to start) |
| station_RunEscape | pass | RunEscape_1: seat answer 'seated', seated true, in game true |
| station_SnackDrop | pass | SnackDrop_1: seat answer 'seated', seated true, in game true |
| station_Snake | pass | Snake_1: seat answer 'seated', seated true, in game true |
| station_SpellVolley | pass | SpellVolley_1: seat answer 'seated', seated true (needs a second seat to start) |
| mog_start | pass | casual mog against the practice bot: started |
| mog_beats | pass | 17 beats (warp establish introA introB pickSetup pick suspense reveal reaction reset pick suspense reveal reaction cannon winner end), worst offset 19 ms, 0 over 25 ms |
| tournament_start | pass | sign-up opened, joined and closed: auto; bracket 1/4 Semi 1[waiting BiggestBoy200 |
| tournament_bracket | pass | 3 matches in the bracket, 3 decided |
| tournament_champion | pass | champion Retro Rae after 42 s |
| tournament_flex | pass | placed finalist, +15 Flex |
| console_server | pass | 0 errors and 3 warnings, all on the allowlist (3 lines) |
| regulars_no_cutoff | pass | no cut-off warning after the restart |
| console_client | pass | 0 errors and 1 warnings, all on the allowlist (1 lines) |
| config_restored | pass | Config.Venue.Layout is current |
| edit_place_unchanged | pass | live Venue 1847:1241467962, staged VenueV2 6774:291733132, workspace and storage unchanged |
| sync_after | pass | Studio scripts equal the repo |

## What was simulated
The cutover happens in the playtest copy; the tournament and the casual mog are real except that the player's own picks are made by the server; the wheel is spun through the same remote as the client; the camera and the character are moved by script.

## Not tested
A real phone's frame rate and memory; the sound beds were never listened to (ids load and play, levels are by decibel arithmetic); the Back Hall door sign and the reserved-pad insets were applied to the open place by snippet and code only (the staged venue was not rebuilt).

## Run time
259 s wall clock.
