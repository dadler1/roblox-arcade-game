# Economy report: daily gift (card B1b, 7 stamps, 5/5/5/5/5/5/15)
Date: 2026-11-01 · Pack: `docs/cards/daily-gift.md` · Trends: `docs/trends.md` is current (review by 2026-12-31). Two trend lines changed what I checked: "count return days over 28 days" (I added a 28-day gift value by play days a week) and "model spending as weak" (no number here depends on Robux; the gift is earned Gameplay tickets, and the fair-first targets hold with the gift at 0% claimed). The 10-minute-day lower bound is the one tension (finding 5).

Method: `lune run tests/run economy` first (230 checks pass, `ENFORCE_FAIR_FIRST = true`). Then scratch specs under `tests/specs/` (deleted afterwards; `src/` and `tests/` otherwise untouched) with `Config.DailyGift.Rewards = {5,5,5,5,5,5,15}` swapped in through a copied Config and an overridden `Economy.giftReward`. Expected-value model, 28-day horizon for income shares, 400 days for catalog pace.

Note on the current tree: `tests/lib/economy.luau` already reads `Config.DailyGift` through `Economy.giftReward` (the `QUEST_ASSUMPTIONS.gift` table is already gone). It reads the draft keys `Reward` and `LastReward`; only that function needs to change (section 2).

## Verdict
- **Meets fair-first targets: yes, with the gift and also with the gift at 0% claimed.** The gift only moves the new player's first Basic spin earlier. Casual earns a Basic spin every 0.84 days with quests and gift (0.95 quests only, 1.30 play only), against a target of 2.
- **Safe against farming: yes.** One claim and at most 15 tickets per account per UTC day, 45 per 7 claims, outside every other cap. The worst-case numbers do not change: 165 / 175 / 205 a day and 1,195 a week (they already counted the gift).
- **One thing to change: the proposed 35% "quests plus gift" retune trigger is too tight.** The model's own baseline sits at 35.0% for the casual profile, 37.5% for the 45-minute board gamer and 39.6-43.9% for 0.6x-skill players, so the trigger fires on day one of real data. Recommend 50% (section 7).

## (1) First Basic spin for a new player
Minutes of play, welcome grant 20 included. The gift is counted at the first counted match (the sim pays it after the first play; the real player taps Claim a few seconds later). Simulator grain is one play, so figures are good to about one play.

| Profile | None (today) | Gift only | Quests only (sim: paid at 8 min) | Quests + gift (sim) |
|---|---|---|---|---|
| New player, mixed games | 14.2 | 13.0 | 13.0 | 13.0 |
| New player 0.6x skill, mixed | 19.1 | 16.1 | 14.2 | 13.0 |
| New player, solo cabinets (S1 hint) | 5.7 | 4.2 | 5.7 | 4.2 |

- **Does the time change? Yes, only earlier.** The gift is +5 on the first play (minute 2 for Snake), which is 10% of a Basic spin. Mixed 14.2 to 13.0; slow 19.1 to 16.1; solo 5.7 to 4.2.
- **Slow player: margin against the 20-minute target grows from 0.9 to 3.9 minutes** with the gift (and to about 7 with quests). Without the gift or quests the margin was under one minute, so the gift helps the tightest fair-first target.
- **Not load-bearing.** If a new player never taps Claim, the row is the "None" column, and every target still passes (that column is what the spec enforces today).
- **The sim's quest column is coarse** (it pays all three goals at minute 8). With the real starter set (Play slot +3 on the second different game, as in `docs/reviews/x2-quest-board-economy.md`) plus the gift I counted by hand from the per-play totals: mixed player about 7 minutes (20 + 6 + 4.5 + 5 gift + 3 Play slot + 13 at minute 7 = 51.5, 1.5 tickets over the line), 9 minutes if the mog is taken first; slow player about 14 (15 with the mog first); solo player 4.3 to 6.3. All inside 20.
- **The pack's "first Basic spin under 10 minutes" tripwire is already tripped.** The solo path is 5.7 minutes with no quests and no gift, and the mixed path is about 7 minutes with the starter set and gift. A tripwire the baseline trips is not an alarm. It is a generosity watch, not a defect (fair-first only sets the 20-minute upper bound). If real data says it matters, the lever from the X2 report applies: lower `Config.Quests.StarterHeadStart` first; do not cut gift step 1.

Casual days per Basic spin (28-day average, weekly 30): play only 1.30; quests only 0.95; quests + gift 0.84. At 0.6x skill with the casual mix: 1.89 play only, 1.23 quests only, 1.06 with the gift. Target 2: met everywhere.

## (2) Exact test changes (tests/lib/economy.luau and tests/specs/economy.spec.luau)
Config key rename first (main session, `src/shared/Config.luau`, per the card): `Reward = 5`, `LastReward = 15` become `Rewards = { 5, 5, 5, 5, 5, 5, 15 }`, plus `CycleTotal = 45` and `DayCeiling = 15`. `GiftRules.rewardFor(step)` becomes `Config.DailyGift.Rewards[step]`.

**tests/lib/economy.luau** (the only change; `simulate` and `catalogPace` already call `Economy.giftReward`, and `QUEST_ASSUMPTIONS.gift` no longer exists, so nothing else moves):
```lua
function Economy.giftReward(Config: any, claim: number): number
	local rewards = Config.DailyGift.Rewards
	return rewards[(claim - 1) % #rewards + 1]
end
```
Also update the comment above `QUEST_ASSUMPTIONS` (lines 52-56): "The gift is Config.DailyGift.Rewards, one entry per step". Optional but useful: add to the table `simulate` returns `giftShare = if earned > 0 then giftTotal / earned else 0` next to `questShare` (it already has `giftTotal`; the spec can also compute `r.giftTotal / (r.total - r.grant)` with no lib change).

**tests/specs/economy.spec.luau**
1. Line 150: `local giftMax = Config.DailyGift.DayCeiling`.
2. Lines 152-163 (the GiftRules cross-check): keep. Change the last line to `t.equal("a gift cycle pays CycleTotal", cycle, Config.DailyGift.CycleTotal)`.
3. Add after it:
```lua
do
	local G = Config.DailyGift
	local sum, biggest, wholePositive = 0, 0, true
	for _, reward in G.Rewards do
		sum += reward
		biggest = math.max(biggest, reward)
		wholePositive = wholePositive and reward > 0 and reward == math.floor(reward)
	end
	t.equal("one gift reward per step", #G.Rewards, G.Steps)
	t.equal("the gift rewards add up to CycleTotal", sum, G.CycleTotal)
	t.equal("a gift cycle pays 45", G.CycleTotal, 45)
	t.equal("the biggest gift reward is DayCeiling", biggest, G.DayCeiling)
	t.equal("no gift day pays more than 15", G.DayCeiling, 15)
	t.check("every gift reward is a positive whole number", wholePositive)
	-- Any 7 consecutive claims pay CycleTotal, whichever step they start on.
	for first = 1, G.Steps do
		local week = 0
		for claim = first, first + G.Steps - 1 do
			week += Economy.giftReward(Config, claim)
		end
		t.equal(("7 gift claims from claim %d pay CycleTotal"):format(first), week, G.CycleTotal)
	end
	-- Pin the worst cases so a retune of any number shows up here.
	local dayBase = capTotal + versusCap + Config.Quests.DailyCeiling
	t.equal("worst normal day", dayBase + G.Rewards[1], 165)
	t.equal("worst gift step-7 day", dayBase + G.DayCeiling, 175)
	t.equal("worst day with the weekly goal too", dayBase + G.DayCeiling + Config.Quests.Weekly.reward, 205)
	t.equal("worst week", 7 * dayBase + Config.Quests.Weekly.reward + G.CycleTotal, 1195)
end
```
   (`capTotal` and `versusCap` are defined above line 150, so the block works there. If `Weekly.reward` goes to 20, the two weekly figures become 195 and 1,185.)
4. In the per-profile loop, add `t.check(("%s day %d gift stays within DayCeiling"):format(key, d), r.perDayGift[d] <= Config.DailyGift.DayCeiling)`, and after the loop `t.check(key .. " gift pays at most CycleTotal in a week", giftWeek <= Config.DailyGift.CycleTotal)` (sum `r.perDayGift` over the 7 days, as `week` does for quests).
5. Replace the 30%-only trigger loop with both (section 7): keep `questShare <= 0.3`, add `questShare + r.giftTotal / (r.total - r.grant) <= 0.5`.
6. Add the claim-rate guard (section 5): a copy of `Config` whose `DailyGift.Rewards` are halved must still pass the casual 2-day Basic spin target. Optional; the "gift at 0%" case is already the unmodified `casual` profile, which the existing target covers.

`ENFORCE_FAIR_FIRST` stays `true`; the rebalance has landed and every target passes.

## (3) Ceilings including the gift
Solo caps 90 (4 cabinets at 20 plus Mountain Racers practice 10) and versus cap 60 give 150. Quests 10 a day, weekly 30, gift 5 on steps 1-6 and 15 on step 7.

| Case | Before | Now |
|---|---|---|
| Normal day (150 + 10 + 5) | 165 | **165** |
| Step-7 day (150 + 10 + 15) | 175 | **175** |
| Step-7 day that also pays the weekly (150 + 10 + 15 + 30) | 205 | **205** |
| Calendar week (7 x 160 + 30 weekly + 45 gift) | 1,195 | **1,195** |
| Same with weekly 20 | 195 / 1,185 | 195 / 1,185 |

- **Nothing changes**, because the earlier numbers already included the provisional gift. The simulator profiles stay far below them (the hardest, the arcade grinder with quests and gift, earns 90 + 10 + 5 to 15 + weekly).
- **Welcome grant** (20, once): a new account's first day tops out at 185 (150 + 10 + 5 + 20; the weekly goal cannot pay on day 1), its first week at 1,215.
- **Boost:** the 2x boost multiplies payouts inside `TicketService` and `PayoutRules` only. Gift tickets go straight through `DataService.addTickets`, so the boost does not touch them.
- **Gift tickets move no cap record**, so they cannot be traded against the solo or versus caps (card Decision 15).
- **Footnote on windows:** day numbers are UTC, caps are rolling 24-hour windows. A player who plays across UTC midnight can take two gift claims in a few minutes: at most 20 (steps 6 + 7, or 7 + 1), not 30. Rolling 24 hours: 150 + 20 quests + 20 gift + one weekly 30 = 220. A rolling 7-day window can touch 8 UTC days (8 claims, at most 60). This is the same two-day effect the quest board already has, one claim a day number per account, and is not a farming route.

## (4) Gift share and 28-day value
Income per play day, 28-day average, playing every day, weekly 30 (weekly 20 in brackets):

| Profile | Play | Quests | Gift | Total | Gift share | Quest share | **Quests + gift** | Days per Basic spin |
|---|---|---|---|---|---|---|---|---|
| Casual 20 min | 38.5 | 14.3 (12.9) | 6.43 | 59.2 (57.8) | **10.9%** (11.1) | 24.1% (22.2) | **35.0%** (33.4) | 0.84 (0.87) |
| Casual 0.6x skill, same mix | 26.5 | 14.3 | 6.43 | 47.2 | 13.6% | 30.3% (28.1) | 43.9% (42.1) | 1.06 |
| Board gamer 45 min | 34.5 | 14.3 | 6.43 | 55.2 | 11.6% | 25.9% | 37.5% | 0.91 |
| Arcade grinder 120 min | 90.0 | 14.3 | 6.43 | 110.7 | 5.8% | 12.9% | 18.7% | 0.45 |
| New player 0.6x (sim profile) | | | | | 12.3% | 27.4% | 39.8% | |

- **The spec's "about 10% for casual" is right** (10.9%). Heavy players get 6%: the gift is a casual and newcomer income, as intended.
- **Combined share against the triggers.** Quests alone against the 30% trigger: casual 24.1%, but the 0.6x casual is 30.3% with weekly 30 (28.1% with weekly 20); that run is stricter than the 28.5% in the X2 report because its mix has fewer high-scoring cabinets. Combined against the proposed 35%: the plain casual profile is 34.96%, a rounding error under the line, and everyone slower is over it. Fix in section 7.
- **28-day return value of the gift** (claims = play days; the strip only moves on a claim, so a part-time player never gets a "full cycle" they did not play):

| Play days a week | Claims in 28 days | Gift tickets | Basic spins | Per claim | Stamp 7 first reached |
|---|---|---|---|---|---|
| 7 | 28 | 180 | 3.6 | 6.43 | week 1 |
| 5 | 20 | 120 | 2.4 | 6.00 | week 2 |
| 4 | 16 | 100 | 2.0 | 6.25 | week 2 |
| **3** | **12** | **70** | **1.4** | 5.83 | week 3 |
| 2 | 8 | 50 | 1.0 | 6.25 | week 4 |
| **1** | **4** | **20** | **0.4** | 5.00 | never inside 28 days |

  A 3-days-a-week player gets 70 (one full cycle of 45 plus five more stamps at 5), not 45 x 4. For scale, that same player's quests are worth about 240 in 28 days (10 a day on 12 days plus four weeklies at 30), so the gift is a small top-up (about 22% of quests plus gift), which fits its role as a reason to come back rather than a pay rise. The weak spot is the once-a-week player: a flat 5 a visit and no stamp 7 for 7 weeks. That is acceptable (nothing is lost, nothing shown), and it is what Metric 3 on the card measures.
- **Return-day incentive in absolute terms.** 5 tickets is 10% of a Basic spin and about 2.6 minutes of a casual player's ticket rate (38.5 over 20 minutes). It is a nudge, not a bribe, and the three-play-day weekly goal and the 10-ticket daily quests add the larger pull.

## (5) Claim rate below 100%
The step moves only on a claim, so a claim is always worth the average 45 / 7 = 6.43. Income per play day is claim rate x 6.43. At 70%: gift 4.50 a day (versus 6.43), casual total 57.3 (versus 59.2, minus 3.2%), Basic spin every 0.87 days (versus 0.84), gift share 7.9%, combined 32.8% (casual) and 41.5% (0.6x). Catalog pace at 70% (quests + gift, 80%): casual day 93 (90 at 100%, 101 with no gift), regular 55, grinder 49, heavy 37, 33. **Claim rate does not matter to fair-first**; it matters to the gift's job (return days), which is Metric 2 on the card. The automatic-payment fallback (under 70%) changes the numbers back to the 100% rows, and changes no ceiling.

## (6) Alt accounts and collusion
**Confirmed safe.** A 15-second solo cabinet game is enough to make a gift ready, so an alt can claim 5 to 15 tickets a day for almost no play. Nothing can move them out: `grep` of `src/` finds no transfer, trade or send-tickets path, and tickets and cosmetics are bound to the account. An alt adds only its own 45 a week (plus 20 once for the welcome grant) to itself, and the main account gains nothing. The existing 2-account versus-collusion route (120 a day for the pair, 60 each with the versus cap) is unchanged and does not touch the gift. The gift goes through `addTickets` with the Gameplay reason, so restricted accounts keep the earned-tickets path as for quests.

## (7) Config recommendations
- **Keep:** `Config.DailyGift.Rewards = { 5, 5, 5, 5, 5, 5, 15 }`, `CycleTotal = 45`, `DayCeiling = 15`. Reasons: a fair-first newcomer gets a faster first Basic spin and the slow player's margin grows; casual gift share is 10.9%; ceilings are unchanged; stamp 7 at 15 is reachable by a 3-days-a-week player in about week 3; no number is abusable. Do not trade a smaller stamp 7 for a bigger mid-cycle stamp until Metric 3 says part-time players do not reach it.
- **Change the combined retune trigger from 35% to 50% (quests + gift over play + quests + gift).** The baseline is 35.0% (casual), 37.5% (board gamer) and up to 43.9% (0.6x), so 35% would alert on healthy data. 50% means "quests and gift pay more than play itself", which is when the daily goals have started to steer how people play. Keep the 30% trigger for quests alone, and note the 0.6x casual mix is at 30.3% with weekly 30. That is one more reason for the earlier recommendation to set `Config.Quests.Weekly.reward = 20` and `WeeklyCeiling = 20` (28.1% and combined 42.1%). It remains Daniel's call; with weekly 30 the 30% trigger and the 0.6x casual are within 0.3 points.
- **Replace the card's Metric 4 text** "If quests plus gift go over 35%" with 50%, and "a new player's first Basic spin drops under 10 minutes" with "under 5 minutes on the mixed path" or drop it (the solo path already measures 4 to 6 minutes by design).
- No change to any other key. `ENFORCE_FAIR_FIRST` stays `true`.

## (8) Catalog pace: days to 50% / 80% / 100% of the 40-item pool
Expected-value model from `Economy.catalogPace` (best-value spending, plays every day, weekly 30, 400-day horizon). Gift 100% claimed, with the 70% result for quests + gift in brackets for 80%.

| Profile (play tickets/day) | None | Gift only | Quests only | Quests + gift | Quests + gift at 70% claim |
|---|---|---|---|---|---|
| Casual (38.5) | 42 / 139 / >400 | 36 / 119 / >400 | 30 / 101 / >400 | **27 / 90 / 385** | 28 / 93 / 398 |
| Regular (78) | 21 / 69 / 293 | 19 / 63 / 271 | 18 / 58 / 247 | **16 / 54 / 231** | 17 / 55 / 236 |
| Arcade grinder (90) | 18 / 60 / 254 | 17 / 56 / 237 | 15 / 51 / 219 | **15 / 49 / 206** | 15 / 49 / 210 |
| Heavy, all games (125) | 13 / 43 / 183 | 13 / 41 / 174 | 12 / 39 / 164 | **11 / 37 / 157** | 11 / 37 / 159 |
| Heavy near the ceiling (144) | 12 / 37 / 159 | 11 / 36 / 152 | 10 / 34 / 144 | **10 / 33 / 139** | 10 / 33 / 141 |

- **What the gift alone is worth to the 80% day:** casual 20 days sooner (139 to 119, 14%), regular 6, grinder 4, heavy 2 and 1. On top of quests: casual 11 days (101 to 90), regular 4, grinder 2, heavy 2 and 1.
- **Nobody completes the catalog inside 90 days** (casual 385 days to 100%; everyone else past day 139), so the card's 100% checks hold. The fastest profile does reach 50% on day 10.
- **The "heavy players reach 80% near day 45" intent:** only the grinder is near it (49), and the gift costs the heavy profiles at most 2 days; the earlier pace finding (move the first drop to about day 35) stands and is not changed by the gift.
- These figures come from the expected-value model and differ slightly from the 2,000-run Monte Carlo in the X2 report (casual 80% day 90 here against 82 there); compare the columns inside this table.

## Findings
1. **Minor, fix in the card: the 35% combined trigger is mis-set.** See section 7.
2. **Minor, watch: the 10-minute first-Basic tripwire is not a usable alarm.** The baseline solo path is 5.7 minutes before any gift.
3. **Minor, watch: the claim visit can be very short.** A 15-second solo game plus one tap earns 5 tickets, about 2.6 minutes of casual earnings. That is no economy risk (one claim a day, no cap moved), but `docs/trends.md` treats a 10-minute day as the floor of a satisfied visit, and drive-by claim visits would not help play-through. The `DailyGift` event already carries a playtime bucket: measure the share of claims made in sessions under 3 minutes. If it is the majority and D7 does not improve, raise the requirement (a longer minimum, or two counted matches) rather than lowering the reward.
4. **Info: stamp 7 is out of reach for once-a-week players within 28 days** (first at week 7). Metric 3 on the card covers it; `Steps = 5` with the same 45 total is the described fallback.
5. **Info: the simulator's gift is credited at the first play of a day, a few seconds before the real tap.** No effect on any number above beyond grain.

## Ethics check
- No loss-framed pressure: pass (the strip never resets; a skipped day changes nothing; the 28-day table shows a 1-day-a-week player still earns 20 and loses nothing).
- No grinding to exhaustion: pass (one claim a day, at most 15 tickets; one 15-second game is enough, "Stamped today" is a clear done moment).
- Purchases separate from play and no pay-to-win: pass (no shop link, no boost interaction, no "claim double").
- Paid random items: unchanged. Gift tickets are earned Gameplay tickets.
- Works for a 9-year-old with no Robux: pass, and the slow player gets a Basic spin 3 minutes sooner.
- Watch: the 5-ticket value is small enough that it is a ritual, not a hook. If Metric 1 shows the gift working, do not raise the reward; raise nothing without a fresh ethics pass.

## Assumptions this rests on
- **Every play day has one claim** (100% claim rate) except where a 70% row is shown. Replace with `DailyGift` claimed over ready, per step.
- **Play income per day and the heavy-player definitions** are `Economy.ASSUMPTIONS` and the X2 report's. Replace with tickets earned per player per day by reason (`addTickets` events).
- **Play days per week** (7, 5, 4, 3, 2, 1) are illustrative. Replace with the distribution of distinct play days in the first 28 days from the `DailyGift` event and session starts.
- **Quests at full completion every day** (8 minutes of play), as in the X2 report. Replace with `QuestDone` rates.
- **Catalog:** 40 items at 16/12/8/4, uniform inside a rarity, no pity, best-value spending; `Catalog.luau` still holds placeholders.
- **The hand-counted starter-set first-Basic times** (about 7, 9 and 14 minutes) use the sim's per-play totals plus my arithmetic for the Play slot and the mog; a spec with the starter set is not in the lib. Replace with time-to-first-Basic from the first-session funnel.
