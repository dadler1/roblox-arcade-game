# Judge v2: measured lines by script, perceptual lines pairwise against anchors

R-0042. Replaces the Haiku judge of 2026-11-04 (`docs/product/preferences/process.md`, "UI mockups pass a judge before Daniel sees them"). Built by `ui-judge-v2` (`docs/cards/ui-judge-v2.md`); calibration in `docs/reviews/judge-v2-calibration.md`; build notes in `docs/reviews/ui-judge-v2-build.md`.

## Why v1 failed, and the rule v2 follows

The Haiku judge read downscaled screenshots in an 800x270 pane, estimated sizes by eye (a 288 px board "30 percent of the view", an 88 px button that measures 140 px), scored 1 to 10 with no anchor, and its scores did not follow fixes (`docs/reviews/ui-window-family-mockup-judge.md`, `ui-board-games-arcade-family-mockup-judge.md`, `arcade-retro-judge-4.md`). The research agrees: pairwise comparison beats absolute scoring, position bias is real so the order must be swapped, and no benchmark shows a vision model measuring pixels reliably (MLLM-as-a-Judge, WebDevJudge, Looks Right Works Right, MLLM as a UI Judge: links in the pack).

**The rule: what can be measured is measured by a script from the browser's own layout numbers; a model only judges what cannot be measured, only by comparing, and is told the measured numbers as facts.**

Every rubric line is tagged in its "Decided by" column: **[M]** names the script rules that decide it (M1 to M9), **[J]** goes to the judges. `tests/specs/judgerubric.spec.luau` fails when a line has no tag or an [M] line names a rule `run.mjs` does not implement.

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
| M3 | content against the frame, clipping parents, its own plate; text cut off | any part outside or cut, including content wholly cut off by an `overflow:hidden` parent (a `data-scroll` list or an `overflow:auto` scroller may cut by design) |
| M4 | text size, real on-screen px (font size times zoom times scale; svg `<text>` and the value, placeholder or chosen option of an input, textarea or select count too) | under 16 px |
| M5 | tap targets (buttons, links, `data-tap`, `.tap`, `.btn`, `.key`, `.pad`; a `.hit` area counts) | under 44 px on either axis (43.99 and below fails; no rounding up) |
| M6 | contrast of text colour against what is behind it (every layer under the text, every gradient stop; a 2 px or heavier outline counts as the backdrop; svg text uses its `fill` and the svg shapes drawn under it, a field's placeholder uses its `::placeholder` colour) | under 4.5:1, at the text's real strength (its own and every ancestor's `opacity` count); **UNKNOWN, not pass,** over an image or a sprite or in a colour space the audit cannot read |
| M7 | gaps between siblings that share a row or a column | not 0 or within 1 px of 4, 8, 12, 16 or 24 (wider gaps are layout, not checked; `--gap-scale` or `<meta name="mockjudge-gap-scale">` changes the scale, for the 3 px arcade grid) |
| M8 | `data-screen` share of the view; `data-field` share of the screen's shorter side | under 85 percent (`data-min-share` / `data-min-fill` declare an allowed lower limit) |
| M9 | sibling parity: in-flow siblings of one tag and class that share a row or a column | a control (tap target) differs by more than 10 percent (and more than 1 px) from a mate in width or height; a chip, pill, door or `data-sibling` element only across the shared axis (the heights of a row, the widths of a column), because its length follows its word. `data-size` on either one declares a difference (the main action larger) and is listed under Exemptions |

**Exemptions are never silent.** The mockup under test chooses its own marks (`data-layer`, `data-skip`, `data-scroll`, `data-hit`, `data-min-share`, `data-min-fill`), so `audit.md` and `audit.json` list every one used (mark, element, text, value, frames) under **Exemptions**, and raise a **WARN** for a `data-skip` over text of 16 px or more (skip is for annotations, not UI text), for more than 5 different `data-skip` elements, for a `data-min-share` or `data-min-fill` under 85, and for a font that failed to load. A WARN does not change the exit code (`--fail-warn` makes it fail); the PO reads the Exemptions section before accepting a clean audit. Calibration probes for each: `plant.mjs` (`self-exempt-share`, `skip-hides-text`, `fully-clipped`, `low-opacity`, `own-text-vs-icon`, `tap-just-under-44`).

Besides the rules, the audit lists two **hints** (X1 a control with no visible word, X2 a control with no depth in its CSS). They never fail a frame: they are inputs for the judged lines H5, H6 and A3.

## 2. Judged lines: pairwise, anchored, three judges, both orders

Only the [J] lines. Each frame is compared with an **anchor** of the same kind, never scored in the void:

| Frame kind | Anchor (read-only, committed; `scripts/mockjudge/anchors/README.md` says which line each is for) |
| --- | --- |
| window, menu, panel, shop, results | the built wheel reveal `scripts/mockjudge/anchors/wheel-reveal-750x381.jpg` (or `-1375x1032.jpg` on a tablet frame) for H4, H5, H11; Daniel's top-game shop `docs/ui/references/top-game-3.png` (`top-game-1.png`) for all other lines |
| HUD, sticker buttons | `docs/ui/references/top-game-2.webp` |
| arcade game screen | the approved arcade mockup v9 frames `scripts/mockjudge/anchors/arcade-snake-750x381.png`, `arcade-snake-401x778.png`, `arcade-baskettoss-1375x1032.png` (the one matching the frame's device); `docs/ui/references/thin-ice-arcade-ui.jpg` as the second look |
| arcade cabinet | `docs/ui/references/arcade-cabinet-1.jpg` |
| board game | `top-game-3.png` for the window lines, `checkers-studio-750x381.jpg` for H11 only (a baseline, not a quality target); no approved board-game design frame exists yet |

**Judges.** Three independent Sonnet judges (Agent tool, `model: sonnet`, never Haiku), each in both orders: 6 judgments per frame, three with the frame shown first, three with the reference first. Each judge reads the two PNG files with the Read tool at full resolution (never the browser pane, never the HTML) and sees nothing from the other judges or from the designer.

**The prompt** is built, not typed: `node scripts/mockjudge/brief.mjs --audit <out dir> --frame <frame file name> --anchor <anchor path>[=H4,H5,H11] [--anchor <second anchor>] [--note "..."] [--mode 6|3] --write-all <judge dir>` writes the prompt files and prints how many it wrote (6 in the default mode, 3 in the 3-judgment mode: judge 1 frame-first, judge 2 anchor-first, judge 3 alternating by frame); `--rubric arcade` picks the arcade lines. **Several anchors in one run:** repeat `--anchor`; `image=H4,H5` says which lines that anchor is for, an anchor with no list is for every line no other anchor claims, and each prompt shows the frame and all anchors (so Thin Ice and the reveal frame are one run, not two). **A review note:** `--note "report a defect only if the frame is worse than the v9 frame"` (or `--note-file`) is appended to every prompt, for placeholders, a different reference or a decision the judges must respect. Each prompt carries:

1. the two file paths in that judge's order;
2. the **FACTS**: the M1 to M9 results, the frame size, every tap target's box, every text's px and box, taken from `audit.json`. The judge is told never to estimate a size, gap or contrast and never to contradict a fact. By default the facts do **not** say which controls are icon-only or flat (that is what H5 and H6 judge); `--hints` adds the X1/X2 hints and `--facts-labels` the control labels for a real review where speed matters more than independence;
3. each [J] line with its "what a 10 looks like" and its yes/no **checklist questions** (`scripts/mockjudge/checklist.json`): for example "list every button with no visible word", "name the one hero the eye lands on first", "state the outline weight, radius and gloss of the window, a button and a chip";
4. the rules for the answer: per line a **verdict** against the reference (`better`, `equal`, `slightly_worse`, `worse`) and a **defect** yes/no; a "yes" must quote the box in the frame's PNG pixels (x,y,w,h) and say in under 20 words what is wrong there; no pixels, no defect;
5. the output: the judge writes one JSON file (`<frame>__<order>__<n>.json`) and replies "done", so the PO's context never carries the judge's prose.

`--write-all` also writes `tasks-<frame>.json`: six short prompts ("read these three files in one step, follow the prompt, reply done"). Hand each one to a **`mockjudge` subagent** (`.claude/agents/mockjudge.md`: tools Read and Write only, `model: sonnet`, a ten-line system prompt, no project context) as six parallel Agent calls. The agent reads the prompt and both images in one step, writes one JSON and says "done", so it takes three model calls and the orchestrator's context carries only "done". A new agent file is loaded when a Claude session starts: a session that was already open does not see it (`Agent type 'mockjudge' not found`); then use `general-purpose` or `Explore` as the stopgap below.

**Aggregation:** `node scripts/mockjudge/aggregate.mjs <judge dir>` reads the six files and prints, per line:

- one judgment scores `better` 9, `equal` 8, `slightly_worse` 6, `worse` 4; a judgment that reports a defect is **capped at 7**;
- the **line score is the median** of the six; the median of each order is shown, and a difference of 2 or more is flagged order-sensitive (distrust it, rerun with fresh judges);
- a **defect is confirmed** at a strict majority of the judgments present on that line (floor(n/2)+1: 4 of 6, 2 of 3 in the 3-judgment mode, 3 of 5); a defect claimed without an x,y,w,h box in its evidence is not counted; the evidence lines are printed;
- a line **passes** (`passScore` 6 in `scripts/mockjudge/checklist.json`, set by the PO on 2026-11-08 from the calibration: the clean known-good fixture never scored under 6 and had at most 2 of 6 defect votes, so a strict 8 could never pass a mockup that is not professional-grade) when the median is 6 or more in both orders (`slightly_worse` than the anchor is allowed, `worse` is not) and no defect is confirmed. A median of 8 or more means the frame is judged at least as good as the anchor in both orders.

A frame **fails** a [J] line when a defect is confirmed or the median is under 6. It is **below the anchor** when the median is 6 or 7 without a confirmed defect: not a defect to fix, a gap to close; every such line is listed for Daniel under "gap to the anchor" with the frame and the evidence, so his eyes go where the judges see the distance. The mockup **passes the judge** when every [M] line passes on every frame and every [J] line passes on the frames judged.

**Sampling rule: never judge a mockup frame by frame.** The audit covers every frame (it costs no tokens); the judges see the sample `node scripts/mockjudge/sample.mjs <out dir> [--max 8]` prints, chosen from the audit numbers: (1) every frame with an UNKNOWN (text over art: only eyes can settle it), always; (1b) the **binding layout, 750x381, of every surface**, always (the phone landscape the UI is built for: no surface is judged on a tablet frame alone; a surface with no 750x381 frame stands in with its smallest phone-landscape frame); (2) the **worst other frame of each surface that has findings** (most FAIL findings first; a tie goes to the device class in the order landscape, portrait, tablet and then to the name, never to file order); (3) a frame of any device class not yet covered (phone portrait, tablet), the worst one, or when all tie at zero findings the one at a rotating surface so that classes do not all pick the same surface; (4) the worst frame of each **changed state** (a state other than the first one of that surface and device: claimed, all done, their turn). Picks stop at `--max` (UNKNOWN and binding frames are kept regardless, so a mockup with 7 surfaces samples at least 7 frames) and the cut ones are listed. On the four mockups this is about 5 to 10 frames each, not 100 in all. A frame that was fixed after being judged is judged again; a frame that was not touched is not.

**Cost (measured 2026-11-08, subagent token counts as the harness reports them).**

| Judge | Model calls | Tokens per judgment | Per frame, 6 judgments | Per frame, 3-judgment mode |
| --- | --- | --- | --- | --- |
| `general-purpose` subagent, Write the JSON (the calibration run, 18 judgments) | 5 tool steps | 75.7k to 77.1k (mean 76.1k) | about 457k | about 228k |
| `Explore` subagent, reads 3 files in one step, replies the JSON inline (no Write) | 4 tool steps | 52.9k (one real judgment; 49.0k for a run that stopped after the reads) | about 318k | about 159k |
| `mockjudge` agent (`.claude/agents/mockjudge.md`), 3 reads in one step, one Write | 3 model calls (5 tool steps) | **17.8k** (one real judgment, 6.2 s, valid JSON, verdicts in line with the Sonnet runs) | **about 107k** | **about 53k** |

The floor is the agent's start-up context, repeated on every model call (about 24k per call for `Explore`), not the images (about 1k each) or the prompt (about 2k): the lean `mockjudge` agent cuts it to about 6k per call and the judgment from 76k to **17.8k, a 4.3 times saving; the 15k target is missed by 2.8k** (one measurement; the number moves a little with the prompt size, which grows with the number of [J] lines judged). The two other levers are the sampling rule (about 10 frames per mockup instead of 100) and the 3-judgment mode (judge 1 frame-first, judge 2 anchor-first, judge 3 alternating by frame; use it for design-loop iterations, 6 judgments for the pass/fail decision). So one mockup costs about 10 frames x 3 judgments x 17.8k = about 0.53M tokens per loop iteration, or 10 x 6 x 17.8k = about 1.07M for a final judging (against 3.2M with the stopgap agents).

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

`plant.mjs` also plants the review probes (a button 43.8 px high, text fully cut off, faint text, a parent's words under an icon, svg text at 12 px, dim svg text, dim field text, two sibling buttons 104 and 140 px wide, a page that lowers its own share limit, a `data-skip` over a title) and runs behaviour probes: an adapter page keeps its states, identical `.hit` marks are one row, an ignored `data-frame` warns, another operator's out folder is refused, and a `SIGINT` or `SIGTERM` leaves no Chrome process and no temp profile (`MOCKJUDGE_TEST_SIGNAL` makes `run.mjs` deliver the signal to its own handlers, because Node on Windows cannot send a catchable signal to a child process). `node scripts/mockjudge/plant.mjs --quick` runs only the known-good page and the all-defects page (about 3 seconds). `scripts/check.sh` runs it on every commit, so a planted defect that `run.mjs` no longer reports fails the commit. The check is skipped, not failed, when Chrome or Node 22 is missing (exit 2). Identical `data-skip` marks (same element description and text) count once toward the limit of 5 different ones; `selftest.mjs` pins this.

Rerun the calibration whenever the rubric, the checklist, the prompt or the judge model changes.

## 4b. Mockup tooling: `scripts/pixelfont.mjs`

```bash
node scripts/pixelfont.mjs out.ttf     # writes the font file
node scripts/pixelfont.mjs             # no path: prints the font as base64 on stdout, ready to embed in a mockup
```

The script builds "Arcade5x7", a 5x7 pixel font, as a TrueType file. A pixel-art mockup uses it so that its text is real text that `run.mjs` can measure (M4 and M6 read real font sizes and colours). One art pixel (AP) is 100 font units. A letter is 5 AP wide with 1 AP of space, and a capital is 7 AP tall. At font size 24 px one AP is 3 px (phones). At 48 px one AP is 6 px (tablets). Every outline is a rectangle on the grid, so the text stays sharp. The set holds A to Z (lower case maps to the capitals), 0 to 9 and the marks `+ ! . : - ' ? /`. To add a mark, add its 5x7 bitmap row to the table `G` in the script. The Fizz Float mockup (`docs/ui/idea-robloxian-slingshot.html`) embeds this font. `docs/ui/idea-robloxian-slingshot.md` lists the sizes. Use a 3 px grid for such a mockup (`--gap-scale 3,6,9,12,18,24` or the `mockjudge-gap-scale` meta tag, see M7).

## 5. Known limits

- A frame is judged from its PNG: motion, sound, a pressed state that is not drawn, and anything the mockup does not show are not judged. Judging a built screen (a Studio capture) uses the same protocol with a screenshot as the frame and facts from `execute_luau` measurements instead of `audit.json`.
- M6 is UNKNOWN over images and sprites; M7 judges in-flow siblings only (absolutely placed parts count when the parent carries `data-gaps`); text rects are the font's content area, so line-spacing can read as a touch of overlap (the script shrinks them a tenth for M1).
- **A judge sometimes writes false evidence** (a wheel "left of centre" when the disc is centred: the box was real, the claim was not). The briefs tell judges to check any position or alignment claim against the FACTS, and the aggregate prints the evidence lines, but two judges can still agree on a wrong verdict: **the PO samples the evidence boxes** (opens the PNG at the box) before a confirmed defect becomes a design change, and a defect confirmed only by claims that contradict the audit numbers is dropped.
- **M7 and a UI scale.** M7 measures on-screen px against the 4/8/12/16/24 scale, so a window drawn at a UI scale of 1.47 or 1.6 (the tablets) turns every on-scale design gap into an off-scale one (6 px becomes 9.4). A mockup with a UI scale must **snap each gap per window** so that the gap on screen (design px times the scale) lands on the scale; the real UI does the same through its own scale. Do not widen the M7 scale to hide it.
- **Concurrent subagents are a shared limit** (about 20 for everyone using the account). Launch the judges in **waves of 7 to 10** (`tasks-<frame>.json` numbers them in waves of at most 8); a launch that is refused is waiting, not failing: relaunch it in the next wave. Judging several frames at once multiplies the count: 3 frames x 6 judgments is 18 agents.
- **CSS sprites need `data-icon`.** An `<i>` or `<div>` drawn with a background image or gradient counts as an icon (for M1, M2 and the X1 hint) only when it carries `data-icon`; without it the audit does not see the game art. Words directly in a control (no span) are measured, one box per text run, so "Go [icon] now" is two text boxes and the icon between them is not an overlap.
- **data-frame and adapters.** `data-frame` names the frames of a page with no adapter. A page that a *stateful* adapter drives (window-family: surfaces x devices x states; board-games: both turn states) keeps its adapter even if it carries `data-frame` (the audit WARNs that the tags are ignored), because `data-frame` cannot express those states; static adapters (art-and-content, followups) yield to `data-frame`.
- **Out folders have an owner.** `run.mjs` writes `.mockjudge.json` (page and owner) into its out folder and refuses to write into a folder that belongs to another page or another `--owner` (exit 2, nothing written). Give each operator `--owner <name>` (or `MOCKJUDGE_OWNER`): the default folder becomes `out/<page>-<owner>/`. `--force` takes a folder over. Use unique names for scratch files in the shared scratchpad too.
- Cost: see the calibration file. A judgment is one Sonnet agent call that reads two images and writes a small JSON file.
