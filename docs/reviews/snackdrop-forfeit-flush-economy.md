# Economy report: Snack Drop forfeit flush (card a5a6c5)

Trend brief date check: `Review again by` is 2026-12-31, so it is still current. No trend changed what I checked. Quality lessons applied: none of the listed rows touch this task.

## Verdict
- Meets fair-first targets: yes. Neither change alters honest score or payout in a way a player can see.
- Safe against farming: yes for the new code. Change 2 removes the teleport burst. A small speed headroom stays (see Findings 3).
- No Config change is needed. The 90 ticket daily pool is the real ceiling in both cases.

| Profile | tickets/day before to after | Basic / Epic / Super Epic reached (min) |
| --- | --- | --- |
| All profiles in `Economy.simulate` | unchanged (payout rules and `Config` do not change) | unchanged |

I did not re-run `lune run tests/run economy`: the simulator reads only `Config`, and neither change touches it.

## Findings
1. **Change 1 (flush) is neutral to slightly positive. Minor.** The last 0.25 s of an honest leaver is now replayed as movement, not as standing still. A catch comes about every 0.7 s on average (77 snacks in 55 s). So the gain is at most about 0.35 catch, or about 4 points (12.4 points per snack on average). At `pointsPerTicket = 50` that is about 0.09 ticket per forfeit. The flushed samples pass through the same `addSamples` checks, so no new path is accepted. Ordering needs care: the flush must go out on the same remote before the forfeit message, or the server drops the samples.
2. **Change 2 does not change honest play. None.** The client moves at most `PlayerSpeed * dt` per frame (16 studs/s) and samples every 0.1 s or more. A step between two samples is at most 16 * dt, and the server allows 17.6 * dt. Honest play never needs the 0.3 allowance at all. For dt >= 0.1 the plan keeps the full 0.3 anyway. A dt of 0.098 from clock jitter gives 0.294, still more than needed. Score and payout of an honest run are identical.
3. **Cheat headroom shrinks, but not to zero. Major if left as is, Minor after the plan.** Maximum path speed a forger can sustain:

| Sampling | Before | After (plan) |
| --- | --- | --- |
| dt near 0 (1e-6 s) | +0.3 stud per sample, no time limit: 1450 spare samples = 435 studs burst (about 12 full floor crossings of 36 studs) | +0 per sample: no burst |
| 30 samples per second (dt 0.033) | 30 * (0.3 + 0.587) = 26.6 studs/s (+66% over 16) | 17.6 + 3.0 = 20.6 studs/s (+29%) |
| 10 samples per second (dt 0.1) | 20.6 studs/s | 20.6 studs/s |
| Per second of path, extra over honest | 10.6 studs at 30 per second, and unlimited bursts | at most 4.6 studs (1.6 from the 1.1 speed slack, 3.0 from the allowance) |

   Because the new allowance is 3 * dt for dt <= 0.1, the ceiling is 20.6 studs/s at any sample rate. The total path in a round is at most 1133 studs (honest 880). The `MAX_SAMPLES = 2000` cap stays as the second limit.
4. **What the extra reach is worth (crude model).** I ran a greedy chase bot over 40 seeds in a scratch spec (deleted). Average score by sustained speed: 16 studs/s gives 469 points (38.8 of 77 snacks), 17.6 gives 505 (+8%), 20.6 gives 553 (+18%). My bot did not use teleport bursts well: with a 435 stud burst or unlimited teleport it scored 478 and 450, below the slower bots, because it ran into mowers and balls. So I cannot give a measured score for a smart burst cheater. The analytic ceiling is a perfect round: about 77 * 12.4 = 955 points, or 19 tickets, against about 9 tickets for the 469 point bot.
5. **The daily pool already caps any cheat. No change needed.** Snack Drop pays 1 ticket per 50 points, full rate for its first 20 tickets of the day (`ArcadePool.Share.SnackDrop`), then half rate, inside one 90 ticket pool per UTC day (`ArcadePool.Daily`). A perfect forger earns at most 19 tickets per round, so the pool fills in 5 rounds instead of about 10. The 90 per day total is the same. Cheating moves the pool fill time and the leaderboard and Mastery XP, not the ticket ceiling.
6. **Optional tightening. Minor.** Honest play needs no allowance. If the main session sets the allowance to 0 (or a small value such as 0.05), the sustained ceiling becomes 17.6 studs/s (+8%, my bot: 505 points). Honest runs still pass because 16 * dt is less than 17.6 * dt. Pick this only if the tiny-dt guard feels too loose.

## Recommended Config changes
None. Do not change `Config.Payouts.SnackDrop` (`pointsPerTicket = 50`) or `Config.Payouts.ArcadePool` (`Daily = 90`, `TaperRate = 0.5`, `Share.SnackDrop = 20`). Change the allowance in `SnackDrop.luau` only, as planned. Add a spec in `tests/specs/snackdrop.spec.luau`:
- 1450 samples 1e-6 s apart must move the path less than 1 stud in total.
- The existing honest bot (10 Hz) must keep the same score as before.

## Ethics check
- No loss-framed pressure: pass (no new prompts or timers).
- No grinding to exhaustion: pass (daily pool unchanged).
- No pay-to-win and purchases separate from play: pass (no Robux path touched).
- Works for a 9 year old with no Robux: pass. A fairer replay when a child leaves early is a small benefit.

## Assumptions this rests on
- The client samples at `SAMPLE_EVERY = 0.1` and sends every `SEND_EVERY` (0.25 s). Read from `src/client/Games/SnackDrop.luau` lines 39 and 674 to 683. A client frame hitch longer than 0.1 s only gives a larger dt, never a smaller one.
- The score model uses my greedy bot, which is a guess at cheater skill. An analytics event `snackdrop_round` with fields score, caught, stuns, sample count and path length per round would show real score spread, and a flag for any round with more than 600 samples would find forgers. Use the 99th percentile of honest score to set an alarm.
- Catch rate per second of 1.4 snacks and 12.4 points per snack come from `Config.SnackDrop` (golden 6% at 50 points).
