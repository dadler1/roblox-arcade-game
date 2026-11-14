## Code review: R-0043 P6, commit 6ed1cac (review)
Lane: UI/client · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked.
**Verdict: READY** (0 Blocker, 0 Major, 2 Minor).
**Checks:** `scripts/check.sh --summary`: 137175 checks, 0 failed, all passed. `lune run tests/run clashlayout` 226/0, `clashscript` 102/0, `mogtimeline` 216/0.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/shared/Config.luau:1538, tests/specs/clashlayout.spec.luau:205-208 | `DisclosureShown = true` is a hand-set literal, so the "Enabled needs DisclosureShown" spec cannot fail on a missing line. | Someone removes the disclosure label in Mog.luau; the spec still passes. | Add a spec that `ClashLayout.setBonusLine()` contains "never taken" and its percent; have the client check that the three call sites exist. |
| Minor | src/client/ClashMeter.luau:784 | `task.delay(delay, show)` for the round result is not stored or cancelled in `destroy`. | None today: `show` checks `self.destroyed` and the round number, so it only costs a no-op wake. | Store the thread and cancel it, as `matchThread` is. |

**Checks of the brief**
- Server authority: the client fires only `MogPick(round)` (ClashMeter.luau:740) and the rematch votes (841, 850). The needle and the lock pin are display only, computed from server `sweepAt` through `deps.serverNow` (_lock, 735). The result, winner and plates come from the server's `roundResult`. `onStopped` is a confirmation only. No client score or outcome is trusted.
- Lock lamp rule: `ClashLayout.lampsFor` returns `opp = opponentStopped and (youLocked or closed)` (ClashLayout.luau:240). ClashMeter.luau:604 uses it, and the specs cover it.
- Sizes: Stop is 44 px (spec line 66, MinTap). `UI.make` text defaults to `Config.UIKit.MinText` (ClashMeter:65). The disclosure labels use Min and Max 16. The layout math is pure in ClashLayout and tested.
- Sweep: `showcaseEntries("sweep")` is empty and a spec fails on any showcase action in the sweep (clashscript.spec:224-230). Sfx cues exist only at the sweep start, at your own lock and at the result. I read these as UI feedback, not presentation.
- Camera modes: `sweepShot` is a still in Calm and nothing in Off, and specs check each mode (clashscript.spec:122-123).
- Set bonus disclosure: the text reads "Worn set bonus +N% aura, never taken." It shows on both challenge cards, in the menu before the Challenge buttons, and in the result. The server pays the bonus only when `Enabled` is true (AuraService.luau:152), and the disclosure is gated on the same flag, so it is always there before the bonus can pay.
- Flag: `Config.AuraClash.Enabled = false` (Config.luau:1487). Nothing changes for players.
- Conventions: `--!nonstrict`, `UI.make` and `UI.chunkyButton`, tunables in `Config.AuraClash`. Icons are drawn in DrawnIcons (padlock, stopSign, check) and the sources have no emoji.
- Cleanup: `destroy` disconnects `self.conns`, cancels `matchThread` and destroys the gui. `RenderStepped` runs only in the ready, sweep, locked and closed phases. The sweep loop only sets the needle position, with a full render on a bulb change. The `goFace.InputBegan` connection is not in `conns`, but its button is destroyed with the gui. Determinism: no `math.random`, `os.clock` or `pairs` in the shared modules.

**Acceptance criteria:** I did not receive the pack's criteria text. I checked the scope in your brief (items above); the on-device looks (Studio screenshots under docs/reviews/aura-timing-clash-p6-ui/) need Studio and are for the UI reviewer.
**Missing or untestable:** see the first Minor. `MogCutscene.handleClash` wiring is covered only by the Studio check script (scripts/studio/clash-overlay-check.luau), not by Lune.
**Missing tests:** none blocking.
**Outstanding items:** Both Minors, as optional Backlog cards.
