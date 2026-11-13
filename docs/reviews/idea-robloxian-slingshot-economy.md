## Economy report: Fizz Float (R-0027), a new solo cabinet with its own daily cap
Date 2026-11-13. Pack: `docs/cards/idea-robloxian-slingshot.md`, spec `docs/cards/idea-robloxian-slingshot-spec.md`. Trends brief current (review by 2026-12-31). Trend that changed what I checked: "use a 10-minute day as the lower bound of a satisfied visit" (I checked how much of the new cap a 10-minute visitor fills: about 4 minutes) and "model spending as weak" (the 22% ceiling rise is judged against free play only). Quality lessons applied: "Ask for approvals in the chat" (the ceiling rise is a decision for Daniel, listed below, not something I can sign alone). Nothing in `src/`, `tests/` or `Config.luau` was edited; the numbers below come from a scratch copy of the simulator kept outside the repo (scratchpad), which has been discarded.

**Verdict: approve with changes.** Meets fair-first targets: yes (unchanged). Safe against farming: yes, bounded by the cap and the replay; two guards needed (section 3).

### Checked against src
- `ArcadeDailyCap` does not exist anywhere in `src/` (grep: only the per-game `dailyCap` fields at `Config.luau` 521-526 and `TicketService.payCapped`). It exists only as a plan in `docs/arcade-plan.md` section 6 (value 90, "per-game soft cap stays 20").
- Today's solo caps: Snake 20, SnackDrop 20, BasketToss 20, RunEscape 20, Mountain Racers practice 10 = 90. `lune run tests/run economy` prints "solo caps 90"; 287 checks pass.
- `docs/arcade-plan.md` risk 7 and `docs/design.md` (Arcade direction, decided 2026-11-01) say per-game caps of 20 "would multiply the 90/day ceiling" and that a shared cap means "more games add variety, not income". Fizz Float's own cap is therefore a deliberate exception to a decided direction. That is why it needs Daniel's yes in chat.

### Answer 1: own cap 20 (ceiling 110), share a record (90), or wait for the shared cap
Recommend **option (a), own cap 20, solo ceiling 110, as a time-boxed step with three conditions.**
- (b) Sharing the `basketToss` record keeps 90 but makes Fizz Float pay nothing to anyone who already played Basket Toss: one Basket Toss median play pays 13 of the 20, and two plays fill it (2 minutes). A new cabinet that pays 0 for most players is dead on arrival, and the Basket Toss limit note would name the wrong game. Reject.
- (c) Waiting for `ArcadeDailyCap` delays R-0027 behind unscheduled AR1/AR2 work that touches every solo payout (Risk high on its own). Not worth it for a +20 step.
- (a) costs: ceiling 90 to 110 (+22%). Who it touches: only players who already fill several caps. Casual (38.5 a day) and every new-player profile never reach a cap, so the target ladder is unchanged. What it moves for a full-cap player, from the model: days to 50% / 80% of the catalog, no quests: 67 / 222 to 55 / 182; with quests and the gift: 54 / 181 to 46 / 153. Nobody completes the catalog in 90 days either way (all rows stay above 400 for 100%). Spin thresholds: Super Epic (250) still takes 3 full days (270 or 330); but 110 is above the Epic wheel price (100), so a maxed day now buys one Epic spin where 90 needed two days. A maxed day is about 46 minutes of play across six cabinets, so this is a farmer's number, not a casual one. I rate it Minor, but it is the number to put in front of Daniel.
- Conditions: (1) the ceiling 110 is asserted as an explicit number (section 2); (2) when AR2 is built, `ArcadeDailyCap` is set to **110** (it covers Fizz Float, so the plan's 90 must be edited), and Fizz Float's 20 stays the per-game soft cap; (3) no further solo game gets its own record before AR2: each new solo game enters through the shared cap, so this is the last "ceiling +20".

### Answer 2: payout numbers
`pointsPerTicket = 8`, `PlateValues {5,5,10,20,30,50}`, `FullTableBonus 10`, 3 launches.
- **Maximum run is 110 only because a launch scores one plate.** The six values sum to 120, but 3 launches reach at most the top three (50 + 30 + 20 = 100) plus the bonus 10 for landing all three = 110. This must be derived from `Config.FizzFloat` in the spec, not typed in, so adding a plate or a launch cannot silently lift the ceiling. Please confirm the bonus rule is "all 3 launches land on a plate": if "FullTableBonus" means something else the maximum is different.
- A best run pays 110 // 8 = 13 tickets, below the cap of 20, so the cap needs at least 2 plays.
- Time per play assumed 1.0 minute including sitting and results (round at most 55 s; typical about 35 s plus walk-up and Play Again), with 1.25 minutes in brackets.

| Run | Points | Tickets | Tickets per minute (1.0 min / 1.25) | Plays to the 20 cap | Minutes to cap |
|---|---|---|---|---|---|
| Slow newcomer (0.6x skill) | 24 | 3 | 3.0 / 2.4 | 7 | 7 / 9 |
| Median (the card's 40) | 40 | 5 | 5.0 / 4.0 | 4 | 4 / 5 |
| Good | 70 | 8 | 8.0 / 6.4 | 3 | 3 / 4 |
| Strong | 90 | 11 | 11 / 8.8 | 2 | 2 / 2.5 |
| Best (110) | 110 | 13 | 13 / 10.4 | 2 | 2 / 2.5 |

Neighbours (from `ASSUMPTIONS`, tickets per minute and minutes to the 20 cap): Snake 3.0, 13 min; Snack Drop 6.4, 3 min (3 plays); Basket Toss 13.0, 2 min; Run and Escape about 8.5 (76 points, 12 tickets, 1.4 min a play), 3 min; Mountain Racers practice 1 a race, about 1.9 min a race, about 19 min. Fizz Float's median (5.0) sits between Snake and Snack Drop and below Basket Toss and Run and Escape; its best run (13.0) only equals Basket Toss's median. It does not outpay any existing cabinet. Every solo cabinet hits its cap within 2 to 14 minutes, so the daily cap, not the rate, is the economy lever: the per-minute figure matters only for the first spin.

- **First spin (baseline kept):** simulator, FF added to the mixes.
  - Mixed new player (the accepted baseline): Basic spin 14 min before, 14 min after (FF second or first). Slow 0.6x mixed: 19 before, 19 after.
  - Solo-hint new player (Snake, Snack Drop, Basket Toss, Run and Escape): 6 min before. With FF in the mix: 6 min last, 5 min second or first. So **do not add FF to `Config.FirstSteps.Games`** (it would also have to be added to the `newPlayerSolo` mix, because the spec requires the two lists to match). Leave it out and the first spin is unchanged. At 0.6x skill with FF second: 9 min becomes 10 min (FF at 3 tickets a minute dilutes the mix).
  - Cause: FF's median 5.0 tickets per minute is below the hinted games' average (39 tickets in 5.7 minutes = 6.9), so adding it cannot speed up a first spin.
- **Wheel and snack sinks:** Basic 50 is 10 median plays, but 20 a day caps FF alone at 2.5 days to a Basic spin and 5 days to an Epic (100); no single game funds a wheel in a day. Snacks cost 5 to 12 tickets (`Snacks.luau`): one median run buys the cheapest, which is fine (snacks are for fun and the duplicate refunds are unchanged). The only new threshold is the combined ceiling crossing the Epic price (answer 1).
- **Per-profile table** (simulator; 7-day tickets a day, first Basic spin at):

| Profile | tickets/day before → after | Basic / Epic / Super Epic reached (min), before → after |
|---|---|---|
| New player, solo cabinets (FF not added, recommended) | 80.0 → 80.0 | 6 / 19 / 51 → same |
| New player, solo, FF added anyway (not recommended) | 80.0 → 93.0 | 6 / 19 / 51 → 5 / 14 / 47 |
| New player, mixed | 44.5 → 44.5 (49.5 if FF added second) | 14 / 34 / 89 → 14 / 33 / 88 |
| New player 0.6x, mixed | 29.5 → 29.5 | 19 / 45 / - → 19 / 46 / 127 |
| Casual 20 min | 38.5 → 38.5 | 28 / 52 / 129 → 31 / 52 / 129 if FF added |
| Arcade grinder 120 min | 90.0 → 110.0 (at the cap) | 10 / 120 / 253 → 10 / 34 / 247 |
| Arcade grinder, 2x boost | 90.0 → 110.0 (boost does not lift the cap) | 4 / 120 / 246 → 4 / 17 / 245 |

The grinder's Epic spin moving from minute 120 to 34 is the 110 versus 100 threshold above (day 1 now buys an Epic), not a rate change.

**Recommended `Config.Payouts.FizzFloat`:** `{ pointsPerTicket = 8, dailyCap = 20 }`. Keep both; I tried 5, 6 and 10:

| pointsPerTicket | 24 pts | 40 pts | 70 pts | 110 pts |
|---|---|---|---|---|
| 5 | 4 | 8 | 14 | 22 (one best run overfills the cap) |
| 6 | 4 | 6 | 11 | 18 |
| **8** | **3** | **5** | **8** | **13** |
| 10 | 2 | 4 | 7 | 11 |

At 5 or 6 Fizz Float would pay as much as Basket Toss at the median; at 10 a 9-year-old's weaker runs pay 2. Eight keeps the game below Basket Toss and Run and Escape and the same "up to 20 tickets a day" line players already know. Keep the 20 for consistency across cabinets.
Note for the designer: a run that lands only one 5-point plate pays 0 tickets (5 // 8). Two small plates (10) pay 1. A first-time player who "lands on a plate" can still see 0 tickets, so the results screen should say how many points to the next ticket (goal gradient, no new reward). This is a copy item, not a number change.

**Config and test changes the build must make (exact):**
1. `Config.Payouts.FizzFloat = { pointsPerTicket = 8, dailyCap = 20 }`; `TicketService.payFizzFloat` calls `payCapped(player, unitsOf(score, cfg.pointsPerTicket), "fizzFloat", cfg.dailyCap, "Fizz Float", "FizzFloat")`. `ProfileSchema.fizzFloat = { t = 0, earned = 0 }` (the type line, default and `GAME_TYPES` in `AnalyticsEvents.luau` so `play` and `PayoutLimited` accept the key).
2. `tests/lib/economy.luau`: `ASSUMPTIONS.FizzFloat = { minutes = 1, score = 40 }`; `capFor`: `FizzFloat` returns `P.FizzFloat.dailyCap`; `basePayout`: add `FizzFloat` to the `SnackDrop`/`BasketToss` branch (`math.floor(A.score * skill) // P.FizzFloat.pointsPerTicket`); `soloDailyCapTotal`: add `"FizzFloat"` to the list (total 110); new `Economy.fizzFloatMaxRun(Config)` = the sum of the best `Config.FizzFloat.Launches` entries of `PlateValues` plus `FullTableBonus`. Add `FizzFloat` to the mixes of `arcadeGrinder`, `arcadeGrinderQuests` and `arcadeGrinderBoosted` so the cap is exercised (day 1 becomes exactly 110). Do not add it to `newPlayerSolo` (see above) or to `casual` (its Basic spin would shift from 28 to 31 minutes for no gain).
3. `tests/specs/economy.spec.luau` must assert (all new, the ceiling is an explicit number):
   - `Economy.soloDailyCapTotal(Config) == 110`;
   - `Config.Payouts.FizzFloat.dailyCap == 20` and `pointsPerTicket == 8`;
   - `Economy.fizzFloatMaxRun(Config) == 110` and its tickets `110 // 8 == 13 < dailyCap` (a cap needs at least 2 plays);
   - grinder day 1 equals 110 and the boosted grinder is at most 110 (this exists as `<= capTotal`; add the equality for the unboosted grinder so the cap is proved to bite);
   - Fizz Float's median rate (`(score // ppt) / minutes`) is at most the average rate of the `FirstSteps.Games` mix, and its best-run rate is at most Basket Toss's median rate (13), so it cannot speed up a first spin or outpay the best cabinet;
   - `Config.FirstSteps.Games` does not contain `FizzFloat` (or the `newPlayerSolo` mix matches if Daniel chooses otherwise).
   - Four existing hard-coded totals change, because `capTotal` rises by 20 and they are derived from it: "a normal day tops out at 165" becomes 185, "a stamp-7 day tops out at 175" becomes 195, "a stamp-7 day with the weekly goal tops out at 205" becomes 225, "a week tops out at 1,195" becomes 1,335 (7 x 180 + 45 + 30). Update the labels and numbers together, otherwise the check fails with no hint why.
4. Do **not** change `ENFORCE_FAIR_FIRST` (already `true`).

### Answer 3: exploit and abuse paths
| Path | Result | Guard needed |
|---|---|---|
| Macro or auto-clicker | A perfect bot at 4 taps a second reaches 110 every run; macros above 7 taps a second gain nothing (Sim cap). Tickets bounded by the cap: at most 20 a day, in 2 plays. Boards are the real target, not tickets. | Tap cap lives in the Sim and the replay (already in the criteria). Add a mutation entry removing it. Boards: show top scores only (already in the spec); consider rejecting a board entry with a perfect run repeated within seconds, but that is a boards card, not economy. |
| Alt accounts | Each alt earns its own 20 plus 20 welcome grant; no ticket transfer exists in `src/server` (grep for trade or transfer: none), so alts feed only themselves. Adds 20 per alt per day. | None beyond the cap. Re-check if a ticket gift or trade is ever added. |
| Replaying a seed or recorded inputs | Tickets come only from the server's replay of server-issued `matchSeed` and the inputs. A recorded input list does not pay on a different seed. | Seed must be fresh per match and not derived from the user id or the day (copy the Run and Escape `SeedMix` use). Known residual: the seed reaches the client, so a solver can compute perfect inputs; bounded by 110 points and the cap. |
| Speeding up time or sending a finished run early | Server replays only up to real elapsed time, so a 55 s round cannot finish in 5 s. | Keep `elapsed + slack` replay (criteria "replays up to elapsed time"); L2 scenario with a run finished at 2 s must pay 0 for ticks that have not happened. |
| AFK seat that counts as a play | An idle round ends by itself and reports outcome "done". `QuestRules.counts` counts a "done" match of 15 seconds or more (`MinMatchSeconds` 15, `CountOutcomes` includes "done"), and `Config.Quests.Arcade` goals count any play of a listed game, and the daily gift needs one counted match. Adding Fizz Float to `Config.Quests.Arcade` lets an AFK player clear the arcade-plays goal and claim the gift with no input. Same exposure exists for Run and Escape today. Worth at most the quest ceiling (10 a day plus the gift), but it is a free faucet. | Report outcome `"done"` only when at least one accepted input event arrived (otherwise `"leave"`/no count); test it in the L2 scenario. |
| Cap window straddle | `takeCapped` opens a 24 h window at the first payout, so 20 just before and 20 just after the window start is possible. Same as every cabinet. | None. |
| Boost | `boosted()` runs before `takeCapped`, so a 2x boost cannot lift the cap. | The boosted grinder check with FF in the mix proves it. |
| Corrupt or missing `fizzFloat` field | `payCapped` recreates a non-table record; `takeCapped` restarts a window for a damaged one. | Add the field default so saves include it; no version bump needed (a defaulted field). |
| Client-sent score | Ignored; the payout takes the replayed score. | L2 scenario (already listed). |

### Findings (ranked)
1. **Major (needs Daniel's chat decision):** the own cap contradicts the shared-cap direction (design.md 2026-11-01, arcade-plan risk 7): ceiling 90 to 110. Impact is confined to players who fill several caps (catalog 80% at 222 to 182 days without quests). Conditions in answer 1.
2. **Major:** the four hard-coded ceiling totals in `economy.spec` (165, 175, 205, 1,195) will fail when the cap list gains 20; the new ceiling must be an explicit asserted number, not a side effect.
3. **Minor:** 110 crosses the Epic wheel price (100): one maxed day buys an Epic spin (about 46 minutes of full-cap play).
4. **Minor:** AFK rounds count as plays for quests and the gift unless "done" requires an accepted input.
5. **Minor:** a run with only a 5-point plate pays 0 tickets; the results screen needs a "points to the next ticket" line.
6. **Minor:** `FullTableBonus` semantics: confirm that the 110 maximum assumes one plate per launch (the plate values sum to 120).

### Ethics check
- No loss-framed pressure: pass. No grinding to exhaustion (the cap stays; "Daily Fizz Float limit reached (20 tickets a day)" note from `payCapped` shows; the results screen should state "you're done for today" plainly): pass.
- Purchases separate from play, no pay-to-win (Sim reads only seed and inputs; boost and cosmetics do not touch score): pass. No paid random items: pass.
- Social pressure positive (top scores only): pass. Works for a 9-year-old with no Robux (24-point run pays 3, a first Basic spin still comes from the mixed games at 14 minutes): pass.
- Fair-first: a new player's first spin (14 min mixed, 6 min solo) is unchanged if FF stays out of the first-step list: pass.

### Assumptions this rests on
| Assumption | Where | Replace with |
|---|---|---|
| Median run 40 points (the card's guess), good 70 | `ASSUMPTIONS.FizzFloat.score`; unmeasured | Analytics `play` event with the replayed score per run; read the median and the share of 0-score runs after the first week |
| 1 minute per play including sitting and results | `ASSUMPTIONS.FizzFloat.minutes` | Time from sit prompt to results, from the rehearsal or `play` timestamps |
| Share of plays that reach the cap | cap of 20 is hit by a median player in 4 plays | `PayoutLimited` with game key `FizzFloat`, reason `dailyCap`, plus tickets earned per player per day |
| Alt accounts and macro scores | not modelled | Board entries at exactly 110 repeated within seconds; accounts under a day old at the cap |
| Day-1 and later play mix | simulator mixes are hand-made | Per-player share of daily tickets by game (`play` key) |

### What to re-check after the build (feeds the acceptance criteria)
1. Re-run `lune run tests/run economy` with the new assertions; paste the printed ceilings (solo caps 110).
2. Replace the 40-point and 1-minute assumptions with the numbers from the `fizzfloat.spec` bot scores and a rehearsal timing; if the real median is 56 points or more (7 tickets a minute, above Run and Escape), raise `pointsPerTicket` to 10 and re-run.
3. L2 scenario: pay at the cap returns 0 with the limit note; cap record survives a damaged field; AFK run pays 0 and does not count for quests or the gift; a client-sent score is ignored; a run finished early pays only for elapsed ticks.
4. After one week live: the share of players at the cap and `PayoutLimited` count for `FizzFloat`; if over 50% of players who play it hit the cap, the cap is the story and the shared arcade cap (AR2, value 110) should be built next.
5. Confirm `HowToPlay` shows "1 ticket per 8 points, up to 20 tickets a day" derived from Config.

### Acceptance criteria for the pack ([economy])
- [ ] [economy] R-0027.1: `Config.Payouts.FizzFloat = { pointsPerTicket = 8, dailyCap = 20 }`, paid through `payCapped` with its own `fizzFloat` record; no other payout path.
- [ ] [economy] R-0027.1: `economy.spec` asserts the solo ceiling `soloDailyCapTotal == 110`, the maximum run 110 points (derived from `Config.FizzFloat`, 13 tickets, below the cap), and the four ceiling totals 185 / 195 / 225 / 1,335.
- [ ] [economy] R-0027.1: Fizz Float is in the grinder profiles and the grinder's day 1 equals 110 (the boosted grinder is at most 110); it is not in `Config.FirstSteps.Games`, so the new-player first Basic spin stays 14 min (mixed) and 6 min (solo).
- [ ] [economy] R-0027.1: Median-rate guard: Fizz Float's median tickets a minute is at most the hinted-games average, and its best-run rate is at most Basket Toss's median rate.
- [ ] [economy] R-0027.1: An idle (no accepted input) round pays 0 and does not count as a quest or gift play; seeds are server-issued per match; replay is limited to elapsed time.
- [ ] [economy] R-0027.1: Daniel agrees in chat to the ceiling 90 to 110 and to the AR2 value 110; recorded in the pack; `docs/design.md` solo ceiling line and `docs/arcade-plan.md` section 6 updated by the main session.
- [ ] [economy] R-0027.1: Post-build re-check with measured score and minutes (step 2 above) is attached to `docs/reviews/idea-robloxian-slingshot-economy.md`.
