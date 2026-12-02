# Economy report: Pet Book milestones, "before" check (card pet-book-milestones, R-0084, audit proposal P10)

Date: 2026-12-01. Agent: economy-analyst. Read-only run. I did not change `src/`, `Config.luau` or `docs/design.md`. A scratch Lune spec ran from `tests/specs/` and I deleted it (`git status` shows no change from me in `tests/`).

Trend brief `docs/trends/economy-analyst.md`: current (review by 2026-12-31, not passed). Three trends changed my checks. "Model spending as weak": I show the Robux buyer as a bound, not as a volume. "Count return days over 28 days": I added a casual player who plays 4 days a week. "Model any pity rule as a published modifier": no pity rule exists yet, so I did not model one. I did not run the "10-minute day" lower bound (see Assumptions). Quality lessons: no economy-analyst row touches this task (all rows are art, UI or gate-shot rows). I applied the "approvals go to Daniel in chat" row: the design.md change and the extra milestone are listed as decisions.

## Verdict

- Meets fair-first targets: **yes** (warn: none). No first-spin time, cap or ceiling moves.
- Safe against farming: **yes**. The ladder pays at most 8.2% of the cheapest possible spend that earns it. No Robux, duplicate or alt-account route beats that.
- **Confirm** the four thresholds and amounts: 10, 25, 50, 100 pets for 30, 60, 100, 200 tickets (390 in all).
- **Add one early milestone**: 5 pets for 15 tickets (405 in all). The numbers show a gap before pet 10 for casual players. See section 3.
- The card text must say "never near the Pet Book total (148)", not "never at 147". See section 1.
- `docs/design.md` needs one line: the ladder is a new ticket source. See section 2.

## Check of the simulator after b75973c

- `git log`: `b75973c` (2026-12-01) "Count all 147 pets in the economy simulator and add a new-games profile" is the newest commit on `tests/lib/economy.luau` and `tests/specs/economy.spec.luau`.
- `lune run tests/run economy`: PASS, 468 checks, 0 failed.
- Casual 43.5 tickets a day, days to 50% / 80% / 100% of the catalog: no quests 152 / >400 / >400, gift only 132 / >400 / >400, quests and gift **103** / 372 / >400. The day 103 figure holds.
- First claw spin (unchanged, minutes of play): new player Basic 13, Epic 30, Super Epic 83. With quests and gift: 7, 19, 59. Solo cabinet path: 6, 15, 46.

## Pet counts and the model

- The claw pool is **147 pets** (Common 49, Rare 46, Epic 33, Legendary 19), from `Catalog.pool(nil)`. The starter pet `DicePup` is not in a claw pool.
- The Pet Book lists **148 pets**: `PetBook.pets` takes every `kind == "Pet"` that is not retired, and the starter is one of them. `PetBook.counts` counts owned pets the same way. The header therefore reads "N of 148".
- **"Pets owned" means distinct pets, starter included.** `ProfileSchema.grantStarterPet` puts `DicePup` in every new inventory. A player with 9 claw pets owns 10 pets in the Pet Book. A duplicate never adds to the count.
- Pet-win model: Monte Carlo. It uses the real `WheelRules.roll` (rarity by the wheel odds, then a uniform pet in that rarity). It uses the real `Config.DuplicateRefunds` (5 / 15 / 40 / 100) and the real `Config.Wheels` odds and prices.
  - **N = 1000 players per profile and policy, seed 7** (`Random.new(7)`), 400 days. The run with the ladder and the run without it use the same seed.
  - A player spends when the balance reaches the price and keeps spending until the balance is too low. The player claims a milestone the moment the pet count reaches it (optimistic by less than one day).
  - Income per day = play + quests + gift. For the new player it comes from `Economy.simulate` (profile `newPlayerQuests`, with the 20 ticket welcome grant). For the others it is a constant play rate plus the real quest and gift calendar (the same rules as `Economy.catalogPace`).
  - Spend policy A (the baseline, as in the audit): **Epic claw at 100**. Policy B: **Basic claw at 50** (fastest pets per ticket). Policy C: the `catalogPace` "best value" rule. C gave the same days as B within 1 to 2 days. I show B only.
- Check of the audit figures (finding 6): casual with quests and gift on the Epic claw owns 5 pets on day 7 and 18 on day 28. This matches the audit. The audit guess was "pet 10 about day 14, pet 25 about day 36". The simulation gives **day 15 and day 40**. The audit cost line "2.8 a day, about 4% of income" is too high: the real figure is 1.5% of income over 400 days (see section 1).

## 1. Thresholds and amounts

### Median day each milestone is reached (Epic claw at 100; Basic claw at 50 in brackets)

Ladder with the early milestone (5, 10, 25, 50, 100). The days for 10, 25, 50 and 100 are the same with or without the pet 5 milestone, within 1 day.

| Profile (income a day) | Pet 5 | Pet 10 | Pet 25 | Pet 50 | Pet 100 |
| --- | --- | --- | --- | --- | --- |
| Casual, play only (43.5) | 10 (5) | 21 (10) | 59 (31) | 134 (74) | 381 (311) |
| Casual, quests + gift (64.3) | 7 (3) | 14 (7) | 40 (21) | 91 (50) | 258 (211) |
| Casual, 4 days a week, quests + gift (38.6 average) | 9 (3) | 22 (10) | 65 (32) | 149 (81) | >400 (351) |
| Regular / engaged, quests + gift (98.8) | 4 (3) | 9 (5) | 26 (14) | 59 (33) | 168 (137) |
| Heavy, quests + gift (145.8) | 3 (2) | 7 (3) | 18 (9) | 40 (22) | 113 (93) |
| New player, 20 min a day, quests + gift (69.9, +20 grant) | 6 (3) | 13 (6) | 36 (18) | 83 (46) | 236 (194) |

Spread (Epic claw, 10th to 90th percentile): pet 10 varies by 1 to 2 days. Pet 25 varies by 5 to 10 days. Pet 100 varies by 50 to 75 days. For casual play only, 27% of players have not reached pet 100 by day 400. For casual 4 days a week, 81% have not.

### Tickets from milestones and their share of income (Epic claw; median player)

Ladder with the early milestone (total 405). Share = milestone tickets divided by income (play + quests + gift, as the simulator counts "earned"). Refunds are not income here.

| Profile | By day 28 | By day 100 | By day 400 |
| --- | --- | --- | --- |
| Casual, play only | 45 of 1,218 = 3.7% | 105 of 4,350 = 2.4% | 405 of 17,400 = 2.3% |
| Casual, quests + gift | 45 of 1,798 = 2.5% | 205 of 6,440 = 3.2% | 405 of 25,710 = 1.6% |
| Casual, 4 days a week | 45 of 1,076 = 4.2% | 105 of 3,923 = 2.7% | 205 of 15,456 = 1.3% |
| Regular, quests + gift | 105 of 2,764 = 3.8% | 205 of 9,890 = 2.1% | 405 of 39,510 = 1.0% |
| Heavy, quests + gift | 105 of 4,080 = 2.6% | 205 of 14,590 = 1.4% | 405 of 58,310 = 0.7% |
| New player, quests + gift | 45 of 1,955 = 2.3% | 205 of 7,005 = 2.9% | 405 of 27,975 = 1.4% |

- Average per day: about 2 tickets a day over the first 100 days and 1 ticket a day over 400 days (casual, quests and gift).
- Without the pet 5 milestone (the card as written, total 390), the rows give 30 or 90 tickets by day 28, 190 by day 100 and 390 by day 400. Shares run from 1.5% to 3.3%. Casual with quests and gift: 1.7%, 3.0%, 1.5%.
- **Fast case (Basic claw, casual with quests and gift):** 105 tickets by day 28 is **5.8%** of income. 205 by day 100 is 3.2%. 405 by day 400 is 1.6%. The first month is the peak and stays under 6%.
- Biggest single claim: 200 tickets at pet 100. That equals 3.1 days of casual income with quests and gift (4.6 days play only).
- What the ladder does to the pace: milestone tickets go back into spins. A casual player has 54 pets on day 100 with the ladder and 53 without it. Pet 100 comes 4 days sooner (258 against 262). The effect is small.
- Context for the 30% quest-share trigger in `economy.spec`: quests are 22% of a casual player's income and the gift 10%. The ladder adds at most 6% in month 1 and about 3% later. Play still pays at least 62% of income. The ladder is not a quest, so the trigger itself does not apply.

### Verdict on the four numbers

- Keep **10 / 25 / 50 / 100** and **30 / 60 / 100 / 200**. The amounts are about 3 tickets per new pet at pet 10 and 4 tickets per new pet for the later steps. That is below the price of the cheapest spin for every pet (50).
- Pet 100 is 48 pets under the Pet Book total (148). The card must not use 147 as the "never" number. The 148 count includes the starter, and a player cannot own it again.
- Add a spec line so a later total (new pets) cannot move a milestone to the end of the book. See section 5.

## 2. Does the ladder pay for spending or spinning?

The rule in `docs/design.md`: quests never reward exploring, spending or spinning, and new ticket sources are play payouts, quests and the gift. The ladder pays for a collection state (distinct pets owned), one time per step. It is not per spin and not per ticket spent. All pets come from claws, so the link to spinning is indirect but real.

### Pay-back against the spin cost

- **Hard bound.** A new distinct pet needs at least one spin. The cheapest spin costs 50 (Basic claw). So cumulative milestone tickets divided by `(pets - 1) x 50` is the highest pay-back any luck can give:

| Milestone | Cumulative tickets | Cheapest possible spend | Bound |
| --- | --- | --- | --- |
| Pet 5 | 15 | 200 | 7.5% |
| Pet 10 | 45 | 450 | 10.0% |
| Pet 25 | 105 | 1,200 | 8.8% |
| Pet 50 | 205 | 2,450 | 8.4% |
| Pet 100 | 405 | 4,950 | 8.2% |

- Without the pet 5 milestone the bounds are 6.7%, 7.5%, 7.8% and 7.9%.
- **Simulated pay-back** (cumulative milestone tickets divided by net claw spend at the day of the claim, median of 1000 players):

| Policy | Pet 10 | Pet 25 | Pet 50 | Pet 100 |
| --- | --- | --- | --- | --- |
| Epic claw at 100 | 3.3% | 3.5% | 3.2% | 2.4% |
| Basic claw at 50 | 6.7% | 6.6% | 5.7% | 2.9% |

  These are for the card as written (30 / 90 / 190 / 390). The luckiest single player in 1000 reaches 3.8% (Epic claw, at pet 25) and 7.5% (Basic claw, at pet 25) in total. For one step, the luckiest player reaches 8.6% on net spend, because a duplicate Epic or Legendary refund lowers the net cost. Duplicate refunds are an old rule. The card does not change them.
- For comparison: a Common duplicate already refunds 5 of 50 tickets (10%) on every such spin. The ladder returns less than the refund system. It stops after 5 steps.

### Strategies that could beat the ladder's intent

| Strategy | Result | Beats the intent? |
| --- | --- | --- |
| Buy tickets with Robux and spin | The ladder pays the same 405 once. It is 3 to 7% of what the buyer spends. The Medium pack bonus (+50 on 350, 16.7%) is larger and repeats. The buyer only reaches each step sooner. Milestone tickets are earned tickets (`TicketWallet.apply` marks only `IAP` gains and `reason.paid` as paid), so a restricted account can spin them. | No |
| Spin-farming (spin all day) | Every new pet costs at least 50 tickets for at most 4 back. The caps do not move: 90 pool + 60 versus + 10 quests + 15 gift = 175 a day. Pet 100 costs at least 4,950 tickets, about 13,400 net in practice on the Basic claw, which is 77 days at the 175 ceiling. | No |
| Duplicates | A duplicate does not raise the count. It only pays its existing refund. No change. | No |
| Alt accounts | An alt has the 20 ticket grant and the starter pet. Pet 10 costs at least 450 tickets for 30 to 45 back. Net loss of at least 90%. | No |
| Trade or sell pets to an alt | No trade, gift or sell route for pets exists in `src/` (grep of remotes and services: none). If one ships, it needs a new economy run. | Not possible today |
| Re-claim | Claimed flags are saved and the server sets the flag before it calls `DataService.addTickets`. Retired pets leave the count but never take back a claim. | No |
| Catch-up at ship | A player who owns 100 pets on the day it ships claims 405 tickets once. That is 8 Basic spins. One time only. | No |

### Result of the rule check

- Pass with a condition: the ladder is not a per-spin payment and returns at most 8.2% of the cheapest spend. Name it in `docs/design.md` as a new ticket source, with the number 405 a lifetime and the line "never per spin, never at completion". The PO sends the design.md change to Daniel as a decision.
- Risk is high for the build, not for the numbers. The build adds a saved field (`ProfileSchema`), a `DataService.addTickets` call with a new reason (`AnalyticsEvents` needs a builder, like `gift`) and a new remote. Use Opus plus a re-review. The server must count pets from the saved inventory and must ignore any client number.

## 3. Goal gradient: spacing between rewards (casual)

Casual players with 20 minutes a day: the 2 to 3 hour wall is day 7 to day 9 (140 to 180 minutes).

| Player | Start to pet 10 | Pet 10 to 25 | Pet 25 to 50 | Pet 50 to 100 |
| --- | --- | --- | --- | --- |
| Casual, play only | 21 days (420 min) | 38 | 75 | 247 |
| Casual, quests + gift | 15 days (300 min) | 25 | 51 | 167 |
| Casual, 4 days a week | 23 days | 42 | 84 | more than 251 |

- **Early gap, shown by the numbers.** The first ladder reward comes at day 15 to 23, which is 2 to 3 times the wall. A casual player with play only has 7 hours of play and a Pet Book at "10 of 148" before the first reward. Other early goals exist: first Basic spin on day 1, weekly quest on day 3, gift stamp 7 on day 7, first Epic on day 8, aura titles. None of them is a Pet Book goal.
- **Fix:** an extra milestone at **5 pets for 15 tickets**. It lands on day 7 for casual with quests and gift (exactly at the wall). It lands on day 9 for 4 days a week and day 10 for play only. For the new player it lands on day 6.
  - Cost: +15 tickets a lifetime (405 in all). The month 1 peak share moves from 2.5% to 3.7% for casual play only. With quests and gift it moves from 1.7% to 2.5%. The Basic claw case stays under 6%.
  - It is under the bound (7.5% of the cheapest spend) and below the pet 10 step in tickets per pet.
  - It does not fire in the first session. A new player has about 68 tickets on day 1 (48 from play and the 20 ticket grant), which pays for one Basic spin. Pet 5 needs 4 claw spins.
- **Later gap (optional, not needed at launch).** Pet 50 to pet 100 is 167 days (casual with quests and gift) and 247 days (play only). A milestone at pet 75 for 100 tickets splits it: pet 75 arrives on day 157 (quests and gift) and day 232 (play only). Cost +100 tickets (505 in all) and a share of 2.0% over 400 days (casual with quests and gift), 2.7% (play only). I do not recommend it before launch data. Reconsider it if the share of players with 50 pets who are still active at day 90 is low.
- If the PO prefers a smaller change, a badge or title at pet 5 (no tickets) closes the same gap with no economy cost. I did not simulate it, because it adds no tickets.

## 4. Fair-first targets

| Target | Result |
| --- | --- |
| New player gets a Basic spin in the first session | **Pass, unchanged** (13 min, 7 min with quests and gift, 6 min solo cabinets). No milestone can fire before 4 spins (pet 5) or 9 spins (pet 10). |
| Casual player earns a Basic spin every 2 days or sooner | **Pass, unchanged** (43.5 a day is a spin every 1.15 days). Milestones add tickets only. |
| Casual earns a Season spin every 3 days (with quests) | **Pass, unchanged.** |
| No pay-to-win, no guilt | **Pass** with the copy rules in the ethics check. |
| Caps and ceilings | **Unchanged.** Solo pool 90, versus cap 60, a colluding pair 120, a scripted 24-hour farm 90. The ladder sits outside the daily caps like quests and the gift. It has its own lifetime ceiling of 405 tickets for each account. |

`ENFORCE_FAIR_FIRST` is already `true` in `tests/specs/economy.spec.luau` and `docs/design.md` says the B1a rebalance landed. The line in `docs/product/preferences/economy.md` ("warnings until the rebalance card lands") is out of date. The PO can update it.

## 5. Recommended Config values and spec line

### `Config.PetBook.Milestones` (new key, read by the claim code, never inline)

```lua
Milestones = {
	{ pets = 5, tickets = 15 },
	{ pets = 10, tickets = 30 },
	{ pets = 25, tickets = 60 },
	{ pets = 50, tickets = 100 },
	{ pets = 100, tickets = 200 },
},
```

- Total 405 tickets, a lifetime ceiling for each account. If the PO rejects the pet 5 step, delete the first row: the other rows stay as they are (total 390).
- The count is the Pet Book header number (`PetBook.counts(...).owned`, starter included). Do not count a retired pet. The server saves each claim flag by pet number, not by row index. A later row then does not change a claimed one.
- No milestone at the Pet Book total and none within 10 pets of it.

### Proposed spec lines (add to `tests/specs/economy.spec.luau`, or a new `petbookmilestones.spec.luau`)

```lua
-- Pet Book milestones (R-0084): a small one-time bonus, not a farm.
local M = Config.PetBook.Milestones
local cheapestSpin = math.huge
for _, wheel in Config.Wheels do
	cheapestSpin = math.min(cheapestSpin, wheel.cost)
end
local bookTotal = PetBook.counts(Catalog.Items, {}).total -- 148: the claw pets and the starter
local cumulative, upToPet50 = 0, 0
for i, m in M do
	cumulative += m.tickets
	if i > 1 then
		t.check("milestones rise in pets and in tickets", m.pets > M[i - 1].pets and m.tickets >= M[i - 1].tickets)
	end
	t.check(("milestone %d pays at most 10%% of the cheapest spend that earns it"):format(m.pets), cumulative <= 0.10 * (m.pets - 1) * cheapestSpin)
	t.check(("milestone %d is at least 10 pets under the book total"):format(m.pets), m.pets <= bookTotal - 10)
	if m.pets <= 50 then
		upToPet50 = cumulative
	end
end
local casual100 = 0
for _, v in Economy.simulate(Config, PayoutRules, Economy.PROFILES.casual, 100).perDay do
	casual100 += v
end
t.check("milestones up to pet 50 stay under 6% of 100 days of casual play income", upToPet50 <= 0.06 * casual100)
```

With the recommended table: the 10% check passes at every row (pet 10 is exactly 45 of 45), `upToPet50` = 205 and the limit is 261. The case with the Basic claw (4.7% on day 100) also passes.

- A `catalogPace`-based line: give `Economy.catalogPace` an option `milestones = Config.PetBook.Milestones`. After each spin step, when `have + 1 >= m.pets` (the +1 is the starter), add `m.tickets` to the balance and record the day. Return the tickets as `milestoneTickets`. Then check `milestoneTickets <= 0.06 * income` at 100 days for `playPerDay = 43.5`. I did not edit `tests/lib/economy.luau`. The main session makes this change.

## Findings, ranked

| # | Rating | Finding |
| --- | --- | --- |
| 1 | Major | `docs/design.md` says new ticket sources are play payouts, quests and the gift. The ladder is a fourth source (405 tickets a lifetime). The design rule must name it before the build. Daniel decides through the PO. |
| 2 | Major | The card says "never at 147". The Pet Book total is **148** (starter included). Use "at least 10 pets under the total" and the spec line above. |
| 3 | Minor | Early gap for casual players: first ladder reward on day 15 to 23 (2 to 3 times the wall). Add pet 5 for 15 tickets (day 7 for casual with quests and gift). |
| 4 | Minor | Last gap is 167 to 247 days for casual players. Optional pet 75 for 100 tickets. Decide from launch data. |
| 5 | Minor | The audit says the ladder costs "2.8 a day, about 4% of income" for casual. The simulation shows 1 to 2 tickets a day and 1.5% over 400 days (3.2% at the day 100 peak). The ladder is smaller than the audit said. |
| 6 | Minor | The Pet Book needs a claim route with no buy prompt next to it (Daniel's plus-button rule shows a plus wherever the balance shows: keep the claim button and the plus apart). |
| 7 | Minor | `docs/product/preferences/economy.md` still says fair-first targets are warnings. `ENFORCE_FAIR_FIRST` is `true`. |

## Ethics check (`player-motivation`)

| Line | Pass or fail |
| --- | --- |
| No loss-framed pressure | Pass. A milestone never expires and has no timer. No "you are behind" copy. Show a progress bar ("21 of 25"), not a countdown. |
| No grinding to exhaustion | Pass. The ladder adds no daily source and no cap moves. It stops after 5 steps. |
| Purchases are separate from play | Pass with a condition: no buy prompt on the claim toast or the claim button. A "1 more pet" bar must not link to the shop. |
| No pay-to-win | Pass. A Robux buyer gets the same fixed amounts, only sooner. Max pay-back 8.2%. |
| Paid random items | Pass. The reward is not random. Milestone tickets are earned tickets, so a restricted account can spin them. The claw odds and refunds do not change. |
| Social pressure is positive | Pass. No broadcast, no list of who claimed. Keep it private to the claimer. |
| Works for a 9-year-old with no Robux | Pass. Pet 5 is about 7 days of 20-minute play. Pet 10 is about 2 weeks. |
| Variable rewards only for cosmetic surprise | Pass. The ladder is a fixed reward. The chance element (which pet) is the existing claw. |

Near-threshold copy (for example "1 more pet to claim 30 tickets") sits next to a random draw, and a duplicate does not count. Keep it as a bar. Do not add a "so close" animation on the claw. The ladder never replaces the odds list.

## Assumptions this rests on

| Assumption | Why it matters | Measure with |
| --- | --- | --- |
| Which claw players use (Epic at 100 against Basic at 50) | Moves every milestone day by a factor of 1.8 to 2 (pet 25 on day 40 against day 21 for casual with quests and gift) and moves the month 1 share from 3% to 6% | `AnalyticsEvents.wheel(wheelId)` counts by claw, per player per week |
| A casual player plays 20 minutes a day, every day (and 4 days a week as a second case). A 10-minute day was **not run**. | Days per milestone scale with income. A 10-minute player is about half the pace | A session minutes per day histogram (the playtime bucket events) for day 1 to 28 |
| Play minutes and scores for each game (`Economy.ASSUMPTIONS`): 43.5, 78 and 125 a day are model figures | The 43.5 a day casual rate is a guess that sets every day count | The real tickets from play per player per day (the `Gameplay` economy events), median by day since join |
| Every player claims at once | The sim claims on the day a milestone is earned. A real player opens the Pet Book later, so the cost is a little lower | New custom event `PetBookMilestoneClaimed` (pets, days since first join, claw mix) and `PetBookMilestoneReady` (seen, not claimed) |
| Pets come only from claws | A season claw (closed) or an event pet would lift the count | Count the pet source on each pet win |
| The starter counts as pet 1 | If the PO counts only claw pets, each milestone moves by one pet (under 1 day for casual with quests and gift) | n/a, a design choice |
| No pity rule | R-0048 pity (not built) raises the Legendary rate but adds few new distinct pets | Re-run after the pity card lands |

## Verdict

**Confirm** the four milestones (pets 10 / 25 / 50 / 100 for 30 / 60 / 100 / 200 tickets). **Add** pet 5 for 15 tickets (total 405). Fair-first: pass. Farming: safe (the ladder pays at most 8.2% of the cheapest spend, one time). The build needs the design.md line, the "148 not 147" fix and the spec lines above. Run `economy-analyst` again after the build.


---

# Post-build (2026-12-02, commit 73f80fa, with the fair-claws pick meter)

Agent: economy-analyst. Read-only run: I did not change `src/`, `Config.luau` or any spec. A scratch spec ran from `tests/specs/` and I deleted it (`git status` shows no change from me in `tests/`).

Trend brief `docs/trends/economy-analyst.md`: current (review by 2026-12-31, not passed). Three trends changed my checks. "Model spending as weak": I show the Robux buyer as a bound only. "Count return days over 28 days": I ran a 4 days a week player and a slow 4 days a week player. "Model any pity rule as a published probability modifier": the meter (Config.Pity, MeterSize 4000) is in the run, and tickets spent fill it. Quality lessons: no economy-analyst row touches this task (the rows are art, UI and gate-shot rows).

## Verdict

- Meets fair-first targets: **yes**. Casual, new player and slow player first-spin times, all caps and all farming ceilings did not move.
- Safe against farming: **yes**. The ladder pays at most 7.9% of the cheapest spend that earns it. The meter does not lower that bound.
- No Blocker and no Major finding. Three Minor findings.
- The build matches the approved table: 10/30, 25/60, 50/100, 100/200, 390 tickets in all. Pet 5 is not in (PO decision 2026-12-02).

## Checks run

| Command | Result |
| --- | --- |
| `lune run tests/run economy` | PASS, 508 checks, 0 failed. `ENFORCE_FAIR_FIRST` is true, no WARN line. Includes the ladder rows E2 to E4 and the pick meter rows |
| `lune run tests/run petmilestones` | PASS, 158 spec checks and 45 scenario checks, 0 failed |
| `lune run tests/run --layer L2 petmilestones` | PASS, 45 checks (claim once, rejoin, same-frame double claim, rate limit, veteran with 52 pets) |

Fair-first rows of the report, unchanged against the "before" run: new player first Basic spin 6 min (2 with quests and gift), slow new player 7 min (6), casual Basic spin 27 min (18 with quests and gift). Caps unchanged: solo 90, pair 120, one hub 60.

## Method

- Scratch Monte Carlo with the real `WheelRules.roll`, the real `Config.DuplicateRefunds`, the real `PityRules.addPlay` and the real `Config.Pity` and `Config.PetBook.Milestones`. N = 400 players for each case and each of four set-ups, 400 days, one seed set for every set-up.
- Income comes from `Economy.simulate` (28 days, cycled), as in the pick meter spec. Matches a day feed the play points of the meter.
- A player spends all tickets on one claw the moment the balance allows. The meter always has a target (a random unowned Legendary pet). A pick replaces the roll of the play that fills the meter, at the normal price. A player claims a goal the day it is reached (optimistic by under one day).
- Four set-ups, same seeds: base (no ladder, no meter), ladder only, meter only, ladder + meter (the live build).

## 1. Day each goal is reached (median, Epic claw at 100 unless stated)

Live build (ladder + meter). The bracket is the day with neither (base).

| Profile | Pet 10 (30 tickets) | Pet 25 (60) | Pet 50 (100) | Pet 100 (200) |
| --- | --- | --- | --- | --- |
| Casual daily, quests + gift (64 a day) | 15 (15) | 40 (41) | 89 (93) | 238 (262) |
| Casual daily, play only (43.5) | 21 (21) | 59 (60) | 130 (137) | 343 (387) |
| Casual 4 days a week, quests + gift | 24 (24) | 67 (71) | 155 (162) | not by day 400 (not by 400) |
| Slow 0.6x, 4 days a week, quests + gift | 29 (29) | 85 (86) | 190 (198) | not by day 400 (not by 400) |
| Heavy (arcade grinder), quests + gift | 8 (8) | 23 (24) | 52 (54) | 139 (152) |
| Casual daily, quests + gift, Basic claw at 50 | 8 (8) | 21 (21) | 50 (52) | 183 (218) |
| Slow 4 days a week, Basic claw | 15 (15) | 43 (44) | 106 (109) | 386 (not by 400) |

- The first reward (pet 10) arrives on day 15 to 29 for the Epic claw players and day 8 to 15 for the Basic claw. This is the gap I flagged before the build (finding 3 below).
- The meter moves pet 100 sooner (about 10%: 262 to 238 for the casual) because each pick is one more new pet. It moves pet 10 and pet 25 by 0 to 1 day. The ladder alone moves every goal by 0 to 4 days.
- Casual daily with quests and gift: 53 pets on day 100 (base) and 55 (live build). Slow 4 days a week: 28 and 29.

## 2. Effect of the 390 tickets on claw spins and on the pick meter

| Profile | Spins by day 100, base → live | Epic spins that the ladder tickets buy by day 400 | First pick day, meter only → live | Pets on day 100, base → live |
| --- | --- | --- | --- | --- |
| Casual daily, quests + gift | 66 → 68 | 3 | 33 → 32 | 53 → 55 |
| Casual daily, play only | 44 → 45 | 3 | 39 → 39 | 39 → 40 |
| Casual 4 days a week | 37 → 38 | 1 | 57 → 53 | 33 → 35 |
| Slow 0.6x, 4 days a week | 30 → 31 | 1 | 60 → 60 | 28 → 29 |
| Heavy | 116 → 118 | 3 | 24 → 24 | 78 → 81 |
| Casual daily, Basic claw | 137 → 141 | 7 (Basic spins) | 32 → 32 | 74 → 77 |

- Ladder tickets add 1 to 4 claw spins in the first 100 days (at most 2.9% more spins). Over 400 days a player spends all 390 on 3.9 Epic spins or 7.8 Basic spins.
- **Tickets that the player spends fill the meter, so the ladder fills it a little.** The 390 tickets are 390 points, 9.75% of one meter (4,000). Only the part claimed before the first pick counts. For a casual daily player that is the pet 10 reward (30 points) and the first pick comes 1 day sooner. For the 4 days a week casual it is 30 to 90 points and the pick comes 0 to 4 days sooner (a part of this is luck of one seed set). The slow player: 0 days.
- The ladder cannot fill the meter by itself: the pet 10 goal needs 9 new pets, which is at least 450 tickets of spend. Those 450 tickets already filled 11% of the meter.
- The meter does not change the ladder pay-back bound. A pick is a play that costs the normal price. Play points can fill the meter with no spend, but the pick still needs one claw play at 50 tickets at least. A new pet never costs less than 50 tickets, so the bound is still `tickets / ((pets - 1) x 50)`.

| Goal | Cumulative tickets | Cheapest spend | Bound |
| --- | --- | --- | --- |
| Pet 10 | 30 | 450 | 6.7% |
| Pet 25 | 90 | 1,200 | 7.5% |
| Pet 50 | 190 | 2,450 | 7.8% |
| Pet 100 | 390 | 4,950 | 7.9% |

Fastest possible pet 100 at the 175 a day ceiling (90 pool + 60 versus + 10 quests + 15 gift): at least 4,950 tickets, which is 28 days, and the ladder returns 7.9% of it.

## 3. Farm check

| Route | Result | Beats the intent? |
| --- | --- | --- |
| Alt accounts | An alt has the 20 ticket grant and the starter. Pet 10 costs at least 450 tickets for 30 back (net loss of at least 93%). No pet or ticket transfer exists in `src/` (grep: only `DevCommands` removes an inventory item). Meter points do not move between accounts | No |
| Pet loss and re-gain | A player cannot lose a pet: no sell, trade, delete or gift route in `src/`. Only a catalog `retired` flag lowers the count. A claimed goal stays claimed for ever (`petBookClaimed` is never cleared, spec AC11). A retired pet that comes back pays nothing twice. If the count drops under an unclaimed goal, the goal waits | No |
| Rejoin or second server | The flag and the balance are in the same profile table. The claim sets the flag before `addTickets`. Specs AC7 (same frame) and AC8 (rejoin) pass. A crash before the save loses both, so the player is paid once | No |
| Spin-farming | Each new pet costs at least 50 tickets for at most 4 back. Caps do not move (175 a day ceiling) | No |
| Robux buyer | The ladder pays the same 390 once. It is at most 7.9% of what the buyer spends. Milestone tickets are earned tickets (SKU `PetBook_<id>` is type Gameplay), so a restricted account can spin them. The meter has no Robux point source | No |
| Veteran at ship | A player who owns 100 pets claims 390 tickets once (3.9 Epic spins). The L2 scenario covers a veteran with 52 pets. One time, no effect on caps | No |
| Duplicates | A duplicate does not raise the count | No |

## Findings, ranked

| # | Rating | Finding |
| --- | --- | --- |
| 1 | Minor | **Early gap stays.** The first goal comes on day 15 (casual, quests and gift), 21 (play only), 24 (4 days a week) and 29 (slow, 4 days a week). That is 2 to 4 times the day 7 wall. The PO chose no pet 5 goal. Keep it, and read `PetBookMilestoneClaimed` data (the SKU `PetBook_m10` event gives the day) before you change it. If the median day of `PetBook_m10` is over 21, add pet 5 for 15 tickets (total 405, same bounds as before: 7.5% at pet 5). |
| 2 | Minor | **The ready-to-claim time is not measured.** A ready goal never expires, which is good. The build did not add the `PetBookMilestoneReady` or `PetBookMilestoneClaimed` custom events. The SKU event shows the claim day only, not the ready day. Add a ready event if you want the time from ready to claim (card metric 2). |
| 3 | Minor | **Near-goal copy sits beside a random draw.** The header shows "7 of 10" and the reward. A duplicate does not count. Keep it as a bar and a number. Do not add a "so close" animation on the claw or a link from the book to the shop. The build follows this: the words in `Config.PetBook.MilestoneWords` are "Claim", "Need more pets" and "Try again", the toast is "+N" and the book shows no balance or Robux item. |
| 4 | Info | `docs/product/preferences/economy.md` still says fair-first targets are warnings. `ENFORCE_FAIR_FIRST` is true. The PO can fix the text. |

## Ethics check (`player-motivation`, young audience)

| Line | Pass or fail |
| --- | --- |
| No loss-framed pressure | **Pass.** No expiry, no timer, no streak. A ready goal waits for ever. The copy words in `MilestoneWords` hold no "behind", "limited", "only", "left" or "hurry" (spec AC13 passes). The refusal tag says "Need more pets", not "you are behind" |
| No grinding to exhaustion | **Pass.** Four one-time goals. No daily source and no cap move. The play point cap of the meter (60 a day) is unchanged |
| Purchases are separate from play | **Pass.** The book shows no balance and no buy item. The claim toast has no plus or shop link. The claw hall keeps its plus. Not seen in Studio: check the toast over the HUD balance in the rehearsal |
| No pay-to-win | **Pass.** A buyer gets the same fixed amount, only sooner |
| Paid random items | **Pass.** The goal is fixed, not random. Milestone tickets are earned tickets. Claw odds and `ArePaidRandomItemsRestricted` are unchanged. The meter has no Robux point source. A near-goal bar must not push a player to buy a spin |
| Social pressure is positive | **Pass.** The claim is private: the result goes to the claimer only, with no announce and no list |
| Works for a 9-year-old with no Robux | **Pass.** Pet 10 is day 15 to 29 for a free 20-minute player (day 8 to 15 on the Basic claw). Pet 25 is day 40 to 85 |
| Variable rewards for cosmetic surprise only | **Pass.** The ladder is fixed. The meter is a published guarantee |

Not verified here (needs Studio, outside my lane): the claim moment, the door "!" and the layout.

## Assumptions this rests on

| Assumption | Why it matters | Measure with |
| --- | --- | --- |
| A casual plays 20 minutes a day (and 4 days a week as a second case). A 10-minute day was not run for the ladder | Days scale with income: a 10-minute player reaches each goal at about twice the day | Playtime per day histogram, day 1 to 28 |
| Which claw players use (Epic at 100, Basic at 50) | Moves every goal day by 1.8 to 2 times | `AnalyticsEvents.wheel(wheelId)` counts per player per week |
| Play minutes and scores per game (`Economy.ASSUMPTIONS`) | The 43.5 and 64 a day income figures set every day above | Real tickets from play per player per day, median by day since join |
| A player claims the day the goal is reached | A real player opens the book later, so the goal day is later and the share is a little lower | The economy event with the SKU `PetBook_<id>` (claim day). Add a ready event for the gap |
| A target is always set on the meter, and the player picks a Legendary pet they do not own | If no target is set, the meter pays no pick and the pet 100 day moves back to the "ladder only" days (262 casual) | Share of players with a target set; time from "meter full" to a pick |
| Pets come only from claws and the meter | A season claw or an event pet would raise the count | Count the pet source on each pet win |
| No pet transfer exists | If trade or gift ships, re-run the farm check | n/a |

## Verdict (post-build)

**Pass.** The build matches the approved ladder (10/30, 25/60, 50/100, 100/200). Fair-first targets hold. The ladder returns at most 7.9% of the cheapest spend, with or without the pick meter. The 390 tickets add 1 to 4 claw spins in 100 days and fill 9.75% of one meter in the long run, at most 4 days sooner for the first pick. No farm route found (alts, pet loss, rejoin, veterans, Robux). Next step: Studio rehearsal for the toast and "!" copy, and read the `PetBook_m10` claim day after launch.
