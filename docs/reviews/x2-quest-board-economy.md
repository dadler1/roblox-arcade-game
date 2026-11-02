# Economy report: X2 quest board, 90-day catalog re-run
Date: 2026-11-01 · Pack: `docs/cards/x2-quest-board.md` · Trends: `docs/trends.md` is current (review by 2026-12-31). Its economy-analyst guidance (count return days over 28 days, 10-minute day as the lower bound of a satisfied visit) made me add a realistic-attendance run (casual 4 days in 7, regular 5 in 7) next to the play-every-day run, and check the weekly goal against play days rather than only per-day tickets.

Method: `lune run tests/run economy` first (92 checks pass, `ENFORCE_FAIR_FIRST` already true). Then a scratch copy of `tests/lib/economy.luau` plus a scratch spec (both deleted afterwards; `src/` and `Config.luau` untouched) added quest income, gift income, a wheel-spending model and the catalog. 2,000 runs per cell, 400-day horizon so the 100% day can be projected past day 90.

## Verdict
- **Meets fair-first targets: yes.** First Basic spin stays well inside 20 minutes on every new-player profile, and quests only make it faster (see below). A casual player earns a Basic spin every 0.85 days with quests and gift (0.87 with weekly 20), against a target of 2.
- **Safe against farming: yes.** Ceilings are as in the earlier report (10 a day and 30 a week per account, outside the caps). Weekly 20 lowers the worst day from 205 to 195 and the worst week from 1,195 to 1,185. I did not re-model collusion; no transfer code exists, so alt accounts only multiply their own ceilings.
- **Catalog pace: quests plus gift pull every profile 12-36% earlier, and the decision rule's trigger fires.** Heavy players reach 80% before day 45 with quests on (Heavy A 44, Heavy C 34, Heavy B 30, best-value spending). But the trigger is mostly not caused by quests: Heavy C and B were already at day 40 and 34 with no quests and no gift. And weekly 20 moves heavy players by at most 1 day, so it is the rule's lever but not a real fix (finding 2).

## Table: days to reach 50% / 80% / 100% of the 40-item ticket pool
Median day over 2,000 runs, player plays every day, completes all three quests every day, claims the gift every day, and spends all tickets on wheels with the best-value policy (saves for whichever wheel gives most new items per net ticket; this is the fastest realistic play and so the safe side for the day-45 test). ">400" means the median run had not finished by day 400. 100% needs all 4 Legendaries, so it is a long tail for everyone.

| Profile (play tickets/day) | A. No quests, no gift (the catalog sizing basis) | B. Gift only | C. Quests 3/3/4 + weekly 30 + gift | D. Quests + weekly 20 + gift |
|---|---|---|---|---|
| Casual, 20 min mixed (38.5) | 40 / 128 / >400 | 34 / 109 / >400 | **26 / 82 / 328** | 27 / 85 / 341 |
| Regular, 45 min mixed (78.0) | 20 / 63 / 253 | 18 / 59 / 235 | **16 / 50 / 196** | 16 / 50 / 199 |
| Heavy A, 120 min solo arcade at caps (90.0) | 17 / 54 / 215 | 16 / 51 / 203 | **14 / 44 / 175** | 15 / 45 / 177 |
| Heavy C, 75 min all games (124.7) | 13 / 40 / 156 | 12 / 38 / 153 | **11 / 34 / 136** | 11 / 34 / 137 |
| Heavy B, 120 min all games (144.0, near the 150 ceiling) | 11 / 34 / 137 | 11 / 33 / 131 | **10 / 30 / 120** | 10 / 30 / 120 |

Quests alone (C against B, 80%): casual 109 to 82 days, regular 59 to 50, Heavy A 51 to 44, Heavy C 38 to 34, Heavy B 33 to 30. Quests plus gift against the old basis (C against A): casual 128 to 82 (36% sooner), regular 63 to 50 (21%), Heavy A 54 to 44 (19%), Heavy C 40 to 34 (15%), Heavy B 34 to 30 (12%).

Lower-bound pace, for a player who only ever spins the Basic wheel (80% day; A / B / C / D): casual 140 / 119 / 92 / 93, regular 68 / 64 / 55 / 56, Heavy A 60 / 56 / 49 / 50, Heavy C 43 / 41 / 38 / 38, Heavy B 37 / 37 / 33 / 33. Here only Heavy A stays at or after day 45.

Realistic attendance (best-value spending; 50% / 80% / 100%; A / B / C / D):
- Casual playing 4 days in 7: A 69 / 222 / >400, B 59 / 191 / >400, C 43 / 137 / >400, D 44 / 141 / >400.
- Regular playing 5 days in 7: A 27 / 88 / 354, B 25 / 81 / 326, C 21 / 68 / 274, D 22 / 70 / 279.

Share of the pool owned on day 90 (best-value, plays daily, A to C): casual 71 / 74 / 81%, regular 86 / 87 / 90%, Heavy A 89 / 90 / 92%, Heavy B 95 / 96 / 96%.

Catalog size: 40 items (16 Common, 12 Rare, 8 Epic, 4 Legendary) is the decided design (`docs/design.md`, Cosmetics) but **not built**: `Catalog.luau` holds 15 placeholder items. It is a design number, not a simulator number. Wheel odds and costs come from `Config.Wheels`, refunds from `Config.DuplicateRefunds`, picks are uniform within a rarity (`WheelRules.roll`), there is no pity rule.

## Findings
1. **Quests plus the gift move catalog progress about 12-36% sooner; casual players gain most.** A casual player reaches 80% on day 82 instead of 128, and half the pool on day 26 instead of 40. With a realistic 4-days-in-7 habit it is day 137 instead of 222. That is the intended "steady progress for casual players" and does not break the 90-day shape for casuals; it does remove the old cushion.
2. **Decision rule: the trigger fires, but weekly 20 does almost nothing for it.** With weekly 30, 80% lands on day 44 (Heavy A), 34 (C) and 30 (B), so by the rule as written the answer is weekly 20. Weekly 20 gives 45, 34 and 30: at most 1 day. Reasons: the weekly is only 4.3 tickets a day (2.9 at 20) against 110-165 total for heavy players; the daily 10 and the gift do the work (quests with no weekly at all: 47 / 35 / 31). Heavy A is within sampling noise of day 45 (p10 is day 34). With Basic-only spending only Heavy C and B are under 45 (38 and 33); Heavy A is 49. Even with no quests and no gift Heavy C (40) and Heavy B (34) were already under 45, so the design's "heaviest reach about 80% around day 45" was already optimistic for anyone above about 100 tickets a day. Heavy A with quests (day 44) lands almost exactly on the design intent.
3. **Weekly 20 is cheap for casual players, so following the rule costs little.** Casual 80% moves from day 82 to 85 (141 against 137 at 4 days in 7), play-plus-quest-plus-gift income from 59.2 to 57.8 a day, Basic spin every 0.85 to 0.87 days. Quest share falls from 24.1% to 22.2%.
4. **The real lever is the planned 10-item drop, not the quest numbers.** With 10 extra items at day 46 (composition 4/3/2/1 is my guess), Heavy A with quests still gets 80% of the old 40 on day 44, one day before the drop; Heavy C and B get there 10-15 days before it, so they wait 11-15 days for new items (80% of 40 on day 34 and 30, 100% on day 136 and 120). Pulling the drop to about day 35 would cover all three.
5. **100% of the pool is a long tail by design.** Basic-only spenders do not finish within 400 days in most profiles. Casual plays-daily with best-value spending finishes on day 328; at 4 days in 7 it is past day 400. No profile finishes inside 90 days, so "completionist before day 90" is not a risk.
6. **Quest share of total daily tickets (the pack's definition: quests at full completion over play + quests + gift, on play days).**

   | Profile | Play | Quests (weekly 30) | Gift | Total | Quest share (weekly 30) | Quest share (weekly 20) |
   |---|---|---|---|---|---|---|
   | Casual | 38.5 | 14.3 | 6.4 | 59.2 | 24.1% (27.1% without gift) | 22.2% |
   | Casual at 0.6x skill | 29.5 | 14.3 | 6.4 | 50.2 | 28.5% | 26.4% |
   | Regular | 78.0 | 14.3 | 6.4 | 98.7 | 14.5% | 13.2% |
   | Heavy A | 90.0 | 14.3 | 6.4 | 110.7 | 12.9% | 11.8% |
   | Heavy C | 124.7 | 14.3 | 6.4 | 145.4 | 9.8% | 8.9% |
   | Heavy B | 144.0 | 14.3 | 6.4 | 164.7 | 8.7% | 7.9% |

   Under the 30% retune trigger everywhere. The 0.6x-skill casual player is the near miss at 28.5% with weekly 30 (about 1.5 points of headroom); weekly 20 gives 3.6 points.
7. **First Basic spin for a new player: still inside the fair-first target, and quests only help.** Minutes of play, simulator grain is one play (about 1-2 minutes), welcome grant 20 included. Quests assume the starter set from the pack: Play slot (+3) on the first different game, Score goal (+3) following the first match's game and not counting the first match itself, mog (+4, 2 minutes assumed, no ticket income meanwhile).

   | New-player profile | Now | With quests, no mog taken first | With quests, mog taken first |
   |---|---|---|---|
   | Mixed games | 14.3 | 13 | 9 |
   | Mixed games at 0.6x skill | 19 (just into day 2) | 18.2 (inside session 1) | 16.3 |
   | Solo cabinets only (S1 hint) | 5.7 | 4.3 | 6.3 |

   All are under 20 minutes. The 9-minute figure is a grain effect (the Basic cost is crossed about 0.5 tickets early at the Basket Toss play), so the real range for the mixed player is about 9-13 minutes. The pack's tripwire "first Basic spin under 10 minutes" is therefore on the line for a player who does the mog first. Treat it as a measure to watch in the data, not a defect: the fair-first target is an upper bound of 20 minutes, and 10 minutes is the generosity alarm. If it trips in real data, lower the starter Play slot head start before touching the rewards.
8. **Ceilings (unchanged from the earlier report, weekly 30 / 20).** Worst day per account: 165 (175 on a gift step-7 day, 205 / 195 if that day also pays the weekly). Worst week 1,195 / 1,185 (was 1,050). Colluding pair 120 to 150 a day.

## Recommended Config changes
Follow the decision rule and use weekly 20, but do not expect it to hold heavy players back.
- `Config.Quests.Weekly.reward = 20` and `Config.Quests.WeeklyCeiling = 20`. Keep `Slots` 3/3/4 and `DailyCeiling = 10`. Result: casual 80% on day 85 (from 82), heavy 80% on day 45 / 34 / 30, casual income 57.8 a day, quest share 22.2%.
- If Daniel prefers weekly 30: it is defensible. The weekly is worth at most 3 days of progress for any profile and keeps the "3 days a week" goal at its stronger value; the shipped differences are inside the noise of this model.
- Move the first catalog drop (about 10 ticket-pool items) from about day 45 to about day 35, or ship the Season 1 wheel (12 items, 3-4 weeks after launch) with it in view. This is the change that covers Heavy C and Heavy B. It goes in `docs/design.md`, Cosmetics, "A drop of about 10 ticket-pool items around day 45".
- Do not cut the daily slots to protect day 45: quests as a whole are worth about 7 days for Heavy A (gift only: day 51; daily slots only: 47; with weekly 30: 44), and the daily slots are the part that gives casual players a reason to return on separate days.
- Simulator: add quest and gift income to `tests/lib/economy.luau` (a `quests` and a `gift` flag on profiles plus a quest-share output) and extend `tests/specs/economy.spec.luau`. Raise the "solo caps plus versus cap" check from 150 to 175, plus the weekly (20 or 30) on a payout day. `ENFORCE_FAIR_FIRST` is already true, so no change there. Add the catalog model from this run as a spec so the day-80% numbers are regression-checked once the real catalog exists.

## Ethics check
- No loss-framed pressure: pass (nothing expires, missed days pause; the 4-days-in-7 run shows a casual player who skips days still progresses faster than before).
- No grinding to exhaustion: pass (10 a day and a weekly ceiling; quests are only 8.7-12.9% of a heavy player's daily tickets, so they are not what drives long play).
- Purchases separate from play and no pay-to-win: pass (quests pay earned tickets; Robux still only buys tickets and boosts, and no quest pays more because of a boost).
- Paid random items: unchanged. Quest and gift tickets are earned tickets, so restricted players can spend them on spins; no new wheel.
- Works for a 9-year-old with no Robux: pass, and better than before (casual 80% day 82 instead of 128).
- Watch: faster catalog completion shortens the time before a completionist runs out of things to chase. That is a content-supply matter (the drop, Season 1), not a fairness one.

## Assumptions this rests on
- **Every player plays daily and completes all three goals** (and claims the gift). This is the fast bound; the 4-in-7 and 5-in-7 runs show real pace is slower. Replace with `QuestDone` (goal kind, playtime bucket), a quest-completion funnel and the gift-claim events.
- **Heavy A, B and C are my definitions.** The original catalog sizing run is not in the repo, so the profiles are not the ones it used (the design only says the heaviest reach about 80% near day 45). Heavy B is near the 150-ticket-a-day theoretical ceiling and is an upper bound. Replace with the real distribution of tickets earned per day per player (reason-tagged `addTickets` events) and use its 90th and 99th percentiles.
- **Play income per day** comes from `Economy.ASSUMPTIONS` (minutes per game, average skill, 50% win rate). Replace with `MatchScore` and `PayoutLimited` data.
- **Spending policy:** all tickets go to wheels, Basic-only or best-value. Real players split tickets with snacks, the shop and Robux-priced goals. Replace with `WheelPrize` events (rarity, new or duplicate) and ticket-sink events by SKU.
- **Catalog:** 40 items at 16/12/8/4, uniform within a rarity, no pity, refunds from `Config.DuplicateRefunds`. The Season 1 pool (12 items), the seasonal wheel, direct fixed-price cosmetics and the day-45 drop composition (4/3/2/1) are not in the base run. Measure collection size per player by days since first visit.
- **Weekly goal** modelled as designed: pays once per Monday-started UTC week, needs 3 new distinct days, count resets on payment. The week alignment of real players varies; it does not change the averages.
- **Quest time cost:** quest play is assumed to happen inside the player's existing minutes (no extra tickets per minute). The first-session mog is assumed to take 2 minutes with no play income. Replace with the minutes-to-finish-all-three median from the pack's metric 2.
- **The daily gift is provisional** (not in `Config`): 5 tickets a step, 15 on step 7, claimed on every play day. A different gift changes every number in columns B to D equally.
