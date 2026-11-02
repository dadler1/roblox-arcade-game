## Code review: X2a quest board (re-review pass 1 of 2)
Lane: Risk high (no UI in X2a) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Scope:** the uncommitted quest files only: `src/shared/QuestRules.luau`, `src/server/QuestService.luau`, the `Config.Quests` block, `tests/specs/quests.spec.luau` and the quest block of `tests/specs/profile.spec.luau`. The other working-tree changes belong to other sessions and were not reviewed.

**Trend that changed what I checked:** the code-reviewer brief's "honour Duels off". It is why I traced every caller of the new `refresh` replacement (`onRequest`, `onSwap`, `onMatch`/`onMog` through `record`, dev `day`) to confirm that a Duels-off player can't see a mog goal before a refresh runs. The other brief items (no PII in `QuestDone`, the paid-random gate) are untouched by this fix diff.

**Verdict:** ready. No Blocker or Major is open. One new Minor.

**Checks:** `scripts/check.sh` passes: type check, lint, format, and 10733 tests with 0 failures across 41 spec files (`profile.spec` 72 checks, `quests.spec` 1150 checks).

| Previous finding | Status | file:line |
|---|---|---|
| Blocker: profile.spec expected an unknown goal to be dropped | **fixed**. The spec now checks that the slot is replaced (`id ~= "nope"`) and that the board has no holes (`#fixed.slots == 3`). Small nit, not a finding: it hard-codes `3` rather than using `#Config.Quests.Slots`. | tests/specs/profile.spec.luau:152-154 |
| Major: the sanitize fallback ignored Duels off | **fixed** with option (b). `refresh` now replaces any unfinished `needsDuels` goal when `ctx.duelsOff` and doesn't use the day's swap. Every server path that sends goals calls `refresh` first: `onRequest` (QuestService.luau:187), `onSwap` (:205), and `record` → `refresh` for matches and mogs (QuestRules.luau:318). `onDuelsOff` and dev `reset` send a state that is already clean. The `sanitize` fallback still picks `candidates(index, nil, false)[1]` (QuestRules.luau:150), but the next refresh corrects it before the client sees it. A finished mog goal is left alone. Spec at quests.spec.luau:369-378. | src/shared/QuestRules.luau:209-216 |
| Minor: an empty pool made `candidates(...)[1].id` throw | **fixed**. `if first then` guards it (QuestRules.luau:151), and a new spec checks that every slot pool has a goal (quests.spec.luau:401-409). The play and score pools have no `needsDuels` goals, and the together pool's non-mog count is still checked at quests.spec.luau:95, so no pool can come up empty in `refresh` either. | src/shared/QuestRules.luau:150-155 |
| Minor: future `doneDay`/`doneWeek` froze slots and the weekly | **fixed** for `paid.day`, `weekly.lastDay`, `weekly.doneWeek` and `slot.doneDay`. Spec at quests.spec.luau:380-388. `swapDay` is still not clamped: a future `swapDay` only makes the swap read as "used" on that one day, which is harmless. The fix adds a new edge case, see N1. | src/shared/QuestRules.luau:193-207 |
| Minor: `SwapsPerDay`/`UnlockStep` were dead Config | **fixed**. Both keys are gone (no reference left in `src/`). The Config comment now says that goals unlock with the first counted match (`QuestRules.counts`). Still to do: tell X2b to key its unlock toast on the `{ kind = "unlocked" }` change, not on `FirstMatchFinished`. | src/shared/Config.luau (Config.Quests header) |
| Minor: inline throttle gaps and the literal slot bound `3` | **fixed**. Added `Config.Quests.RequestGapSeconds` and `Config.Quests.SwapGapSeconds`, and `onSwap` bounds the index by `#Config.Quests.Slots`. | src/server/QuestService.luau:175, :193, :196 |
| Minor: a weekly goal paid from a refresh sent no `weeklyDone` | **fixed**. Spec at quests.spec.luau:390-400. | src/shared/QuestRules.luau:223 |

**New findings (changed lines only)**

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor (N1) | src/shared/QuestRules.luau:206, :195-202 | The clamp pulls a `doneDay` back to today even when it is only one day ahead. That is the clock-skew case, not the dev-shift case. Once a slot's `doneDay` is lowered, the next server that is on the later day sees `doneDay < day` and deals that slot a new goal, and the reset `paid` window removes the second safeguard. | Just after UTC midnight a player finishes a slot on server A (day D+1). They then join server B, whose clock is still on day D, and open the panel: `doneDay` is clamped to D. Back on a D+1 server, the slot refills and can pay a second time that day (up to 4 tickets per slot). This needs a clock skew longer than a server hop (at least several seconds) at exactly midnight, so it is very unlikely and small. Before this diff, the same hop did nothing. | Clamp only what can't be skew, for example `if slot.doneDay > day + 1 then slot.doneDay = day end`, and the same for `doneWeek > week + 1` and `paid.day > day + 1`. A single dev `("quest","day")` then still freezes for one day, which is acceptable. Alternatively, apply the pull-back only from the dev path. |

**Acceptance criteria** (only the row that was not met in pass 1 changes)
| Criterion | Status | Where |
|---|---|---|
| Duels off never gets a mog goal; toggling swaps without using the swap | **met** on every path: `unlock`, `deal`, `swap`, `duelsOff`, and now `refresh` for state that came from a save or the sanitize fallback | QuestRules.luau:209-216, :245, :380-396; quests.spec.luau:351-378 |
| All other criteria | unchanged from pass 1 (met, or needs Studio for X2b) | docs/reviews/x2a-code.md |

**Missing or untestable criteria**
- Pass 1's gaps on restored state (Duels off at load, retired ids, future days) are now covered by specs, but the card still has no criterion for them. Add one to the pack if X2b relies on this behaviour.
- No criterion covers a clock that disagrees between servers around midnight (N1).

**Risk checks**
- **Value safety (ran on the diff):** `refresh` still changes state before `pay`. The new weekly path in `refresh` sets `doneWeek` and resets `days` before the payment is returned, so a replay pays nothing. The Duels-off replacement deals a goal at progress 0 and pays nothing. The only new duplication path is N1, which needs clock skew at midnight.
- **Remote abuse (ran):** `QuestSwap` validation is the same as in pass 1, now bounded by `#Config.Quests.Slots`. The throttle gaps are read from Config. No new remote was added.
- **Persistence (ran):** `sanitize` can still leave a hole only if a pool is empty, and the new pool spec rules that out. The clamps only lower numbers, so a save can't grow. No extra DataStore writes.
- **Receipts and purchases:** not touched.

**Missing tests**
- A spec for N1, once fixed: a `doneDay` one day ahead is kept, and a slot finished on D+1 doesn't refill after a refresh on D followed by a record on D+1.
- Optional: a profile-level round trip with Duels off, then `refresh`, in profile.spec.

Pass 1 of 2. No Blocker or Major is open, so there is nothing to escalate.
