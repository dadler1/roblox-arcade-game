# Economy report: 3 co-op games and 2 solo games

Trend brief is current (review date 2026-12-31). It changed one check: no Robux lever is touched. No quality-lesson row applies (all are UI or art).

## Verdict
- Meets fair-first targets: **yes, after the changes below**. No ceiling rises: pool stays 90, versus cap stays 60.
- Safe against farming: **yes**, with the gates in finding 5.
- Games 1, 2, 3 (co-op): **change**. Games 4, 5 (solo): **ok**.

## Method
- Benchmarks (simulator, 401 checks pass): Brick Buddies 1.0 tickets per minute, board-only 1.10, Snake 3.0, Fizz Float 5.0, Snack Drop 6.4.
- Each play adds 0.75 min for walking, sitting, partner wait and results.
- Floors, trays, waves, boops and points per round are my guesses.
- Scratch scripts used the real `PayoutRules`. I deleted them.

## Co-op (inside VersusDailyCap 60)
| Game | Typical | Best | Tickets/min typ / best | Rounds to cap typ / best | Minutes to cap typ / best | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| 1 Tower Stack, as proposed | 20 floors = 4 | 40 floors = 8 | 1.8 / 2.9 | 15 / 8 | 34 / 22 | change |
| 1 at 1 per 10 floors | 2 | 4 | 0.9 / 1.5 | 30 / 15 | 68 / 41 | ok |
| 2 Snack Tray, as proposed | 3 trays = 6 | 4 trays = 8 | 1.8 / 2.1 | 10 / 8 | 33 / 30 | change |
| 2 at 1 per tray | 3 | 4 | 0.9 / 1.1 | 20 / 15 | 65 / 56 | ok |
| 3 Bottle Splash, as proposed | 3 waves = 6 | 4 waves = 8 | 3.0 / 3.6 | 10 / 8 | 20 / 18 | change |
| 3 at 1 per wave | 3 | 4 | 1.5 / 1.8 | 20 / 15 | 40 / 34 | ok |

Mix of Brick Buddies plus the 3 games, to the cap of 60:
- As proposed: 34 min typical, 29 min best. Board-only play takes 55 min.
- With my values: 57 min typical, 48 min best.

## Solo (inside the 90 pool)
| Game | Typical | Best | Tickets/min | Rounds to share 20 | Minutes to fill 90 (this game only) | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| 4 Mole Mallet | 5 (25 boops) | 7 | 5.0 / 7.0 | 4 / 3 | 39 / 26 | ok |
| 5 Ramp Roll | 5 (200 points) | 9 | 3.6 / 6.4 | 4 / 3 | 55 / 28 | ok |

Both sit in today's solo range of 3.0 to 6.4. The pool holds the ceiling.

## Findings
1. **Major: three co-op payouts are too high.** They pay 2 to 3.5 times Brick Buddies. A pair hits the cap in 29 to 34 min. Board games then pay 0 for the day. Halve the unit pay.
2. **Major: the same-friend rule punishes co-op.** A pair gets full pay for 3 rounds per game, half for 3, then 0 for 24 hours. Brick Buddies alone gives one pair 18 of 60. Tower Stack alone gives 9 of 60. The note says "you've played this opponent a lot today" to friends who cooperate. The versus cap of 60 already stops collusion. Relaxed steps (6 full, 4 half) raise no ceiling. The 4-game mix then reaches 60 in 57 min for one friend pair. `StationService` must use `CoopSteps` for kind coop.
3. **Minor: 3 more co-op games do not raise the 60 ceiling.** They shorten the time to reach it. Board games then pay 0. The "Daily limit reached" note already shows.
4. **Solo games do not change the pool.** Ceiling stays 90 a day (630 a week). Shares total 150 against 90. Five games in rotation fill the pool in 19 min. Seven games fill it in 18.6 min. The 10-minute total goes from 56 to 48. A late game can find the pool empty. The "done today" note covers it.
5. **Practice mode is safe** with these conditions:
   - It pays only for progress (1 floor, tray or wave cleared at least). An idle player gets 0.
   - It uses pool key `CoopPractice` with share 10. It never writes a pair record and never touches the versus cap.
   - It pays half the co-op tickets, rounded down: about 0.4 tickets per min. No solo cabinet pays less.
   - The pool taper pays at least 1 per run, so 1-ticket runs never taper. The pool ceiling of 90 still holds.
   - A scripted 24-hour farm reaches 90 today as well. No ceiling rises.
6. **Minor: an idle partner is paid.** Co-op pays both players the same. An alt that sits still earns 60 a day. This is today's colluding-pair ceiling (120 for two accounts). Add a server gate: a player needs one valid input in the round.
7. **Minor: new players.** A co-op-only new player needs 30 to 33 min for the first Basic spin. The first-session profile (13 min) does not change. Keep the solo-cabinet hint first.
8. **Simulator.** Add the new games to `Economy.ASSUMPTIONS`, `basePayout` and `isVersus`. Without this, `Economy.simulate` raises "No payout model".

## Recommended Config changes
```
Config.Payouts.TowerStack = { perTenFloors = 1, maxTickets = 6 }
Config.Payouts.SnackTray = { perTray = 1 }
Config.Payouts.BottleSplash = { perWave = 1, maxTickets = 4 }
Config.Payouts.MoleMallet = { boopsPerTicket = 5, maxBoops = 50 }
Config.Payouts.RampRoll = { pointsPerTicket = 40, maxPoints = 400 }
Config.Payouts.CoopPractice = { divisor = 2 }
Config.Payouts.ArcadePool.Share.MoleMallet = 20
Config.Payouts.ArcadePool.Share.RampRoll = 20
Config.Payouts.ArcadePool.Share.CoopPractice = 10
Config.DiminishingReturns.CoopSteps = { { upTo = 6, multiplier = 1 }, { upTo = 10, multiplier = 0.5 }, { upTo = math.huge, multiplier = 0 } }
-- unchanged: VersusDailyCap 60, ArcadePool.Daily 90, TaperRate 0.5
```
To keep 2 tickets per unit, make the units twice as long: waves of 40 s, trays of 100 s.

## Ethics check
- No loss framing, no timers: pass.
- Clear "done for today" moment: pass.
- Same-friend penalty on co-op: **fail as built, pass with `CoopSteps`**.
- No purchase link, no pay-to-win: pass.
- Works for a 9-year-old with no Robux: pass.

## Assumptions to measure
- Units per round and round length: log one event per finished round (game, units, seconds, mode). Replace `ASSUMPTIONS` with the medians.
- Share of co-op rounds with the same partner: log the pair multiplier.
- Idle partner rate: log inputs per player per round.
- Basket Toss at 13 tickets per min is a model value. Check it live.
- `ENFORCE_FAIR_FIRST` is already `true`. Keep it.
