# PO progress note

The hand-over between PO sessions. The PO updates it at every dispatch, close-out and rotation; keep it under 60 lines. Last updated: 2026-11-04 by PO pilot session (intake of the arcade refresh done).

## State

First PO session (pilot) is running; no wave has been dispatched. Intake of the arcade games refresh is recorded: R-0024 (updated), R-0028 (objectives) and R-0029 (kit) are `clarified`. Run `python scripts/ledger.py summary` for the counts; none is `verified`.

## In flight (other sessions, not PO waves)

| Work | Requirement | Owner session | Note |
| --- | --- | --- | --- |
| Full roof (uncommitted RoofPlan, roof-audit, roof-apply) | R-0018 | `full-roof` | code review is fix first; no card pack yet |
| Games UI refresh: image assets, shell skin | R-0024 | `games-ui-assets` | `docs/cards/arcade-games-refresh.md`, D1 to D10 approved 2026-11-04, build held until Daniel says go |

## Next

1. **Pilot wave: arcade games refresh** (`docs/cards/arcade-games-refresh.md`). Intake done (R-0024, R-0028, R-0029 `clarified`). Next: tickets (K1, ART2, K2, G3, G4, G5), plan to Daniel, his "go", dispatch. R-0027 (more games) comes through the kit.
2. **Verifier wave for the debt of 2026-11-04:** R-0004, R-0006, R-0020 (UI gate never run), R-0015 (`door-clearance.luau` on the saved venue), R-0021, R-0022 (rehearsal). One verifier session, one Studio stretch per group.
3. `arena-crowd-diversity` (R-0013) is approved and not started.

## Open decisions (ask Daniel in chat)

- R-0026: remove the Show Lounge, Jam Rooms and Sky Climb: which annex, fate of the DJ, dancers, music, the Sky Climb achievement. This may make R-0023 (lounge guests) moot.
- R-0025: confirm the proposed acceptance criteria for the aura battle UI.
- Trello vs repo as source of truth (applied: repo; Trello is a view) and unattended waves after plan approval (applied: yes). Both are defaults until Daniel says otherwise.

## Backlog cards

Daniel's open tasks and the batch's leftovers are Backlog cards 104 and 111 to 122 (table: the session notes folder, `trello-card-ids.md`).

## Gaps the back-fill found

- Requests that went to sessions as direct briefs have no card pack of their own; their tickets point at the batch pack or a report (`retrofit` in the ledger). The roof and the arcade floor need real packs if touched again.
- Most of Daniel's words are known only as the pack's one-line summaries or the quotes in the lessons rows; `verbatim: false` marks those. From now on intake records his message as sent.
