# Build note: remove-west-wing-annex W4 (dead code)

Owner `annex-w4-deadcode` · 2026-11-18 · pack `docs/cards/remove-west-wing-annex.md` · requirement R-0026 (not set `built` or `verified`: the PO does that after the chain). Source and scripts only: no Studio, no script that deletes instances, nothing in the saved place changed, no saved-data key touched (`profileschema` still passes, AC12).

Commits: `f946f03` (dance code, retired beds, the switch, the Minors on the AC9 scenario), `3b05e1f` (lounge and Jam plan and dress, the karaoke and Sky Climb builders, the scripts), and the close-out commit (SurfacePlan `WestAnnex` row, lesson row, this note, the pack).

## Checks

| | Before (HEAD 610d8b0) | After |
|---|---|---|
| `lune run tests/run` | 223,923 checks, 169 spec files, 0 failed | 218,994 checks, 168 spec files, 0 failed (`scripts/check.sh --summary`: type check, lint, format, tests) |

The drop is the deleted `dance.spec` (about 5,000 checks of deleted code) and the lounge, Jam and plate sections of `westwing.spec`. Touched specs run one by one: `westannex` (spec 123+ and scenario 71), `westwing`, `skyclimb`, `seatplan`, `surfaceplan`, `audiobeds`, `npcrig`, `agentdocs`. The contract, budget and rehearsal rows `west_sealed`, `old_names`, `sky_panel` were not touched (their specs `adapters` and `westannex` pass).

Criteria covered: AC9 (dance code and switch gone; source check), AC16 (grep step inside `westannex.spec`, plus `check.sh`), AC10 (the four retired Sfx ids removed; `audiobeds` now demands every Sfx bed is an AudioBeds bed), AC12 (`profileschema` unchanged and green).

## What was removed

| Item | Where |
|---|---|
| DJ and dancers | `DanceService`, `DancePlan`, `DanceMotion`, `Dance.client`, `DanceFloor`, `dance.spec`, `scripts/studio/dance-check.luau`; the `dance` dev command and the `dancers` line of `DevCommands`' state report; `Workspace.Dancers` in `npchats` |
| Sfx | `LoungeAudience`, `RoomTone`, `LoungeMusic`, `JamMusic` (the pack names three ids; `RoomTone` is the fourth bed AC10 retires and nothing used it) |
| Switch | `Config.Venue.WestLounge` and its gate in `Main.server` (`Main.client` had no gate: W2 left the client alone and `Dance.client` was a script of its own) |
| Plan and dress | `WestWingPlan`: `addLounge`, `addJam`, `plateBoard`, the stage, ramp, dance floor and DJ booth numbers, the `JamRooms` table, the kit rows `DJBooth SpeakerStack Amp Keytar DrumKit LoungeCouch LoungePouf`, the `ShowLounge` and `JamRooms` rows of `Zones`, `Budgets`, `Ceiling`; `WestWingDress`: the sign-plate code and the two `Takeover` rows; `SignStyle`: boards `lounge`, `jam`, `sky`; `SurfacePlan.Named.ShowLounge` |
| `Venue.luau` | `karaokeRoom`, `buildSkyClimb` (and its entry in `Venue.build`), the two karaoke rooms and the "Karaoke & Lounge" sign text in `buildBackWest` (folder now `LoungeAndBooth`), "Karaoke · Sky Climb (back)" on the lobby directory and the lobby sign, the unused `spotlight`. `addBumperRink` and the `ensure` order are untouched |
| Scripts | `westwing-check.luau`, `westwing-seats.luau`, `skyclimb-test.luau` (nothing called them; they inspected the lounge, Jam and the tower) |

## Minors folded in

| Item | Done |
|---|---|
| W2 M1 (client dance loop) | gone with `Dance.client` and `DanceFloor` |
| W2 M2 (AC9 scenario cannot fail) | scenario dropped (with the dance code deleted no scenario could fail); `westannex.spec` now checks the files are gone, `Config.Venue.WestLounge == nil`, and that no file under `src` names the dead symbols |
| W2 M3 (`dance restart`) | the dev command is deleted |
| W2 M4 / W3 #4 (station existence versus props) | new test: a venue rebuilt by `VenueV2.build` (layout 3) already has the stations in `Arcade/WestAnnex` (`VenueBlockout.slotFolder`), `ensure` adds only the props into that same folder, there is one `WestAnnex` folder, so `westannex_parts` counts stations and props together. No code change was needed: the under-report only happens if a station is somewhere else, which `ensure` would not build twice |
| W3 #3 (`SurfacePlan` floor) | `FloorVariant.WestAnnex = "LaneWood"` and `FloorTint.WestAnnex = "RosewoodLight"` (the Sports Court's), pinned by `surfaceplan.spec` |
| W3 #6 (arch, `Walls`, `Landmarks`) | the code that built them (the lounge arch, the Jam partition walls, the lounge and Jam landmark stand-ins) was inside `addLounge` and `addJam` and is deleted; the objects in the saved place stay (not touched) |
| Lessons | the 2026-11-04 dance-floor row's check column names `westannex.spec` and says the dance spec and script are deleted; `python scripts/split-agent-docs.py` ran (3 slices) |

## Kept, and why

- `WestWingPlan.Lanes` (including `FoodDoorToLounge`, `JamDoor`, `StageApproach`, `JamHall`), `Doors`, `Ceiling` for the Sky and Back Hall: `bumperrink.spec` (not mine to touch) iterates `Lanes` and `westwing.spec` checks `Doors` against the layout. The ShowLounge and Jam lanes are now stale data.
- `SkyClimbPlan`, `skyclimb.spec`, `WestWingPlan.addSky` and the tower in it: the tower is retired by `Config.Venue.SkyClimbTower = false` and `withoutTower`, but the plan is the Sky atrium's dressing (clouds, STORE sign, the Back Hall), and `Config.Venue.DressWestWing` (false) still gates `WestWingDress`. Deleting the tower is a separate cut (see findings).
- `SeatPlan`, `SeatDress` (couch stamps): `seatplan.spec` pins the sizes; nothing stamps a couch now.
- `loungePit` and `buildMiddleLounge` in `Venue.luau`: the old "current" layout's plain lounge pits, not the Show Lounge; `Venue.build()` is still the fresh-place path.
- Doc rows in `docs/venue-audio.md` for the four retired beds, and `docs/venue-layout-v2.md` text on the lounge: docs left alone.
- `scripts/studio/west-annex.luau` and `floor-overlap-audit.luau` (names `DancePad` in its DELIBERATE list): historical and harmless.

## Findings for the PO

1. `docs/venue-audio.md` still lists `LoungeAudience`, `RoomTone`, `LoungeMusic`, `JamMusic` (the spec only demands every Sfx id is listed, so deleting the rows is safe) and says Daniel allowed APM Music for the lounge and Jam: a docs edit.
2. `WestWingPlan.Lanes` still carries `FoodDoorToLounge`, `JamDoor`, `StageApproach`, `JamHall` (stale; `bumperrink.spec` reads `Lanes`): remove them in bumper P4 or a docs-and-data card, with the spec's "lanes were checked" count.
3. `WestWingDress`, `WestWingPlan`'s Sky and Back Hall parts and `SkyClimbPlan` (with its tower) are still code behind `DressWestWing = false` and `SkyClimbTower = false`. A card could delete the tower plan, or the whole dresser if the Sky atrium dressing in the saved place is accepted as it is.
4. `docs/venue-layout-v2.md` (line 575 on) and `docs/design.md` still describe the lounge, Jam rooms and dance floor.
5. The pack's AC16 says `tests` has no reference to the dead symbols; `westannex.spec` names them in the list it greps for, so a plain grep of `tests` finds that one list. Move the list into a data file if the PO wants a literal zero.
6. The saved place still holds the lounge veneer walls, the arch without its plate, the Jam walls and the Sky atrium walls (kept by W3). They are layout data (`VenueLayout`, `VenueBlockout`) as well; removing them needs a layout version bump and a Studio phase, not W4.
7. `Venue.build()` (a place with no Venue) still builds the old "current" layout; the lobby words no longer mention Karaoke or Sky Climb there. The folder `KaraokeAndLounge` is now `LoungeAndBooth`; nothing read the old name.
8. AC15 (`compare-hashes.py` 0 differ after Daniel's publish) and the playtest and design-review rows are still todo; no Studio was used here.
