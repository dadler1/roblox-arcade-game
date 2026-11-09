# Judge round 4: ui-arcade-followups mockup (R-0041)

Evidence: the 9 After frames and frame 19 opened at 1:1, the Before frames 11 and 13, v9-00 to v9-12, the measured file, the rubric and the reference JPG. The v9 column is my own reading of the v9 PNGs on the same rule. The mockup column is the absolute lowest score, inherited defects included. DELTA counts only new or worse defects.

| Line | v9 lowest (game) | mockup lowest (game, frame) | DELTA | pixel evidence |
|---|---|---|---|---|
| A1 Retro read | 8 (Bagel 401, v9-10) | 9 (Bagel 401, 16) | 10 | Pixel font, small palette and pixel glyphs on every After frame; nothing new. |
| A2 Silhouettes | 7 (Run 401, v9-08) | 7 (Run, Racers, Basket, Snake 401: 10, 12, 14, 18) | 7 | Cyan-rimmed title plates (10: 27,63,330x54; 12: 27,57; 14: 27,75; 18: 27,51) are black rectangles inside a cyan rectangle. NEW: v9 has no plate. |
| A3 Pop | 6 (Run 750, v9-03; no pressed state in v9 PNGs) | 9 (Run 401, 19) | 9 | Pads carry a lower shadow; pressed state (19) is darker with the shadow gone and the label dropped. Pressed step is subtle (nit). Cells are not interactive, not counted. |
| A4 Simplicity | 8 (Bagel 401, v9-10) | 8 (Basket 401, 14) | 9 | 14 stacks strip, plate, three cells, power meter and strip; nit only. |
| A5 Reference layout | 6 (Basket 750, v9-02) | 7 (Snake 750, 06; Bagel 401, 16) | 7 | 06: two plaques on the left, one on the right (COMBO 549,120); bands y 0 to 81 and y 225 to 311 are empty. NEW: v9 keeps top and bottom strips. |
| A6 Complete | 6 (Bagel 401, v9-10) | 7 (Bagel 401, 16; Snake 750, 06) | 7 | 16: nothing between y 606 and 684 (78 px), no bottom strip; 06: empty bands as in A5. NEW. |
| A7 Focus | 8 (Run 750, v9-03) | 8 (Run 401, 10) | 9 | Cyan plate 27,63,330x54 is the brightest element above the field; nit only. |
| A8 Big screen | 8 (Snake 401, v9-07) | 8 (all nine After frames) | 10 | Screen shares unchanged from v9 (numbers in brief). Cabinet is cropped out of every frame, so the station is not scored. |
| A9 One text size | 5 (Run 401, v9-08: "230" larger than "37") | 9 (all After frames) | 10 | Strip labels, plates, cells, pads and meter labels use one pixel size; placeholder labels excluded. |
| A10 Purpose | 7 (Basket 750, v9-02) | 9 (all) | 10 | Each element maps to score, time, combo, best, objective or control; no duplicates. |
| A11 One control family | 7 (Run 750, v9-03) | 9 (Run 401, 10; 19) | 9 | Pads and X key share one silhouette and bevel; how-to cells are flat and not tappable (nit). |
| A12 No overlap, aligned | 6 (Bagel 401, v9-10) | 7 (Basket 401, 14; Snake 401, 18) | 7 | No overlaps in any frame (measured). NEW margin mismatch: 14 plate x 27 to 357 while cells and meter run x 9 to 378 and strip text sits at 6. |
| A13 Breathing room | 7 (Brick 750, v9-05) | 7 (Snake 401, 18) | 7 | X key 342,3,42x42 ends at y 45; plate 27,51 starts at y 51: 6 px, the tightest top stack in the set. NEW. |
| A14 One arcade | 6 (Bagel 401, v9-10) | 7 (Bagel 401, 16) | 7 | 16 has no status strip under the top rule, no bottom strip, and an unboxed title 27,81,330x36 where the other 401 games use a cyan plate. NEW. |
| A15 Child test | 8 (Basket 750, v9-02) | 9 (Basket 401, 14; Snake 401, 18) | 9 | Labels and glyphs read at a glance; the yellow arch above REACH THE DOOR in 10 is unclear (nit). |

New defects per frame (coordinates from the measured file, px of the screen):
- 10 Run 401 after: plate "RUN AND ESCAPE" 27,63,330x54 is a rectangle nested in a cyan rectangle (A2); nit on A7 and A15.
- 12 Racers 401 after: plate "MOUNTAIN RACERS" 27,57,330x54, same nesting (A2).
- 14 Basket 401 after: plate "BASKET TOSS" 27,75,330x54 nested (A2); cells 9 to 378 and meter 9 to 378 against plate 27 to 357 (A12).
- 16 Bagel 401 after: no top status strip (only X at 342,3); no bottom strip, so y 606 to 684 is empty; title "BAGEL TENNIS" 27,81,330x36 has no plate (A6, A14).
- 18 Snake 401 after: X key bottom at y 45 against plate 27,51 top, 6 px gap (A13); plate nested (A2); plate margin as in 14 (A12).
- 06 Snake 750 after: plaques SCORE 42,81, BEST 42,159, COMBO 549,120; empty bands y 0 to 81 and y 225 to 311 (A5, A6).
- 08 Brick 750 after: striped side bands behind the plaques are inherited from the v9-05 brick columns; not counted.
- 02, 04, 19: no new defect found.

Inherited, not counted: placeholders "(art)", the dark field boxes, the striped brick columns, the blue table on Bagel.

PASS / FAIL: FAIL. Lines at 7: A2, A5, A6, A12, A13, A14.
