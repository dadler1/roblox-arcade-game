## Code review: wheel-prize-shimmer, commit 67f5b69 (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31); changed nothing here (no pets, perks or paid-random change).
Lessons applied: motion beat is not proven by a still (2026-11-14); wheels show what can be won; visible prizes on wheels.

**Verdict: FIX FIRST** (0 Blocker, 1 Major, 4 Minor). The code is sound and safe; the Major is that on the binding phone size, and on the spin screen, Daniel sees no shimmer.

**Checks** - `scripts/check.sh --summary`: 217066 checks, 0 failed, 163 spec files, all passed.

## What the captures show (opened with Read)
All three captures show the Prize Wheels LIST (three cabinets, Spin and Odds), none shows the spin screen, the reveal, or Prizes and odds.
- 750x381: pies, prices, Spin and Odds only. No prize tiles at all, so nothing can shimmer. Not visible.
- 401x778: four chips per cabinet with percentages; small white plus stars on the Epic and Legendary chips. Tiles are visible; a still cannot show the glint or motion.
- 1375x1032: three full wheels with face chips plus four row chips each; stars on Epic and Legendary chips are thin and small. Tiles visible, the shimmer is not provable from a still. No filmstrip was recorded (builder admits it).

## Which screen Daniel sees the shimmer on
- "In the spin menu, rewards should be flashing": the Prize Wheels cabinet screen (WheelMenu.openList) is the one that shimmers, but only on phone portrait and tablet/desktop (rows of chips, plus face chips on the wide wheels). On phone landscape (750x381, the binding size) it shows NO shimmer: `WheelLayout.chipsShown("short")` is false (src/shared/WheelLayout.luau:80) and the 96 px pie has no face chips.
- The spin screen (runSpin) registers its face and strip chips but pauses from the first frame (WheelMenu runSpin, `PrizeShimmer.pause(true)`), so nothing shimmers there at any time. If Daniel means the screen where the wheel turns and the prize appears, he sees a static screen. The Prizes and odds screen and the reveal card are calm by design.
- If shimmer must show on the phone-landscape cabinet screen, it needs prize chips (or a featured prize disc) added to the short layout in `WheelLayout`/`openList` (`WheelMenu.luau` pie row, around the `listWheel(pieRow, ...)` call), or the shimmer put on the pie rim. To show on the spin screen it has to run on the strip chips (`prizeChip(strip, ..., true)` in runSpin) while paused only for the wheel face; that is a PO decision against the "pauses during the spin" approval.

## Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/client/WheelMenu.luau (runSpin `PrizeShimmer.pause(true)`); src/shared/WheelLayout.luau:80 | Criterion U1/R-0051 is unmet where Daniel looks: no tile shimmers on 750x381 and none on the spin screen at any size (builder deviations 1 and 2, judged: honest, but they leave the request not delivered on the binding device) | Daniel opens the wheels on a phone in landscape or spins: sees no flashing | PO decision: chips on the short list, and/or shimmer the strip chips (not the turning face) during the spin; or Daniel accepts in writing |
| Minor | src/shared/Config.luau (`MaxAnimated = 64`) vs pack 24 | Pack promise (24) broken, disclosed. Cost is measured (62 gradients 0.08 ms) so I accept the number, but S4 (25 percent at peak) is only proved for 24 tiles (spec lines 98-125); the real list has 62 | Flash-share claim unproved at 62 | Add a 62-tile case to the spec (same golden-ratio per tier); update pack text to 64 |
| Minor | PrizeShimmerDriver.luau:114-142 | Epic uses 3 instances and Legendary 5; pack said at most 4 | Small; instance budget | Accept; update pack |
| Minor | src/client/WheelMenu.luau (openPanel) | `pause(false)` at every panel open and no un-pause when the spin panel closes with no next panel: Paused stays true until the next WheelMenu panel | Harmless today (no tiles) | None needed; note |
| Minor | PrizeShimmerDriver.luau:36-42 | `ratio` clamps at 1 only; relies on StrokeBright 0.7 above breath and glint, a tuned Config could brighten silently | Flat colour, not a safety issue | Add a spec guard that tier peaks stay under StrokeBright |

## Deviations judged
1 no chips on short list: valid reason, needs PO (the Major). 2 spin screen static: faithful to Daniel's approval, same Major. 3 cap 64: accepted, see Minor. 4 plus-shaped stars not DrawnIcons: accepted (cheaper). 5 deferred-signal fix: see below.

## Checked and fine
- Flash safety: `flashesPerSecond` shipped max 2.22 (Legendary), ceiling 3, spec guards a tuned config; ring and stars only (gradient on the UIStroke plus 2-bar stars); star peak 0.8, ring 0.6; raised-cosine ramp; `resolve(r, true)` is time-independent and has no stars; colours cream and tier only (no red); reduced motion makes the driver disconnect Heartbeat and re-read once a second; paused during spin and reveal; Prizes and odds not registered (`itemDisc` untouched there).
- One Heartbeat connection at 30 Hz (driver:192-200), no per-tile thread or tween; one polling task only while count > 0.
- Cleanup: `remove` is guarded by `handle.removed` (no double removal), disconnects its AncestryChanged, handles the disc still parented, and refreshes at zero. Deferred-signal fix verified: `dropWithin(panel)` removes only the closing panel's tiles and leaves pause alone; the cap path sweeps tiles already out of the tree (driver:253-262, uses `armed` so a not-yet-parented disc is not dropped). I found no leak and no tile removed twice. Builder measured 10 open and close cycles back to baseline (not re-run by me; needs Studio).
- No change to odds, costs or payouts: no server, WheelRules or Config.Wheels change in the commit; Config edit is one new table (`Config.PrizeShimmer`) only; the full suite passes.
- Style: `--!nonstrict`, tabs, tunables in Config, pure module plus Lune spec (22,162 checks).

**Acceptance criteria** - S1 to S5 met (spec, check.sh; S4 at 24 tiles only). U1 not met on 750x381 and the spin screen (the Major). U2 needs Studio (no recording). U3 met by builder trace, needs Studio to re-check. U4 met (builder trace). U5 met by design. U6 needs Studio (measure-ui not run). U7 partly (tick cost measured, fps not). U8 not done.

**Missing or untestable criteria** - Nothing covers "visible on the phone-landscape cabinet" or "visible on the spin screen"; U1's text says wheel face at rest but the pause rule contradicts it on the spin screen.

**Test plan** - Pack rows S1-S5 exist and pass (`lune run tests/run prizeshimmer`, whole suite). U1-U8 are L4/L3 and belong to the Studio agents; the strip sheet, measure-ui, perf and policy note are missing.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Shimmer visible on the phone-landscape cabinet and on the spin screen (PO decision) | Layout and pause decisions | docs/cards/wheel-prize-shimmer.md | ui-reviewer strip on 750x381 and spin screen |
| Filmstrip, measure-ui, perf fps, policy note (U1/U2/U6/U7/U8) | Studio stretch overran | same | ui-reviewer note `wheel-prize-shimmer-ui.md` |
| 62-tile desync spec | not written | same | `lune run tests/run prizeshimmer` |

## Re-review (pass 1 of 2, commit 0637fc5): READY
check.sh: 217267 checks, 0 failed, all passed.
| Previous finding | Status | Where |
| --- | --- | --- |
| Major: no chips on 750x381 | fixed | WheelLayout.luau `_list` short branch (name+cost row, pie, 2x2 chips), WheelMenu.luau `buildChipGrid`; spec rows: 44x44 taps, 8 px grid gap, centred, equal 8 px margins, Odds >= 84x44, pie 8 px above buttons |
| Minor: 62-tile case | fixed | prizeshimmer.spec 62-tile mix, worst share <= 15 of 62 |
| Minor: StrokeBright guard | fixed | prizeshimmer.spec (StrokeBright > RingPeakCap; peak and glint under it) |
| Minor: pause outlives spin panel | fixed | Driver.resumeIfIdle (count == 0 only) hooked on `panel.Destroying:Once` in runSpin; no new connection or handle left |
| Minor: pack text (64, 5 instances) | fixed | pack and build note updated |
Spin height on short is unchanged (S.spinH); narrow and wide branches unchanged; wheel and economy specs untouched. No new findings.
Looked at: built-750x381 shows three cabinets, name and cost on one row, pie left, 2x2 chips right, Spin and Odds below, no overlap, margins even. Filmstrip (8 frames over 3.3 s) shows chips on every cabinet; trace shows Rare/Epic/Legendary ring 0.46-0.97, rotating band and Legendary star flicker (peak 0.8), Common static 0.79-0.82, all moving as designed, no flash spikes. The 401x778 and 1375x1032 captures not opened by me beyond the commit stat; L3/L4 device checks stay with the Studio agents.
