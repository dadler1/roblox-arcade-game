## Code review: dea276, security audit M1 (Equip) and M3 (report voids a mog) (review)
Lane: Fix (no card pack; the acceptance is the audit rows in `docs/reviews/security-audit-2026-11-15.md`, lines 22, 24, 100 and 102) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. One Blocker (the M3 dodge still works through the aura settle) and two Majors.

**Checks**: `scripts/check.sh --summary` fails with 16 or 17 failed checks of 222,188. All failures are in `replaycontract.spec` (the `Games/*.luau` and `SoloReplay.luau` hashes) plus one `auranames.spec` run that passes alone. These files are not in this card. Type check, lint and format show no failure. `lune run tests/run equipguard`: 7 of 7 pass. `lune run tests/run mog`: 3,866 of 3,866 pass.

The trends guidance changed one check: "duels and tournaments honour block lists". It made me read `isBlockedPair` and its callers, and that is how I found the Blocker.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | `src/server/MogService.luau:1784-1785` with `:178-179` and `:809-810` | When the report does not end the mog, `reportedBy[player][userId]` is still set. `settleAura` then computes `pairOk` with `isBlockedPair`, which is true for a reported pair, so `canTake` is false. | Bea is behind 0 to 1 and reports Ann. The mog plays on and Ann wins 2 to 1. `settleAura` gives no aura take. Bea dodges the loss exactly as before the fix, and Ann gets no take for her win. M3 is not closed for casual battles. The new scenario (`tests/scenarios/mog.scenario.luau:332-336`) checks only `winnerSeat` and does not check the aura. | Keep the pair check for matchmaking. In `settleAura`, ignore a report that was filed during this mog (for example, record `m.reportedLive[id] = true` in `onReport` when `ends` is false, and exclude that report from `pairOk`). Or snapshot `pairOk` at mog start. Add a scenario check that Bea's aura goes down and Ann's goes up by the take. |
| Major | `src/server/MogService.luau:1772-1777`, `src/server/MogFlow.luau:272-274` | `reportEndsMog` reads only the scored rounds. A tie (0 to 0, or 1 to 1 in the deciding round) always ends the mog. The round in progress is not counted. | It is 1 to 1. Bea stops far off the mark or misses the window. Before the round closes she reports, so the mog ends with no result and she dodges a certain loss. In a tournament (`TournamentRules.luau:359-361`), a no-result match goes to `_coin`, so she turns a lost match into a 50 percent coin flip and can win the bracket slot. A reporter behind 0 to 1 can also wait for a 1 to 1 tie and report again after `ReportGapSeconds` (5 s). | Decide with Daniel (the audit asked for an owner decision). Options: (a) a report never ends a running mog, so it is filed and the pair stays apart after it; (b) it ends only if the reporter is strictly ahead; (c) it ends only before the first stop of round 1. For tournaments, use (a) or count the void as the reporter's forfeit. |
| Major | `src/server/CosmeticService.luau:312-320`, `src/shared/Config.luau:1310` | The audit M1 row also covers the analytics budget ("at most one `CosmeticEquipped` event per second", line 100). At 4 calls a second, an exploiter can alternate equip and unequip of a perk item. That sends 2 `CosmeticEquipped` and 2 `PerkEquipped` events a second, which is about 240 a minute from one player. `Analytics.send` has no budget guard (`src/server/Analytics.luau:32-40`). | One exploiter uses up the server's custom-event budget (about 120 + 20 x players a minute, unverified). Real analytics and telemetry for all players in the server are then dropped. The server CPU part of M1 is fixed. | Log `CosmeticEquipped` and `PerkEquipped` at most once for each player and item in a window (for example 10 s), or limit them with a second, slower `RemoteGuard` limiter (1 a second). Add an assert for the event count to `equipguard.scenario`. |
| Minor | `src/server/MogService.luau:1779-1781` | During a mog that continues, the behind player can report again every 5 s. Each report adds a row and a `warn`. The list is global and capped at 200, so a long mog removes other players' reports. | One player sends about 24 duplicate reports in a 2-minute mog and pushes older, real reports out of `MogService.reports`. | If `reportedBy[player][userId]` is already true, do not add another row (or update the first row). |
| Minor | `src/server/MogService.luau:1786-1789` | After `conclude` and during the winner moment and the rematch window, `m` is still the match. A report from the loser (for example 1 to 2) does not end the mog. The notice says "This mog carries on", but the mog is over. The old path (`endNoResult` then `exitMatch`) took both players home at once. That exit is now lost for a player who wants to leave a taunting winner. | Bea loses 1 to 2, the winner taunts during the winner moment, and Bea reports. She gets a wrong notice and stays in the ring until `endsClock`. | When `m.concluded` is true, always call `endNoResult` (no value is left to dodge after the settle). |
| Minor | `src/server/MogService.luau:837` | `rematchOffered` does not check `isBlockedPair`. After a reported mog that continues, both players see the Rematch button. | If both players vote yes, the reported pair is matched again. This is against the notice "you won't be matched with them". | Add `and not isBlockedPair(a.player, b.player)` for two human players, or set `m.noRematch = true` in `onReport`. |

**Questions asked by the brief**

- **Can the Equip bucket hurt a legit player?** No. The only client call is one tap on a tile (`src/client/Menus.luau:879`, `press.Activated`). No code equips in a loop or sends presets. The burst is 8 and the refill is 4 a second, which is above the tap rate of a person. The client changes the tile only from the server profile push, so a dropped call leaves the UI correct. The bucket is keyed by `Player` and is cleared on `PlayerRemoving` (`CosmeticService.luau:360-363`).
- **Can a leader report to void the mog?** Yes, but the only result is that the leader loses their own win. In a tournament, the leader changes a likely win into a coin flip. This does not harm the other player.
- **Can a behind player report to harass?** The player cannot end the mog. But because of the Blocker, the report still removes the aura take from the winner. The player can also send a duplicate report every 5 s (Minor).
- **Are clash wins keyed by UserId?** Yes. `ClashRules.new(a.id, b.id)` (`MogService.luau:1328`), `part.id = player.UserId` (`:125`), and `wins = { [playerA] = 0, [playerB] = 0 }` (`ClashRules.luau:135`). `onReport` already checks that `userId` is the opponent's id (`:1762`), so `m.clash.wins[userId]` reads the right key. The `or 0` fallback is not needed, but it does no harm.
- **Casual mog and tournament:** in a casual mog the dodge is still open through the aura (Blocker). In a tournament, a behind player cannot void now, but a tie still goes to `_coin` (Major). A report against an NPC regular is rejected, because `userId <= 0` (`:1751`).
- **Is the state consistent when the report does not end the mog?** `reportedBy` is set, and this causes the Blocker and the Rematch Minor. The notice text is correct while the mog runs and wrong after `conclude` (Minor). `endedMog` is recorded correctly.
- **Can the tests fail?** Yes. `equipguard.scenario` fails if the guard is removed (1,000 pushes against 8 expected). The `mogflow.spec` rows fail if the inequality is reversed. The new mog scenario fails if the report ends the mog. No test checks the aura result after a report that does not end the mog, so the Blocker passes every test.

**Acceptance criteria** (from the audit, because there is no card pack)

| Criterion | Status | Where |
| --- | --- | --- |
| M1: Equip has a per-player limit, and a flood does bounded work | met | `CosmeticService.luau:297-305`, `equipguard.scenario.luau:25-51` |
| M1: a second player's equips still work | met | `equipguard.scenario.luau:40-42` |
| M1: at most one `CosmeticEquipped` event a second, and no event for a no-op or a repeat | not met | `CosmeticService.luau:315-320` (Major) |
| M3: a loser who reports mid-battle does not escape the loss or the take | not met | the mog continues, but `settleAura` cancels the take (Blocker) |
| M3: owner decision recorded | not met | no card pack and no decision on file |
| M3: reports persisted, battle state logged | not met | still an in-memory list of 200 entries. `endedMog` is added, but who was ahead is not logged |

**Missing or untestable criteria**: no criterion covers a tie (a report in round 1 or in the deciding round), the tournament coin flip after a void, the rematch after a reported mog, or duplicate reports.

**Risk checks**
- Value safety (aura): the report path still removes the aura take for a behind reporter (Blocker). No tickets or Robux are touched.
- Remote abuse: `Equip` is now type-checked and throttled, and it acts only for the sender. `MogReport` is type-checked, range-checked, state-checked (opponent only) and throttled to 5 s. The duplicate-row Minor is open.
- Persistence: no `ProfileSchema` change and no new DataStore writes.
- Receipts and purchases: not touched. The `PolicyService` gate is not touched.

**Missing tests**
- `mog.scenario`: after a report that does not end the mog, the winner's aura goes up and the loser's aura goes down by the take.
- `mog.scenario`: a report at 1 to 1 (the decision from the Major), and a tournament match with a report at a tie.
- `equipguard.scenario`: a count of `CosmeticEquipped` events during the flood.

**Test plan**: there is no card pack and no `## Test plan` (Major by the review rules, but this is the Fix lane, which has no pack). The rows that I ran:

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| `mogflow.spec` reportEndsMog | L1 | yes | yes |
| `equipguard.scenario` (2 scenarios) | L2 | yes | yes |
| `mog.scenario` report from the behind player or the leader | L2 | yes | yes (misses the aura) |

**Quality lessons applied**: 2026-11-03 arena row (a casual battle stays private and every exit returns the player home): I checked that the continued mog still ends through `runEnding` and `exitMatch`. Visual lessons and the design review lens do not apply, because the diff has no visual change.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Owner decision on report voids (tie, tournament) | needs Daniel | none (`docs/reviews/security-audit-2026-11-15.md` M3) | decision recorded, then a scenario for each case |
| Persist reports and log who was ahead | not in this diff | none | spec for the persisted report list |
| Equip analytics budget | not in this diff | none | event-count assert in `equipguard.scenario` |

**Resolution (b-batch):** Blocker fixed: a report made while behind is applied after the aura settlement, with a scenario in aura.scenario (a loser who reports still pays the take). Equip events are now rate limited for analytics too (Config.RemoteGuard.EquipAnalytics, tested). The duplicate report and the rematch button are fixed. OPEN for Daniel: a report at a tie still ends the mog (see the report to Daniel). No re-review was run on the fix.
