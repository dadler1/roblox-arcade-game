# Studio rehearsal: mesh batch 2 (triangle cuts), 2026-11-03

Run `2026-11-03-051632` (`reports/2026-11-03/2026-11-03-051632/report.json`, git-ignored). **PASS: 54 checks, 54 passed, 0 failed**, 115.5 s in the phases, 146 s wall clock, 17 `execute_luau` and play calls. Owner `meshes2`. Staged venue as built by `scripts/studio/venue-v2.luau` after the fans, truss, pilasters, spot cans and `CabinetB` cuts (docs/mesh-replacement-plan.md 4b and 4c).

| Phase | Result | Numbers |
| --- | --- | --- |
| prepare, restore, finish | 5/5, 3/3, PASS | Studio scripts equal the repo before and after; live Venue and staged VenueV2 unchanged |
| boot | 9/9 | cutover moved 3,976 parts; 59 stations, 87 of 87 seats registered; 6 regulars |
| world | 10/10 | `budgets`: 18 budgets within limits; reachability 97 of 97; contract matches |
| client_world | 8/8 | 312 distinct assets in 1,134 instances all loaded; wheel spun at Basic, Epic and SuperEpic; Prize Hall brightness 1.40 against the loop's 1.30; **perf: worst p95 18.2 ms over three views** (Studio on a desktop: no phone figure) |
| stations | 10/10 | one station of each game type sat; the solo ones started |
| mog_start, mog_beats | 1/1, 1/1 | 17 beats, worst offset 20 ms |
| tournament | 3/3 | champion after 32 s, +10 Flex |
| consoles | 2/2, 1/1 | server 0 errors and 4 allowlisted warnings; client 0 errors and 2 allowlisted warnings. The one-time "Asset content representation is being generated" warning did not appear |

Budget numbers from the run (the new triangle rows count the measured `Tris` attribute of each MeshPart, 500 for a mesh without one): `venue_triangles` 917,184 (ratchet 930,000; target 700,000 **not met**), `streamed_spawn_r96` 32,442, `streamed_spawn_r160` 238,852, `streamed_plaza_r96` 239,340 (all three under 250,000 and enforced at it), `streamed_arenamouth_r96` 293,394 (target 250,000 **not met**; ratchet 300,000). Parts: venue 3,990 of 5,000, Arcade without the arena 1,859 of 1,900, arena 432 of 500, crowd 159 of 160.

Simulated: the cutover happens in the playtest copy; the tournament picks are made by the server; the wheel is spun through its remote. Not tested: phone frame rate (Studio on a desktop only), the saved place (generated templates and the `Tris` attributes live only in the place: Daniel must save it), a second playtest of the new meshes' first-load warning.

**Second run after the crowd facing fix (run `2026-11-03-055348`):** PASS, 54 of 54, 130.8 s in the phases, budgets 18 within limits, consoles 0 errors, worst p95 18.1 ms, mog beats worst offset 4 ms, champion after 48 s.
