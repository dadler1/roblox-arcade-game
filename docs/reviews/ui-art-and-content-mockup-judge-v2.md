# Mockup check: wheel list frames, card 8ba094

Date: 2026-11-23. Builder: a1-batch. Offline only.

## What changed

- `docs/ui/ui-art-and-content.html`, frames `f-wl-land`, `f-wl-port` and `f-wl-wide`: the mockup no longer shows word-bar chips. Each cabinet shows the prize chips as built. A chip has a prize disc in its rarity colour, the rarity pips on its edge, and the percent under it.
- The short phone shows a 2 x 2 grid of 40 px discs with no percent. The upright phone shows 42 px discs in one row beside the pie. The tablet shows 58 px discs in one row.
- The Odds button stays on every cabinet. It holds the full odds.
- The short pie is 96 px, as built (the old frame showed 80 px).
- `docs/ui/ui-board-games-arcade-family.html`, table rows: Mancala at 1375x1032 is now 1176x588 (pit 147 wide). Two more stale cells now match the frame data: Four in a Row at 1375x1032 is 903x774, and Mancala at 401x778 is 384x264.

## Result of `node scripts/mockjudge/run.mjs`

| Mockup | Frames | Result |
| --- | --- | --- |
| ui-art-and-content (wheel list frames) | f-wl-land, f-wl-port, f-wl-wide | all three PASS, M1 to M9 clean |
| ui-art-and-content (all) | 20 | 18 PASS, 2 FAIL (f-style, f-style2: M2 off-centre, 4 findings each) |
| ui-board-games-arcade-family | 24 | 24 PASS |

The two f-style failures are not new. The earlier audit in `scripts/mockjudge/out/chk-ui-art-and-content/audit.md` lists the same M2 findings. This card did not change those frames.

## Not done

- The perceptual judges (the `mockjudge` agent, three Sonnet judgments per rubric line) did not run on the new frames. They cost about 76k tokens each. Run them in the PO session if Daniel wants a scored round.
- The mockup title bar still shows the old plate. The build now uses the window tab (card dc8431). The window-family mockup shows the tab.
