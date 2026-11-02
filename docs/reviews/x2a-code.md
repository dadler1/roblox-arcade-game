## Code review: X2a quest board (rules, service, payouts, hooks, dev commands) (review)
Lane: Risk high (UI and Economy too; X2a has no UI) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Note on the tree:** `QuestRules.luau`, `QuestService.luau`, `Config.luau` and `quests.spec.luau` changed while this review ran (last write 18:27:17 local). New in that change: `sanitize` refills bad slots, `QuestRules.counts`, `MinMatchSeconds` applied to every outcome and to the unlock, a `pcall` in `pay`, and `waitFor` in `onRequest`. This report reviews the files as they were at 18:28. `profile.spec.luau` had not been updated to match.

**Trend that changed what I checked:** the code-reviewer brief says "honour Duels off". Because of it I traced every path that deals a goal (`unlock`, `refresh`/`deal`, `swap`, `duelsOff`, `sanitize`) for the Duels-off flag, which is how I found M1. I also checked "no PII in custom events": `QuestDone` only sends daily/weekly, the goal kind and the playtime bucket, and every one of those is in `AnalyticsEvents.FIELDS`. Last, I checked the paid-random gate: quest tickets are Gameplay with no `paid` amount, so `paidTickets` never goes up and the `PolicyService` gate is unchanged.

**Verdict:** fix first (1 Blocker, 1 Major, 5 Minor).

**Checks:** `scripts/check.sh` fails. Type check, lint and format pass. Tests: 10719 checks, 1 failed: `profile.spec.luau` "an unknown goal is dropped on load" (expected nil, got a table).

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Blocker | tests/specs/profile.spec.luau:152-156 | The spec still expects `sanitize` to drop an unknown goal. The new `sanitize` (QuestRules.luau:147-153) replaces it instead. | `scripts/check.sh` fails, so the commit hook blocks the commit. | Assert that slot 1 is a real goal from the play pool with progress 0, and that `#slots == #Config.Quests.Slots`. |
| Major | src/shared/QuestRules.luau:150 | The fallback for a damaged or retired slot is `candidates(index, nil, false)[1]`. It ignores Duels off, and the first together goal in `Config.Quests.Pool` is `finishMog` (needsDuels). Nothing swaps it back later: `refresh` only refills finished slots, and `onDuelsOff` only runs when the player toggles the setting. | A player has Duels off and their saved together slot is unreadable. Causes: a later build renames or moves a together goal, or a save says unlocked but has no `slots`. On load they get "Finish 1 mog" and keep it until they spend their swap on it. That breaks the acceptance criterion "A player with Duels off is never given a mog goal". | Choose one: (a) in `sanitize`, pick the first candidate with `needsDuels` excluded (safe for everyone); or (b) better, have `refresh` (or `record`) replace any unfinished `needsDuels` goal when `ctx.duelsOff`. Option (b) covers every path, including state written by an older build. Add a spec for it. |
| Minor | src/shared/QuestRules.luau:150 | `candidates(...)[1].id` raises an error if a slot's pool has no goal. This runs inside `ProfileSchema.reconcile`, so the error would fail the profile load. | Nothing triggers it today. If a Config edit ever empties a pool (or, once M1 is fixed, leaves a pool with only `needsDuels` goals), every unlocked player's load fails. | Guard the nil, or add a spec that every `Slots[i].pool` has at least one goal without `needsDuels`. The spec only checks the together pool (quests.spec.luau:95). |
| Minor | src/shared/QuestRules.luau:146, :195; 120-129 | Saved day numbers are accepted at any size: `doneDay`, `weekly.doneWeek`, `weekly.lastDay`, `swapDay`. A finished slot whose `doneDay` is later than today never refills (`slot.doneDay < day`), and a future `doneWeek` blocks the weekly goal. | In Studio: run `("quest","day")` three times to test the weekly goal, then restart the playtest. `dayOffset` goes back to 0 but the test-store profile keeps future `doneDay`/`doneWeek`, so slots and the weekly goal stay frozen for days. Live, only corrupt data can cause this. | In `refresh`, clamp the day fields to `day` (for example `slot.doneDay = math.min(slot.doneDay, day)`, and the same for `doneWeek` against `weekOf(day)`). Or document that `("quest","reset")` must follow a `day` test. |
| Minor | src/shared/Config.luau:734-735; src/shared/QuestRules.luau:347 | `SwapsPerDay` and `UnlockStep` are Config keys that nothing reads. The swap limit is hard-coded as one (`q.swapDay == day`). The unlock now follows `QuestRules.counts`, not the `FirstMatchFinished` step: StationService.luau:373 fires that step for a forfeit or an instant first match, and those no longer unlock the board. | Someone tunes `SwapsPerDay = 2` and nothing changes. X2b keys its "unlocked" toast on `FirstMatchFinished` and shows it to a player whose board is still locked. | Remove the unused keys, or wire them up. Tell X2b that the unlock is the `QuestState` change `{ kind = "unlocked" }`, not the analytics step. |
| Minor | src/server/QuestService.luau:22-23, :195 | The throttle gaps are inline constants (`REQUEST_GAP`, `SWAP_GAP`), and the slot bound is a literal `3`. | This breaks the convention that tunables live in Config. With a fourth slot, `QuestSwap` would silently refuse slot 4. | Move the gaps to `Config.Quests`, as `Config.Mog.SettingGapSeconds` already is, and use `#Config.Quests.Slots`. |
| Minor | src/shared/QuestRules.luau:202-207 | A weekly goal that was held back and is paid from `refresh` adds a payment but no `{ kind = "weeklyDone" }` change. `record` adds one (line 332). | On Monday, a player with carried-over days opens the panel and receives 30 tickets. X2b shows its weekly card only on `weeklyDone`, so this payment gets no reward moment. | Add the same `weeklyDone` change in `refresh`. |

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| No goals until the first finished match; starter set with "Play 2 different games" at 1 / 2 | met (rules). The display needs Studio (X2b). | QuestService.luau:142-149; QuestRules.luau:214-233, 71-82 |
| Progress only from server events; no client remote advances a goal | met. `QuestRequest` only refreshes. `QuestSwap` only deals a new goal at progress 0, is type, integer and range checked, and is throttled per player. | QuestService.luau:176-214; StationService.luau:375; MogService.luau:751 |
| A loss counts; forfeit, leave and dnf don't | met. `forfeitWin` is removed. `MinMatchSeconds` now applies to every outcome and to the unlock, which is stricter than the decision ("done" only) and fine. | Config.luau:738-739; QuestRules.luau:244-252 |
| Pays exactly once via `addTickets` with `Quest_Daily`/`Quest_Weekly`; a replay pays nothing | met. The slot is marked done and `paid.earned` is updated before the payment is made. A done slot can't advance or be swapped. | QuestRules.luau:309-323; QuestService.luau:93-115; AnalyticsEvents `quest()` |
| Never more than 10 a day or 30 a week; Lune fuzz | met. The fuzz runs 60 seeds × 400 events, with a sanitize round trip. | quests.spec.luau:370-444 |
| Skipped days: unfinished goals keep progress; finished slots get new goals | met | QuestRules.luau:185-201; quests.spec.luau "Pause, not reset" |
| Weekly counts distinct UTC days and carries over | met. Pays once per Monday-start UTC week, resets the count to 0 on payment, and pays carried days the next week. | QuestRules.luau:320-334, 202-207; spec 258-311 |
| Duels off never gets a mog goal; toggling swaps without using the swap | **not met** on one path (M1, the sanitize fallback). Met in `unlock`, `deal`, `swap` and `duelsOff`. | QuestRules.luau:150 |
| One swap per UTC day, free | met | QuestRules.luau:343-358 |
| "You're done for today" moment; no countdown | met in rules (`view.allDone`). The moment itself is X2b and needs Studio. | QuestRules.luau:383-424 |
| Pool spec bans spend, spin, buy, explore and ticket goals | met | quests.spec.luau:55-76 |
| Quest tickets don't move `versus`, `snake`, caps or `flexToday` | met by construction: only `DataService.addTickets` → `TicketWallet.apply`. No spec checks it. | QuestService.luau:99 |
| Readable with chat off: icon, number, up to 4 words | met for data (text and icon spec). The visual needs Studio (X2b). | Config.luau:749-758; spec 65-77 |
| UI measured on three devices | not part of X2a (X2b) | — |
| 2026-11-01 decisions: forfeitWin out, MinMatchSeconds 15, weekly once per week with carry-over, starter score follows the first game (falls back to Snake for a game with no score goal), Racers out of the Score pool | met | Config.luau:738-754; QuestRules.luau:220-226 |

**Missing or untestable criteria**
- No criterion covers what a forfeit or an instant first match does to the unlock. The code now keeps the board locked, while the `FirstMatchFinished` step still fires (see Minor 4).
- No criterion covers quest state restored from a save: Duels off at load, retired goal ids, future day numbers.
- No criterion covers a carried weekly payment that arrives from a plain panel open on Monday, with no play.
- The remote throttles (0.5 s request, 1 s swap) and the `waitFor` in `onRequest` are not in any criterion.
- "The first match itself doesn't count" is in the rules but not in the acceptance criteria.

**Risk checks**
- **Value safety (ran):** state is changed before `addTickets` is called, and there is no yield between reading the profile and paying, so concurrent `task.spawn` events can't double-pay. Each slot can finish once per UTC day, and `paid.earned` is a second ceiling. The weekly is guarded by `doneWeek < weekOf(day)`. Forfeits, leavers (`players[i] == nil`), dnf, `forfeitWin` and matches under 15 s pay nothing. Mogs ending in a forfeit or leave are filtered at MogService.luau:747. Quest tickets are Gameplay and earned, outside every cap. The `pcall` in `pay` means a failed `addTickets` would mark the goal done without paying. That is a theoretical loss: `addTickets` only returns early when there is no session, and then nothing is saved anyway.
- **Remote abuse (ran):** `QuestSwap` checks type, NaN, integer and range, throttles per player, and refuses locked, used or done slots. `QuestRequest` takes no payload and is throttled. Neither can target another player or advance progress. `lastCall` is cleared on PlayerRemoving. The dev commands only exist in Studio (DevCommands.luau:2-3).
- **Persistence (ran):** `quests` is added with defaults and no schema bump. `reconcile` runs `sanitize`, which now always returns a gap-free `slots` array, so the earlier sparse-array save risk is fixed. Junk numbers fall back or are floored, and `games` is capped at 24. There are no extra DataStore writes (`addTickets` → `push` is a FireClient). Open: M1 (Duels off on the fallback), Minor 1 (an empty pool fails the load), Minor 2 (future day numbers).
- **Receipts and purchases:** not touched. The policy gate is unaffected (see the trend note).

**Missing tests**
- `sanitize` for a Duels-off player whose together slot is damaged (M1). This needs a duelsOff input, or a `refresh` that enforces it.
- Every slot pool has at least one goal without `needsDuels`.
- A future `doneDay`/`doneWeek` is clamped at `refresh`.
- `refresh` reports `weeklyDone` when it pays a carried weekly goal.
- Update profile.spec.luau:152-156 to match the new `sanitize`.
- `QuestService` (throttle, unlock-then-record order, `pay`) has no offline test because it is server-bound. Cover it in the Studio steps of How to test, (1) to (6).
