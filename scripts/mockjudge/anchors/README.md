# Judge anchors

The reference frames the judged lines compare against (`docs/product/judge-v2.md`, section 2). Pick the anchor of the frame's kind; the table says which rubric lines it is for. All are 1:1 images (one pixel is one UI pixel at the size in the name).

| File | What it is | Used for |
| --- | --- | --- |
| `arcade-snake-750x381.png` | Approved arcade mockup v9 (`docs/ui/arcade-hud-juice.html`, R-0033, approved by Daniel 2026-11-05), Snake on the cabinet, phone landscape | arcade lines A1 to A7, A9 to A11, A13 to A15 for every arcade frame at 750x381 |
| `arcade-snake-401x778.png` | The same mockup, Snake, phone portrait | the same lines for arcade frames at 401x778 |
| `arcade-baskettoss-1375x1032.png` | The same mockup, Basket Toss on its hoop rig, tablet | the same lines for arcade frames at 1375x1032 and 1032x1375 |
| `wheel-reveal-750x381.jpg` | A Studio capture of the Epic Wheel reveal in the build (`docs/reviews/ui-review-2026-11-07/`) | H11 Same game, H4 One family, H5 Pop for hangout windows at 750x381: the wheel reveal is the built window family at its best |
| `wheel-reveal-1375x1032.jpg` | The same reveal on the tablet | the same lines at 1375x1032 and 1032x1375 |
| `checkers-studio-750x381.jpg` | A Studio capture of the built Checkers table | H11 Same game for board-game frames only, as the "what we have today" baseline. **Not a quality target:** the 2026-11-07 UI review found flaws in it (empty middle panel, a small Leave). Do not use it to pass a line. |

Window, menu and shop frames also compare against `docs/ui/references/top-game-3.png` and `top-game-1.png` (Daniel's reference screenshots of top Roblox games); arcade frames against `docs/ui/references/thin-ice-arcade-ui.jpg`. Those stay in `docs/ui/references/`.

No approved board-game design frame exists yet. When Daniel approves a board-game mockup, export its frames with `node scripts/mockjudge/run.mjs <mockup>` and add the 750x381 and 401x778 ones here, then list them in the table and in `scripts/mockjudge/checklist.json`.
