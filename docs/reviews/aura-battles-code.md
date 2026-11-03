## Code review: aura-battles P2 (profile, server, passive base) (review)
Lane: Risk high (also UI and Economy) · Risk: high · Trends brief: current (review again by 2026-12-31)

Reviewed: the uncommitted diff on top of 0af5a2a (ProfileSchema already committed; its sanitiser was read for this review too). Files: `src/server/AuraLedger.luau` (new), `src/server/AuraService.luau` (new), `src/server/MogService.luau`, `src/server/TournamentService.luau`, `src/server/AnalyticsEvents.luau`, `src/server/Main.server.luau`, `src/shared/Config.luau`, `src/shared/Net.luau`, `tests/specs/auraledger.spec.luau` (new), `tests/scenarios/aura.scenario.luau` (new), `tests/scenarios/tournament.scenario.luau`, `tests/scenarios/fuzz.scenario.luau`, `tests/scenarios/lib/game.luau`, `tests/specs/tournament.spec.luau`, `tests/specs/analytics.spec.luau`. P1 files (`AuraRules`, `AuraTitles`, the P1 numbers in `Config.Aura`) are unchanged: only `StakeLine` and `MaxPairRecords` were added.

**Trends brief:** its code-reviewer guidance ("duels and tournaments honour block lists and Duels off"; "no PII in custom events") made me trace the block, Battles-off and friend checks at conclude, the analytics field lists and the in-memory id log. That is where findings M2 and N2 come from.
**Quality lessons:** every row for code-reviewer is about visuals or approvals; none applies to a server-only diff. **Design review lens:** no visual change in this diff (no UI, signs or world), so it was not run.

**Verdict:** fix first. There are no Blockers: I found no path that mints, dupes or destroys aura under normal play, and every take bound holds in code. Three Majors are open: a publish gate (G1) that nothing enforces, the telemetry gate (G6) not met as written, and an AC8 test that does not prove what its name says.

**Checks:** `scripts/check.sh --summary` reported 100719 checks, 0 failed, 103 spec files: all checks passed. `lune run tests/run aura` passed with 1417 checks across 8 files (aura.scenario 173, auraledger included). `lune run tests/run tournament` passed with 459 checks.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | `src/shared/Config.luau:1217` (`TakePercent = 0.10`), `src/server/MogService.luau:1435,1442` | **G1 / PA-2.1 publish gate is not enforced.** The server puts `stake` into the `incoming` and `outgoing` payloads, but no client code renders it (`grep stake src/client` finds nothing). `docs/launch-checklist.md` has no aura line either. The take is live as soon as this commit reaches the place. Also, `outgoing` is sent after Send, so "before Send" has to come from the client card (P3). | Daniel publishes after P2 (for any other card) and friends' aura is taken with no consent text on either card. That breaks G1 and is the main policy risk in the pack. | Pick one and record it in the pack: (a) a server guard `Config.Aura.TakeLive = false` until P3 ships the card text (the take path returns 0 and `stakeText` returns nil), or (b) a blocking line in `docs/launch-checklist.md` plus a spec that fails while the client has no stake renderer. Do not edit the P1 `TakePercent` number. |
| Major | `src/server/AuraService.luau:164-174,199-200`, `src/server/AnalyticsEvents.luau:41,83` | **G6 / PA-2.10 not met as written.** PA-2.10 asks that `aura_take` record the winner id, loser id, amount and clipped-by "so repeated same-pair or same-ring takes can be seen". The `AuraTake` event has no loser id and reduces clipped-by to `full`/`limited`. The ids live only in `recentTakes`, a 50-entry in-memory list per server that nothing outside tests reads, and it is lost at shutdown. | On live servers Daniel cannot see an alt ring feeding one account, which is the purpose of the gate. The implementation's choice (no ids in custom-event fields) is reasonable, given the trends brief and Roblox's custom-field cardinality limits, but it contradicts the policy doc. | Ask Daniel in chat: (a) amend PA-2.10 to "ids in a server-side store, not in analytics fields" and add a durable sink (for example a capped, short-TTL MemoryStore sorted map or a DataStore key per day) with a reader in `DevCommands`, or (b) accept aggregate-only telemetry and record that in the policy doc. Clipped-by could name the clipping bound (`floor`, `cap`, `max`) from the same enum. |
| Major | `tests/scenarios/aura.scenario.luau:179-194` | **The "missed tick is never repaid" test proves nothing.** `Scheduler:advance` steps every timer (`tools/rbxtest/lune/scheduler.luau:327-340`), so `runTicks`' `task.wait(1)` wakes every second through the 300 s jump and pays each tick normally. The assertion `paid >= 9 and paid <= 10` is what a correct loop and a "repay missed ticks" loop would both produce. The title says "a long stall pays one tick". | Someone changes `runTicks` to `while clock >= due do pay; due += Tick end` (repaying a stall). The test still passes and AC8's "a missed tick is never paid later" is unguarded. That is a test-plan row (AC8, L2) without a real test. | Move the reschedule into a pure helper (for example `AuraRules.nextTickDue(due, clock, interval)`, or one in AuraService exposed for tests) and spec it: due 0, clock 300, interval 30 gives one payment and next due 330. Or stall the loop in the scenario (pause the scheduler's timer or call the tick function with a forged clock) and assert exactly one tick. |
| Minor | `src/server/MogService.luau:798-802`, `src/server/DataService.luau:167-170,490-498,515-530` | **The take's safety around the final save is incidental.** `settleAura` is `task.spawn`ed and `areFriends` yields on a cache miss (`FriendCacheSeconds = 300`, a rematch chain can outlast it). `canSave` stays true while a final save is in flight (`released` is set only after `write` returns). Today a leaver cannot be hit after their save only because `onRemoving` clears `blockedBy[player]` synchronously, so `isBlockedPair` fails closed after the yield. On `BindToClose` the final saves start at once, with no 0.5 s grace, so whether a shutdown forfeit take lands before each profile is serialised depends on ordering I could not verify. The comment at 781 ("leaving does not dodge the take") is also untrue on a cache miss. | A refactor that checks `isBlockedPair` first, or caches the block verdict, reopens the race. The take (up to 50) then lands on the winner while the loser's saved copy keeps it: mint, or destroy when the leaver is the winner. Shutdown mid-battle may already do this. | Expose `DataService.isLeaving(player)` (true once `s.leaving` is set or `shuttingDown`) and require `not leaving` for both players in `settlePlayers` before a take, next to `canSave`. Or resolve the friend verdict before spawning. Add an L2 case: cache miss plus disconnect gives no take. |
| Minor | `src/server/MogService.luau:787` | A forfeit where the last read was a **draw** (`forfeit` in phase `over` with `rules.drawn`) returns before paying, so the player who stayed gets no draw base. A forfeit where the decided **winner** leaves in phase `over` pays the leaver no base but still gives them the take. | Small inconsistency in what the stayer gets; no value is lost or duplicated. | Pay the stayer the draw base when `drawn`, and decide (with the pack) whether a winner who leaves still takes. |
| Minor | `src/server/AuraLedger.luau:53-72` | `trim` drops the oldest pair records past `MaxPairRecords` (64), including ones with `took > 0` and the `"npc"` bucket. | A winner who battles more than 64 distinct opponents in a window forgets their take on victim X and the regular-take count. They can then take from X again, or from regulars a fourth time. The per-victim 3-a-day and the winner's battle cap still bound it, so it cannot pass the ceiling. | Never evict records with `took > 0` or the `"npc"` key, or keep them in a separate small map. |
| Minor | `src/server/ProfileSchema.luau:126-133,148-152` (committed in 0af5a2a) | `cleanRecord` keeps any finite `t`, including a future one. With `now - t` negative the window never renews. | A hand-edited or corrupt save with `flexToday.t = 1e12` freezes that player's battle cap forever, and the same for passive and pair records. It is not exploitable from a client. | Clamp `t` to at most `os.time()` (reset the record when `t` is in the future) in `cleanRecord` and the pair cleaner, and add a spec row. |
| Minor | `src/server/AuraService.luau:121-125` | `capReported` is per server, so a rejoin in the same window logs `AuraPassiveDay` again. `battles` reads the battle window (`flexToday`), which may not be the passive window, and placings count as battles. | The PA-3.10 macro signal ("cap on 7 of 7 days with zero battles") is double-counted and blurred. | Save the reported window start on the profile (one int), and compare the battle window to the passive window. |
| Minor | `tests/specs/auraledger.spec.luau:252-293` | The ledger fuzz uses a single seed and 200 rounds, with `now` constant within a round. It never asserts the floor, the 3-per-victim limit or the 1-per-pair limit ("no ledger below 0" is the weakest form). | A regression in AuraLedger's bookkeeping (`auraLost`, `pairRecord`) that the P1 `takeAmount` fuzz cannot see would pass. | Assert, per take, `loser.flex - loserBase >= floorOf(best)`, `auraLost.n <= 3` and pair `took <= 1`, and vary `now` across a window boundary. |
| Minor | `tests/scenarios/aura.scenario.luau:519`, `tests/scenarios/tournament.scenario.luau:127` | Weak asserts. The kill-switch regular check uses `pa.flex - before <= A.WinBase` (it also passes when nothing is paid). "A tournament match took nothing" checks the **champion's** `auraLost`, and a champion never loses. The real proof is lines 191-195 (each player's ledger equals start plus placing). | They give false comfort if those lines change. | Use `== A.WinBase`. For the tournament, check the finalist's `auraLost.n == 0` and that `AuraService.recentTakes()` is empty. |

Accepted (not findings): cool-down and rate limit are not re-checked at conclude. They gate the challenge and accept paths that every take passes through; conclude re-checks friends, blocks and Battles off (G2). Battles off or a block turned on mid-battle stops the take; that matches PA-1.4 and only ever reduces a take, but tell Daniel the loser can dodge a take this way. `Config.Tournament.Flex` duplicates `Config.Aura.Placings`, but `tournament.spec` `deepEqual` pins them.

### Acceptance criteria (P2 scope)

| Criterion | Status | Where |
| --- | --- | --- |
| AC4 profile defaults, old saves, sanitise, milli ints, no VERSION bump | met (future-`t` hole: Minor) | `ProfileSchema.luau:79-89,135-173` (0af5a2a), `profileschema` spec |
| AC5 win 10 / draw 3 / loss 2, repeat 1, 0.5, 0; a leaver before the reveal gets 0 and no take | met | `AuraLedger.lua:111-119`, `MogService.luau:787`; `aura.scenario:547-584`, `auraledger.spec:33-48` |
| AC6 take bounds (10%, max 50, floor, under 50, 3 per victim, 1 per pair, winner cap, max 60 a battle) | met | `AuraLedger.luau:142-163` via `AuraRules.takeAmount`; `auraledger.spec:51-127`, `aura.scenario:321-404` |
| AC7 tournaments never transfer; placings 25/15/10 in the 60 sub-cap | met | `MogService.luau:880` (`not m.tournament`), `AuraLedger.placing`; `tournament.scenario:155-195,391` |
| AC8 passive tick: server timer, one per 30 s, missed tick never repaid, rarity from Catalog, owned only | met in code; **missed-tick test does not prove it** (Major) | `AuraService.luau:97-160`; `aura.scenario:107-194` |
| AC9 gradient | met (P1) | `aurarules` spec |
| AC10 | void (ERRATA, D19) | none |
| AC11 caps 100/100/60, ceiling 200 | met in code; L2 adversarial scripts (macro, alt ring, forfeit loop) not written | `AuraRules.grantCapped`; `auraledger.spec` fuzz, `aura.scenario:155-162,391-404` |
| AC12 passive never taken | met | `AuraLedger.take` reads `flex` only; `auraledger.spec:162-176`, `aura.scenario:289` |
| AC13 `auraBest` / `auraBestBattle` never fall | met | `AuraLedger.noteBest`; `auraledger.spec:43` |
| AC16 no `addTickets`, no purchase surface | met | `aura.scenario:256-317` (spy), `688-707` (source scan) |
| AC17 client cannot set aura; server-only attribute | met at L2; needs Studio (L3) | `AuraService.luau:49-54`; `aura.scenario:149-153,253-299` |

**Missing or untestable criteria:**
- No criterion covers what a leaver who was the decided winner gets (take without base).
- No criterion covers the shutdown (`BindToClose`) ordering of the take against the final save.
- No criterion says that the loser may turn Battles off or block mid-battle to avoid a take.
- No criterion covers the telemetry-sink decision (G6).
- G1 (no publish before P3) has no test or checklist line.

### Risk checks (all four ran)
- **Value safety:** a take is zero-sum (`loser.flex -= granted; winner.flex += granted`). Bases are the only new aura. The NPC pool mints only inside the battle cap and 3 a day (profile-saved `npc` bucket). A temporary profile on either side blocks the take (`canSave`). `conclude` runs once (`m.concluded`). `settlePlayers` has no yield. One fragile path: the save race (Minor above). No dupe found under normal play.
- **Remote abuse:** `MogSetting` accepts only a boolean or a table whose three known keys are nil or boolean, is rate-limited, and only changes the sender's own profile. No remote carries an aura amount. The `Aura` attribute is server-written and overwritten each tick. Client block lists can only reduce takes.
- **Persistence:** additive fields with defaults. The sanitiser bounds pair records to 64 with numeric or `npc` keys, and booleans are coerced. The future-`t` hole is listed above. No new DataStore writes: `awardPlacing` and `onSetting` only `push`, and autosave carries the change.
- **Receipts and purchases:** not touched. No product, receipt or `PolicyService` path in the diff, and `addTickets` is never called (spy and scan).
- Also checked: kill switch `TakePercent = 0` stops player and regular takes and hides the stake line (`aura.scenario:491-521`). Aura never changes a result (`aura.scenario:586-614`). Style: `--!nonstrict`, tabs, tunables in Config, no brand names; the stake line has none of the banned words.

### Missing tests
- A pure, specced tick-reschedule helper (or a real stall) for "a missed tick is never repaid".
- L2: a friend-cache miss plus disconnect at conclude gives no take, and both saves agree.
- L2 adversarial (AC11): an alt ring and a forfeit loop over a simulated day stay at or under 200 a day per account.
- Spec: future `t` in saved records is reset.
- Fuzz: floor, 3-per-victim and 1-per-pair asserted per take in `auraledger.spec`.

### Test plan (P2 rows; L3 and L4 left to the Studio agents)

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| AC4 `profileschema` | L1 | yes | yes |
| AC5 `aurarules`, `aura.scenario` | L1 + L2 | yes | yes |
| AC6 `aurarules` fuzz, `auraledger`, `aura.scenario` | L1 + L2 | yes | yes |
| AC7 `tournament.scenario` | L2 | yes | yes |
| AC8 `aurarules` tick, `aura.scenario` timer, forged value, missed tick | L1 + L2 | yes, but the missed-tick case is vacuous (Major) | yes |
| AC9 `aurarules` gradient | L1 | yes | yes |
| AC11 caps plus adversarial scripts | L1 + L2 | caps yes; adversarial scripts no | yes |
| AC12 `auraledger`, `aura.scenario` | L1 + L2 | yes | yes |
| AC13 `aurarules`, `auraledger` | L1 | yes | yes |
| AC16 `aura.scenario` spy and scan | L2 | yes | yes |
| AC17 `aura.scenario` forged attribute | L2 (+L3) | L2 yes | yes |

Note: the pack's Test plan still reads AC11 as "<= 160/day"; the ERRATA overrides it to 200. Update the row when the AC11 L2 test is added.

---

## Code review: aura-battles P2 (re-review pass 1 of 2)
Lane: Risk high · Risk: high · Trends brief: current (review again by 2026-12-31)

Reviewed: the fix diff on the working tree (uncommitted) against my first report above and the separate roblox-dev:roblox-reviewer findings (R1 to R6). The trends guidance (block lists and Battles off honoured at conclude) is why I traced the new `friendsCached` verdict through the rematch path. Quality lessons and the design review lens do not apply: no visual change.

**Verdict:** **ready** for the P2 commit. No Blocker or Major is open. Major 2 (G6 telemetry) is not fixed, but it is now recorded in the pack as an open decision for Daniel, and it is moot while the take is gated off. Three new Minors. One of them (N1) must be fixed before P3 sets `TakeLive = true`.

**Checks:** `scripts/check.sh --summary` reported 100753 checks, 0 failed, 103 spec files: all checks passed. `lune run tests/run aura` passed with 1449 checks across 8 files. `lune run tests/run tournament` passed with 459 checks.

### Previous findings

| Previous finding | Status | file:line |
| --- | --- | --- |
| Major 1: G1 publish gate not enforced | **fixed** | `Config.luau:1220` `TakeLive = false`; `AuraLedger.luau:39-41` (`takeOn`), `:44-48` (`stakeText` nil), `:150-152` (`take` returns 0). Both gate states are tested: closed in `auraledger.spec:309-318` and `aura.scenario:197-220` (with no gate, Bea at 400 would lose 40, so this is not vacuous); open in every other take scenario through `boot` (`aura.scenario:22-29`) and in the spec through `:12-14`, restored at `:413`. NPC pool takes stay ungated (`AuraLedger.luau:216`), as the pack records. |
| Major 2: G6 / PA-2.10 telemetry ids | **not fixed: deferred to Daniel** | Recorded in `docs/cards/aura-battles.md` (P2 decisions, "Open for Daniel"). No take can happen while `TakeLive` is false, so it does not block P2. It does block P3: Daniel's answer has to come before the gate flips. |
| Major 3: missed-tick test was vacuous | **fixed** | `AuraLedger.nextDue` (`AuraLedger.luau:233-242`) is used by `AuraService.runTicks` (`AuraService.luau:145`). `auraledger.spec:329-352` pins the exact cases (due 0 and clock 300 give one payment, next due 330). The scenario was renamed to the honest claim ("an idle player earns"). The driven loop's `paid <= 12` bound is loose, but the exact rows above it are enough. |
| Minor: take vs final save (R1, my Minor 4) | **fixed** | `settleAura` no longer yields (`MogService.luau:812` uses `friendsCached`, `:140-146`), and `settlePlayers` requires `not DataService.isLeaving` on both sides (`AuraService.luau:191-192`, `DataService.luau:172-177`). `isLeaving` returns true for a nil session, which fails closed and matches `canSave`. `s.leaving` is set before `acquire` yields (`DataService.luau:292-294`), and `shuttingDown` covers `BindToClose`. A disconnect forfeit still lands its take inside the PlayerRemoving grace, before the final save, and `aura.scenario:602-607` checks that Bea's save holds 270. |
| Minor: draw forfeit / leaving winner (R2) | **fixed** | `MogService.luau:798` now lets a forfeit with `drawn` through, and `settleBattle` pays both sides the draw base, except the leaver (`AuraLedger.luau:185-188`). A leaving winner takes nothing (`:197`). Tests: `auraledger.spec:320-326` and `aura.scenario:634-652`. The draw-forfeit path has no test (see N3). |
| Minor: trim evicts take records (R5) | **fixed** | `AuraLedger.luau:59-80` evicts records with `took = 0` first; `auraledger.spec:354-367`. Under real play a winner holds at most about 20 `took > 0` records in a window, well under 64. |
| Minor: future `t` (R6) | **fixed** | `ProfileSchema.luau:131,150` clamp to `os.time()`; `profileschema.spec:122-124`. |
| Minor: recentTakes by reference (R6) | **fixed** | `AuraService.luau:169-171` (`table.clone`; the clone is shallow, which is fine for a test-only reader). |
| Minor: capReported per server (R3) | not fixed (accepted) | `AuraService.luau:121-125`, as agreed. |
| Minor: `push` lacks auraHidden/boardOptIn (R4) | not fixed (deferred to P3) | Recorded in the pack. |
| Minor: fuzz weak | **fixed** | `auraledger.spec:285-293` asserts the floor, 3 per victim and 1 per pair on every take, and `now` moves across window boundaries (`:280`). The alt-ring and forfeit-loop script is at `:369-412`. |
| Minor: weak asserts | **partly fixed** | Kill switch: `aura.scenario:545` uses `==`. Tournament: `tournament.scenario:127` now checks `recentTakes()` is empty, but see N2. |

### New findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor (**must fix before P3 flips `TakeLive`**) | `src/server/MogService.luau:140-146,734-746,1420` | **A cold friend cache makes the take unreachable in a rematch chain.** `areFriends` warms the cache only in the challenge handler (`:1420`). `doRematch` → `startMatch` never asks again, and the prune loop (`:2029-2033`) drops entries after `FriendCacheSeconds` (300 s). A rematch chain may run up to `MaxRingSeconds` (1200 s). The pack says "a battle that outlasts the cache simply does not take", but a rematch chain is normal play, not an edge case. | Two friends rematch for 10 minutes. From the battle that ends after minute 5 on, no take ever happens and nobody is told why. It fails closed, so value is never at risk, and it is invisible while `TakeLive = false`. | Refresh the verdict where a yield is safe: call `areFriends` in `doRematch` before `startMatch` (or `task.spawn` it at match start to warm the cache), so the conclude-time check stays non-yielding. Add an L2 test: a rematch after `FriendCacheSeconds` still takes. |
| Minor | `tests/scenarios/tournament.scenario.luau:127` | `boot` in the tournament scenario never sets `Config.Aura.TakeLive = true`, so "a tournament moved no aura between players" (`recentTakes()` empty) passes even if `not m.tournament` were removed from `MogService`. | False comfort for AC7. The real proof is still the per-player ledger checks at `:191-195`. | Set `TakeLive = true` in this scenario's boot, as `aura.scenario` does. |
| Minor | `src/server/MogService.luau:798`, `src/server/AuraLedger.luau:185-188` | The new draw-forfeit path (the stayer gets the draw base when the leaver quits during a drawn last reveal) has no test. The `auraledger.spec` leaving case covers only the decided winner. | A regression in the `(winnerId == nil and not drawn)` guard would go unnoticed. | Add an `auraledger.spec` row: `settleBattle(a, b, 1, 2, nil, true, 2, now)` gives `aBase == DrawBase`, `bBase == 0`, `taken == 0`. Or add an L2 case alongside `aura.scenario:549`. |

Accepted (not a finding): with `isLeaving`, a loser whose final save has already been requested (a shutdown, or a forfeit that lands after the grace) dodges the take. That is the safe side of the race (no mint, no loss), and the same dodge already exists through Battles off and blocks. Also accepted: the alt-ring bound `<= BattleDailyCap * 2` (`auraledger.spec:386`) is twice the one window the run spans, so it is loose, but the floor and 3-per-victim checks beside it are exact.

### Risk checks (re-run on the fix diff)
- **Value safety:** the gate returns before any ledger write. The `settleBattle` reorder still grants the winner's base before the take and keeps both moves zero-sum (fuzz conservation holds). `isLeaving` only removes takes. No new mint or loss path.
- **Remote abuse:** no remote changed in the fix diff.
- **Persistence:** the `t` clamp keeps old saves loading. No new fields and no new writes.
- **Receipts:** not touched.

### Acceptance criteria delta
AC8 (missed tick never repaid) is now **met**, with a real test. AC11 has the L1 alt-ring and forfeit-loop script; the `aura-sim` row is still to do, as the pack says. The other P2 rows are unchanged from the first review.

**Missing or untestable criteria:** rematch chains longer than `FriendCacheSeconds` (N1); the shutdown ordering is now covered in code by `shuttingDown`, but no L2 test exercises `BindToClose` mid-battle.

**Test plan:** every P2 row exists and passes. The AC8 L2 vacuous case has been replaced by the L1 `nextDue` rows.

### Fixes after the re-review (aura-p2)
| Item | Done |
| --- | --- |
| N1 a rematch never re-asked the friendship, so after the cache ran out no battle could take | `doRematch` asks `areFriends` before the new battle (a stranger's rematch ends); L2 `a rematch asks about the friendship again` (mutation-checked: removing the check fails it) |
| N2 tournament scenario never turned the take on | `tournament.scenario` boot sets `Config.Aura.TakeLive = true`; the "no aura moved between players" check now reads `AuraService.recentTakes()` |
| N3 draw forfeited in the last reveal untested | L2 `a draw forfeited in the last reveal pays the stayer the draw base and the leaver nothing` |
| Still open for Daniel | G6/PA-2.10 telemetry sink (recorded in the pack); `capReported` per server and `DataService.push` fields for P3 (accepted) |
Final check: `scripts/check.sh --summary` 100763 checks, 0 failed.
