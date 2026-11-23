# Hangout UI rubric (menus, panels, HUD and board games)

Built by the PO on 2026-11-08 from Daniel's feedback (the UI review of 2026-11-07, `docs/product/preferences/ui.md`, `docs/design-review-lens.md`, `.claude/agents/ui-reviewer.md` R1 to R10). It is the judge's rubric for mockups of the venue UI (menus, windows, HUD, board games) the way `docs/product/arcade-retro-rubric.md` is for the arcade games. Judge v2 (R-0042, `docs/product/judge-v2.md`) decides each line one of two ways, shown in the **Decided by** column: **[M]** lines are measured by `scripts/mockjudge/run.mjs` from the browser's own layout numbers (rules M1 to M9; no model estimates a size, a gap or a contrast); **[J]** lines are judged pairwise against an anchor frame by three Sonnet judges in both orders, who are given the measured numbers as facts. Design repeats until every [M] line passes and every [J] line is judged at least as good as its anchor, then Daniel looks (`docs/product/preferences/process.md`).

Score the worst frame on each line and name it. A 10 means a top Roblox game would ship it; a 5 means a first-time developer made it. Judge from the rendered frames at 100 percent, never from the HTML source or the designer's own audit line.

| Id | Line | Decided by | What a 10 looks like |
| --- | --- | --- | --- |
| H1 | Overlap | [M] M1 M3 | No element lies on another unless it is a declared layer (a badge on a card, a tooltip, a reveal card over a wheel); nothing is clipped, off-screen or touching an edge |
| H2 | Centred and aligned | [M] M2 M7 | Icon, number and label are centred in what holds them; items in a row share one baseline; margins equal where items are alike; no off-by-a-few-pixels |
| H3 | Sibling parity | [M] M9 | Buttons, chips, doors and pills in one row, column or cluster are within 10 percent of each other, unless a size difference is declared and obvious (the main action larger: `data-size` on it declares the difference and the audit lists it) |
| H4 | One family | [J] | Every window, button, plate and chip belongs to one family: same outline weight, gloss, radius and palette, from the Menus to the Quests to the Gift to the Results card to the board games; no rectangle nested in a rectangle as the default |
| H5 | Pop | [J] | Nothing is flat: every control has depth (bevel, shine, shadow or pressed state shown); panels have presence; it would be fun to tap |
| H6 | Labelled and clear | [J] | Every button says what it does in a child's words; icons are drawn (never emoji or a text glyph) and carry a word or are obvious; the main action is unmistakable |
| H7 | Hierarchy | [J] | One hero per screen (a wheel, a board, a prize card); the eye lands there first; titles, numbers and notes have clearly different weights; one text size per element type |
| H8 | Sizes that work | [M] M4 M5 M6 | Tap targets at least 44 px, text at least 16 px, contrast 4.5:1, on the phone first (750x381 is the binding layout) and on every other frame shown |
| H9 | Negative space | [J] | Balanced: not crowded in one place, not sparse so that something looks missing; sides calm so the focus stays on the centre |
| H10 | Complete | [J] | Looks finished: every state shown (idle, selected, disabled, empty, long text) has a designed look; no placeholder boxes, no big empty regions |
| H11 | Same game | [J] | Put next to the arcade shell frames and the wheel reveal, a player would think one studio made all of it (colours from the palette, the same chunky gloss) |
| H12 | Child test | [J] | A 10-year-old understands it in five seconds without reading and wants to tap it |

Old judge output format (v1, kept for history; v2 judges answer the checklist in `scripts/mockjudge/checklist.json` and `aggregate.mjs` builds the table):

| Line | Lowest | Frame | Evidence |
| --- | --- | --- | --- | --- |

then "Concrete defects per frame" as a short bullet list (frame, what is wrong, where in px). Say which frames were seen whole.
