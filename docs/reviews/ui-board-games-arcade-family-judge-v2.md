# Judge v2 log: board games join the arcade family (R-0040)

Mockup `docs/ui/ui-board-games-arcade-family.html`, pack `docs/cards/ui-board-games-arcade-family.md`. Protocol `docs/product/judge-v2.md`, tools `scripts/mockjudge/`. Run 2026-11-08 by the judge-v2 operator. Scratch (git-ignored): `scripts/mockjudge/out/ui-board-games/` (audit, 24 PNGs, `judges-r1/`, `judges-r2/`).

**Result: [M] lines PASS on all 24 frames. [J] lines FAIL after the 2 allowed rounds** (H5 and H10 medians of 4 remain on Mancala 1375x1032, H5 4 on Checkers 1375x1032 opponent's turn; confirmed defects on H4, H5, H6, H9, H10, H11, H12 on several frames when a strict majority of the 3 judgments is read as "confirmed", see Tool notes). The old Haiku scores in `ui-board-games-arcade-family-mockup-judge.md` are void for the gate; its "Pack changes needed" table is the design record and is extended at the end of this file.

**Arcade rubric not calibrated for v2.** The A-lines (A1 to A15) were not judged here (advisory only, and tokens); the H-lines are the gate.

## 1. Audit tags added to the mockup

| Tag | Where | Why it is honest |
| --- | --- | --- |
| no `data-frame` | on purpose | `run.mjs` has an adapter for this page (every `.wrap`, both turn states: 24 frames). `data-frame` would take precedence and drop the "opponent's turn" states. |
| `data-screen` on the lit table (`.floor`) | all frames | the table is the safe area under the Roblox top bar |
| `data-min-share="84"` on it | 750x381 only | the top bar takes 58 of 381 px, so the table is 84.8 percent of the view. WARN, declared. |
| `data-field` on the board | all frames | field share of the screen's shorter side |
| `data-min-fill="79"` | Four in a Row 1375x1032 | 774 of 974 px: the most the thumbstick and jump notches allow (the 0.79 in the pack). WARN, declared. |
| `data-min-fill="60"` | Mancala 1375x1032 | 2:1 board 588 high on a 974 screen, 0.86 of the width. WARN, declared. Not in the brief; found by the audit. |
| `data-tap` on every Checkers dark square, plus a 44 px round `.hit` circle where the cell is under 44 (750x381, cell 36) | Checkers | the audit now measures the 44 px circle as the target, not the 36 px art cell (M5 reads 45x45 from the circle) |
| `data-tap` on the 7 Four in a Row columns and the 6 Mancala pits of your row | boards | so the real targets are measured too (all at least 48 wide) |
| `data-skip` on the engine-zone labels (11 px) | the dashed yellow thumbstick and jump boxes | pure annotation. The boxes are now hidden until a "Show engine zones" button is pressed, like the 45 px hit areas, so the judges see UI, not annotations. |
| Disabled DONE ink `#A8A4C8` (was Steel) | opponent's turn | real M6 failure (3.9:1), fixed to 5.7:1, not exempted |

No `data-layer`, no `data-scroll`. 12 distinct exemption lines in `audit.md`; 3 WARNs (the three declared limits above); no `data-skip` WARN.

## 2. Audit (`node scripts/mockjudge/run.mjs ... --out scripts/mockjudge/out/ui-board-games`)

First run: 19 of 24 frames FAIL (M4 11 px annotation labels on 18 frames; M6 disabled DONE 3.9:1 on 4 frames; the other rules clean). After the tags and the one contrast fix: **24 of 24 PASS, 0 FAIL, 0 UNKNOWN**. Rerun after the round-1 changes (below): still 24 of 24 PASS.

| Rule | Result on 24 frames |
| --- | --- |
| M1 overlap | ok |
| M2 centring | ok |
| M3 clipped | ok |
| M4 text 16 px | ok (smallest text 18 px) |
| M5 taps 44 px | ok (Leave 45 hit, Done 105x60, Checkers circles 45, columns and pits at least 48) |
| M6 contrast | ok, no UNKNOWN (no text sits over an image) |
| M7 gaps | ok |
| M8 shares | ok with the three declared limits above |

## 3. Judged lines

Sample (`sample.mjs --max 8` gave 6 frames, all with 0 findings, so the picks are the first of each class): Checkers, Four in a Row and Mancala at 1375x1032 (turn yours), Checkers 750x381 and 401x778 (turn yours), Checkers 1375x1032 (turn theirs: the changed state). Lines H3 H4 H5 H6 H7 H9 H10 H11 H12 (H3 to H12 without H8). 3-judgment mode: judge 1 frame first with the matching arcade anchor (`arcade-snake-750x381`, `arcade-snake-401x778`, `arcade-baskettoss-1375x1032`), judge 2 anchor first with the same anchor, judge 3 alternating by frame with `thin-ice-arcade-ui.jpg`. Lean `mockjudge` agents, 18 judgments per round, about 18.5k tokens each: round 1 about 335k, round 2 about 334k, **about 0.67M judge tokens in all** (plus the operator's own context).

Cell = median score; `D2`/`D3` = defect votes of 3 with a pixel box; `~` = the two orders differ by 2 or more.

### Round 1 (build after the audit tags)

| Frame | H3 | H4 | H5 | H6 | H7 | H9 | H10 | H11 | H12 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Checkers 1375 yours | 8 | 6 | 4 D3~ | 6 D3 | 8 | 6 D3 | 6 D3 | 6 | 6 D3 |
| Checkers 1375 theirs | 8 | 6 | 4 D2 | 6 D2 | 8 | 6 D2 | 6 D2 | 6 D2 | 6 D3 |
| Four in a Row 1375 yours | 8 | 6 | 4 D2 | 6 D2~ | 8 | 6 D2 | 4 D2 | 4 D3 | 6 D2 |
| Mancala 1375 yours | 8 | 6 D3 | 4 D3 | 6 D3 | 8 | 6 D3 | 4 D3~ | 6 D2 | 6 D3 |
| Checkers 750 yours | 8 | 6 D3 | 6 D3 | 8 | 8 | 6 D3 | 6 D2~ | 6 | 8 |
| Checkers 401 yours | 8 | 6 | 6 | 8 | 8 | 4 D3 | 4 D3 | 6 | 8~ |

What the evidence boxes said (real, and fixable inside the pack): the 33 px Leave key reads flat and small (`1303,82,45,45`); the piece "trays" read as unexplained barcode bars (`24,486,180,90`, `1150,486,180,90`); the hint is grey and small (`1151,583,151,47`); board tiles and pits have only a 3 px bevel on a 900 px board; big empty dark blocks in the notches (`0,810,225,222`) and the 401 px bottom band (`9,610,383,150`).

### Changes made after round 1 (all in the mockup)

1. Leave key: Red body with the Peach lip and the Brown base of the plaque (was Plum with a Void base that vanished on the felt), inner highlight and shadow, X 21 px (was 15).
2. Piece trays redrawn as two piles of spare discs seen from above (3, 2, 1) in the same octagon disc as the board, instead of side-on bars.
3. The engine's own thumbstick ring and jump buttons are drawn faintly in the tablet notches and the phone band (Roblox draws them semi-transparent), so the notch does not read as missing art.
4. Hint on your turn lighter (`#D0CCE6`, 10:1); on the opponent's turn it stays Steel.
5. Bevels 6 px (was 3) on boards 600 px or wider and on Checkers cells 100 px or wider; Mancala pit lip lighter.

Audit rerun: 24 of 24 PASS.

### Round 2 (same 6 frames, fresh judges)

| Frame | H3 | H4 | H5 | H6 | H7 | H9 | H10 | H11 | H12 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Checkers 1375 yours | 8 | 6 D3 | 6 D3 | 6 D2~ | 8 | 6 D3 | 6 D3 | 6 D2 | 8 |
| Checkers 1375 theirs | 8 | 6 D2 | **4 D3** | 6 D3 | 8 | 6 D3 | 6 D3 | 6 D2 | 6 D2 |
| Four in a Row 1375 yours | 8 | 6 | 6 D2~ | 6 D3 | 8 | 6 D3 | 6 | 6 | 8 |
| Mancala 1375 yours | 8 | 6 D3 | **4 D3** | 6 D2 | 6~ | 6 D3 | **4 D3~** | 6 D2 | 6 D2~ |
| Checkers 750 yours | 8 | 6 | 6 | 8 | 8 | 6 D3 | 8~ | 6 | 8 |
| Checkers 401 yours | 6 | 6 | 6~ | 8 | 8 | 6 D3 | 6 D3 | 6 | 8 |

Movement from round 1 to round 2: Checkers 1375 yours H5 4 to 6; Four in a Row H5 4 to 6, H10 4 to 6, H11 4 to 6, H12 6 to 8; Checkers 401 H9 4 to 6, H10 4 to 6; Checkers 750 H10 6 to 8. Unchanged: Mancala H5 4 and H10 4, Checkers theirs H5 4. Slightly worse: Mancala H7 8 to 6 (order-sensitive), Checkers 401 H3 8 to 6 (no defect, no change to that line: judge noise).

Lowest per line (round 2): H3 6 (Checkers 401), H4 6, H5 **4** (Checkers 1375 theirs, Mancala 1375), H6 6, H7 6 (Mancala 1375), H9 6, H10 **4** (Mancala 1375), H11 6, H12 6.

### Pass or fail

[M]: all pass on all 24 frames. [J]: a line passes when every sampled frame has a median of 6 or more in both orders and no confirmed defect. Fails: H5 (Checkers 1375 theirs 4, Mancala 1375 4), H10 (Mancala 1375 4). Confirmed defects (2 of 3 judgments with a pixel box, the strict majority of the 3-judgment mode): H4 Checkers 1375 both, Mancala; H5 Checkers 1375 both, Four in a Row, Mancala; H6 on all three 1375 frames; H9 on all six frames; H10 Mancala, Checkers 1375 both, Checkers 401; H11 Checkers 1375 both, Mancala; H12 Checkers 1375 theirs, Mancala. Two rounds are used up: this goes to Daniel as the state of the design, not as a pass.

Judge reliability note (calibration said the clean fixture got at most 2 of 6 defect votes): judges raise a defect on almost every line here, including H9 on the 750x381 frame for "YOUR TURN wraps tight", which the audit shows is two lines in a 12 px column with 9 px gaps. Treat the H9 votes as soft; the H5 and H10 4s on Mancala are consistent across both rounds and orders and are real.

## 4. Gap to the anchor (median 6 or 7, no 4 of 6 defect): where Daniel's eyes should go

Every H3, H4, H6, H7, H9, H11, H12 median that is not 8 is "slightly worse than the anchor". In round 2:

| Line | Frame | Evidence (px in the frame's PNG) |
| --- | --- | --- |
| H4 One family | all six at 6 | thin outlines on the side trays and score plates versus the chunky board frame (`1156,420,200,80`); Mancala pits as plain rectangles in a rectangle (`98,138,1180,596`); DONE thin outline (`1246,565,105,60`) |
| H5 Pop | Checkers 1375 yours, Four in a Row, Checkers 750, 401 at 6 | Leave key still small (`690,70,45,45`, `1288,130,63,23`); the Checkers board tiles |
| H6 Labelled | Checkers 1375 and Four in a Row, Mancala at 6 | the disc piles carry no word (`1156,420,160,52`); "THEIR TURN" and "PLEASE WAIT" small |
| H7 Hierarchy | Mancala 1375 at 6 | order-sensitive (6 and 8), no defect |
| H9 Negative space | all six at 6 | the notch blocks and the bottom band (`0,760,220,270`, `10,640,380,130`); the side column clusters (`1156,420,200,260`) |
| H11 Same game | all at 6 | dark navy felt, thin outlines and 3 to 6 px bevels versus the glossy cabinet |
| H12 Child test | Checkers theirs, Mancala at 6 | disc piles and gem panels not understood without reading (`400,810,580,170`) |

## 5. Daniel's art questions (cannot be fixed in the pack)

1. **Real table props for the filler trays** (pack art question 1, unchanged): the piece trays in the side columns and bottom bands are still read as placeholders on Mancala 1375 (`400,810,576,340`, H10 4) and as unexplained on Checkers. They need drawn props with a purpose: a score pad with the player's colour, a captured-pieces rack, dice, a seed dish with a label. Exact change: replace `drawArt` trays (3 positions per tablet frame, 1 per phone) with sprites of those props at 3 px grid, 126 to 180 px wide on tablets.
2. **Sprites for the three boards** (H5 4, H11): Mancala pit (126 x 252 on tablets, carved wood with a lit rim and inner shadow, 6 px steps), Checkers tile pair (114 px, bevel and grain), Four in a Row board (a chunky blue frame with white-lipped holes). CSS rectangles with an inset bevel read flat at 1:1; the arcade shell uses sprites from `scripts/art/retrolib.py` for the same reason.
3. **Four in a Row 1375x1032 at 0.79 of the safe height** is the most the notches allow (0.85 needs a 966 px wide board, 929 is the limit). Accept 0.79 or move the engine controls (an engine setting, not art).
4. **Mancala 1375x1032 is 0.60 of the height** (2:1 board, 0.86 of the width): accept, or use a 3 x 8 pit layout, a rules change.
5. **Engine controls in the notches**: the faint thumbstick and jump circles help the tablet frames but one judge read the phone band's faint circle as a placeholder on a tap-only board (`10,640,125,125`). Daniel's call: keep them, or leave the notch empty (it reads as missing art on the tablet).

## 6. Pack changes needed (final table)

Rows 1 to 17 are the table in `ui-board-games-arcade-family-mockup-judge.md` (still valid: 9 px gaps, DONE word, LEAVE word, 18s ring and hourglass, THEIR TURN, one plate style, Mancala sizes, Four in a Row 903x774, board share metric and the rest). New rows from this run:

| Pack row | Pack says | Mockup now does | Why |
| --- | --- | --- | --- |
| Leave | Plum X keycap, 33 px, 45 hit | Red body, Peach lip, Brown base, 21 px X, highlight; 45 hit unchanged | read flat and small in 3 of 3 judges' round 1 |
| Done, opponent's turn | Steel ink on Plum | `#A8A4C8` ink on Plum | M6 3.9:1, now 5.7:1 |
| Hint, your turn | Steel | `#D0CCE6` (opponent's turn stays Steel) | judged low contrast and small |
| Table art | dimmed stacks of side-on pieces | two piles of spare discs seen from above (3, 2, 1) in a dark well | stacks read as barcode; still filler (Daniel's question 1) |
| Engine notches | empty felt | faint thumbstick ring and jump circles (what Roblox draws); the dashed yellow annotation boxes behind a button | explains the notch; annotation is not UI |
| Bevels | 3 px | 6 px on boards 600 px wide or more and Checkers cells 100 px or more | 3 px is thin at 900 px |
| Tap targets | none stated for cells | Checkers dark squares carry a 44 px tap circle (45 in the mockup) where the cell is under 44; columns and pits measured | M5 measures the target, not the art |
| M8 limits | none | table 84 percent of the view on 750x381; field 79 percent (Four in a Row 1375x1032) and 60 percent (Mancala 1375x1032) | declared, with reasons above |

## 7. Tool notes (for the judge tooling owner; nothing edited)

- `aggregate.mjs` confirms a defect at 4 votes whatever the number of judgments: in 3-judgment mode a defect can never be confirmed (3 of 3 prints "pass"). I read a strict majority (2 of 3) as confirmed. Suggest `defectVotes = floor(n / 2) + 1`.
- `brief.mjs --write-all` writes 6 prompts although 3-judgment mode uses 3, and each call takes one anchor, so the second anchor needs a second run into another folder (I merged the judge-3 files by copying).
- The shared concurrent-subagent limit (20) is also used by the other operators: 8 to 17 of my launches were refused at times; I waited and relaunched in smaller batches. A runner script or a limit of about 12 per operator would avoid wasted calls.
- `run.mjs`: a page with `data-frame` anywhere ignores the page adapter (so tagging this mockup would have dropped the turn states). `sample.mjs` with 0 findings everywhere picks the first frame of each class, not a worst one. The 24 `.hit.off` lines count as 88 exemption occurrences (noise in `audit.md`).
- Judges flag defects on almost every line (H9 especially); the 6-judgment rule with 4 of 6 absorbs some of this, the 3-judgment mode does not.
