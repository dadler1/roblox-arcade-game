## Code review: remove-west-wing-annex W1 (3e1378b) and bumper-cars P0 (45bfe1d) (review)
Lane: Standard + L3 · Risk: normal (no DataService, ShopService, ProcessReceipt, ProfileSchema, remote or payout code touched; the two security skills were not loaded) · Trends brief: current (review by 2026-12-31); it changed nothing here (no pets, perks, duels or analytics in these diffs).
Quality lessons applied: aesthetic map looked up first (zone, palette, grade, doc agree), door labels say what is behind, dense banks of real playable stations, live equals git (the saved place still holds the tower; budgets carry W3 notes).

**Verdict: READY** (0 Blocker, 0 Major, 4 Minor). The five open questions in the W1 note are not reported.

**Checks** — `scripts/check.sh --summary`: 194,498 checks, 0 failed, 159 spec files, All checks passed. `venuelayout` 4,770, `skyclimb` 457 and `adapters` 626 checks pass on their own.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `src/server/WestWingDress.luau` ~82 (Takeover comment) | It says VenueBlockout drops the SkyTower and Beacon landmarks "in the annex phase W1". W1 kept them on purpose (left for W4). The `Takeover` entries for `ShowLounge.Proscenium` and `JamRooms.GuitarSign` are also stale (no box exists). | A later builder trusts the comment and looks for the drop that is not there. The code is safe: `Takeover` hides the SkyTower box by name whether or not the plan has the tower, and `skyclimb.spec` proves it at lines 256-259. | Reword the comment to "the boxes stay and are hidden by this table until W4". Delete the two stale entries in W4. |
| Minor | `tests/specs/venuelayout.spec.luau` (AC2 "reaches DoorB" and "from DoorB reaches the Sky door side") | These reachability checks can pass without the new lanes: DoorB is also reachable from the Food Court through the arcade. I did not mutate the file to confirm. The checks that would fail without a lane are the structural ones (`spine ~= nil`, `doorB ~= nil`, the width and endpoint checks) and the `-96,-78` node existence. | Deleting `AnnexDoorB` while keeping its aisle polygon elsewhere could pass the walk checks. The structural checks still fail it. | Add a check that the graph path from the gate to the Sky-door node never leaves the annex zones, or remove the arcade link in the test graph. |
| Minor | `src/shared/Config.luau:2010` | The `WestAnnex` room tint repeats `SportsCourt`'s literal numbers (0.14, 1.5) instead of reusing the value. No spec ties the two together. | Someone retunes the Sports Court grade and the annex drifts from it, breaking the AC6 claim "same grade". | `WestAnnex = roomTints.SportsCourt`, or one spec check that the two tints are equal. |
| Minor | AC12 fixture, `tests/specs/profileschema.spec.luau` (W1 addition) | The fixture is a hand-written profile that is reconciled and saved back, and the diff cannot touch `ProfileSchema` (the pack says Risk normal for this reason). `reconcile` assigns table values by reference, so the table keys compare a table with itself, and only scalar keys really compare. The "key name has no lounge, jam, sky or danc" scan is a substring match. | The test cannot fail because of the annex; it guards only against a later key rename. A future key such as `skyBest` would false-fail the scan. | Accept as written (it states its purpose), or deep-copy the fixture before `reconcile`. Narrow the substring list to the exact keys of the retired features. |

**Scope checks you asked for**
- **Retired audio and showJam:** no `src` reference to `showJam` remains except a comment (`WestWingPlan.luau:11`, W4). `AudioBeds.luau` has no LoungeAudience, RoomTone, LoungeMusic or JamMusic. The four ids still sit in `Sfx.luau:30,31,36,37` as bed sound ids, and `audiobeds.spec` allows exactly those four as "waiting for W4" through the explicit `RETIRED_IDS` list (no broader loophole). Nothing in `src` still plays them as a bed. Pack W4 deletes them.
- **File split:** W1 touched `contract.json` and `adapters.spec` (pack lists them under W2 for `contract.json`). That is justified: `adapters.spec` is in the W1 list and its walk-target count needs entry 3. P0 touched `budgets.json` (the pack lists it under W2/P3), but only `todo` notes, no numbers; both safe. `Config.luau` and `westwing.spec` are shared through claims as agreed. P0 touched only its own files (`WestWingDress`, `SkyClimbPlan`, `skyclimb.spec`). W1 did not edit any P0-owned file except the one `Config` line and the `skyClimbTower = true` key in `westwing.spec`.
- **Edits outside the W1 list:** `RoofPlan` (drops the `showJam` look; nothing maps to it now, safe), `FurniturePlan` (76 seats: BasketToss 3→6 and SpellVolley 6→10 are correct for 3 more lanes and 2 more tables; needed by `furniture.spec`), `prizehall.spec` (subtracts the annex's parts and 5 stations from the Arcade 1,900 budget; fine, but the annex has no budget row until W2 adds `westannex_parts`, so its parts are uncapped until then). All justified and safe.
- **Layout, look, palette, audio vs `venue-aesthetic-map.md`:** agree. `WestAnnex` is sportsCourt, grade cyan, Trim floor, Orange accent; `ShowLounge` and `JamRooms` are backHall, grade none, Trim and Wall; 15 subs and 20 zones in the doc, data and spec; roof line and rule 6/9 edits match the code. The annex hears only the arcade hum (`audiobeds.spec`).
- **skyclimb switch and `withoutTower`:** correct. `towerOn(nil)` returns `Config.Venue.SkyClimbTower == true`, so the default is false, and an override wins. The filter drops groups Tower, Climb and Foot in zone SkyClimb, plus the lights hung on, the texts on and the footprints of the dropped parts, and leaves other rooms unchanged (the FountainBasin footprint id equals its part name). `westwing.spec` passes `skyClimbTower = true` to keep its old checks; `skyclimb.spec` covers default off, override on, counts and that the blockout boxes are still hidden.
- **contract.json entry 3 vs VenueLayout:** matches: `LayoutVersion` 3, the `WestAnnex` and `BO_WestAnnex` floor, GameStation count 64 with BasketToss 6, walk targets `annex@-96,-40`, `skyDoorSide@-95,-84`, `backHall@-132,-150`, and `djStage` gone (the old entry stays for version 2).
- **Conventions:** every changed file keeps its `--!nonstrict` header, tabs, no real brand names. The new numbers are layout data in `VenueLayout`, not gameplay tunables; the `Config` additions are the `SkyClimbTower` switch and the room tint.

**Acceptance criteria (W1 scope; mutation view)**
| Criterion | Status | Where |
|---|---|---|
| AC1 zone, ceiling, wall, no gates | met (L1) | `venuelayout.spec` AC1 block: polygon `deepEqual`, ceiling 34, wall `AnnexWest`, gates nil and none at (-170,-90). Would fail if the polygon, wall or a gate changed. |
| AC2 routes and lanes | met (data); see Minor 2; the world audit is L3 | `venuelayout.spec` AC2: widths, endpoints, the opening, no station or reserved slot in either lane polygon |
| AC3 sealed | met (data), the walk-from-spawn probe is L3 | every sealed edge is a solid wall with no gate or opening (sampled every 2 studs); the three probes are off aisles and in sealed zones |
| AC4 five stations | data met; the L2 seat and start test is W2 | stations present with zone, step and count 64 |
| AC5 density and clearance | met (data) | step 10.4, tables 12.7 or more, seats inside the annex and off lanes, every gate 8 or more wide |
| AC6 look | met | `zoneaesthetics.spec` AC6 plus the doc row count |
| AC7 doorways | met in the plan data, needs the L3 `old_names` row | `doorway.spec` AC7: frame colour, two plates, DoorB names, no plate reads an old name, no Sky frame or sign |
| AC10 music | met | `audiobeds.spec` AC10: no four beds, TowerWind stays, annex = arcade hum, no music layer |
| AC12 saved data | met, weak by construction (Minor 4) | `profileschema.spec` |
| P0 criteria | met | `skyclimb.spec` (default off, override on, counts, filter, hidden boxes); `budgets.json` carries W3 notes because the saved place still holds the tower |

**Missing or untestable criteria** — AC2 and AC3 as written ("reachable from spawn") are only testable at L3; the L1 version is structural. AC7's door label text is a working copy ("SPORTS ANNEX", 12 characters), settled by the PO. Behaviour the pack does not cover: the stale lounge and Jam kit that `WestWingDress` would build into the sealed rooms if `DressWestWing` is switched on before W4.

**Missing tests** — none for W1 data. The L2 `westannex` scenario (AC4 seat, AC9 dancers off, AC13 payout) is W2.

**Test plan** — AC1, AC2 data, AC5, AC6, AC7 L1, AC8, AC10 and AC12 L1 rows exist and pass. The L2 and L3 rows are marked todo in the pack and belong to W2 and W3 (not W1 failures).

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| `westannex_parts` and `westannex_lights` budget rows | W2 owns `budgets.json` (annex parts uncapped until then) | `docs/cards/remove-west-wing-annex.md` AC11 | rehearsal `budgets` rows |
| Stale lounge and Jam code (`Takeover` entries, `DanceService`, `WestWingPlan` lounge and Jam kit, Sfx ids 30, 31, 36, 37, `showJam` comment) | W4, after publish and bumper P3 | same, W4 | AC16 grep step |
| `skyclimb_*` and `venue_parts` budget baselines | W3 re-measure after the tower is deleted in Studio | `docs/cards/bumper-cars.md` P0 | rehearsal `budgets` rows |
