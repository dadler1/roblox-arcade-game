# Studio rehearsal and 10-minute look: arcade-life-crowd (npc-life, 2026-11-03)

Run `2026-11-03-110356` (the first run, `2026-11-03-105934`, found the two faults listed below and was repeated after the fix). The Studio preview (`PreviewRedesign`) was switched OFF for the run and back ON afterwards, as Daniel had it. Studio: one PC, the cutover copy of the staged venue, `The Mog Arcade`; the receiver and the rehearsal kit as in `.claude/skills/studio-rehearsal/SKILL.md`.

**Result: 71 of 72 rows pass.** The one failure, `standin_present` (the aura private arena's idle double), is not from this card: the row counted every part but the root as loose while the stand-in anchors only the root on purpose (so the idle animation plays). `aura-arena` agreed, and the one-line fix in `DevCommands.luau` (`standInLoose`) is in the commit that follows this report; the row has not been re-run in Studio (`aura-arena` runs the rehearsal next).

## What the first run found (fixed before the second)
1. **Cabinet spots.** BrickBuddies had 0 spots (a cabinet's own seats counted against its spot: now only other stations' seats do), Snake 6 of 10 (the Prize Hall's raised floor piece overlapped the 1-to-6 stud overlap box: the box is now two to five studs above the local floor), and the two wheel spots were dropped for the same reason.
2. **The rehearsal's player stood in the lobby,** further than `Config.Regulars.ActiveRange` (90) from most of the Arcade, so nobody moved and `regulars_tiers` and `regulars_facing` sampled nothing. The rows now stand the player in the plaza for the 20-second sample and put them back, and `regulars_facing` fails if it samples nobody.

## The rows

| id | result | detail |
| --- | --- | --- |
| sync | pass | Studio scripts equal the repo |
| edit_baseline | pass | live Venue 1847:1241467962, staged VenueV2 6774:291733132, Config layout current |
| edit_no_leftovers | pass | no temp instances |
| config_patched | pass | Studio Config.Venue.Layout is redesign until restore |
| kit_installed | pass | 13 kit modules and files installed in ReplicatedStorage.RbxtestKit (removed again by restore) |
| boot_hook | pass | DevCommands is up |
| boot_player | pass | player, character and profile are ready |
| boot_precutover | pass | configured layout redesign, venue layout nil, 29 stations, 0 regulars |
| hall_redressed | pass | hall redressed |
| cutover | pass | cutover: 4519 parts moved by -1000, venue is now Venue |
| stations_register | pass | 59 stations, 87 of 87 seats registered after the cutover |
| respawn_at_spawn | pass | spawned 2.0 studs from Lobby/Spawn at y 4.5 |
| tournament_rebind | pass | TournamentService found the new arena |
| regulars_restart | pass | restart restarted, 24 regulars (expected 24) |
| stations_by_type | pass | 59 stations (contract 59) |
| seats_registered | pass | 87 seats, 87 registered, 0 flagged |
| wheel | pass | wheel Workspace.Venue.Arcade.PrizeHall.PrizeCorner, prompt 'Open / Prize Wheels' |
| pad | pass | pad Workspace.Venue.Arcade.MogArena.ChallengePad, ring true |
| regulars | pass | 24 regulars, 24 rigs |
| regulars_stats | pass | 37 corners, 0 dropped, spots BrickBuddies=2 RunEscape=7 SnackDrop=1 Snake=8, places hangout=24 watch=4 wheel=2 |
| regulars_parts | pass | 412 BaseParts in Workspace.Regulars (budget 480) |
| regulars_prompts | pass | 6 named and 18 extras; 6 prompts, 6 name tags (named only); 24 rigs stream atomically |
| regulars_looks | pass | 24 of 24 rigs wear their look (part colours and height) |
| regulars_tiers | pass | over 20 s at most 8 walk (cap 8) and 8 animate (cap 16) |
| regulars_facing | pass | 2 walkers sampled at a cabinet, watch spot or bench; the worst faced 0.0 degrees off its focus (limit 3) |
| regulars_collide | pass | rigs vs players false, rigs vs rigs false, rigs vs world true, players vs players true, players vs world true; 0 standing rigs off their floor |
| regulars_keepout | pass | no walker stood still in a keep-out shape for 4 s |
| audit_problems | pass | the game's audit lists no problems |
| contract | pass | the world matches the contract |
| budgets | pass | 31 budgets within limits |
| reachability | pass | all 99 targets reachable |
| hint_server | pass | stage cabinet, nearest free cabinet Snake_3 (Snake) of 59 |
| hint_client | pass | FirstHint targets 'Snake_3' (Snake) |
| wheel_client | pass | found at 4, 11.319690704345703, 79.4000015258789 |
| assets | pass | 342 distinct assets in 1218 instances, all loaded |
| zone_grade | pass | Prize Hall brightness 1.40 (ambient 0.369412, 0.19451, 0.279216, 0.24 warmer than the loop), arcade loop 1.30 (ambient 0.243137, 0.192157, 0.392157):  |
| wheel_Basic | pass | spin returned true  |
| wheel_Epic | pass | spin returned true  |
| wheel_SuperEpic | pass | spin returned true  |
| perf | pass | 3 views sampled, worst p95 18.3 ms |
| zone_grades | pass | 14 rooms checked, each at its own brightness |
| attract_active | pass | 6 attract guis (pool 6), one per screen: true, the scene changes 6.0 times a second (limit 10) |
| mirrors_active | pass | 10 mirror guis (budget 10), 10 show the big screen's timer '0:07' |
| ambience_active | pass | a Memphis bar moved 0.00 studs (colour 0.639216, 0.384314, 0.992157 -> 0.737255, 0.345098, 0.933333); 9 of 11 beams and 2 of 2 emitters are on in the  |
| audio_beds | pass | at the spawn the mall bed plays true; at the arcade gate 2 beds (budget 3) in 1 SoundGroup, 2 of 2 loaded with a length over 5 s, none louder than 0.1 |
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
| mog_start | pass | casual aura battle against the practice bot: started; layout room, in ring 1 |
| arena_empty | pass | 0 people within 12 studs of the stage or pad marks, stage match false, layout room, tournament signup 0/4 |
| standin_present | FAIL | stand-in true, 0.0 studs from where the player stood, 15 loose parts, 0 scripts, name tag 'BiggestBoy20001', pet in ring nil |
| ring_budget | pass | 1 ring(s): 62 parts (most in one 62 of 70), 2 lights, 0 guis, 0 inside the venue, 5900 studs from the arena |
| mog_beats | pass | 17 beats (warp establish introA introB pickSetup pick suspense reveal reaction reset pick suspense reveal reaction cannon winner end), worst offset 18 |
| mog_return | pass | back 0.0 studs from where they stood (height off by 0.0), 0 stand-ins, 0 rings held |
| tournament_start | pass | sign-up opened, joined and closed: auto; bracket 1/4 Semi 1[waiting BiggestBoy200 |
| tournament_bracket | pass | 3 matches in the bracket, 3 decided |
| tournament_champion | pass | champion Retro Rae after 35 s |
| tournament_flex | pass | placed semi, +10 Flex |
| console_server | pass | 0 errors and 2 warnings, all on the allowlist (2 lines) |
| regulars_no_cutoff | pass | no cut-off warning after the restart |
| console_client | pass | 0 errors and 1 warnings, all on the allowlist (1 lines) |
| config_restored | pass | Config.Venue.Layout is current |
| edit_place_unchanged | pass | live Venue 1847:1241467962, staged VenueV2 6774:291733132, workspace and storage unchanged |
| sync_after | pass | Studio scripts equal the repo |

## The 10-minute scripted look (6 stops, 100 s each: plaza, lobby spawn, arena mouth, east loop, Prize Hall, photo corner; the player stands at each)

One `Heartbeat` collector on the server and one on the client, one row a minute (`reports/2026-11-03/2026-11-03-110356/` holds the rehearsal; the route log lived in the playtest and is summarised here).

| Measure | Result |
| --- | --- |
| Server heartbeat | 60.0 Hz every minute, average 16.6 ms, worst frame 23.0 ms, **0 frames over 33 ms** |
| Client frame time | 60 Hz every minute, average 16.6 ms, worst frame 23.7 ms, 0 frames over 33 ms |
| Instances, server | 68,271 at every sample (no growth) |
| Instances, client | 66,745 to 66,769 (+0.04% at most; the cap in the pack is 1% after minute 1) |
| Primitives, client | 4,992 (constant) |
| Memory (Studio total, includes the editor, not a phone) | 3,272 MB at minute 1 to 3,429 MB at minute 10 (+157 MB, most of it in the last two minutes at the Prize Hall and the photo corner, where the player first arrived; VR8's route showed 3,053 MB at the end with no growth, so this deserves a second look on a device) |
| Walking walkers (unanchored) | at most 8 in any minute (the cap), 0 to 3 when the player is far from the crowd (the lobby spawn) |
| Animated walkers | at most 16 in any minute (the cap), 0 to 5 at the others |
| BaseParts in `Workspace.Regulars` | 412 (budget 480), constant |

**What this does not show.** A phone's frame rate: a PC at vsync (every frame 16.7 ms) shows no headroom either way, so the numbers above only prove nothing leaks, the caps hold and the server loop is cheap. `docs/phone-test.md` is the manual test for Daniel on a physical device. Rig body triangles cannot be read from Studio: the accessories of all 24 walkers add about 13,000 triangles (26 unstamped meshes counted at 500 each), a rig body is estimated at 1.6 to 4 thousand. The plaza already streams 239,340 of the 250,000 at r96, so the plaza's crowding cap was lowered from 5 to 3 up front (decision h, option A).

## Screenshots
`docs/reviews/arcade-life-crowd/plaza-after-24-walkers.jpg` and `plaza-before-extras-hidden.jpg`: the plaza at the 30-stud viewpoint (camera (100, 12, 80) looking at (100, 4, 50)); "before" is the same moment with the 18 extras hidden on the client, so only the six named regulars could show. `bench-sitter-retro-rae.jpg`: a walker on a plaza bench (the seat height of the first guess looks right). In the "after" picture one walker stands in the middle of the plaza and a few small ones are further out: with 24 walkers over a 240 x 300 stud arcade, one view holds about five.

## Not tested
Phone FPS (needs a device); two real clients; a real player sitting at a cabinet next to a walker (the scenario covers the rule, Studio did not); the 1,000-triangle accessories on a phone; the walkers at quality level 3 or lower on a device (`CrowdLod` is covered by spec and source scan).

## Follow-ups (not in this card)
- SnackDrop has 1 cabinet spot of 9 and BrickBuddies 2 of 10 (a node with a clear leg to the spot is missing in dense banks): a second node ring or shorter links would give the walkers more cabinets.
- Walkers at the snack bar (outside the aisle graph) and over-the-shoulder watching.
- Memory growth in the route's last two minutes.
