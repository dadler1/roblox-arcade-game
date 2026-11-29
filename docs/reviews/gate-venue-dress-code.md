## Code review: `eb72853`, R-0063, `gate-venue-dress` (review, pass 1)

Lane: UI · Risk: normal · Trends brief: current

**Verdict: fix first.** There are 0 Blockers, 5 Majors and 3 Minors.

**Checks.** `scripts/check.sh --summary` passed (230,271 checks, 0 failed, 200 spec files). `lune run tests/run zonepropplan` passed (540 checks). `lune run tests/run adapters` passed (666 checks).

**Method.** I read the diff. I built the venue in Lune with `DressLobby` and `DressArcade` set to `true`. I tested part boxes against each other in `backups/venue-2026-11-29-145504.json`. I did not open Studio.

**Trends.** The brief is current (review by 2026-12-31). No trend changed this review.

## Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `src/server/ZonePropDress.luau:39`, `src/shared/ZonePropPlan.luau:340` | The 8 `PartySeat` seats have `CanTouch` set to `true`. They have no `SitPrompt` and no `CouchSeat` tag. | A player walks between the cabinets and touches a seat. The seat sits the player down without a request. `SeatDress` and `ArcadeDress` forbid this for decor seats. The 2026-11-04 seat lesson requires a Sit prompt. | Set `CanTouch` to `false`. Add the `SitPrompt` and the `CouchSeat` tag as `ArcadeDress.luau:105` does. Add a spec row. |
| Major | `src/server/ZonePropDress.luau:164`, `src/server/LobbyDress.luau:313` | The code moves the die parts by (6, 8). It does not move the invisible collider `Zones/BO_BoardCafe/Landmark_StackedDice`. | In the saved venue, a solid box of 10 x 24 x 10 stays at (-230, 12, 40). A player hits an invisible wall at x -235 to -225, z 35 to 45. All die parts have no collision, so a player walks through the moved die. | Move the collider with the die, under the same `ZoneShifted` guard. The saved venue has the attribute already, so the fix needs its own guard there. |
| Major | `src/shared/ZonePropPlan.luau:185` | The new die position cuts into `BoardCafe/BoardCafeDress/TableSets/TableSet4`. | `Die1` covers x -228.2 to -219.8 and z 43.8 to 52.2. The table set covers x -232.9 to -225.2, z 49.6 to 54.4, height 3.9. The two overlap by about 3 x 2.6 studs. `Die1` and `Die1_Pip4_1` go through the furniture in the V5 room. Acceptance criterion 4 asks for a die that nothing cuts. | Choose a shift that clears the table set, for example less in z. Add a spec that tests the die box against the Board Cafe furniture. Capture V5. |
| Major | `tests/specs/zonepropplan.spec.luau:135-155` | The builder test does not test what its names say. The two `Dress` flags are `false` by default, so `VenueV2.build` dresses nothing. The one call at line 137 is the first run. | No second run occurs. The spec never runs `dressCafe`, the wainscot removal, the die shift or `lowerShape`. `duplicates <= 4` passes with 0 folders. `partyCabinets > 0` passes with 1 cabinet. No test shows that `StationService` calls `setDisplay` on match start and end. A change that moves the die twice passes the suite. | Set the 2 flags to `true` as `doorway.spec.luau:312` does. Call `dress` 2 times. Compare part counts, the die position, the cable length and the exact folder count. Add an L2 scenario for start, forfeit and finish on 1 board table. |
| Major | `src/shared/ZonePropPlan.luau:331-345` | The 2 party tables and 8 chairs are plain cylinders and boxes. | The 2026-11-03 lesson says that a table or a chair must not stay as boxes. The venue preference says "Real things get real meshes". The V7 capture will show box furniture. | Use the existing table and chair meshes, or get a decision from Daniel and record it in the pack. |
| Minor | `src/shared/ZonePropPlan.luau:319` | One balloon cluster goes into the north diagonal wall. | 2 `Balloon` parts at about (209.8, 5.8, -170.4) overlap `Shell/Wall_ShellNorth_92`. | Move the cluster about 1.5 studs into the room. |
| Minor | `src/shared/ZonePropPlan.luau:380`, `:438`, `:457` | Floor rings and glow tape go into other props. | Each of the 7 `CabinetRing` rings goes into its cabinet shell. One ring also goes into `Bin_09`. `GlowTape` at z -4 goes into the shells of `RunEscape_11` and `RunEscape_13`. | Make the cabinet ring smaller or move it forward. Skip the tape where a cabinet stands. Move the bin or the ring. |
| Minor | `src/server/ZonePropDress.luau:111-122` | `setDisplay` hides the full board, not only the pieces. | During a match, the table shows only the tent. The world has no match board, so a spectator sees an empty table. The zone plan says that the pieces hide. | Hide only the piece and bead parts. Keep the frame, the squares and the pits. |

## What I checked and found correct

1. **Match end paths.** `endMatch` is the only code that clears `station.match`. A finish, a forfeit and a player who leaves all use it. `setDisplay(true)` runs there before the `destroy` call. `setDisplay(false)` runs before `match:start()`, so a match that ends at once shows the pieces again. A station without a `BoardDisplay` model has no effect.
2. **Idempotence, fresh build.** I ran the dress 3 times with the 2 flags on. Each run gave 4,060 parts, 40 point lights and 127 seats. The run found 9 tables, the cafe, 15 food wall skins, 7 party cabinets and 13 stools.
3. **Idempotence, code.** `group()` replaces the old model. `ZoneShifted` and `ZoneLowered` stop a second move. The wainscot removal and the icon removal are safe to repeat.
4. **Saved venue backup.** It has 9 `BoardDisplay` models, 9 `TableTent` models, 8 party seats, 64 lights and the 2 guard attributes. It has no `CafeSign_Icon` part and no old board part. The removed wainscot group holds only the 4 wainscot parts in the plan source.
5. **Overlap test.** I found no collision of the new board parts with other parts above 3 table tops. I found no cut of a food stall.
6. **Conventions.** The new files start with `--!nonstrict`. The plan data is a pure shared module with a spec. The new modules use no remote and change no tickets.

## Acceptance criteria

| Criterion | State | Where |
|---|---|---|
| A1: board and pieces on each table | needs Studio | `ZonePropDress.dressTables`. The backup shows 9 of 9. |
| A2: Party Room and Video Alley light and props | needs Studio | `ZonePropPlan.party`, `video` and the light lists. |
| A3: Food Court stalls and walls | needs Studio | `ZonePropPlan.stalls` and `wallSkin`. |
| A4: real sign icon, die and neon shape not cut | not met | The icon exists. The die cuts into `TableSet4`. The neon shape needs a capture. |
| A5: venue audits pass and backup exported | not met yet | The pack reports 1 failed row (`hint_client`) and no run of rehearsal stretches 2 to 4. The backup passed. |

## Missing or untestable criteria

- No criterion covers the new party seats or their behaviour.
- No criterion covers the change of the pieces during a match.
- No criterion covers collision after a prop moves.
- "No view is dark" has no measured limit. The L1 light test uses only the z and y distance on 1 centre line.

## Missing tests

- A second run of the dress with the 2 flags on.
- The `StationService` hide and show calls.
- The die and its collider against the furniture.
- The decor seat rules: `CanTouch` off and a Sit prompt.

## Test plan

I read the working copy of the pack. It has changes that are not in a commit.

| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 | L1 | yes, `zonepropplan.spec.luau` | yes, but see the test finding |
| A1 | L4 (`botseat` hide and show) | owned by the Studio agents | not reviewed |
| A2 to A4 | L4 captures | no evidence | open |
| A5 | L3 and backup | owned by the Studio agents | 1 row failed in the pack, stretches 2 to 4 open |

## Design review lens and quality lessons

I ran `docs/design-review-lens.md` on code and part data only. I had no screenshot and no `frontend-design` skill.

- Question 13 (every object has a reason, no overlap): the die, the collider, the seats, the balloon, the rings and the tape give findings.
- Question 1 and the 2026-11-03 mesh lesson: the box furniture gives a finding.
- Question 8: the new parts use palette tokens. The light colours are raw values in the plan, as the zone plan states them.

I applied these lessons: 2026-11-02 (flaw review), 2026-11-03 (real meshes), 2026-11-04 (overlaps, seats, door clearance) and 2026-11-25 (empty tables).

## Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Fix the 5 Majors, then apply the fix to the saved venue | Review only | `docs/cards/gate-venue-dress.md` | Re-review, then a new backup |
| Captures V5 to V8 | Reported by the builder | same | `scripts/studio/gate-shots.luau` |
| `hint_client` and rehearsal stretches 2 to 4 | Reported in the pack | same | `studio-rehearsal` |

## Re-review: `d53b092` (re-review pass 1 of 2)

Lane: UI · Risk: normal · Trends brief: current

**Verdict: fix first.** 1 Major stays open. It is the known furniture item. No new Blocker and no new Major exist. There are 3 new Minors.

**Checks.** `scripts/check.sh --summary` passed (230,298 checks, 0 failed, 200 spec files). `lune run tests/run zonepropplan` passed (567 checks).

**Method.** I read the fix diff. I tested part boxes in `backups/venue-2026-11-29-150835.json` and compared them with `venue-2026-11-29-145504.json`. I did not open Studio.

| Previous finding | State | Where |
|---|---|---|
| Major: party seats sit a player on touch | fixed | `src/server/ZonePropDress.luau:41`, `:55-68`. The saved venue has 8 seats with the tag and the prompt. `SeatDress.start` connects them. |
| Major: die collider does not move | fixed | `src/server/ZonePropDress.luau:170-178`, `:210-213`. The saved collider stands at (-216, 42). The old saved state moves 1 time only. |
| Major: die cuts into `TableSet4` | fixed | `src/shared/ZonePropPlan.luau:190`. No die part overlaps a table set. The weak test is new finding 2. |
| Major: builder test does not test its names | fixed | `tests/specs/zonepropplan.spec.luau:146-230`. The flags are `true` and a second run occurs. The L2 scenario stays a known open item. |
| Major: box party furniture | not fixed (known open item) | `src/shared/ZonePropPlan.luau:340-352`. The pack records no decision. Use meshes, or record a decision from Daniel in the pack. |
| Minor: balloon in the north wall | fixed | `src/shared/ZonePropPlan.luau:325`. |
| Minor: rings and tape in other props | fixed, except the known `Bin_09` item | `src/shared/ZonePropPlan.luau:331-332`, `:447-453`. No ring or tape overlaps a cabinet shell. |
| Minor: a match hides the full board | fixed | `src/server/ZonePropDress.luau:141`, `src/shared/ZonePropPlan.luau:147`. |

### UI review overlap findings

| UI finding | State | Evidence |
|---|---|---|
| B1: die in the table set | closed | Box test on the new backup. The invisible collider touches `ShelfA` by 0.1 to 0.22 studs. A player cannot see this. |
| B2: bunting through the arch balloon | closed | No flag overlaps a balloon. The string now ties to 1 arch balloon and enters it by 0.35 studs. The plan states this. |
| B3: balloon, rings and tape in other geometry | closed for the listed parts, except `Bin_09` | New finding 1 is a smaller ring overlap. |

The fourth UI Blocker (die cut in the V5 view) is not an overlap finding. It stays open until a V5 capture shows the full die.

### New findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `src/shared/ZonePropPlan.luau:331-332` | The new ring size and offset put ring bars into the boxes of the 14 Brick Buddies seat skins (0.14 to 0.3 studs). The old backup does not have this overlap. | A ring bar can show through a seat base at floor level. The test uses mesh boxes, so a capture must confirm it. | Capture 1 cabinet. If the bar cuts the seat, change `RingDia` or `RingForward`. |
| Minor | `tests/specs/zonepropplan.spec.luau:181-192` | The table set test compares part centres with the collider footprint. It does not compare boxes and it does not count the table parts. On the saved parts, it finds 0 hits at the old die position (-224, 48). | The die can cut into `TableSet4` again and the test can pass. | Compare the die boxes with the table set boxes. Require more than 0 table parts. |
| Minor | `src/shared/ZonePropPlan.luau:134`, `:147` | A Four in a Row cell with a played disc has no `Hole` part. A match hides the disc. | During a match, 8 cells of the frame show no hole. | Make a hole behind each played disc. |

One older fault is also visible in the data. The `GlowTape` strip at z -104 on the west wall is inside `Shell/Wall_VideoWest_49` (0.36 studs). The first commit has it too. Move `TapeZ` or skip that strip.

**Acceptance criteria.** A4: the die is now clear of the furniture. The V5 capture is still necessary. The other states do not change.

**Lessons applied.** 2026-11-02 (flaw review), 2026-11-03 (real meshes), 2026-11-04 (overlaps and seats). No trend changed this review. I had no screenshot, so the design review lens used part data only.

**Outstanding items.** Party furniture meshes or a decision. The `Bin_09` ring. The L2 scenario. The captures V5 to V8. The 3 new Minors and the tape strip.
