# reh9 rehearsal report (run 2026-12-02-005238)

One playtest ran all four stretches' phases (mog and tournament phases are skipped by design, R-0066). Server phases could not post (HTTP not configured), so rows are copied from the answers. Rojo was not running; the sync check passed anyway (Studio scripts equal the repo, before and after).

## Result: 82 rows, 79 PASS, 3 FAIL (stations_by_type, contract, budgets)

| Phase | Rows | Result |
| --- | --- | --- |
| prepare | 5 | all ok |
| boot | 8 | all ok (75 stations, 113/113 seats, 24 regulars) |
| client_attach | 1 | ok |
| world | 27 | 24 ok, FAIL: stations_by_type, contract, budgets |
| client_world | 8 | all ok (worst p95 18.1 ms; zone grade ok) |
| stations | 18 | all ok (14 game types seated; bumper rows ok because the ride is off) |
| living | 6 | all ok (57.4 s, returned in time) |
| regulars_press, mog_start, aura_checks (3), mog_beats, aura_return, tournament_start, tournament_wait (3) | 11 | all "skipped (R-0066)" ok |
| server_console, client_console | 3 | ok (1 allowlisted warning each) |
| restore | 3 | all ok |

Passing world rows include: seats, wheel, claws_prompts (6 cabinets, 7 prompts), pad, all regulars rows, audit_problems, zones_anchored, reachability (126/126), west_sealed, old_names, hint_server.

## Red rows

1. stations_by_type: 75 stations vs contract 64. Cause: the 4 new R-0073 games add 11 stations (TowerStack 3, MoleMallet 3, SnackTray 3, BottleSplash 2). 64 + 11 = 75. Suggestion: budget stale, raise to 75.
2. contract: same cause. tests/adapters/contract.json (redesign layout, GameStation) lists 64 and no groups for the 4 new types. Findings: tag 64 vs 75; TowerStack 3, MoleMallet 3, SnackTray 3, BottleSplash 2 (all expected 0). Suggestion: contract stale, set count 75 and add the four groups. Not a bug. Note: the same file's older layout block shows 59, also not relevant.
3. arcade_lights 40 > 29: the 11 new cabinets each carry one light (SnackTray 3 in PartyRoom, TowerStack 3 in RetroCorner, BottleSplash 2 in SportsCourt, MoleMallet 3 in VideoAlley). 29 + 11 = 40 exactly. Suggestion: budget stale, raise max and baseline to 40.
4. venue_guis 119 > 114 (max 114, baseline 111): the 11 new stations hold 11 SurfaceGuis (MoleMallet 3, SnackTray 3, BottleSplash 2, TowerStack 3). Claw machines have 0 guis and 0 lights. Suggestion: budget stale, raise baseline to 119 and max to about 125. (Daniel approved 114 earlier, so tell him; the guis are per-cabinet screens.)
5. NEW (inside the budgets row, not in the known list): arena_parts, arena_lights and crowd_parts report "root Arcade/MogArena is missing". Cause: the stadium was removed for launch (R-0068; MogArena now sits in ServerStorage.RemovedVenueParts). Suggestion: budget stale, remove those three rows from tests/adapters/budgets.json (or mark them skipped like the other R-0068 rows).

No real bug found in any red row.

## Venue and save

- Workspace.Venue unchanged: fingerprint 8270:1150974131 before and after; Venue_Retired 1847:173805308 unchanged. No code or venue edits made.
- save_place: Saved to Roblox (TeamCreate), place version 777. Not published.
- Lock: taken at start, released at end. The whole run took longer than 5 minutes (one playtest instead of four, most phases skipped), so it was flagged OVERLONG likely.
