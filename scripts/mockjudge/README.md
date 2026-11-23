# mockjudge

Judge v2 tooling (R-0042). The protocol is `docs/product/judge-v2.md`; this file is the manual for the scripts. Node 24 and Chrome only: no npm packages, no Studio. Output goes to `out/` (git-ignored).

| File | What it does |
| --- | --- |
| `run.mjs` | Exports every frame of an HTML mockup as a 1:1 PNG and audits rules M1 to M9 (`audit.md`, `audit.json`). Exit 0 pass, 1 FAIL, 2 could not run. |
| `plant.mjs` | Calibration, script half: plants one defect per variant on `fixtures/good.html`, runs `run.mjs` on each, passes when all measurable defects are caught and the good page is not failed. |
| `brief.mjs` | Builds the judges' prompts (3 judges x 2 orders) for one frame, with the audit numbers as facts. |
| `aggregate.mjs` | Reads the judges' JSON answers and prints the per-line result (median, defect votes, pass). |
| `checklist.json` | The yes/no questions per [J] rubric line, the anchors, the score map and thresholds. |
| `fixtures/good.html` | The known-good page for the calibration (two frames, passes the audit). |

## run.mjs

```bash
node scripts/mockjudge/run.mjs <mockup.html> [--out DIR] [--only TEXT] [--frames CSS] [--gap-scale 4,8,12,16,24]
                               [--viewport 1600x1000] [--chrome PATH] [--no-png] [--list] [--fail-unknown] [--fail-warn]
```

Chrome is looked for at `C:/Program Files/Google/Chrome/Application/chrome.exe`, then `CHROME_PATH`, then `--chrome`. If it is missing the script says so and exits 2 without auditing anything. The page is opened from `file://` (no server), at device pixel ratio 1, with the fonts and images awaited. A page that loads fonts from the network renders with its fallback font offline; the audit lists the font faces and their load state (`Fonts:` in `audit.md`).

### Which frames

1. **`data-frame="name"`** on any element: each is a frame (the convention for new mockups). A page driven by a stateful adapter (below) keeps its adapter and ignores `data-frame` with a WARN.
2. **Adapters** for the four mockups written before the convention (detected from the page's own scripts): `ui-window-family` (surface x device x state buttons: it drives `surf`, `dev`, `alt`), `ui-art-and-content` (the `FR` list, one frame per `#id`), `ui-board-games-arcade-family` (every `.wrap` on both turn states), `ui-arcade-followups` (every `.fr`).
3. **`--frames "<css selector>"`**: every match is a frame.
4. Otherwise the page itself is one frame.

Sizes are in the frame's own pixels: the audit divides a frame's display scale out (a frame shown at 0.5 is audited at its real size) and multiplies font sizes by `zoom` and `transform: scale`, so 16 px means 16 px on the device.

### Marks a mockup may carry (all optional)

| Mark | Effect |
| --- | --- |
| `data-layer` | declared overlay (a badge, a tooltip, a reveal card): exempt from M1 and M3 |
| `data-skip` | ignore this subtree (an annotation, a placeholder label) |
| `data-scroll` | this container clips its content by design (a scrolling list): M3 does not flag the cut |
| `data-tap` | this element is a tap target (buttons, links, `.btn`, `.key`, `.pad`, `.tap`, `.x` already are) |
| `data-hit` / `.hit` | an enlarged tap area behind a smaller drawn control; M5 measures the larger |
| `data-center`, `data-center="x"`/`"y"` | check this box's content is centred in it (M2); controls are checked when they centre their content |
| `data-screen`, `data-field` | the lit screen and the play field, for M8; `data-min-share` / `data-min-fill` declare an allowed lower limit |
| `data-gaps` on a parent | include absolutely placed children in M7 |
| `data-size` | a declared size difference between siblings (the main action larger): M9 skips the pair and lists the mark under Exemptions |
| `data-sibling` | treat this element as a chip-like sibling for M9 (heights of a row, widths of a column) |
| `aria-label` / `title` | a name for an icon-only control (stops the X1 hint) |
| `<meta name="mockjudge-gap-scale" content="3,6,9,12,18,24">` | the M7 scale for this page (the 3 px arcade grid) |

### Exemptions and warnings

Every mark above that switches a check off or lowers it is listed in `audit.md` and `audit.json` under **Exemptions** (mark, element, text, value, number of frames), so a mockup cannot quietly exempt itself. A **WARN** is raised for a `data-skip` over text of 16 px or more, for more than 5 different `data-skip` elements, for a `data-min-share` / `data-min-fill` under 85, and for a font that failed to load. WARN does not change the exit code; `--fail-warn` makes it exit 1. Motion is frozen during the audit (`animation` and `transition` off) and Ctrl-C closes Chrome and removes its temp profile.

### Reading `audit.md`

One row per frame, one column per rule: `ok`, `FAIL n`, `? n` (could not be measured: text over an image or sprite) or `-`. Below the table, each frame with findings lists them with the box (`[x,y wxh]` in the frame's pixels). Hints (X1 no visible word, X2 no depth) are advisory.

### Known limits

Text boxes are the font's content area (shrunk a tenth for M1). M6 samples five points under each text and every layer and gradient stop; it cannot see inside images or sprites (UNKNOWN). M7 checks in-flow siblings with 24 px or less between them. M2 only checks controls that centre their content (flex or text-align) and `data-center` boxes.

## The judged half

```bash
node scripts/mockjudge/brief.mjs --audit scripts/mockjudge/out/<mockup> --frame <frame file name> --anchor docs/ui/references/top-game-3.png --write-all <judge dir>
# brief six Sonnet subagents, one per prompt file, each told only: "Read <prompt file> and follow it"
node scripts/mockjudge/aggregate.mjs <judge dir>
```

Add `--rubric arcade` for the arcade lines, `--hints` and `--facts-labels` to give the judges the CSS hints and the control labels (faster, less independent).

## Calibration

```bash
node scripts/mockjudge/plant.mjs        # writes out/calibration/, prints the table, exits 0 on pass
```

Recorded in `docs/reviews/judge-v2-calibration.md`.

## Notes added after the first four judging runs

- `--owner <name>` (or `MOCKJUDGE_OWNER`): each out folder belongs to one page and one owner (`.mockjudge.json`); another page or owner is refused with exit 2 and nothing written. Default folder with an owner: `out/<page>-<owner>/`. `--force` takes it over.
- CSS sprites: give the element `data-icon`, or the audit does not see it as an icon (M1, M2, X1).
- Words directly in a control are measured (one box per text run), so a button written `Go<svg>now` is centred and overlap-checked correctly; no span needed.
- `brief.mjs` takes several `--anchor image[=H4,H5]`, `--note "..."`, `--mode 3|6`; `selftest.mjs` checks aggregate, brief, sample and the out folder rule without a browser (the Lune spec runs it); `plant.mjs` also runs the browser probes, including `fixtures/good.html`'s `good-controls` frame and `fixtures/adapter-with-data-frame.html`.
