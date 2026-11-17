# Build note: remove-west-wing-annex W1 (data and specs, L1, no Studio)

Owner `annex-w1` · 2026-11-16 · pack `docs/cards/remove-west-wing-annex.md` · requirement R-0026 · one commit (W1a and W1b together).

## What W1 changed

| File | Change |
|---|---|
| `src/shared/VenueLayout.luau` | `version` 2 to 3. New zone `WestAnnex` {-128,6},{-64,6},{-40,30},{-40,-90},{-128,-90}, ceiling 34, grade `cyan`. `ShowLounge` shrinks to x -240..-128, grade `none`, no gate. `JamRooms` keeps its polygon, grade `none`, loses its gate. Gate `ShowLounge` (-96,6) renamed `WestAnnex` (24 wide); gate `JamRooms` deleted. Wall `AnnexWest` (-128,6) to (-128,-90), h 34. Aisles `AnnexSpine` (24 wide) and `AnnexDoorB` (12 wide). `doors` gains (-96,6), `roomEnds` gains (-96,-78). Stations `BasketToss_4..6` (rows from (-119.4,-26), step 10.4, yaw 60) and `SpellVolley_4..5` (from (-66,-34), step 12.7, yaw 45). Walk target `ShowLounge` renamed `WestAnnex` (19 s), `JamRooms` target deleted (11 to 10 targets). `arcadeRooms`: `WestAnnex` replaces `ShowLounge` and `JamRooms`. |
| `src/shared/ZoneAesthetics.luau`, `docs/venue-aesthetic-map.md` | `WestAnnex` is `sportsCourt`/`cyan`; `ShowLounge` and `JamRooms` are `backHall`/`none`; sub-aesthetic `showJam` deleted (15 left); doc rows, counts (20 zones), pair table, roof line and rule 9 follow; rule 6 fixed (the Food Court reaches the annex through its own gate at (-96,6); door B is the Sports Court's door). |
| `src/shared/VenuePalette.luau` | `Floors` and `ZoneAccents`: `WestAnnex` Trim/Orange (the Sports Court's); `ShowLounge` and `JamRooms` plain (Wall/Trim). |
| `src/shared/DoorwayPlan.luau` | `Names.WestAnnex = "SPORTS ANNEX"` (working copy, see Q1); `ShowLounge`/`JamRooms` names and the Jam accent removed; `Doorways`: Food Court gate and DoorB frame the annex in Orange, the Jam and Sky entries removed (6 frames, was 8). |
| `src/shared/AudioBeds.luau` | `LoungeAudience`, `RoomTone`, `LoungeMusic`, `JamMusic` deleted. `WestAnnex`, `ShowLounge`, `JamRooms` join `ArcadeHum` (the Sports Court's bed). `TowerWind` stays. |
| `src/shared/VenueBlockout.luau` | `Proscenium` and `GuitarSign` landmarks and the `StageDeck`/`StageRamp` extras deleted. The `SkyTower` and `Beacon` extras are untouched (Q2). |
| `src/shared/Config.luau` | `RoomTints`: `ShowLounge`/`JamRooms` replaced by `WestAnnex` (the Sports Court's tint). The one-line `SkyClimbTower = false` of bumper-cars P0 was in the file, uncommitted, and went into this commit with bumper-p0's OK. |
| `tests/adapters/contract.json` | New entry `"3"` (paths, 64 stations, walk targets, extra targets `annex@-96,-40`, `skyDoorSide@-95,-84`, `backHall@-132,-150`; `djStage` dropped). Entry `"2"` kept for the not yet cut-over saved place. |
| Needed to keep the suite green (not on the pack's W1 list) | `src/shared/RoofPlan.luau` (`showJam` roof look deleted: its spec requires every look to be a sub-aesthetic), `src/shared/FurniturePlan.luau` (seat constants 69 to 76: SpellVolley 6 to 10, BasketToss 3 to 6), specs `furniture`, `prizehall`, `venuev2`. |

## Specs (all pass; `scripts/check.sh` green, 194,498 checks)

`venuelayout` (new annex block AC1 to AC5, counts 59 to 64, 20 zones, 10 walk targets, the annex tint), `zoneaesthetics` (AC6), `doorway` (AC7), `audiobeds` (AC10), `roofplan`, `surfaceplan` (no change needed), `westwing` (retired-zone parts skipped; `skyClimbTower = true` added for bumper-p0), `adapters`, `profileschema` (AC12 fixture round trip), `venuepalette`, `venuev2`, `furniture`, `prizehall`.

## Acceptance criteria: what W1 covers

| AC | Covered by | Left |
|---|---|---|
| AC1 | `venuelayout` | none for data; the saved venue is W3 |
| AC2 | `venuelayout`: lane widths, graph reaches (-40,-58) and (-96,-78) from (-96,6) and from DoorB, no slot enters a lane | L3 reachability (W2/W3) |
| AC3 | `venuelayout`: every edge of the sealed zones is a solid wall with no gate or opening, probes are not on any aisle | L3 `west_sealed` row (W2) |
| AC4 | `venuelayout` (stations exist, in `WestAnnex`, 64 total) | L2 `westannex` scenario and L3 prompt firing (W2) |
| AC5 | `venuelayout` (step 10.4 and 12.7, fronts and seats clear of lanes, gates 8+ wide), `doorway` clearance rows | `door-clearance.luau` in the saved venue (W3) |
| AC6 | `zoneaesthetics`, `venuepalette` | none |
| AC7 | `doorway` (plan only) | `old_names` row and the plate retext (W2/W3) |
| AC8 | `scoreboardplan` unchanged and green: boards come from the `GameStation` tag at runtime (see inventory row) | check in Studio at W3 |
| AC10 | `audiobeds` | the Sfx ids and `docs/venue-audio.md` rows go in W4 (Sfx.luau is W4's) |
| AC12 | `profileschema` | none |
| AC13 | `economy`, `payoutrules` unchanged and green (no payout file touched) | `westannex` scenario payout case (W2) |
| AC9, AC11, AC14, AC15, AC16 | not W1 | W2/W3/W4 |

Scoreboard inventory row (AC8): BasketToss, 3 new lanes, high-score board over a score cabinet (`client/Boards`, picked by distance from the station tag), yes. SpellVolley (Bagel Tennis), 2 new tables, live match board (`client/TableBoards`, from the station model), yes. No annex station is board-less.

## Open questions (for the PO; I did not decide them)

1. **Door label.** The pack leaves the copy to the ui-designer and Daniel. `DoorwayPlan.Names.WestAnnex` holds a working copy, `SPORTS ANNEX` (12 characters, says what is behind it). One line to change.
2. **SkyTower extra.** The pack lists "the SkyTower extra" under W1 but bumper P0 relies on the blockout's `SkyTower` and `Beacon` boxes existing (`WestWingDress` hides them, `skyclimb.spec` checks `layout.landmarks.SkyTower`). I left both alone.
3. **AC7 wording.** "A plate on both faces naming the annex": the doorway machinery names the room on the other side of each face (Food Court side says SPORTS ANNEX, annex side says FOOD COURT). I kept that; if both faces must read the annex name, `DoorwayPlan` needs a rule change.
4. **Back Hall target.** `backHall@-132,-150` is still in the contract's extra walk targets. With the Sky door panelled (Option B) it is unreachable until bumper P3, so the post-W3 `reachability` audit will fail on it unless W2 marks it expected-closed or drops it.
5. **Spine end.** `AnnexSpine` ends at z -78, not -90: an aisle polygon adds a half-width cap (12), so its floor reaches the wall at z -90. Starting it at -90 would put the cap through the Sky wall and fail the existing "no wall blocks an aisle" check.

## Risks to know before W3

- **Layout version 3.** Code now expects `LayoutVersion` 3. Until `west-annex.luau` sets it (W3), a Studio session on the current saved place (version 2) logs "older": `RegularService` waits, `Venue.ensure` adds no stations, `DevCommands.audit` flags it. Nothing published is affected (nothing is published until W3).
- **Regulars.** The two new aisles join the walkers' graph, so the regulars will walk into the annex and stop at the Sky door's panel end.
- **Annex budget.** `prizehall.spec` now counts the annex folder outside the Arcade's 1,900 (the pack's `arcade_parts` excludes it too once W2 adds `Arcade/WestAnnex` to the row's `exclude`).
- **Left for W2/W3:** `Config.Venue.WestLounge = false`, `WestAnnexBuild`, `budgets.json` rows, `rehearsal.luau` rows, the Sky panel, benches and bin (the annex east block x -84..-40 has room; the lanes stay clear), the saved-venue edit.
- **Left for W4:** `WestWingPlan`/`WestWingDress` lounge and Jam parts (the `westwing` spec skips parts of `ShowLounge`/`JamRooms` until then), `SurfacePlan` and `SignStyle` lounge rows, the Sfx ids and `docs/venue-audio.md` rows (the `audiobeds` spec lists the four retired ids as allowed orphans), `RoofPlan` nothing more.
