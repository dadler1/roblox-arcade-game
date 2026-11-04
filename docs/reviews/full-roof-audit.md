# Full roof: audit and fix (2026-11-03)

Daniel, playtesting the redesigned Aura Arcade: the roofs are sporadic, large areas are open to the sky, and walls do not meet a roof. Commit `ae68b65` only made the existing `Ceiling_*` slabs opaque; it added no roof where there was none. This page holds the audit (before and after), the design of the fix and what is left open on purpose.

Run with `scripts/studio/roof-audit.luau` (read-only, Edit mode, from `backup-receiver.py`): `loadstring(HttpService:GetAsync("http://127.0.0.1:34891/script/roof-audit.luau"))("cells,walls,steps,sky")`. The "before" numbers were measured on a restored copy of the backup taken just before the roof was replaced (`backups/venue-2026-11-03-225458.json`, audited as `Workspace.VenueRestored`), so they are the venue Daniel played; the "after" numbers are the live `Workspace.Venue` after `scripts/studio/roof-apply.luau`. The audit reads a fresh copy of `VenueLayout` (a plugin `require` stays cached until Studio restarts; the cached copy in this Studio session still had the old shell, which made a first run report 1,388 "uncovered" cells that were outside the shell).

## What the audit checks

| Check | How | Pass when |
| --- | --- | --- |
| Cells | a ray straight up from a grid of floor points, 4 studs apart, over every cell of the shell footprint (all 19 zones: plaza, arena bowl and mouth, halls and corridors, entrance tunnel and plaza, lobby, food court, cafe, Show Lounge, Jam Rooms, Sky Climb, west wing, Back Hall) | the ray hits a roof part (`Ceiling_*`, `RoofHeader_*`, `RoofStep_*`) |
| Wall joints | along the top of every wall piece, column and glass frame, every 2 studs, on the centre line and on one face, a probe 0.05 under to 0.2 over the top | a roof slab, a fascia, a taller part or the corner column of a wall that meets this one at an angle overlaps the probe |
| Roof steps | at every boundary between two zones whose roofs differ by more than 0.5, every 1.5 studs between the lower roof and the higher one at the boundary | a part closes that height, or the lower side lies under a roof of its own (an enclosed void) |
| Sky view | rays from head height in 24 directions (20, 40 and 65 degrees up, every 45 degrees round) on an 8-stud grid | every ray hits the shell; a ray that escapes is open sky |

Not tested, by design: 48 low walls and rails (planters, the arena's rim, mouth and balcony rails, the lounge veneers, kick plates are covered by the glass above them). A wall taller than every roof beside it is a parapet and is counted apart: nothing to join (the Arcade facade at 48, and the shell's outer walls where they stand higher than the room behind them).

## Numbers

| | Before | After |
| --- | --- | --- |
| Roof parts in `Shell` | 176 slabs + 18 invisible markers (194) | 120 slab parts + 77 fascias (197) |
| Cells under no roof (grid 4 studs, 10,999 cells) | **823 (7.5%)**: Arcade 482 (the loop's surroundings: the strips between the loop and the rooms, Retro Corner and Sports Court's neighbours), MogArena 341 (the ring between the dome and the loop) | **0** |
| Open wall joints (2,518 to 2,614 samples) | **152** open, plus 422 parapet samples | **0** open, 259 parapet samples (Arcade facade 142, ShellWest 102, ShellNorthWest 15) |
| Roof steps with an open height (about 707 boundary samples) | **466** (Plaza against Prize Hall, Raceway and Sports Court; Cafe against Lobby, Food Court and Show Lounge; and so on) | **0** |
| Head-height points that see open sky (2,743, 24 rays each) | **1,191 (43.4%)** | **0 (0.0%)** |

Before, per zone (cells with no roof): Arcade 482 of 1,002, Mog Arena 341 of 942; every other zone had its roof but not its walls closed to it.

## The design

`src/shared/RoofPlan.luau` (pure, with `tests/specs/roofplan.spec.luau`) builds the roof from `VenueLayout` and `VenueV2.buildRoof` places it; `VenueV2.rebuildRoof` and `scripts/studio/roof-apply.luau` do the same to the saved venue.

* **One slab per zone, at the zone's ceiling height.** A zone's polygon is cut into trapezoids by a sweep and each trapezoid becomes a box, plus one right-triangle wedge per slanted side (a triangle part only where nothing else fits: 65 boxes, 47 wedges, 4 triangles). Heights are `layout.ceilingY`: the tunnel slopes 18 to 16, the Arcade is 30 and 32 over its south flat, the Mog Arena is a full rotunda roof at 72 (it replaces the old `Dome` slab, which only covered the inner octagon and left a 13-stud ring open).
* **A taller nested zone is cut out of the Arcade's slab; a lower one is not.** The plaza (40), the Sports Court (36) and the rotunda (72) are holes in the Arcade's roof (30); the Party Room, Raceway, Photo Rest, Video Alley, Retro Corner, Backstage, Prize Hall and tunnel sit under the Arcade's roof and need no outer fascia of their own. The old Arcade slab was only a ring round the loop; the new one fills the whole Arcade polygon.
* **Fascias close what the slabs cannot.** A header closes a wall that stops short of its roof (Cafe front 32 under a 36 roof, the Party Room's glass front at 12 under a 20 roof, a partition inside a room), up to that roof. A step closes the face between two roofs at different heights (the rotunda's 42-stud drum above the 30-high loop ring, the plaza against the Raceway, the Cafe against the Lounge). An outer wall of a room that lies under the Arcade's roof stands up to that roof, because the air above the room's own roof is the Arcade's and its slab edge is the building's edge. Each fascia reaches a quarter stud into the slab it meets and 0.3 down into the wall under it, so no sliver of sky is left. 19 headers and 58 steps.
* **Looks.** Each slab and step wears a palette token of its zone's sub-aesthetic (`RoofPlan.Looks`, checked against `ZoneAesthetics`): Ink in the Arcade, the arena, Video Alley, Raceway, Photo Rest and the Sky Climb; Plum in the Prize Hall, Retro Corner and Show Lounge (Fabric: acoustic panels); Blush Fabric in the Board Cafe (acoustic tile); Lilac in the Food Court; LilacDeep in the Lobby; Trim in the Sports Court; Wall in the Party Room and Back Hall. A header over a wall is the wall's own colour (`Wall`).
* **Nothing else changes.** Every roof part is non-colliding, non-queryable, non-touchable and shadowless like the old slabs, so lighting, the camera and walking are unchanged. The 18 invisible `Ceiling_*` markers are gone (nothing looked them up). Parts: +3 on the venue (4,811 to about 4,814; cap 5,000). No meshes, so no triangle budget moves.

## Left open or unjoined on purpose

* **Nothing is open to the sky.** The Lobby's six skylights are lit panels under its roof, not holes. The Sky Climb is roofed at 72. The arena's glass rails and the translucent dome ring are see-through but sealed by the rotunda's roof at 72.
* **Parapets:** the Arcade facade (48) and the outer walls of the west wing and the north-west (36 and 16 beside rooms that are lower) stand taller than the roof behind them. They have no roof to join; the audit counts them apart.
* **Low walls and rails** (planters, the arena's rim and balcony rails, the lounge veneers) stop short of the roof by design.
* **Two limits of the plan (code review, `docs/reviews/full-roof-code.md`):** a partition that meets a zone edge at a T-junction has no header for its last 0.6 studs (it relies on the edge wall's thickness to hide it; the audit found no sky there), and a wall near the south flat's interior edge can get both a standing header and a step fascia (a coplanar duplicate that costs a part).
* The outer half of an outer wall's top (the 1 stud beyond the zone's edge) is not covered by the roof; the audit asks for the roof over the centre line and one face of the top.

## What I could not verify

* **A walk-through.** The audit and two screenshots (`docs/reviews/full-roof-overview.jpg`, from above; `docs/reviews/full-roof-upward.jpg`, from the plaza looking up) are all that was looked at in Studio; no playtest was run, so how the dark roofs read under the playtest's lighting, and the Lobby's and Cafe's lighter roofs, are Daniel's to judge. The new roof is non-colliding like the old one, but no camera or sightline spec was re-run in Studio (the repo suite passes).
* **The backup fingerprint.** `venue-2026-11-03-230457.json` was exported and restored (7,362 instances both sides) but the two fingerprints differ (`166302445` live, `414611007` restored) because the restore could not set the `RBX_AI_GENERATED` attribute the Studio assistant puts on parts it creates ("CoreScript permission required"); I restored with a copy of `venue-backup.luau` that skips attributes starting with `RBX_`. An unpatched `restore` of any backup that holds such a part fails; that is a gap in `venue-backup.luau` (another session has it open), not in the roof.
* **Rojo.** Studio held the new modules through Rojo's live sync; the saved place has the roof now but it is **not saved or published**: Daniel must save the place and publish it.
