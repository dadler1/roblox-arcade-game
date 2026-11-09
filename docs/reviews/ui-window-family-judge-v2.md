# Judge v2 on ui-window-family (R-0037)

Mockup `docs/ui/ui-window-family.html`, rubric `docs/product/hangout-ui-rubric.md`, protocol `docs/product/judge-v2.md`. Operator run of 2026-11-08. The old Haiku scores in `ui-window-family-mockup-judge.md` are void for the pass gate; its "Pack changes needed" table is merged below. Scratch (PNGs, audit.md, audit.json, judge JSON, aggregate output) is in `scripts/mockjudge/out/ui-window-family/` (git-ignored; `agg-A.txt`, `agg-B.txt`, `agg-A2.txt`, `agg-B2.txt`).

## Verdict

**Not a full pass.** The audit passes on all 44 frames (every [M] rule, no UNKNOWN, no WARN, one listed exemption). Of the [J] lines, every line has median 6 or more in both orders on all 8 sampled frames, but **two confirmed defects are left after the 2 rounds**: H9 on Aura Battles 1375x1032 and H9 on How to Play 1375x1032 (details below). Everything else passes.

## 1. Audit (`node scripts/mockjudge/run.mjs docs/ui/ui-window-family.html`)

Frames: no `data-frame` tags were needed (the page uses the built-in `window-family` adapter, 44 frames: 7 surfaces x 4 devices plus the alternate states). No `data-skip`, `data-layer`, `data-screen` or `data-field` were added.

| Rule | First run | Final run |
| --- | --- | --- |
| M1 overlap | ok on 44 | ok on 44 |
| M2 centring | ok on 44 | ok on 44 |
| M3 clipping | ok on 44 | ok on 44 |
| M4 text under 16 px | ok on 44 | ok on 44 |
| M5 taps under 44 px | ok on 44 | ok on 44 |
| M6 contrast | FAIL on 12 frames (white on lit green: "ON" 1.7:1, goal-day "1" 1.7:1; Results ticket chip "+0"/"+12" 3.4:1); 1 UNKNOWN (Snack 750 "Rook Pretzel") | ok on 44, 0 UNKNOWN |
| M7 gaps | FAIL on 44 (6 and 10 and 14 and 18 px gaps; every tablet frame because the window UI scale turns a 6 px gap into 9.4 or 9.6 px) | ok on 44 |
| M8 | not used (no data-screen / data-field) | not used |

Exemptions listed by the audit: **one**, `data-scroll` on the Snack Bar list (4 frames), a list that scrolls by design with a scrollbar and a fade cue. 0 WARN. No `data-skip`.

## 2. What changed in the mockup (only `docs/ui/ui-window-family.html`)

Round 0 (audit fixes):
- Gaps: a `G(n)` helper and `--g4/--g8/--g12/--g16/--g24` custom properties set on every window snap each gap so the gap on screen (design px times the window's UI scale) lands on the 4/8/12/16/24 scale. At scale 1 the values are 4, 8, 12 or 16. Icon-to-word gap in buttons 6 to 8; `.row` default 10 to 8; tile inner gap 2 to 4; quest row text/progress gaps 6/2 to 8; goal-day circles 6 to 4; goal block 6 to 8; column gaps 10/14/18 to 12/16; margins 2/3 to 4.
- Contrast: "ON" label and the lit goal-day number now dark ink (#07200f) on the lit green; Results ticket chip darkened (#6b4f0c to #4a3508).

Round 1 (fixes for confirmed defects, tablet frames):
- Gift: tablet window 380 to 350 high, tablet day tiles 120 to 140 high (empty band between title and cards, empty area below the note).
- Aura Battles: tall layout window 560 to 520, shield hero 108 to 132 (icon 70 to 84).
- How to Play: window 560 to 540.
- Wheels: disc cap 300 to 330 on tall frames.

## 3. Judged lines (3-judgment mode, both orders; PO decision 9f29651)

Sample (`sample.mjs --max 8`, all 8 are 0-finding ties, so the picks are the tablet frame of each surface plus Wheels 750x381): wheels-1375x1032, quests-1375x1032, gift-1375x1032, aura-battles-1375x1032, snack-bar-1375x1032, how-to-play-1375x1032, results-1375x1032, wheels-750x381. Cut by `--max`: wheels-401x778, quests-1375x1032-all-done, gift-1375x1032-claimed, aura-battles-1375x1032-battles-on, results-1375x1032-win-done-only. Anchors: `wheel-reveal-1375x1032.jpg` (`-750x381.jpg` for the 750 frame) for H4 H5 H11; `top-game-3.png` for H3 H6 H7 H9 H10 H12. Three judges per frame and anchor set (judge 1 frame-first, judge 2 anchor-first, judge 3 alternating). Confirmed defect = 2 or more of 3 judgments (strict majority; `aggregate.mjs` needs 4, see tool bugs).

### Final aggregate (median, with order medians "frame first / anchor first"; round-2 numbers for the frames rejudged: gift, aura, how, wheels 1375)

| Frame | H3 | H4 | H5 | H6 | H7 | H9 | H10 | H11 | H12 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| wheels-1375x1032 | 8 | 8 | 9 (9/6) | 8 | 9 | 8 | 8 (6/8) | 6 | 9 (8/9) |
| quests-1375x1032 | 8 | 8 | 9 | 9 | 8 | 8 | 8 | 6 | 8 |
| gift-1375x1032 | 9 | 8 | 8 | 9 | 9 | 8 | 8 | 8 (7/8) | 9 |
| aura-battles-1375x1032 | 8 | 8 (6/8) | 6 (6/7) | 8 | 8 | **6 (6/6.5) DEFECT 3/3** | 6 (6/7) | 6 | 8 |
| snack-bar-1375x1032 | 9 | 8 | 9 | 9 | 8 | 8 | 8 | 6 | 9 |
| how-to-play-1375x1032 | 8 | 8 | 8 (6/8) | 9 | 9 | **7 (7/7) DEFECT 2/3** | 8 | 6 | 9 |
| results-1375x1032 | 8 | 8 | 8 | 8 | 9 | 8 (9/7) | 8 | 6 | 9 |
| wheels-750x381 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 6 | 8 |

Aura H4 and H5 and H11 are from round 1 (aura round 2 only re-asked the jB lines); the aura hero change cannot have lowered them. Round-1 values that changed after fixes: gift H9 6 to 8 (3/3 defect gone), gift H5 7 (2/3 defect) to 8, gift H11 6 to 8, wheels H9 7 (2/3) to 8, wheels H12 7 (2/3) to 9, how H9 7 (2/3) stays 7 (2/3), aura H9 6 (3/3) stays 6 (3/3).

Round 1 confirmed defects and how they ended: gift H9 (3/3) fixed; gift H5 (2/3, same empty area) fixed; wheels H9 (2/3) fixed (one judge's evidence said "wheel sits left of centre", which is false: disc x 466 to 908, window centre 687; the empty sides were the real point); wheels H12 (2/3, "no Spin button") gone on rejudge, but see the question below; aura H9 (3/3) NOT fixed; how H9 (2/3) NOT fixed.

### Confirmed defects left (2 rounds used)

| Frame | Line | Votes | Evidence (frame PNG pixels) | Suggested fix for the next round |
| --- | --- | --- | --- | --- |
| aura-battles-1375x1032 | H9 | 3/3 | 320,230,740,250 (round 2) and 312,190,750,270 (round 1): large empty area around the lone shield hero, sides sparse | on tall layouts put the hero left of the two toggle rows as the landscape layout does, or add the existing two sub-lines under it; not done (round budget) |
| aura-battles-1375x1032 | H10 | 1/3 (not confirmed) | 313,230,750,260: big empty region with only a shield | same fix |
| how-to-play-1375x1032 | H9 | 2/3 | 296,130,400,260 (round 2), 296,160,100,120 (round 1): empty dark area left of the trophy and under the title tab | trophy and "How to win" heading in one row, or the landscape layout (hero right) on tablets |

### Gap to the anchor (every line at 6 or 7 without a confirmed defect, plus the two defect lines above)

| Frame | Line | Median | Evidence from the judges |
| --- | --- | --- | --- |
| wheels-1375x1032 | H11 | 6 | 475,235,425,430: wheel has no item icons or dividers, flat wedges, unlike the reveal's detailed wheel |
| wheels-750x381 | H11 | 6 | 100,80,550,280: flat dark neon-pink window and cartoon wheel differ from the reference |
| quests-1375x1032 | H11 | 6 | 186,76,1004,940: gold outline and yellow title plate differ from the reference's magenta frame |
| results-1375x1032 | H11 | 6 | 188,282,1000,526: neon green outline and glow differ from the reference's thin magenta frame |
| snack-bar-1375x1032 | H11 | 6 | 258,84,858,922: orange outline and heavy rows differ from the reference's frame |
| how-to-play-1375x1032 | H11 | 6 | 295,474,784,110: three plain purple rows less saturated and chunky than the reference |
| aura-battles-1375x1032 | H11 | 6 | 312,106,750,878: thin purple outline, dark flat window, no magenta glow or chunky gloss |
| aura-battles-1375x1032 | H5 | 6 | 909,492,122,70: OFF toggles dark, low contrast, nearly flat |
| aura-battles-1375x1032 | H9 / H10 | 6 / 6 | see the defect table |
| how-to-play-1375x1032 | H9 | 7 | see the defect table |

H11 is at 6 on seven of eight frames: the per-window trim colours (gold, green, orange, violet) are a declared design choice (one colour per window) but the judges read them as departing from the wheel reveal's magenta frame. Daniel's eyes should go to that: is one trim colour per window wanted, or should every window carry the magenta frame? Order-sensitive lines (an order median gap of 2 or more, so distrust the number): wheels H5 (9 / 6), wheels H10 (6 / 8), aura H4 (6 / 8), how H5 (6 / 8), results H9 (9 / 7).

## 4. Questions for Daniel (existing copy left alone)

1. **Aura Battles "Battle camera" and "Auto (Full)"** are the existing menu copy and unclear to a child; not changed. Needs approved child wording (the old log suggested "Camera: auto" with a one-line hint). The judges on the current frame gave H6 8 and H12 8, so it is not a blocker at the judged level.
2. **Wheels reveal has no Spin button**: round-1 judges called it out (H12 2/3, H6 1/3, H10 1/3 "no visible spin button, no prize icons or labels"). The frame is the prize-reveal window (Done / Wheels back), as the pack defines it; if the same screen is meant to show the spin, a Spin control and wheel prize icons are new design.
3. One trim colour per window or one family colour (H11 above).
4. Unchanged from the old log: Results lime title tab with the game name and the red X (decision 3 of the pack), the Quests button copy "Go"/"Done", the phone-portrait window margin of 8 px.

## 5. Pack changes needed (final, merged with the old table; the mockup follows the rule, not the pack)

| Pack row | Pack says | Mockup now does | Why |
| --- | --- | --- | --- |
| Numbers that must hold: text | titles 26, buttons 20 to 26, text 16+ | one button size 22; row labels 18; headings 20; small text 16; tablets scaled so effective sizes are larger | H7 one size per element type, M4 |
| **Gap scale (new)** | gaps 6, 10, 14, 18 in places | every sibling gap on the 4/8/12/16/24 scale on screen: icon-to-word 8, row gaps 8, section gaps 12 or 16; on tablets the gap is snapped so it is on scale after the UI scale | M7 |
| **Contrast (new)** | white text on the lit green and on the gold chip | dark ink (#07200f) for "ON" and the lit goal-day number; the Results ticket chip is darker (#6b4f0c to #4a3508) | M6 4.5:1 |
| Quests Go button (A8, drawn icons) | 44x44 icon-only, 22 px play icon | 100x44 labelled "Go" with a 20 px play icon; done state a green tick plus "Done", same size | H6 |
| Quests reward chip | separate chip left of Go, 46 px | chip sits in the progress row after the count (ticket 20 px + number) so titles fit on one line | titles wrapped at 750x381 |
| Quests goal-days card | bordered card, circles | un-boxed block with a divider, numbered circles 1 2 3 (4 px apart), bigger reward number, drawn swap icon on "Swap a goal" | H4, H6 |
| Results card | 500x250 on every device, own lime frame, no title or X | 500x264 (landscape), 500x320 (phone portrait), UI scale 2.0 on tablets; lime title tab with the game name and the red X (acts like Leave); buttons 170x52 | H4, H9; decision 3 asks the PO to confirm |
| Per-device window sizes (tablets) | existing maxima, scale-up is T5/R-0038 | UI scale up to 1.6 so a window fills the screen (R-0038 scales the real UI the same way); **tablet window heights now Gift 350, Aura Battles 520, How to Play 540** | H9 negative space |
| Window height rule | min(maxH, usable - 16) | min(maxH, usable - 32): 291 px on 750x381 | H1, H9 |
| Gift layout | one row of seven with day 7 wider, phone window 385x380 | seven equal tiles; day 7 gold fill only; phone-portrait window 385x480 with 110 px tiles; **tablet tiles 140 high**; tile bevel; Claimed state | H3, H9 |
| Wheels buttons | Done and Wheels different widths | equal widths (148 to 156 landscape, 150 portrait); pointer and hub drawn on the disc, crab drawn on the prize card; **disc diameter 193 on landscape, 240 / 330 on tall frames (was 300)** | H3, H5, H6, H9 |
| Aura Battles layout | stacked toggles | landscape: shield hero left, rows right (two 56 px rows, camera heading and button); portrait and tablet: **132 px hero** above; toggles show ON or OFF words; camera icon on heading and button; row sub-lines | H6, H7, H10 |
| How to Play | text block, Back bottom-left | trophy hero, three icon tip rows, Back under the hero (landscape) or centred (portrait) | H7 hero, H10 |
| Snack Bar | emoji-free art in square tiles, 60 px rows | round tiles, 52 px (landscape, scrolls with fade and scrollbar), 84 to 90 px (tall) rows, row names 18 px, Buy 132x44 (116x44 phone), disabled Buy with reason | H4, H7, H10 |
| Backdrop (mockup only) | none | venue floor and cabinets under a dim scrim, HUD ticket pill in the 58 px top bar | modal context; not a build item |

Copy added to the mockup (the pack has none of it; approve or drop), unchanged from the old log: "Go" and "Done" on Quests; ON / OFF in the toggles and the Aura label "Battles"; Aura sub-lines "Duel other players" and "Hide the glow on you"; Snack disabled hint "Need 6 tickets"; "Claimed" on Gift; Results win state "You win!", "You ate 12 fruit.", "38/50"; How to Play tips split into three rows; numbers 1 2 3 in the goal-day circles. No copy was invented in this run.

## 6. Cost observed (subagent token counts as the harness reported them)

63 `mockjudge` judgments: round 1 was 48 (24 jA + 24 jB), round 2 was 15 (gift jA 3 + jB 3, aura 3, how 3, wheels 3). Per judgment 15.6k to 18.7k (mean about 18.3k for 1375x1032 frames, 15.6k to 16.7k for the 750x381 frame), so about **1.15M tokens** in all (round 1 about 0.87M, round 2 about 0.28M). Five more Agent calls were refused by the concurrent-subagent limit (20) while other operators were running and cost nothing; I resent them in batches of 6 to 12.

## 7. Tool bugs and observations (not fixed; tooling is not mine to edit)

1. `aggregate.mjs`: `defectVotes` is fixed at 4, so in the documented 3-judgment mode a defect can never be confirmed; the "DEFECT" column is empty by construction. I treated 2 of 3 as confirmed and read the evidence lines. Suggest `ceil(n/2 + 0.5)` of the judgments present.
2. `brief.mjs` takes one anchor per call, but the protocol uses two anchors for window frames (wheel reveal for H4 H5 H11, top-game-3 for the rest), so each frame needs two briefs and two judge sets: the cost of a window frame is double the figure in `judge-v2.md`. Suggest per-line anchors in `checklist.json`, with one prompt carrying both images, or one anchor per frame.
3. `sample.mjs`: when no frame has findings, "worst of each surface" is arbitrary (it picked the tablet frame of every surface), so the phone-landscape frames of seven of the eight surfaces (the binding layout, 750x381) were not judged, only Wheels 750. Suggest breaking ties by the smallest device first.
4. M7 measures on-screen px, so a window UI scale of 1.47 or 1.6 turns every on-scale gap into an off-scale one; the mockup now snaps gaps per window (section 2). Worth a line in `judge-v2.md` for mockups with a UI scale.
5. The concurrent-subagent limit (20) is shared between operators; briefs of 18 to 24 judges at once get refused.
6. A judge's evidence can be factually wrong (wheels H9 round 1: "wheel sits left of centre", disc is centred); the evidence box check by the PO is needed, as the protocol says.
