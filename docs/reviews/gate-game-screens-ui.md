## UI review: G1 Checkers and G2 Snake (commit 025c73b, card gate-game-screens, R-0062)

**Verdict: fix first. Visual gate NOT VERIFIED.** This pass used code and saved captures only. It cannot say "ship". The card must stay open.

Open findings: 2 Blocker, 3 Major, 5 Minor.

| Severity | Type | Issue | Where | Rule | Suggested fix |
|---|---|---|---|---|---|
| Blocker | off-screen, not proven | The bottom border is not visible in the two phone landscape captures. The side lines continue to the lower image edge. The layout math puts the frame bottom at y 314.5 of 323 (about image row 282 of 288). The captures do not show it. | `g1-checkers-750x381.jpg`, `g2-snake-750x381.jpg` | P06, A1, brief number 1 | Measure `GamePanel` AbsolutePosition and AbsoluteSize against the ScreenGui in Studio. Take a full-viewport capture that shows all 4 borders. Fix the fit if the panel goes past y 315. |
| Blocker | clipped text (probably older than this commit) | The opponent name shows as "VS PRACTI...". Free space stays between the name and LEAVE. | `g1-checkers-401x778.jpg`, `TableLayout.luau:216` and `:323`, `Config.luau:1505` (`VsW` 168) | Clipped text is a Blocker | Make the upright `Vs` box wide enough for "VS PRACTICE BOT", or remove "VS " in that mode. |
| Major | centring | The tally content is off-centre. Wide shape: content x 6 to 141 in 156, margins 6 and 15. Tall shape: x 6 to 63 in 78, margins 6 and 15. The 750 and 401 captures show it. | `TableArt.luau:335-357` | R4, R12 | Move the pairs right so that the two margins differ by 3 px at most. Keep the 3 px grid. Add a spec for the inner margins. |
| Major | usability, redundancy | The tablet shows two identical dice pairs (1 and 3). Checkers uses no dice. A child can read them as game state. | `TableShell.luau:257`, `g1-checkers-1375x1032.jpg` | P10, lesson 2026-11-04 (no duplicate decoration), lens Q4 and Q13 | Draw no dice on Checkers. As a minimum, draw one pair only. |
| Major | unfinished look (probably older than this commit) | The two lower corners of the tablet table show a large checker pattern with the world behind it. It reads as a missing panel or a transparency grid. The side panels stop well above the board bottom. | `TableShell.luau:198-219`, `g1-checkers-1375x1032.jpg` | R12, R7, P11 | Make the notch floor opaque and calm, or show it as a designed floor. Daniel or the PO can accept it in writing. |
| Minor | brief | The hint colour is `P.mix("Steel", "Paper", 0.7)`. The brief says `P.Paper`. | `TableShell.luau:153` | Brief, type lines | Use `P.Paper`. |
| Minor | style | The new stage scale is not a whole number (about 0.947, 0.957, 0.982). The pixel art can show uneven pixels. | `ArcadeLayout.luau:200-208` | One pixel grid (lesson 2026-11-13, card note) | Check at 1:1 in Studio. If pixels are uneven, shrink the design and keep scale 1. |
| Minor | layout | On the upright phone, the hint sits alone at the left. A small tally floats in the lower band. | `g1-checkers-401x778.jpg` | R4, R12 | Centre the hint under the board. |
| Minor | type (older) | The timer "27s" looks smaller than the other words. Its size is not measured. | All G1 captures | P17 | Run `measure-ui.luau`. |
| Minor | art (probably older) | The Snake X tab goes below the top strip, with a stray cyan pixel under it. On the tablet, a thin strip of bright world now shows around both frames. | `g2-snake-401x778.jpg`, `g2-snake-1375x1032.jpg` | R12 | Align the tab to the strip. Add a calm backdrop on the tablet. |

**Contact sheet** (all images in `docs/reviews/gate-game-screens-shots/`, all opened)

| Device | State | Image | What it shows |
|---|---|---|---|
| 750x381 | G1 start | `g1-checkers-750x381.jpg` | Top and side borders show. No bottom border shows. Tally 0 and 0. "Tap piece" is readable. |
| 401x778 | G1 start | `g1-checkers-401x778.jpg` | All 4 borders show. Name is cut. Tall tally is left-heavy. |
| 1375x1032 | G1 start | `g1-checkers-1375x1032.jpg` | Frame is inside. Two dice pairs. Checker corners look unfinished. |
| 750x381 | G2 in play | `g2-snake-750x381.jpg` | Game in play. No bottom border shows. |
| 401x778 | G2 in play | `g2-snake-401x778.jpg` | All borders show. Screen is complete. |
| 1375x1032 | G2 in play | `g2-snake-1375x1032.jpg` | All borders show. Screen is complete. |

**Against the old captures** (`docs/releases/2026-11-24-finalB/shots/`)

| Old shot | Result now |
|---|---|
| board-land: bottom border off screen | Not closed. Side margins are now clear, but the bottom border does not show. |
| board-land: capitals help text | Closed in G1 ("Tap piece"). |
| board-land: 6 and 6 pieces box | Closed in G1 (0 and 0 with "TAKEN"). |
| arcade-land: bottom edge off screen | Not closed. Same reason. |
| arcade-land, arcade-port: crash at score 0 | Closed in these captures (P01). The golden shot set is not retaken. |
| arcade-port: frame | Bottom border shows. |

**Mockup against build:** The brief has no mockup. R8 does not apply.

**Rubric**

| Line | Result | Number or evidence |
|---|---|---|
| R1 | Pass by eye | Not measured in Studio. |
| R2 | Pass | LEAVE and DONE have words. |
| R3 | Not measured | No new icon. |
| R4 | Fail | Tally margins 6 and 15 px. |
| R5 | Pass in captures | Phone thumb corners hold only DONE, a game control. |
| R6 | Pass | LEAVE is the mid-match exit. |
| R7 | Fail | Tablet corners and dice. |
| R8 | n/a | No mockup. |
| R9 | Partly | 1: landscape not proven. 2: pass. 3: pass by math (22.7 px). 4: start pass, 1 and 0 by spec only. 5: spec only. 6: pass by code. |
| R10 | Pass | See text census. |
| R11 | NOT VERIFIED | `gamekit` spec not run. |
| R12 eyes | Fail | All 6 captures and 3 old captures opened. |
| R12 retro A1-A15 | NOT VERIFIED | Not scored. Hover and pressed states need Studio. |
| RM | n/a | No motion change reviewed. |

Eight-element game score (`arcade-game-style.md` section 7): not scored.

**U and S lines:** U5 is open (landscape bottom, cut name). U7 is not verified (chain, 1 and 0, Four in a Row, Mancala). U10 passes for the tally by eye, but "two discs and two numbers" needs a child to know the colour rule. S3 and S8 fail on the tablet corners. References compared: the three old finalB captures only. HUD, shop and results were not compared.

**Design review lens:** Q1, Q3, Q5, Q6 pass. Q4 and Q13 finding (dice). Q9 finding (clipped name, landscape proof). Q11 and Q14 finding (tablet corners). Q2, Q8, Q12 pass by eye. Q7 finding (hint colour). Q10 pass.

**Overlap audit:** not run for any screen, state or device. No overlap is visible by eye in the 6 captures, except the X tab on Snake. Tap sizes and the 8 px gaps are not measured.

**Text census**

| Surface | Words (names and numbers excluded) | Budget | Verdict |
|---|---|---|---|
| G1, all devices | 7 (YOUR TURN, TAKEN, Tap piece, LEAVE, DONE) | 20 | pass |
| G2 phone upright | 5 and the title | 20 | pass |
| G2 landscape and tablet | 2 | 20 | pass |

**Brief and criteria**

| Item | State |
|---|---|
| A1 frames inside, bottom border visible | not met on the evidence, needs Studio |
| A2 help text readable, not capitals only | met for G1, needs Studio for the measured size |
| A3 tally 0 at start | met in captures. The capture count is by spec only. |
| Spec for frame fit | It repeats the arithmetic. It does not measure the drawn panel, so it cannot close A1 alone. |

**Outstanding items** (the main session logs each as a Backlog card)

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Visual gate Part 2 | No Studio in this pass | `docs/cards/gate-game-screens.md` | Overlap audit and measure-ui on 3 devices, with the panel rectangle |
| Landscape bottom border | Not visible | same | Full-viewport capture and measured bottom at 315 or less |
| Cut opponent name | Open | same | Capture at 401x778 |
| Tally centring, dice, tablet corners | Open | same | New captures |
| Four in a Row, Mancala, Run and Escape, "Jump again", tally 1 and 0 | No capture | same | Captures on 3 devices |
| Pack status and test plan rows | Not filled | same | Builder fills them |

**Screens not opened:** Four in a Row, Mancala, Run and Escape, the other arcade games that use the new stage margin, waiting panel, results, HUD, shop, wheel, quests.

**Checked on:** Part 1 only. Read of current source files and captures. This agent had no shell, so it did not read `git show` and did not run specs. No Studio. No commit.

**Lessons applied:** 2026-11-02 overlap and complete screens, 2026-11-04 redundancy and balance, 2026-11-09 scenery layers, 2026-11-13 one pixel grid, 2026-11-25 eyes-on checklist. Trends brief is current.

## Re-review 1 (fix commit adc53dd, Part 1 only)

**Result:** the 2 Blockers and 3 Majors are closed. No Blocker or Major from the first list is open. **The visual gate stays NOT VERIFIED.** This result is not "ship".

| First finding | State | Evidence |
|---|---|---|
| Blocker 1: landscape bottom border | Closed, on builder evidence | Builder measure at 750x381: gui 750x323, `GamePanel` y 8.5, height 306, bottom 314.5 (limit 315), for G1 and G2. Builder pixel read at x 300: bottom rim at image rows 278 to 280 of 288, dark backdrop below. This agent cannot zoom the image. The rim is very faint by eye, mainly in G1. |
| Blocker 2: cut opponent name | Closed | `g1-checkers-401x778.jpg` shows "PRACTICE BOT" in full. `TableLayout.luau:216-219` adds "VS" only if both fit. `tablelayout.spec.luau:219` holds the case. |
| Major 3: tally off-centre | Closed | `TableArt.luau:347-362` centres the pairs: wide start margin 18 px in 156, tall 13 px in 78. By eye, the two margins differ by about 3 px or less in the 3 captures. Not measured in Studio. |
| Major 4: dice on Checkers | Closed | `TableShell.luau:247-248` gives Checkers no props. The tablet capture shows no dice. |
| Major 5: unfinished tablet corners | Closed | `TableShell.luau:200-209` draws an opaque dark apron with a Brown and Peach rim. The tablet capture shows 2 closed corners and no world behind them. The corners are plain, but they read as designed. |

**Contact sheet:** the same 6 files in `docs/reviews/gate-game-screens-shots/`. All 6 were opened again. No new overlap or clipped text shows by eye.

**Rubric lines that failed before:** R4 passes by eye. R7 passes by eye. R12 eyes passes for these 6 captures. R9 number 1 passes on builder evidence.

**Not checked:** the full `git show` of adc53dd (no shell), specs, the 5 Minor findings, the overlap audit, `measure-ui.luau`, retro lines A1 to A15, and the screens in "Screens not opened". The Backlog items for Part 2 stay open.
