# Judge v2: measured lines by script, perceptual lines pairwise against anchors

R-0042. Replaces the Haiku judge of 2026-11-04 (`docs/product/preferences/process.md`, "UI mockups pass a judge before Daniel sees them"). Built by `ui-judge-v2` (`docs/cards/ui-judge-v2.md`); calibration in `docs/reviews/judge-v2-calibration.md`; build notes in `docs/reviews/ui-judge-v2-build.md`.

## Why v1 failed, and the rule v2 follows

The Haiku judge read downscaled screenshots in an 800x270 pane, estimated sizes by eye (a 288 px board "30 percent of the view", an 88 px button that measures 140 px), scored 1 to 10 with no anchor, and its scores did not follow fixes (`docs/reviews/ui-window-family-mockup-judge.md`, `ui-board-games-arcade-family-mockup-judge.md`, `arcade-retro-judge-4.md`). The research agrees: pairwise comparison beats absolute scoring, position bias is real so the order must be swapped, and no benchmark shows a vision model measuring pixels reliably (MLLM-as-a-Judge, WebDevJudge, Looks Right Works Right, MLLM as a UI Judge: links in the pack).

**The rule: what can be measured is measured by a script from the browser's own layout numbers; a model only judges what cannot be measured, only by comparing, and is told the measured numbers as facts.**

Every rubric line is tagged in its "Decided by" column: **[M]** names the script rules that decide it (M1 to M8), **[J]** goes to the judges. `tests/specs/judgerubric.spec.luau` fails when a line has no tag or an [M] line names a rule `run.mjs` does not implement.

## 1. Measured lines: `scripts/mockjudge/run.mjs`

```bash
node scripts/mockjudge/run.mjs docs/ui/ui-window-family.html           # all frames, PNG + audit; exit 1 on any FAIL
node scripts/mockjudge/run.mjs docs/ui/ui-window-family.html --list    # just list the frames
node scripts/mockjudge/run.mjs <page> --only quests --gap-scale 3,6,9,12,18,24
```

One command exports every frame of the mockup (every surface, device and state) as a 1:1 PNG at device pixel ratio 1 into `scripts/mockjudge/out/<page>/` (git-ignored) and writes `audit.md` (readable) and `audit.json` (machine, with the facts the judges are given). Exit 0 = no FAIL, 1 = at least one FAIL, 2 = could not run (Chrome missing, bad page). Chrome is driven over the DevTools protocol by Node 24 alone (no npm package); `scripts/mockjudge/README.md` has the frame conventions and the marks a mockup may carry.

| Rule | Measures | FAIL when |
| --- | --- | --- |
| M1 | boxes of text, icons and controls | two boxes intersect by more than 1 px in both directions and are not nested or inside a `data-layer` |
| M2 | content of a control (or a `data-center` box) against its container's centre | more than 1 px off centre on an axis the layout centres |
| M3 | content against the frame, clipping parents, its own plate; text cut off | any part outside or cut (a `data-scroll` list may cut by design) |
| M4 | text size, real on-screen px (font size times zoom times scale) | under 16 px |
| M5 | tap targets (buttons, links, `data-tap`, `.tap`, `.btn`, `.key`, `.pad`; a `.hit` area counts) | under 44 px on either axis |
| M6 | contrast of text colour against what is behind it (every layer under the text, every gradient stop; a 2 px or heavier outline counts as the backdrop) | under 4.5:1; **UNKNOWN, not pass,** over an image or a sprite |
| M7 | gaps between siblings that share a row or a column | not 0 or within 1 px of 4, 8, 12, 16 or 24 (wider gaps are layout, not checked; `--gap-scale` or `<meta name="mockjudge-gap-scale">` changes the scale, for the 3 px arcade grid) |
| M8 | `data-screen` share of the view; `data-field` share of the screen's shorter side | under 85 percent (`data-min-share` / `data-min-fill` declare an allowed lower limit) |

Besides the rules, the audit lists two **hints** (X1 a control with no visible word, X2 a control with no depth in its CSS). They never fail a frame: they are inputs for the judged lines H5, H6 and A3.

## 2. Judged lines: pairwise, anchored, three judges, both orders

Only the [J] lines. Each frame is compared with an **anchor** of the same kind, never scored in the void:

| Frame kind | Anchor (read-only, committed) |
| --- | --- |
| window, menu, panel, shop, results, board game | `docs/ui/references/top-game-3.png` (a top game's shop window); `top-game-1.png` for a second look |
| HUD, sticker buttons | `docs/ui/references/top-game-2.webp` |
| arcade game screen | `docs/ui/references/thin-ice-arcade-ui.jpg`; the approved arcade mockup frame once Daniel approves one (add its PNG here and in `scripts/mockjudge/checklist.json`) |
| arcade cabinet | `docs/ui/references/arcade-cabinet-1.jpg` |

The wheel reveal has no committed image yet: when it does, add it here (H11 "same game" compares against it).

**Judges.** Three independent Sonnet judges (Agent tool, `model: sonnet`, never Haiku), each in both orders: 6 judgments per frame, three with the frame shown first, three with the reference first. Each judge reads the two PNG files with the Read tool at full resolution (never the browser pane, never the HTML) and sees nothing from the other judges or from the designer.

**The prompt** is built, not typed: `node scripts/mockjudge/brief.mjs --audit <out dir> --frame <frame file name> --anchor <anchor path> --write-all <judge dir>` writes the six prompt files (and `--rubric arcade` picks the arcade lines). Each prompt carries:

1. the two file paths in that judge's order;
2. the **FACTS**: the M1 to M8 results, the frame size, every tap target's box, every text's px and box, taken from `audit.json`. The judge is told never to estimate a size, gap or contrast and never to contradict a fact. By default the facts do **not** say which controls are icon-only or flat (that is what H5 and H6 judge); `--hints` adds the X1/X2 hints and `--facts-labels` the control labels for a real review where speed matters more than independence;
3. each [J] line with its "what a 10 looks like" and its yes/no **checklist questions** (`scripts/mockjudge/checklist.json`): for example "list every button with no visible word", "name the one hero the eye lands on first", "state the outline weight, radius and gloss of the window, a button and a chip";
4. the rules for the answer: per line a **verdict** against the reference (`better`, `equal`, `slightly_worse`, `worse`) and a **defect** yes/no; a "yes" must quote the box in the frame's PNG pixels (x,y,w,h) and say in under 20 words what is wrong there; no pixels, no defect;
5. the output: the judge writes one JSON file (`<frame>__<order>__<n>.json`) and replies "done", so the PO's context never carries the judge's prose.

Brief the six judges as six parallel subagents; they need no other context.

**Aggregation:** `node scripts/mockjudge/aggregate.mjs <judge dir>` reads the six files and prints, per line:

- one judgment scores `better` 9, `equal` 8, `slightly_worse` 6, `worse` 4; a judgment that reports a defect is **capped at 7**;
- the **line score is the median** of the six; the median of each order is shown, and a difference of 2 or more is flagged order-sensitive (distrust it, rerun with fresh judges);
- a **defect is confirmed** when at least 4 of the 6 judgments report one (a strict majority); the evidence lines are printed;
- a line is **8 or more only if** the median is 8 or more in both orders (the frame is judged at least as good as the anchor with the frame first and with the anchor first) and no defect is confirmed.

A frame **fails** a [J] line when a defect is confirmed. It is **below the anchor** when the median is under 8 without a confirmed defect: not a defect to fix, a gap to close. The mockup **passes the judge** when every [M] line passes on every frame and every [J] line is 8 or more on the frames judged.

**How many frames to judge.** The audit covers every frame; the judges look at a few: the worst frame the audit points at, the phone landscape frame (750x381 is the binding layout), and one frame per kind of surface. About 6 judgments per frame, about 9 lines per judgment.

## 3. Using it in a design loop

1. Design agent edits the mockup; runs `run.mjs`; **fixes every FAIL first** (they are numbers, no debate: overlap, centring, clipping, 16 px text, 44 px taps, contrast, gaps, shares). UNKNOWN contrast (text over art) is checked by eye in the PNG, once, by the designer.
2. When the audit is clean, the PO brings in the judges on the chosen frames. Fix the **confirmed defects** (each has a pixel box), then the lines **below the anchor** by the size of the gap (`slightly_worse` before `worse`).
3. Rerun the audit (a fix for one line often breaks a measured one) and rerun the judges on the frames that changed, with fresh judges. Three rounds without every line at 8 or more goes to Daniel as the state of the design with the numbers, not as a pass.
4. Daniel looks only after the audit is clean and every [J] line is 8 or more (or the gap is named). Attach `audit.md` and the aggregate table to the review.

Never "tune the judge until it agrees": if a verdict looks wrong, run the calibration (below) and look at the evidence boxes.

## 4. Calibration (re-runnable)

```bash
node scripts/mockjudge/plant.mjs        # the script half: writes scripts/mockjudge/out/calibration/
```

`plant.mjs` starts from the known-good page `scripts/mockjudge/fixtures/good.html` (it passes the audit and has no hint) and writes one variant per planted defect, each one CSS rule: an overlap, an icon 6 px off centre, 12 px text, a 36 px tap target, a flat button, a button with no label, plus low contrast, a 10 px gap and a small screen. It runs `run.mjs` on each and on an all-defects page, and passes when the good page is not failed, every measurable defect fails exactly its own rule and names the element, and the two perceptual defects (flat, no label) are left to the judged half. The judged half: brief and run the six judges on the known-good frame, the flat-button frame and the no-label frame (`brief.mjs --write-all`, then `aggregate.mjs`); the protocol passes when the good frame has no confirmed defect and the flat and no-label frames have a confirmed defect on H5 and H6. Results, the judge count and the cost are recorded in `docs/reviews/judge-v2-calibration.md`.

Rerun the calibration whenever the rubric, the checklist, the prompt or the judge model changes.

## 5. Known limits

- A frame is judged from its PNG: motion, sound, a pressed state that is not drawn, and anything the mockup does not show are not judged. Judging a built screen (a Studio capture) uses the same protocol with a screenshot as the frame and facts from `execute_luau` measurements instead of `audit.json`.
- M6 is UNKNOWN over images and sprites; M7 judges in-flow siblings only (absolutely placed parts count when the parent carries `data-gaps`); text rects are the font's content area, so line-spacing can read as a touch of overlap (the script shrinks them a tenth for M1).
- Two judges can still agree on a wrong verdict. The evidence boxes make that visible; the PO samples them.
- Cost: see the calibration file. A judgment is one Sonnet agent call that reads two images and writes a small JSON file.
