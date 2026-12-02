# Economy audit after the launch plan (agent aud-eco)

Date: 2026-12-01 (file named for the audit round). Read-only: no change to `src/`, `Config.luau`, `tests/` or Studio. Scratch Lune scripts ran from `tests/specs/` and were deleted (`git status` shows no test change). Trend brief `docs/trends/economy-analyst.md` is current (review by 2026-12-31). Trends that changed my checks: "model spending as weak", "count return days over 28 days" (I ran a 4-days-a-week casual), "model any pity rule as a published probability modifier". Quality lessons: none of the economy-analyst rows touch these checks (all are art or UI rows). Lenses used: `opengame-depth` (economy, odds, honest pacing, simulated players), `roblox-economy-balancing`, `roblox-policy-compliance` (paid random rewards only), `docs/product/preferences/economy.md` Brief slice.

## Verdict

- Meets fair-first targets: **yes**. `lune run tests/run economy` passes (460 checks). New player first claw spin: 13 min (7 min with quests and gift, 6 min on the solo-cabinet path).
- Safe against farming: **yes**. Ceilings did not rise: solo pool 90, versus cap 60, a colluding pair 120 with the cap, a scripted 24-hour farm 90, a co-op practice farm 90. The four new games add no faucet above those caps.
- The weak spot is the long game, not the first hour. A casual player has 5 pets at day 7 and the Pet Book (147 pets) cannot reach 100% for anyone in 400 days. No published pity rule exists yet, although Daniel chose one (R-0048).

## What is already planned (do not re-propose)

- R-0048 (ticketed): shared pool, mastery track, **published pity rule with a target item**. The pool and the mastery track are built. The pity rule is not: `grep -i pity src/` finds nothing.
- R-0070 (built): pets only and the Pet Book. R-0071 (built): 90 pets. R-0073 (built): 4 new games. R-0074 (built): claw machines (a reveal only: "server rules, prices and odds do not change").
- Earlier reports I rely on: `docs/reviews/pets-only-economy.md`, `docs/reviews/coop-games-economy.md`, `docs/reviews/economy-funnel-2026-11-13.md`.

## Numbers now

Pool as built (scratch count of `Catalog.pool(nil)`): Common 49, Rare 46, Epic 33, Legendary 19 = **147 pets**. Claws (`Config.Wheels`): Basic 50 tickets (70/25/4.5/0.5), Epic 100 (40/40/17/3), Super Epic 250 (10/40/38/12). Duplicate refunds 5/15/40/100. Season claw closed (`Season.Open = false`). Products: 100 tickets for 50 R$, 350 for 150 R$ (`Config.Products`). Snacks cost 5 to 12 tickets for 8 uses (`Snacks.luau`). Income ceiling a day: 90 solo + 60 versus + 10 quests + 15 gift = 175 (weekly 30 extra).

### Tickets per minute per game (simulator, one play, skill 1.0)

| Game | Tickets / play | Minutes / play | Tickets per minute | Pays through |
| --- | --- | --- | --- | --- |
| Basket Toss | 13.0 | 1.0 | 13.0 | pool (share 20) |
| Run and Escape | 12.0 | 1.5 | 8.0 | pool |
| Snack Drop | 8.0 | 1.3 | 6.2 | pool |
| Mole Mallet (new) | 5.0 | 1.0 | 5.0 | pool (share 20) |
| Fizz Float | 5.0 | 1.0 | 5.0 | pool |
| Snake | 6.0 | 2.0 | 3.0 | pool |
| Mountain Racers | 3.5 | 1.9 | 1.8 | versus cap |
| Four in a Row | 6.5 | 4.0 | 1.6 | versus cap |
| Bottle Splash Team (new, pair) | 3.0 | 2.0 | 1.5 | versus cap + CoopSteps |
| Snack Tray Tilt (new, pair) | 3.0 | 2.0 | 1.5 | versus cap + CoopSteps |
| Spell Volley (Bagel Tennis) | 4.5 | 3.0 | 1.5 | versus cap |
| Brick Buddies | 4.0 | 4.0 | 1.0 | versus cap + CoopSteps |
| Mancala | 5.0 | 5.0 | 1.0 | versus cap |
| Checkers | 5.0 | 6.0 | 0.83 | versus cap |
| Tower Stack Together (new, pair) | 2.0 | 3.0 | 0.67 | versus cap + CoopSteps |
| Co-op practice (one player) | 2.0 | 4.0 | 0.50 | pool (share 10) |

Source: scratch run of `Economy.simulate` with `Economy.ASSUMPTIONS` (play length, score and win rate are guesses). The spread is 20 to 1 between the best and worst game.

### Time to the first claw prize (simulator profiles, minutes of play)

| Player | Basic claw (50) | Epic claw (100) | Super Epic claw (250) |
| --- | --- | --- | --- |
| New, solo cabinets (S1 hint) | 6 | 15 | 46 |
| New, mixed games | 13 | 30 | 83 |
| New, mixed, with quests and gift | 7 | 19 | 59 |
| New at 0.6x skill | 16 | 40 | 118 |
| New at 0.6x skill, with quests and gift | 13 | 26 | 72 |
| Casual 20 min a day (no grant) | 27 | 46 | 111 |
| Casual, with quests and gift | 18 | 33 | 69 |

The first prize is a Common 70% of the time on the Basic claw. Median day of the first Epic-or-better pet (Monte Carlo, 400 players, seed 7, spend at 100 tickets on the Epic claw): casual daily day 8, regular day 4, heavy day 3.

### Time to the full Pet Book (147 pets)

Income a day with quests and gift: casual 64, regular 99, heavy 165. "Pets owned" is the Monte Carlo median (400 players, Epic claw at 100 tickets, duplicates refunded). "Day to share" is `Economy.catalogPace` with the catalog set to 49/46/33/19 in a scratch copy.

| Player | Pets at day 7 / 28 / 90 / 180 | Day to 25% / 50% / 80% / 100% |
| --- | --- | --- |
| Casual, plays every day | 5 / 18 / 48 / 80 | 36 / 103 / 372 / more than 400 |
| Casual, 4 days a week | 3 / 11 / 30 / 54 | not run (about 1.75 times slower) |
| Regular (99 a day) | 7 / 25 / 67 / 101 | 23 / 67 / 243 / more than 400 |
| Heavy (165 a day) | 12 / 40 / 93 / 124 | 14 / 40 / 146 / more than 400 |
| Casual, Basic claw only | 9 / 30 / 69 / 93 | not run |

100% is out of reach for every free profile. That is acceptable only if the book never calls 100% a goal (`pets-only-economy.md` finding 2).

### Tickets to one Legendary, by claw (expected, from the odds)

| Claw | Chance per spin | Spins | Tickets |
| --- | --- | --- | --- |
| Basic | 0.5% | 200 | 10,000 |
| Epic | 3% | 33 | 3,333 |
| Super Epic | 12% | 8.3 | 2,083 |

A given Legendary of 19 takes 19 times that. On the Epic claw it is 633 spins, 63,300 tickets, about 27,000 R$ in Medium packs. All 19 Legendaries on the Epic claw take about 2,250 spins (225,000 tickets, about 96,000 R$).

## Sinks and faucets

| Faucet | Per day | Bounded by |
| --- | --- | --- |
| Solo pool | up to 90 | `ArcadePool.Daily` |
| Versus and co-op | up to 60 | `VersusDailyCap` |
| Quests, gift, weekly | 10, 5 to 15, 30 a week | `Config.Quests`, `Config.DailyGift` |
| Duplicate refunds | 5 to 100 a spin | pool ownership (tail: 4.5 per 100 spent at 25% owned) |
| Robux packs | none free | `Config.Products` |

| Sink | Size |
| --- | --- |
| Claws | unbounded (the real sink) |
| Snacks | 5 to 12 tickets, 8 uses, no cap (small) |

Inflation risk: low. The claw is an unbounded sink and no faucet is uncapped. The risk is the other way: too few goals between the first pet and the first Epic.

## Findings (ranked by impact against effort)

### 1. No published pity rule: bad luck has no ceiling (H impact, M effort, **Risk high**)

- **Now:** none. `grep -i pity src/` is empty. R-0048 criterion 3 asks for one. With the Epic claw at 3%, 17% of a casual player's runs have no Legendary at day 90 (57% at day 28). A casual who plays 4 days a week has 41% with none at day 90 and 16% at day 180 (scratch Monte Carlo, 400 players). A paying child has no ceiling on the price of a Legendary either: 3,333 tickets on average, no upper limit.
- **Rule:** `player-motivation` step 4 ("always add a pity guarantee so bad luck has a ceiling") and the paid-random policy (publish every odds modifier).
- **Change:** a per-claw counter of spins since the last Legendary. At `Config.Pity = { Basic = 80, Epic = 40, SuperEpic = 16 }` spins the next prize is a Legendary (all three are 4,000 tickets). The counter resets on any Legendary. Publish it in the odds list ("a Legendary is guaranteed within 40 spins").
- **Result (analytic, geometric tail):** the effective Legendary rate on the Epic claw goes from 3.0% to 4.3% (mean 23.5 spins). Basic goes from 0.5% to 1.5% per spin (mean 66 spins). Super Epic goes from 12% to 14% (mean 7.0 spins). Scratch Monte Carlo with a 30-spin Epic pity: casual daily none at day 90 17% to 0%; casual 4 days a week 41% to 0%; median first Legendary is about the same (day 35 to 41, noise). The pity mostly cuts the tail.
- **Cost of the change:** about 40% more Legendaries on the Epic claw. If Daniel wants Legendaries as rare as now, use 60 spins (3.8%). The R-0048 variant (the player picks the target Legendary when the meter fills) bounds the full set at 19 x 4,000 = 76,000 tickets instead of the 225,000 expected.
- **Risk:** the counter is saved state (`ProfileSchema`, `DataService`), the roll is in `WheelService`, and the odds list shows a new line. Risk high: Opus review plus a re-review.

### 2. The simulator still counts 57 pets, so its Pet Book pace is wrong by a factor of 2.6 (H impact, S effort, low risk)

- **Now:** `Economy.QUEST_ASSUMPTIONS.catalog = { Common = 19, Rare = 18, Epic = 13, Legendary = 7 }` (`tests/lib/economy.luau:74`). The live pool is 49/46/33/19 (scratch count). The committed report says casual reaches 50% on day 39 (with quests and gift). The real figure is day 103. This was `pets-only-economy.md` finding 1, to be fixed when `pets-90` landed. It has landed (R-0071 built) and the constant is unchanged.
- **Rule:** a balance model must read the live content. A stale model gives false comfort at the 2 to 3 hour wall.
- **Change:** set the catalog to `{ Common = 49, Rare = 46, Epic = 33, Legendary = 19 }`. Better, read it from `Catalog.pool(nil)` in the spec so it cannot go stale again. Add one sim profile that plays the four new games (Mole Mallet, Bottle Splash, Snack Tray, Tower Stack): today no profile mix names Mole Mallet and the three co-op games run only in spec checks.
- **Result:** the committed table shows casual 50% at day 103, 80% at day 372. Add a spec check that the sim catalog equals the live pool count.

### 3. Five games give no mastery XP and four never count for the daily "arcade" goal (M impact, S effort, normal risk)

- **Now:** `Config.Mastery.Tracks` lists 10 games. Fizz Float, Mole Mallet, Bottle Splash, Snack Tray and Tower Stack are missing, so `MasteryRules.grant` returns nil for them (`MasteryRules.luau:187`). `Config.Quests.Arcade` lists Fizz Float but not Mole Mallet, Bottle Splash, Snack Tray or Tower Stack, so "Play 2 arcade games" ignores them. Quest score goals exist for four old games only.
- **Rule:** R-0048 criterion 1 and 4: "playing a lot never pays nothing" and "any later game joins the shared pool and the mastery track". After the 90 pool is empty, a Mole Mallet round pays 0 tickets and 0 XP. Mastery code says "Fizz Float joins Tracks when it ships". It has shipped.
- **Change:** add the five ids to `Config.Mastery.Tracks` (10 to 15, under `MaxSavedTracks` 24). Add Mole Mallet, Bottle Splash, Snack Tray and Tower Stack to `Config.Quests.Arcade`. Add a mastery-spec check that every game in `GameRegistry` has a track.
- **Result:** every game gives XP at 10 a minute; no ticket number moves.

### 4. Super Epic wins announce to the whole server at a 12% rate (M impact, S effort, normal risk)

- **Now:** `Config.AnnounceRarities = { Legendary = true }` applies to every claw. On the Super Epic claw 1 spin in 8.3 is a Legendary, so one buyer can post an announcement every minute or two (`WheelService.luau:59`, 4 s after the spin). The comment says announcements are only for genuinely rare wins.
- **Rule:** `player-motivation` step 4 ("keep them for genuinely rare moments") and ethics check "social pressure must be positive". Frequent announcements advertise a paid random item to the other children in the server.
- **Change:** announce only when the claw's Legendary odds are at most 3%. Add `Config.AnnounceMaxOdds = 3` (percent) and compare it with `wheel.odds.Legendary` in `grant`. Basic (0.5%) and Epic (3%) still announce.
- **Result:** a Super Epic win no longer announces (it was 1 spin in 8.3). The winner still sees the big reveal.

### 5. The Basic claw is the worst value and the cheapest-looking button (M impact, S effort, normal risk)

- **Now:** a Legendary costs 10,000 tickets on the Basic claw, 3,333 on the Epic and 2,083 on the Super Epic (odds table above). A child sees "50" and picks Basic. The Basic-only casual has 30 pets at day 28 (more than the Epic-first player's 18) but a median first Legendary on day 78 and 46% with none at day 90.
- **Rule:** honest pacing (`opengame-depth`: tell the player the real cost of the chase) and the odds-disclosure policy. The odds are shown, but the cost of the chase is not.
- **Change:** show one line on each claw card and in the odds list: "About 10,000 / 3,300 / 2,100 tickets for a Legendary". Compute it from `Config.Wheels` odds in a pure function so it follows any odds change. No odds or price change.
- **Result:** no income change. Players can choose by goal (many pets: Basic; one rare pet: Super Epic).

### 6. Nothing to aim at between pet 5 and the first Epic (M impact, M effort, **Risk high**)

- **Now:** a casual player owns 5 pets at day 7, 18 at day 28 and has a first Epic on day 8. Aura titles help early (200 aura at about day 2, 400 at day 4, 800 at day 8 at the 100 a day passive cap) and the new Pet Book shows progress, but `Config.PetBook` has no milestone reward. A day-7 player has 140 minutes of play behind them (the 2 to 3 hour wall).
- **Rule:** `roblox-economy-balancing` ("watch the 2 to 3 hour content wall"), goal gradient and endowed progress (`player-motivation`).
- **Change:** a non-random milestone at 10, 25, 50 and 100 pets owned: 30, 60, 100 and 200 tickets, claimed once from the Pet Book. Cost: about 390 tickets by pet 100, 2.8 a day for a casual (about 4% of income). Never at 147 ("complete"), and no "you are behind" copy.
- **Result (estimate, not simulated in the repo):** casual reaches pet 10 at about day 14 and pet 25 at about day 36. Run `economy-analyst` again with the catalog fix (finding 2) before the card.
- **Risk:** it grants tickets, so `DataService.addTickets` and a saved "claimed" flag are touched. Risk high.

### 7. Basket Toss pays 13 tickets a minute, 2.6 times the next game (M impact, S effort, **Risk high**, measure first)

- **Now:** 13.0 tickets per minute (`pointsPerTicket = 3`, assumed score 40) against 5.0 to 8.0 for the other solo games (table above). The pool (90 a day) fills in about 12 minutes on Basket Toss alone, with the 20-ticket full-rate share used first. Solo shares add to 140 against the pool of 90, so a player who samples every cabinet empties the pool by the fifth game and the new Mole Mallet round can pay 0 (`coop-games-economy.md` finding 4).
- **Rule:** keep solo rates inside the 3 to 8 a minute band so no game dominates the pool. `coop-games-economy.md` already said "Basket Toss at 13 tickets per min is a model value. Check it live."
- **Change:** measure the live median score. If it is above 25, set `Config.Payouts.BasketToss.pointsPerTicket = 5` (13 to 8 a minute). No pool number moves. Basket Toss is a client-replay game, so a payout change is Risk high.
- **Result:** a heavy solo player reaches the 90 pool in about 20 minutes rather than 12, so the other cabinets keep paying.

### 8. Co-op pays least, and Tower Stack pays half of its siblings (M impact, S effort, normal risk, measure first)

- **Now:** co-op games earn 0.67 to 1.5 tickets a minute against 5 to 13 for solo (table above). A pair needs 57 minutes to reach the 60 cap, so the cap never bites an honest pair. Tower Stack at 0.67 is 45% of Bottle Splash and Snack Tray (1.5). The 20 floors a round is a guess.
- **Rule:** the main aesthetic of the venue is fellowship (`player-motivation`). The economy must not tell a friend pair that the solo cabinet is 5 times better. `economy-funnel-2026-11-13.md` made the same point for board games and is still open.
- **Change:** log the real floors a round. If the median is under 20, set `Config.Payouts.TowerStack.perTenFloors = 2` (keep `maxTickets = 6`): 20 floors then pays 4 tickets and 1.33 a minute. Leave the other co-op numbers. The "together" quest slot (4 tickets) stays the main co-op bonus.
- **Result:** the versus cap still holds at 60. A typical pair reaches it in about 45 minutes.

### 9. Passive aura needs no activity (L impact, S effort, normal risk)

- **Now:** the passive tick runs every 30 s for every connected player, up to 100 aura a day (`Config.Aura.Passive`; `AuraService.luau` reads no activity). At the Legendary pet tick of 0.9 the cap takes 111 ticks, 56 minutes of standing still. Aura titles are the prestige ladder (200 to 40,000).
- **Rule:** prestige should follow play. The loss is small: aura pays no tickets and gives no power.
- **Change:** pay a tick only if the player moved, sat or finished a match in the last 5 minutes (`Config.Aura.Passive.ActiveWindowSeconds = 300`). No effect on honest play.
- **Result:** an AFK account earns 0 aura. Other numbers do not move.

### 10. Policy and ethics check, no change needed (informational)

- Paid random items: pass. Every claw prize shows with its odds from the same pool the roll uses (`review-policy-odds.md`). The restricted path (`ShopRestricted`, earned tickets only) is intact in `WheelService.luau:103-107`. Refunds from paid tickets stay paid. No boost product exists in `Config.Products`, so no boost odds change needs disclosure.
- When finding 1 lands, the pity counter is an odds modifier and must be in the published odds, as the trend brief says.
- The claw reveal never fakes a near miss (`Config.ClawReveal`, R-0074). Pass.

## Recommended Config changes (keys and values)

```
-- Finding 1 (new keys, Risk high): Config.Pity = { Basic = 80, Epic = 40, SuperEpic = 16 }
-- Finding 3: Config.Mastery.Tracks += FizzFloat, MoleMallet, BottleSplash, SnackTray, TowerStack
--            Config.Quests.Arcade += MoleMallet, BottleSplash, SnackTray, TowerStack
-- Finding 4 (new key): Config.AnnounceMaxOdds = 3
-- Finding 7 (after live data): Config.Payouts.BasketToss.pointsPerTicket = 5
-- Finding 8 (after live data): Config.Payouts.TowerStack.perTenFloors = 2
-- Finding 2 (tests/lib/economy.luau): QUEST_ASSUMPTIONS.catalog = { Common = 49, Rare = 46, Epic = 33, Legendary = 19 }
```

No wheel odds, wheel price, pool or cap changes are needed. `ENFORCE_FAIR_FIRST` is already `true` in `tests/specs/economy.spec.luau`.

## Assumptions this rests on

| Guess | Where | Event that replaces it |
| --- | --- | --- |
| Play length, score and win rate per game | `Economy.ASSUMPTIONS` | `match_finished { game, seconds, tickets, units }` (units: floors, trays, waves, boops, points) |
| Players return every day | my Monte Carlo ran daily and 4 days a week; the committed sim assumes daily | `day_return` per profile over 28 days |
| Spend rule: Epic claw at 100 tickets | my Monte Carlo. `pets-only-economy.md` used a best-value rule and got a first Legendary at day 82 for casual (59 a day), I got day 35 to 37 daily and 71 at 4 days a week | `WheelPrize` exists (wheel, rarity, new or duplicate). Add `balance` before the spin |
| Spend is weak | trend brief | `purchase` events and the share of spend in the first 10 minutes |
| Floors a round in Tower Stack (20), waves (3), trays (3) | `Economy.ASSUMPTIONS` | the same `match_finished` event |
| Pets d7 / d28 / d90 / d180 | Monte Carlo seed 7, 300 to 400 players, so noise is about 2 days | share of players with N pets at day 7 and day 28 |

## Top 5

1. Publish a pity rule (R-0048): H impact, M effort, Risk high.
2. Fix the sim catalog to 147 pets and add a new-games profile: H impact, S effort.
3. Add the five missing games to Mastery tracks and the arcade quest list: M impact, S effort.
4. Stop server announcements for Super Epic Legendary wins (`AnnounceMaxOdds = 3`): M impact, S effort.
5. Show "tickets for a Legendary" on each claw card (10,000 / 3,300 / 2,100): M impact, S effort.
