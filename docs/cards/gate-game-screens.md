# Card pack: Game screens: frames on screen, readable help, true captured box
Slug: gate-game-screens · Trends brief: current
Date: 2026-11-25
Requirements: R-0062
Lane: UI · Product lane: ui · Risk: normal
Agents: builder (Sonnet), code-reviewer, then ui-reviewer Parts 1 and 2

Plan approved by Daniel in chat on 2026-11-25 (4-part plan: research, ledger, tickets, builds). Design: Design run open: `ui-designer` writes the type and layout lines before the build.

## Requirements covered
| Id | Daniel's words (verbatim when quoted) | Acceptance criterion and its check |
|---|---|---|
| R-0062 | PO finding: the board and Snake frames run off the bottom of the phone screen; the all-capitals pixel help text is hard to read; the captured box shows 6 and 6 pieces at the start of a match. | The board and arcade frames are inside the screen on 750x381, with the bottom border visible. Check: `tablelayout` and `arcadelayout` specs and captures of G1 and G2 |
| R-0062 | PO finding: the board and Snake frames run off the bottom of the phone screen; the all-capitals pixel help text is hard to read; the captured box shows 6 and 6 pieces at the start of a match. | A player can read help text of more than 3 words at 16 px or more. It does not use capitals only in the pixel font. Check: ui-designer type line and capture of G1 |
| R-0062 | PO finding: the board and Snake frames run off the bottom of the phone screen; the all-capitals pixel help text is hard to read; the captured box shows 6 and 6 pieces at the start of a match. | The captured box shows what each side took. It shows 0 at the start of a match, or its label says what it counts. Check: `checkers` spec case and capture of G1 |

## Preferences and lessons applied
Read `docs/product/preferences/ui.md`, section "Brief slice", before the design run. The binding points:
- Phone landscape 750x381 first. Also measure 401x778 and 1375x1032.
- Centred, spaced, fun. Measure the centres of each container and icon in Studio.
- Look at your own screenshots before you report. Fix what you see.
- UI is built in code with `UI.make`. Use `hangout-ui-style` and `docs/ui/principles.md`.

Lessons: 2026-11-25 (`docs/quality-lessons.md`): "Before any build reaches Daniel, Claude reviews every gate shot itself against the eyes-on checklist".
Findings: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Rules: `docs/ui/principles.md` P06, P10, P13, P18.

## Notes

- The arcade style rules of R-0033 stay. Keep one pixel grid. The change for help text is size, case and contrast.
- Find the cause of the 6 and 6 count before you change it. It can be a correct count with a wrong label.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] `docs/ui/gate-game-screens.md` |
| Approved by Daniel (plan, 2026-11-25) | [x] |
| Built (commit hash) | [x] `025c73b`, fixes `adc53dd` |
| Code review (docs/reviews/gate-game-screens-code.md) | [x] ready |
| Fixes re-reviewed | [x] both reviews, pass 1 |
| UI checked, if UI lane | [ ] Part 1 only. Visual gate NOT VERIFIED |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [x] 12 cards |

## Files this ticket will touch
- `src/client/TableShell.luau`, `TableArt.luau`, `ArcadeShell.luau`, `Games/Checkers.luau`
- `src/shared/TableLayout.luau`, `ArcadeLayout.luau`, `GameCopy.luau`
- `tests/specs/tablelayout.spec.luau`, `arcadelayout.spec.luau`

## Acceptance criteria
- [ ] The board and arcade frames are inside the screen on 750x381, with the bottom border visible [spec] (R-0062)
- [ ] A player can read help text of more than 3 words at 16 px or more. It does not use capitals only in the pixel font [ui] (R-0062)
- [ ] The captured box shows what each side took. It shows 0 at the start of a match, or its label says what it counts [spec] (R-0062)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L1 | `tablelayout` and `arcadelayout` specs and captures of G1 and G2 | `docs/reviews/gate-game-screens-shots/` | built |
| A2 | L4 | ui-designer type line and capture of G1 | `docs/ui/gate-game-screens.md`, `docs/reviews/gate-game-screens-shots/` | built |
| A3 | L1 | tally cases in `tablelayout.spec` (no `checkers` spec exists) and capture of G1 | `tests/specs/tablelayout.spec.luau`, `docs/reviews/gate-game-screens-shots/` | built |

## Hand-off
- Done: frames 9 px inside the screen, help text of 2 words in sentence case, a captured tally that starts at 0 and 0. The old "6 and 6" box was a decoration. Commits `025c73b` and `adc53dd`.
- Evidence at 750x381: `GamePanel` 19.8,8.5, size 710.4x306 on G1 and G2. The bottom rim shows in the pixel rows 278 to 280 of the 288 px capture.
- Unverified: Four in a Row, Mancala, Run and Escape, "Jump again", a tally above 0, the overlap audit, tap sizes.
- Files held: none.
- Next session needs: Rojo Connect. Studio got the changed scripts through a script push.
- Outstanding items: 12 Backlog cards, titles start with "Game screens", "Board", "Checkers tally", "Tablet" or "Snake".

## Verdict
Ready to build. Check the captured count first. It can be a real defect.
