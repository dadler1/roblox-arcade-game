## Code review: arcade floor pass (review)
Lane: venue/world · Risk: low · Trends brief: current (review again by 2026-12-31; nothing in it applies to a floor-art diff, so it changed no check)
Quality lessons applied: "professional Roblox bar" and "proper meshes instead of basic objects" (pockets use kit meshes, one rug each, no new part-built stand-ins); triangle-cut lesson (the pass adds about 66k placed triangles, see M2).

**Verdict** — fix first. No Blocker. Two Majors: one pocket pushes two poufs through a wall into the Retro Corner (the fitter and its spec never test the Arcade zone's cut-out rooms or interior walls), and the triangle budget row in `tests/adapters/budgets.json` was not raised for the pass the report says raised it.

**Checks** — `scripts/check.sh --summary`: 18 failed of 103,834, all in agentdocs.spec (ui-designer / ui-reviewer / UI lessons rows, another session's `.claude/agents` and `docs/quality-lessons*` edits). Specs for this pass pass: `arcadefloor`, `arcadedress`, `arcade*` (8,109 checks, 0 failed), `venuev2` (1,659), `prizehall` (5,131), `adapters` (593). `selene` on the new scripts: 1 warning (m3). I also ran a throw-away probe in the scratchpad (not in the repo) that builds the plan and tests every pocket piece against interior walls and the other zones: it found M1.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major (M1) | `src/shared/ArcadeFloorPlan.luau:164-212` (zone test), `tests/specs/arcadefloor.spec.luau:51-54` | The fitter keeps a piece inside `polys[zone]` only. For zone `"Arcade"` that polygon is the whole outer box; `layout.cutouts.Arcade` (RetroCorner, Raceway, SportsCourt, Backstage, ...) are rooms cut out of it, and interior walls are not in `obstacles`. Probe result: `AR_NW_04_LoungePouf` and `AR_NW_05_LoungePouf` overlap the solid wall `RetroFace` and have corners inside `RetroCorner`. AR_NW sits at its wanted spot (offset 0), so the fitter accepted it. | Two poufs are half buried in the Retro Corner's face wall, and the box colliders poke into the room behind. The spec passes because it only tests the outer polygon. | In `add`, reject a vertex that lies in any `layout.cutouts[zone]` child polygon (plus a `WallGap`), and add the layout's wall rectangles (`VenueBlockout.wallThickness`) to `obstacles` or to the fitter. Mirror both in the spec. Moving AR_NW is a quick patch; the fitter fix stops it recurring. |
| Major (M2) | `tests/adapters/budgets.json:16` (`venue_triangles` max 1,035,000, baseline 1,018,686); `docs/arcade-redesign.md` section 5b; `docs/reviews/arcade-floor-plan.md:58` | The plan says the placed-triangle row was "raised on purpose, see 5b", but neither file has the change (5b is untouched in the diff). The pass adds about 66k placed triangles (sum of the 13 pockets: 78 parts), so the venue would be near 1,085,000 against a max of 1,035,000. The streamed rows (about 244k of 250k) are fine. | The next L3 rehearsal fails `venue_triangles`, or someone raises the cap without a record. The `arcade_parts` baseline (1,853) and `padinsets_parts` (baseline 28, now 0) are also stale, though within the 5% tolerance. | Raise `venue_triangles` max and baseline in `budgets.json`, add the sentence to 5b, and refresh the two part baselines. The file is shared with another session, so coordinate. |
| Minor (m1) | `src/shared/ArcadeDressPlan.luau:281` | `for side, sz in { -1, 1 }` makes `side` the index 1 or 2, so `side == -1` is never true. Both bars of every chevron get y = 0.32 (they used to be 0.28), so the "one bar 0.04 higher" fix is not applied and the tips are still coplanar. Nothing tests it. | The plan and the apply script claim a z-fight fix that is not there. Both bars are the same neon gold, so nothing is visible, but the claim is false. | Use `sz == -1` (or `side == 1`) and add a spec line that the two bars differ in y. |
| Minor (m2) | `tests/specs/arcadefloor.spec.luau:62,75,119` | The spec tests pieces against obstacles without the 0.7 margin the fitter uses, aisle distance only `<= 70` studs, and the stations check is a 6-stud centre radius. Walls, cut-out rooms, the front clearance and "against a wall" facing are untested. | A fitter regression that keeps pieces off aisles by less than the margin, or off a wall, would pass. | Test the inflated footprints, add the wall and cut-out checks from M1, and tighten the aisle distance to what the plan actually reaches. |
| Minor (m3) | `scripts/studio/arcade-empty-audit.luau:28` | `local top = venue:FindFirstAncestor("Venue") and d` is never used (selene warning). | Lint noise. | Delete the line. |
| Minor (m4) | `scripts/studio/arcade-floor.luau:156-163` and `tests/specs/arcadefloor.spec.luau:159-174` | The built-part count check uses fake templates made from `Floor.Templates[...].parts`, so it cannot detect a wrong part count in the real kit. The apply script prints `result.built` but nothing compares it with `planned` (`Plan.partCount`). | If a real template (for example `Scoreboard`, 5 parts) differs, the budget and `MeshParts` are off and no check shows it. | Have the apply script print `built` next to the plan's expected count, and flag a difference. |
| Minor (m5) | `src/shared/ArcadeFloorPlan.luau:39,176` | The fitter checks polygon vertices only, and the wall gap is 0.5 from the zone boundary. A concave zone, or an interior wall thicker than that gap, can still be clipped. The probe found no other wall hits today. | Future layout edits could introduce a clip silently. | Covered by the M1 fix. |

**Asked items**
- Apply script vs a rebuild: same code path (`dressFloor` builds the same plan, destroys `Floor_*`, `Led`, `Gold`, recreates them via the same `buildPart`, `buildTriangle` and `placeMeshes`). Group names match (`Floor_Rugs`, `Floor_<recipe>`). It is idempotent (spec: rerun leaves the group count and every non-floor part position unchanged). Lights hang on `Arch2_10` and `Joystick_Boot`, not on the groups it replaces. Reserved markers and `Lit_Reserved_` deletion match `buildSlots`; claw plates are left to PrizeHallDress. The lobby trim names and heights match `LobbyPlan`. One gap: if `ArcadeKit` is missing, the groups are destroyed and only the rugs, LEDs and gold come back (it reports `missing`).
- Fitter, aisle / station front / reserved / column / landmark: enforced (`floorObstacles` includes aisle strips, station and reserved slot corners with their fronts, columns, landmarks, joystick), plus benches and bins and earlier pockets. Walls and cut-out rooms: not enforced (M1).
- Collision: gaps inside pockets are at least 3 studs and every piece keeps at least 1.2 studs from the zone boundary, so players cannot be trapped. `CanQuery` stays off (`VenueKit.place` sets it; spec checks 0 queried); the regulars' leg checks run on aisles only, so they are unaffected. Needs Studio: standing on top of a couch or the scoreboard (Humanoid floor detection with `CanQuery` off; the joystick colliders already use the same pattern).
- Budgets: Arcade parts 1,886 of 1,900 (14 spare, thin); lights 8 in the dressing, unchanged; no loops, SurfaceGuis, emitters or beams added; 78 pocket parts are under `PartCap` 90 and 66k triangles under `TriCap` 90k.
- Vacuous spec checks: none outright. Weak: `solid > 20`, `floorGroups >= 5`, `dashes < 125`, hard-coded `lightCount == 8`, and m2 / m4 above.
- Conventions: `--!nonstrict`, tabs, header comments, tunables in the plan tables, no new instance code in `src/shared`, no require cycle (`ArcadeFloorPlan` requires only `VenueBlockout` and `VenueLayout`). Nothing to flag.
- Design review lens: visual pass. Rugs use dark tints of the room palette (no cream, no neon), and the lounge sets read as seating areas. Needs Studio to judge: couch facing, the beanRing poufs overlapping the puff by about 0.8 studs at the corners, and the "against a wall" snack and ball-wall pockets (the fitter may move them off the wall, since facing is fixed to a point).

**Acceptance criteria** — no card pack (Fix lane). Judged against `docs/reviews/arcade-floor-plan.md`:
| Criterion | Status | Where |
| --- | --- | --- |
| Reserved slots are invisible markers, no Lit_ insets | met | `VenueV2.luau` buildSlots; spec `arcadefloor` 140-156, `venuev2` |
| Pockets stay off aisles, stations, reserved, columns, landmarks | met | `ArcadeFloorPlan.add`; spec 36-90 |
| Pockets stay clear of walls and other rooms | not met | M1 (AR_NW) |
| Arcade parts 1,900 / lights 18 / no new loops | met (Studio measured by the author; not re-run) | plan section "Budgets" |
| Triangle budget recorded | not met | M2 |
| Gold chevron tips do not z-fight | not met (invisible) | m1 |
| Apply script matches a rebuild, idempotent | met | `dressFloor`, spec 179-232; needs Studio for the real run |
| Lobby trim 0.03 apart | met | `LobbyPlan.luau` diff, TRIM_Y |

**Missing or untestable criteria** — walls and cut-out rooms; chevron heights; real kit part counts; whether the pockets look right (couch facing, rug against floor material), which needs Studio.

**Risk checks** — Risk low: not run (no DataService, ShopService, receipts or remotes in the diff).

**Missing tests** — fitter vs walls and cut-outs (M1); chevron heights (m1); a count check against the real kit (m4).

**Test plan** — no pack. Existing rows run: L0 `scripts/check.sh` (red only on other sessions' agent docs), L1 `arcadefloor`, `arcadedress`, `venuev2`, `prizehall`, `adapters` all exist and pass. L3 rehearsal (budgets, overlap audit, empty audit) not run by me.

## Resolution (arcade-floor, 2026-11-03)

| Finding | Done |
| --- | --- |
| Major 1: fitter ignored rooms cut out of the Arcade polygon and interior walls | Fixed: a piece must be in its own room (`zoneAt`), every wall segment (thickness + 1) is an obstacle; the spec checks both. AR_NW moved from (10,-108) to (12,-106) and the empty-floor audit improved (7%) |
| Major 2: budgets not raised | Done: `budgets.json` (arcade_parts 1,886, padinsets 0, venue_triangles max 1,100,000 / baseline 1,084,148, streamed baselines 244,366 / 244,386), `adapters.spec` ratchet, `docs/arcade-redesign.md` 5b and 5d |
| Minor: gold `side == -1` never true | Fixed (`sz == -1`); the spec reads the two heights (0.28 and 0.32) |
| Minor: spec margins and 70-stud limit | The spec now inflates each piece by the margin and the limit is 62 (the real worst is 61) |
| Minor: unused `top` | Removed |
| Minor: planned vs built | `dressFloor` returns `planned`; the apply script prints it (200 of 200 on the saved venue) |
| Needs Studio: couch facing, poufs overlapping the puff | Seen in screenshots: couches face each other and the benches face the scoreboard; the pouf ring's 0.8-stud corner overlap with the puff is not visible (they sit on one rug) |
