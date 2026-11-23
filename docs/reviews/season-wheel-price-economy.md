# Economy report: price of the seasonal ticket wheel (card A3c)

Owner: economy-analyst. Date: 2026-11-23. Offline run: no Studio, no source edits.

Trend check: `docs/trends/economy-analyst.md` says "Review again by 2026-12-31".
That date has not passed.
The trend "model spending as weak" and the trend "flag pricing that reads as paid random for restricted accounts" changed what I checked (finding 6). No row in `docs/quality-lessons/economy-analyst.md` applies to a price question. I applied none.

## Verdict
- Cost 150 meets fair-first: **yes**.
- Safe against farming: **yes**. The price does not change any ticket source. The solo cap stays at 90 a day. A scripted farm buys at most one season spin every 1.7 days.
- **Daniel must confirm the price.** This report only recommends 150. Nothing is final until he agrees in chat.

## Inputs
- `Config.Wheels`: Basic 50, Epic 100, Super Epic 250.
- `Config.Season.odds`: Common 40, Rare 35, Epic 20, Legendary 5. `Config.Season` has no `cost` key today.
- `Config.DuplicateRefunds`: Common 5, Rare 15, Epic 40, Legendary 100.
- Season 1 pool: 12 items, 4 Common, 4 Rare, 3 Epic, 1 Legendary (`docs/design.md` line 160). Items inside a rarity are uniform. There is no pity rule.
- Simulator run: `lune run tests/run economy`. 412 checks pass. The run writes no files.
- I computed the season figures in a scratch script outside the repo. I did not edit `tests/`.

## Value of one spin
"Prize weight" is the sum of (odds x duplicate refund). It values a rarity at its refund.

| Wheel | Cost | Epic or better per spin | Legendary per spin | Cost per Epic or better | Cost per Legendary | Prize weight | Cost / weight |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Basic | 50 | 5% | 0.5% | 1,000 | 10,000 | 9.55 | 5.24 |
| Epic | 100 | 20% | 3% | 500 | 3,333 | 17.80 | 5.62 |
| Super Epic | 250 | 50% | 12% | 500 | 2,083 | 33.70 | 7.42 |
| Season at 100 | 100 | 25% | 5% | 400 | 2,000 | 20.25 | 4.94 |
| Season at 125 | 125 | 25% | 5% | 500 | 2,500 | 20.25 | 6.17 |
| **Season at 150** | 150 | 25% | 5% | 600 | 3,000 | 20.25 | 7.41 |
| Season at 200 | 200 | 25% | 5% | 800 | 4,000 | 20.25 | 9.88 |

Refund return if every prize is a duplicate (weight divided by cost):

Basic 19.1%. Epic 17.8%. Super Epic 13.5%. Season at 150 13.5%. Season at 125 16.2%. Season at 100 20.3%.

Reading:
- Odds put the season wheel between the Epic wheel and the Super Epic wheel. Its price must sit between 100 and 250.
- By prize weight the fair range is 114 to 150. At 114 the ratio equals the Epic wheel. At 150 it equals the Super Epic wheel (7.41 against 7.42).
- At 100 the season wheel beats the Epic wheel on every measure. The Epic wheel loses its purpose. At 125 it ties the Epic wheel on Epic or better and beats it on Legendary.
- At 150 no wheel beats another on every measure. Season is worse than Epic on Epic or better (600 against 500). Season is better than Epic on Legendary (3,000 against 3,333). Super Epic is better on both, for a higher entry cost.
- The prices then form a clean ladder: 50, 100, 150, 250.
- A price above 150 makes the season wheel worse than both neighbours on the refund return. At 200 a casual player needs more than one season to finish the pool (see below).

## Spins a player can afford
Income comes from the simulator profiles (steady state, per day). Quests add 10 a day and 30 a week. The gift adds 45 a week. "With quests and gift" adds 10 + 4.3 + 6.4 = 20.7 a day.

| Profile | Tickets a day | Days per season spin at 100 / 125 / **150** / 200 |
| --- | --- | --- |
| Casual, 20 min | 43.5 | 2.3 / 2.9 / **3.4** / 4.6 |
| Casual with quests and gift | 64.2 | 1.6 / 1.9 / **2.3** / 3.1 |
| Board gamer, 45 min | 49.5 | 2.0 / 2.5 / **3.0** / 4.0 |
| Board gamer with quests and gift | 70.2 | 1.4 / 1.8 / **2.1** / 2.8 |
| Solo cabinets at the 90 cap | 90 | 1.1 / 1.4 / **1.7** / 2.2 |
| Heavy, near the 150 ceiling | 144 | 0.7 / 0.9 / **1.0** / 1.4 |

Reading:
- At 150 a casual player with quests and gift buys a season spin about every 2.3 days. This is close to the target of one Basic spin every 2 days (`Economy.TARGETS.casualDaysPerBasicSpin`).
- A casual player without quests waits 3.4 days. That is slow but not a wall. The ticket wheels stay open for that player.
- The scripted farm (90 a day) cannot pass 0.6 spins a day at 150.

## Does a 12-item pool make duplicates bite too early?
I modelled the pool exactly (a Markov chain over how many items of each rarity the player owns). Spins that give no new item are duplicates.

| Spin number | Chance this spin is a duplicate | Expected items owned after it | Refund on this spin |
| --- | --- | --- | --- |
| 3 | 16.5% | 2.75 of 12 | about 3% of 150 |
| 5 | 30.2% | 4.21 | 5.2 tickets (3.4%) |
| 8 | 46.6% | 5.96 | |
| 10 | 55.3% | 6.90 | 9.7 tickets (6.5%) |
| 20 | 78.4% | 9.76 | 14.5 tickets (9.6%) |

- To finish the pool a player needs 40.8 spins on average. The refund is 526 tickets over the whole run (an average of 12.9 a spin).
- At 150 the net cost to finish is 6,117 gross less 526, so about 5,591 tickets. That is about 466 a new item.
- A duplicate pays 17 to 19 tickets on average. At 150 that is 11% to 12% of the spin price.
- Duplicates are common in this pool at any price: half of the spins after spin 9 add nothing new. The price does not change that rate. The price only changes how much a duplicate hurts. At 150 a Common duplicate gives back 3.3% of the cost. At 100 it gives back 5%.
- The first 5 spins (750 tickets at 150) give 4.2 new items out of 5. A new player of the season wheel sees mostly new items at the start. I do not judge that "too early".
- Days to finish the whole pool (net of refunds), spending only on the season wheel:

| Profile | At 100 | At 125 | At 150 | At 200 |
| --- | --- | --- | --- | --- |
| Casual, no quests | 82 | 105 | 129 | 175 |
| Casual with quests and gift | 55 | 71 | **87** | 119 |
| Board gamer with quests and gift | 51 | 65 | **80** | 109 |
| Solo at the 90 cap, with quests and gift | 32 | 41 | **51** | 69 |
| Heavy | 25 | 32 | **39** | 53 |

- A season lasts about 90 days. At 150 a casual player with quests and gift finishes the pool in 87 days, but only if every ticket goes to this wheel. A casual player without quests does not finish in one season (129 days). Season items join the ticket wheels after the season, so nothing is lost for good. The copy must say so (design.md line 130).
- At 200 even a casual player with quests and gift (119 days) runs past one season. That is the upper limit of a fair price.
- Luck: the chance of no Legendary in 40 spins is 12.9%. That is 6,000 tickets at 150. See finding 5.

## Findings
1. **Pass.** 150 sits at the top of the prize-weight range (114 to 150). It is not strictly dominated by, and does not dominate, the Epic or Super Epic wheel.
2. **Minor.** 150 is the highest price this logic allows. A raise to 160 or more breaks parity with the Super Epic wheel. A cut to 125 keeps Epic parity but reduces the season wheel as a mid-term goal. Both are inside the funnel review's range of 125 to 150 (`docs/reviews/economy-funnel-2026-11-13.md`, finding 4).
3. **Minor.** Casual play without quests needs 129 days for a full pool at 150. This is longer than one season. Accepted, because season items are "season-first", not exclusive (design.md line 129).
4. **Pass.** The price adds no faucet and no Robux path. The ticket sources stay as they are. The scripted farm and the colluders do not gain.
5. **Minor, for Daniel.** There is no pity rule. A player can spend 6,000 tickets without the Legendary (12.9% of players at 40 spins). The skill rule asks for a published pity guarantee. This is a separate card. Model any pity as a published change in odds, as the trend guidance says.
6. **Minor.** Tickets are bought with Robux, so a season spin is a paid random item. The season wheel must use the same `ShopService` and `PolicyService.ArePaidRandomItemsRestricted` path as the ticket wheels. It needs a "Prizes and odds" list.
It must refuse to spin if a rarity is empty (design.md lines 135 to 137). Card A3c must test this.
7. **Minor.** The progression card (`docs/cards/progression-without-a-wall.md` line 206) says season spins fill the wishlist at the same rate. At 50 tickets a point, a 150 spin gives 3 points. Season items are not targets during their season, so there is no conflict.

## Recommended Config change
Add one key to `Config.Season` in `src/shared/Config.luau` (the main session makes the edit):

```
Config.Season = {
	id = "Season1",
	name = "Season 1 Wheel",
	cost = 150,
	odds = { Common = 40, Rare = 35, Epic = 20, Legendary = 5 },
}
```

Result: a casual player with quests and gift buys one season spin every 2.3 days. The pool takes 87 days to finish at most, for a player who spends only here. Fallback if Daniel wants a cheaper wheel: 125 (Epic parity, 71 days for the same player). I do not recommend 100 or 200.

**Daniel must confirm the price before the build.** I put this to him as: "Season wheel cost 150 tickets (recommended), 125 (cheaper), or another number."

## The economy.spec rows that pin the price
Add to the "Invariants" block of `tests/specs/economy.spec.luau`, next to the existing "seasonal wheel odds add up to 100%" check. Each row passes at 150.
1. `t.check("the seasonal wheel costs tickets", type(Config.Season.cost) == "number" and Config.Season.cost > 0)`. This also catches a missing key.
2. Price between Epic and Super Epic: `t.check("the seasonal wheel costs more than the Epic wheel and less than the Super Epic wheel", Config.Season.cost > epic.cost and Config.Season.cost < superEpic.cost)`.
3. Price by prize weight: define `weight(odds) = sum over rarities of odds[r] x Config.DuplicateRefunds[r]`. Then `cost / weight(Season.odds)` must be at least `epic.cost / weight(epic.odds)` and at most `superEpic.cost / weight(superEpic.odds)` plus 0.01. At 150 the ratio is 7.41 and the limits are 5.62 and 7.43, so the row passes. A change to the odds or the refunds then forces a new price decision. This is the row I recommend as the main guard.
4. Affordability: add `casualDaysPerSeasonSpin = 3` to `Economy.TARGETS`. Check that `Config.Season.cost / (casualQuests daily income)` is at most 3 (150 / 64.2 = 2.3). This uses the quest and gift income that the simulator already models.
5. Optional: print the season price in the report ("days per season spin") so a change shows in the run output.

## Ethics check
- No loss-framed pressure: pass. There is no countdown or end date on the wheel (design.md line 130). Keep the copy "prizes join the main wheels later".
- No grinding to exhaustion: pass. The caps stay the same.
- Purchases separate from play: pass, if the wheel opens only from the Spin menu and never from a match result.
- No pay-to-win: pass. Items are cosmetic.
- Paid random items: needs card A3c to show every item and its odds before the spin (finding 6).
- Works for a 9-year-old with no Robux: pass. A casual player buys a spin every 2.3 to 3.4 days with free tickets.

## Assumptions this rests on
- Items inside a rarity have equal odds. I took this from `docs/design.md`. Analytics event to check it: `wheel_spin` with `wheelId`, `rarity` and `itemId`.
- Refunds measure the value of an item. This is my choice of weight. A different weight (for example, the 150-item catalog split) moves the fair range. The row 3 guard uses the same weight on purpose, so the choice is visible.
- All tickets go to the season wheel. Real players also buy Basic, Epic and Super Epic spins. Measure the share of spins by `wheelId` for each player in the first 30 days of a season.
- Income per day comes from `Economy.ASSUMPTIONS` (skill, minutes a game). Replace with the real `tickets_earned` per player per day.
- The season length is about 90 days. The real date comes from the season rotation card.
- Measure the duplicate rate per spin and the days from season open to a player's first season spin. A result far from the 16%, 30% and 47% duplicates at spins 3, 5 and 8 means the pool is too small.
