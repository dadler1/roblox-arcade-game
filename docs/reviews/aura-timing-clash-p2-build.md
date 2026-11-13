# R-0043 P2 build report: server round loop and the stop remote

Owner `aura-clash-p2` (Opus review follows). Ticket `aura-timing-clash`, pack `docs/cards/aura-timing-clash.md`, spec `docs/cards/aura-timing-clash-spec.md`. `Config.AuraClash.Enabled` stays **false**: with it off the old rock-paper-scissors loop runs unchanged and none of the clash code is reached.

## What was built

| File | Change |
|---|---|
| `src/server/MogService.luau` | Clash round loop (`runClashLoop`, `openClashRound`, `commitStop`, `lightLamps`, `revealClash`); `runOpening` split out of `runLoop` (warp, intro, Skip, shared by both loops); `onPick` routes to `onStop` when the match is a clash; `forfeit`, `settleAura`, `devPick`, `runNpc` made clash-aware; `MogService.clashStats()`. |
| `src/shared/MogTimeline.luau` | `clashOpen`, `clashCloseAt`, `clashAfterResolve`, `clashMatchSeconds`; `ShowFields` gains `round` and `roundResult` (the result is withheld until `showAt`, like a reveal). |
| `src/shared/Net.luau` | Comment on `MogPick` only. |
| `tests/scenarios/clash.scenario.luau` | New, 14 scenarios, 203 checks. |
| `tests/specs/mogtimeline.spec.luau` | Clash timeline cases (exhaustive run of rounds through the real `ClashRules`, typical and ceiling). |
| `tests/scenarios/lib/game.luau` | `Game.autoStop` and `Game.ClashLatency` (fake client that stops at a chosen moment). |

`mog.scenario`, `aura.scenario`, `aurarooms.scenario` needed no change and stay green with the flag off. `MogFlow.luau`, `Config.luau`, `AuraService`, `AuraLedger`, `Catalog` and the client are untouched. `MogTimeline` lives in `src/shared`, not `src/server`.

## How it works

- The mode is fixed when a match starts: `m.clash` (a `ClashRules` match) and `m.rules = nil`, or the reverse. Flipping the flag mid-match changes nothing for a running match.
- Round open (server `os.clock`): sample each human's `GetNetworkPing` (kept for the compensation, see the review fixes), `S = now + GetReadySeconds`, send `round {round, speedIndex, halfPeriod, opensAt, sweepAt, closesAt, mine, theirs, roundsToWin}` (server times via `stamp`). Tournaments also get a `MogShow` `round`.
- `MogPick` carries the round number. `onPick(player, first, ...)` for a clash match calls `onStop(m, player, first)`; nothing else the client sent is read. The stop is `ClashRules:stop(id, round, os.clock(), comp)` with `comp` = `ClashRules.compensation(min(ping at open, ping at the stop))` (changed in the review fixes below). Throttle `flow:allow(id, "stop", StopGapSeconds)`; a non-integer or non-number round is dropped before the rules.
- Messages: `stopped` (your own lock, never where), `opponentStopped` (see lamp rule), `roundResult` (both stops revealed together: offs, positions, missed, perfect, wins, show/reveal/next times, and cannon/winner/end times when the match is over), then the existing `over`.
- Lamp rule: a player is told the other locked only when they have locked themselves (or at the close, just before the result, for a player who never locked). Spectators get the opening and the result, never a lock.
- Round close: `clashCloseAt`: 0.4 s after the second stop, never past the window; if someone has not stopped, the window close plus `MaxCompensationSeconds` (see deviations). Then `resolve`, `roundResult`, reveal beat (`showAt = close + RevealLeadSeconds`, `RevealSeconds`), `BackToReadySeconds`, next round. Exact ties (including both missing) replay at the same speed; at most `MaxRounds`; the leader wins, level is a draw.
- End: the existing `conclude` (cannon, aura ledger through `settleAura`/`AuraService`, take, rematch window, tournament `onDone`). No payout math changed; `DataService.addTickets` is never called (spied in the scenario). Leave is a forfeit (`ClashRules:forfeit`; `settleAura` pays nothing before the first reveal, as today), a report is no result.
- Counters (log only): `MogService.clashStats()` gives `rounds`, `compSamples`, `compClamped` (samples where half the ping exceeded `MaxCompensationSeconds`), `stops`, `rejected[reason]`. The PO reads `compClamped / compSamples`; over 5 percent means raise the 0.12 s limit to 0.15 (economy report). No behaviour depends on them.

## Acceptance criteria covered by my own checks

| AC | Evidence |
|---|---|
| AC1 rounds, tie replay, 5-round cap, speeds | `clash.scenario` (full match, wash x5 = draw, speeds per round); `mogtimeline.spec` (501 runs of rounds); `clashrules.spec` (P1) |
| AC2 length | `mogtimeline.spec`: typical 2-round clash 15.6 s with the short intro, 18.1 s with the full intro; longest run (W,W,W,W,a) 40.65 s, under `CeilingSeconds` 53. `clash.scenario` measures a real run (12 to 25 s) and the 5-wash draw under the ceiling |
| AC3 server time only | `clash.scenario`: forged extra arguments (time, position, score) change nothing, the stop is scored at the server's clock; source guard on `onStop`'s signature and body; ping fake 0.05, clamp counted |
| AC4 early, late, duplicate, wrong round, missing, both missing, bad payloads | `clash.scenario`: TooEarly not spent and the real stop still lands; TooLate scores 100; grace case (stop at 2.99 s landing after the window counts); `Already`; wrong rounds (2, 0, -1, inf) and bad types (nil, bool, string, 1.5, NaN, table) refused; missing = 100; two missing = wash |
| AC7 (server part) | `clash.scenario`: full match in a ring (home, ring freed), tournament match via `startTournament` with a spectator, rematch from round 1, a regular. The NPC levels and the Ace rule are P3 |
| AC8 | Leave mid-sweep (no base, no take, no cannon), leave after a reveal (paid as before), report (no result, no more rounds, no aura), cannon launched on a finished match (`cannonAt` present, no clone left); aura ledger via the unchanged `AuraService` calls |

## Not verified (goes to P7 / Studio)

- The real `Player:GetNetworkPing()` units on a server (the Lune fake returns 0.05); the spec's Studio check stays open.
- Camera modes Full, Calm, Off and the real cannon launch in Studio; rehearsal rows `mog_beats` and `mog_return` with the flag on.
- Any client behaviour (P6): the client does not yet understand `round`/`roundResult`, so the flag must stay false.
- Existing `aura.scenario`, `aurarooms.scenario`, `mog.scenario` were run only with the flag off; the clash paths were covered by the new scenario, not by re-running those with the flag on.

## Deviations from the spec

1. **Compensation grace on the window close.** When someone has not stopped, the round closes at the window close plus `MaxCompensationSeconds` (0.12 s), not at the window close, so a stop pressed in time that lands just after the close is still judged (`stopTime = receive - comp`). Without it a stop at 2.99 s was `NoRound`. The `closesAt` the client is sent stays the nominal window close; the early-close case is unchanged. This adds up to 0.12 s to a round where someone misses.
2. **Reveal lead.** The reveal is planned `RevealLeadSeconds` (0.15 s, the existing value) after the close, as the old reveal was, so every client has the plan before the beat; the spec's table did not count it. Typical match 15.6 s (short intro), still inside the AC2 band.
3. **Silent rejections.** Early, late, duplicate and wrong-round stops send nothing (the spec's "player sees nothing"; "Missed" shows in `roundResult`). No telemetry event `AuraClashRound` yet: `AnalyticsEvents` is outside this ticket's file list, so only the counters exist.
4. **NPCs never stop in P2.** `runNpc` returns early for a clash match (no NPC stop, so it scores a miss each round and a human who stops wins). P3 adds `stopPlan` and commits through `commitStop`. The Studio practice bot is the same.
5. **`opponentStopped` carries `closesAt`** (server time the round will close: 0.4 s after the second stop, or now when sent at the close), so the client can draw the clock; no position or time of a stop.
6. **Spectator `roundResult` has no `reason` field** (equal scores with no `winnerSeat` is a wash), which keeps the existing `mogtimeline.spec` rule that only a reveal may carry `reason`.
7. `onPick` now looks up the match before the throttle (the same effect for a player in a match; a non-player no longer consumes a throttle slot).
8. `devPick` (TournamentService auto mode) stops for the open round through `onPick` in a clash match.

## For the reviewer

- Read `onStop` and `onPick` first (the only client input), then `commitStop`/`lightLamps`, then `runClashLoop`, `forfeit` and `settleAura`.
- A match that starts with the flag on and ends after it is turned off keeps its mode; a rematch re-reads the flag.
- The `stop` throttle uses the name "stop" in `MogFlow:allow`; the old "pick" throttle is untouched.

## Review fixes (follow-up commit; reviews `docs/reviews/aura-timing-clash-p2-code.md` and the security review)

| # | Finding | Fix | Evidence |
|---|---|---|---|
| 1 | MEDIUM (security): ping sampled once at the open and the full compensation held for the round, so a lag spike at the open shifts every stop about 120 ms early | `stopCompensation`: half the lower of the ping sampled at the open and the ping sampled as the stop arrives (both server-measured; `ClashRules.compensation` still clamps to 0.12). `MaxCompensationSeconds` unchanged. Clamp counters still logged per sample at the open. Trade-off: a spike at the stop itself is not made up for | `clash.scenario` "a lag spike at the round's open ...": a 0.30 s ping at the open then 0.02 s at the stop scores on the centre (22 off with the old code; checked by reverting the fix); the spike is still counted as clamped |
| 2 | Minor (AC4 "early stop not spent"): a `TooEarly` stop used up the 0.1 s throttle | a stop refused as `TooEarly` clears its throttle slot, so the player can tap again at once; no `stopRejected` message | "a stop refused as too early ...": early tap at 10 ms into the sweep, second tap 50 ms later locks and scores 93 off (the old code threw the second tap away) |
| 3 | Minor: the delayed spectator broadcast (`revealClash` and the old `reveal`) checked only `finished` / `cancelled` | both also return if `m.ended` | "someone leaving in the reveal lead ...": a leaver in the 0.15 s lead, spectators get `over` and no `roundResult`. This scenario also passes without the guard, because a tournament match finishes (and sets `finished`) at once; the guard is defence for any path where a match is ended but not finished |
| 4 | Low guards | `if not result then return end` after `c:resolve()`; `if not part then return end` before `commitStop` | unreachable in normal play; no test |

Not done, as agreed with the PO: NPC stop plans (P3; `Enabled` stays false), the `closesAt` vs grace note (P6 client: do not declare a miss before `roundResult`), the 5 to 30 ms poll loop. Deviation 1 above now also reads: the compensation uses the lower of two pings, not one held sample. The scenario reaches `GetNetworkPing` by wrapping the fake instance's metatable in the scenario file (no change to `tools/`).
