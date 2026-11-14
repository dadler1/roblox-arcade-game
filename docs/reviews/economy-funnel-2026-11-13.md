## Economy report: where players stall today (funnel model)
Date 2026-11-13. Analyst: economy-analyst. Trends brief current (review by 2026-12-31, not passed). Nothing in `src/`, `tests/` or `Config.luau` was edited. The numbers come from `lune run tests/run economy` (287 checks pass) and a scratch model kept outside the repo (scratchpad, not committed). The scratch model reproduces the repo simulator exactly for the casual, board gamer and arcade grinder days (38.5, 34.5, 90.0 tickets), then adds per-minute cap timing, a "smart" player who skips capped games, Fizz Float and rides.

These are model outputs, not telemetry. Every play length, win rate and score is a guess from `Economy.ASSUMPTIONS` (last section).

Trends that changed what I checked: "model spending as weak" (section 4 asks who would ever feel the need, not how many would buy); "count return days over 28 days" (section 6, table H); "use a 10-minute day as the lower bound of a satisfied visit" (section 1). Quality lessons applied: "Ask for approvals in the chat" (every option that is Daniel's call is listed at the end, none is decided here); the visual-quality rows do not apply to this task.

**Verdict.** Meets fair-first targets: yes, with one footnote (the 0.6x-skill newcomer needs 22 minutes in one sitting without quests, see 1). Safe against farming: yes (ceilings unchanged: solo 90, versus 60, pair 120, hub 60). The free path is not too slow anywhere on day 1 or day 2. It is thin in three places: the social games pay 6 to 12 times less per minute than the solo cabinets, free play stops paying after 36 to 85 minutes for heavy players, and there is no way to aim at one specific item.

### Rules and numbers read from Config
- Wheels: Basic 50 (odds Common 70, Rare 25, Epic 4.5, Legendary 0.5), Epic 100 (40/40/17/3), Super Epic 250 (10/40/38/12). Duplicate refunds 5/15/40/100. Catalog 150 items (60 Common, 45 Rare, 30 Epic, 15 Legendary; counted in `Catalog.luau`). No pity rule exists.
- Seasonal wheel: `Config.Season` has odds (40/35/20/5) and **no cost key** and `ShopService` has no seasonal path. Design.md says "paid in tickets (`Config.Season.cost`)". So today there is no seasonal price to measure (finding 4).
- Caps: Snake 20, Snack Drop 20, Basket Toss 20, Run and Escape 20, Mountain Racers practice 10 (solo 90); `VersusDailyCap` 60 (board games, races, Brick Buddies). Quests 10 a day plus 30 a week; gift 5 per stamp, 15 on stamp 7 (avg 6.4 a day). Worst day 175 (90 + 60 + 10 + 15).
- Aura (its own ledger, not tickets): battle cap 100 a day, tournament part 60, passive cap 100 a day. Win 10, loss 2, repeat factors 1, 0.5, 0 per opponent. Passive per 30 s tick: 0.2 + pet + hat + back.
- Products: 100 tickets for 50 R$, 300 for 150 R$ (0.5 R$ per ticket). A Basic spin is 25 R$, an Epic 50 R$, a Super Epic 125 R$.

### 1. Time to the first Basic spin (play minutes; the model assumes a partner is always free)
| Player | First Basic | Epic wheel | Super Epic | Notes |
|---|---|---|---|---|
| New, solo-cabinet hint path (S1) | 5.7 | 19.0 | 50.9 | 80 tickets on day 1 (89% of the solo cap 90) |
| New, mixed games | 14.2 | 34.3 | 89.2 | 13.0 / 25.1 / 59.6 with quests and the gift |
| New at 0.6x skill, mixed | 19.1 in the spec, **22.1 in one sitting** | 45.4 | not in 7 days | day 1 ends at 49.5 of 50 tickets; the spec counts play minutes across the day boundary, so the 20-minute target passes on the first play of day 2 |
| New at 0.6x skill with quests and the gift | 13.0 | 30.3 | 77.8 | the live quest and gift income closes the gap |
| 10-minute visit, casual mix | not reached (about 10 tickets) | | | the 10-minute visitor sees about a fifth of a spin from board games first; from solo cabinets they reach 50 tickets at minute 10 |

First-session margin: with a 20-minute first session the mixed newcomer has 5.8 spare minutes, the solo-hint newcomer 14.3, the slow newcomer with quests 7, the slow newcomer without quests none.

### 2. Tickets a day and days to each goal
Daily play numbers are the "smart" player (skips games whose cap is full). Income "with quests and gift" adds 10 + 30/7 + 45/7 = 20.7 a day for someone who plays every day (quests need 8 minutes of play; the weekly goal needs 3 days a week).

| Profile (minutes a day) | Tickets a day, play only | With quests and gift | Days to Basic 50 / Epic 100 / Super 250 (play only) | Same, with quests and gift |
|---|---|---|---|---|
| Board gamer (45) | 34.5 | 55.2 | 1.4 / 2.9 / 7.2 | 0.9 / 1.8 / 4.5 |
| Casual (20) | 38.5 | 59.2 | 1.3 / 2.6 / 6.5 | 0.8 / 1.7 / 4.2 |
| Regular (45, 4 solo + 4 social games) | 94.5 | 115.2 | 0.5 / 1.1 / 2.6 | 0.4 / 0.9 / 2.2 |
| Heavy solo grinder (120) | 90.0 | 110.7 | 0.6 / 1.1 / 2.8 | 0.5 / 0.9 / 2.3 |
| Heavy, all games (120, no practice cabinet) | 140.0 | 160.7 | 0.4 / 0.7 / 1.8 | 0.3 / 0.6 / 1.6 |

Seasonal wheel: no price exists. At a price P, days = P / daily income. Value parity with the Epic wheel (500 tickets per Epic-or-better) is about 125 to 150 tickets; at 150 a casual player needs 2.5 days with quests and gift, a heavy player 0.9.

**Rare and Epic cosmetics at the published odds** (expected values, duplicate refunds ignored, so the real figure is a little lower):

| Goal | Cheapest route | Expected tickets | Casual days (59.2/day) | Regular (115.2) | Heavy all games (160.7) |
|---|---|---|---|---|---|
| First Rare or better | Epic wheel 60%, 1.7 spins | 167 | 2.8 | 1.4 | 1.0 |
| First Epic or better, 50% chance | one Super Epic spin | 250 | 4.2 | 2.2 | 1.6 |
| First Epic or better, expected | Epic or Super wheel | 500 | 8.4 | 4.3 | 3.1 |
| First Epic or better, 90% chance | 4 Super Epic spins | 1,000 | 16.9 | 8.7 | 6.2 |
| First Legendary, expected | Super Epic (12%) | 2,083 | 35 | 18 | 13 |
| **One named** Common / Rare / Epic / Legendary | best wheel for that rarity | 4,286 / 11,200 / 17,600 / 31,250 | 72 / 190 / 298 / 528 | 37 / 98 / 153 / 271 | 27 / 70 / 110 / 194 |

The Basic wheel is the worst value per ticket: Epic or better costs 1,000 tickets on Basic against 500 on Epic and Super Epic; a Legendary costs 10,000 on Basic, 3,333 on Epic, 2,083 on Super. Rare-or-better is equal on Basic and Epic (167).

Catalog pace (150 items, best-value wheel, expected values; from `Economy.catalogPace`):

| Profile | 25% | 50% | 80% | 95% | 100% |
|---|---|---|---|---|---|
| Casual, play only / with quests and gift | 59 / 39 days | 155 / 101 | 519 / 337 | 1,311 / 853 | 3,161 / 2,055 |
| Regular | 25 / 20 | 64 / 52 | 212 / 174 | 534 / 438 | 1,288 / 1,057 |
| Heavy solo grinder (90) | 26 / 21 | 67 / 54 | 222 / 181 | 561 / 456 | 1,352 / 1,100 |
| Heavy all games (150) | 16 / 14 | 40 / 35 | 134 / 117 | 337 / 296 | 812 / 713 |

### 3. Which caps bite, and when free play stops paying
Tickets per minute by game (average player): Basket Toss 13.0, Run and Escape 8.5, Snack Drop 6.4, Fizz Float 5.0 (proposed), Snake 3.0, Mountain Racers race 1.8, Four in a Row 1.1, Spell Volley 1.0, Brick Buddies 1.0, Mancala 0.7, Checkers 0.6, practice 0.5. Playing a game alone, its cap is reached after: Basket Toss 2 min, Run and Escape 3 min, Snack Drop 4 min, Snake 8 min, practice 19 min.

| Profile | Caps reached, minute of the visit | Free play stops paying (every game in the mix capped) | Share of the session after that |
|---|---|---|---|
| Casual 20 min | none | never | 0% |
| Board gamer 45 min | none (0.77 tickets a minute; the 60 versus cap would take 78 minutes of pure board games) | never | 0% |
| Regular 45 min | Basket Toss 30, Run and Escape 38 | never inside 45 min | 0% |
| Heavy, all games, 120 min | Basket Toss 37, Run and Escape 45, Snack Drop 72, versus 83, Snake 85 | minute 85 (140 tickets) | **29%** of 120 min; 53% of a 180 min session |
| Heavy solo grinder, 120 min | Basket Toss 9, Run and Escape 10, Snack Drop 16, Snake 22, practice 36 | minute 36 (90 tickets) | **70%** of 120 min |
| Same heavy players who keep rotating through capped games | first 0-ticket play at minute 65 (all games) and 15 (solo) | | 28% and 70% of the minutes are plays that pay 0 |

- The daily total passes 50 tickets at minute 10 for a solo grinder and minute 21 for a heavy all-games player: the first spin per session is cheap, then income flattens.
- The versus cap 60 is reached by honest play only after about 83 minutes of a mixed heavy day; a pair farming two quick games earns 33.8 an hour. Collusion is held at 120 a pair, 60 for a hub (unchanged).
- Aura (not tickets): 100 a day from battles is 17 battles against varied opponents (assuming 2 minutes each, about 33 minutes) and only 9 aura a day against one friend (1 + 0.5 + 0 battles' worth). Passive aura reaches its 100 cap in 45 minutes with a Legendary pet, hat and back, 100 minutes with Commons, 250 minutes with nothing, and it accrues while standing still or seated. At the 200 a day ceiling the title ladder is 500 in 2.5 days, 10,000 in 50, 100,000 in 500. This is the only long free goal that is not tickets.
- Daily gift (15 at most) and quests (10 a day, 30 a week) sit outside every cap.

### 4. What a Robux pack is worth, and who would feel the need
| Profile | 100 tickets (50 R$) | 300 tickets (150 R$) | A Super Epic (250 tickets, 125 R$) |
|---|---|---|---|
| Casual | 1.7 days with quests and gift (2.6 play only), about 52 minutes of play | 5.1 days (7.8 play only) | 4.2 days |
| Board gamer | 1.8 days (2.9) | 5.4 (8.7) | 4.5 |
| Regular | 0.9 days (1.1) | 2.6 (3.2) | 2.2 |
| Heavy solo grinder | 0.9 days (1.1) | 2.7 (3.3) | 2.3 |
| Heavy all games | 0.6 days | 1.9 days | 1.6 |

- Nobody feels a need. The slowest profile reaches a Basic spin every 0.9 to 1.4 days, and the largest pack is 1.8 to 5.4 days of free play. `docs/design.md` still says "the largest single purchase is about 10 to 12 days of casual play": that is out of date, it is now 5.1 to 7.8.
- The people who might buy are (a) a newcomer just after the first spin who wants another one now (2 Basic spins for 50 R$) and (b) someone chasing a named item or a Super Epic. For (b) the numbers are large: one named Epic is about 17,600 tickets (8,800 R$) at the published odds, which is why a free way to aim at an item matters more than a pack.
- Completing the catalog costs roughly 6,000 tickets for 50%, 20,100 for 80% and 121,800 for 100% at 150 tickets a day flat (3,000 / 10,050 / 60,900 R$ if bought, never needed). The fair-first rules (flat rate, no decoy, no whale tier) already hold; I found no decoy in the pack sizes. The pack sizes are whole Basic spins, which points buyers at the worst-value wheel; 100 tickets is also exactly one Epic spin.

### 5. Bumper cars, ball pit and Fizz Float
**Bumper cars (R-0044) and ball pit (R-0045): no tickets, no caps, no quest or gift credit.** They change session length and time pressure, not income.
- A visit with a fixed time budget loses what the rider does not play. A casual 20-minute visit earns about 2.0 tickets a minute: 5 minutes on a ride costs about 10 tickets (38.5 to about 28.5, minus 26%); a Basic spin moves from every 0.84 days to about 1.0 (with quests and gift), or 1.3 to 1.75 days play only. 10 minutes on a ride costs about half.
- First session: a ride detour of up to 5.8 minutes keeps a mixed newcomer's first spin inside 20 minutes, 14.3 minutes for the solo-hint newcomer, 7 minutes for the slow newcomer with quests; the slow newcomer without quests has no spare time.
- Caps: rides cannot hit or move any cap. They are the first thing that fills the post-cap hole: a solo grinder has 84 spare minutes of a 2-hour session after minute 36, a heavy all-games player 35.
- A ride that holds a player 10 extra minutes is a good outcome for session length; the cost is a spin one visit later. Watch `matches per day` of riders against non-riders (both packs already list this).
- Ethics: pass (no reward, no loss framing, no purchase surface). Passive aura still accrues while seated, as for any idle player (see weakness 8).

**Fizz Float (R-0027, own cap 20, `pointsPerTicket = 8`, 1 minute a play, median 40 points = 5 tickets a play, as in `docs/reviews/idea-robloxian-slingshot-economy.md`).** Re-run on this model:
| Profile | Tickets a day before to after | Free play stops paying |
|---|---|---|
| Heavy solo grinder | 90 to 110 | minute 36 to 40 (Fizz Float's own cap at minute 26 of that mix) |
| Heavy all games | 140 to 160 | minute 85 to 89 |
| Regular | 94.5 to 101 | still never (the cap is not reached) |
| Casual | unchanged by design (do not add it to the casual mix) | none |
Fizz Float adds 4 minutes of paying play and 20 tickets (+22% of the solo ceiling) to players who already fill several caps; it makes a maxed solo day 110, above the Epic wheel price of 100. It does not change any new-player path if kept out of `FirstSteps.Games`. It confirms the pattern: more solo cabinets push the wall from minute 36 to 40, not to a different place.

### 6. Weaknesses, ranked
1. **Major: the social games pay the least.** Board games and races pay 0.6 to 1.8 tickets a minute against 3 to 13 for solo cabinets (6 to 12 times less). A newcomer on the hinted solo path earns 80 tickets on day 1, then a casual in the mixed games earns 38.5: the first impression sets a 4-tickets-a-minute expectation that the hangout's own games do not meet. A board-games-only player needs 69 play minutes for the first Basic spin. This works against "play and chill with friends". Tested change, inside the existing rules (scratch Config, not applied): board wins Checkers 10, Mancala 10, Four in a Row 13, Spell Volley 9 (about +45%), draws and the versus cap 60 unchanged.
   | Profile | Before | After |
   |---|---|---|
   | Board gamer (45 min) | 34.5 a day, Basic at 69 min, Super never in 7 days | 49.5, Basic at 50, Super at 229 |
   | Casual | 38.5, Basic 28.2 | 43.5, Basic 27.2 |
   | Two friends, 60 min | 33.8 | 49.5 (still under 60) |
   | New mixed / 0.6x | 14.2 / 19.1 | 13.0 / 16.1 |
   | Colluding pair ceiling | 120 | 120 (cap holds), hub 60 |
   Solo-hint newcomer and the solo ceiling 90 do not move. The `economy.spec` checks were not run on this scratch copy.
2. **Major: free play stops paying quickly for solo players.** Solo-only: minute 36, 70% of a two-hour session pays 0 (or is spent in plays that pay 0). All games: minute 85. This is the design (arcade-plan: variety, not income) and it is an honest "done for today" moment; the weakness is that there is nothing to do next. Fill the time with things that are not tickets (rides, aura battles and tournaments, a visible collection goal), not with a higher cap.
3. **Major: no way to aim at an item.** A named Epic costs about 17,600 tickets (110 to 300 days), a named Rare 11,200, even a named Common 4,286. The catalog has 150 items and every route is random. The free path to a first Epic is fast (500 tickets, 3 to 8 days); the wish for "that hat" is not served. `docs/design.md` already allows direct fixed-price cosmetics ("Money: direct fixed-price cosmetics are allowed alongside ticket packs and the wheels"). A ticket-priced pick-your-own shop would be inside the rules and would give goal-gradient progress without randomness; price each rarity at a fraction of the expected cost (for example a Rare in the low hundreds of tickets so it is a 2 to 5 day casual goal, an Epic in the low thousands as a month-long goal). Not priced here: it is Daniel's call, and a ticket sink needs its own run.
4. **Major: the seasonal wheel has no price and no UI path.** `Config.Season` has no `cost`; design.md calls it a ticket wheel. The one planned mid-term goal is therefore missing. A price near 125 to 150 keeps it level with the Epic wheel's value (Epic or better 25% a spin, Legendary 5%). Decision for Daniel.
5. **Minor: the wheel ladder is a quiet nudge.** Basic is half the value of Epic and Super Epic for an Epic or better and a fifth for Legendary; the pack sizes are whole Basic spins. Not a decoy, and the odds are shown; showing "Epic or better: 1 in 20, 1 in 5, 1 in 2" plainly, per wheel, makes the choice informed.
6. **Minor: the 0.6x newcomer passes its first-spin target only across the day boundary** (22 minutes in one sitting, 19.1 in the spec). With quests and gift it is 13. Keep the quest and gift timing from the first visit (the first counted match must reach the gift, as the spec expects).
7. **Minor: the return pull is modest and healthy.** For a daily casual, quests plus gift are 35% of 28-day income; at 3 days a week, 40% (772 tickets, 15 Basic spins); at 1 day a week 214 tickets (4.3 Basic spins). Nothing resets or expires. There is no near goal between days 8 and 28 except the next spin; a visible collection counter (25% of the catalog is day 39 for a casual) would be that goal.
8. **Minor: standing still is paid in aura.** The passive ledger pays 100 a day to a Legendary-geared player in 45 idle minutes, in the lobby, seated, or in a ride. No tickets are involved, so no farming risk, but "time in game" will overstate real play; measure input events, not session minutes.
9. **Too fast?** Nothing breaks fairness: the solo path puts an Epic wheel spin on day 1 (minute 19) and a Super Epic at minute 51; a heavy player is at 50% of the catalog in about 35 to 54 days and 80% in 117 to 181 days; the last 20% is a 600 to 1,000 day duplicate grind. That tail is the one place progression runs out for heavy players.

### Options for Daniel (nothing is applied)
Inside the current rules (a number or content choice, no rule loosened):
- A. Raise board-game wins about 45% as tested above (weakness 1).
- B. Add a ticket-priced pick-your-own cosmetic shop (weakness 3); needs its own economy run.
- C. Price the seasonal wheel, 125 to 150 (weakness 4).
- D. Make the daily "you're done" moment point at free fun (rides, aura battles, collection progress) rather than at more tickets.
- E. Update design.md: the pack-size sentence (5.1 to 7.8 days, not 10 to 12), and record the solo ceiling when Fizz Float is approved.

Rule change for Daniel (would loosen or add a rule, not recommended without his yes):
- F. A published pity rule (for example a Rare or better guaranteed within 6 Basic spins moves the expected spins to a Rare from 3.33 to 2.94 and caps the unlucky streak: 0.7^6 = 12% of players would otherwise miss it). Needs the odds list to show it.
- G. Any ticket income from rides, tournaments or aura. Not recommended: it would break "no tickets from exploring or play attractions" and the ceiling.
- H. A solo ceiling above 110 (the shared arcade cap) or a versus cap above 60.

### Ethics check
- No loss-framed pressure: pass. Everything above is a pull toward fun or progress; nothing expires, nothing resets.
- Clear "done for today": pass today (the cap note exists), could be stronger (D).
- Purchases separate from play, no decoys, flat rate: pass. No scarcity, no countdown, no hidden odds in any option. The wheel nudge (5) is a transparency fix.
- No pay-to-win: pass (cosmetics only).
- Works for a 9-year-old with no Robux: pass; first spin at 6 to 22 minutes.
- Paid random items: unchanged; `ArePaidRandomItemsRestricted` path untouched. Options B and C keep it.

### Assumptions this rests on, and how to measure them
| Assumption | Where | Replace with |
|---|---|---|
| Minutes per play (Checkers 6, Mancala 5, Four in a Row 4, Snake 2, Snack Drop 1.25, Basket Toss 1, Fizz Float 1; races and Run and Escape derived from Config), 50% board win rate | `Economy.ASSUMPTIONS` | `play` event with game, outcome, seconds from sit to results; median per game |
| Scores: Snake 12 fruit, Snack Drop 400, Basket Toss 40, Fizz Float 40, race place 2.5, Run and Escape 70% of tokens; slow skill 0.6 | same | replayed score per run; the 25th and 75th percentile |
| A partner is always free for board games and races, no queue time | the simulator | lobby wait seconds; board income is probably lower than modelled |
| Profiles: 20, 45 and 120 minutes a day, the game mixes, daily play for quests and gift | mine and `Economy.PROFILES` | tickets earned per player per day by game; share of days with at least one counted match; the sessions per week distribution |
| Expected values, no luck; duplicates ignored for "first item" numbers; the best-wheel saving strategy | `catalogPace` | spins per wheel per player per day, and the wheel chosen at each balance |
| A battle takes 2 minutes including challenge flow; win rate 50% | mine | `AuraBattle` duration events |
| First visit lasts 20 minutes; a ride detour is 3 to 10 minutes | the first-session target | first session length distribution, share of first sessions that visit a ride before their first spin |
| Players never leave because of a cap | all of section 3 | `PayoutLimited` by game and reason, minute of the visit it fires, and whether the player leaves within 5 minutes of it |
| Return pull: daily vs 3 days a week | section 6, table H | D1, D7, D28 return and the weekly goal completion rate |

Metrics to watch after any change here: first-spin time, `PayoutLimited` per player per day, session length split between earning and non-earning minutes, spins per wheel, share of players at 25% and 50% of the catalog, D1/D7/D28, and share of spend in the first 10 minutes.
