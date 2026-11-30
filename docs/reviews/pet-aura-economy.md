# Economy report: pet aura (card pet-aura, R-0067)

Reviewer: economy-analyst. Date: 2026-11-30. Mode: launch. Risk: high (aura is the core score, and pets are a paid-random item).
The trends brief `docs/trends/economy-analyst.md` is current (review date 2026-12-31 has not passed).
**Trends that changed what I checked:**
- "Model spending as weak, and the worst case with every slot filled": I modelled a spender at 500, 2,000 and 6,000 R$ and a full Legendary loadout.
- "Count return days": I added weekly visitors.
- "A 10-minute day is the lower bound": I added a 10-minute daily profile.
- "Flag pricing that reads as paid random for restricted accounts": I checked the restricted spin path.

**Quality lessons applied:**
- "Ask for approvals in chat": the title ladder and the gradient choice below are options with a recommendation. I decided nothing for Daniel.
- "Copy that is true and clear": every aura number on a pet card must come from `Config.Aura.Passive`, not from text.

**How I computed it:** the economy simulator ran (`lune run tests/run economy`: 401 checks, 0 failed). It does not model aura. Aura pays no tickets, so the ticket numbers do not change. The aura numbers come from a scratch Python model (not in the repo). It uses the real wheel odds, the real catalog counts, the real duplicate refunds and the real 30 s tick. I did not edit any code or Config.

## Verdict

**Pass with conditions.**
- Fair-first: **yes**. A new player starts at 0.6 a tick (three times "nothing worn"). Every rate is reachable with free items.
- Safe against farming: **yes**. The 100 a day cap is the only control and it is enough, because aura buys nothing (see finding F4).
- Pay-to-win gradient limit from the earlier review: **not met as proposed**, **met with one Config-only change** (option E below).
- Two further conditions: the title ladder must be re-sized (F3), and two facts in the proposal need correcting (F6).

## Numbers checked against the code and the catalog

All four rates in the proposal are correct. The tick pays every 30 s while the player is online, with no activity check (`AuraService.tick`, decision D19). Aura per day is therefore 2 x tick x online minutes, up to the cap.

| Loadout | Tick | Minutes to the 100 cap | Aura a day at 10 / 20 / 45 min |
| --- | --- | --- | --- |
| Nothing worn | 0.20 | 250 | 4 / 8 / 18 |
| Starter pet DicePup | 0.60 | 83 | 12 / 24 / 54 |
| Typical free (Rare pet, 5 Common + 3 Rare owned, Rare Hat, Common Back) | 0.92 | 54 | 18 / 37 / 83 |
| Maximum (Legendary pet, Legendary Hat and Back, collection full) | 1.40 | 36 | 28 / 56 / 100 |

- Catalog: 58 pets, not 57. The split is 20 Common, **18** Rare, 13 Epic, 7 Legendary. The wheel pool has 150 items. A pet is 39% of the pool. One Basic spin gives a pet 35.5% of the time. An Epic spin gives 38.1% and a Super Epic spin gives 41.4%.
- The Legendary set tick against the all-Common set tick is 1.20 / 0.70 = **1.71x**. The AC9 limit is 2.2x. Today's Config sits exactly at 2.20.
- The proposal halves the worst gradient. Today a new player wears nothing (0.2) and a maximum player has 1.10, which is 5.5x. With the starter pet it is 2.33x.
- Battles hidden: the combined ceiling falls from 200 to 100 a day (the battle cap cannot be reached). `AuraRules.dailyCeiling()` still returns 200. Nothing reads it for a limit, so no change is needed.

## F1 (Major). The gradient limit is not met as proposed

The limit is policy line PA-3.7 in `docs/review-policy-aura.md`. A spender must not be more than 1.25x faster than a typical ticket-earned player. The AC9 limit is 2.2x for the Legendary set against the Common set.

| Comparison | Days with 10 to 36 min online | 45 min | 60 min | 83 min or more |
| --- | --- | --- | --- | --- |
| Maximum against typical free (limit 1.25) | **1.52** | 1.21 | 1.00 | 1.00 |
| Maximum against starter | **2.33** | 1.85 | 1.39 | 1.00 |

The 1.52 figure holds for every day under 36 minutes. Most players have days of 10 to 30 minutes. This is the number that matters. The earlier v2 report failed at 1.64x for the same reason.

Same-age view (a free player on the Basic wheel, 43.5 tickets a day, best item in each slot, 400 runs). The tick of a free casual player (median):

| Day | 1 | 7 | 14 | 30 | 60 | 90 | 180 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Free casual, proposal | 0.60 | 0.81 | 0.89 | 0.99 | 1.14 | 1.18 | 1.25 |
| Free regular (78 tickets a day) | 0.65 | 0.88 | 0.96 | 1.12 | 1.20 | 1.20 | 1.30 |

A spender buys Super Epic spins at 2.33 tickets a R$ (the 350 pack). The median tick after the spend:
- 500 R$ (4 spins): 0.93.
- 2,000 R$ (14 spins): 1.17.
- 6,000 R$ (56 spins): 1.40.

Compare the 6,000 R$ spender with a free casual player of the same age. The ratio is 1.42x at day 30, 1.23x at day 60, 1.19x at day 90 and 1.12x at day 180. The 2,000 R$ spender is 1.19x at day 30. So a normal spender stays inside the limit. Only the full 6,000 R$ loadout breaks it, and only in the first 60 days. A free player reaches the 0.92 "typical" tick at about day 20.

The gap has three parts. The pet adds 0.2 (Rare 0.5, Legendary 0.7). The gear adds 0.25 over a Rare and a Common item. The collection adds 0.105 over a typical player. The maximum tick must be 1.15 or less when the typical tick is 0.92.

**Fix (option E, Config only, recommended):** keep the pet ladder, make the gear and the collection flat.

| Key | Proposed | Option E |
| --- | --- | --- |
| `Passive.Pet` | 0.4 / 0.5 / 0.6 / 0.7 | 0.4 / 0.5 / 0.6 / 0.7 (same) |
| `Passive.Gear` | 0.05 / 0.075 / 0.10 / 0.15 | 0.05 / 0.05 / 0.05 / 0.05 |
| `Passive.Collection` | 0.01 / 0.015 / 0.02 / 0.025 | 0.01 / 0.01 / 0.01 / 0.01 |
| `Passive.CollectionMax` | 0.2 | 0.1 |

Result of option E:
- Ticks: starter 0.60, typical 0.88, maximum 1.10.
- Maximum against typical 1.25 (at the limit). Maximum against starter 1.83. Legendary set against Common set 1.43. Each kind's Legendary against its Common: pet 1.75, gear 1.0.
- The 6,000 R$ spender is 1.22x a free casual player at day 30 and 1.10x at day 60.
- Minutes to the cap: typical 57, maximum 45.
- A rarer pet still gives more aura (R-0067 criterion 1 is met). The collection cap is 10 pets, which a free casual player reaches near day 35 on the Basic wheel.

For margin below 1.25, set `Pet.Legendary = 0.65` as well: the maximum is then 1.05, which is 1.19x typical and 1.75x starter. This is a product choice. I recommend E first.
Option B also gives 1.25x but flattens the pet ladder too much. Its values: pet 0.4 / 0.45 / 0.5 / 0.55, gear 0.05 / 0.06 / 0.07 / 0.08, collection 0.01 / 0.012 / 0.015 / 0.02, cap 0.15.
If Daniel and the PO prefer the proposal as written, they must accept 1.52x for light days in writing. Policy PA-3.7 says to flatten by Config in that case.

## F2 (Minor). The collection cap is later than the proposal says

The proposal says the collection cap is reached at about 12 pets. That holds only on the Super Epic wheel (mean 0.018 a pet, so 11.2 pets). A Basic-wheel pet averages 0.012, so the 0.2 cap needs about 17 pets not worn. The simulation (starter included, duplicates refunded):

| Free player | 8 pets | 12 pets | Collection cap (0.2) |
| --- | --- | --- | --- |
| Casual 43.5 tickets a day, Basic | day 24 | day 40 | day 72 |
| Regular 78 tickets a day, Basic | day 14 | day 22 | day 40 |
| Casual, Super Epic only | day 98 | day 171 | day 196 |

The new pets per day are about 0.28 for a casual player and 0.5 for a regular player. The claim of 0.4 sits between them. Option E (cap 0.1 at 10 pets) removes the gap.

## F3 (Major). The title ladder is 2 to 3 times too slow with battles off

The ladder (`Config.Aura.Titles`, 500 to 100,000) has a ceiling of 200 a day in its design, with battle aura. With battles hidden, the 30-minute daily player earns about 40 a day, not 103. Median days to each rung (option E ticks, 60 runs, 10 aura at the start):

| Profile | Rung 1 (500) | Rung 2 (1,000) | Rung 3 (2,000) | Rung 5 (6,000) | Rung 6 (10,000) | Rung 10 (100,000) |
| --- | --- | --- | --- | --- | --- | --- |
| Daily 10 min | 32 | 61 | 115 | 313 | 511 | 5,008 |
| Daily 20 min | 16 | 31 | 58 | 157 | 256 | 2,317 |
| Daily 45 min | 8 | 15 | 27 | 73 | 117 | 1,049 |
| Daily 120 min (at the cap) | 5 | 10 | 20 | 60 | 100 | 1,000 |
| Weekly 15 min | 148 (22 visits) | 281 | 533 | 1,457 | 2,388 | never |
| Weekly 45 min | 50 (8 visits) | 99 | 183 | 505 | 813 | never |

The earlier report, with battles on, gave the first title on day 5 for a daily 30-minute player. It gave 78 and 29 days for the weekly 15 and 45-minute visitors. A first title on day 16 for a 20-minute player fails "casual players progress steadily". The 10-minute player waits a month.

**Options for Daniel (not applied):**
- A. Keep the ladder. First title on day 16 (20 min a day). Aura God only for an at-cap daily player after 2.7 years.
- B (recommended). Multiply every rung by 0.4. `Titles = { 200, 400, 800, 1400, 2400, 4000, 9200, 15200, 24000, 40000 }`. No code change. Days to rungs 1, 2, 3, 5, 6 and 10:
  - Daily 20 min: 7 / 13 / 25 / 67 / 107 / 953.
  - Daily 10 min: 14 / 26 / 49 / 133 / 213 / 2,008.
  - Daily 45 min: 4 / 7 / 12 / 32 / 51 / 443.
  - Daily at the cap: 2 / 4 / 8 / 24 / 40 / 400.
  - Weekly 45 min: rung 1 on day 22 (4 visits). Weekly 15 min: day 64 (10 visits).
  - The smallest gap is 200 and a day adds at most 100. No rung can be skipped.
  - The top rung changes from 100,000 to 40,000. This is Daniel's number. He must decide.
- C. Keep the top and lower only rungs 1 to 4. This leaves odd gaps. I do not recommend it.

The plate tiers (`Config.Aura.Tiers`: 100, 500, 2,000, 10,000) are independent and need no change.

## F4. DailyCap 100 is still right (keep it)

- With battles off, the cap is the only brake. It binds every player at 36 to 83 minutes. It gives the "done for today" moment. The chip already rests at the cap (`AuraChip`, `msg.rest` and `msg.maxed`).
- Do not lower it to 60. A cap of 60 does not change the 10 to 20 minute players, where the gradient problem is. It only slows the 30 minute and longer players. It also pushes the top rung far away.
- Farming: a macro that stands in the venue earns the cap, 100 a day. An honest player with 36 to 83 minutes a day earns the same. The macro gets no ticket, no item and no price.
- Verified in code: `AuraService` and `AuraLedger` never call `addTickets` and never read boost. `MasteryAura` only reads `auraBest`. The hall of fame key is `auraBestBattle`. It stays empty while battles are off.
- Condition: do not point any board, reward or price at shown aura or `auraBest`. If a team adds a board later, an idle account can take the top places.
- The yearly maximum is 36,500 aura per account. An alt cannot transfer anything. Nobody can take or gift passive aura.

## F5. First session

A new profile shows 10 aura (`StartAura`). With the starter pet:
- The first tick (0.6) comes 30 s after the profile loads. The whole number does not change yet.
- The second tick (1.2) shows **+1 at about 60 s**. After that there is +1 about every 50 s.
- A 10-minute first session gains about 12 aura, a 20-minute session about 24.

With no pet worn (old profiles, or today's Config) the first +1 comes at 150 s, and a 10-minute session gains 4. The starter pet is worth keeping.
Old profiles with no pet get DicePup in the inventory but not worn. They earn 0.21, not 0.6, until they wear it. Recommend a one-time "wear your pet" line in Customize, or equip it on load when the Pet slot is empty. The second is a small server change and I recommend it.
The first Basic spin does not change. The standard new player reaches it at 13 minutes (ticket simulator).

## F6 (Minor). Corrections and build notes

- Pet counts: the catalog has 58 pets, with 18 Rare (not 17).
- DicePup stays in the wheel pool. A new player's first Basic spin rolls DicePup 1.2% of the time, which gives only a 5 ticket refund. Either remove DicePup from the pool or accept it. I recommend that you accept it: the loss is small.
- `AuraRules.tickMilli` has no collection term. The builder must keep integer milli-aura (10 per pet, cap 100 under option E). The builder must count each owned pet once. The worn pet does not count. Only ids that exist in the Catalog count. Read the inventory on the server only.
- Specs to update: `tests/specs/aurarules.spec.luau` lines 47 and 48 (the tables) and the AC9 ratio. Add four tests: the collection cap, the worn pet counted once, unknown ids, and a day maximum of 100 under a macro script.
- Seasonal pets: if a limited pet ever counts in the collection, it must add no more than a normal pet of its rarity. Otherwise the collection becomes a "miss it and lose it" pressure.

## F7. Wheel and ticket interaction

- No aura path leads to tickets, and no price keys off aura. The ticket economy is unchanged: 401 checks pass.
- Pets now carry aura, so a spin has more value for the player. Expect more spins per player. This is a ticket sink, not a ticket source. Duplicate refunds (5 / 15 / 40 / 100) stay as they are. A duplicate pet adds nothing to the collection. Refunds do not interact with the aura.
- Restricted accounts (`ShopRestricted`) can spin only with earned tickets (`WheelService`, lines 105 and 106). They get the starter pet free and can reach every rung by earned tickets. They are slower than a spender by 1.25x or less under option E.
- There is no pity rule. None is proposed. The published odds do not change.

## Ethics check

| Line | Result |
| --- | --- |
| No loss-framed pressure | Pass. Aura never falls. There is no streak and no offline earning. The weekly visitor loses nothing. |
| No grinding to exhaustion | Pass. The cap stops earning at 36 to 83 minutes, and the chip rests. There is no daily streak to keep. |
| Purchases separate from play | Pass. No purchase touches aura. Keep aura text off buying surfaces. The pet card and the odds list may show the rate as information only. |
| No pay-to-win | **Conditional pass.** Fails as proposed (1.52x against the earlier 1.25x limit). Passes with option E (1.25x, 1.22x against a free player of the same age at day 30). Boost never touches aura (verified). |
| Paid random items | Conditional pass. Show the aura rate of every pet in the odds list and on the card. Restricted accounts earn it free. No "wear this for more aura" nudge near a spin. |
| Social pressure positive | Pass. There are no takes and no battles. The plate only grows. `auraHidden` stays available. |
| Works for a 9-year-old with no Robux | Pass. The floor is 0.6. A free player reaches 0.9 at about day 20 and the cap of the collection at about day 35 (option E). The first title is day 16 under the old ladder and day 7 under option B. |

## Recommended Config changes (for the main session, not applied)

```
Config.Aura.Passive.Pet = { Common = 0.4, Rare = 0.5, Epic = 0.6, Legendary = 0.7 }
Config.Aura.Passive.Gear = { Common = 0.05, Rare = 0.05, Epic = 0.05, Legendary = 0.05 }
Config.Aura.Passive.Collection = { Common = 0.01, Rare = 0.01, Epic = 0.01, Legendary = 0.01 }
Config.Aura.Passive.CollectionMax = 0.1
Config.Aura.Passive.DailyCap = 100            -- unchanged
Config.Aura.Titles = { 200, 400, 800, 1400, 2400, 4000, 9200, 15200, 24000, 40000 }   -- Daniel decides (F3)
```

Simulator result: ticks 0.2 / 0.6 / 0.88 / 1.10. Maximum against typical 1.25. First title on day 7 (20 min a day). Aura God at 400 days (at the cap) to 953 days (20 min a day) under the 40,000 ladder.
Also equip DicePup on load when the Pet slot is empty. Show the rate on every pet card.

## Assumptions this rests on (and how to measure them)

| Assumption | Why it is a guess | Event that replaces it |
| --- | --- | --- |
| Online time equals earning time (100%) | True in code (no activity check), but sessions of 10, 20, 45 and 120 minutes are guesses | `aura_session{minutesOnline, ticks, capReached, minutesToCap}` (today only `AuraPassiveDay` fires, and only at the cap) |
| Tickets a day: 43.5 casual, 78 regular | From `Economy.ASSUMPTIONS` | the existing ticket analytics, per day |
| Players equip the best item in each slot and spin only the Basic wheel | Real players pick looks. This overstates the free player's tick and so understates the gradient | `pet_equipped{rarity}` and `aura_loadout{pet, hat, back, petsOwned}` once a week per active player |
| Spend 2.33 tickets a R$ and all on the Super Epic wheel | Spenders mix wheels and packs | `robux_spend{product}` joined to `wheel_spin{wheel}` |
| 0.28 to 0.5 new pets a day | Model output. The proposal's 0.4 is also a guess | `pet_collection{count}` at the end of each session |
| No macro beyond the 100 cap does harm | The cap bounds it, but prevalence is unknown | share of accounts at the cap 7 days in 7 (`AuraPassiveDay` with the flag `noBattles` now means every capped day) |
| First +1 at about 60 s feels good | Not measured with real children | `aura_first_gain{seconds}` and first-session length |

Not modelled: gifts of pets (none exist in the code), trading (none), seasonal pets, and several humans acting together. Nobody can move aura between accounts.

## Report for the PO (short)

Pass with conditions. Fair-first yes, farming safe yes. The gradient limit (1.25x) is not met as proposed (1.52x for days under 36 minutes). Option E meets it. The title ladder needs the 0.4 rescale or Daniel's explicit acceptance of day 16 for the first title. Keep DailyCap 100.
