# Arcade retro UI rubric (R-0033)

Built by the PO from Daniel's feedback of 2026-11-04 (every line quotes or paraphrases him; ids are R-0033 criteria in `docs/product/ledger.json`). A mockup or a built screen **passes** when an independent judge scores every line 8 or more out of 10, on every game, and Daniel then looks at it. The judge never sees the designer's own scores.

Reference for 10: Club Penguin's Thin Ice, `docs/ui/references/thin-ice-arcade-ui.jpg` (cabinet around the game, game about 90 percent of the view, thin strips, one consistent style), done in pixel graphics.

Judge v2 (R-0042, `docs/product/judge-v2.md`): the **Decided by** column splits the lines. **[M]** lines (A8 screen and frame share, A12 overlap, alignment and gaps) are measured by `scripts/mockjudge/run.mjs` and never estimated by a model. **[J]** lines are judged pairwise against an anchor (Thin Ice and the approved arcade frames) by three Sonnet judges in both orders, with the measured numbers given as facts; the 1 to 10 scale below is how a [J] verdict maps to a score (better than the anchor 9, equal 8, slightly worse 6, worse 4; a confirmed defect caps a line at 7).

Scale: **10** nothing to criticise at 100 percent zoom; **8** passes: at most one tiny nit, nothing Daniel would notice; **6** noticeable flaw on at least one game; **4** several flaws or one big one; **1** the opposite of the line. A score of 8 or more needs a stated reason, and a defect found on any game caps that line's score at 7.

| Line | Criterion | Decided by | What the judge looks for | Daniel's words |
| --- | --- | --- | --- | --- |
| A1 | Retro read | [J] | Chunky pixel forms and a small fixed palette; reads as a classic arcade game, not a first Roblox game | "It should all feel retro"; "kid's first game in roblox" |
| A2 | Silhouettes | [J] | No round buttons or pills; no rectangle nested in a rectangle as the default panel; each role has its own shape | "circular shapes take away from the arcade aesthetic"; "rectangle nested in a rectangle" |
| A3 | Pop | [J] | Interactive elements have depth, a pressed state and feedback; nothing flat | "none of it should feel flat"; "pop ... fun to engage with" |
| A4 | Simplicity | [J] | No own-name or portrait box; turn ring has no face; nothing that needs explaining | "no need for a box that shows your own name and portrait"; "keep the UI simple" |
| A5 | Reference layout | [J] | Layout follows the named classic game; balanced negative space, neither crowded nor sparse | "refer to existing retro games ... negative space" |
| A6 | Complete | [J] | Nothing looks missing; no large empty region; HUD grouped, not scattered | "looks like elements are just flat out missing"; "sporadically laid out" |
| A7 | Focus | [J] | The play field is the clear focus; the HUD never pulls the eye from it | "user's focus is taken away from the center" |
| A8 | Big screen and frame | [M] M8 | Game screen is about 85 to 95 percent of the view; the station (cabinet, hoop machine, rig, air hockey table) is visible around it and matches the real station | "game screen to be a bigger part of the UI"; "you can see the cabinet around the game"; "bagel tennis is on an air hockey table" |
| A9 | One text size per type | [J] | Same element type, same text size and style, on every game and device | "different sized texts for different UI elements of the same type feels off-putting" |
| A10 | Purpose | [J] | Every element has a function; no duplicates or filler | "completely redundant, like the two images of the snake" |
| A11 | One control family | [J] | Buttons, pads and sticks share one silhouette family; no one-off shape | "the octagonal button ... feels out of place" |
| A12 | No overlap, aligned | [M] M1 M2 M7 | No element overlaps another; edges, margins and baselines align on a pixel grid; consistent gaps | "some overlap and misalignment between UI components" |
| A13 | Breathing room | [J] | HUD elements have clear space around them; the top strip is not congested | "UI elements feel incredibly congested" |
| A14 | One arcade | [J] | All seven games look like one family (same frame logic, strip, type, palette) | "consistent styling"; "all of these arcade games" |
| A15 | Child test | [J] | A child understands every element and the objective in five seconds without reading | "totally intuitive" |

Output format for the judge (at most 40 lines, written to the report path in its brief): one row per line A1 to A15 with the **lowest score across the games**, the game that got it, and one sentence of evidence; then a list of concrete defects per game (element, what is wrong, where); then PASS or FAIL (PASS only when every line is 8 or more).
