## UI review: Shop, Medium pack tag (R-0065, commit 139feaa) - Part 1 only

**Verdict** - Code is ready. The visual gate is NOT VERIFIED. No Studio run happened, so there is no contact sheet and no overlap audit. Criterion A2 (captures at 3 sizes) stays open.

I could not run `git show`. I read the current files: `src/client/Menus.luau` lines 1040 to 1190, `src/shared/WindowLayout.luau` lines 158 to 202, and `tests/specs/menulayout.spec.luau` lines 239 to 284.

| Severity | Type | Issue | Where | Rule | Suggested fix |
|---|---|---|---|---|---|
| Minor | style | The tag frame is still named `BestValue`, but it now shows the bonus | `Menus.luau:1143` | Naming | Rename to `PackTag`. Check that no script or spec reads the old name. |
| Minor | usability | `shop.spec.luau:128` checks the tag with source-text matching. It does not build the row, so it cannot catch a layout break. | `tests/specs/shop.spec.luau:127-129` | Tests | Keep it. The width check in `menulayout.spec.luau` covers fit. |
| Minor | usability | The fit model uses 8 px for each character at 16 px. It is only an estimate. | `menulayout.spec.luau:244-246` | R4 | The 3-size capture closes this. |

No Blocker. No Major.

**Checks asked for**
| Check | Result | Evidence |
|---|---|---|
| Tag fits at 750x381, 401x778, 1375x1032 | Pass in the model. Needs Studio to confirm. | Spec width 112 + 8 + 96 = 216 px against the words column. The spec covers 7 widths and 3 devices. The tag frame uses `AutomaticSize.X` and is never wrapped. |
| Text 16 px or more | Pass | `TextSize = Config.UIKit.MinText` (16), `Menus.luau:1156`. The tag height is `subH`, up to 24 px. |
| No urgency words | Pass | "+50 bonus" states a fact. No timer. |
| Only Medium is tagged | Pass | `bestValue` needs strictly more tickets per Robux than every other pack. `bonusTickets` returns nil for Small (spec line 164) and on a tie (line 165). Falls back to "Best value" only when the bonus is under 1 ticket. |
| Restricted accounts see no packs | Pass | `shop.restricted` shows a message and returns before the list is built (`Menus.luau:1044-1047`). |
| Contrast (S7) | Pass | `OnPrimary` is `Ink` on `Accent` gold. Dark on gold is high contrast. |
| Tokens (S1) | Pass | `UI.Colors`, `UI.Font`, `UI.corner(6)`, `UI.stroke(Outline, 2)`. No `Color3.fromRGB`. |
| Dismiss (R6) | n/a | No new surface. |
| Text budget (R10) | Pass | The change swaps one 2-word tag for another. No words added. |
| Rounding is safe | Pass | `math.floor` means the tag never claims more than the grant (spec lines 166-167). |

**Contact sheet** - NOT VERIFIED. No capture was taken.
**Mockup against build** - NOT VERIFIED. No build capture exists.
**Rubric** - R1 to R5, R7, R8, R12: needs Studio. R6, R10: pass. R9: the tag-fit numbers hold in the model only.
**Overlap audit** - not run.
**Text census** - Shop row: "+350 tickets" and "+50 bonus". Within budget.

**Brief and criteria**
| Item | Status |
|---|---|
| Only Medium shows `+50 bonus` (code) | met |
| No text clips at 3 sizes (`[ui]`) | needs Studio |
| Medium gives 350 tickets, Small 100 | not in my scope (see the code review) |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Shop captures at 3 sizes and overlap audit | No Studio in Part 1 | `docs/cards/medium-pack-bonus.md` (A2) | A Part 2 run: Shop on 750x381, 401x778, 1375x1032, plus `overlap-audit.luau` |

**Screens not opened** - Shop (all 3 devices), restricted message, Shop with a Small-only list.
**Checked on** - Part 1 only (code and specs read). No Studio.
**Lessons applied** - none found that touch this task. I did not open `docs/quality-lessons/ui-reviewer.md`.
