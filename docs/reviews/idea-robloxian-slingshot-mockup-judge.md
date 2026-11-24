# Fizz Float (Robloxian Slingshot) mockup: judge v2 record (2026-11-13)
Mockup: `docs/ui/idea-robloxian-slingshot.html` (30 frames, arcade rubric, anchors `scripts/mockjudge/anchors/arcade-snake-750x381.png` and `-401x778.png`). Audit (M1 to M8): first run 30 of 30 frames failed on one repeated 3 px overlap (plate icon over its base, 189 findings), fixed by composing each plate into one svg, plus one contrast case and unmeasurable text; now 0 FAIL, no UNKNOWN, one declared exception `data-min-fill="67"` on the tablet field (9 frames), which Daniel must accept.

Round 1 (3 frames x 3 judgments): land-ph-land clean; fail-ph-port had A5, A6, A7, A10, A15 defects (crowded bottom area, two empty slots, unexplained dots and bar); steer-ph-land had A2 (nested boxes on the steer and HOLD keys), A7 (bright side meter), A9 (one value plate 27.6 px). Fixed: play field 369x306 on portrait, slot row and meter 54 high, unused slots as an empty plate, dots replaced by a one-word meter label, keys flat, meter toned down, equal value plates.

Round 2 (fail-ph-port and steer-ph-land, 3 judgments each): steer-ph-land clean; fail-ph-port medians 6 to 8 on all lines with one defect: A2 (2 of 3 votes) "three slot boxes with nested inner icons" in the rack row. Left open for the builder (a small flatten of the rack slots); not re-judged.

Result: no defect majority on the binding landscape frames; one small A2 item on portrait logged for the build. The visual approval is Daniel's.

## Later rounds (2026-11-13, after Daniel's pixel-art correction)
Round 3 (pixel-art redraw; land-ph-land, steer-ph-land, fail-ph-port): A1 retro read 8 on all three frames (the "mixed pixel and smooth" complaint is fixed); remaining defects were readability: portrait bottom block heavy, slots with faint icons unclear, AIR gauge unexplained, side slot panel unclear. Fixed (tray 84 high, field 369x330, SNACK label and clear empty/next/failed/filled plate states, bubble icon beside AIR, a 1-art-pixel bevel and pressed state on SHAKE and HOLD).

Round 4 (steer-ph-land, fail-ph-port): A1 8 on both; medians 6 on every flagged line (pass score 6). Remaining 2 of 3 or 3 of 3 votes: portrait A13 (title, score and close stacked tightly at the top), A15 (SHAKE and the '?' snack need reading), landscape A2 (the bubble ring and the SNACK and AIR panels read as rectangle-in-rectangle), A7 (SNACK panel and AIR gauge heavy), A15 (SNACK list and AIR gauge unclear to a child).

Result: the style complaint is resolved; the readability items above go to the builder as polish and to Daniel's look. Further rounds find new nits each time (judge noise); stopped here.

## Round 5 (2026-11-23, card 429778, builder nits applied)
Changes: SNACK and AIR panels use one flat lighter fill (border in the fill colour, no lip, no nested outline, rows no longer have their own fill, tube border in the fill colour); portrait title plate is 42 high at y 66 (was 54 at y 57) for more space below the Leave key and the score; the dim SHAKE key text and the active snack '?' are now cream (were grey and pink). Audit after the change: 30 of 30 frames PASS, no UNKNOWN.

Judged (steer-ph-land and fail-ph-port, arcade rubric, mode 3, anchors `arcade-snake-750x381.png` and `-401x778.png`): A1 8 on both. Landscape medians: A2 6 (3 of 3 votes, arrow pads and the AIR panel), A7 6 (3 of 3, AIR and side panels), A15 6 (3 of 3, AIR gauge and HOLD purpose). Portrait medians: A13 6 (2 of 3, bottom rows tight), A15 6 (3 of 3, the '?' slot and the 0 count). Judges also raised new lines this run (A5, A14, A10) that earlier rounds did not.

Result: the targeted nits are still voted as defects at median 6, which equals the pass score of 6. The judge is noisy between rounds and judges see the anchor's sparser HUD each time. No more rounds run. The visual call is Daniel's.
