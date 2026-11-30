# Card pack: Venue: board games on the tables and no dark or empty rooms
Slug: gate-venue-dress · Trends brief: current
Date: 2026-11-25
Requirements: R-0063
Lane: UI · Product lane: venue · Risk: normal
Agents: builder (Sonnet), code-reviewer, then ui-reviewer Parts 1 and 2

Plan approved by Daniel in chat on 2026-11-25 (4-part plan: research, ledger, tickets, builds). Design: Design run open: `game-designer` and `ui-designer` write the zone plan. Make 1 plan for each zone.

## Requirements covered
| Id | Daniel's words (verbatim when quoted) | Acceptance criterion and its check |
|---|---|---|
| R-0063 | "The tables with board games on them are empty" | Each game table in the Board Cafe shows its board and pieces. A player sees which game each table has. Check: capture of V5 and a count of tables against boards |
| R-0063 | "The tables with board games on them are empty" | The Party Room and the Video Alley have light and props. The audit flags no view as dark. Cabinets or props fill the near and middle view. Check: captures of V7 and V8 |
| R-0063 | "The tables with board games on them are empty" | The Food Court shows food stalls and finished walls. Check: capture of V6 |
| R-0063 | "The tables with board games on them are empty" | The Board Cafe sign shows a real icon. The giant die and the neon shape are not cut. Check: captures of V5 and V7 |
| R-0063 | "The tables with board games on them are empty" | The venue audits pass after the change. The builder exports the backup. Check: `studio-rehearsal` and `venue-backup.luau` fingerprint |

## Preferences and lessons applied
Read `docs/product/preferences/venue.md`, section "Brief slice", before the design run. The binding points:
- Start from the zone in `docs/venue-aesthetic-map.md`. Review with `docs/design-review-lens.md`.
- Real things get real meshes. Inspect each generated model from 4 sides.
- Each prop belongs to its room and has a function.
- The venue lives in the place file. Export the backup after each change.

Lessons: 2026-11-25 (`docs/quality-lessons.md`): "Before any build reaches Daniel, Claude reviews every gate shot itself against the eyes-on checklist".
Findings: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Rules: `docs/ui/principles.md` P22, P23, P24, P25.

## Notes

- **Gate:** a venue edit that changes the live design needs Daniel's yes. Show the zone plan to Daniel before the Studio write.
- NPCs with the same build and hair are Trello card 121. Do not do that work here.
- The "SPORTS ANNEX" door is correct. The annex exists (`docs/cards/remove-west-wing-annex.md`, built W1 to W4). No change.
- Card `gate-g2-shot-states` sets the cameras. This card changes the rooms.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] zone plan |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [x] `eb72853`, fixes `d53b092` |
| Code review (docs/reviews/gate-venue-dress-code.md) | [x] first pass: fix first, 5 Major, 3 Minor |
| Fixes re-reviewed | [x] fix first: 1 Major open (box party furniture), 3 new Minor |
| UI checked, if UI lane | [ ] Part 1: fix first. The builder took V5 to V8. A reviewer did not run Part 2 |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [x] Hand-off below |

## Cause of the empty tables (V5)

`greyOut` in `src/server/VenueV2.luau` deleted the board parts of every station shell (`Square`, `Hole`, `Pit`, `MancalaBoard`, `Frame`). The saved venue had no board part on any of the 9 tables. `ZonePropDress` now adds the pieces after the build.

## Differences from the zone plan

| Item | Plan | Built | Reason |
|---|---|---|---|
| New lights | 31 | 15 (3 food, 6 party, 6 video). The 3 cafe lamps are brighter. No table spots and no lime accents | The venue limit is 64 lights. The venue had 49 |
| Food stalls | north wall | south walls (x -118, x -74 and the diagonal wall) | The north wall is a doorway 40 studs wide |
| Checkers board | 4.8 studs, 60 parts at most | 4.8 studs, 70 parts | 32 squares and 24 discs with rims need 70 parts |
| Mancala | 60 parts at most | 63 parts | 48 beads, 12 pits, 2 stores, 1 board |
| Balloons and bunting | Lime included | no Lime | The aesthetic map keeps Lime for the ball pit |
| Die position | 6 studs or more into the room | 14 studs in x and 2 in z, with its collider | The first position cut a table set |
| Match hide | pieces hide | only pieces and beads hide. The boards and tents stay | Review finding |
| Party chairs | real seats | decor seats with a Sit prompt. A touch does not sit a player | Seat lesson 2026-11-04 |
| Food wainscot | not named | the old wainscot is removed | The new tile band uses the same wall |
| Stations | 3 Brick Buddies, 3 Run and Escape | 7 and 13 are in the live venue. None moved | The plan used an old layout |
| Part budgets | not named | `venue_parts` 5,908, `arcade_parts` 2,326, `boardcafe_parts` 900, `foodcourt_parts` 280, `arcade_lights` 29, `foodcourt_lights` 7 | New parts, measured count plus 5% (lights: exact) |
| Match call | not named | `StationService` calls `ZonePropDress.setDisplay` | 3 lines outside the first file list |

## What I saw

I took the captures on 2026-11-29 in a playtest with gate mode on. The capture call set the shot camera from `tests/golden-shots.json`. I hid the HUD. The first hint card stays in each capture. Folder: `docs/reviews/gate-venue-dress-shots/`.

| Shot | What I saw |
|---|---|
| V5 (`v5-boardcafe.jpg`) | The near tables show Mancala boards, beads and a table tent. The sign shows a die icon and the giant die is whole. The far boards are small and hard to read. The far wall is black. |
| V6 (`v6-foodcourt.jpg`) | 2 stalls show an awning and food icons, and the walls have a red band. The walls are near white. The middle floor is empty and the stalls look flat. |
| V7 (`v7-partyroom.jpg`) | A balloon arch frames 3 Brick Buddies cabinets with stools and floor rings. Balloons and bunting fill the view. The rings look yellow, and the shot cue says Orange. |
| V8 (`v8-videoalley.jpg`) | The Run and Escape cabinets stand in violet light, and mint chevrons and rings lead to them. A blank dark wall fills about 35% of the left side. |
| V2 (`v2-arcade.jpg`) | The compare view. The arena is much darker than the Board Cafe. |

Light decision (PO condition): V5 is brighter than V2. I moved no light from Video Alley.

## Files this ticket will touch
- `src/server/FurnitureDress.luau`, `VenueV2.luau` and the zone dress modules
- `src/shared/FurniturePlan.luau`, `SignStyle.luau`, `ZoneAesthetics.luau`
- venue specs in `tests/specs/`
- `backups/` (venue export)
- the live venue in Studio

## Acceptance criteria
- [ ] Each game table in the Board Cafe shows its board and pieces. A player sees which game each table has [ui] (R-0063). 9 of 9 tables have a board and a tent. V5 shows it for the near tables. The far tables are hard to read (card 408).
- [ ] The Party Room and the Video Alley have light and props. The audit flags no view as dark. Cabinets or props fill the near and middle view [ui] (R-0063). V7 and V8 show light and props. No brightness number exists. V8 has a blank wall on the left (card 408).
- [ ] The Food Court shows food stalls and finished walls [ui] (R-0063). V6 shows 2 of the 3 stalls and the wall band. The walls look flat and near white (card 408).
- [ ] The Board Cafe sign shows a real icon. The giant die and the neon shape are not cut [ui] (R-0063). V5 shows the icon and the whole die. No capture shows the whole neon shape.
- [ ] The venue audits pass after the change. The builder exports the backup [ui] (R-0063). Stretch 1 had 1 failing row (`hint_client`) before the review fixes. Stretch 2 passed 27 of 27 rows after them. Stretches 3 and 4 did not run. Backup exported and restored with the same fingerprint.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L1, L4 | `lune run tests/run zoneprop`; hide and show with `botseat` on `Mancala_1`, `Checkers_1`, `FourInRow_1` | `tests/specs/zonepropplan.spec.luau` | L1 and hide pass. V5 taken |
| A2 | L4 | captures of V7 and V8 | `docs/reviews/gate-venue-dress-shots/` | taken. Verifier open |
| A3 | L4 | capture of V6 | `docs/reviews/gate-venue-dress-shots/v6-foodcourt.jpg` | taken. Verifier open |
| A4 | L4 | captures of V5 and V7 | `docs/reviews/gate-venue-dress-shots/` | die and icon seen. Neon shape not seen whole |
| A5 | L3, backup | `studio-rehearsal` stretch 1; `venue-backup.luau` export, restore, hash | `backups/venue-2026-11-29-150835.json`, `8193 instances hash=2069648696`; rehearsal runs `2026-11-29-214813` and `2026-11-29-215034` | backup pass. Rehearsal: `world` 23 of 23, `stations` 14 of 14, consoles pass, `client_world` 7 of 8. Stretch 2, run `2026-11-30-031957`: 27 of 27. Stretch 3, run `2026-11-30-032516`: `prepare` stopped on sync (`server/Venue`, `shared/VenueText`, R-0064 work) |

## Hand-off
- Done: commits `eb72853` and `d53b092`. I applied the dress to the venue and saved the place (version 714). I did not publish or push. After the fixes, a playtest showed this: on `Checkers_2`, 36 piece parts hide in a match and all 70 parts return. A touch does not sit a player on a party chair.
- Unverified: `hint_client` fails with an empty target. The same row failed one time before this card, with a different target. Stretch 1 did not run again after `d53b092`. Rehearsal stretches 3 and 4 did not run.
- Decisions: the builder sent 4 questions to the PO (lights, part budgets, the `StationService` lines, stall positions) and got no answer. The builder built the recommended answers.
- Files held: none.
- Next session needs: Studio scripts that equal the repo. Then run stretches 3 and 4. Give `camera_position` and `look_at_position` to `screen_capture`: a later `execute_luau` call resets the camera that `gate-shots.luau` sets.
- Outstanding items (Backlog cards): 406 verifier check of the captures V5 to V8. 407 party furniture meshes. 408 board and room views. 409 small faults. 410 rehearsal.
- Also: card 411 covers the backup receiver. A comment on card 375 covers the camera anchor.

## Verdict
Built. The builder saw V5 to V8. The verifier lane did not check them. The re-review keeps 1 Major open (card 407).
