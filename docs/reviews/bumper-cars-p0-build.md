# Bumper cars P0 build note: the Sky Climb tower is retired (code and specs)

Owner `bumper-p0`, 2026-11-16. Commits: `45bfe1d` (this phase) and `3e1378b` (the annex W1 commit, which carries the `SkyClimbTower = false` Config line and the `skyClimbTower = true` key in `westwing.spec`). Requirements R-0044 (bumper cars) and R-0026 (first slice). Pack: `docs/cards/bumper-cars.md`. No Studio, no saved-place change.

## What changed
| File | Change |
|---|---|
| `src/shared/Config.luau` | `Config.Venue.SkyClimbTower = false` (retired). `true` builds the tower again. |
| `src/shared/SkyClimbPlan.luau` | `TowerGroups` (Tower, Climb, Foot), `towerOn(override)` (a dresser context's `skyClimbTower` beats Config), pure `withoutTower(plan)` (drops the tower's parts, meshes, the lights hung on them, texts and footprints). The climb maths and `build()` are unchanged. |
| `src/server/WestWingDress.luau` | `dress` filters the plan with `withoutTower` unless the tower is on; result carries `towerOn`. The blockout `SkyTower` and `Beacon` boxes are still taken over (hidden, no collision) so a rebuilt venue never shows them in the rink's room. |
| `tests/specs/skyclimb.spec.luau` | 457 checks: switch default and override, the filter (20 named parts gone, fountain mesh gone, 2 lights gone, walls, clouds, stars and the STORE door word stay, other rooms untouched, no fountain footprint), and the dresser both ways on a fake kit. |
| `tests/adapters/budgets.json` | TODO notes on `skyclimb_parts`, `skyclimb_lights`, `streamed_skyfloor_r160`, `venue_parts`. Baselines and caps are unchanged on purpose (see below). |
| `tests/specs/westwing.spec.luau` | One key, `skyClimbTower = true`, in its dresser ctx (added by the W1 session, who holds that file; it ships in their commit). |

Retired means: the Sky Climb folder in a rebuilt venue holds the atrium walls, clouds, stars and the STORE word only. Plan counts (Lune, not Studio): atrium 125 parts and 2 lights, 45 parts and 0 lights without the tower (80 parts fewer, the fountain mesh included).

## Why the budget baselines did not move
`Config.Venue.DressWestWing = false`, so the code never builds the west wing in the live game; the saved place was built at the cutover and still holds the tower (the stale-doc note in the pack's Conflicts item 3 is confirmed by the budgets: `skyclimb_parts` baseline 105, lights 2). A Studio run measures the saved place, so lowering a baseline now would make the next rehearsal read the unchanged tower as growth. Baselines drop only after W3 deletes the tower in Studio; the rows say so. I did not guess a Studio number. The plan counts above are the expectation, not a measurement (the plan says 125 where Studio measured 105).

## Checked
- `lune run tests/run skyclimb` and `westwing` pass; `scripts/check.sh` is run by the commit hook.
- Not checked (Studio): the tower in the saved place; the real part, light and triangle counts after the delete; that nothing else in the place reads the tower (the `scripts/studio/skyclimb-test.luau` climb test and `westwing-check.luau` still describe the old tower).

## Left for W3 / later (log each as a Backlog card)
1. W3: delete the tower, climb, plaza, fountain, beacon and the 2 lights from the saved place; re-measure and lower `skyclimb_parts`, `skyclimb_lights`, `streamed_skyfloor_r160`, `venue_parts` baselines; remove the four `todo` fields.
2. `Venue.luau` `buildSkyClimb` (legacy builder, W4) and the `SkyTower` and `Beacon` landmarks in `VenueBlockout.luau` (W1): the Takeover entries in `WestWingDress` can go with them.
3. `scripts/studio/skyclimb-test.luau`, the climb rows in `westwing-check.luau` and the Sky Climb climb maths in `SkyClimbPlan` / `skyclimb.spec` are dead once W4 deletes the tower code.
4. P3 sets `streamed_skyfloor_r160` against the rink's cars (AC18) and adds the `bumperrink_*` rows.
5. `docs/design.md` Sky Climb row stays untouched until Daniel approves the proposed edits (question 11).
