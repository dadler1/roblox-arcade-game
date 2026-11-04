## Code review: full roof (RoofPlan, VenueV2.buildRoof, roof-audit/apply) (review)
Lane: Build (no pack) · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked (no remotes, data or cosmetics in this diff).
Quality lessons applied: dense sectioned arcade and signs-fit-mesh do not touch this diff; the design lens was run on roof colours only (sub-aesthetic tokens from ZoneAesthetics, no cream outside the Prize Hall: ok).

**Verdict** — fix first (1 Blocker, 3 Major, 4 Minor).

**Checks** — `scripts/check.sh --summary` FAILS: `tests/specs/roofplan.spec.luau(241,9): TypeError: Type "glass" | "solid" cannot be compared with "skirt"`, and StyLua reports a format diff in `roofplan.spec.luau`. The 106382 checks that ran had 0 failures. (The `AuraRooms.luau` LoadCharacter lint warning belongs to another session.)

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | tests/specs/roofplan.spec.luau:241 | `w.kind ~= "skirt"` compares a `"glass"\|"solid"` type to `"skirt"`; spec file also unformatted | the commit hook fails, nothing can be committed | cast `(w.kind :: string)` (or drop the clause: roofWalls already filters to solid/glass) and run `scripts/check.sh --fix` |
| Major | src/shared/RoofPlan.luau:624-632 (seam), bandAt 397 | The Arcade (30) and its south flat (32) are the same zone, so no fascia is built on the flat's interior edges. The flat is cut out of the 30 slab and filled at 32 | a 2 stud open band (30 to 32) along every interior edge of the south flat: sky and sun in the Arcade. The spec's step test (roofplan.spec:261-300) walks zone polygon edges only, so it cannot see it | add a step fascia on each edge of the south rect that is not a zone edge (heights 30 and 32), and extend the spec to walk the flat's edges |
| Major | RoofPlan.luau:464-518 (`nearEdge` 2.0), 358-382 (reach = thick/2 + 0.6) | A free-standing wall is skipped by standingHeaders within 2.0 studs of any zone edge, but the edge pass only sees a wall within thickness/2 + 0.6 of the edge sample. The gap is about 0.8 to 2.0 studs | (a) a partition parallel to a zone edge and 1 to 2 studs in has no header; (b) every T-junction where a partition meets a zone edge leaves roughly the last 1 to 2 studs of the wall without a header. Wherever the wall is lower than the roof this is open sky. The spec samples about every 3 studs on the wall line, so it can miss these | make the skip test "is a wall within reach of this edge" (reuse stackAt on the edge sample), not a flat 2.0, or lower the skip to reach |
| Major | RoofPlan.luau:401 and 418 | `if not inner or inner == outer then return nil` is silent: a sample whose 1.2 stud inward point falls outside the zone (sharp chamfer tips, zones narrower than 2.4 studs) is skipped without a `problems` entry. The "no problems" assertion cannot catch these | a thin or acute zone corner loses its fascia and the plan still reports success | when `inner` is nil, retry with a smaller offset (0.3) or record a problem |
| Minor | RoofPlan.lua:525-537 (`claimed`, radius 1.01) | The dedupe radius also swallows the second sample of an edge shorter than about 2.02 studs, and a real edge within 1 stud of another zone's edge | an edge of length 2.0 to 2.02, or a nested zone 0.9 studs off its parent's edge, loses a sample | claim by edge key (point plus normal direction) or use a radius of 0.5 |
| Minor | RoofPlan.luau:458-459, 506 | sameBand and the standing run merge samples whose y differ by up to 0.3, using the first sample's y1. Tuck is 0.25. On the sloped tunnel (18 to 16) a run can end 0.05 below the slab, or poke 0.05 through its top | hairline sky gap, or a fascia showing above the roof, along the tunnel | merge on 0.1, or take the max y1 / min y0 of the run |
| Minor | RoofPlan.luau:464-518 | Stacked walls (glass front plus bulkhead) each produce their own header from the whole-stack top, giving coplanar duplicate parts; `len` of 0 gives NaN (no guard, unlike fasciasFor) | wasted parts against the 200 budget; a repeated point makes a NaN CFrame | dedupe by sample, guard `len > EPS` |
| Minor | scripts/studio/roof-apply.luau:100, VenueV2.luau:511-524 | rebuildRoof deletes first and then builds, with no rollback if buildRoof errors | a failure mid-build leaves the saved venue with no roof (the backup is the only recovery) | build into a temp folder and swap, or at least say so in the header (it already says back up first) |

**Geometry checks (no finding)**
- slabWedge versus slabTriangle's first wedge: with `f` as the right angle, `(A,B,C) = (a,b,f)`, the foot of the altitude from A onto line BF is F, so slabTriangle's first wedge is exactly the whole right triangle. The size (`|ab.up|` = leg FA, `|ab.back|` = leg BF), centre `(A+B)/2` and `fromMatrix(right, up, back)` match, so the orientation is the same. Only the second wedge is dropped, which is correct.
- The four wedge cases in `pieces` (RoofPlan.luau:247-260) each put the right angle where the missing triangle's square corner is. I checked them by hand: left lean-in at (xl1,z0), left lean-out at (xl0,z1), right lean-in at (xr1,z0), right lean-out at (xr0,z1).
- Sweep: bands split only at polygon vertices, so it assumes nested rings do not cross edges. That holds for nested zones (touching edges are fine). The area filter (`mid*dz > 0.05`) can drop a sliver of up to 0.05 sq studs. A right-triangle band with no core goes to the 2-part `tri` fallback, not one wedge (a small budget cost, correct otherwise).
- Overlap 0.02 applies to boxes only; wedge seams are exact coordinates and a neighbouring box overlaps them by 0.02, so no hairline.
- Gameplay: the parts are CanCollide, CanQuery and CanTouch false with CastShadow false, same as the old slabs, so collision, camera queries and shadows are unchanged. Underside heights match the old ones (old top `y+0.5`, thickness 0.5). `Roof` attribute is set on boxes and fascias but not on wedge or tri parts (nothing reads it; cosmetic).
- Conventions: `--!nonstrict`, tabs, tunables in `RoofPlan.Params`, pure and in `src/shared` with a spec, palette tokens only: ok. Part-count budget (spec <=200, slabs <=125) is asserted.

**Acceptance criteria** (no pack; goal as given)
| Criterion | Status | Where |
| --- | --- | --- |
| Continuous roof over the footprint from layout data | met in code, needs Studio | RoofPlan.build; spec grid test |
| Fascias where walls are lower or roofs step | partly met: not met at the Arcade south-flat seam, and at wall/edge gaps | findings 2 and 3 |
| No sky slivers | not met (findings 2, 3, 4, 6) | |
| Parts in budget | met | roofplan.spec:31-32 |

**Missing or untestable criteria** — the step and wall tests re-implement `bandAt` logic and walk only zone polygon edges, so they pass when the plan and the test share a blind spot (the south flat, the near-edge gap). A real check is a ray test straight up from a grid of points at 1 stud spacing just below the lowest roof, none may reach the sky.

**Risk checks** — Risk normal: no remote, DataStore or purchase code in the diff.

**Missing tests** — a spec for the south-flat seam; a T-junction / near-edge wall header case; `pieces` unit cases for each wedge orientation (lean in and out, left and right) with area equal to the trapezoid's.

**Test plan** — no card pack. `roofplan.spec` exists and runs (the rest of the suite passes) but fails the type check (L0) at line 241. L3 (Studio: run `roof-audit.luau`, then `roof-apply.luau` check mode) was not run here.

## Re-review (pass 1 of 2)
**Verdict** — ready (0 Blocker, 0 Major, 2 Minor). **Checks** — `scripts/check.sh --summary`: roofplan spec type error and format gone; 106554 checks, the one failure is `agentdocs.spec` (missing `docs/cards/playtest-feedback-2026-11-04.md`, another session's), plus the `AuraRooms` LoadCharacter lint warning (not this diff). Studio audit as reported (0 uncovered, 0 open joints/steps, 0 sky points) not re-run.

| Previous finding | Status | Where |
| --- | --- | --- |
| Blocker spec type error / format | fixed | check output |
| Major south-flat seam | fixed | RoofPlan.luau:589-593 (own ring), 426 (same-zone step kept) |
| Major near-edge wall gap | fixed | skip radius 0.6 (539) matches the edge pass reach (stackAt 371, 379-382) |
| Major silent nil in bandAt | fixed | 421-423 records a problem |
| Minor dedupe radius | fixed | 571 collinear-only |
| Minor merge tolerance / run ends | fixed | 494-495, 614-615 (0.2 merge compares to the run's first band, so drift is capped) |
| Minor stacked duplicates / zero length | fixed | 506-508, 543 |
| Minor rebuild without rollback | fixed per your note (staging folder; not re-read) |

New logic holes (both Minor): (1) stackAt ignores walls not parallel to the edge (379), so a partition meeting a zone edge at a T-junction has no header for its last 0.6 studs; it relies on the edge wall's thickness (about 0.5 or more each side) hiding it, which is thin if the edge wall is under 1.2 thick. The 2,743-point audit found none, so it is covered today but not by the spec. (2) The south ring is not in `nearEdge` (404-414), so a wall near the flat's interior edge gets both a standing header and a step fascia (coplanar duplicate, budget only). Suggest a spec case for each.
