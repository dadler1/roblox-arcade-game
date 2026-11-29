## UI review: venue dress, commit `eb72853` (R-0063, `gate-venue-dress`), Part 1

**Verdict: fix first.** There are 4 Blockers, 7 Majors and 6 Minors. The visual gate is **NOT VERIFIED**. I did not open Studio, and no capture after the change exists. The card must not get a tick in its status table.

Trends brief: current (review by 2026-12-31). The brief has no point on venue dress.

**Method.** I read `ZonePropPlan.luau`, `ZonePropDress.luau`, the zone plan, the map rows and the golden shot list. I took positions from `backups/venue-2026-11-29-145504.json`. I projected the cameras of V5 to V8 by hand (field of view 70, capture size 1146 x 860). I matched this projection to the 2026-11-24 captures first. Each camera value is an estimate of about 3 studs. A capture must confirm each screen result.

**Camera estimates after the change** (x, z): V5 (-192, 80), V6 (-92, 68), V7 (194, -150), V8 (212, -43). All have height 5.5 and look toward -Z.

## Findings

| Severity | Type | Issue | Where | Rule | Suggested fix |
|---|---|---|---|---|---|
| Blocker | overlap | The moved die cuts into the table set. `Die1` covers x -228.2 to -219.8 and z 43.8 to 52.2. `TableSet4` covers x -232.9 to -225.2 and z 49.6 to 54.4. The common volume is about 3.1 x 2.6 x 3.9 studs. | Board Cafe, `ZonePropPlan.luau:185` | No overlap, A4 | Use a shift that clears the table set. Add a spec. |
| Blocker | overlap | Bunting line 2 (z -164) goes through the balloon arch. `ArchBalloon` is at (201.5, 15.3, -164) with radius 1.1. A `BuntingFlag` is at (202.4, 15.4, -164), 0.9 studs from the ball centre. The string at y 16.1 also enters the ball. | Party Room, `ZonePropPlan.luau:320-322` | No overlap | End the line before x 199, or move it in z by 3 studs or more. Add a spec. |
| Blocker | overlap | Small props go into other geometry. One balloon at (209.8, 5.8, -170.4) enters the north diagonal wall. The cabinet rings enter the cabinet shells by about 0.45 studs. The code review also reports a ring in `Bin_09` and tape in `RunEscape_11` and `RunEscape_13`. | Party Room, Video Alley | No overlap | Move the balloon 1.5 studs. Make the rings smaller. Skip the tape behind cabinets. |
| Blocker | criterion | The die is still cut in V5, and the shift makes the cut larger. The front left corner projects to x -150 px or less. The die moved 8 studs toward the camera and only 6 studs toward the centre. It shows in full only at an aspect of about 1.85 or wider. | V5, 1146 x 860 | A4 "the giant die is not cut" | Move the die toward the room centre in x and keep z near 40 to 44. Capture V5. |
| Major | criterion | V5 cannot show 9 tables. The camera sees only the Four in a Row rug. The Checkers and Mancala rugs (z 87 to 109) are behind it. The near upright frame (x 805 to 990 px) hides the far right table (x 871 to 955 px). At most 2 of 9 boards show. | V5 | A1 | Move the V5 camera to see all 3 rugs, or add 2 shots. Count the boards in Studio. |
| Major | usability | Checkers and Mancala are not readable from 30 studs. At eye height 5.5 on a 381 px high phone, the Checkers board is about 44 x 4 px and a disc is about 2 px high. At eye height 12 it is about 44 x 13 px. A Mancala bead is about 2 px. The tent is about 11 x 10 px, and its icons are 2 to 4 px. No name sign exists, because the builder removes `Label`. Four in a Row is readable (about 38 x 33 px). | Board tables | Zone plan "visible from 30 studs", A1 | Give each table a raised pictogram of 2.5 studs or more, high enough to see from the aisle. |
| Major | composition | V7 cuts the new upper dress. The flags at z -164 show only their lower part at the top edge (flag bottom near y = 17 to 90 px for a camera at z -150 to -147). The arch leaves the frame at the top, then goes off to the right. Only 1 of the 3 arc cabinets is in view. `Table1` and 4 of the 6 balloon groups are outside the frame. The left third has little content. The lowered Memphis shape is now in full view. | V7 | A2, zone hero "the arc under a balloon arch" | Move the V7 camera back and aim it at the arc. Lower the bunting to y 13. |
| Major | composition | The V8 middle view stays thin. Only floor chevrons are in the centre. The light-lock baffle hides the west panel at z -92. The west panel at z -34 is behind the camera. One east panel shows, next to the arc cabinets. The lock frame (about x 120 to 340 px) is the largest new object. | V8 | A2 "fill the near and middle view" | Capture V8. Move one west panel to z -80 or less hidden places, and add one prop in the middle view. |
| Major | gate | The dress changes the zone bounds, and `gate-shots.luau` takes the camera from these bounds. V6 moves about 5 studs west and 10 studs toward -Z. V7 moves about 6 studs west. V8 moves about 12 studs toward +Z. The before and after captures do not show the same view. | `scripts/studio/gate-shots.luau:40-55` | R-0055 stable shots | Give each venue shot a fixed anchor, or exclude the `ZonePropDress` folders from the bounds. |
| Major | design | The lights differ from the plan that Daniel approved. The build has no table SpotLight (plan 9), no Lime stool light (plan 3) and 3 food lights (plan 4). The cafe lamps have range 36 (plan 18). There are 15 new lights, not 31. The saved venue has 64 lights, which is the cap, so the other lights do not fit. | Zone plan V5, V6, V8 | Decisions 2026-11-25 | Record the change in the pack and ask Daniel. Check that no view is dark in a capture. |
| Major | design | The bunting strings end in open air at x 172, 204, 162 and 222. No post or wall holds them. | Party Room | Lens question 13 | Run the strings from wall to wall, or add posts. |
| Minor | composition | The ice cream cone hides about half of stall 1 in V6 (stall at x 230 to 375 px, cone to about x 310 px). Stalls 2 and 3 show in full. | V6 | A3 | Move the V6 camera 5 studs east. |
| Minor | style | The Board Cafe uses tokens outside its map row: `Violet` frames (4.2 x 3.6 studs), `Lime` and `Lilac` beads, `Coral` pieces. `Memphis_PartyRoom_03` is neon Lime (old part) and now sits in the V7 view. The map keeps Lime for the ball pit. | V5, V7 | Venue map | Update the map row, or use `Sun` and `Blush`. Recolour the shape. |
| Minor | style | An `Ink` disc on a `Plum` square has a contrast of about 1.35:1. Only the thin `Peach` rim separates them. | Checkers | S7 | Make the rim wider. |
| Minor | design | Players walk through the stall counters. The stall neon strip hangs 0.05 studs below the valance with no support. The stalls look like places to buy but have no prompt (the plan accepts this). | Food Court | Lens question 13 | Make the counter solid. Move the strip up. |
| Minor | alignment | The chevrons are at x 212. The `VideoSpine` aisle centre is x 214. The chevrons sit 2 studs off the aisle strip. | Video Alley | R4 | Use x 214. |
| Minor | clearance | The chairs of `Table1` enter the `PartyWalk` lane by about 0.5 studs. The balloon group at (170, -171) stands in a reserved Shuffle Slide slot. | Party Room | Clearance | Move each by 1 to 2 studs. |

### Open findings from the code review (not in my counts)

`docs/reviews/gate-venue-dress-code.md` reports 3 more faults that a player can see. The invisible die collider stays at (-230, 40). The 8 party seats sit a player on touch. The party furniture is box furniture. I confirm the die and table set overlap from the backup. I did not check the other 3.

## Numbers that hold

| Check | Result |
|---|---|
| Board parts stay on the 6 x 5 table top, tents clear the boards | Pass |
| 9 boards and 9 tents in the saved venue, no old board part | Pass |
| Cafe sign icon (3.8 studs) fits between the tube and the name plate (gaps 0.25 to 0.56) | Pass. Check the neon disc glow on the die face in a capture. |
| Food stalls clear the south door (3 studs or more) and each other | Pass |
| Arch bottom y 8.9, bunting bottom y 14.7, lock head y 9.6 (limit 8.5) | Pass |
| Light-lock opening between the posts 9.1 studs (limit 8) | Pass |
| Memphis shape top near y 15 (limit 19) | Pass |
| Cabinet rings (diameter 7, pitch 8 or more) and stool rings do not overlap each other | Pass |
| Palette: Food Court, new Party Room props and Video Alley props use their row tokens | Pass |
| Venue lights 64 (budget 64) | Pass, no spare light |

## Does each golden camera see the new props?

| Shot | In view (estimate) | Not in view or cut |
|---|---|---|
| V5 | Sign icon (about 53 px), 2 Four in a Row boards | All Checkers and Mancala boards, 1 Four in a Row board, die cut |
| V6 | Wall bands, stalls 2 and 3, half of stall 1 | Rest of stall 1 |
| V7 | `Table2`, 1 cabinet and ring, 2 balloon groups, part of the arch, Memphis shape | Bunting mostly cut, 2 arc cabinets, `Table1`, 4 balloon groups |
| V8 | Chevrons, lock frame, 1 east panel, glow tape, far cabinets | 2 west panels, most near cabinets |

## Contact sheet

| Device | State | Image | What it shows |
|---|---|---|---|
| desk | V5 before | `docs/releases/2026-11-24-finalB/shots/venue-boardcafe.jpg` | Empty tables, grey icon, die cut at the left. The die is centred in the left part and cut. |
| desk | V6 before | `docs/releases/2026-11-24-finalB/shots/venue-foodcourt.jpg` | Grey walls, large cone at the left, no stall. |
| desk | V7 before | `docs/releases/2026-11-24-finalB/shots/venue-partyroom.jpg` | Dark empty wall, 1 cabinet, shape cut at the top. |
| desk | V8 before | `docs/releases/2026-11-24-finalB/shots/venue-videoalley.jpg` | Dark corridor, cabinets far away. |
| all | after the change | none | NOT VERIFIED |

**Mockup against build.** No venue mockup exists. NOT VERIFIED.

## Rubric

| Line | Result | Evidence |
|---|---|---|
| R1 to R3, R6, R10, R11, A1 to A15, RM | n/a | No screen UI, game screen or motion changed. |
| R4 | Fail | Chevrons 2 studs off the aisle centre. |
| R5 | Pass (numbers) | Door and head clearances above. |
| R7 | NOT VERIFIED | No capture. |
| R8 | NOT VERIFIED | No mockup. |
| R9 | Fail | 30 stud readability, die cut, light plan. |
| R12 | NOT VERIFIED | I opened only the captures from before the change. |
| V1 to V8 (venue visual guide) | NOT VERIFIED | Needs Studio. |

**U and S lines, reference screens:** not scored. Needs Studio.

**Overlap audit.** I checked numbers only. The 3 overlap findings are above. I did not test every part pair. `overlap-audit.luau` covers screen UI and does not apply here.

**Text census.** The commit adds no words.

## Design review lens

| Question | Result |
|---|---|
| 1 grounded | Finding: off-row tokens in the cafe |
| 2 one hero | Finding: V7 arch cut |
| 3, 5, 6, 12 type, motion, copy | n/a: no text or motion |
| 4 structure | Pass |
| 7 tokens, then critique | Pass for tokens. Critique needs captures. |
| 8 one palette | Finding: light colours are raw values in the plan |
| 9 quality floor | Finding: overlaps and contrast |
| 10 generic defaults | Finding: box tables and chairs (code review) |
| 11 same game | NOT VERIFIED |
| 13 reason for each object | Finding: overlaps, floating strings |
| 14 populated and complete | Finding: V8 middle view |

## Brief and criteria

| Item | State |
|---|---|
| A1 boards visible, game clear | Parts exist (9 of 9). Readability and V5 count not met by numbers. |
| A2 light and props in Party Room and Video Alley | At risk. Needs Studio. |
| A3 stalls and walls | Likely met. Needs Studio. |
| A4 sign icon, die and shape not cut | Not met (die). Icon and shape likely met. |
| A5 audits and backup | Backup exists. Audits need Studio. |

## Outstanding items (the main session logs each as a Backlog card)

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Fix 4 Blockers and 7 Majors, apply to the saved venue | Review only | `docs/cards/gate-venue-dress.md` | Re-review and new backup |
| Visual gate NOT VERIFIED (V5 to V8, 3 player height shots, V1 to V8 checklist) | No Studio | same | Part 2 with captures |
| Stable venue shot anchor | Tool fault | `docs/cards/visual-release-gate.md` | 2 equal captures before and after a prop change |
| Light plan change needs a decision | Plan differs | zone plan | Answer recorded in the pack |

**Screens not opened:** all screens after the change, and all device captures. **Checked on:** Part 1 only.

**Lessons applied:** 2026-11-01 polygon look, 2026-11-02 flaw review, palette and no overlap rows, 2026-11-03 real meshes, 2026-11-04 prop spacing and door clearance, 2026-11-25 eyes-on checklist.

**Report checks:** I had no shell. I did not run `scripts/ste-lint.py`. I did not claim or commit this file.
