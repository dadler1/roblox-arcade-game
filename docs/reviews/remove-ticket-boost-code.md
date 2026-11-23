## Code review: c62c7a A3d, remove the Ticket Doubler code (review)
Lane: Fix (the brief gives no card pack) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: ready for this diff. It has no Blocker and no Major. Three Minors are open. At the moment the commit hook fails, but the cause is a type error in `src/client/UI.luau`, which is not in this diff (see Checks).

**Checks**: `scripts/check.sh --summary` reports 222004 checks, 0 failed, 177 spec files. The type check fails on one line: `src/client/UI.luau:593` "Key 'glyph' not found in table". `UI.luau` has changes from another session. This diff does not change it, and `Main.client.luau` in this diff does not use `glyph`. The hook runs on the whole working tree, so the hook stops the commit until the owner of `UI.luau` fixes that line.

Scope: the 13 files that the brief names. I did not review the other changed files in the tree.

Trends: the brief tells me to check the paid-random gate and that no change renames a pet or catalog id. This diff removes code only and adds no remote, item or analytics field. No trend changed what I checked.

Quality lessons applied: the "a test that passes on git says nothing about the published place" lesson (2026-11-14). It changes nothing here, because nothing in the published place set `boostUntil` (see Risk checks). The art, venue and crowd lessons do not apply to this diff. The diff removes one HUD element and adds no visual, so the design review lens does not apply.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `tests/lib/economy.luau:2-3` | The header now says "welcome grant and welcome grant". The edit replaced "boost" with a second "welcome grant". | A reader thinks that the simulator models two different grants. | Write "...diminishing returns, versus cap and welcome grant from Config and PayoutRules...". |
| Minor | `src/server/DataService.luau:3` | The header comment still lists "boost timer" in the saved profile. | A reader looks for a field that is gone. | Remove "boost timer," from the list. |
| Minor | `src/server/PayoutRules.luau:179-180` | The `takePooled` comment still says "`wanted` is the run's full-rate pay after the boost". | A reader thinks that a multiplier still applies before the pool. | Write "`wanted` is the run's full-rate pay". |

### Acceptance criteria

The brief gives these criteria. The brief gives no card pack.

| Criterion | Result | Where |
| --- | --- | --- |
| `PayoutRules.amount` has no `boostActive` argument | met | `src/server/PayoutRules.luau:47-52` |
| The TicketService boost helpers are gone | met | `src/server/TicketService.luau:15` (`boostActive` and `boosted` removed), `:35`, `:44`, `:90` |
| `boostUntil` is gone from the Profile type and the defaults | met | `src/server/ProfileSchema.luau:23-63`, `:67-103` |
| `boostUntil` is gone from the client push and the client State | met | `src/server/DataService.luau:140-146`, `src/client/State.luau:7-12` |
| The 2x badge is gone from `Main.client` | met | `src/client/Main.client.luau:83-103`, `:275-277` |
| `Config.BoostMultiplier` and `Config.BoostSeconds` are deleted | not met (out of scope by plan) | `src/shared/Config.luau:681-682`. The brief says that this edit comes in the same commit when `Config.luau` is free. The racer keys at `Config.luau:916-917` must stay. `Sim/Racer.luau:133` and `:182` read them. |

**Missing or untestable criteria**: no criterion says that an old save that holds `boostUntil` must keep it as an extra. The new row in `profile.spec` covers this. I recommend that the card names it as a criterion.

### Risk checks (Risk high)

1. **Value safety**:
   - I checked all three pay paths. `payMatch` (`TicketService.luau:35`, `:44`) and `payPooled` (`:90`) now ask for the base amount without a multiplier. Each path can pay the same or less than before. No path can pay more.
   - `PayoutRules.amount` still returns 0 for a base or multiplier of 0 or less (`PayoutRules.luau:48-50`). The pool and the versus cap still limit all pay, and their scenarios pass.
   - Nothing ever sold the boost. The `Boost` product had `id = 0`, and commit `46196ff` ("Set up the two ticket packs") removed it. No grant path sets `boostUntil` after that commit (`git grep` on HEAD). Thus no player loses a paid boost.
2. **Remote abuse**: the diff adds or changes no remote. The push payload only loses one field.
3. **Persistence**:
   - An old save that holds `boostUntil` loads. `reconcile` copies only the keys that `ProfileSchema.new()` has (`ProfileSchema.luau:200-204`), so it drops the key. `extras` keeps each stored key that `new()` does not have (`:265-277`). `serialize` writes the extras back (`:282`). `DataService` keeps the extras through the session (`DataService.luau:387`, `:286`). The key stays in the save at a size of a few bytes.
   - A junk value loads too. `data.scenario` stores `boostUntil = "never"`, and the player loads with 0 tickets and is not kicked.
   - VERSION stays 2. That is correct: removing a key with no meaning needs no migrate step, because the extras rule keeps the old key.
   - **Rolling update**: an older server that reads a save from this build works. If the save has `boostUntil`, the old server reads it, because the extras rule kept it. If the save does not have it (a player made by this build), the old `reconcile` fills in the default 0. The old check `p.boostUntil > os.time()` then is false. The old client gets its push from the old server, so no client reads a missing field.
   - No other reader exists. `git grep boostUntil` finds only `Sim/Racer.luau` (the car's own field, not the profile), the `mastery.spec` forbidden-word list (still valid) and the test fixtures. No call passes a third argument to `PayoutRules.amount`. The five calls are `TicketService.luau:35`, `:44`, `economy.luau:451` and `tickets.scenario.luau:54`, `:98`.
   - The diff changes no write budget.
4. **Receipts and purchases**: the diff does not change `ShopService`, `ProcessReceipt` or the `PolicyService` gate.

**Main.client layout**: `boostBadge` has no reference left (grep). The badge was a child of `ticketButton` with its own position, and no other element got its size or position from it. The removal does not change the readout or the "+" layout. `buildReadout` still keeps the count, the counter visibility and the "+" visibility.

**Deleted tests**: the diff deletes four tests. No coverage is lost.
- The boost scenario in `tickets.scenario` also checked the reduction order. `payout.spec:42-45` and the repeat-opponent scenario (`tickets.scenario.luau:51-58`) still cover that.
- The pooled boost scenario also checked the trim to the pool. The pool taper scenario (`tickets.scenario.luau:161-192`) still covers that.
- The boosted half of the huge-score loop also checked a second UTC day. The next loop step still advances 86401 s and resets the pool.
- The `arcadeGrinderBoosted` profile tested only the boost.

**Can the new rows fail?**
- `profile.spec.luau:58` fails if a later edit adds `boostUntil` to `ProfileSchema.new()` again (the value is then 0, not nil).
- `profile.spec.luau:60` fails in the same case (`extras` then skips the key) and also fails if `extras` stops keeping unknown keys.
- `data.scenario.luau:200` fails if the field comes back, because `reconcile` then sets 0.
- `profile.spec.luau:59` is weak because `tickets` is a separate key, but it is correct.

### Missing tests

None needed. The diff removes logic and does not add any.

### Test plan

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| `payout.spec` amount rows (lines 42-45) | L1 | yes | yes |
| `profile.spec` retired-field rows (lines 54-60) | L1 | yes | yes |
| `economy.spec` pool and cap rows | L1 | yes | yes |
| `data.scenario` junk-save row (line 200) | L2 | yes | yes |
| `tickets.scenario` repeat-opponent, forfeit and huge-score rows | L2 | yes | yes |
| HUD readout without the badge, at 750x381 | L3 or L4 | no | Studio agents. This is low risk because only an overlay was removed. |

The brief gives no card pack with a `## Test plan`. This is a Fix-lane card, so I did not mark a missing plan.

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Delete `Config.BoostMultiplier` and `Config.BoostSeconds` (`Config.luau:681-682`). Keep the racer keys at `:916-917`. | `Config.luau` is held by another session. | none (Fix lane) | `git grep -n "Config.BoostMultiplier\|Config.BoostSeconds"` finds nothing, and `lune run tests/run racer` passes. |
| The type error at `src/client/UI.luau:593` blocks every commit. | It is another session's file, not this diff. | none | `scripts/check.sh --summary` is green. |
| Fix the three stale comments in the Findings table. | This is a review. I do not edit `src/` or `tests/`. | none | Read the three lines. |
