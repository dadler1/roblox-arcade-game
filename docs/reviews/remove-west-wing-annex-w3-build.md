# Build note: remove-west-wing-annex W3 (Studio, Edit mode)

Owner `annex-w3` · 2026-11-17 · pack `docs/cards/remove-west-wing-annex.md` · requirement R-0026 (and the Sky Climb part of R-0044 P0). Studio only: the saved venue changed in the open place; **the place was saved to Roblox (not published) as place version 625 on 2026-11-17 after the checks below passed** (see "Saving").

## What was done in the saved place

`scripts/studio/west-annex.luau` (new; `"look"` read-only, `"apply"`; the second run changed nothing). It clones `Shared` and the server modules it needs into `ServerStorage.WestAnnexTemp` with their paths patched (a plugin `require` is cached), and removed the temp folder at the end.

| Step | Result |
|---|---|
| Read-only look | matched the pack: LayoutVersion 2; the three rooms and the tower present; 8 plates read an old name (3 plates in the lounge, 5 in the doorways); no annex piece yet; 6 required paths missing |
| Delete | 15 targets, 403 parts, 8 lights, 3 plates: Show Lounge `Stage` (DJ booth, speakers, 2 lights), `DanceFloor` (1 light), `Seating` (couches), `Terrace` (couches, deck, lamp, 1 light), `Wayfinding` (the Jam and Sky blade signs), the arch's plate host; Jam `Room1..3` (instruments) and `Hall` (2 lights); Sky Climb `Tower` (beacon, 1 light), `Climb`, `Foot` (plaza, fountain, 1 light); the blockout stand-ins `Landmark_Proscenium` and `Landmark_GuitarSign`. Kept: the lounge veneer walls, the arch without its plate, the Jam walls and glass, the Sky atrium walls, clouds, stars and the STORE word |
| Zones (not on the pack's list) | `Zones/BO_ShowLounge` floor rebuilt for its new polygon (x -240..-128, same look); new `Zones/BO_WestAnnex` (Floor marker and 6 floor wedges, the Sports Court's `LaneWood` look copied from `BO_SportsCourt`). The contract needs `Zones/BO_WestAnnex/Floor` |
| `WestAnnexBuild.ensure` | 5 stations (`BasketToss_4..6`, `SpellVolley_4..5`, GameStation-tagged), `Bench_1`, `Bench_2`, `Bin_1`, `Wall_AnnexWest_1`, `JamGapFill`, `SkyDoorPanel` |
| Doorways | `DoorwayDress.dress` run again from the layout: 6 frames (`Frame_WestAnnex` replaces `Frame_ShowLounge`; the Jam and Sky frames are gone), 22 plates, the Food Court gate and DoorB read SPORTS ANNEX (the annex side reads FOOD COURT), 0 plates read SHOW LOUNGE, JAM ROOMS or SKY CLIMB |
| `LayoutVersion` | 3 |

Counts: venue parts 4,814 to 4,454, lights 55 to 47, guis 114 to 109. Scripts: Studio equalled the repo before and after (0 differ, so no Rojo accept and no push was needed).

## Decision I made: grey stations

I first built the stations with the ArcadeKit shells (the saved place's other stations wear them). That put 54,542 mesh triangles in the annex (BasketToss 11,958 each, SpellVolley 9,670 each) and took `streamed_skyfloor_r160` to 268,452 against its cap of 250,000, which the bumper rink needs room under (AC18 of the bumper pack). Without them the row reads 213,910 (was 246,020). A rebuilt venue builds the annex grey too (`Config.Venue.DressStations` false, W2), so grey also keeps live equal to git. I deleted the five stations and ran `apply` again, so the saved place holds grey stations. `west-annex.luau` takes `"dress"` as a second argument to put the shells on. The PO should decide whether the annex stays grey, wears the shells with a raised cap, or has only the three Basket Toss lanes dressed (35,874 triangles, 249,784 in the row, no room left for the rink).

## Checks

| Check | Result |
|---|---|
| Rehearsal `west_sealed`, `old_names`, `sky_panel`, `reachability` (108 of 108), `reachability_closed`, `stations_register` (64 stations, 94 seats), `audit_problems`, regulars rows | pass (`docs/reviews/remove-west-wing-annex-w3/rehearsal.md`) |
| `door-clearance.luau` | 0 offenders at 8.5 |
| Each annex station through `StationService.sitAt` (the Sit prompt's handler) | 5 of 5 seated and in a game |
| `westannex_parts` 48 (max 220), `westannex_lights` 0 (max 2), `venue_parts` 4,454 (at most 4,814), `venue_guis` 109 (at most 114) | pass |
| Rehearsal `contract` | pass after the fix below (it failed first on `Zones/BO_SportsCourt/Floor`, missing in the playtest copy only) |
| Rehearsal `budgets` | FAIL on two rows that are not W3 areas: `Arcade/PadInsets` root missing, `streamed_spawn_r96` 38,422 against 32,442 |
| Client `hint_client` | FAIL (FirstHint targets `Regular_PixelPete`); not a W3 matter |
| Console rows | only the Studio Assistant plugin's version warning |
| Screenshots (annex, Food Court gate, DoorB, Sky door panel) | taken once Studio's window was in front: `docs/reviews/remove-west-wing-annex-w3/img/` (`annex-from-doorb-corner`, `annex-from-north-east`, `food-court-gate`, `doorb-from-sports-court`, `sky-door-panel`). The gate and DoorB show the Orange frame (it blooms yellow in Edit) and a SPORTS ANNEX plate; the Sky panel is a plain dark wall panel with no plate. The annex stations are grey next to the kit-dressed Sports Court machines (the decision above); the annex is dim, as the other rooms are in Edit |
| Venue backups | before: `backups/venue-2026-11-17-145611.json`, 7,362 instances plus 100 UIGradients the backup cannot save (7,462 in the venue), hash 85749595. After (final): `backups/venue-2026-11-17-151652.json` (after the anchoring; `...150855.json` is the same build before it), 6,820 plus 95 = 6,915, `6915 parts=4454 stations=64 hash=224562824`. The counts equal the fingerprint's. `restore` (the round trip) failed in this Studio with "Attempt to assign attribute RBX_AI_GENERATED. CoreScript permission required", so a restore is unproven; a middle backup (`...150209.json`, the dressed build) is not committed |

Playtest reports were not filed because the playtest datamodel may not post to the receiver (Assistant HTTP permission), so the rows are copied by hand. Rojo was not running.

## Budgets file

`tests/adapters/budgets.json`: baselines filled and the `todo` fields removed for `westannex_parts` 48, `westannex_lights` 0, `venue_parts` 4,454, `skyclimb_parts` 45, `skyclimb_lights` 0, `streamed_skyfloor_r160` 213,910, `streamed_showlounge_r160` 185,820; also lowered to the shell: `showlounge_parts` 29, `showlounge_lights` 0, `jamrooms_parts` 11, `jamrooms_lights` 0, `venue_guis` 109, `venue_triangles` 992,178. `adapters` and `westannex` specs pass. **AC11 not met as written:** the re-centre of `streamed_showlounge_r160` on (-84, 5, -42) measures 356,236 (the Sports Court, Retro Corner and Arcade are in that sphere), so the row stays at the old centre with a note. `streamed_jamroom_r160` and `streamed_backhall_r160` were not re-measured in the grey state (the dressed state read 41,836 and 227,856, both under their baselines).

## The contract failure: cause and fix

Cause (not W3, not any code): the whole `Zones/BO_SportsCourt` model was **saved unanchored** (9 floor wedges, the invisible `Floor` marker, the totem). Backup 1, taken before I changed anything, already has it (the 2026-11-16 04:12 backup has `Anchored` true), so another Studio edit between those two backups unanchored it. In a playtest the marker (not collidable) falls out of the world and is removed at the destroy height about 3.5 s after the start; the wedges rest on the ground. Found by watching the marker's parent in a playtest (it went to nil at +3.5 s), then proving it is not code (the failure repeats with `Main` disabled, with LayoutVersion 2 and without `BO_WestAnnex`), then reading the backup record. Fix: `west-annex.luau` step 4b anchors every loose part under `Zones` (12 parts, none left in the venue; a second run anchors 0). Rehearsal `contract` then passes (22 of 23 rows, only the PadInsets / spawn budgets row left, which the verifier saw too). The cause of the unanchoring is unknown: one for the PO to ask the sessions that edited the Sports Court in Studio (a Model move, or a script setting the `LaneWood` variant).

## Cause of the unanchoring: unknown (card 7a7693, 2026-11-23)

I compared the venue backups. `backups/venue-2026-11-16-041234.json` has all 12 parts of `Zones/BO_SportsCourt` anchored. The next backups, `venue-2026-11-17-145611.json` and the two after it, list no `Anchored` value on any of them (the record leaves out the default, false). The first backup that is anchored again is `venue-2026-11-17-151652.json`, after step 4b. The git history between the two dates has no commit that touches the Sports Court. A search of the scripts for the word finds only `west-annex.luau` and `arcade-empty-audit.luau`, which came at W3. So the cause is **unknown**. It is a Studio-only edit between 2026-11-16 04:12 and 2026-11-17 14:56. The guard is now the rehearsal row `zones_anchored`: it fails on any unanchored part under `Workspace.Venue.Zones`.

## Saving

The PO said: not until `contract` passes and the screenshots exist. Both held, so `save_place` ran from the Studio MCP (it never publishes): saved to Roblox as place version 625 (team create), Studio left in Edit mode with 64 GameStation parts, `LayoutVersion` 3, no unanchored venue part, no temp instance. Remaining failures in the rehearsal are the pre-existing `budgets` row (`Arcade/PadInsets` root, `streamed_spawn_r96`) and the client `hint_client` row. **Nothing is live until Daniel publishes.**

## Findings for the PO (each its own Backlog card)

1. Who unanchored `Zones/BO_SportsCourt` between the 2026-11-16 04:12 backup and this session (see above); fixed in the saved place by step 4b, but the cause may recur.
2. Budget rows `padinsets_parts` and `streamed_spawn_r96` fail in the saved place (not W3).
3. `SurfacePlan.FloorVariant` and `FloorTint` have no `WestAnnex` row, so a venue rebuilt from code gets carpet in Trim instead of the Sports Court's `LaneWood` (this place's annex floor was copied from the Sports Court by hand). One-line fix in a code phase.
4. `westannex_parts` under-reports on a venue rebuilt from layout 3 (W2 review M4): the props land in `Arcade/WestAnnex` while the stations are in their rebuilt places. Measured here: 48, which equals the code's count, because the stations were built by `ensure` into the same folder.
5. The annex dress / skyfloor cap / re-centre decisions above.
6. W4 leftovers: the arch (minus its plate), `Walls` and `Landmarks` of the old rooms, `skyclimb-test.luau`, `westwing-check.luau`.
7. The design-review lens pass on the annex and the doorway plates (`docs/reviews/remove-west-wing-annex-art.md`); the screenshots for it are in `docs/reviews/remove-west-wing-annex-w3/img/`.
8. Backup `restore` is broken in this Studio (see the table).

## For Daniel

Publish, then walk: Food Court gate (-96, 6) into the annex (hoops, air hockey, benches) and on to the panelled Sky door; DoorB from the Sports Court into the annex; the west part is sealed. Nothing is live until the place is saved and published.
