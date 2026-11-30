# Card pack: Aura Arcade: new public name, no "mog" in player text
Slug: aura-arcade-name · Trends brief: current · Date: 2026-11-29
Requirements: R-0064
Lane: UI · Product lane: ui · Risk: normal
Agents: builder (Sonnet), code-reviewer, then ui-reviewer Part 1

Decided by Daniel in chat on 2026-11-29 (PO 3 session). Design: No design run. The text change is the design. The layout does not change.

## Requirements covered
| Id | Daniel's words | Acceptance criterion and its check |
|---|---|---|
| R-0064 | Public name: "Aura Arcade". Player text with "mog": "Yes, change it (Recommended)" | No player-facing text says "mog" or "Mog Arcade". Aura battles say "aura battle". Internal names do not change. Check: a Lune spec scans the player-facing strings for the word mog |
| R-0064 | as above | Where the game shows its own name, it says "Aura Arcade". Check: grep of `src/` and a capture of each changed screen |
| R-0064 | as above | Daniel renames the place to "Aura Arcade" in Creator Hub at publish. Check: the `Needs Human` Trello card is Done |

## Preferences and lessons applied
Read `docs/product/preferences/ui.md`, section "Brief slice". The binding points:
- One word, one meaning. Use "aura battle" for the player-facing name of the mode everywhere.
- Look at your own screenshots before you report. A longer word can clip a label or a sign.
- Keep internal names: `Mog.luau`, `MogService`, `MogSigns`, the door id `mog`, quest kind `mog`, saved data keys and remote names. Saved data must keep working (the same rule as `SpellVolley` for Bagel Tennis).

Lessons: 2026-11-25 (`docs/quality-lessons.md`): "Before any build reaches Daniel, Claude reviews every gate shot itself against the eyes-on checklist".

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat, 2026-11-29: the name and the text change) | [x] |
| Built (commit hash `693195f`) | [x] |
| Code review (docs/reviews/aura-arcade-name-code.md): 0 Blockers, 1 Major, 1 Minor | [x] |
| Fixes re-reviewed: ready, 0 Blockers, 0 Majors | [x] |
| UI checked: NOT VERIFIED (docs/reviews/aura-arcade-name-ui.md), cards 424 and 427 to 434 | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card (412, 424 to 434) | [x] |

## Files this ticket will touch
- Player-facing strings in `src/client/` (`Mog.luau`, `MogSigns.luau`, `FirstHint.luau`, `Quests.luau`, `Menus.luau`, `Main.client.luau` door label) and `src/shared/` (`GameCopy.luau`, HowToPlay text, `Config.luau` names if any)
- A new spec `tests/specs/playertext_nomog.spec.luau`
- Docs that name the public game: `docs/design.md`, `docs/launch-checklist.md`
- Shared files: `Menus.luau`, `Quests.luau`, `Main.client.luau` and `Config.luau`. Do not run at the same time as `gate-hud-fixes` or `gate-panel-fixes`.

## Acceptance criteria
- [x] No player-facing string says "mog" [spec] (R-0064)
- [ ] The game name shows as "Aura Arcade" where the game names itself [ui] (R-0064)
- [ ] No label, sign or button clips after the change on 750x381, 401x778 and 1375x1032 [ui] (R-0064)
- [x] A `Needs Human` card asks Daniel to rename the place in Creator Hub at publish (R-0064)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 | L1 | `lune run tests/run playertext_nomog` | `playertext_nomog`: 43 checks, 0 failed | pass |
| A2 | L0 | `grep -rn -i "mog arcade" src/ --exclude=VenueText.luau` gives 0 lines | 0 lines at close-out | pass |
| A3 | L4 | captures of the changed screens at 3 sizes | `reports/2026-11-29/aura-arcade-name/` (git ignores the folder). Facade and arena only. | partial (cards 432 to 434) |
| A4 | manual | Trello card 412, label `Needs Human` | card 412 | card filed, open until Done |

## Hand-off
- Files held: none after the close-out commit.
- Studio: the builder pushed `Venue.luau` and `VenueText.luau` into the open place. Nobody saved or published the place.

## Outstanding cards
| Card | Item |
|---|---|
| 412 | Daniel renames the place in Creator Hub at publish. The same card holds the publish check: the live sign shows "AURA ARCADE". |
| 424 | UI Blocker B1: the lobby ceiling hides the facade name (the fault is older than this card) |
| 425 | Old words in the saved venue |
| 426 | Images and store page |
| 427 | UI Major M1: arena screen layout and HIGHLIGHTS column |
| 428 to 431 | UI Minors m1 to m4 |
| 432 | Overlap audit, centres, contrast, capture with no hidden trusses |
| 433 | Scoreboard and ribbon mirrors |
| 434 | Tournament states with long player names |

## Verdict
Built in `693195f`. The UI gate is NOT VERIFIED. Fix card 424 before the next publish, or get approval from the PO for the risk.
