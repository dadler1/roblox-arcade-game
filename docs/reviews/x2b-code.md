## Code review: X2 quest board, client part X2b-1 (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked.

**Verdict:** ready (no Blocker, no Major). 3 Minor findings.

**Checks:** `scripts/check.sh` passed (10736 checks, 0 failed, 41 spec files).

Scope: `src/client/Quests.luau`, the `Main.client.luau` diff, and the new `Config.Quests` keys. I did not use Studio.

### Checks that came out clean
- **Client trust:**
  - The client sends only `QuestRequest` (no payload) and `QuestSwap(slot.index)`. The server validates the slot number and rate-limits both (`QuestService.luau:174-211`).
  - No reward, progress or done state is computed on the client. Toast amounts come from `payment.reward` and `slot.reward`.
  - The "All done" total is a sum of server values. It is display only.
- **Nil safety:**
  - `onState` returns early unless `msg.view` is a table.
  - `msg.payments`, `msg.changes` and `msg.swap` are all guarded.
  - `QuestRules.view` always returns `slots`, `weekly`, `swapUsed` and `allDone`, so `view.weekly` and `view.slots` never nil-error.
  - A locked state is handled: `refreshButton` hides the button, and `renderPanel` shows `lockedBody` before touching `slots` or `weekly`.
  - The empty-slots case is safe: `doneToday` loops zero times, and `showAllDone` only runs when `allDone` is true (the server requires all slots present).
- **Panel redraw loop:** the `AbsoluteSize` signal is on `bodyFrame`, whose size depends only on the panel. `renderPanel` rebuilds only the children, so it can't change the body size and there is no loop. The signal dies with the panel.
- **Leaks:**
  - The one persistent connection is `QuestState.OnClientEvent`, connected once, guarded by `if goalsButton then return`.
  - Tweens are one-shot.
  - The `task.delay` calls are all guarded by `panelOpen`, `swapping` or `view`.
  - The toast pump thread exits when the queue is empty.
  - A build error is caught by `pcall`, so `playing` is reset.
- **Conventions:**
  - `--!nonstrict`, tabs, `UI.make`, tunables in `Config.Quests`.
  - Sfx names `Point`, `Collect`, `LevelUp`, `BrickPop` and `Denied` all exist in `Sfx.luau`.
  - Icons `heart`, `star`, `flag`, `flame`, `play`, `trophy` and `spinner` exist in `Icons.luau`.
  - The refusal reasons `locked`, `used`, `done` and `none` match `QuestRules.swap` (`QuestRules.luau:366-375`).
- **HUD layout:** ticket 12-180, Goals 188-236, Mog 244-340. No overlap. `Quests.setHudVisible` is called from `setHudVisible`, and it is safe to call before `start`.

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `Quests.luau:141-153` | `isBusy()` runs unprotected inside the pump thread, and the queue is unbounded while busy. | If `isBusy` ever errors (for example a later edit to the callback in `Main.client.luau:390`), the thread dies with `playing == true` and no toast ever shows again. During a long game (`InGame` stays true) progress toasts pile up, then all play after the game, and they are stale. | Wrap with `pcall(isBusy)` and treat an error as not busy. Optionally drop queued `showProgress` items when more than N wait. |
| Minor | `Quests.luau:290` | `if not gain.Parent then return end` is not a destroy check. `Destroy()` on the toast frame leaves `gain.Parent` pointing at the destroyed frame. | When the toast is tapped away or replaced by the next card, the count-up loop (at most 10 steps) keeps running and plays `Sfx.play("Point")` for a toast that is gone. It is bounded, so it is harmless but wrong. | Use `gain:IsDescendantOf(game)`. |
| Minor | `Quests.luau:510-518` | The swap-timeout `task.delay(3)` compares only `swapping == slot.index`, so it can't tell one request from another. | A refused swap clears `swapping`. If the player taps the same slot's Swap again within 3 s, the first timer fires and cancels the second request's loading state early. Cosmetic, because the server answer still arrives and redraws. | Compare a request counter token, like `loadToken`. |

Notes, not findings:
- `view.slots[change.slot]` (`Quests.luau:787`, `814`) indexes by array position, while `slot.index` is the slot number. They match unless a saved slot has an unknown goal id, because `QuestRules.view` skips it. After a `refresh` every slot has a goal, so this is only theoretical.
- `loadToken` stores an `os.clock()` time, not a token. The name is misleading.
- On the first `renderPanel` right after parenting, `panel.AbsoluteSize` may still be 0, which picks the compact layout for one frame. The `AbsoluteSize` signal then re-renders it. Check this in Studio for a visible flicker.

**Acceptance criteria:** I didn't have the card pack's criteria text, so I'm not marking them one by one. The client behaviours I could confirm in code:
- The Goals button appears only when unlocked.
- Three pips show on the button.
- The panel has daily rows, a goal-days card and a swap.
- There are toasts for progress, a finished goal, the weekly goal and "All done today".
- There are loading, error with "Try again", and locked states.
- Toasts wait while a game, seat panel or results card is up.

**Needs Studio:**
- Layout on phone landscape (750x381), portrait (401x778) and tablet (1375x1032), using `scripts/studio/measure-ui.luau`. The compact two-column path (`CompactBelow = 360`) in particular.
- The toast overlap with the HUD at `y = 70`.
- Emoji glyph rendering ("🎟", "🔄", "⏳").

**Missing or untestable criteria:** Not in this build, and not reported: the lobby board, the Show me beam, confetti. The client code has no Lune spec, which is expected for UI. The pure parts, `QuestRules` and the payouts, are covered by `quests.spec.luau`.

**Risk checks:** Risk is normal, so the high-risk checks were not required. I did check that the client moves no value.

**Missing tests:** none required. If the toast queue is ever extracted into a pure module (`pcall` on busy, a cap on stale progress toasts), give it a spec.
