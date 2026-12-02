# Economy report: fair-claws (player-picked pity meter), R-0048 criterion 3, audit P7

Date: 2026-12-01. Agent: economy-analyst. Read-only: I did not change `src/`, `Config.luau` or `tests/`. I ran the models in a scratch Lune spec and deleted it. The simulator is at commit b75973c. I checked the pool with `Catalog.pool(nil)`: 49 / 46 / 33 / 19 = 147 pets.

Trend brief `docs/trends/economy-analyst.md` is current (review by 2026-12-31). Three trends changed my checks. "Model spending as weak": I ran a payer at 1 and 2 Medium packs a week. "Count return days over 28 days": I ran 4 days a week. "Model any pity rule as a published probability modifier": see the policy row. Quality lessons: no economy-analyst row touches this task (all rows are art or UI). Lenses used: `player-motivation` (ethics check), `roblox-economy-balancing`.

## Verdict

**Pass with changes.**

- Meets fair-first targets: **yes, with MeterSize 4,000.** With 5,000, a casual on 4 days a week waits 78 days. The spec limit is 60 days.
- Safe against farming: **yes.** Play points hold at the daily cap. Pets cannot be traded or sent, so points on alt accounts have no value. No faucet ceiling moves (solo pool 90, versus cap 60, pair 120).
- No Blocker found.

## Method

- Income per active day comes from `Economy.simulate` for 28 days (play, quests and gift). I cycle it for any horizon.
- A player spends all tickets on one claw (Epic claw at 100, as in the audit) the moment the balance allows. Picks are always set. After a grant the player picks the next Legendary at once.
- Matches a day come from game minutes. The play cap of 50 binds for every profile with 5 or more matches a day.
- 600 simulated players per case, 400 days, seed 1001. The first-pick day is set by income, not luck, so median and p90 are the same (plus or minus 1 day from refunds).
- "Before" is no pity. "Per-claw" is the audit rule `Config.Pity = { Basic = 80, Epic = 40, SuperEpic = 16 }`: spin 80 / 40 / 16 since the last Legendary on that claw is a random Legendary, and the count resets on any Legendary.

| Profile | Tickets/day (play + quests + gift) | Matches/day |
| --- | --- | --- |
| Casual (20 min) | 64.2 | 6 |
| Light (10 min) | 57.4 | 4 |
| Slow, 0.6x skill | 52.2 | 6 |
| Regular (30 min, mixed) | 103.8 | 9 |
| Regular (45 min, mixed) | 134.4 | 14 |
| Heavy (240 min) | 170.7 | 82 |

## (a) The proposed meter: MeterSize 5,000, PointsPerTicket 1, PlayPoints 10, PlayDailyCap 50 (Epic claw)

| Player | Day of first pick | Tickets spent at the pick | Legendaries per 1,000 tickets, before → after | No Legendary at day 180, before → after | New Legendaries at day 180, before → after | Refund tickets per 1,000 spent, before → after |
| --- | --- | --- | --- | --- | --- | --- |
| Casual, every day | 45 | 2,900 | 0.30 → 0.61 | 2% → 0% | 3 → 7 | 87.1 → 89.0 |
| Casual, 4 days a week | **78** | 2,900 | 0.30 → 0.61 | 11% → 0% | 2 → 4 | 59.3 → 59.9 |
| Light, 10 min a day | 51 | 3,000 | 0.30 → 0.62 | 5% → 0% | 3 → 6 | 81.2 → 82.9 |
| Slow 0.6x, every day | 49 | 2,600 | 0.30 → 0.65 | 6% → 0% | 3 → 5 | 76.4 → 77.8 |
| Slow 0.6x, 4 days a week | **85** | 2,600 | 0.30 → 0.61 | 17% → 0% | 1 → 3 | 50.4 → 51.5 |
| Regular (104 a day) | 33 | 3,400 | 0.30 → 0.56 | 0% → 0% | 5 → 9 | 111.1 → 115.2 |
| Regular (134 a day) | 28 | 3,700 | 0.30 → 0.50 | 0% → 0% | 6 → 12 | 122.8 → 128.4 |
| Heavy (171 a day) | 23 | 3,900 | 0.30 → 0.45 | 0% → 0% | 8 → 14 | 132.4 → 138.6 |
| Casual, Basic claw only | 43 | 2,850 | 0.10 → 0.40 | 29% → 0% | 1 → 5 | 126.2 → 126.0 |
| Casual, Super Epic claw only | 47 | 3,000 | 0.48 → 0.77 | 0% → 0% | 5 → 8 | 47.1 → 49.1 |
| Casual + 1 Medium pack a week | 32 | 3,500 (1,400 bought = 600 R$) | 0.30 → 0.54 | 0% → 0% | 5 → 11 | 115.6 → 120.0 |
| Casual + 2 Medium packs a week | 26 | 3,800 (2,100 bought = 900 R$) | 0.30 → 0.46 | 0% → 0% | 7 → 14 | 130.9 → 137.2 |

- **Worst case for one chosen Legendary:** 5,000 spin tickets (100 Basic, 50 Epic or 20 Super Epic spins) with zero play points. Every wheel cost divides 5,000, so the full meter lands on a spin. Each day of play removes up to 50 tickets from that bound. In 600 simulated players, the most tickets spent before a first pick was 4,000 (heavy), 2,900 (casual) and 5,000 only with play points set to 0.
- **Before the meter** a chosen Legendary costs 19 times the Legendary price: 63,300 tickets on the Epic claw (633 spins). A casual at 64 a day needs about 990 days. There is no upper limit.
- **Duplicate refunds:** the meter prize never refunds. Refunds rise only by 2 to 6 tickets per 1,000 spent (more owned Legendaries make later lucky Legendaries duplicates at 100 tickets each). Refunds stay 9% to 14% of spend. Not a risk.
- **Fair-first first hour:** unchanged. The meter changes no odds until it is full, so the first Basic spin (13 min, 7 with quests and gift) does not move.

## (b) Meter size and play points

First-pick day by player (Epic claw). "10/50" means PlayPoints 10, PlayDailyCap 50.

| Meter, play | Casual daily | Casual 4 d/wk | Light | Slow daily | Slow 4 d/wk | Regular 104 | Heavy | Legendaries per 1,000 tickets (casual daily) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 5,000, 10/50 (spec) | 45 | **78** | 51 | 49 | **85** | 33 | 23 | 0.61 |
| 6,000, 10/50 | 52 | **88** | 62 | not run | not run | 32* | 27 | 0.57 |
| 4,500, 10/50 | 40 | **67** | 47 | 45 | **78** | 30 | 21 | 0.65 |
| 5,000, 10/100 | 40 | **67** | 51 | not run | not run | 22* | 19 | 0.65 |
| 5,000, 20/100 | 31 | 52 | 38 | not run | not run | 22* | 19 | 0.74 |
| 5,000, 10/30 | 54 | **93** | 57 | not run | not run | 30* | 25 | 0.57 |
| 4,000, 10/50 | 36 | 60 | 42 | 40 | **67** | 26 | 18 | 0.70 |
| **4,000, 10/60** | **33** | **57** | **42** | **36** | **60** | **25** | **18** | **0.74** |
| 4,000, 0/0 (spend only) | 61 | **106** | 69 | 75 | **129** | 38 | 23 | 0.53 |

\* These cells use the regular player at 134 a day. All other regular cells use 104 a day. Bold means over the 60-day limit.

Findings behind the table:

- **5,000 fails the spec limit** for a casual who plays 4 days a week (78 days) and for a slow child on 4 days (85 days). It passes for a daily casual (45) and a light player (51).
- **The shortest free wait is not under 14 days.** A free player at the income ceiling (175 a day plus the play cap) fills 4,000 in 4,000 / (175 + 60) = 17 days. At 5,000 it is 22 days. A heavy profile measured 18 and 23 days. Only a payer goes under 14 days: day 1 with about 1,700 R$ at 4,000.
- **Play points matter more than size.** With no play points (0/0) the 4,000 meter takes a casual 61 days and a 4-day casual 106 days. Play points cut 25 days off a daily casual and 46 days off a 4-day casual.
- **PlayDailyCap 60 over 50:** one more counted match a day. It moves the slow 4-day child from 67 to 60 days and the casual 4-day player from 60 to 57. Play alone then needs 67 days (4,000 / 60). A script gains 60 points a day per account, which is the cap, and gains nothing it can sell.

**Recommended values:** `MeterSize = 4000`, `PointsPerTicket = 1`, `PlayPoints = 10`, `PlayDailyCap = 60`. Every casual and slow profile waits 33 to 60 days. The best free player waits 17 days. A full meter is 80 Basic, 40 Epic or 16 Super Epic spins. If Daniel wants rarer Legendaries, keep 5,000 and accept that a 4-day casual waits 78 days. Do not use 6,000: a daily casual then waits 52 days and a light player 62.

## (c) The meter against the audit's simpler per-claw rule

Epic claw, casual who plays every day. "Any Legendary" means a random one of 19.

| Measure | No pity | Per-claw 80/40/16 | Meter 5,000 10/50 | Meter 4,000 10/60 |
| --- | --- | --- | --- | --- |
| Guaranteed item | none | any Legendary, random | the Legendary the player picks | the Legendary the player picks |
| First Legendary, median / p90 day | 37 / 110 | 37 / 62 | 36 / 45 | 32 / 33 |
| Casual 4 d/wk, p90 day | 191 | 107 | 78 | 57 |
| No Legendary at day 180 | 2% (4 d/wk 11%, Basic only 29%) | 0% | 0% | 0% |
| Legendaries per 1,000 tickets | 0.30 | 0.41 (+37%) | 0.61 (+103%) | 0.74 (+147%) |
| New Legendaries at day 180 | 3 | 4 | 7 | 8 |
| Tickets for one chosen Legendary | 63,300 expected, no limit | 44,650 expected (19 x 2,350), no limit | at most 5,000 | at most 4,000 |
| Announcements per 1,000 tickets (Epic) | 0.30 | 0.41 if forced wins announce, 0.30 if not | 0.29 | 0.29 |
| Meets Daniel's wording (pick a target, play and spins fill a meter) | no | **no** | yes | yes |

Both rules are acceptable for fair-first and for the policy. Both remove the zero-Legendary tail. **I recommend the meter (4,000 / 10 / 10 / 60).** Reasons with numbers:

1. Daniel's criterion has a picked target and a meter that play fills. The per-claw rule has neither.
2. The per-claw rule bounds only "some Legendary". The chosen pet still costs 44,650 tickets on average and has no limit. The meter bounds it at 4,000.
3. The per-claw rule loses value as a player collects. The guaranteed Legendary is a duplicate 5% of the time at 1 owned and 53% at 10 owned (refund 100 tickets). The meter prize is never a duplicate.
4. The per-claw count is per claw. A player who splits spins over three claws reaches no limit sooner. The meter counts all three claws.
5. The per-claw rule helps the 4-day casual less (p90 107 days against 57).

The per-claw rule is simpler to build and to explain (no pick screen, no play points, no new save fields beyond three counters). It is a safe fallback if the meter UI (P3) does not ship, because P2 must not go live without P3.

## (d) Abuse and the Robux check

| Attack | Result |
| --- | --- |
| Farm the meter with play | Capped by `PlayDailyCap` per UTC day. A script that plays 6 quick matches (15 s each, `MinMatchSeconds`) gets 60 points a day, so it fills 4,000 in 67 days and nothing else. The cap holds only if the server counts play points once per counted match and stores the day with the points (`playDay`, `playToday`). Bot matches, forfeits and leaves add 0 (spec). |
| Alt accounts | Each alt earns up to 60 points a day and its own ticket income under the same caps. The game has no trading and no gifting between players (`docs/review-policy-odds.md`), so a pet on an alt cannot reach the main account. No value moves. |
| Collusion pair | Two accounts earn play points from the same match, each up to its own cap. This adds nothing the pair cannot earn alone. Ticket ceilings do not change (pair 120). |
| Pick-swapping | Free and unlimited, and points stay. All 19 Legendaries have equal odds and none expires, so swapping gives no gain. The 1 s `PickGapSeconds` limits remote spam. |
| Pick owned at the grant | Handled by spec decision 8 (clear the pick, roll normally, keep the meter). Add a scenario for it. |
| Luck gives the pick first | Pick clears and points stay. If the meter is already full at that moment, points beyond `MeterSize` are lost until the player picks again (see Findings 4). |
| Spin, refund, spin | A duplicate refund returns 5 to 100 tickets. The refund is less than the cost, so the net cost per point is 1.0 to 1.11 tickets. No loop pays. |
| Season claw | The spec does not say if the Season claw adds points. It must not (its pool is not `Catalog.pool(nil)`). Closed now (`Season.Open = false`). |

**Robux ceiling for one chosen Legendary** (100 tickets = 50 R$, 350 tickets = 150 R$):

| Meter size | Tickets | Medium packs only (exact) | Whole Medium packs | Small packs only |
| --- | --- | --- | --- | --- |
| 4,000 (recommended) | 4,000 | 1,714 R$ | 12 packs = 1,800 R$ | 2,000 R$ |
| 5,000 (spec) | 5,000 | 2,143 R$ | 15 packs = 2,250 R$ | 2,500 R$ |

- Before the meter, one chosen Legendary on the Epic claw averages 63,300 tickets, about 27,000 R$ in Medium packs, with no upper limit. The meter cuts that by 94% and bounds it.
- Play points lower the ceiling a little each day (60 points a day is 26 R$ at the Medium rate).
- **Does the meter nudge players to buy?** Yes, in one way: a bar at 90% pulls a player to finish it (goal gradient). The price of the finish is fixed and known, which is better than a gamble with no limit. A buyer does not get more points per Robux: points come from tickets spent, and bought and earned tickets count the same.
- **Policy-safe for a young audience: yes, with conditions.** At common retail rates 1,714 R$ is about 21 USD and 2,143 R$ about 27 USD (my estimate, not checked). That is the ceiling for a guaranteed item the child can see. Conditions:
  1. The shop and the ticket-pack button never sit on the claw screen next to the meter. The HUD Plus beside the ticket count stays outside the meter widget.
  2. The meter shows points and a bar. It never shows "tickets to go" in Robux terms, a countdown, or a loss word.
  3. Restricted players spin earned tickets only (spec decision 10). The meter works the same for them.
  4. No Robux product, boost or perk adds points (spec decision 9). Add a spec check on `Config.Products`.

## (e) The announce gate

| Claw | Legendary odds | Announces now | Announces after (`odds <= 3`, not via meter) | Per 1,000 tickets, before → after |
| --- | --- | --- | --- | --- |
| Basic | 0.5 | yes | yes | 0.10 → 0.10 |
| Epic | 3 | yes | yes (3 <= 3) | 0.30 → 0.30 |
| Super Epic | 12 | yes | **no** | 0.48 → 0.00 |
| Season | 5 | yes | **no** | 0.33 → 0.00 |
| Meter prize | 100 for that play | not applicable | **never** | 0 |

The simulator agrees: 0.10, 0.29 to 0.30 and 0.00 announcements per 1,000 tickets. Per spin: Basic 1 in 200, Epic 1 in 33, Super Epic 0 (was 1 in 8.3). The meter adds Legendaries without announcements: about 0.25 per 1,000 tickets that nobody sees announced. The gate compares to exactly 3, which is the Epic claw's odds. A later change of Epic odds to 3.5 stops Epic announcements with no error. Add a spec check that names this.

## (f) The cost line

| Claw | Exact (`cost * 100 / odds`) | `about` (2 significant figures) | Error |
| --- | --- | --- | --- |
| Basic | 10,000 | 10,000 | 0% |
| Epic | 3,333.3 | 3,300 | -1.0% (understates) |
| Super Epic | 2,083.3 | 2,100 | +0.8% |
| Season (when open) | 3,000 | 3,000 | 0% |

- The line follows any odds change, because it reads `Config.Wheels`. Guard `odds.Legendary` of 0 or nil: return nil, not infinity. Add a spec check with a copied Config.
- Rounding down understates the Epic price by 1%. Round up (3,400) if the line must never understate a price to a child. The error is small either way.
- **The line is honest only if it says "by luck alone".** With the meter, the real expected cost of a Legendary is lower: for a casual, about 1,850 tickets on Basic, 1,350 on Epic and 1,150 on Super Epic (spend plus play points). Spend-only, it is 2,860 / 1,820 / 1,370. A bare "About 10,000 tickets for a Legendary" overstates the Basic price by 3 to 5 times for anyone who uses the meter. Suggested copy: "By luck alone: about 10,000 tickets. With the meter: your pick at 4,000 points." Take the 4,000 from `Config.Pity`.
- The meter moves value to the cheap claw. Basic Legendaries per 1,000 tickets go from 0.10 to 0.40 at 5,000 (0.54 at 4,000/60). This closes most of audit finding 5 (Basic is the worst value for a Legendary): Basic is 4.8 times worse than Super Epic now and 1.6 times worse after.

## Findings (ranked)

1. **Major: MeterSize 5,000 fails the spec wait limit.** First pick day 78 for a 4-day casual and 85 for a slow child on 4 days (limit 60). Fix: `MeterSize = 4000`, `PlayDailyCap = 60`: 57 and 60 days.
2. **Major: the spec's Legendary uplift is too low.** The spec says +67% (spins only). With play points a daily casual gets +103% at 5,000 and +147% at 4,000/60 (0.30 → 0.74 Legendaries per 1,000 tickets). A casual owns 8 Legendaries at day 180, not 3. Daniel must accept this on purpose: Legendaries become common for casual players. The ratio of meter play points to spend is the dial. A bigger meter with fewer play points keeps scarcity but fails finding 1.
3. **Major: the cost line must say "by luck alone"** (section f).
4. **Minor: points are lost when the meter is full and no pick is set.** Spec decision 5 stops points at `MeterSize`. A child who never picks, or whose pick was won by luck, wastes spend. At a full meter a heavy player loses about 170 points a day. Fix: keep storing up to `2 * MeterSize` (never grant two at once), or show the pick prompt at 80% full. No effect on the numbers above because the simulation always has a pick.
5. **Minor: the Season claw and points.** State in the spec that the Season claw adds 0 points.
6. **Minor: the Epic odds equal the announce limit.** A fragile equality (section e).
7. **Info: refunds and announcements do not move** (sections a and e).

## Recommended Config values

```
Config.Pity = {
	MeterSize = 4000,
	PointsPerTicket = 1,
	PlayPoints = 10,
	PlayDailyCap = 60,
	TargetRarity = "Legendary",
	PickGapSeconds = 1,
	MaxTargetId = 64,
}
Config.AnnounceMaxOdds = 3
```

Result in the model: first pick at day 33 (casual daily), 57 (casual 4 d/wk), 42 (light), 36 and 60 (slow, daily and 4 d/wk), 25 (regular 104), 18 (heavy). Worst case 4,000 tickets for one chosen Legendary (1,714 R$ at the Medium rate). A meter fills at 80 Basic, 40 Epic or 16 Super Epic spins, the same 4,000 tickets as the per-claw rule. Update the rule copy with 4,000, 10 and 60 from `Config.Pity` (spec decision 15 shows 5,000, 10 and 50 as example text).

## Simulator spec rows to add (`tests/specs/economy.spec.luau`)

The builder adds `Economy.pityPick(Config, profile, opts)` in `tests/lib/economy.luau`. It returns the first-pick day from income per day, matches per day and `Config.Pity`. The day is deterministic, so no luck model is needed.

1. `Config.Pity` is complete: `MeterSize`, `PointsPerTicket`, `PlayPoints`, `PlayDailyCap` are positive numbers and `PlayDailyCap >= PlayPoints`.
2. `MeterSize / PointsPerTicket` divides by every `Config.Wheels` cost, so a full meter lands on a spin (4,000: 80 / 40 / 16).
3. Worst case: tickets for one chosen Legendary `<= MeterSize / PointsPerTicket`, and the Robux ceiling `MeterSize / PointsPerTicket * 150 / 350 <= 2,150` (flags a raise to 5,000+).
4. First pick for `casualQuests` every day is `>= 14` and `<= 60` days.
5. First pick for `casualQuests` on 4 days a week is `<= 60` days.
6. First pick for a 10-minute day (4 matches) and for 0.6x skill on 4 days a week is `<= 60` days (the slow child row).
7. Fastest free player: `MeterSize / (175 + PlayDailyCap) >= 14` days, with 175 read from the solo, versus, quest and gift ceilings in the report.
8. Play-only fill: `MeterSize / PlayDailyCap >= 60` days (a script cannot fill by play alone in under 2 months).
9. A 24-hour script (`scriptedFarm`) earns at most `PlayDailyCap` play points in one UTC day.
10. Legendary supply: with max play, Legendaries per 1,000 tickets for a casual `<= 0.8` (today 0.74), so a later change of size or cap cannot silently flood Legendaries.
11. Announce gate: with `Config.AnnounceMaxOdds`, Basic (0.5) and Epic (3) announce, Super Epic (12) and the Season wheel (5) do not, a meter prize never announces. A copy of Config with Epic odds 3.5 stops announcing, and the check names it.
12. Cost line: `ticketsFor` returns 10,000 / 3,333.3 / 2,083.3 / 3,000. `about` returns 10,000 / 3,300 / 2,100 / 3,000. A Config copy with Basic Legendary 1% gives 5,000. Odds 0 or nil returns nil.
13. No product in `Config.Products` has a `points` or `pity` field, and no `Config.Pity` key mentions Robux or boost.
14. Duplicates: a meter prize refunds 0. The simulated refund per 1,000 tickets with the meter is within 5% of the baseline for the casual profile.
15. The report prints, for each profile, the first-pick day and the Legendaries per 1,000 tickets. `ENFORCE_FAIR_FIRST` is already `true`.

## Policy re-review row for `docs/review-policy-odds.md`

| Requirement | Where it lives | Status |
| --- | --- | --- |
| A pity meter is a probability modifier: its rule and numbers are shown before every spin | `Config.Pity`; rule copy and "This play: <pet> 100%" on the claw screen (fair-claws P3); `PityRules`; `WheelService` | New. Re-check when P2 and P3 land. The rule copy must read its numbers from `Config.Pity`. |
| Points come from tickets spent (bought and earned tickets count the same) and from counted matches (cap `PlayDailyCap` a UTC day). No product, boost or perk adds points | `Config.Pity`, `Config.Products` (no points field), spec row 13 | New |
| Worst case for a chosen Legendary is `MeterSize` tickets, about 1,714 R$ at the Medium rate; the meter prize is never a duplicate and is never announced | Section (d) and (e) of `docs/reviews/fair-claws-economy.md` | New |
| Restricted players spin earned tickets only and use the same meter | `WheelService` restricted path, spec decision 10 | New |
| The meter is not shown in the shop and has no buy prompt, countdown or loss word | P3 UI brief, `ethics` check | New, re-check with the P3 screenshots |
| Trading of meter prizes | The game has no trading | Not applicable; a future trading card must check it |

## Ethics check (player-motivation, step 5)

| Line | Result |
| --- | --- |
| No loss-framed pressure (streaks, expiring tickets, countdowns) | Pass. Points never expire and nothing resets. Keep copy free of "lose" words. |
| No grinding to exhaustion; daily caps are a feature | Pass. The play cap is 60 points a day. Show "done for today" when the cap is hit. |
| Purchases separate from play | Pass with condition: no shop or ticket-pack button next to the meter or the spin button (section d). |
| No pay-to-win | Pass. The meter changes no match outcome, score or leaderboard. |
| Paid random items: all outcomes and odds shown, odds changes shown | Pass if the rule shows before every spin, including the 100% play. Needs P3. |
| Social pressure positive | Pass. Meter prizes are never announced. Super Epic stops announcing (finding 4 of the audit). |
| Works for a 9-year-old with no Robux | Pass. A free casual gets a chosen Legendary in 33 days (57 on 4 days a week). |

## Assumptions this rests on

| Guess | Where | Event that replaces it |
| --- | --- | --- |
| Matches a day (6 for casual, 4 light) and that the play cap binds | My minute table per game | `match_finished { game, seconds, outcome }` counted per UTC day |
| Players spend all tickets on one claw at once | Audit rule | `WheelPrize` plus a `balance` before each spin |
| A player sets a pick on day 1 and re-picks at once | My model | `PityPick { itemId }` set and clear events, share of players with a pick set, share at a full meter with no pick |
| Casual is 64 a day every day, 57 a day with 10 minutes | `Economy.simulate` with quests and gift | `day_return` over 28 days, tickets per day per player |
| Return days (every day, or 4 days a week) | My choice, from the trend brief | `day_return` per profile |
| Bought-ticket use is weak (1 or 2 Medium packs a week at most) | Trend brief | `purchase` events, share of spend in the first 10 minutes |
| Robux to USD rate (12.50 USD per 1,000 R$) | Common retail rate, not checked | Check the Roblox price page before the policy review |
| Pets cannot be traded or sent | `docs/review-policy-odds.md` | Re-check if any gift or trade card appears |
| Legendary supply of +103% to +147% for a casual is acceptable | Design decision | Pet Book Legendary share at day 28 and day 90, and day-7 and day-28 return before and after P2 |

New events for P2 (so the numbers above can be replaced): `PityPoints { source: spin|play, amount }` on each change, `PityGrant { wheel, spentSinceLast, daysSinceFirstPoint }` on each meter prize, `PityPick { action: set|change|clear }`.

---

# Post-build (2026-12-02): commits 94551c3 and cfa6cb3

Agent: economy-analyst. I did not change `src/`, `Config.luau` or any committed test. I ran a scratch spec (400 simulated players per case, real `PityRules`, real `Config.Wheels` and `DuplicateRefunds`, 19 Legendary pets in `Catalog.pool(nil)`) and deleted it. Trend brief `docs/trends/economy-analyst.md` is current (review by 2026-12-31). Three trends changed my checks: "model spending as weak" (payer at 1 and 2 Medium packs a week), "count return days" (4 days a week), "model any pity rule as a published probability modifier" (the rule and numbers are on the odds list; policy row is Done). Quality lessons: no economy-analyst row touches this task.

## Verdict

**Pass. No Blocker, no Major.**

- Meets fair-first targets: **yes.** The meter changes no odds until it is full, so the first Basic spin (2 to 6 minutes in the simulator) does not move. Casual first pick is day 33, and day 57 on 4 days a week.
- Safe against farming: **yes.** Play points stop at 60 a UTC day. No ticket ceiling moved. Pets and points cannot move between accounts.
- Robux fill is not pay-to-win pressure: **yes, with two watch items** (Findings 3 and 5).

Runs: `lune run tests/run economy` passes (495 checks). `lune run tests/run pity` passes (114 spec checks, 96 scenario checks).

## Days to first pick

Spec rows (`economy.spec`, Epic claw, `Economy.pityPick`) and my own run at the design-time incomes. Limit: 60 days for casual and slow, not under 14 days for any free player.

| Profile | Design report | Spec row now | My run (design income) | Limit |
| --- | --- | --- | --- | --- |
| Casual, every day (64 a day, 6 games) | 33 | 33 | 33 (2,100 tickets spent) | 14 to 60: pass |
| Casual, 4 days a week | 57 | 57 | 57 | at most 60: pass |
| Light, 10 minutes | 42 | 29 | not run | at most 60: pass (see note) |
| Slow 0.6x, 4 days a week | 60 | 60 | **64** at 52 a day | at most 60: edge (Finding 2) |
| Heavy | 18 (171 a day) | 24 (arcade grinder, about 110 a day) | 18 | at least 14: pass |
| Best free player (175 a day) | 17 | not a row (spec row 7 is the formula, 4,000 / 235 = 17) | 17 | at least 14: pass |
| Casual + 1 Medium pack a week | 32 (at 5,000) | not a row | 24 | n/a |
| Casual + 2 Medium packs a week | 26 (at 5,000) | not a row | 19 | n/a |

Note: the spec "light" and "heavy" rows use other income profiles than the design report (light plays solo cabinets, so it earns more; the grinder earns about 110 a day, not 171). The change is in the profile, not in the meter. At the design incomes the numbers match.

## Legendaries per 1,000 tickets

Counted from all Legendary wins, luck and meter, with duplicates. Epic claw unless noted.

| Case | No meter | Meter | Change |
| --- | --- | --- | --- |
| Casual daily, 180 days | 0.31 | 0.70 | +126% |
| Casual daily, 365 days | 0.31 | 0.73 | +135% |
| Casual 4 days a week, 180 days | 0.31 | 0.73 | +135% |
| Heavy, 180 days | 0.31 | 0.61 | +97% (the cap and the pool stop the gain) |
| Basic claw only, casual | 0.10 | 0.49 | +390% |
| Super Epic claw only, casual | 0.47 | 0.86 | +83% |
| Spec row 10 (closed form) | n/a | 0.79 | limit 0.8 |

- Daniel accepted about +147%. The measured gain is +126% to +135% for a casual, so it is inside what he accepted. The closed-form spec figure (0.79) is 7% above the real rate because it ignores duplicates and wins by luck of the pick.
- New Legendary pets for a casual by day 180: 3.4 → 7.7. By day 365: 6.4 → 15.3 of 19.
- The Basic claw is now only 1.8 times worse than the Super Epic claw for a Legendary (was 4.7 times). This closes audit finding 5.

## Farming and abuse

| Attack | Result |
| --- | --- |
| Game points | `PityRules.addPlay` stores `playDay` and `playToday` and stops at `PlayDailyCap` 60 a UTC day. A 24-hour script gets 60 a day, which fills 4,000 in 67 days. Spec row 9 and scenario pass. Bot matches add 0 (`StationService` skips `botMatch`). Counted rule is `QuestRules.counts` (15 s minimum). |
| Alt accounts | Each alt gets its own cap and its own ticket ceilings. The code has no trade, no gift and no pet transfer (grep of `Net.luau` and `src/server`), so a pet or point on an alt cannot reach the main account. No value moves. |
| Refund loop | A spin never pays back its price. If a player owns every item, the average refund is 19% (Basic), 18% (Epic) and 13.5% (Super Epic). So a point costs at least 0.81 tickets net. No loop pays. |
| Pick swapping | Free, points stay, all 19 Legendaries have equal odds. The 1 s gap limits spam. |
| Robux product adds points | No. Points come only from `PityRules.spin` (ticket price) and `PityRules.addPlay`. `ShopService` and `Config.Products` have no reference. Spec row 13 and scenario 16 pass. |
| Season claw | Adds 0 points (`spinPoints`). It is closed (`Season.Open = false`). |

## Robux fill and the young-audience check

My run: a payer who buys Medium packs (350 tickets, 150 R$) and spins the Epic claw.

| Case, 180 days | New Legendaries, no meter → meter | R$ spent | R$ per extra Legendary, no meter → meter |
| --- | --- | --- | --- |
| Free casual | 3.4 → 7.7 | 0 | n/a |
| 1 Medium pack a week | 5.8 → 12.6 | about 3,750 | 1,560 → 765 |
| 2 Medium packs a week | 7.8 → 15.3 | about 7,650 | 1,740 → 1,005 |

- The worst case for one chosen Legendary stays at 4,000 tickets, 1,714 R$ at the Medium rate (1,800 R$ in whole packs). Before the meter it averaged 63,300 tickets with no limit.
- Robux now buys Legendaries about twice as cheaply as before. The free casual gains by the same factor, so the gap between payer and free player does not widen: 1.7 times before, 1.6 times after (1 pack a week); 2.3 times before, 2.0 times after (2 packs a week). A free casual gets a chosen pet in 33 days.
- Bought and earned tickets give the same points, as Daniel chose. There is no bonus for Robux.
- Robux saves 9 to 14 days on the first pick and no more. It does not touch a match, a score or a leaderboard.

## Ethics check (player-motivation, step 5)

| Line | Result |
| --- | --- |
| No loss-framed pressure | Pass. Points never expire, nothing resets when a pick changes, copy has no countdown and no loss word (`Config.Pity.Copy` read in full). |
| No grinding to exhaustion | Pass. Cap of 60 game points a day. The bar shows "points / 4,000" only. |
| Purchases separate from play | Pass with a watch item. The meter has no buy prompt, no "tickets to go" and no Robux text (`WheelMenu` comment at line 574 and the Copy table). The existing balance Plus sits in the same header, 16 px from the meter capsule (`Config.Pity.UI.HeaderGap`). Restricted players see no Plus (`host.shopAllowed()`). The reveal screen has no shop link. |
| No pay-to-win | Pass. No match, score or leaderboard effect (scenario checks meter on and off). |
| Paid random items | Pass. The rule, its numbers and "This play: <pet> 100%." show before every play. The odds list keeps the published odds for other plays. Restricted players spin earned tickets only. No trading. |
| Social pressure positive | Pass. A meter prize is never announced. Super Epic and season wins stop announcing (Basic 0.10 and Epic 0.30 per 1,000 tickets stay). Spec row 11 and the wheel spec pin Epic at exactly 3. |
| Works for a 9-year-old with no Robux | Pass. A free casual who picks on day 1 has a guaranteed pet by day 33 (day 57 on 4 days a week). |

## Findings

1. **Minor: spec row 10 has 0.01 of headroom** (0.79 against a limit of 0.8). A small change to size, cap or odds fails the run. That is the purpose of the row, but the next change will need an on-purpose edit. No action now.
2. **Minor: the slowest child is at the edge.** 0.6x skill on 4 days a week takes 60 days in the spec and 64 days at 52 tickets a day (the whole-spin step costs 1 to 2 active days). The limit is 60. I do not recommend a change now: the child still gets a first spin on day 1, and play alone then needs 67 days at a cap of 60. If Daniel wants margin, a higher `PlayDailyCap` is the dial. I did not run it, so I give no number.
3. **Minor: the goal-gradient pull to buy.** A bar at 90% (3,600 points) is 400 tickets from the pick, about 171 R$ in a Medium pack. The copy does not say so, which is correct. Keep it that way. Do not add a "buy to finish" button or a "tickets to go" line to the meter, and do not move the Plus next to the Spin button.
4. **Info: Legendary pet runway.** A casual owns 15.3 of 19 Legendary pets by day 365 and a heavy player owns all 19 (16.3 at day 180). After that the points have nothing to buy (the UI says "All Legendary pets found." and the points stop at 4,000). New Legendary pets are needed within a year. The planned pet batches (trend brief) help. Re-run this report when the Legendary pet count changes.
5. **Info: points above 4,000 are dropped when no pick is set.** A casual who never picks loses about 56 points a day and gets the published odds (0.31, no uplift). Picking later gives the pet on the very next play, so the player loses only the surplus. The UI line "Meter full. Pick a Legendary pet." covers it.
6. **Info: net cost of the 4,000 points is lower than gross.** Refunds take 5% to 10% off a typical player's spend (49 to 101 tickets per 1,000 in my run). The Robux ceiling of 1,714 R$ is a gross figure and stays a safe upper bound.
7. **Info: analytics are not built.** No `PityPoints`, `PityGrant` or `PityPick` event exists in `src/server`. The model guesses below stay guesses until they do.

## Recommended Config changes

None. `MeterSize` 4,000, `PlayPoints` 10, `PlayDailyCap` 60 and `AnnounceMaxOdds` 3 produce the results above. `ENFORCE_FAIR_FIRST` is already `true` in `tests/specs/economy.spec.luau`.

## Assumptions this rests on

| Guess | Event that replaces it |
| --- | --- |
| A player sets a pick on day 1 and sets the next at once | `PityPick { action }` and the share of players with a pick, and at a full meter with no pick |
| Games a day (6 casual) and that the cap binds | `MatchFinished` count per UTC day per player |
| Income a day (64 casual, 52 slow, 171 heavy) | tickets per day per player from `day_return` |
| Payer buys 1 or 2 Medium packs a week at most (trend brief) | `purchase` events and share of spend in the first 10 minutes |
| Legendary uplift stays near +130% in real play | `PityGrant { wheel, spentSinceLast, daysSinceFirstPoint }` and Legendaries per 1,000 tickets, retune if 25% above the model |
| Pets cannot be traded or sent | Re-check if a gift or trade card appears |
| Robux to USD rate | Roblox price page |

Next step: build the three events of finding 7 before launch (a card for the main session). Then compare the live Legendaries per 1,000 tickets and the share of plays paid with bought tickets to this report.
