## Code review: R-0043 P2 Timing Clash server round loop, commit 620369b (review)
Lane: Build (phase P2 of `docs/cards/aura-timing-clash.md`) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: READY. No Blocker, no Major. 4 Minor findings, none of which blocks P3. `Config.AuraClash.Enabled` stays false.

**Checks**: `scripts/check.sh --summary` gave 129,824 checks, 0 failed, 140 spec files, all checks passed. Targeted runs: `clashrules` + `clash.scenario` 11,678 checks, 0 failed; `mogtimeline` 216 checks, 0 failed; `--layer L2` 1,957 checks, 0 failed (11 files).

Trends: the code-reviewer guidance on duels (block lists, Battles off) made me confirm that the clash ends in the unchanged `settleAura` (`MogService.luau:846`: friends, block, `duelsOff` for both). No PII is logged: `clashStats` holds counters only. Quality lessons: the rows all concern visuals and none applies, because this diff is server and shared logic with no visual change. For the same reason the design-review lens does not apply.
Skills: the brief asks for `roblox-security-economy` and `roblox-datastore-persistence` on Risk high. No Skill tool was available in this run. The diff does not touch `DataService`, `ShopService`, `ProcessReceipt` or `ProfileSchema`, so I checked the value paths by reading the code instead.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `src/server/MogService.luau:2041-2045` | In a clash match `runNpc` returns early, so an NPC never stops. The scenario at `tests/scenarios/clash.scenario.luau:504` asserts this as the current behaviour. | If `AuraClash.Enabled` were flipped before P3 lands, any stop beats a regular, and `AuraService.settleRegular` pays a "win" every battle up to the cap. Tournament NPCs would also always lose, though no aura moves there. | P3 already plans `RegularRules.stopPlan`. Until it lands, a guard would make an early flip safe: `startNpc` / `startTournament` refuse NPC clash matches, or a spec fails if `Enabled` is true while `runNpc` has no clash plan. Log it as a P3 entry condition. |
| Minor | `src/server/MogService.luau:1765-1777` with `src/shared/ClashRules.luau:217` | The `flow:allow(..., "stop", 0.1)` throttle runs before the rules. A `TooEarly` stop is "not spent" in the rules, but it does reset the throttle, and the rejection is silent. | A player taps just before the sweep (or the client clock runs a little ahead), and the server refuses it as TooEarly. The player taps again within 100 ms and that tap is throttled. The player is never told and scores a miss (100). AC4 says early is "not spent". | Send `{ kind = "stopRejected", reason = "TooEarly" }` to the stopper so P4's client can re-arm. Optionally, do not count a TooEarly toward the throttle: check the gap only after `c:stop` accepts, or reset `lastCall` on TooEarly. |
| Minor | `src/server/MogService.luau:1423-1424` (revealClash `task.delay`) | The delayed spectator `roundResult` is guarded by `finished` / `cancelled` only, not by `concluded`. This is the same pattern as the old `reveal` at `:1131`, so it is inherited. | A player leaves in the 0.15 s between a resolve and its `showAt`. `forfeit` concludes and spectators get `over`, then a stale `roundResult` arrives after it. A spectator UI that redraws on `roundResult` could flash back to the round view. | Add `or (m.concluded and not result.matchOver)` to the guard, or have the spectator client ignore stages after `over`. Fix both loops together. |
| Minor | `src/server/MogService.luau:1351` vs `src/shared/MogTimeline.luau:521-528` | `round.closesAt` sent to the clients is the window close. The server's real close with no early close is the window plus `MaxCompensationSeconds` (0.12 s). | This is not a bug in P2. If P4's client hides the meter or shows "Missed" at `closesAt`, a stop of a high-ping player still in flight is shown as missed for 0.12 s and then counted in the result. | Add a note in the P4 brief: the client must not declare a miss before `roundResult`. Alternatively, send `graceUntil` as well. |

### Acceptance criteria (P2 scope: AC1 to AC4, AC8)

| Criterion | Status | Where |
| --- | --- | --- |
| AC1 best of 3, lower off wins, ties and double misses replayed, at most 5 rounds, speeds per round | met | `ClashRules.resolve` (`ClashRules.luau:230-291`), loop `MogService.luau:1332-1370`. Tests: `clash.scenario:367` (5 washes is a draw at speed 1) and `:109` (full best of 3) |
| AC2 typical 15 to 22 s with the short intro, ceiling of 53 s or less | met | `MogTimeline.clashMatchSeconds` (`MogTimeline.luau:547`). `mogtimeline.spec` enumerates every run of rounds against `CeilingSeconds = 53`; the typical case is checked for 15 to 22 s; `clash.scenario:386` |
| AC3 stop = receive time minus clamp(ping/2, 0, 0.12); MogPick carries only the round | met (L1/L2); needs Studio for real `GetNetworkPing` units | `onStop` `MogService.luau:1761-1771` reads `round` only and passes `os.clock()` and `m.comp` sampled at open (`:1316-1329`). Tests: forged extra args `clash.scenario:229`, grace `:344`, clamp `:569`. The real ping is round-trip seconds per the Roblox docs; the builder left the Studio confirmation open (build report item 42) |
| AC4 early, late, duplicate, wrong round, missing, double-miss wash, bad payloads | met | `ClashRules.stop` reasons and the `Dropped` pre-check `MogService.luau:1766`. Tests: `clash.scenario:216-252`, `:279`, `:367`. See the throttle Minor about "not spent" |
| AC8 leave mid-sweep forfeits (no base, take or cannon); Report gives no result; cameras; cannon | met for leave and Report; needs Studio for the camera modes and the cannon launch | `forfeit` `:1025-1039`, `settleAura` roundsPlayed guard `:834`, `endNoResult` `:1043`. Tests: `clash.scenario:394` (no base before the first reveal, win base after), `:436` (report: no aura, no further round) |

**Missing or untestable criteria**
- No criterion covers the P2 behaviour "an NPC never stops". It is asserted as a temporary state by the scenario at `:504`. AC5 and AC7 cover the P3 replacement, but nothing prevents flipping the flag before P3 (see Minor 1).
- `clashStats()` (the compensation clamp counter that the PO reads to decide on 0.12 vs 0.15) has no acceptance criterion and no read path outside tests or the dev console. Say where the PO reads it in production (an Analytics event or a DevCommand), or record that it is Studio and test only.
- The lock-lamp rule is in AC6/AC6a (L4). Its server half is already covered at L2 (`clash.scenario:279`, `:310`).

### Risk checks (all run)
1. **Server authority**: met. `onPick` routes a clash match to `onStop(m, player, move)`; only the first argument is read, then type-checked as a whole number. The stop time is `os.clock()` at receipt minus `m.comp[player.UserId]`, which is `ClashRules.compensation(Player:GetNetworkPing())` sampled at round open on the server and clamped again inside `stop`. No client time, position or score is read. The meter phase comes only from the server `sweepAt`.
2. **Exploit paths**: met.
   - Forged extra args are ignored.
   - A duplicate keeps the first stop (`Already`).
   - An early stop is `TooEarly`; a late one is `TooLate`, which scores 100.
   - A wrong or non-integer round is `NoRound` or `Dropped`; NaN and infinity are handled.
   - A missing stop scores 100.
   - `part = m.byId[player.UserId]`, so no player can stop for the other.
   - `matchOf` holds contestants only (`:1563`), so spectators cannot stop.
   - `flow:allow` is keyed per user and remote, and cleared on leave (`MogFlow.luau:241`).
   - A faked high ping is clamped at 0.12 s. It gives no information advantage, because the schedule is public and the opponent's stop is hidden.
3. **Payout and ledger integrity**: met.
   - Rounds pay nothing. Payment happens once, in `conclude` (guarded by `m.concluded`), through the unchanged `settleAura` → `AuraService`. Nothing new touches `DataService.addTickets` or `AuraLedger`, and the caps are untouched.
   - Washes replay without paying.
   - A forfeit before any round resolves pays nothing. `roundsPlayed` counts washes, the same as `readsPlayed` did.
   - A Report or timeout is no result; a 5-wash draw pays `DrawBase` to both, as the old MaxReads draw did.
   - Tournament matches move no aura (tested).
   - The mode is fixed in `startMatch` (`:1503`). A flag flip mid-match changes nothing; a rematch re-reads the flag and is a new match.
4. **Lifecycle**: met.
   - Leave, Died, CharacterRemoving and disconnect go to `forfeit`, which sets `m.ended`. The poll loop (`:347`) and `sleepUntil` exit on `ended`.
   - `abort`, `timeoutMatch` and `endNoResult` all set `ended` before `conclude`.
   - The only deferred callback is the spectator broadcast, guarded by `finished` / `cancelled` (see Minor 3).
   - No `m.rules` read is reachable in a clash match. I checked every `.rules` use: `readyFlags`, `openRead`, `afterCommit`, `historyFor`, the old `onPick` body, `startPractice` (behind `runNpc`, which returns early) and the old `devPick` branch. No other service reads `.rules`.
   - Both the ring and tournament paths reach `conclude` → `onDone` (tested).
5. **Lock-lamp rule**: met. `lightLamps` (`:1306-1316`) sends `opponentStopped` to a part only when the other has stopped and (this part has stopped, or the round is closing). The early close happens only after both stops, so the close time cannot leak a lone lock. Spectator `round` / `roundResult` fields carry no lock (`ShowFields`), and `roundResult` is held until `showAt`.
6. **Flag off unchanged**: met.
   - `runOpening` is a verbatim extraction: the same warp, rig, intro and Skip code, with only `return` changed to `return nil` and the opens time returned.
   - `runLoop` then runs as before.
   - `onPick` now reads `matchOf` before the throttle. That has no side effect, and the throttle and checks are otherwise identical.
   - `forfeit` and `settleAura` reduce to the old expressions when `m.clash == nil`.
   - The one visible change is the extra `mode = "reads"` field in `start`, which is harmless. It is tested at `clash.scenario:595`.
7. **Tests meaningful**: yes. I reasoned through three mutations, and each would be caught:
   - (a) `onStop` taking the client's second argument as the time would score Ann 0 instead of 80 (`clash.scenario:245`).
   - (b) Dropping `c:hasStopped(part.id)` from `lightLamps` would send Bea a lamp after Ann's lone lock (`:319`).
   - (c) Adding the compensation instead of subtracting it would make Bea's 2.99 s press `TooLate` (`:360-361`).
   The source-scan case at `:257` is a weak string guard, but it sits next to those behavioural tests.
8. **Conventions**: met. The headers are unchanged `--!nonstrict` with tabs, and the header comment is updated. Tunables are in `Config.AuraClash`; the poll clamp `0.005..0.03` mirrors the old loop. Pure timing is in `MogTimeline` with a spec. `Net.luau` documents the payload.

### Missing tests
- A stop arriving in the gap between a non-final round's resolve and the next open, to confirm `NoRound` for both the old and the next round number. The logic is right; the case is just unpinned.
- No test asserts the tournament or spectator ordering when someone leaves during the reveal lead (Minor 3).

### Test plan (pack rows in P2 scope)

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| AC1 `clashrules` | L1 | yes | yes |
| AC2 `mogtimeline` (clash rounds) | L1 | yes | yes |
| AC3 `clashrules` + `clash.scenario` + this review | L1 + L2 | yes | yes |
| AC4 `clash.scenario` | L2 | yes | yes |
| AC8 leave and report | L2 | yes (the clash cases are in `clash.scenario`, not `mog.scenario` as the pack row says) | yes |
| AC8 cameras and cannon | L3 | rehearsal (Studio agents) | n/a |

The pack's Test plan Status column still says `todo` for these rows, and the AC8 row names `mog.scenario`. The main session should update both.

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Guard against enabling the clash before NPC stops exist | P3 scope | `docs/cards/aura-timing-clash.md` (P3) | `clashnpc.spec` plus a spec or assert that NPC clash matches need `stopPlan` |
| Throttle eats a retry after a TooEarly stop; rejection is silent | design choice, needs the P4 client | same pack (P4) | `clash.scenario` case: early stop, then a press 50 ms later locks |
| Spectator `roundResult` can arrive after `over` on a leave in the reveal lead (inherited from the reads) | old-path pattern | same pack | L2 case for the spectator stage order |
| Client must not show a miss before `roundResult` (0.12 s grace) | P4 client | same pack (P4) | P4 UI review |
| Real `Player:GetNetworkPing` units and size on a server | needs the engine | same pack (AC3) | Studio rehearsal reads `clashStats()` |
| Where the PO reads `clashStats()` in production | not specified | same pack | PO decision recorded in the pack |


## Re-review of dac8ad6 (re-review pass 1 of 2)
Lane: Build · Risk: high (MogService remote) · Trends brief: current (review again by 2026-12-31; no trend changed this check)
**Verdict** — READY. No Blocker, no Major. 2 new Minors (below), neither blocks P3; `Config.AuraClash.Enabled` stays false.
**Checks** — `scripts/check.sh --summary`: 129843 checks, 0 failed, 140 spec files, all checks passed. `lune run tests/run clash`: clashrules 11475 + clash.scenario 222 checks, 0 failed.
Scope: only `src/server/MogService.luau`, `tests/scenarios/clash.scenario.luau` and `docs/reviews/aura-timing-clash-p2-build.md` changed (`git show --stat`). Nothing outside the stated files.

| Previous finding | Status | file:line |
| --- | --- | --- |
| Minor 1: NPC never stops in a clash match (P3 entry condition) | not fixed, deferred to P3 as agreed (flag stays off) | `MogService.luau` runNpc |
| Minor 2: TooEarly consumed the throttle, silently | fixed (throttle reset on TooEarly; no `stopRejected` message, which the report offered as an alternative) | `MogService.luau:1800-1803` |
| Minor 3: stale spectator `roundResult` after `over` | fixed in both loops (`m.ended` guard) | `MogService.luau:1131`, `:1443` |
| Minor 4: `closesAt` vs real close + 0.12 s | not in scope (P4 brief note) | n/a |
| Security Medium: lag spike at open gave every stop the full 0.12 s | fixed (half the lower of the open and stop samples) | `MogService.luau:1293-1315`, `:1800` |
| Nil guards after `c:resolve()` and before `commitStop` | fixed | `MogService.luau:1490-1492`, `:1797-1799` |

Questions asked by the brief:
- **Can min() be gamed by spiking ping at the stop?** No. A spike at the stop can only lower the compensation (it hurts the spiker). To get more, the ping must read high at both the open and the stop, which was already possible with the open-only sample; min() is strictly tighter. The residual (a client that inflates the server's RTT reading by delaying acks for the whole round while sending the stop at once) is unchanged and still capped at `MaxCompensationSeconds`.
- **Bounded 0 to Max, never negative?** Yes. `samplePing` drops NaN, inf and non-numbers (`:1294-1302`); `ClashRules.compensation` returns 0 for non-finite and `math.clamp(ping / 2, 0, Max)` (`ClashRules.luau:91-96`), so a negative or nil ping gives 0. An NPC is never sampled and its stop commits with comp 0.
- **Can skipping the throttle on TooEarly be flooded?** Partly, see Minor A. Early stops are unthrottled during each round's get-ready span, but each costs O(1) (one pcall'd `GetNetworkPing`, one `ClashRules.stop`, one counter) and a flood gains nothing: the first stop past the sweep start locks, which scores far from the centre. NoRound, Already, TooLate and wrong-round stops still hit the 0.1 s throttle.
- **Would the new scenarios fail if the fix were reverted?** Yes for all three by reading: (1) with the open-only sample the stop is judged 0.11 s early (about 22 off) against `offs[1] <= 1`; (2) without the reset the second tap 50 ms later is throttled and `stopped` stays 0; (3) without the guard the spectator gets `roundResult` after `over` (round 1 is not match-over, so `forfeit` concludes at once). I did not edit `src/` to prove it.
- **Old rock-paper-scissors path untouched with the flag off?** Not quite: the commit also changed the old `reveal` guard (`:1131`), which the original Minor asked for ("fix both loops together"). That is intended, but the guard is broader than suggested; see Minor B. `onPick`'s RPS branch (`:1814` on) is unchanged; `m.pingOpen` and `stopCompensation` only run for `m.clash`.

New findings:

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor A | `src/server/MogService.luau:1801-1803` | Resetting `flow.lastCall` on every TooEarly leaves early stops with no throttle at all for the get-ready span of every round. | An exploit client fires 1000 MogPick(round) per second during get-ready: every one runs a pcall, `ClashRules.stop` and `clashStats.rejected.TooEarly += 1`. CPU cost is small, but the TooEarly telemetry is inflated and becomes useless for tuning the get-ready length. | Keep a short floor for early taps, e.g. set `lastCall` to `now - StopGapSeconds + EarlyRetrySeconds` (about 0.02 s, in `Config.AuraClash`) instead of `nil`, or count TooEarly once per round per player. |
| Minor B | `src/server/MogService.luau:1131` and `:1443` | The guard is `m.ended`, not the `m.concluded and not result.matchOver` the first report suggested. When a player leaves in the reveal lead of the deciding read or round, `forfeit` takes the `phase == "over"` branch (the real result stands) and the reveal is now skipped too. | Flag off, live RPS: the deciding read resolves, the leaver quits before `showAt`. The server no longer starts the move animations (seen by the remaining player through replication) and spectators get `over` without the deciding `reveal`. Previously they saw the moves. | Use `if m.finished or m.cancelled or (m.ended and not result.matchOver) then return end` in both, or accept it and note it in the build report. Add the matching scenario (leave in the lead of the last round). |

**Risk checks** — Remote abuse: the stop remote's payload is still one integer; the type/integer check and part lookup run before the rules; the throttle gap is now open for TooEarly only (Minor A). Value safety: no ticket, aura or item path changed; compensation stays 0 to 0.12 s and comes only from server samples. Persistence and receipts: not touched.
**Missing tests** — a scenario for a leave in the reveal lead of the match-deciding round (Minor B); optional: a flood of early stops does not lock anything and the next legal stop still locks.
**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Minor A: floor for TooEarly retries | new in this pass | `docs/cards/aura-timing-clash.md` | scenario: 100 early taps in 50 ms, `rejected.TooEarly` bounded |
| Minor B: deciding reveal skipped on a leave in the lead | new in this pass; touches the live RPS path | `docs/cards/aura-timing-clash.md` | scenario: leave in the last round's lead, spectators get the deciding `reveal`/`roundResult` then `over` |
| Minor 1 (previous): NPC clash stops | P3 | `docs/cards/aura-timing-clash.md` | P3 RegularRules.stopPlan spec |
