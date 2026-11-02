## Economy report: cosmetic-perks (arcade bonus perk, 150-item pool, Robux check)

Trends: `docs/trends.md` last run 2026-11-01, review by 2026-12-31, not past due. Its economy-analyst block changed three things I checked: (1) the worst case where every slot carries a ticket perk, and the loop ticket -> spin -> perk item; (2) the 28-day / 10-minute-day view (I ran a 10-minute casual); (3) its rule that a snack discount waits for the worst-case pass (see finding 4, the snack perk is a discount in effect).

Method: `lune run tests/run economy` for the baseline (287 checks pass, `ENFORCE_FAIR_FIRST` is already `true` at `tests/specs/economy.spec.luau:8`). The perk runs use a scratch copy of `tests/lib/economy.luau` (no repo file touched) with the D4 rule added in the solo branch: +1 only when the run pays at least 1, `room - amount >= 1`, fewer than `ceiling` bonuses that day, game in the four-game list, bonus counted inside the cap. Scratch scripts are in the scratchpad folder (`perk_a` to `perk_e.luau`, `economy_perk.luau`). Pool and first-perk numbers are a 20,000-player Monte Carlo (seeded) on the Basic wheel with duplicate refunds, plus exact expected-value tables.

**Verdict** — meets fair-first targets: yes. Safe against farming: yes. Overall: **ok with changes** (no Blocker; the changes are test and wording, plus two decisions for Daniel on the snack perk and the 150-pool pace).

- Worst cases do not move: 165 / 175 / 205 a day, 1,195 a week, solo ceiling 90. I ran ceilings 2, 3, 5 and 10 on every profile for 28 days: the highest single day was 90 play tickets each time, and 0 of the spec's per-day invariants broke at ceilings 2 and 3.
- The grinder gains nothing: 90.0 a day with and without the perk (the bonus is paid out of cap room, so it only brings the cap forward). At ceiling 100 it is still 90.
- Casual players gain exactly the ceiling: 38.5 -> 41.5 a day (+7.8% of play income, +4.8% of income with quests and gift).
- Even if the "each kind counts once" rule were broken (three ticket items counted three times), the daily ceiling and the cap room still bound it at 3 a day. The economy does not depend on that rule.

| Profile (7-day spec run) | tickets/day before -> after (ceiling 3), steady d2-7 | Basic / Epic / Super Epic reached (min) before | after (ceiling 3) |
|---|---|---|---|
| Arcade grinder, 120 min | 90.0 -> 90.0 | 10 / 120 / 253 | 10 / 120 / 251 |
| Grinder, quests + gift | 90.0 -> 90.0 | 9 / 38 / 244 | 9 / 38 / 242 |
| Grinder, 2x boost (dormant) | 90.0 -> 90.0 | 4 / 120 / 246 | 4 / 120 / 244 |
| Casual 20 min, mixed | 38.5 -> 41.5 (ceiling 2: 40.5) | 28 / 52 / 129 | 27 / 46 / 120 |
| Casual 20 min, quests + gift | 38.5 -> 41.5 | 19 / 35 / 82 | 19 / 35 / 71 |
| New player, mixed (upper bound, see finding 2) | 44.7 -> 47.3 (day 1: 44.5 -> 47.5) | 14 / 34 / 89 | 14 / 30 / 87 |
| New player, quests + gift (upper bound) | 44.7 -> 47.3 | 13 / 25 / 60 | 7 / 19 / 59 |
| New player 0.6x skill | 31.7 -> 34.7 | 19 / 45 / - | 18 / 40 / 119 |
| New player 0.6x, quests + gift | 31.7 -> 34.7 | 13 / 30 / 78 | 13 / 26 / 72 |
| New player, solo cabinets (S1 hint) | 78.7 -> 79.0 (capped) | 6 / 19 / 51 | 4 / 19 / 51 |
| Board gamer 45 min | 34.5 -> 34.5 | 69 / 130 / - | same |
| Colluding pair, friend pair | 60.0 and 33.8, unchanged | 31 / 142 / 484; 78 / 162 / - | same |

Days to a Basic spin: casual with quests and gift 0.844 -> 0.804 days per spin (50 / 59.2 -> 50 / 62.2), matching the card. Casual without quests 1.30 -> 1.20. A 10-minute casual (the trends lower bound) earns only 2 bonuses a day (two solo runs) and goes from 1.42 to 1.35 days per spin. Boards-only players get 0.

Perk share of daily income (ceiling 3 / ceiling 2): casual 20 min with quests + gift 4.8% / 3.3%; casual without quests 7.2% / 4.9%; 10-minute casual 5.4% / 5.4%; new 0.6x with quests 5.4% / 3.7%; new 0.6x without quests 8.7% / 5.9%; solo new player 3.0% / 2.0%; grinder 2.7% / 1.8% (and 0 net).

**Quest share and fair-first checks**
- Quest share (trigger 30%): casual with quests 24.1% -> 23.0%; new 21.9% -> 21.0%; new 0.6x 27.4% -> 25.9%; grinder 12.9% -> 12.9%. The perk lowers the share and all four stay under 30%. Quests plus gift (limit 50%): worst 39.8% -> 37.6%.
- All six fair-first targets in the spec still pass with the perk on. A casual player earns a Basic spin every 2 days with a wide margin (every 1.2 to 1.3 days).

**Findings (ranked)**

1. **Minor. The metric thresholds in the card trip on profiles that are not a problem.** The card says to cut the ceiling to 2 above 8% of daily tickets, and the target is 5% for casual. At ceiling 3 the 20-minute casual with quests is 4.8% (pass, margin 0.2 points), but the weakest players without quests reach 8.7% (new 0.6x) and a 10-minute casual is 5.4%. The share is high only because their income is small; the bonus is still at most 3. Keep the ceiling at 3. Measure the share over players with quests and gift, and use a 6% target and a 9% trigger (numbers below). If the live 20-minute casual share goes above 5%, the spec guard below fails first.
2. **Minor, but it changes how the spec must be written. A new player cannot have a perk in the first session.** A perk item needs a wheel spin first. The simulator with the perk from minute 0 is an upper bound only, and one row is an artifact: "New player, quests + gift" falls from 13 to 7 minutes to a Basic spin because the run is 1.5 tickets short of 50 at minute 7 (48.5 without, 50.5 with two bonuses). The real first-session fair-first targets are unaffected by the perk and must be tested with no perk. Perk profiles should start after the first spin, or be reported for post-first-spin days only.
3. **Minor. The ceiling is a UTC-day counter, the caps are 24-hour windows.** `perkTickets` resets at UTC midnight; `rec` windows start at the first payout. A player who plays on both sides of midnight UTC can collect 6 bonuses in under 24 hours. The bonus is counted inside `rec.earned`, so every cap and the 165 / 175 / 205 / 1,195 figures still hold; only the "3 a day" wording is loose. Accept it (it matches quests and the gift, which also use the UTC day) and word the UI as "3 a day (resets at midnight UTC)".
4. **Minor, needs a decision. `snackBites` is a discount in effect.** A snack costs 5-12 tickets for 6-10 uses; +2 uses is +17% to +25% value (about 1.25 to 2.4 tickets per snack, 1.0 ticket a use on most items). The card says "no discount, no tickets" and D8 rejects a discount because "bites do the same with no ticket effect". The second part is not true. It creates no tickets and moves no ceiling (snacks are a sink, nothing can be sold back), so the worst case passes, but the trends block asked for the snack discount to wait for the worst-case check, and the check passes: the most a perk can save is 2 uses of the item bought. Fix the D8 and ethics wording and log `perkBites` on snack purchases. Optionally cut to +1 use if the snack bar turns out to be a meaningful ticket sink (measure tickets spent on snacks a day).
5. **Major (a decision for Daniel, not caused by perks). The 150 pool slows collection by 3.5 to 5 times.** Rarity odds do not change (rarity is rolled first, then an item uniformly, `WheelRules.roll`), so every wheel keeps its published percentages; only a given item's chance drops. Numbers below. A casual player with quests and gift reaches 50% in 101 days, 80% in 337 and 100% in 2,055 (the 40 pool: 27 / 90 / 385). Even a near-ceiling heavy player needs 739 days for 100%. First days are fine: the chance a spin is a duplicate stays under 10% for the first 10 Basic spins and under 20% for the first 20 (40 pool: 30% and 50%). So "always something new" holds for a month, and a full set is out of reach. This does not break fair-first (progress is steady) but the chase needs a goal that can be finished: per-slot or per-rarity counts ("Pets 12/50") and shorter sets. I do not recommend changing odds or refunds (see below); a pity rule would be a published probability modifier under the policy page, as `docs/trends.md` says.
6. **Minor. The live pool is perk-heavy and has one ticket item.** 7 of the 15 live items carry a perk, so 49% of Basic spins give a perk item; only DicePup (a Common Pet) has the ticket kind (11.7% a Basic spin). Walk and snack kinds are in all three slots. At the 150 pool 13.6% of Basic spins give a perk item. Perk share by rarity rises with rarity in every pool (150 pool: Common 12%, Rare 18%, Epic 20%, Legendary 27%) while the value is flat, so no rarity looks stronger.
7. **Minor, policy watch. A ticket item inside a paid random pool.** Perk items come only from ticket wheels, and tickets can be bought, so a Robux player can buy spins that may give a ticket-yielding item. Odds are unchanged and listed, and nothing is sold directly, but run `roblox-policy-compliance` on the perk text in Prizes & odds. For accounts where `ArePaidRandomItemsRestricted` is true the wheels run on earned tickets only (`ShopService`), so perks stay reachable for free: pass.

**Pay-to-win check (max extra tickets from perks vs the packs)**
- The most a perk adds to any account is 3 tickets a day, 21 a week. That is 1.8% of the 1,195 weekly ceiling, 21% of the Small pack (100 tickets, 50 R$) and 7% of the Medium pack (300 tickets, 150 R$) per week. Spending cannot raise it: the ceiling is per account, it counts once however many items are owned, and it sits inside the caps.
- Buying tickets to chase the ticket kind is a bad trade. Expected Basic spins to the first ticket-perk item: live pool 8.6 (429 tickets, about 214 R$), 47 pool 7.7 (385, about 192 R$), 150 pool 18.1 (904, about 452 R$). At 3 tickets a day that pays back in 143 / 128 / 301 days. A Medium pack (6 spins) gives a ticket-perk item with probability 52% / 57% / 29% and any perk item with 58% (150 pool).
- The head start over a free player is small: a free casual's median first ticket-perk item is day 5 (live, 47 pool) or day 11 (150 pool); p90 day 15 / 15 / 35. A spender saves at most about 30 tickets of bonus at the median and about 105 at p90 (150 pool).
- The loop ticket -> spin -> perk item -> ticket: one spin is 50 tickets and the perk returns 3 a day, so the loop is far below break-even and cannot compound.
- Walk and snack perks sell no tickets. Walk +6% changes no payout: the hub has no ticket source, Sky Climb pays nothing (no payout in Config), and the simulator's walking overhead per play changes by well under a second (under 1% more plays; inside the model's noise).

**Pool comparison (rarity odds unchanged: Basic 70/25/4.5/0.5, Epic 40/40/17/3, Super Epic 10/40/38/12)**

Chance of one specific item per Basic spin (Common / Rare / Epic / Legendary, %):

| Pool | Common | Rare | Epic | Legendary |
|---|---|---|---|---|
| live 15 (6/4/3/2) | 11.667 | 6.25 | 1.5 | 0.25 |
| design 40 (16/12/8/4) | 4.375 | 2.083 | 0.5625 | 0.125 |
| plan 47 (20/14/9/4) | 3.5 | 1.786 | 0.5 | 0.125 |
| plan 150 (60/45/30/15) | 1.167 | 0.556 | 0.15 | 0.0333 |

Duplicate chance on the next Basic spin and expected refund per spin (after n Basic spins, no matter the day):

| Pool | n=10 | n=20 | n=50 | n=100 |
|---|---|---|---|---|
| 40 | 30% / 2.1t | 51% / 3.6t | 80% / 6.0t | 93% / 7.6t |
| 47 | 25% / 1.8t | 44% / 3.1t | 74% / 5.6t | 91% / 7.3t |
| 150 | 9% / 0.6t | 17% / 1.2t | 38% / 2.6t | 60% / 4.3t |

Net cost per Basic spin averaged over the first 50 spins: 46.3 (40 pool), 46.7 (47), 48.6 (150). At the same spin count the 150 pool refunds about half as much, so the wheel sinks slightly more tickets. This is not a problem and I would not touch `DuplicateRefunds`.

Days to 50% / 80% / 100% of the pool (quests + weekly + gift; expected-value model):

| Profile | 40 | 47 | 150 |
|---|---|---|---|
| Casual 38.5 | 27 / 90 / 385 | 30 / 97 / 420 | 101 / 337 / 2,055 |
| Casual + 3 perk (41.5) | 26 / 86 / 367 | 29 / 92 / 399 | 96 / 321 / 1,956 |
| Regular 78 | 16 / 54 / 231 | 18 / 58 / 252 | 61 / 203 / 1,233 |
| Grinder 90 | 15 / 49 / 206 | 16 / 52 / 225 | 54 / 181 / 1,100 |
| Heavy 125 | 11 / 37 / 157 | 13 / 40 / 171 | 41 / 137 / 835 |
| Heavy near 150 ceiling (144) | 10 / 33 / 139 | 11 / 35 / 151 | 37 / 122 / 739 |

The perk moves catalog pace by 3% to 5% (casual, 150 pool: 80% in 321 days instead of 337). With no quests or gift it is slower still (casual 150 pool: 155 / 519 / 3,161). The spec's `nobody completes the catalog in 90 days` and `50% before 80%` checks hold for every pool size.

**Days to a first perk item for a free player (Basic wheel only, 20,000 players, median day; p75 and p90 in brackets for "any")**

| Player | Pool | Any perk | Walk | Snack | Ticket | Pet / Hat / Back | Own a ticket perk by day 7 / 30 |
|---|---|---|---|---|---|---|---|
| New, quests + gift | live 15 | 1 (3, 3) | 3 | 3 | 5 | 3 / 5 / 3 | 69% / 100% |
| New, quests + gift | 47 | 2 (3, 5) | 5 | 9 | 4 | 3 / 10 / 7 | 72% / 100% |
| New, quests + gift | 150 | 4 (8, 12) | 12 | 15 | 10 | 9 / 12 / 15 | 40% / 90% |
| New, no quests/gift | 150 | 6 (11, 18) | 18 | 21 | 13 | 13 / 18 / 21 | 29% / 78% |
| New 0.6x, quests + gift | 150 | 5 (9, 15) | 15 | 18 | 12 | 11 / 15 / 18 | 33% / 84% |
| New, solo cabinets, quests + gift | 150 | 3 (5, 8) | 8 | 10 | 7 | 6 / 8 / 10 | 55% / 97% |
| Casual, quests + gift | live 15 | 2 (3, 4) | 4 | 4 | 5 | 4 / 5 / 4 | 63% / 99% |
| Casual, quests + gift | 47 | 2 (4, 6) | 6 | 10 | 5 | 4 / 11 / 8 | 67% / 99% |
| Casual, quests + gift | 150 | 5 (9, 14) | 14 | 16 | 11 | 10 / 14 / 16 | 37% / 87% |

The card's metric 3 (median 7 days or less for a first perk item) passes in every case for "any perk item" (worst 6 days: a new player without quests at the 150 pool). It does not hold per kind at the 150 pool (walk 12-18 days, snack 15-21, ticket 10-13), so keep the metric as "any perk item" and add "median 21 or less for each kind". By slot at the 150 pool, Back is slowest (6 perk items, median day 15-21), then Hat (8, day 12-18), then Pet (11, day 9-13). At the 47 pool Hat has only 2 perk items (EspressoBeanie, NeonTopHat), so the median first hat perk is day 10-15; tag more Hat Commons in the next registration card if hat players should not wait longer than pet players.

Check the Commons count: the card says each kind must be on one Common in the pool. Live: walk EspressoBeanie, snack PopcornPack, ticket DicePup. 47 pool: all three kinds on Commons. 150 pool: Commons 7 = walk 2, snack 2, ticket 3 (by slot: 3 pets, 2 hats, 2 back items). Pass.

**Recommended Config changes**

Keep the card's `Config.Perks`, with these values and one addition. None changes `Payouts`, `DiminishingReturns`, `DailyGift`, `Quests`, `Wheels`, `DuplicateRefunds`, `Season`, `Products` (assert each unchanged with a deep-equal snapshot in the spec).

| Key | Value | Why / simulator result |
|---|---|---|
| `Perks.Enabled` | `true` | |
| `Perks.TicketPerksEnabled` | `true` | Kill switch; set `false` if metric 2 trips. |
| `Perks.ArcadeBonusDailyCeiling` | **3** | Ceiling 3: casual +3 (4.8% of quest-and-gift income). Ceiling 2 is the fallback (+2, 3.3%; Basic spin every 0.817 days instead of 0.804). Hard maximum 3 in the spec. |
| `Perks.ArcadeBonusPerRun` | `1` (new key) | Keeps the "+1" out of `TicketService`. Spec: `ArcadeBonusPerRun * ArcadeBonusDailyCeiling <= 3`. |
| `Perks.ArcadeBonusMinRoom` | `1` (new key) | The room the bonus needs after the run's own tickets (the `room - amount >= 1` rule). |
| `Perks.Kinds.arcadeBonus.games` | `{ "Snake", "SnackDrop", "BasketToss", "RunEscape" }` | Must be a whitelist by game key; Mountain Racers practice and Brick Buddies stay out (spec: 0). |
| `Perks.WalkCap` | `0.06` | No ticket effect. |
| `Perks.SnackBitesCap` | `2` (or 1, see finding 4) | +17% to +25% of a snack's value, no tickets created. |

New spec guards for `economy.spec` (all pass with the numbers above): ceiling is at most 3; ceiling divided by casualQuests daily income (62.2) is at most 5% (3 / 62.2 = 4.8%, so a ceiling of 4 would fail); an arcade grinder with the perk equals one without (90.0); every profile's perk-minus-base is at most the ceiling; board gamer and colluders get 0; worst cases still 165 / 175 / 205 / 1,195.

**Simulator change to make** (main session, `tests/lib/economy.luau`): add `profile.perk` (a ceiling number) and a `PERK_GAMES` set read from `Config.Perks.Kinds.arcadeBonus.games`. In the non-versus branch, after `wanted = math.min(wanted, room)`, add one when `wanted >= 1 and room - wanted >= ArcadeBonusMinRoom and bonusToday < ceiling` and the game is in the set, add it to `capped[game]` too, and count `perDayPerk`. Reset `bonusToday` each day. My scratch copy (`economy_perk.luau`) is a working reference. Profiles to add: `casualPerk`, `newPlayerSoloPerk`, `arcadeGrinderPerk` (and the same with quests and gift). Start new-player perk profiles after the first spin (finding 2).

**Ethics check** (player-motivation)
- No loss-framed pressure: pass. A "3 a day" counter must read as progress ("1 of 3 bonus tickets today") with no "you missed" or unused-bonus nag; the ceiling does not expire a balance and missing a day costs nothing.
- No grinding to exhaustion: pass. 3 tickets take three ordinary runs, and the bonus is not worth farming (3 of 62 a day).
- Purchases separate from play: pass (nothing sold, no buy prompt).
- No pay-to-win: pass. Off in every contest against a person, never touches a score, same value at every rarity, +3 tickets a day maximum, not purchasable (see the check above).
- Paid random items: pass with a watch (finding 7). Odds are unchanged, perk items are marked in Prizes & odds, restricted accounts earn tickets for free.
- Social pressure positive: pass (no marker on others).
- Works for a 9-year-old with no Robux: pass. Median first perk item is day 2 to 6, a Common carries every kind, and 70% of Basic spins land on a Common.
- Return days over 28: the bonus pays only on days played and carries no streak, so it adds no reason to come back on a given day. Nothing to flag.

**Assumptions this rests on** (`Economy.ASSUMPTIONS`) and how to replace them
- Every solo run pays at least 1 ticket (Snake 12 fruit = 6, Snack Drop 400 = 8, Basket Toss 40 = 13). Runs that pay 0 get no bonus, so new players with weak runs earn less of it. Measure: share of runs with base 0 per game (`SoloRun` event with game, base tickets, bonus, cap room left).
- A 20-minute casual makes 3 paying solo runs a day (Snake, Snack Drop, Basket Toss from the mix), so they reach 3. A 10-minute one makes 2. Measure: paying solo runs per player per day.
- Everyone who owns a ticket-perk item equips it. Real equip share will be lower. Measure: `PerkEquipped` by kind and slot, and `Perk_*` SKU totals per active day.
- Free players spend on the Basic wheel only (first-perk tables); the pace tables let the simulator choose the best wheel. Measure: `WheelSpin` by wheel id and rarity.
- The 47 pool uses the candidate perk tags in D5; the 150 pool uses all 25 D5 items; the 40 pool is the design number (16/12/8/4, no perk assignment). Perk placement in later cards will move the first-perk days.
- Quest and gift income and the 8-minute quest rule come from `Economy.QUEST_ASSUMPTIONS`; a real player may skip the board (the no-quest rows).
- Snack use: not modelled (no tickets created). Measure: tickets spent on snacks per player per day and snacks per day, split by `perkBites`.
- The simulator mirrors D4 as written; `payCapped` is not built yet. Re-run this check after the build ("Economy checked after build").

**[economy] acceptance criteria to append to the card**
- [ ] `economy.spec` passes with `ENFORCE_FAIR_FIRST = true` (already set) with perk profiles added; worst cases stay 165 / 175 / 205 / 1,195 and the solo ceiling stays 90.
- [ ] Arcade grinder with the perk (ceilings 2, 3 and 100) earns exactly the same per day as without (90.0).
- [ ] Every profile earns at most `ArcadeBonusDailyCeiling` (3) more per day with the perk than without; boards-only and colluding profiles earn 0 more.
- [ ] Casual with quests and gift: bonus is at most 5% of daily income (4.8% expected); the spec fails if `ArcadeBonusDailyCeiling / casualQuests income > 0.05`.
- [ ] Quest share stays at most 30% and quests plus gift at most 50% for all four quest profiles with the perk (worst expected 25.9% and 37.6%).
- [ ] All six fair-first targets pass with no perk equipped; perk profiles start after the first spin.
- [ ] `Config.Payouts`, `DiminishingReturns`, `DailyGift`, `Quests`, `Wheels`, `DuplicateRefunds`, `Season` and `Products` equal their pre-card values (deep-equal snapshot).
- [ ] Wheel odds per rarity and `WheelRules.prizeOdds` output are identical with and without `perk` tags; the Prizes & odds list marks perk items without changing percentages.
- [ ] No `Config.Products` entry grants a perk item, and no perk item has a Robux route (spec check on catalog and `ShopService`).
- [ ] Days to a first perk item for a free player: median 7 or less for "any perk item" (expected 1-6) and 21 or less for each kind, reported by the spec for the live pool and, once approved, the 150 pool.
- [ ] Every kind is on a Common in the ticket pool (live: Beanie, Popcorn Pack, Dice Pup).
- [ ] Analytics: `Perk_Snake`, `Perk_SnackDrop`, `Perk_BasketToss`, `Perk_RunEscape` SKUs; `PerkEquipped` (kind, slot); snack purchases carry `perkBites`. Live trigger: `Perk_*` over 6% of daily tickets for players using quests and gift, or over 9% for anyone, or many accounts at 3 a day pinned: set the ceiling to 2 or `TicketPerksEnabled = false`.
- [ ] If the 150 pool is approved: set `Economy.QUEST_ASSUMPTIONS.catalog` to 60/45/30/15 and keep `nobody completes the catalog in 90 days` passing (it does at every pool size), and the Customize screen shows counts by slot and rarity (decision 5).

**Decisions for Daniel**
1. Keep the arcade bonus ceiling at 3 (recommended) or start at 2.
2. Snack perk: keep +2 bites and fix the wording that says it has no ticket effect, or drop to +1 (finding 4).
3. 150 pool: accept 80% in about 11 months and 100% in years for a casual player, with sets and counts as the goal (finding 5), or add smaller sets.
