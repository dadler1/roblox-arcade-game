## UI review: readable-text (R-0079, commit 73553dc): Pet Book names, toast, claw Skip
**Verdict:** NOT VERIFIED (Part 1 only: code and the builder's captures. No Studio run, no overlap audit, no motion capture). Fix first on 2 Majors below.

Trends brief and lessons rows were not re-read in this pass (Part 1 limit). Say so: not checked.

## Findings
| Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| Major | style / brief | Toast is 334x80 at 750x381, not 520x(40/56/72). Height 80 is outside the brief's 40/56/72 set (cap is 80, so legal, but 4 lines is a column of text). The brief's numbers 3 and 8-layout were not amended | toast, 750x381 (measure.txt line 7) | R9, R8 | Accept the narrower width in writing (the band between the doors is the real limit: `DoorLayout.noticeSpan`), and update the brief to say "width = min(520, 0.8 vw, door band)". Or cut the 111-char server copy to 3 lines. 334 wide is acceptable by itself: the text is 16 px, it fits and it sits under the doors |
| Major | style | Toast text on tablet 1375x1032 is 16 px on two lines in a 520x56 box, although 20 px is allowed and there is room. It reads small next to the 26 px HUD text | toast-1375x1032.jpg | S8, R12 | Try 20 px first on wide screens, fall back to 16 only when lines exceed 3 |
| Minor | style | Toast background looks see-through: the world sign "Aura Arcade" ghosts behind the text at 401x778 (BackgroundTransparency 0.1, Main.client.luau:356) | toast-401x778.jpg | S7 | Set 0 to 0.05 or add a solid inner layer |
| Minor | usability | Pet Book portrait: the 7th card (Hamster Ball) is cut by the panel bottom, rate row not visible. It is a scroll grid, so it is expected, but nothing shows that it scrolls | petbook-401x778.jpg | U5, R12 | Add a scroll hint or end the viewport on a row edge |
| Minor | process | Builder's mockup-versus-build compare and `docs/ui/readable-text-built-*.png` were not made. Captures are in `reports/2026-12-01-readable-text/` as jpg | build report "Unverified" | Gate step 2 | Copy to the `docs/ui/` names on the next pass |
| Not verified | overlap | `overlap-audit.luau` not run on HUD, Pet Book, wheel, Goals, Results after the label floor went to 16 (AC3b). Clipping of other labels is unmeasured | build report | Brief criterion 1, 8 | Log a Backlog card; a Studio run closes it |
| Not verified | motion | Fade hand-off, urgent replace and reduced-motion swap were not seen. Only the queue trace and the `toastqueue` spec exist | build report | RM | `playtest-rig` motion capture of two toasts 0.2 s apart |

No Blocker found in what could be seen: no clipped text, no overlap and no off-screen element in the nine captures; Skip at least 44x44 on all three devices.

## Contact sheet (builder's captures, whole screen; 3 devices x 3 states)
| Device | State | Image | What it shows |
| --- | --- | --- | --- |
| 750x381 | Pet Book | reports/2026-12-01-readable-text/petbook-750x381.jpg | 7 cards, names on 1 or 2 lines centred, rate row inside each card, X top right, clean |
| 750x381 | Toast | .../toast-750x381.jpg | 4-line trophy toast centred under the doors, 334 wide, text readable, no overlap with doors or chips |
| 750x381 | Claw Skip | .../claw-skip-750x381.jpg | Skip is a purple labelled button left of centre in the side column, far from the jump disc |
| 401x778 | Pet Book | .../petbook-401x778.jpg | 2-column grid, names 2 lines, last card cut by panel bottom (scroll) |
| 401x778 | Toast | .../toast-401x778.jpg | 320 wide, 4 lines, slightly see-through over the world sign |
| 401x778 | Claw Skip | .../claw-skip-401x778.jpg | Skip right-aligned under the odds row, clear of the jump button |
| 1375x1032 | Pet Book | .../petbook-1375x1032.jpg | 6 cards in a row, large empty panel area below (7 pets only; real state, not a defect) |
| 1375x1032 | Toast | .../toast-1375x1032.jpg | 520 wide, 2 lines, text small |
| 1375x1032 | Claw Skip | .../claw-skip-1375x1032.jpg | Skip under the odds row, right-aligned in the column, large gap to the jump button |

## Mockup against build (from the brief and html; no built-*.png saved)
| Device | Difference | Accepted? |
| --- | --- | --- |
| 750x381 | Toast 334 wide, mockup 520 | No, needs written acceptance (Major above) |
| 750x381 | Toast 80 tall (4 lines), mockup 40/56/72 | No |
| 401x778 | Toast text 16 px on 4 lines, mockup shows up to 3 lines | No (same copy cause) |
| 1375x1032 | Toast text 16 px, mockup 20 px with 2 lines | No |
| all | Toast icon is a drawn trophy, mockup shows a gold disc | Yes (disc is a placeholder in the mockup) |
| 750x381 | Skip has an icon plus label and a lip; mockup is the same | Yes |

## Rubric
| Line | Result | Measured | Evidence |
| --- | --- | --- | --- |
| R1 | pass | toast vs QuestToast: both r12, 2 px stroke | brief sibling table |
| R2 | n/a | | |
| R3 | pass | drawn icons | captures |
| R4 | pass | Pet Book names centred; toast icon, text and box share centre line 124.0 (builder) | captures |
| R5 | pass | toast under doors, top-anchored, away from thumb corners | 750 capture |
| R6 | pass | Pet Book and claw keep X; toast is a self-clearing exception | captures |
| R7 | pass | same cabinet panel style | captures |
| R8 | fail | see difference list | |
| R9 | partial | n1 pass (16 px floor); n2 pass (148 names fit 2 lines); n3 toast height 80 not in 40/56/72, width fails; n4 and n5 pass in `toastqueue` spec (not re-run here); n6 pass (44, gaps 151/60/325); n7 pass; n8 needs audit | measure.txt |
| R10 | fail (minor) | server toast about 14 to 18 words, over the 6-word budget by design (brief open question 1) | |
| R11, R12 arcade | n/a | | |
| R12 eyes | pass with notes | all nine opened | see contact sheet |
| RM | not verified | | |

## Brief and criteria
| Item | Status |
| --- | --- |
| 0 text under 16 px | needs Studio (audit not run); Pet Book, toast and Skip measured pass |
| 147 names in 2 lines | met (148 names) |
| Toast 40/56/72, under the doors | not met (80, width 334) |
| Toast time and queue rules | met by spec (not re-run) |
| Two toasts in order, third drops, urgent replaces | trace seen for two; third and urgent not seen |
| Reduced motion swap | needs Studio |
| Skip 44x44, 8 px clear, safe area | met on three devices |
| UI.label default 16 | met by spec (not re-run) |

## Overlap audit
Not run. Not audited: all states, all devices.

## Text census
| Surface | words | budget | verdict |
| --- | --- | --- | --- |
| Toast (server copy) | 18 | 6 | over by design, PO decision pending |
| Pet Book card | name + rate | 0 sentences | pass |
| Skip | 1 | 1 | pass |

## Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Overlap audit after the 16 px floor | Part 1 only | docs/cards/readable-text.md | `overlap-audit.luau`, 3 devices, all HUD and menu screens |
| Motion of toast hand-off, urgent and reduced motion | not recorded | same | playtest-rig motion capture |
| Brief update for the 334 px toast | decision needed | docs/ui/readable-text.md | PO accepts in writing |
| Built-image compare files | not saved | docs/ui/ | copy captures to `readable-text-built-<device>.png` |

**Screens not opened in Studio:** all (HUD, wheel, shop, results, quests, Goals).
**Checked on:** Part 1: brief, build report, measure.txt, nine captures. Frontend-design lens: distinctiveness not in scope for a fix card; the toast gains the sticker stroke of its sibling (pass).
**Lessons applied:** none read (not checked).
