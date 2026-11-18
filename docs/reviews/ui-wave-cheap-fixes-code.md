## Code review: ui-wave-cheap-fixes, commit 11ae966 (review)
Lane: Fix · Risk: normal · Trends brief: current (review by 2026-12-31; nothing in it touches this diff)
Lessons applied: "look before you present" (all five key captures opened), phone landscape first (750x381 checked).

**Verdict: READY** (0 Blocker, 0 Major, 3 Minor). The one acceptance gap, the official Roblox flash-safety citation, is a PO decision, not a code defect.

**Checks** — `scripts/check.sh --summary`: 219180 checks, 0 failed, 168 spec files; all checks passed. `git show --stat -- src` shows no DataService, ShopService, Net or payout file changed. Config change is one line (`Doors.NoticeMinWidth = 240`).

| Severity | file:line | Problem | Scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `src/client/Quests.luau` (Modal.changed handler, in `Quests.start`) | A card hidden by an open window keeps its slot but its hold clock stops; a window left open for minutes holds the queue (by design, nothing is dropped). | A player who leaves the Style window open never sees queued quest toasts until closing. Acceptable, but no cap on queue length was checked. | Log; optionally cap the queue. |
| Minor | `src/client/UI.luau:774-787` | The depth guard is dead weight today (the hysteresis settles in one step) and `depth` is not reset if the TextSize write throws. | A throw leaves `depth` at 1; one more nested call would then be refused. Only reachable on an engine error. | Wrap in pcall or leave. |
| Minor | `src/client/PrizeShimmerDriver.luau:129` | The attribute text claims the `Cross` child is covered by the ancestor rule; I checked `overlap-audit.luau` and the builder's 0-overlap result at the three sizes supports it, but there is no spec for it. | None now; a later audit change could bring back 12 findings. | Note only. |

**What I checked per item**
1. ShimmerStar: `tall` frame is tagged `IntendedOverlap` (PrizeShimmerDriver:129); spec row added; builder's audit: 750x381 0 findings (was 12), 401x778 0, 1375x1032 0 (9, 9, 23 stars all tagged). I did not re-run Studio. Met on the builder's evidence.
2. Notice: `DoorLayout.noticeAxis`/`bandRight` move a notice that would be under 240 px to the band right of the readout; `Doors.hintRect` uses it. 626x744 row exists in `hudcentring.spec` (passes in the suite); capture shows one 359 px card, not four one-word lines. The tournament banner drop under the bar (`TournamentLayout.top`) is an extra change with its own spec; capture shows the banner clear of the bar.
3. Title fit: `WindowLayout.stepTitleSize` adds 8 px hysteresis once the title is at the small size, so the answer is the same on re-entry; write only on change; depth guard of 2. New `windowtitlefit.spec` (91 lines) covers every width, inset and reserve and passes. The other `TextBounds` handlers (UI.luau:496, WheelMenu:101, UIArcade:488, ClashMeter:437) only move icons or positions, never write a text size, so they cannot loop the same way. Bot seeds 1 to 5 reported by the builder: no re-entrancy line.
4. Toasts: `pump` now waits on `busy() or windowOpen()`, nothing is dropped, the queue is FIFO and one toast is still up at a time (the loop structure from 49836e2 is unchanged). `holdCard` stops the clock while a window is open. `Modal.changed` hides the up card and a deferred pass restores it when the last window closes (handles replace-in-one-frame). The gift card reappears after close (750, 401, 1375 captures).

**Captures opened (what I saw)**
- `626-notice-gift-card.jpg`: "Gift ready! Tap to open +5" with icon and X in one card, right of the pill/bar, clear of the Aura name; no stacked one-word lines. Good.
- `626-tournament-banner-under-bar.jpg`: Aura Tournament card with Join and X sits under the earned-today bar with a gap; "Play, win, aura up!" toast stacks under it. Good.
- `750-gift-card-hidden-under-window.jpg`: Prize Wheels window with three cabinets, no card anywhere over it. Good.
- `750-gift-card-back-after-close.jpg`: card right of the Goals and Gift column, above Spin, clear of the door labels (Help, Battle, Emotes, Style sit just above it, close but not touching). Good.
- I did not open the 401 and 1375 captures; they are read from the builder's description only.

**Acceptance criteria**
| Criterion | Status | Where |
| --- | --- | --- |
| 1 audit 0 failures at three sizes | met (builder's Studio run) | PrizeShimmerDriver:129 |
| 1 official Roblox source cited | not met, PO to decide (see below) | `wheel-prize-shimmer-build.md` lines 68-80 |
| 2 notice at 626x744 and three sizes, spec row | met | DoorLayout, hudcentring.spec |
| 3 no re-entrancy, spec guard | met | UI.luau:774, windowtitlefit.spec |
| 4 no toast over an open window | met for the Wheels window; Goals panel not tapped in the engine (needs Studio/verifier) | Quests.luau |

**Photosensitivity note.** It cites no official Roblox page. It lists what it read (Community Standards, content ratings, the age-restricted help article, a 404 health notice, a 2019 DevForum opinion) and says plainly it is not a clearance. As benchmarks it uses Xbox Accessibility Guideline 118 and WCAG 2.3.1 (3 flashes per second), against designed peaks of 0.25 to 2.22 per second, smooth ramps, reduced motion honoured. Acceptable as an honest interim, labelled non-final; the criterion stays open for Daniel to paste Roblox's General Health Notice text.

**Missing or untestable criteria** — Goals-panel open path, tapped Gift panel, and phone fps were not run; the 0.6 s blank-chip pop-in and Common/Rare rings are logged, not changed, per the pack.

**Missing tests** — none; new logic has specs (hudcentring, tournamentlayout, windowtitlefit, prizeshimmer). The Quests queue/hide logic is client code with no spec.

**Test plan** — rows 1 and 4 are L3/L4 evidence (builder captures); rows 2 and 3 L1 specs exist and pass.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Official Roblox flash-safety citation | no page found | docs/cards/ui-wave-cheap-fixes.md | Daniel pastes the General Health Notice, or accepts the benchmark note |
| Goals panel and Gift panel open with a toast pending | no tap input in the build run | same | verifier lane capture |
