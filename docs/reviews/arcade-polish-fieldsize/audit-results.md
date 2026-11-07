# Arcade polish 3: overlap audit on the grown layouts (2026-11-06, owner `arcade-polish-fieldsize`)

Pack `docs/cards/arcade-polish-fieldsize.md`; requirements R-0033 (12, 9, 7) and R-0024 (4).

## How it was run
Studio: The Mog Arcade playtest, device simulator iPhone 17 Pro landscape (750x381) and portrait (401x778), iPad Pro M5 (13in) landscape (1375x1032) and portrait (1032x1375); simulator stopped afterwards. The place was not changed: the audit module was a temporary ModuleScript (`ReplicatedStorage.FsAuditTmp`, deleted afterwards) holding the repo's `tools/rbxtest/studio/overlap.luau` `find` and `collect` unchanged in logic plus a harness. The harness mounts each of the 7 games on the real `Game` gui with `GameShell.new` and the game's own `mount` (made-up start, no server match; Brick Buddies and Bagel Tennis with a static state), waits 4.5 s, and audits the whole PlayerGui (every other gui off; the Tournament banner was not shown). The report receiver could not be used (Studio refuses 127.0.0.1: "not in the Assistant HTTP allowlist"), so the module was written into Studio with `multi_edit`; `uicheck` (style findings) was not run.

## Result (unintended overlaps / offscreen / text overflow; Leave hit in design px, scale 1.000 on all four)
All 28 audits (7 games x 4 devices) read **overlaps = 0, offscreen = 0, overflow = 0**, Leave hit 45 x 45.

| Game | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
|---|---|---|---|---|
| Snake | 0 | 0 | 0 | 0 |
| Snack Drop | 0 | 0 | 0 | 0 |
| Basket Toss | 0 | 0 | 0 | 0 |
| Run and Escape | 0 | 0 | 0 | 0 |
| Mountain Racers | 0 | 0 | 0 | 0 |
| Brick Buddies | 0 | 0 | 0 | 0 |
| Bagel Tennis | 0 | 0 | 0 | 0 |

`clipped` stays above 0 as before (stage tiles cut by the screen clip, the frame pictures that are wider than a portrait view, hills and ridges): by design, not a layout defect.

## One finding, fixed in the second commit
With events firing, the scoring pop digits and the callout ribbon (`GameFx.pop`, `GameFx.word`) lay over the field and read as overlaps (Run and Escape 7 to 12, Snake, Basket Toss on the first short-wait run). They are transient effects over the play by design, so `GameFx` now marks pop, burst and word `IntendedOverlap`; the runs above are after that mark. Without events (the earlier 4.5 s idle audit) they never showed.
