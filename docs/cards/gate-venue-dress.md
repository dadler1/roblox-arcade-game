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
| Designed (this pack) | [ ] |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/gate-venue-dress-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/server/FurnitureDress.luau`, `VenueV2.luau` and the zone dress modules
- `src/shared/FurniturePlan.luau`, `SignStyle.luau`, `ZoneAesthetics.luau`
- venue specs in `tests/specs/`
- `backups/` (venue export)
- the live venue in Studio

## Acceptance criteria
- [ ] Each game table in the Board Cafe shows its board and pieces. A player sees which game each table has [ui] (R-0063)
- [ ] The Party Room and the Video Alley have light and props. The audit flags no view as dark. Cabinets or props fill the near and middle view [ui] (R-0063)
- [ ] The Food Court shows food stalls and finished walls [ui] (R-0063)
- [ ] The Board Cafe sign shows a real icon. The giant die and the neon shape are not cut [ui] (R-0063)
- [ ] The venue audits pass after the change. The builder exports the backup [ui] (R-0063)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L4 | capture of V5 and a count of tables against boards | to be set by the builder | open |
| A2 | L4 | captures of V7 and V8 | to be set by the builder | open |
| A3 | L4 | capture of V6 | to be set by the builder | open |
| A4 | L4 | captures of V5 and V7 | to be set by the builder | open |
| A5 | L4 | `studio-rehearsal` and `venue-backup.luau` fingerprint | to be set by the builder | open |

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to build. Daniel must see the zone plan before a live venue edit.
