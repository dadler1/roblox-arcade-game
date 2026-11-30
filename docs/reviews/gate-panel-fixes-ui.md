## UI review: Results, Shop, wheel reveal, Daily goals (card gate-panel-fixes, R-0061, commit 12dc292)

**Verdict: fix first.** Part 1 only (code and saved captures). 1 Blocker, 4 Major, 7 Minor. The Studio part is NOT VERIFIED, so this card cannot be ticked done.

The white background is a known Studio draw fault of this day. It is not a finding. HUD and venue are out of scope.

### Findings

| Severity | Type | Issue | Where | Rule | Suggested fix |
|---|---|---|---|---|---|
| Blocker | overlap | "Regulars count" does not fit in its goal row. By the code, the label ends 0.8 px below the 88 px row and covers 1.8 px of the progress bar row. The capture shows it on the row edge, with no margin. | `src/client/Quests.luau:738-748`; goals-open, tablet | R4, U5, no overlap | Give the title, bar and tag fixed boxes whose sum is 72 px or less. Add a spec. This code is possibly older than the commit (diff not read). |
| Major | style | The "+10" group sits at the left of the gain stub. Left space is about 11 px. Space to the dashed line is about 50 px. The mockup centres the group. | `src/client/Results.luau:167`, `src/client/UIArcade.luau:392-408`; results, all devices | R4, R8, R12, P12 | Centre the icon and number between the left edge and the dashed line (a centred group for the gold stub). |
| Major | style, usability | The shelf glyph before "Pets 2/58" is an emoji. It draws as a dim, dark red smear that a player cannot read. `paw`, `hat` and `wings` are all emoji entries. | `src/client/WheelMenu.luau:1270`, `src/client/Icons.luau:58-60`; reveal, all devices | R3, S4, S7, P19 | Draw the three icons in `DrawnIcons` (`CategoryIcons` has a paw), or remove the glyph. Probably older than the commit. |
| Major | usability | "Any 3 days" touches the three goal circles. Gap is 0 px: circles end at y 78, the label starts at y 78 (card height 120, padding 12). | `src/client/Quests.luau:835-855`, `src/shared/WindowLayout.luau:232`; goals-open, portrait | R4, R12, spacing scale | Set the portrait weekly card to 128 or more, so the gap is 8 or more. Add a spec for the gap. |
| Major | style | The unlocked Goals panel shows about 29 words (31 on tablet). The limit is 20. "GOAL DAYS", "Goals on 3 days" and "Any 3 days" say almost the same thing. The brief text budget omits this state. The copy is probably older than the commit. | `src/client/Quests.luau:819-855`; goals-open, all devices | R10, U9, P13 | Remove "GOAL DAYS" and "Any 3 days". Shorten the footer line. If goal texts count as names, the PO can record an exception. |
| Minor | style | The reveal card edge and the button edges differ by about 3 to 4 px on each side. | reveal, all devices | P04 | Make the visible outline widths equal. |
| Minor | style | Goal titles use a different text size in sibling rows. The long title shrinks (portrait: about 16 px against about 18 px). | `Quests.luau:710-719`; goals-open, land and port | R1, one size for each type | Use one fixed title size for all rows. |
| Minor | usability | The "Regulars count" note shows only on the large layout. Phone players do not see it. | `Quests.luau:738` | U7 | Show it on all layouts, or remove it. |
| Minor | style | The Shop loading state shows one "Loading…" row. The brief asks for two blank rows. The footer then moves down when the packs arrive. | `src/client/Menus.luau:999` | R8, brief States | Add two placeholder rows. |
| Minor | style | Unlocked Goals has no coral button. P02 asks for exactly 1 on a panel. The brief records an exception only for the Shop. | goals-open | P02 | PO records an exception, or one "Go" becomes coral. |
| Minor | style | A thin light blue line splits a blue wedge near the bottom of the tablet wheel. The wheel art is not new. | reveal, tablet | R7 | Examine the wedge dividers. |
| Minor | test | The fitted Results spec uses only gain 1234. No fitted case holds the 1,234,567 gain. | `tests/specs/windowlayout.spec.luau:350` | U7 | Add the large gain to the fitted loop. |

### Eyes on each capture
All paths are in `reports/2026-11-29/gate-panel-fixes/`. All 16 files were opened.

| Device | State | Image | What it shows |
|---|---|---|---|
| land | Results win | results-land.jpg | Compact card at the right, no large band. "+10" is left of centre in the stub. |
| port | Results win | results-port.jpg | Centred card, hero row centred. Same stub fault. |
| tab | Results win | results-tab.jpg | Same card, small but complete. Same stub fault. |
| land | Shop | shop-land.jpg | Two even rows, one-line Buy, no badge, footer centred. Clean. |
| port | Shop | shop-port.jpg | Full names, Buy under each pack on one line. Clean. |
| tab | Shop | shop-tab.jpg | Same as land. Clean. |
| land | Reveal | reveal-land.jpg | Wheel clear of the bottom, card and two buttons beside it. Shelf glyph unreadable. |
| port | Reveal | reveal-port.jpg | Wheel, card, Wheels, Done. No empty band. No ticket pill (as the mockup). Shelf glyph unreadable. |
| tab | Reveal | reveal-tab.jpg | Large prize art, balanced columns. Shelf glyph unreadable. Thin wedge line. |
| land | Goals locked | goals-locked-land.jpg | Centred lock, reason, Go. Clean. |
| port | Goals locked | goals-locked-port.jpg | Same. Clean. |
| tab | Goals locked | goals-locked-tab.jpg | Same, larger lock and line. "Go" is small beside the line (accepted size rule). |
| land | Goals open | goals-open-land.jpg | Two columns fit. Wordy right column. Row title sizes differ. |
| port | Goals open | goals-open-port.jpg | "Any 3 days" touches the circles. Long titles wrap on two lines (accepted). |
| tab | Goals open | goals-open-tab.jpg | "Regulars count" sits on the row bottom. Weekly card is mostly empty in the middle. |
| port | after Go | goals-go-pressed-port.jpg | Panel closed. The 3D beam does not show (draw fault), so it is not proved. |

### Mockup against build
No mockup PNG files exist. The compare used the source of `docs/ui/gate-panel-fixes.html`, not a render.

| Device | Difference | Accepted? |
|---|---|---|
| all | Results stub content is centred in the mockup and left in the build | No (Major) |
| all | Results ring is 48 high | Yes (caller) |
| all | Results spin icon is 28 in the build and 32 in the mockup | Yes, follows the ring |
| port | Goal rows are 80 high | Yes (caller) |
| all | "Go" text up to 26 | Yes (caller) |
| all | Build shows an emoji glyph in the shelf line. Mockup shows no glyph. | No (Major). The brief does list a glyph width. |
| all | Padlock is white in the build and gold in the mockup | Yes, brief names the kit icon |
| all | Shop ticket art is outline tickets in the build and solid tickets in the mockup | Yes, kit icon |
| all | Goals open copy differs (footer, "GOAL DAYS", "Any 3 days") | Copy is existing. See the word finding. |

### Rubric
| Line | Result | Measured | Evidence |
|---|---|---|---|
| R1 sibling size | pass | Done and Wheels 161x44, Buy 144x56 each, row Go 80x44 | captures, code. Title size drift is Minor. |
| R2 labels | pass | every button has a word | captures |
| R3 icons | fail | emoji shelf glyph at 20 px | reveal |
| R4 centring | fail | stub 11 against 50 px; gap 0 px; tag overflow 0.8 px | results, goals-open |
| R5 placement | pass | panels do not cover Jump or Sprint where those show | port and tab captures |
| R6 dismiss | pass | X on all 4 panels, about 44 px | captures |
| R7 same game | pass, except the emoji | one panel family | captures |
| R8 mockup | fail | 2 differences not accepted | table above |
| R9 numbers | pass by estimate | see below | captures and specs (not run) |
| R10 words | fail | Goals open about 29 words, limit 20 | goals-open |
| R11 arcade kit | n/a | | |
| R12 by eye | fail | stub off centre, touching text | results, goals-open |
| A1-A15 retro | n/a | | |
| RM motion | n/a for this layout card | entrance motion did not get a recording | |

Brief numbers, estimated from the image scale (about 3 px error): (1) margins about 14 and no band over 20%: pass. (2) Shop 288 / 400 / 288: pass. (3) Results 278 / 300 / 278: pass. (4) wheel bottom about 26 px (24 or more): pass. Narrow buttons about 13 px (12, tolerance 1): needs Studio. (5) no badge with today's packs: pass in captures and code. (6) one-line Buy and full names: pass. (7) locked sizes: pass. (8) tag uses `DoorLayout.spinTag`, no "x/50": pass in code.

### Principles named by the card
| Rule | Result |
|---|---|
| P11 | pass on all panels. The tablet weekly card has inner empty space, not a full-width band. |
| P14 | pass |
| P15 | pass |
| P20 | pass (gain, ring and "Ready!", one coral button) |
| P21 | pass (reason of 5 words, one button) |

### U and S lines
Failed: U5 (Blocker, tag row), U9 (Major, words), S4 (Major, emoji), S7 (Major, emoji glyph contrast). U2: Shop has two coral buttons, an open item in the brief with no recorded PO answer. S3: compared the four panels with each other. The panel, tab and X treatment match. The HUD and live reference screens were not opened.

### Design review lens
| Question | Result |
|---|---|
| 1, 2, 4, 5, 8, 12 | pass (8: no raw `Color3` in the four client files; motion not recorded) |
| 3, 10 | Minor: "GOAL DAYS" is an all-capitals label above content |
| 6 | pass for the locked state; see the word finding |
| 7 | pass |
| 9 | finding: tag overflow, 0 px gap |
| 11 | finding: emoji glyph |
| 13, 14 | n/a |

### Text census
| Surface | Words | Budget | Result |
|---|---|---|---|
| Results | about 6 | 20 | pass |
| Shop | about 18 | 20 | pass |
| Reveal | about 5 | 20 | pass |
| Goals locked | about 8 | 20 | pass |
| Goals open | about 29 to 31 | 20 | fail |

### Overlap audit
Not run (no Studio in this part). All screens, states and devices are not audited.

### Brief and criteria
| Item | Result |
|---|---|
| A1 content fit on 3 devices | met by captures, except the goals-open faults; specs not run |
| A2 wheel clear of the bottom | met by capture |
| A3 true badge | met for equal packs; unequal case only in code |
| A4 one-line Buy, full names on portrait | met |
| A5 empty Goals has an action | met; the beam needs Studio |

### Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Studio gate, overlap audit and `measure-ui` on 3 devices | Part 1 only | docs/cards/gate-panel-fixes.md | ui-reviewer Part 2 |
| States with no capture: Shop restricted, unavailable, loading, coming soon, pending, badge shown; Results loss, rematch, best, note, large gain; wheel spin, perk, duplicate, saved; Goals loading, error, swap, done | not captured | same | captures and audit |
| Go beam | draw fault | same | Studio capture |
| Mockup renders | no PNG files | same | render and compare |

**Screens not opened:** wheel spin view, wheel list, quests swap mode, HUD at rest as a review subject. No UI kit file was examined for a regression pass.

**Checked on:** Part 1 only. I had no shell, so I did not read `git show`, run specs, or run `ste-lint.py`. I read the current source by line range. I did not claim or commit this report. All pixel values are estimates from the images or arithmetic from the code.

**Lessons applied:** 11-02 overlap, usability rubric, negative space; 11-03 X, siblings; 11-04 large numbers, labels; 11-25 eyes-on gate shots. Trends brief is current (review again by 2026-12-31).
