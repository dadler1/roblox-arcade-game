# Launch smoke rehearsal, backup and save (C5, C6)

Date: 2026-11-30. Owner id: `smoke`. Studio place: "[RELEASE] Aura Arcade" (placeId 138310403112781). HEAD at the start: 9f0e14b.

## Result

C5 result: FAIL, because of one real finding (F1). Every other check passes. C6 result: PASS (backup, fingerprint, save_place).

## Findings

| Id | Finding | Where |
|---|---|---|
| F1 | A new player never sees the first-session hint. The starter pet DicePup (R-0067) is a non-empty inventory, so `FirstSteps.stage` treats every new player as a returning player. Rows `hint_server` ("stage nil, nearest free cabinet Snake_3") and `hint_client` ("FirstHint targets nil") fail. | `src/shared/FirstSteps.luau` line 37 (`next(view.inventory) ~= nil`), used by `src/server/DataService.luau` line 124 |
| F2 | The 3D view of Studio was blank (white) in every capture, in Edit and in play. The C1 capture is therefore not available. C1 is proved by geometry instead (table below). | Studio window |
| F3 | The playtest cannot post its parts (HTTP not configured), so the receiver filed no `report.json`. The tables below are copied from the phase answers (`PART` lines). `finish` was not run. | rehearsal rig |

## Setup

- Rojo was not running and Studio was not connected. 23 scripts differed from HEAD, including the new `server/ReportLog`.
- Fallback used (README step 5): the receiver's `/src/<path>` route, one Luau call in Edit that set each `Source` (and created `ReportLog` as a ModuleScript). Sync check afterwards: `0 differ (283 scripts)`. The `restore` phase repeated it: `sync_after ok`.
- Lock: taken 13:31 (second time), released 13:43. The plan wants at most 5 minutes a stretch. This run was one long hold of about 12 minutes, in 5 playtests.
- Mistake in this run: one Server call of mine required `DataService`. That recreated `ReplicatedStorage.Remotes` (the known hazard). That playtest was stopped and its results were thrown away (the console lines `Infinite yield ... MogState`, `MogSetting` came from it). All results below come from the playtests after it.
- Run id `2026-11-30-203127`. Venue fingerprint before and after (rehearsal): `8193:504987907`, unchanged.

## C5 rehearsal stretches

Stretches 1 and 2 ran with their own phases. Stretches 3 and 4 only contain skipped rows, so I ran their phases in the stretch 2 playtest and not in their own playtests. One console audit covers all of it (not one per stretch).

| Stretch | Phase | Result | Note |
|---|---|---|---|
| 1 | boot | PASS 8/8 | tournament_rebind skipped (R-0066); 64 stations, 94 seats, 24 regulars |
| 1 | client_attach | PASS 1/1 | |
| 1 | world | FAIL 23/24 | only `hint_server` fails (F1). `regulars_prompts`: 0 prompts (R-0066). `reachability_closed`: Sky door panel shut as expected. `west_sealed` ok. 36 budgets ok |
| 1 | client_world | FAIL 7/8 | only `hint_client` fails (F1). Wheel spins ok, assets ok, zone grade ok, perf worst p95 18.2 ms |
| 1 | stations | PASS 14/14 | 10 game types seat ok; four `bumper_*` rows: "ride off for launch, 0 Drive prompts on" |
| 2 | living | PASS 6/6 | 59.9 s (the call returned in time) |
| 2 | regulars_press | PASS (skipped, R-0066) | |
| 3 | mog_start, arena_empty, standin_present, ring_budget, mog_return, mog_beats | skipped (R-0066) | |
| 4 | tournament_start, tournament_bracket, tournament_champion, tournament_flex | skipped (R-0066) | |
| all | server_console | FAIL 1 | the one unlisted error is my own probe: `Position is not a valid member of Model ...ChallengePad`. It is not from the game. `regulars_no_cutoff` ok |
| all | client_console | PASS | 0 errors, 1 allowlisted warning |

Rows for `console_server` that came from the discarded playtest are not counted.

## Studio checks

| Check | Result | Evidence |
|---|---|---|
| R-0066 no Arena door on the HUD | PASS | `Hud.Doors.MogButton` exists but is not visible; visible doors: Spin, Customize, Emotes, Help (desktop, 750x381, 401x778, 1032x1375) |
| R-0066 no Challenge or battle prompt on the regulars | PASS | 0 prompts with "challenge" or "battle" in the workspace; `regulars_prompts` 0 prompts |
| R-0066 no other route into the arena | PASS, with a limit | `Workspace.AuraArenaClosed` (28x14 wall at z -2) exists. A real walk (Humanoid:MoveTo) from z 8 toward z -20 stopped at z -1.3 at x 100, 84.5, 82.5, 115.5 and on a diagonal. A radial blockcast from 120 angles at 2 heights found no clear lane to the arena centre. A bridge hidden inside the arena far from the mouth is only covered by the radial cast. `PathfindingService` still says "Success" through x 84.5 (it ignores the invisible wall), so it is no proof either way |
| R-0067 fresh profile wears DicePup | PASS | After `resetProfile`: equipped `{"Pet":"DicePup"}`, inventory `{"DicePup":true}` |
| R-0067 pill reads 10, then 11 | PASS | Pill 10 after reset, 11 about 90 s later (screenshot of the HUD shows the cyan pill with the flame and 10) |
| R-0067 pill at 750x381 | PASS | 136x44 at 12,116, on screen, 8 px under the Earned today bar, 60 px from the ticket pill, door column far away (top right) |
| R-0067 pill at portrait phone 401x778 | PASS | 136x44 at 12,116, minimum gap 8 px, doors at x 269 and above |
| R-0067 pill at tablet | PASS | 170x55 at 12,138 on 1032x1375, minimum gap 8 px. (Tablet also on desktop 1566x753, same) |
| R-0067 Hide aura keeps the pill, hides the head plate | PASS | After the real remote: `Aura` attribute 14 then nil within 1.2 s; the pill stayed visible with 14. The in-menu chip showed "Hidden" afterwards. A real tap on the chip was tried once and did not change the setting (taps need a per-device offset I did not calibrate) |
| R-0067 Customize header, portrait phone | PASS | Title, count, Hide aura (icon only, 44x44) and Close: 0 overlaps, all on screen. Landscape 750x381: 0 overlaps. Tablet: 0 overlaps |
| R-0067 Customize Pets tab | PASS | "1/58", "Dice Pup", "Equipped", "Adds aura" |
| C1 full "AURA ARCADE" sign under the lobby ceiling | PASS by geometry, no capture (F2) | `Facade_Board` y 19.5 to 24.9, lowest lobby ceiling underside y 32. Text AURA ARCADE on the Back face (faces the lobby). Rays from 3 spots in the lobby to 15 points on the board hit the facade marquee behind it first (the board itself has `CanQuery` off), nothing in between |
| C4 no live bumper car ride or door | PASS | `Config.BumperCars.Enabled` false; 6 Drive prompts, all disabled; `SkyDoorPanel` solid; no door on the HUD. Note: the 6 `VehicleSeat` objects still have `Disabled` false. They sit behind the shut Sky door panel (`reachability_closed` ok) |

Other observations:
- After `resetProfile` the `Aura` attribute and the plate stay at the old value until the next tick (dev command artifact, not a player path).
- The client `State.profile.equipped` showed an empty list in the broken playtest. It was not re-checked in a clean one (the Customize Pets tab does show DicePup as equipped).

## Captures

- `C:\Users\danie\.claude\projects\C--Users-danie-dev-roblox-game\e0af458f-3982-4a69-8bc7-b004b38ea331\tool-results\mcp-Roblox_Studio-blob-1796070972470-tumvuy.jpg`: HUD with the aura pill (3D view blank).
- The three C1 attempts show a blank 3D view (F2).

## C6 backup and save

- Receiver: `scripts/studio/backup-receiver.py`. Export: `backups/venue-2026-11-30-134120.json`, 8193 instances, 3,586,042 bytes, `skipped=0 unencoded=0`, hash 944342200.
- Round trip: restore into `Workspace.VenueRestored`: 8193 instances, 0 failed, meshes 1056 built, 0 mesh failures, references set 51 of 51, CollisionFidelity set 1056 of 1056, 480 `RBX_` attributes skipped. Live hash 944342200, restored hash 944342200: equal. `Workspace.VenueRestored` deleted afterwards.
- CollisionFidelity drift: not seen (1056 of 1056 stay). No Backlog card needed for it.
- The restore call is slow: the first combined call timed out in Edit (about 60 s). It worked as a background task. Idea for a Backlog card: make the restore and hash calls shorter.
- `save_place`: `Saved to Roblox`, location TeamCreate, place version 727. The save holds the new sign position (C1), the scripts at HEAD and nothing built by the rehearsal. It is not published.

## Helpers

Rojo (started by me, still not connected to Studio: Daniel has to click Connect) and the two receivers were stopped by PID at the end. Studio is in Edit mode and the device simulator is off. Lock released 13:43.

## Not tested

Mog and tournament stretches (skipped, R-0066). A real tap on Hide aura. The 3D look of the sign. Multi-client.

## F1 re-check

Fix commit 6a1e193: `FirstSteps.hasPrize` ignores items marked `starter = true` in Catalog. Spec `firststeps`: 66 checks, 0 failed (new rows: DicePup alone gives "cabinet"; DicePup plus a prize gives nil).

Setup: Rojo not connected. I pushed `FirstSteps` with the receiver's `/src/` route. Sync check in `prepare`: "Studio scripts equal the repo". Run id `2026-11-30-204724`. The `restore` phase repeated the sync check: ok.

| Phase | Row | Result |
|---|---|---|
| world | `hint_server` | PASS: "stage cabinet, nearest free cabinet Snake_3 (Snake) of 64" (phase 24/24) |
| client_world | `hint_client` | PASS: "FirstHint targets 'Snake_3' (Snake)" (phase 8/8) |

Also: boot 8/8, client_attach 1/1, restore 3/3 (venue fingerprint 8193:504987907 unchanged). The R-0066 arena stage stays hidden: the gate is in `FirstHint.luau` line 71 and was not changed. F1 is fixed.

`save_place`: Saved to Roblox, place version 728. It is not published.
