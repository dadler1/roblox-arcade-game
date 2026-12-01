# Economy report: T3 pets-only (R-0070)

Date: 2026-11-30. Pack: `docs/cards/pets-only.md`. Trend brief `docs/trends/economy-analyst.md` is current (review by 2026-12-31). Trend that changed my checks: the pet-batch guidance (re-run the pool for the pet batch, check days-to-collection, model pity as a published modifier, model the worst case of equipped perks). Quality lessons applied: none touch an economy check (all rows are visual or process rows).

## Verdict

- Meets fair-first targets: **yes**. Ticket income, caps and payouts did not change. `lune run tests/run economy` passes (401 checks). The new-player first Basic spin stays at 13 min (7 min with quests and gift). The first spin is never a duplicate, because the starter DicePup is not in any pool.
- Safe against farming: **yes**. No source or sink changed. The aura collection bonus stops at 10 other pets, so 57 or 147 pets give no extra aura.
- One number needs a change before the Pet Book (T4) ships: the sim catalog constant (finding 1). One number is a Daniel decision: Legendary pace (finding 3).

## Pool as built

The pool is **57 pets, not 58**: the 58 includes the starter. Common 19, Rare 18, Epic 13, Legendary 7. After `pets-90` the pool is 147: Common 49, Rare 45, Epic 34, Legendary 19. The Season wheel has 0 season pets and stays shut (`Season.Open = false`; `WheelRules.shut` closes it). Every rarity of the three ticket wheels has at least 7 pets.

Per-item odds (the rarity weights are unchanged, so rarity odds equal the old odds):

| Wheel (cost) | Common each | Rare each | Epic each | Legendary each | Spins to any Legendary | Spins to one given Legendary |
| --- | --- | --- | --- | --- | --- | --- |
| Basic (50), 57 pets | 3.684% | 1.389% | 0.3462% | 0.0714% | 200 | 1400 |
| Epic (100), 57 pets | 2.105% | 2.222% | 1.308% | 0.4286% | 33 | 233 |
| SuperEpic (250), 57 pets | 0.5263% | 2.222% | 2.923% | 1.714% | 8.3 | 58 |
| Basic, 147 pets | 1.429% | 0.5556% | 0.1324% | 0.0263% | 200 | 3800 |
| Epic, 147 pets | 0.8163% | 0.8889% | 0.5000% | 0.1579% | 33 | 633 |
| SuperEpic, 147 pets | 0.2041% | 0.8889% | 1.1176% | 0.6316% | 8.3 | 158 |

Before T3 (150 items, Legendary 15) a given Legendary on Basic was 0.0333%. At 57 pets it is 0.0714%, so each Legendary is easier to get. At 147 pets it is 0.0263%, so about 21% harder than before.

## Tickets per day and time to reach (expected values, same model as the committed sim)

Income per day is unchanged for every profile (see the committed report). Days to reach a share of the pet pool, with quests and gift, mean-field model (`Economy.catalogPace`), against the old 150-item catalog:

| Player (tickets a day) | Old 150: 50% / 80% | 57 pets: 50% / 80% / 100% | 147 pets: 50% / 80% / 100% |
| --- | --- | --- | --- |
| Casual (43.5) | 93 / 311 | 39 / 143 / >400 | 103 / 377 / >400 |
| Regular (78) | 61 / 203 | 26 / 93 / >400 | 67 / 245 / >400 |
| Arcade grinder (90) | 54 / 181 | 23 / 83 / 392 | 60 / 219 / >400 |

Per rarity, Monte Carlo (101 players, exact owned sets, best-value wheel choice), median day to own every pet of the rarity. Casual is 43.5 plus quests and gift (about 59 a day):

| Rarity | Casual, 57 | Regular, 57 | Grinder, 57 | Casual, 147 | Regular, 147 | Grinder, 147 |
| --- | --- | --- | --- | --- | --- | --- |
| Common all | 71 | 45 | 40 | 320 | 202 | 179 |
| Rare all | 205 | 130 | 115 | >400 | >400 | 380 |
| Epic all | 389 | 245 | 218 | >400 | >400 | >400 |
| Legendary all | >400 | 382 | 338 | >400 | >400 | >400 |

A casual player with quests reaches day 7 with 7 unique pets (8 at 147) and day 28 with 22 (28 at 147).

## Duplicates

- Casual, day 28: 35 spins, 12 duplicates (34%) at 57 pets; 34 spins, 5 duplicates (15%) at 147 pets.
- By day 400 a casual player has 188 duplicates in 244 spins (77%) at 57 pets, and 259 in 376 (69%) at 147.
- Refunds (`DuplicateRefunds` 5 / 15 / 40 / 100) give back about 4.5 tickets per 100 spent on the Epic wheel when a player owns 25% of the pool, and 13.4 at 75%. They soften the tail but do not remove it.

## Findings

1. **Major, fix in the sim before T4: the sim still assumes the old 150-item catalog.** `Economy.QUEST_ASSUMPTIONS.catalog` is 60/45/30/15, so the committed "Days to 50% / 80% / 100% of the catalog" table says casual needs 93 days. For the shipped 57 pets it is 39 days. Set it to `{ Common = 19, Rare = 18, Epic = 13, Legendary = 7 }` now. Set it to `{ Common = 49, Rare = 45, Epic = 34, Legendary = 19 }` when `pets-90` lands. I may not edit `tests/lib`; the main session must make the change.
2. **Major, for T4 (Pet Book) and `pets-90`: 100% is not a casual goal at 147 pets.** No profile finishes Legendary or Epic within 400 days at 147 pets, and a casual player does not finish Rare. Show progress per rarity with a goal gradient. Do not put a reward or a "you are behind" message on "complete". Per-rarity milestones at 25% and 50% are reachable: casual 50% Rare at day 96, 50% Epic at day 275 (147 pets).
3. **Major (Daniel's decision), not a regression: the first Legendary is slow for a casual player.** The time to the first Legendary does not depend on the pool size, only on the weights. A casual player (about 59 a day, Epic wheel when 100 tickets are in hand) has a median first Legendary on day 82. 76% have none by day 28 and 48% have none by day 90. Play-only casual (43.5): median day 148. Regular (93): day 33. This was true before T3. It matters more now, because Legendary pets are the only top-tier chase and the 7 Legendary pets are the announcement rarity. Option, tested in a scratch copy only: `Config.Wheels[2].odds = { Common = 38, Rare = 40, Epic = 17, Legendary = 5 }`. Casual median first Legendary then is day 46 (62% none by day 28, 30% none by day 90), regular day 20. Cost: the Epic wheel gives Legendary per item 0.714% at 57 pets. The pack says weights do not change in T3, so I do not require this. A pity rule (published as a probability modifier) is the other option; I did not model one.
4. **Minor: the odds list gets long.** Each wheel lists 57 rows now and 147 later. The roll, the list and the showcase read the same `Catalog.pool`, so the list is exact. The smallest share is 0.02632% (Basic Legendary at 147), and `formatPercent` with `OddsPlaces = 4` prints it with 4 places. The list must scroll and group by rarity. The rounding disclaimer stays.
5. **Minor: the Season wheel is a dead pool.** `pets-90` pets have no `season`. When the season opens it needs at least one season pet in each of the four rarities, or `WheelRules.shut` keeps it closed. This is correct behaviour, but a season card must plan for it.
6. **Minor: players who own hats and back items keep them but cannot wear them.** There is no refund. The venue is not public yet, so this costs nothing now. After a public launch, such a change needs a one-time gift.

## Paid random item disclosure (`docs/review-policy-odds.md`)

Pass. Every prize that can drop is listed with its odds, from the same pool the roll uses. The wheel and catalog specs pass (5044 and 1330 checks). The restricted-player path (`ArePaidRandomItemsRestricted`, earned tickets only) did not change. No retired item can drop, so no hidden outcome exists. No `test = true` item exists, so the shop release gate in `ShopService` does not close because of T3. Legendary announcements stay rare (7 Legendary pets).

## Aura gradient

| Worn | Tick before T3 (all worn) | Tick after |
| --- | --- | --- |
| Bare | 0.2 | 0.2 |
| Starter or Common pet | 0.7 | 0.6 |
| Rare pet | 0.8 | 0.7 |
| Epic pet | 0.9 | 0.8 |
| Legendary pet | 1.0 | 0.9 |
| Legendary pet plus 10 other pets | 1.1 | 1.0 |

- Legendary over Common is exactly (0.2+0.7)/(0.2+0.4) = 1.5. The spec bound "at most 1.5" holds with no room. If a pet term changes later, this check will fail first. That is the right behaviour.
- Maximum over starter pet: 1.67 (spec bound 1.84 holds).
- The 100 a day cap is reached in 100 ticks (50 min) at the maximum, 111 ticks (56 min) with a Legendary pet, 167 ticks (83 min) with the starter pet. A free player is not far behind a collector. The gradient is mild: pass.
- The collection bonus stops at 10 other pets. After the 10th pet, more pets add nothing, so no one gains aura from buying many spins.

## Perks

Only 5 pets carry a perk (Kit Fox, Sprint Pup, Pulse Wolf, Spark Fox, Volt Eagle: walk, friend finder, fast reveal). That is 8.8% of the 57-pet pool and 3.4% of 147 (new pets have no perk). None gives tickets. The worst case "every equipped slot carries a ticket perk" drops from three slots to one (Pet). The loop ticket to spin to perk item is closed.

## Recommended Config changes

- Required for the sim, not `Config.luau`: `Economy.QUEST_ASSUMPTIONS.catalog` in `tests/lib/economy.luau` becomes `{ Common = 19, Rare = 18, Epic = 13, Legendary = 7 }` (later 49 / 45 / 34 / 19). Result: the catalog pace table shows the real 57-pet values above.
- Optional, Daniel decides: `Config.Wheels[2].odds = { Common = 38, Rare = 40, Epic = 17, Legendary = 5 }`. Result: casual median first Legendary day 82 to day 46.
- `ENFORCE_FAIR_FIRST` is already `true` in `tests/specs/economy.spec.luau`. No change.

## Ethics check

| Line | Result |
| --- | --- |
| No loss-framed pressure | Pass (no timer, no expiry; keep the Pet Book free of "behind" copy, finding 2) |
| No grinding to exhaustion | Pass (caps unchanged) |
| Purchases separate from play | Pass (unchanged) |
| No pay-to-win | Pass (perks are walk, friend finder and fast reveal only; none gives tickets) |
| Paid random items: full odds, restricted path | Pass |
| Social pressure positive | Pass (announcements for 7 Legendary pets only) |
| Works for a 9-year-old with no Robux | Pass for the first spin and for Common and Rare. Legendary is slow (finding 3) |

## Assumptions this rests on

- Match length and skill: `Economy.ASSUMPTIONS` (guesses). Replace with analytics event `match_finished { game, seconds, tickets }`.
- A player claims quests and gift every day. The 28-day return count is not modelled. Replace with `day_return` per profile; if a casual player returns on 12 of 28 days, scale the days above by about 2.3.
- The wheel choice is the best-value wheel (Monte Carlo) or Epic when 100 tickets are in hand (first Legendary). Real players pick by feel and may use Basic far more. Basic needs about 10000 tickets for a Legendary. Measure with `wheel_spin { wheel, rarity, itemId, duplicate, balance }`.
- Spend is modelled as weak. Robux ticket packs would speed every number above but change no weight.
- The 147-pet figures assume `pets-90` is built as the pack lists it (Legendary 19, none with a perk or a season).
