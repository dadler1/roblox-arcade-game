## Code review: cards 320 and 318 (review)
Lane: Build (cleanup) · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed the checks.
Quality lessons applied: none touch this diff (no visual change; the shimmer change is a comment, spec and pack text).

**Verdict** — Card 320: READY. Card 318: READY (one Minor in the pack wording).
**Checks** — `scripts/check.sh --summary`: 221,644 checks, 0 failed, all passed. Nothing run in Studio.

| Card | Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- | --- |
| 320 | Minor | src/shared/BumperRules.luau (stepPair, `moved` test); Config SparkTeleportJump = 12 | The jump is measured against the last sample inside the 0.3 s window, not per 0.033 s check. The spec's sanity check only covers 3 checks (0.1 s) of the 52 studs/s worst closing (2 x MaxBumpSpeed 26). | A frame hitch or a replication stall of 0.25 s or more while two cars close head-on near top speed reads as a re-park: that one bump has no spark (history restarts, `near` still set). Rare; cosmetic only. | Optional: scale the limit by elapsed time, or drop the limit to a per-check rate. Not blocking. |
| 318 | Minor | docs/cards/wheel-prize-shimmer.md, "Flash safety", 2nd bullet | The text quotes "Note 4 there: 'no tool is necessary'" as if it were WCAG wording. I cannot confirm that note number or phrase from memory. | A reader treats an unverified quote as normative. | Drop the quotation marks and the note number, or re-check the page and cite it exactly. |
| 318 | Minor (note) | docs/cards/wheel-prize-shimmer.md | `GuiService.ReducedMotionEnabled` is named from the Roblox accessibility page. My local API dump is absent, so I could not confirm the member name. The code uses `UI.reducedMotion()`, which is not affected. | None in code. | Confirm the name when the dump is next available. |

**Card 320 checks**
- Spark regression (3 bumps made 3 bursts, `bumper-fixes-verify.md`): the hit rule is unchanged in `stepPair`. It fires on touching now (nearest of the window), not touching on the last check, and closing at or above BumpMinClosing. The spec's head-on bounce makes exactly one hit at four step sizes. A Studio re-run is still the only proof of the bursts themselves.
- Teleport filter cannot hide a genuine bump at normal rates: 26 x 2 x 0.033 x 3 = 5.1 studs, well under 12. Spec: a 10 stud jump still hits. A jump just under the limit still hits. A re-park then a real bounce still makes 1 hit.
- Prune: `sweepPairs` marks every pair stepped this check with `seen = checkNo` and drops only the rest. A car in the list always has live pairs, and any pair whose car is gone is removed. A pair seen this sweep is never dropped. Order independence (A|B equals B|A) is tested. Clearing while the camera is far away just restarts histories, and a restart with no closing history cannot fire.
- Allocation per check: car rows, puck list, hit lists and history arrays are reused. A state table is created only for a new pair, and the pair-key string only for a hit. The `for ... in book.states` loops allocate nothing. Met.
- Spec covers: prune (count, row removal, pairsClear), a long run (history length bounded, count bounded), NaN, teleport (3 cases), ghost (3 cases), throttle (pairsDue, line 542), cap (five simultaneous hits give SparkMaxPerSecond bursts). Met.
- Ghost filter is new behaviour, justified by the CanCollide-off glide home.

**Card 318 checks**
- WCAG 2.1 SC 2.3.1 title, Level A, the quoted sentence, the 3 per second and the area route (0.006 sr, 25 percent of a 10 degree field, about 341 x 256 px at 1024 x 768), the 10 percent luminance and 0.80 darker-state rule, the saturated red working definition (R/(R+G+B) at least 0.8), and techniques G19, G176 and G15: all match my knowledge of the standard.
- The pack states plainly what was not confirmed: no Roblox flash rule, the `/safety` 404, the forum post seen only as a search summary, WCAG 2.2 not opened, no PEAT run, and whole-screen coverage resting on an estimate. No Roblox quote was invented. Good.
- Spec S6 matches how `PrizeShimmer.sample` animates. Ring and glint share the envelope of `u`, and stars use envelope(u + offset)^1.5. It samples at 240 Hz over 28.8 s, which is two of the 14.4 s repeats of periods 4.8, 3.6, 2.4 and 1.8. Peaks use rise-then-not-rise, so a flat top counts once. Coincident peaks merge. Windows start at each event, which is the worst case. A guard retunes Legendary to 0.9 s and must measure above 3, so the test can fail. Reduced motion is sampled at three phases through `resolve`. Caveat: the guard edits the shared Config table and restores it without pcall, which is harmless in the runner.
- The spec counts a rise and fall as one flash, which is conservative against WCAG's definition. The per-tile result does not prove the whole-screen result, as the pack already says.

**Missing tests** — none new.
**Test plan** — the bumper pack's rows (AC21 and AC22) point to the spec above: exists and passes. The shimmer S6 exists and passes. L3 and L4 rows are left to the Studio agents.
**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Studio re-run of the 3-bumps-3-bursts check and a teleport re-park on the changed spark code | Needs Studio | docs/cards/bumper-cars.md (AC21, AC22) | Verifier lane run |
| Whole-screen flash check (PEAT run or Roblox source) | Not done; stated in the pack | docs/cards/wheel-prize-shimmer.md | Verifier lane PEAT run on a recording |
