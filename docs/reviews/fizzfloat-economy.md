## Economy report: Fizz Float payout (R-0027, FF-1), commit 510b6e5
Date 2026-11-15. Pack `docs/cards/idea-robloxian-slingshot.md`. Design-time review: `docs/reviews/idea-robloxian-slingshot-economy.md`. Trends brief current (review by 2026-12-31). Trends that changed what I checked: "model spending as weak" (the 22% ceiling rise is judged on free play only) and "a 10-minute day is the lower bound of a satisfied visit" (I checked how much of the 20-ticket cap a 10-minute visitor fills, see the table). Quality lessons applied: "Ask for approvals in the chat" (the D3 conflict below is Daniel's call, not mine); the visual-bar lessons do not touch this task. Nothing in `src/`, `tests/` or `Config.luau` was edited. The scratch scripts (score distribution, macro search, jitter sweep, sensitivity) live in the scratchpad, outside the repo.

**Verdict: approve with changes.** Meets fair-first targets: yes (first-session profiles are byte-identical before and after the commit). Safe against farming: yes for tickets (the cap and the server replay bound it), **no for the idea that a macro cannot match a skilled player**: one fixed, blind input script scores 110 on every seed (Major 1). Two Majors, five Minors, no Blocker.

### 1. Re-run of the economy spec (`lune run tests/run economy`: 334 checks pass; `fizzfloat` spec 324 and scenario 44 pass)
I also ran the spec on `HEAD~1` (a copy in the scratchpad) so before and after are from the same day. The numbers in the earlier review (14 / 19 min first spin and so on) were taken before other commits moved the baseline; the comparison below is the clean one.

| Pack number | Printed now | Asserted in a spec? |
|---|---|---|
| Solo ceiling 110 | "solo caps 110" | yes, `economy.spec` `t.equal("the solo caps add to 110", ...)` |
| Grinder day 1 = 110 | 110.0 | **no**, only `<= capTotal` (lines 120-121) |
| Boosted grinder at most 110 | 110.0 | yes, `<= capTotal` |
| Totals 185 / 195 / 225 / 1,335 | same | yes |
| Max run 110 points = 13 tickets, under the cap 20 | `Sim.MaxScore` 110 (derived from Config) | yes, in `fizzfloat.spec` (not in `economy.spec`) |
| Fizz Float not in `FirstSteps.Games` | not in the list | yes, `fizzfloat.spec` |
| Median-rate guard (median at most hinted average, best run at most Basket Toss median) | n/a | **no** |

| Profile | tickets/day before -> after | Basic / Epic / Super Epic reached (min), before -> after |
|---|---|---|
| New player, first session | 48.0 -> 48.0 | 13 / 30 / 87 -> same |
| New player, first session, quests and gift | 48.0 -> 48.0 | 7 / 19 / 59 -> same |
| New player 0.6x skill | 33.0 -> 33.0 | 16 / 40 / 118 -> same |
| New player 0.6x skill, quests and gift | 33.0 -> 33.0 | 13 / 26 / 72 -> same |
| New player, solo cabinets only (S1 hint) | 80.0 -> 80.0 | 6 / 19 / 51 -> same |
| Casual 20 min (with quests and gift) | 43.5 -> 43.5 | 27 / 46 / 111 (18 / 33 / 69) -> same |
| Board gamer, colluding pair, friend pair | unchanged | unchanged |
| Arcade grinder 120 min | 90.0 -> 110.0 | 10 / 120 / 253 -> 10 / 34 / 247 |
| Arcade grinder, 2x boost | 90.0 -> 110.0 | 4 / 120 / 246 -> 4 / 17 / 245 |
| Arcade grinder, quests and gift | 90.0 -> 110.0 | 9 / 38 / 244 -> 9 / 23 / 203 |

Catalog days (grinder row, 110 a day): 50% / 80% = 55 / 182 with no quests, 46 / 153 with quests and the gift; nobody finishes the catalog in 400 days. Matches the design-time prediction. The grinder's Epic spin moving from 120 to 34 minutes is the 110 versus 100 threshold (a maxed day buys one Epic), not a rate change.

### 2. Measured score distribution (200 seeds, the real `Sim`, server replay checked on every run)
Method: throwaway Lune script, `Sim.step` for the client run and `Sim.replay` for the server run (the two agreed on every run; every score was at most `Sim.MaxScore`). Skilled end: `tests/lib/fizzbot.luau`. The other models are mine, written to bracket human play (they are guesses, see section 8). Tickets are `points // 8`. Tickets a minute assume 1.0 minute a play. The measured round is 14 to 21 s of play plus the 4 s intro, so an engaged player's loop is nearer 40 s; 1.0 minute is the conservative figure. Lune's `Random` is not Roblox's, so a given seed's jitter differs in game, but the spread is the same.

| Player model | Mean pts | Median pts | Best pts | Mean tickets | Median tickets | Best tickets | Share of rounds that pay 0 tickets | Tickets a minute (1 min a play, mean) |
|---|---|---|---|---|---|---|---|---|
| Idle (no input) | 0 | 0 | 0 | 0 | 0 | 0 | 100% | 0 |
| Random bits every tick | 13.2 | 20 | 30 | 1.3 | 2 | 3 | 34% | 1.3 |
| Random bits, changed every 6-20 ticks | 0 | 0 | 0 | 0 | 0 | 0 | 100% | 0 |
| Macro: 15 taps a second all round, no steering | 8.3 | 0 | 20 | 0.8 | 0 | 2 | 58.5% | 0.8 |
| Macro: mash 15 a second, then hold, no steering | 10.0 | 10 | 10 | 1.0 | 1 | 1 | 0% (always plate 3 on launch 1) | 1.0 |
| Novice: 6 to 9 taps, hold the whole flight, never steer | 4.2 | 5 | 5 | 0 | 0 | 0 | 100% (5 points = 0 tickets) | 0 |
| Human, casual (low plates, taps +-3, 35% steering slips) | 10.0 | 5 | 70 | 0.8 | 0 | 8 | 52.5% | 0.8 |
| **Human, decent (any plate, taps +-2, 20% slips)** | **17.4** | **10** | 85 | 1.75 | **1** | 10 | 33% | **1.75** |
| Human, keen (aims 3 to 6, taps +-1, 10% slips) | 23.7 | 20 | 70 | 2.6 | 2 | 8 | 21% | 2.6 |
| Fair bot at plates 3, 4, 5 (4 taps a second, steers) | 70 | 70 | 70 | 8 | 8 | 8 | 0% | 8.0 |
| Best run, bot at 6, 5, 4 | 110 | 110 | 110 | 13 | 13 | 13 | 0% | 13.0 |

("Pays 0 tickets" counts runs under 8 points. The random-every-tick row is mostly a 15-taps-a-second masher with random steering.)

Compared with the earlier report (tickets a minute): Snake 3.0, Snack Drop 6.4, Run and Escape about 8.5, Basket Toss 13.0. Every human-like model (0.8 to 2.6) sits **below Snake**; only the bot and the learned script reach the top of the range, and the best run equals Basket Toss's median. Fizz Float does not outpay any cabinet at any measured skill.

Time to the 20-ticket cap: decent median 20 plays (about 20 minutes); keen 10 plays; fair bot 3 plays; best run 2 plays (about 1 to 2 minutes). A 10-minute visitor who plays only Fizz Float fills 10% to 50% of its cap.

**Does the pack's rule fire (median 56 points or more, raise `pointsPerTicket` to 10)? No.** The player I call the median player is "Human, decent": someone who understands the game, lands one or two plates a run, and sometimes misses; median 10 points (1 ticket), mean 17. The bracket is 5 (casual) to 20 (keen). The rule fires only at bot level: 56 or more is the fair bot on plates 3, 4, 5, and it is reached on 9% of keen runs, 2.5% of decent runs and 0.5% of casual runs. The pack's own guess of 40 is two to eight times what these models give. Caveat that matters: my human models do not use the dotted arc preview (`Sim.preview`), so real players may land more than they do. A real median is unknown until analytics report it.

Why the rule would be a weak lever even if it fired: at 10 points a ticket the best run pays 11 instead of 13, still 2 plays to the cap; a median 10-point run still pays 1; only the 70-point player loses 1 ticket (8 -> 7). The ceiling does not move because the cap (20) decides it. Changing `pointsPerTicket` also needs the `replaycontract` hash of `Config.Payouts.FizzFloat` refreshed.

### 3. Traps
| Trap | Result |
|---|---|
| Max run 110 points = 13 tickets, under the cap of 20 | **Pass.** `Sim.MaxScore` is derived from `Config.FizzFloat` (50 + 30 + 20 + 10); random-input test never exceeds it; every one of my 2,800 model runs was at most 110; the scenario's second perfect run pays the 7 the cap leaves, with the limit note. |
| Idle round pays 0 | **Pass.** `unitsOf(0) = 0`, `payCapped` returns 0 for a base of 0, the server marks `idle = #self.inputs == 0`, outcome "idle", which `QuestRules.counts` ignores (scenario passes). Residual (Minor 3): one accepted input is enough to make a round non-idle. |
| A macro never beats the fair bot | **Half.** A blind mash (with or without hold) scores 0 to 20, never near 70. But a fixed open-loop script (no vision, no reading of the seed) scores **110 on 200 of 200 fresh seeds** and a script recorded on one seed scores 84 to 93 on average on the others. See Major 1. |
| Boost doubling stays inside the cap | **Pass.** `payCapped` doubles first (`boosted`), then `takeCapped(rec, now, wanted, cap)` clamps at 20: a boosted best run asks for 26, pays 20 and shows the limit note. The boosted grinder prints 110. |
| Anything else lifting a payout above the ceiling | **Pass.** The server pays for its own replay of the server-issued seed; only `{ tick, bits }` is read; bits 0 to 7, whole ticks, in order, at most 1 s ahead, at most 600 events; replay stops at server elapsed time plus 0.5 s; the tap cap (7 a second) lives in the Sim and my 15-tap macros were capped; plates pay once; a client score is ignored (scenario). Alts only feed themselves (no transfer exists). |

### 4. Findings (ranked)
1. **Major: the game is solved by one blind script.** The plate jitter is +-6 px (`Config.FizzFloat.JitterPlate = 6`, whole art pixels) and a plate's landing width is 36 px (`PlateHalf` 18), so the world is practically the same on every seed. Greedy search over (taps, hold ticks, steer) per launch finds a three-launch script (12 taps, hold 108 ticks, steer right; 11 taps, hold 90, steer right; 8 taps, hold 90, steer right) that scores 110 on 200 of 200 fresh seeds. A recording of one bot run replays at a mean of 84.3, 83.7, 92.5 and 89.4 on the other seeds (recorded on seeds 1, 2, 3, 7). Consequences: (a) money is bounded: 13 tickets a run means the 20 cap in 2 plays, about a minute, the same cap every cabinet has, so no farm beyond the ceiling; (b) a macro or a shared video script reaches the board's top score of 110 repeatedly, and the live median will drift toward 56 and above as the script spreads, which makes the pack's rule fire later on a number that has nothing to do with fairness; (c) the design-time promise "a recorded input list does not pay on a different seed" is false at this jitter.
   Fix (tested): `Config.FizzFloat.JitterPlate = 18`, `JitterPad = 21`. Result: a recorded script's mean falls from 92.6 to 15.1 (share at 56 or more from 100% to 14%); the bot still scores 110, 70 and 30 on plates 6-5-4, 3-4-5 and 1-2-3; human-model medians are unchanged (keen 20, decent 10, casual 5, means 23.1 / 16.5 / 11.2). JitterPlate 12 is not enough (script mean 42.6, 43% at 56 or more). Side effects the owner must check: the closest plate gap shrinks from 36 px to 12 px (plates 4, 5, 6 are on different shelves, so they stack in x rather than collide, but the UI reviewer must look); a Config.FizzFloat edit needs the `replaycontract` hashes refreshed; the 200-seed "every plate reachable" test in `fizzfloat.spec` must be re-run (my bot runs reached every target on 100 seeds at 18).
2. **Major (a decision, not a code fault): the build contradicts D3 and `docs/design.md`.** Line 78 of `docs/design.md` and Daniel's chat decision of 2026-11-13 say Fizz Float "ships with scores and boards only; its ticket payout joins the progression system (R-0048)". The build pays tickets on its own record (8 points a ticket, 20 a day), because the build task said to use the pack's numbers. That raises the solo ceiling 90 to 110 (+22%). The pack's own criterion "Daniel agrees in chat to the ceiling 90 to 110 and to the AR2 value" is not recorded as done. See section 6.
3. **Minor: three acceptance assertions are missing from `economy.spec`.** Grinder day 1 equal to the ceiling (it prints 110 but only `<= capTotal` is asserted, so the cap is not proved to bite), the median-rate guard, and the best-run-rate guard. Exact lines in section 5. Note the first is pinned to the score guess (it fails below about 20 points; at 10 the grinder is 104).
4. **Minor: the model's guess (`ASSUMPTIONS.FizzFloat.score = 40`) is two to eight times the measured human range (5 to 20).** Sensitivity (grinder, tickets a day and first Epic): score 5 gives 90 and 121 min; 10 gives 104 and 86 min; 20 gives 110 and 60 min; 40 gives 110 and 34 min; 70 gives 110 and 26 min. First-session and casual profiles do not move at any score because Fizz Float is in none of their mixes. So the guess flatters only the grinder's Epic timing, which is a convenience number, and there is no fair-first effect. Keep 40 only as "a grinder who has learned the shots" and do not add Fizz Float to a casual or new-player mix with it; if one is added, use 10.
5. **Minor: a first-time player will often see 0 tickets.** A 5-point plate pays 0 (5 // 8). My novice model (6 to 9 taps, hold, no steering) lands the same 5-point plate and the repeat shots pay nothing, because a plate pays once a run: 0 tickets in every novice run; the "mash then hold" child gets exactly 10 points (1 ticket) on every seed. The results message (`StationService.luau`, Fizz Float branch) shows score and plates but no "points to the next ticket" line, which the design-time review asked for. Not fixable by a number: paying a 5-point plate needs `pointsPerTicket` 5, which makes the best run 22 tickets, over the cap. Fair-first is protected because Fizz Float is not a first step (the 13 / 6 minute first spins do not use it). Fix is copy: add "3 more points for a ticket" (value `pointsPerTicket - score % pointsPerTicket`, from Config).
6. **Minor: an AFK player who taps once is a counted play.** `idle = #self.inputs == 0`; a single accepted event makes the round "done", and a "done" round of 15 seconds or more counts for the arcade-plays goal and the daily gift. Bounded by `Config.Quests.DailyCeiling` (10) and the gift; the same exposure exists on the other solo cabinets. No change recommended; if wanted, count a play only when the replay has at least one counted tap (`result.taps > 0`) - a forged single event still passes, so this is a nicety.
7. **Minor: `HowToPlay.luau` line 227 reads `P.FizzFloat.dailyCap`.** When the shared pool lands and the key is deleted, that line errors. Not in the build note's "everything else is unchanged" list.

### 5. Recommended changes (file, key, value)
| # | File | Change | Evidence |
|---|---|---|---|
| 1 | `src/shared/Config.luau`, `Config.FizzFloat` | `JitterPlate = 18` (was 6), `JitterPad = 21` (was 9). Then refresh the `replaycontract` hashes and re-run `lune run tests/run fizzfloat`. | recorded script 92.6 -> 15.1 mean; bot unchanged at 110 / 70 / 30 |
| 2 | `tests/specs/economy.spec.luau` | add `t.equal("the grinder reaches the solo ceiling on day 1", results.arcadeGrinder.perDay[1], capTotal)` | proves the cap bites (needs score at least 20) |
| 3 | `tests/specs/economy.spec.luau` | add: Fizz Float's median rate `(ASSUMPTIONS.FizzFloat.score // Config.Payouts.FizzFloat.pointsPerTicket) / ASSUMPTIONS.FizzFloat.minutes` is at most the average rate of the `Config.FirstSteps.Games` mix (5.0 against about 6.9 today); and `(Sim.MaxScore // pointsPerTicket) / minutes` (13) is at most Basket Toss's median rate (13) | acceptance criterion not yet implemented |
| 4 | `src/server/StationService.luau`, Fizz Float message | add a "N more points for a ticket" line, `N = Config.Payouts.FizzFloat.pointsPerTicket - score % pointsPerTicket`, shown when the round paid 0 or when below the cap | Minor 5 |
| 5 | `Config.Payouts.FizzFloat` | keep `pointsPerTicket = 8`, `dailyCap = 20`. Do not change to 10: the rule does not fire. | section 2 |
| 6 | `tests/lib/economy.luau` | keep `FizzFloat = { minutes = 1, score = 40 }` for the grinder, add a comment that measured non-grinder play is 5 to 20 points | Minor 4 |

### 6. D3 tension: own cap 20 now (verdict: acceptable for a time-boxed step, but it needs Daniel's yes in chat before release)
Harm test, free play only: the own cap touches only players who already fill several caps (the grinder, 110 a day, about 46 minutes across six cabinets). Casual (43.5 a day) and every new-player profile never reach a cap, so the target ladder is unchanged. With the measured scores a typical player earns 1 to 3 tickets a minute from Fizz Float, so for the typical player the own cap is never reached; it only bites players who have learned the script. The cost is the +20 for the full-cap player (catalog 80% at 182 days against 222). I judge that acceptable and not harmful; it is Minor on the economy. It is **not** my call, because it reverses a decision Daniel made in chat (D3, 2026-11-13) and a line in `docs/design.md`. Options to put to Daniel in chat, recommendation first:
- **(a) Keep the own cap for now** (recommended on the numbers): tickets ship, ceiling 110, one-line revert later.
- (b) Scores and boards only, as D3 says: set `pointsPerTicket` above 110 or make `payFizzFloat` return `{ tickets = 0 }`; totals go back to 90 / 165 / 175 / 205 / 1,195 (the spec and the pack's criteria need the numbers swapped back, and the `replaycontract` hash if the config key changes).
- (c) Do not ship the game until the pool exists.

**What exactly must change when the shared pool (R-0048, P2) arrives:**
1. Delete `Config.Payouts.FizzFloat.dailyCap` and `ProfileSchema.fizzFloat` (type line and default); keep `pointsPerTicket = 8`.
2. `TicketService.payFizzFloat`: pay through the pool instead of `payCapped(... "fizzFloat", cfg.dailyCap ...)`.
3. Pool value: **110 if the own cap has shipped to players** (taking 20 a day away from full-cap players after they have had it reads as a nerf), **90 if it never shipped** (design.md 2026-11-01: more games add variety, not income). Edit `docs/arcade-plan.md` section 6 to match.
4. `src/client/HowToPlay.luau` line 227: stop reading `P.FizzFloat.dailyCap`; show the pool figure.
5. `tests/lib/economy.luau` (`capFor`, `soloDailyCapTotal`), `tests/specs/economy.spec.luau` ("the solo caps add to 110", "FizzFloat daily cap is 20", the four totals 185 / 195 / 225 / 1,335 follow the pool value), `tests/scenarios/fizzfloat.scenario.luau` ("the second perfect run pays the 7 the cap leaves, on its own record"), the mutation `fizz-shares-basket-cap`, `fizzfloat.spec` line 61, and the `replaycontract` hash for `Config.Payouts.FizzFloat`.
6. Keep the `PayoutLimited` analytics key `FizzFloat` so before and after can be compared.

### 7. Ethics check
| Line | Result |
|---|---|
| No loss-framed pressure | Pass: no timers, streaks or expiring tickets in this change. |
| No grinding to exhaustion | Pass: cap 20 a day with the "Daily Fizz Float limit reached" note; a median player takes 20 plays to reach it, a learned script 2. The results screen should say "done for today" plainly at the cap (copy item). |
| Purchases separate from play | Pass: no purchase surface added. |
| No pay-to-win | Pass: the Sim reads only seed and inputs; the boost doubles tickets inside the cap and never touches a score. |
| Paid random items | Not touched. |
| Social pressure positive | Pass: top scores only. Caveat: Major 1 lets a script own the board's top rows, which hurts the honest players the board is for. |
| Works for a 9-year-old with no Robux | Pass with a note: the first spin does not depend on Fizz Float (not a first step; 13 / 6 minutes unchanged), and a child who mashes gets 1 ticket a round, but a novice gets 0 tickets for a run (Minor 5), so add the "points to the next ticket" line. |

### 8. Assumptions this rests on, and how to measure them
| Assumption | Where | Replace with |
|---|---|---|
| The five human-like models bracket real play (median 5 to 20 points) | my scratch models | `play` analytics event with the replayed score per run: median, share of 0-ticket rounds, share at 56 or more, share at 80 or more (script signature), after week 1 |
| 1.0 minute a play (measured round 14 to 21 s plus 4 s intro plus results and walking) | `ASSUMPTIONS.FizzFloat.minutes` | sit prompt to results timestamps, per player, from `MatchFinished` (its `seconds` field) |
| Nobody uses the arc preview in my models | models | compare the median of players who steer to the preview with the models |
| Script adoption | not modelled | board entries at exactly 110 repeated within a minute; accounts at the cap in 2 plays; `PayoutLimited` count for `FizzFloat` |
| Alt accounts | not modelled | accounts under a day old at the cap |
| Grinder mixes are hand-made | `Economy.PROFILES` | per-player share of daily tickets by game (`play` key) |

If, after one week live, more than 20% of rounds score 80 or more, the answer is more world variance (jitter), not a change to `pointsPerTicket`; if more than half of the players who play it reach the cap, build the shared pool next.

### Once the fair-first rebalance lands
`ENFORCE_FAIR_FIRST` is already `true` in `tests/specs/economy.spec.luau`; nothing to change.
