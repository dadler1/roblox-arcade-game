# Judge v2 calibration (R-0042, ticket ui-judge-v2)

Run 2026-11-08 by `ui-judge-v2`. Protocol: `docs/product/judge-v2.md`. Result: **every planted defect caught, the known-good frame not failed, in round 1 of at most 3** (no rerun was needed).

Rerun: `node scripts/mockjudge/plant.mjs` (script half, about 20 s, exits 0 on pass), then brief and run the judged half as `judge-v2.md` section 4 says. Evidence kept here: `good.png`, `flat-button.png`, `no-label.png` (the three judged frames, 750x381 at 1:1), `judgments/*.json` (all 18 judges' answers), `aggregate.json` (the per-line result), `calibration-script.json` (the script half).

## Setup

Known-good page `scripts/mockjudge/fixtures/good.html`: a 750x381 hangout window (title tab, close X, three quest rows with a drawn icon, count and chunky Go button) and a game view with a lit screen and field. It passes M1 to M8 with no hint (exit 0). Each planted variant differs from it by one CSS rule (`plant.mjs`, `DEFECTS`). Anchor for the judged half: `docs/ui/references/top-game-3.png` (a top game's shop window). Judges: Sonnet subagents (`model: sonnet`), 3 per order, 2 orders, **6 judgments per frame, 18 in all**, the audit numbers as facts, blind to which control was altered (no hints, no control labels).

## Script half (`run.mjs`, 9 variants plus the good page plus an all-defects page)

| Planted defect | Script | Rule that failed (and no other) | What the audit says |
| --- | --- | --- | --- |
| overlap (count slid 70 px left) | CAUGHT, exit 1 | M1 | text "1 of 2" overlaps icon svg by 19.2x4.3 |
| icon 6 px off-centre | CAUGHT, exit 1 | M2 | content of div#q1-icon is 6 px off centre horizontally |
| 12 px text | CAUGHT, exit 1 | M4 | text "1 of 2" is 12 px (16 px needed) |
| 36 px tap target | CAUGHT, exit 1 | M5 | control button#q3-go is 104x36 (44x44 needed) |
| flat button | not measured; hint X2 | none | button#q2-go looks flat (no shadow, gradient, bevel or lip): the judged lines H5/A3 decide |
| button with no label | not measured; hint X1 | none | button#q1-go has no visible word (icon only): the judged line H6 decides |
| extra: low contrast | CAUGHT, exit 1 | M6 | text "0 of 30" contrast 1.4:1 |
| extra: 10 px gap | CAUGHT, exit 1 | M7 | gap 10 px between div#q1-icon and div.txt in div#q1-row |
| extra: screen at 63 percent | CAUGHT, exit 1 | M8 | lit screen is 63 percent of the view (85 needed) |

Measurable defects caught **7 of 7**, each failing only its own rule (7 of 7 clean). **False fail on the good page: none** (exit 0, no failed rule, no hint). The all-defects page exits 1 and names **9 of 9** planted defects. Both perceptual defects are flagged by a hint (2 of 2) but, by design, left to the judges.

## Judged half (Sonnet, pairwise against the anchor, both orders)

Defect votes are of 6 judgments (3 frame-first, 3 anchor-first); a defect is confirmed at 4 or more. Boxes are the judges' own quotes in PNG pixels.

| Frame | Planted | Line | Defect votes | Confirmed | Evidence the judges quote |
| --- | --- | --- | --- | --- | --- |
| flat-button | flat button | H5 Pop | **6/6** | **CAUGHT** | `588,190,104,48`: middle Go button is a flat purple rectangle with no bevel, lip or shadow (the planted box exactly) |
| no-label | button with no label | H6 Labelled and clear | **6/6** | **CAUGHT** | `588,106,104,48`: top action button shows only a play arrow, no word (the planted box exactly) |
| good | none | every [J] line | at most 2/6 | **no false fail** | the 2/6 votes were style remarks against the polished anchor, boxes in the rows and tiles |

Other lines that also confirmed on the planted frames, all consequences a reader would agree with: flat-button H4 One family 6/6 and H11 Same game 6/6 (the flat button breaks the glossy family); no-label H12 Child test 5/6 (a child may not know what the arrow-only button does). Unconfirmed but close: H10 Complete 3/6 on both planted frames.

Per-line medians on the good frame: H3 8, H4 7, H5 6, H6 8, H7 6, H9 8, H10 8, H11 6, H12 8. So the good frame is **not failed** (no confirmed defect) but is **below the anchor** on H4, H5, H7 and H11: a simple dark fixture next to a professional shop window. That is the protocol working as written (a [J] line is 8 or more only when judged at least as good as the anchor in both orders), and it tells the PO the bar: a mockup must look like it belongs next to a top game, not merely be defect-free.

## Position bias, observed

The orders disagreed by 2 or more on 6 of 9 lines of the flat-button frame (H3, H4, H6, H10, H11, H12; the anchor-first judgments were lower), and on H4 of the good frame. This is why the protocol swaps the order and takes the median over both; where the flag `order-sensitive` shows, the line result is less trustworthy. The planted defects were confirmed 6/6 in **both** orders, so the catch does not depend on position.

## Cost and judge count

18 judgments (3 frames x 3 judges x 2 orders), each a fresh Sonnet subagent: **about 76k tokens and 15 to 29 s each** (75.7k to 77.1k; most of it the agent's own start-up context, the two images are about 1k tokens each). That is **about 456k tokens per frame judged** (6 judgments), about 1.37M for this calibration. The audit script costs no tokens. The expensive part is the agent start-up; a lean judge agent definition without the project instructions would cut it by a large factor (Backlog: "lean mockjudge agent"). (Second pass, same day: measured alternatives and the sampling rule are in `docs/product/judge-v2.md`, "Cost".) A cheaper mode for design-loop iterations is 3 judgments per frame (judge 1 frame-first, judge 2 anchor-first, judge 3 alternating); keep 6 for the pass/fail decision.

## What is still missed

- **Nothing planted was missed.** What the calibration does not show: (1) frames with real art (text over images: M6 stays UNKNOWN); (2) whether three judges are enough on the subtle lines (H3 Sibling parity and H10 Complete were 3/6 on the flat button, borderline); (3) judges' behaviour against the arcade anchor and arcade lines (only the hangout rubric was calibrated); (4) the planted defects were large (a whole button); a smaller flaw (a 3 px lip missing) was not tried.
- The `H3` verdict on the flat frame gave 3/6 defect votes for a progress bar that ends 8 px short in one row; the bars do differ in the fixture (the notes have different widths), so that is a true remark, not noise.

## Update 2026-11-23 (offline tooling wave)

- `aggregate.json` was regenerated from the 18 committed judgments with `passScore` 6. Only the `pass` flags changed (14 lines went from false to true). Medians, defect votes and order flags are identical.
- H3 (sibling parity) is now a measured line: rule M9 in `run.mjs` decides it, and `checklist.json` has no H3 entry. The H3 judgments above are history. The script half of the calibration now plants 17 defects (four new: svg text at 12 px, dim svg text, dim field text, two sibling buttons of 104 and 140 px) and all 17 are caught with no other rule failing.

## Update 2026-11-23: arcade rubric calibration (card 8b6022)

Result: **the judges confirmed 13 of 13 planted arcade lines.** A strict majority of the 6 judgments reported a defect with a pixel box. The known-good fixture also got defect votes on 7 of the 13 lines. So only 8 lines show a clear difference between the good and the planted frame. Details follow.

Setup:
- New fixture `scripts/mockjudge/fixtures/good-arcade.html`: one 750x381 arcade frame (night cabinet, lit screen, green field, two plates, two keycaps). It passes the audit rules M1 to M9.
- New script `scripts/mockjudge/plant-arcade.mjs` writes four planted frames. Each frame has defects on different lines: forms (A1, A2, A3, A9), content (A4, A10, A11, A15), layout (A6, A7, A13) and family (A5, A14). The plan is in `docs/reviews/judge-v2-calibration-arcade/plan.json`.
- Anchor: `scripts/mockjudge/anchors/arcade-snake-750x381.png`. Rubric: `arcade`. The `mockjudge` agent (Sonnet, lean) ran 6 judgments per frame, 36 in all with the family rerun. Each cost about 18k tokens and about 15 s. That is about 650k tokens.
- Evidence: `docs/reviews/judge-v2-calibration-arcade/` (the five frames as PNG, `judgments/*.json`, `aggregate-*.json`, `plan.json`).

Catch rate (defect votes of 6; 4 or more confirm):

| Frame | Line planted | Votes | Confirmed |
| --- | --- | --- | --- |
| forms | A1 smooth rounded plate | 6 | yes |
| forms | A2 round Pause | 6 | yes |
| forms | A3 flat Leave | 6 | yes |
| forms | A9 two value sizes | 6 | yes |
| content | A4 name and portrait box | 6 | yes |
| content | A10 score twice | 6 | yes |
| content | A11 octagon Pause | 6 | yes |
| content | A15 unexplained codes | 6 | yes |
| layout | A6 small field, empty screen | 6 | yes |
| layout | A7 huge BONUS banner | 6 | yes |
| layout | A13 crowded plates | 5 | yes |
| family | A5 HUD over the field | 5 (one box dropped by the aggregator) | yes |
| family | A14 pastel palette | 6 | yes |

The judges quoted the planted box on every confirmed line (for example A9: the 24 px Score value against the 16 px Time value).

What this does not prove:
- **The good fixture is not clean.** It got 4 or more defect votes on A1, A2, A3, A5, A6, A14 and A15. A plain CSS frame next to a hand-drawn pixel anchor looks weak. It had 0 of 6 votes on A4, A7, A9, A10, A11 and A13. So A1, A5, A6, A14 and A15 do not separate good from planted: the median was the same or one point apart. A2 (6 against 4), A3 (6 against 4), A4, A7, A9, A10, A11 and A13 do separate them.
- Order bias showed again. On the good frame 4 of 13 lines differ by 2 or more between the two orders (A1, A2, A6, A14).
- Two defects did not show in the first run. A CSS rule lost against an inline style. I added `!important` and ran the family frame again. The first family run is in `scripts/mockjudge/out/arcade-calibration/briefs-v1/` (git-ignored).
- All planted defects are large. A 3 px bevel missing was not tried.

Follow-up: give the fixture pixel art, such as a textured field and a drawn snake. Then run the good frame again. The goal is no defect votes on A1, A5, A6, A14 and A15.
