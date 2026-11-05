# PO progress note

The hand-over between PO sessions. The PO updates it at every dispatch, close-out and rotation; keep it under 60 lines. Last updated: 2026-11-04 by PO pilot session (intake of the arcade refresh done).

## State

First PO session (pilot) is running; no wave has been dispatched. Intake of the arcade games refresh is recorded: R-0024 (updated), R-0028 (objectives) and R-0029 (kit) are `clarified`. Run `python scripts/ledger.py summary` for the counts; none is `verified`.

## In flight (other sessions, not PO waves)

| Work | Requirement | Owner session | Note |
| --- | --- | --- | --- |
| Full roof (uncommitted RoofPlan, roof-audit, roof-apply) | R-0018 | `full-roof` | code review is fix first; no card pack yet |
| Games UI refresh: image assets, shell skin | R-0024 | `games-ui-assets` | `docs/cards/arcade-games-refresh.md`, D1 to D10 approved 2026-11-04, build held until Daniel says go |
| `arcade-kit` (group A) | R-0029, R-0024 | done: `bff6bf2` + fixes `46fc0dc`, Risk-high review passed | R-0029 `built`. Outstanding for close-out (Backlog cards): sixth replay game has no contract (incl. score-literal half); `sprites-exist` failure does not name the sheet/rect (n1); template wording for the retro art (R-0033); no server rate limit on `MatchInput`/`ArcadeInput` in `StationService.luau:740-762` (Risk high, outside this diff); score-equality run needs Studio (verifier) |
| `arcade-art2` (group A) | R-0024 | session local_7dd1c28e, wrapping up | SUPERSEDED 2026-11-04 by `arcade-retro-art` (R-0033); sticker sprites `f47ed4e` not uploaded |
| Build wave B0 to E | R-0033, R-0024, R-0028 | not started until dispatched | Mockup v9 APPROVED 2026-11-04 (judge round 4 failed on 8-per-line; defects go to the build). Order: B0 `arcade-retro-art` (pixel sprites), B `arcade-hud-juice`, C `arcade-live-finish`, D `arcade-replay-2d`, E `arcade-replay-3d` (D and E Risk high), then the verifier. Each built screen is judged by the rubric loop (`docs/product/arcade-retro-rubric.md`) in Studio before Daniel looks |

## Next

1. **Pilot wave: arcade games refresh.** Intake done (R-0024, R-0028, R-0029 `clarified`, now `ticketed`). Six tickets, packs `docs/cards/arcade-*.md`: `arcade-kit` and `arcade-art2` (group A, parallel), then `arcade-hud-juice` (B), `arcade-live-finish` (C), `arcade-replay-2d` (D, Risk high), `arcade-replay-3d` (E, Risk high). K2's designer brief is `docs/ui/arcade-hud-juice.md`. Build HELD until Daniel says go; dispatch plan shown in chat. R-0027 (more games) comes through the kit.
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

## PO kit additions (2026-11-04)

R-0030 hand-off note, R-0031 Studio queue (`studio-lock.py status`), R-0032 hub and spoke are built (`dab531a`, pack `docs/cards/po-kit-handoff-queue-hubspoke.md`) and wait for the verifier.

- 2026-11-04: Daniel's retro direction R-0033 (Pac-Man, Galaga, Pong, Donkey Kong; nothing flat) reverses D4. Layout change of the first K2 brief (plate width = rail width) was NOT approved. Open for Daniel: approve the retro mockup, the six new sounds, then "go" for B0 to E (his earlier "go" for the whole wave stands unless he says otherwise).
