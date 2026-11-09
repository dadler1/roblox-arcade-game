# Card pack: UI design wave follow-ups: board games draw no board, Odds face off centre, How to Play glyph icons, Results card taps, Shop badge over Buy (V1 to V5)
Slug: ui-design-wave-followups · Trends brief: n/a (fixes from a verifier run) · Date: 2026-11-09
Requirements: R-0037, R-0039, R-0040
Lane: UI (Fix lane, short form) · Product lane: ui · Risk: normal (no DataService, ShopService, ProcessReceipt or payout code; board-game rules, TurnGame, remotes and the arcade replay contract untouched)
Source: verifier report `docs/reviews/ui-design-wave-verify.md` (commit 14cbe59), evidence `docs/reviews/ui-design-wave-verify/` (audit-output.md, captures). Builds under test: `docs/cards/ui-window-family.md`, `ui-art-and-content.md`, `ui-board-games-arcade-family.md`.

## Requirements covered
| Id | Daniel's words | Acceptance criteria and checks (from the ledger) |
|---|---|---|
| R-0037 | "I'd like you to do a thorough UI/UX review of each screen in the game ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07); "Approve all, ticket fixes"; "Yes, one fix ticket" (2026-11-09, for the verifier findings V1 to V5) | (1) Menus, Quests, Gift and Aura Battles use one window title and frame style, and Done, Leave, Back and Again buttons are one chunky button family (including the venue Results card) with a lit face centred on the button (check: ui-reviewer R1, R2, R7 on the contact sheet of all four windows plus Results; a mockup approved by Daniel first); (2) Snack item art, Quests goal icons, the 'Wheels' arrow and the ticket glyph in Buy buttons are drawn icons, not emoji or text glyphs (check: Grep of src/client for the emoji and glyph strings returns none; ui-reviewer R3) |
| R-0039 | "I'd like you to do a thorough UI/UX review of each screen in the game ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07); "Approve all, ticket fixes"; "Yes, one fix ticket" (2026-11-09, for the verifier findings V1 to V5) | (1) Each How to Play tile has the cabinet's art or icon, and the wheel list uses the reveal wheel's art at small size (check: ui-reviewer R10 cover-the-words test passes on How to Play; contact sheet); (2) Lists snap to whole rows (Snack Bar, Aura Battles), the Style filter chips stay on one scrolling row, the Shop footer is under 12 words and its primary button is coral (check: audit shows no clipped row label; word count by Grep; ui-reviewer R4, R10 on 401x778 and 750x381); (3) On 401x778 the Shop's BestValue badge does not overlap the Buy tickets button (verifier V5) (check: Studio audit on the Shop x 4 devices reads 0 undeclared overlaps; menulayout spec) |
| R-0040 | "I'd like you to do a thorough UI/UX review of each screen in the game ... Identify overlapping elements, objects that aren't centered ... Then, let me approve the report before you go and make appropriate fixes." (Daniel, 2026-11-07); "Approve all, ticket fixes"; "Yes, one fix ticket" (2026-11-09, for the verifier findings V1 to V5) | (1) Checkers, Four in a Row and Mancala have the arcade-family frame, a balanced layout with no panel touching the screen bottom, and the panel stays inside the area the engine touch controls leave free (check: ui-reviewer R7, R4 on the contact sheet at 4 devices; docs/product/arcade-retro-rubric.md lines A1 to A15 where they apply; Daniel's eyes); (2) Board games show no name-and-portrait box and no face in the turn ring (Daniel, 2026-11-07: yes, remove them); in a 2-player board game the opponent's name stays as plain text (check: Grep of src/client/GameShell.luau and Games/Checkers, FourInRow, Mancala for the portrait box and ring face returns none; ui-reviewer R4, R7 on the contact sheet); (3) On every board game and every device the board itself is visible: squares, pieces and pits are drawn and nothing from the table scenery lies over them (verifier V1) (check: Studio capture of Checkers, Four in a Row, Mancala x 4 devices shows the board; a spec on the layer order (scenery z below the board, Global ZIndex) fails when the lip is moved back above the board) |

## The five findings
- **V1 (R-0040, first: the game is unplayable by sight)** On Checkers (750x381 and 1032x1375) and Mancala (1032x1375) the board is not drawn: the peach `BoardLip` (z 7) and `BoardShadow` (z 6) boxes of `TableScenery` (`src/client/TableShell.luau` around line 256) sit above `Play.Frame.Board` (z 1) and its squares, pieces and pits, because the gui uses `ZIndexBehavior.Global`. All three games share the shell, so assume the same on Four in a Row and on the other devices. Fix: keep the scenery's lip and shadow below the board's layer (or draw them as a frame that does not cover the board's area, for example a border made of four strips), and make the order a tested rule. Captures: `docs/reviews/ui-design-wave-verify/captures/750x381-checkers-board-hidden.jpg`, `1032x1375-checkers-board-hidden.jpg`, `1032x1375-mancala-board-hidden.jpg`. Why the build missed it: the offline layout specs check rectangles, not layer order; add a spec that every scenery piece has a ZIndex below the board and its children in the layers the shell uses.
- **V2 (R-0037)** Wheels list Odds buttons: the lit face (`Rim`) is 11 px right of centre and narrower than the button (54x42 in 84x44; 60x42 in 90x44; 66x50 in 96x52) on all four devices and all three cabinets. Capture: `captures/750x381-wheels-odds-face-offset.jpg`. The face must be centred on the button, same as every other chunky button (those read dx, dy 0.0).
- **V3 (R-0037)** How to Play `More games` and `Back to top` buttons draw the glyphs "❓" and "⏫" (`Icons.luau` fallback table, lines 23 and 25). Replace them with drawn icons plus a word (rule: drawn, never emoji); the Quests toast gift emoji and the lock emoji stay on the Backlog.
- **V4 (R-0037)** Results card on 1032x1375 (stage scale 0.75): Close 33x33 and Done 127x36, under 44 px. This is the earlier finding F7. Compensate the stage scale the way `GameShell._leave` and the seat panel do.
- **V5 (R-0039)** Shop on 401x778: the `BestValue` badge and its label overlap `BuyTicketsSmall` by 358 and 116 px2, undeclared (`src/client/Menus.luau` around line 1111). Move the badge clear of the button, or declare a real layer with a reason if it is meant as a badge on the card and not on the button.

Not in this ticket (Backlog at close-out): drawn key, plaque and icon layers not declared `IntendedOverlap` (V6), arcade pads inside the engine thumbstick (V7), Studio cannot click so Gift, the Goals door, the Odds tap and two-tap Leave are unverified (V8).

## Preferences and lessons applied
Phone landscape first (750x381 binding; the fixes are re-measured on all four devices). Any unintended overlap, clip, off-screen element or tap target under 44 px is a Blocker; text at least 16 px; icons are drawn, never emoji (`docs/product/preferences/ui.md`, `docs/quality-lessons.md`). Add a row to `docs/quality-lessons.md` for V1: a layout spec that checks only rectangles cannot see layers; scenery behind a board needs a layer-order test.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-09 |
| Approved by Daniel (chat 2026-11-09: "Yes, one fix ticket") | [x] 2026-11-09 |
| Built (commit hash) | [x] 2026-11-09: V1 4981c1e, V2 3dc7927, V3 c8ed264, V4 09cddb8, V5 99813ea; reviewer minors in the follow-up commit (R-0037, R-0039, R-0040: built, not verified) |
| Code review (docs/reviews/ui-design-wave-followups-code.md) | [x] 2026-11-09: ready, no Blocker or Major, 4 Minor and 2 Nit |
| Fixes re-reviewed | [x] n/a: no Blocker or Major; the Minors that code could settle were fixed and the touched specs pass |
| UI checked (contact sheet, 750x381, 401x778, 1375x1032 and 1032x1375; rubric R1 to R10) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/TableShell.luau`, `src/shared/TableLayout.luau` (V1 layer order; scenery frame), `src/client/GameShell.luau` only if the layer rule needs it
- `src/client/Menus.luau` (V2 Odds button; V5 BestValue badge), `src/shared/MenuLayout.luau` or `WheelLayout.luau` if the Odds geometry lives there
- `src/client/Menus.luau` How to Play buttons and `src/client/DrawnIcons.luau` / `Icons.luau` (V3 drawn up-arrow and help icons)
- `src/client/Results.luau`, `src/shared/WindowLayout.luau` (V4 stage-scale compensation)
- `src/shared/Config.luau` (named numbers only)
- Specs: `tests/specs/tablelayout.spec.luau` (layer order), `windowlayout.spec.luau`, `menulayout.spec.luau`, `wheellayout.spec.luau`, `drawnicons.spec.luau`
Check `git status` and `python scripts/agent-claims.py status` before claiming: other sessions share the tree. The arcade replay contract specs must not change.

## Acceptance criteria
1. [ui] On Checkers, Four in a Row and Mancala on all four devices the board, squares, pieces and pits are visible; no scenery lies over them (V1).
2. [ui] The Wheels list's Odds buttons have their lit face centred (dx and dy 0.0 within 1 px) on all four devices and all three cabinets (V2).
3. [ui] How to Play's `More games` and `Back to top` buttons carry drawn icons and a word, no emoji glyph; the live emoji scan of the audited screens reads 0 there (V3).
4. [ui] The Results card's Close and Done are 44 px or more on both axes on all four devices, including 1032x1375 (V4).
5. [ui] The Shop on 401x778 reads 0 undeclared overlaps; BestValue does not cover Buy (V5).
6. [spec] V1 is pinned by a layer-order spec and each other fix by a spec; each fails when its fix is reverted (the earlier review's mutation standard: try each on a scratch copy).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 | L1 + L3 | `lune run tests/run tablelayout`; Studio capture of 3 games x 4 devices | spec output; captures | L1 done (tablelayout 1461 checks); L3 capture waits for the verifier |
| 2 | L1 + L3 | `lune run tests/run wheellayout`; audit `Rim` against button centre x 4 devices | spec output; audit | L1 done; L3 waits for the verifier |
| 3 | L1 + L3 | `lune run tests/run drawnicons`; emoji scan of How to Play | spec output; audit | L1 done; L3 waits for the verifier |
| 4 | L1 + L3 | `lune run tests/run windowlayout`; audit tap check on the Results card 1032x1375 | spec output; audit | L1 done; L3 waits for the verifier |
| 5 | L1 + L3 | `lune run tests/run menulayout`; audit on the Shop 401x778 | spec output; audit | L1 done; L3 waits for the verifier |
| 6 | L1 | mutation per fix on a scratch copy | mutation per fix on a scratch copy | done: each fix reverted fails its spec (V1 generator and shell call site, V2 fitFace call, V3 Icons entries, V4 tap size and Results pin, V5 badge parent and threshold) |

## Hand-off
- Done: V1 4981c1e (TableLayout.scenery cuts rim, felt, lip and shadow round the board; layer rule pinned in tablelayout.spec), V2 3dc7927 (UI.fitFace places the Odds face from the live padding), V3 c8ed264 (drawn `down` and `up` icons beside the words), V4 09cddb8 (GameLayout.results `scale`: X, buttons and card grow to 44 px on the glass), V5 99813ea (stacked Best value badge below 500 px wide; lessons row for V1); reviewer-minor follow-up commit (stripe phase, Shop threshold 500, card-in-safe spec). Requirements R-0037, R-0039, R-0040: built.
- Unverified: everything that needs Studio on the new code (`rojo serve`, Accept in the plugin): the board drawn on Checkers, Four in a Row and Mancala x 4 devices (also whether any game child lies outside the board rect), Odds face dx and dy 0 x 4 devices, How to Play emoji scan 0, Results card taps at 1032x1375 (and 750x381), the Shop at 401x778 reads 0 undeclared overlaps with real text widths, felt stripe phase. Known limit: on a window under 750x323 the phone-sideways Results card cannot grow inside the safe area (scale below 1).
- Files held: none, released
- Next session needs: the verifier lane re-checks R-0037, R-0039, R-0040 in Studio against `docs/reviews/ui-design-wave-verify.md` and this pack's Unverified line; only it sets `verified`.
- Outstanding items: V6 (IntendedOverlap on drawn layers), V7 (arcade pads inside the engine thumbstick), V8 (Studio cannot click) stay on the Backlog as the PO listed; no new ones from this build.

## Verdict
ready to approve (approved). One builder session, then a code review, then one re-verify of R-0037, R-0039 and R-0040 (Studio must be on the new code: `rojo serve` and Accept in the plugin). R-0041 still waits for Daniel's eyes on the arcade screens at 401x778 and a scored Basket Toss round.
