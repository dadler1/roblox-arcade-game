## UI review: lobby HUD, card `gate-hud-fixes` (R-0060), commit `53fde9e`

**Verdict: fix first.** The review found 0 Blockers, 3 Majors and 6 Minors. The Studio gate stays NOT VERIFIED, because this run did Part 1 only.

The numbers in `measure.txt` agree with the brief. The Plus is now centred, and the Today bar lost its inner box. "Earn N" and "Ready!" replace "50/50". Portrait and landscape now use one icon order. Two parts still look wrong to the eye.

### Findings
| Id | Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- | --- |
| F1 | Major | usability | Spin! looks like it floats between the Help column and the Battle column. The right edges match only on the hit boxes, which the player cannot see. The Spin! centre is 26 px left of the Battle centre on the phone in landscape (556 and 582). The difference is 35 px on the tablet (1104 and 1139). | `land-ready.jpg`, `tab-ready.jpg`, `DoorLayout.luau:193-200` | R12, P04, R-0060 "awkwardly positioned" | Put Spin! on the centre line of a top door column. Landscape: Battle (x 528 to 636, gap 19 to Jump). Tablet: Help (x 972 to 1122), because the Battle centre puts Spin! into the Jump column. Portrait: judge a new capture. |
| F2 | Major | style | The done tick on the full Today bar is a thin bare green line. It looks like a scratch between the bar and the Plus. By calculation, the tick box starts about 1 px under the Plus circle and reaches into its 3 px outline. The glyph does not cross the circle. | `land-ready.jpg`, `Progress.luau:151-156` | R3, R7, R8, lesson 2026-11-04 (tick) | Draw the tick with `DrawnIcons` and the dark outline, or use the mockup disc (green, white tick). Move it so that it keeps 4 px or more to the Plus. |
| F3 | Major | overlap | The hint banner covers the lower part of the "10 AURA" world plate. The overlap depends on the camera. The card did not change the banner. | `port-earn.jpg`, hint under the top rows | P07, design lens question 9 | Open 1 Backlog card. Frame the gate shot clear of the plate, or move the notice slot. |
| F4 | Minor | style | In landscape and on the tablet, Gift and Goals do not look aligned with the ticket cluster. Their visible art starts about 15 px (phone) to 20 px (tablet) right of the bar edge. The cause is the empty space in the hit box. | `land-ready.jpg`, `tab-ready.jpg` | P04 | Align the visible art, or put the column on a centre line that the player can see. |
| F5 | Minor | style | The mockup bar has a 1 px violet outer ring. The build has only the dark outline. In portrait, the right half of the bar almost disappears into the dark wall. | `port-earn.jpg`, `Progress.luau:74` | R8 | Add the violet ring. |
| F6 | Minor | style | The cluster shows 2 ticket styles, one above the other: a dark ticket on a gold coin, and a gold ticket on a dark disc. At 90/90 the gold bar is almost as bright as a primary button. The brief accepts the disc. | All 3 captures, `land-ready.jpg` | S4, lesson 2026-11-02 (gold slab) | Use the same gold coin treatment, or record the difference in the brief. |
| F7 | Minor | spacing | In landscape, the Goals badge sits 4 px under the hint banner, and the banner covers the head of the avatar. The top row and the Goals column look crowded. | `land-ready.jpg`, `measure.txt` line 9 | R4, R5 | Give 8 px under the banner. Log the avatar cover with the hint card. |
| F8 | Minor | usability | The engine Sprint button is very small on the tablet (45 px next to a 120 px Jump), and its word looks smaller than 16 px. This is not from this commit. | `tab-ready.jpg` | S3 | Open 1 Backlog card. |
| F9 | Minor | tools | The Plus has no text and no image now. The brief says that `uicheck.luau` can report it as `unlabelled`. Nobody ran the audit. | `Main.client.luau:121-136` | U3 audit | Run the audit. Let the audit accept a drawn `Icon` holder. |

### Contact sheet
The images are in `reports/2026-11-25/gate-hud-fixes/`. The builder saved them. I opened each one.

| Device | State | Image | What it shows |
| --- | --- | --- | --- |
| Phone landscape | 520 tickets, 90/90, "Ready!" | `land-ready.jpg` | The cluster is clean and the Plus is centred. The tick looks stray. Spin! floats left of Battle. The banner covers the avatar head. |
| Phone portrait | 32 tickets, 45/90, "Earn 18" | `port-earn.jpg` | The order is correct and the edges are calm. The bar edge is weak on the wall. The banner cuts the aura plate. |
| Tablet | 520 tickets, 45/90, "Ready!" | `tab-ready.jpg` | The bottom words sit on the Jump bottom line. Spin! and the left column look off their grid lines. Sprint is tiny. |
| Phone landscape (old build state) | 32 tickets, 0/90, "Earn 18" | `land-earn-before-icon-fix.jpg` | "Earn 18" reads well. The Today icon in this image is old, so it is not evidence. |

Compared with `docs/releases/2026-11-24-finalB/shots/hud-{land,port,tab}.jpg`, the new HUD is better. The old Plus mark was small and the old bar had a box in a box. Old portrait had a different icon order. The new tablet capture uses another camera view, so it does not show the PRIZES sign collision.

### Mockup against build
No mockup PNG files exist in `docs/ui/`. I compared the captures with the source of `docs/ui/gate-hud-fixes.html`. No `-built-<device>.png` files exist there.

| Device | Difference | Accepted? |
| --- | --- | --- |
| All | The Today ticket sits on a dark disc. | Yes, the brief records it. See F6. |
| All | The bar has no violet outer ring. | No, F5. |
| Phone landscape | The done mark is a bare tick, not a green disc with a white tick. | No, F2. |
| All | The hint banner and the door badges are not in the mockup. | Yes, they are current HUD parts. See F3 and F7. |

### Rubric
| Line | Result | Measured number | Evidence |
| --- | --- | --- | --- |
| R1 | pass | Pill 136x44, bar 188x44, Plus 44. The brief declares the differences. | `measure.txt` |
| R2 | pass | Every door has a word. Gift and Spin! share the bottom line 311, 530, 884. | `measure.txt`, captures |
| R3 | fail | Plus bar 8 of mark 22 (0.36). The done tick has no outline. | F2 |
| R4 | pass with F7 | Plus offset 0.00. Word group offset 0. Tag centres 556, 335, 1104 match the door centres. | `measure.txt` |
| R5 | pass with F7 | No custom control is in a thumb corner. Spin! to Jump: 45, 100, 26 px. | `measure.txt` |
| R6 | pass | The card adds no surface. The hint has an X. I did not measure the X. | captures |
| R7 | fail | none | F2, F6 |
| R8 | fail | 2 differences are not accepted. | F2, F5 |
| R9 | pass for measured items | Items 1 to 6 and 8 agree. Item 7: height 24 and 28, width 90 and 72. Text size and hidden-door states: not measured in Studio. | `measure.txt` |
| R10 | pass with exception | 9 HUD words against 7. The brief records the exception for "Today" and "Earn". | brief, text budget |
| R11 | n/a | Not an arcade game screen. | |
| R12 (eyes) | fail | Spin! 26 and 35 px off the column centre. | F1, F2 |
| R12 (retro) | n/a | Not an arcade game screen. | |
| RM | NOT VERIFIED | The swell changed to 1.08. Nobody recorded motion. | |

### U and S lines, references
U1, U2, U4, U6, U7, U9, U10 and U11 pass in code or in the captures, for the states shown. U6 and U7 need Studio for the press feedback and the other states. S4 fails (F2, F6, Major through F2). S1 and S2 pass in code: the changed parts use `UI.Colors` and `Config` numbers. I compared only with the 3 old HUD captures. I did not open a shop or results reference.

### Design review lens
| Question | Result |
| --- | --- |
| 1, 8, 12, 13 | pass: the palette uses tokens and "Earn 18" says what to do. |
| 2, 3, 6, 7 | pass: Spin! is the hero and the copy is short. |
| 4 | pass: the gold fill and the ring carry progress. |
| 5, 10, 14 | not checked or not applicable. |
| 9 | finding: F3 (Major). |
| 11 | finding: F2 (Major) and F6. |

### Code check (Part 1)
- `DoorLayout.plusBars`, `spinTag` and `spinTagY` are pure, and `doorlayout.spec.luau` checks them on the 3 sizes.
- The spec rects for Spin!, Gift and Goals agree with the brief and `measure.txt`.
- The change adds no tween and no connection that needs a cleanup.
- `Results.luau:200` still shows "x/50". The brief lists it as an outstanding item.
- I did not run the specs or `git show`, because this run had no shell tool. I read the current files.

### Overlap audit
Nobody ran `overlap-audit.luau` or `measure-ui.luau`. `measure.txt` comes from a custom `execute_luau` read. All screens, states and devices are NOT VERIFIED for overlap, clipping, text fit and tap size.

### Text census
| Surface and device | Words | Budget | Verdict |
| --- | --- | --- | --- |
| HUD, 3 devices | 9 (and the 5-word hint) | 7 (hint 6) | Accepted exception for the HUD. The hint passes. |

### Brief and criteria
| Item | Result |
| --- | --- |
| A1 Plus centred within 1 px | Met by the builder numbers. `measure-ui.luau` needs Studio. |
| A2 Today bar on the ticket grid | Met. F2 and F5 stay open. |
| A3 Spin! shares an edge or a baseline | Met by numbers. Not met to the eye (F1). |
| A4 Meter is clear | Met for "Earn 18" and "Ready!". The hidden state needs Studio. |
| A5 One icon order | Met in the 3 captures and the spec. |

### Outstanding items
The main session logs each item as a Backlog card.

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Studio gate for this card | This run did Part 1 only. | `docs/cards/gate-hud-fixes.md` | Part 2: overlap audit and `measure-ui.luau` on 3 devices. Add Today 0/90, doors hidden, bought tickets, 123,456 and a new "Earn" landscape capture. |
| Motion of the swell and the fill | No recording | same | Motion capture |
| F1 and F2 | Open Majors | same | New captures and a re-review |
| F3 aura plate under the hint | Outside the card | same | Gate shot with no overlap |
| F8 Sprint size on the tablet | Outside the card | same | Tablet capture |
| F9 audit rule for the drawn Plus | Tool change | same | `uicheck.luau` run |
| Results meter "x/50" | Outside the file list | same | Results capture |
| PRIZES sign under the top icons | World object | same | Lobby capture on the tablet |
| Pack status and hand-off are empty | Builder step | same | The pack table shows the commit |

**Screens not opened:** wheel, shop, results, quests, the Earned today card and game screens.

**Checked on:** Part 1 only. I opened the 4 builder captures and the 3 old captures. I did not use Studio. I did not run `ste-lint.py` and I did not commit this report, because this run had no shell tool.

**Lessons applied:** 2026-11-02 (plus button, overlap, negative space), 2026-11-03 (HUD set, mockup compare, X), 2026-11-04 (balance readout, door labels, tick outline), 2026-11-25 (eyes-on review).

## Re-review (commit e869553)

**Verdict: ready** for F1 and F2. The review found 0 new faults in the code and the captures. The Studio gate stays NOT VERIFIED.

The `ui-reviewer` subagent returned this section inline, and the builder session filed it.

- F1 is closed. The Spin! centre is the Battle centre (582) on the phone in landscape and the Help centre (1047) on the tablet. The gap to Jump is 19 px and 83 px.
- F2 is closed. A white outlined tick sits on a green disc (24 px and 28 px), clear of the plus.
- What I saw, `land-ready.jpg`: Spin! stands under Battle and shares the Gift word line. The tick reads clearly. The Goals badge stays close to the hint (F7).
- What I saw, `port-earn.jpg`: "Earn 18" fits. Spin! reads as one column with Sprint and Jump. The hint still covers the aura plate (F3).
- What I saw, `tab-ready.jpg`: Spin! stands under Help on the Jump bottom line. The Today tick is clean. Gift and Goals are hidden. Sprint stays small (F8).
- Logged as Backlog cards: F3, F4, F5, F7, F8 and F9. The brief records F6.
- NOT VERIFIED: overlap audit, `measure-ui.luau`, `uicheck.luau`, press feedback, motion, Today 0/90, bought tickets, 123,456 tickets, hidden doors in landscape, Gift and Goals on the tablet and in portrait, "Earn N" in landscape and on the tablet, "Ready!" in portrait.
