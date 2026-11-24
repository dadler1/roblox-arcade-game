# Visual release gate: build report (R-0055)

Result: I built and committed VG1, VG2 and VG3. One Studio run proved the chain on 5 of the 24 shots. The diff found exactly the planted change. The measured lines and the judge did not find it. The page is `docs/releases/2026-11-24-second/review.html`. I did not save, publish or push anything.

Commits: VG1 `b064590`, VG2 `ca6382c`, VG3 `fe3c8a0`, and one commit for the Studio-run fixes and this evidence (see `git log`).

## What each ticket does

| Ticket | What it does | Command |
| --- | --- | --- |
| VG1 | `tests/golden-shots.json` lists 24 shots: 16 screens (phone landscape, phone portrait, tablet) and 8 venue views. `scripts/visual-diff.py` compares two shot folders and writes `diff.json` and one diff image for each changed shot. `scripts/studio/gate-shots.luau` puts the camera at a fixed place. | `python scripts/visual-diff.py diff <baseline>/shots <new>/shots --out <release dir>` |
| VG2 | `scripts/mockjudge/studio-audit.mjs` runs the M lines (M1 to M5, M7, M9) on the measured rects of a capture. M6 is UNKNOWN and M8 is N/A. It feeds `brief.mjs`, `aggregate.mjs` and the `mockjudge` agent. `scripts/studio/gate-measure.luau` measures the rects. | `node scripts/mockjudge/studio-audit.mjs audit\|plan\|verdicts ...` |
| VG3 | `scripts/visual-gate.py` files a capture (`collect`) and writes `review.html` (`review`). The launch checklist and the workflow Ship step carry the line "Before a publish, run the visual release gate and open the page." | `python scripts/visual-gate.py review <label>` |

The full order of steps is in `docs/releases/README.md`. The tests are `tests/specs/visualdiff.spec.luau`, `studiojudge.spec.luau` and `visualgate.spec.luau`. Each runs a selftest of its tool.

The shot list is in `tests/`, not in `tools/rbxtest/` as the pack says. `tests/specs/rbxtest_kit.spec.luau` keeps the kit files free of game names.

## The Studio run (one stretch, lock held by `visual-gate`)

1. Studio was in sync (`0 differ (278 scripts)`), so I pushed no script. Device: iPhone 17 Pro, landscape. The pictures are 627x288 (the Studio pane), the viewport is 750x381.
2. Baseline set `2026-11-24-baseline`: 5 shots (hud-land, shop-land, wheel-menu-land, wheel-reveal-land, venue-lobby). Second set `2026-11-24-second`: the same 5 shots.
3. Planted change: in the playtest copy of the Shop, the Close button moved 12 px to the right. It exists only in the playtest and vanished when play stopped. The venue and the place file were not touched.
4. Result: `python scripts/visual-diff.py diff ...` gives 4 same and 1 changed: `shop-land`, 948 pixels in the box [459,75,42,34]. That box is the Close button at both places.
5. Judge: 3 `mockjudge` agents judged `shop-land` (about 19k tokens each). All 8 lines passed. They did not see the moved button.
6. Measured lines: `shop-land` has rects (M1, M3, M4, M5 ok, M6 UNKNOWN). The other 4 shots have no rects and show UNMEASURED.

Evidence: `docs/releases/2026-11-24-second/` (`diff.json`, `audit/`, `rects/`, `judge/`, `verdicts/`, `review.html`, and the ignored `shots/` and `diff/`). Pictures live in `docs/releases/<label>/shots/` (about 0.4 MB a set, Git ignores them).

## What the run taught (fixed in the fix commit)

- A first second set differed from the baseline in every shot, because the game camera was in a different place. The fix: set the same fixed camera before every shot. Both sets in the evidence use it.
- Some parts move by design: the idle avatar, the prize icons, the wheel disc. They gave false changes. The fix: `maskRel` in the shot list (a box as a fraction of the picture). I took the boxes from the first diff. They are masks for the moving parts, not for a UI element.
- `gate-shots.luau` failed on a zone that is a Folder (no `GetPivot`). Fixed.
- `visual-gate.py collect` failed when the picture was already in place. Fixed.

## What is not verified

- 19 of the 24 shots were not captured: all portrait and tablet shots, results, goals, board, arcade, clash and 7 of 8 venue views. The `click` and `mog` setups are not tried.
- The M lines found no fault in the real shop. The planted off-centre panel only the selftest proves it (`node scripts/mockjudge/studio-audit.mjs selftest`), not by a Studio capture.
- The judge and the M lines do not see a 12 px move of one button. Only the diff sees it. The gate needs the diff for that kind of change.
- Masks use picture fractions, so a different pane size can need new masks.
- `review.html` I checked by text (banner, 6 embedded pictures) and did not open it in a browser. The browser pane refused the `file://` path.
- I took the two sets one after the other, so the diff proves nothing about drift over a code change.
- Daniel did not open the page.

## Follow-ups

- Capture the other 19 shots in a second run (a `Needs Human` card is not needed: a script can drive all of them, except maybe `click` and the clash).
- Daniel rates about 20 captures to become anchors (`Needs Human`, after the full baseline).
- Hide the idle avatar with a Studio-only dev command to remove most masks.
