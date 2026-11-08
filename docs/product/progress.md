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
| Build wave status 2026-11-05 | R-0033, R-0024, R-0028 | verifier next | ALL BUILD TICKETS DONE and reviewed offline (R-0024, R-0028, R-0033 `built`; R-0029, R-0030 to R-0032 `built`): kit bff6bf2+46fc0dc, retro art 696d389+aaea77d, shell 9e164b7+2e91bc4, live games fc0843f, 2D replay 0c5ff71+8c43bd4, 3D replay f85d09a+5620637. NEXT: one verifier session (`docs/product/verifier-brief.md`; ids R-0024 R-0028 R-0029 R-0030 R-0031 R-0032 R-0033): Studio on 3 devices, contact sheets, Haiku judge round A1 to A15 (`docs/product/arcade-retro-rubric.md`, all 8+), then Daniel's look; then `po-closeout`. Open for Daniel: six new sound ids (`docs/cards/arcade-hud-juice.md`), delete 15 untracked ART2 files (`art/games/*2*`), bulk image import (Daniel card). Backlog cards at close-out: Snack Drop server-side validation of sent positions (Risk high), StationService rate limit on MatchInput/ArcadeInput (Risk high), sixth replay game contract, sprites-exist message (n1), kit template retro wording, Snack Drop forfeit flush needs a contract edit, stun shown 0.1 s late, Racers far road edge (TrackAhead), portrait tablet scale, G3 minors (1/30 literal, no alive flag in Brick Buddies, resize connections), suite time budget borderline (90.0 s vs 90 s), real Studio stage image count |
| Polish wave status 2026-11-06 | R-0024, R-0033 | PO session (pilot), rotate soon | Verifier run f11e7d8 (`docs/reviews/arcade-refresh-verify.md`): R-0028 to R-0032 VERIFIED; R-0024 and R-0033 FAILED (overlap audit, Haiku judge 3 to 4, findings F1 to F9), back to `ticketed`. Daniel approved the polish wave (F1 to F6, F8). DONE and re-reviewed: `arcade-polish-overlays` cf8bda9+5e7eb6a (tournament banner chip, audit marks, Leave 44 px), `arcade-polish-live` b0509b0+7276b39 (intro cards, Bagel table, meter labels; Basket Toss payout safety proven). `arcade-polish-fieldsize` 538496c+4e28f36+810b36e DONE and re-reviewed 2026-11-07 (Daniel decided the measure: screen share 85+ and field 85+ of the shorter side; R-0024 and R-0033 `built` again). NEXT: a second verifier session (card proposed) (new Studio captures, Haiku judge with the banner closed, A1 to A15 every line 8+), then Daniel's look (his own look is still open for R-0033 criteria 1, 3, 4, 13), then `po-closeout`. Open for Daniel: six new sound ids (`docs/cards/arcade-hud-juice.md`), delete 15 untracked ART2 files (`art/games/*2*`), bulk image import (Daniel card). Outstanding items for Backlog cards at close-out (besides the list in the 2026-11-05 row): Bagel intro hold not tied to ServeDelay and its spec anchor, POWER label overlap audit unrun, Basket Toss unpinned lines (client power doubled, ready(t) guard), F7 score-above-zero rounds for Basket Toss and Mountain Racers, F9 venue Results card pills and avatar circle (outside the arcade shell), heart and flame with a real streak on screen, polish-1 chip restore on real exits in Studio; also: Run and Escape on 750x381 at 82.5 percent field fill is on no allow-list (confirm the exemption or add it), Snack Drop shelves (60 to 80 instances) not counted against StageBudget, Studio here cannot render ViewportFrames so Racers and Snack Drop 3D arenas are in no capture (Daniel's look in a real session needed), fuzz.scenario VenueWheelWin 'Flex changed 10 -> 20' (possible real bug, suite-speed session finding) |
| UI review wave 2026-11-08 | R-0034 to R-0041 | PO session (pilot), rotate soon | Daniel asked for a whole-game UI/UX review; session ui-review (c85d4fc) wrote `docs/reviews/ui-review-2026-11-07.md` (41 findings: 11 Blocker, 11 Major, 19 Minor; private Artifact) and Daniel approved all of it ("Approve all, ticket fixes"). Decided by Daniel: board games lose the name-and-portrait box and ring face (UI-34); arcade tablet cells accepted, phone bands get play space (UI-37). Eight requirements R-0034 to R-0041 `ticketed` into seven packs: `ui-fix-hud-stepaside` (T1, run first), `ui-fix-sizes-and-overflows` (T2+T3, second), `ui-hud-tablet-scale` (T5), `ui-window-family` (T4), `ui-art-and-content` (T6), `ui-board-games-arcade-family` (T7, after T2+T3), `ui-arcade-followups` (T8, replay contract untouched). NEXT: (1) render and Haiku-judge the four mockups in `docs/ui/ui-*.html` (no design agent could render them; process.md judge rule); (2) put the design questions in each pack Verdict to Daniel (about 21 in all; Style chips scroll conflicts with his 2026-11-04 no-sideways-scroll rule); (3) `po-dispatch` plan to Daniel: T1 and T2+T3 are Fix packs and can start after he approves the plan (shared Config, Menus, GameShell, Doors: serial); (4) the review's not-covered list (first hint, toasts, Perks, Sprint, tournament Join and bracket, Leave confirm, aura chip rungs, Mog cutscene and battle screens, venue signage) is a second review pass for Backlog cards at close-out. Outstanding for close-out: UI-15 Prizes placeholder art waits for final catalog items; the audit tool could not install through HTTP in Studio (kit not run as files). |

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
