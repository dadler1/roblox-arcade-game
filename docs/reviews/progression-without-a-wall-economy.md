## Economy report: progression without a wall (R-0048; R-0047 and Fizz Float R-0027 folded in)
Date 2026-11-13. Analyst: economy-analyst. Pack input: `docs/cards/progression-without-a-wall-spec.md`. Trends brief current (review by 2026-12-31, not passed). Nothing in `src/`, `tests/` or `Config.luau` was edited. The numbers come from a scratch model kept outside the repo (scratchpad: `model.luau`, `run1` to `run9`). It loads the real `Config.luau`, `PayoutRules.luau` and `tests/lib/economy.luau` and **reproduces the repo simulator exactly** on today's rules (casual 38.5, board gamer 34.5, solo grinder 90.0, new player 44.5, 0.6x newcomer 29.5, solo-hint newcomer 80.0, colluding account 60.0, friend pair 33.75; first Basic spin 28.25 / 69 / 9.97 / 14.25 / 19.15 / 5.66 / 31 / 78 min). `lune run tests/run economy` still passes (287 checks). It adds the shared pool (day, week, rolling window), the taper, versus options, minute timing, days of the week, Mastery and the Wishlist meter.

Trends that changed what I checked: "count return days over 28 days" (section 1: how many days a week the arcade pays under each window), "use a 10-minute day as the lower bound" (casual and 10-minute visitors never touch the pool: section 1), "model spending as weak" (section 4: the free path to a named item is the headline number, Robux is judged last), "model the feedback loop ticket to spin to item" (section 4: the meter is a new point on that loop). Quality lessons applied: "Ask for approvals in the chat" (every option that is Daniel's call is in the last section with my recommendation, none is decided here). The visual-quality row does not apply.

**Verdict**
- Meets fair-first targets: **yes** for the recommended package (day pool + taper, R-0047, meter with 1 play point a day). Casual, board gamer and every newcomer first-spin time are exactly today's (or faster); nothing reaches a casual's pocket.
- Safe against farming: **yes** for the recommended package (solo 90 a day, versus 60, pair 120, hub 60, scripted farm 630 a week). **No** for two parts of the spec as written: the weekly window (a sustained raise for non-daily heavy players and a 1,260 ticket 7-day window) and uncapped Mastery XP (an idle or scripted account reaches level 50 in 1.9 days against 27 for a dedicated honest player, and there is no "done for today" moment).
- Spec claim "no weekly total higher than today": **true for the ceiling (630) and for the calendar week; false for most profiles' actual earnings** (Basket Toss fan 140 to 630 a week, heavy all-games 980 to 1,050, any heavy player who skips days under the weekly window). Say "ceiling not higher".

### 1. Profile table (28-day model, steady days 8 to 28; first Basic / Epic / Super Epic spin in play minutes, 7 days)
Smart player (skips a game that pays 0). Quests and gift are not in the tickets/day (they sit outside every cap). "wk" is tickets a week. Regular is a stand-in mix (4 cabinets and 4 social games in 45 min, 96.5 a day today; the funnel report's own mix was not recorded and gave 94.5).

| Profile | Today: tickets/day (wk), B/E/S | Day pool 90 + taper | Week pool 630, guard 270 |
|---|---|---|---|
| Casual 20 min | 38.5 (270), 28/52/128 | same | same |
| Board gamer 45 min | 34.5 (242), 69/130/- | same | same |
| Regular 45 min | 96.5 (676), 21/49/112 | 99.0 (693), 21/44/111 | 99.0 (693), 21/44/111 |
| Heavy solo 120 min | 90.0 (630), 10/37/86 | 90.0 (630), 9/24/55 | 90.0 (630), 9/23/78 |
| Heavy all games 120 min | 140.0 (980), 21/48/142 | 150.0 (1,050), 21/46/132 | 150.0 (1,050), 21/46/113 |
| Newcomer, mixed | 44.7 (313), 14/34/89 | 45.7, 14/34/88 | 45.7, 14/34/88 |
| Newcomer 0.6x skill | 31.7 (222), 19/45/- | same | same |
| Newcomer 0.6x with quests and gift | 31.7, 13/30/78 | same | same |
| Newcomer, solo-hint path | 78.7 (551), 6/19/51 | 90.0 (630), 6/15/46 | 90.0 (630), 6/15/41 |
| Colluding pair (one account always wins, versus) | 60 each, pair 120 (840 a week) | unchanged (versus stays outside) | unchanged |
| Hub account (wins from many alts) | 60 (420 a week) | unchanged | unchanged |
| Scripted farm, arcade 24 h | 90 (630) | 90 (630) | 90 (630) |
| Scripted farm plus hub | 150 (1,050) | 150 (1,050) | 150 (1,050) |

Players the spec helps (all hit today's per-game walls well under 90, now they can use the whole pool):

| Profile (60 min a day unless noted) | Today a week | Day pool | Week 270 | Week 180 | Rolling 7-day pool, guard 270 |
|---|---|---|---|---|---|
| Basket Toss only | 140 | 630 | 630 | 630 | 630 |
| Basket Toss + Snake | 280 | 630 | 630 | 630 | 630 |
| 3 cabinets | 420 | 630 | 630 | 630 | 630 |
| Heavy 120 min, Sat and Sun only | 180 | 180 | **540** | 360 | 540 |
| Heavy 120 min, Mon Wed Fri | 270 | 270 | **630** | 540 | 630 |
| Heavy 120 min, 5 days | 450 | 450 | 630 | 630 | 630 |
| Casual, 3 days a week | 115.5 | 115.5 | 115.5 | 115.5 | 115.5 |

**Findings 1.1 to 1.7 (Part 1 of the brief)**
1. **The first column of the second table is the real change.** The pool is a pure gain for anyone who loves one or two cabinets (Basket Toss fan 20 to 90 a day, 4.5x) and for heavy players whose mix leaves a cap unused (heavy all-games +10 a day, +7%). The ceiling is unchanged (90 a day), nobody earns more than a player who rotates all five cabinets today. Rate: **Minor**; it is a deliberate, welcome transfer to specialists, but the pack and AC8 must say "ceiling" not "weekly total".
2. **The taper does not delay the wall; the pool sets it.** A solo grinder reaches the pool at play minute **21** (today 36, because today's slowest cabinets still have room at minute 21). Share of a 2-hour rotating session that pays 0: today **70%**, day pool **84%**, week pool 77% on average (Mon 28%, Tue 26%, Wed 83%, **Thursday to Sunday 100%**), guard 180 79%, no guard 75%. Heavy all-games: 27% / 28% / 26%, last paying minute 81 / 83 / 89. Taper rate barely moves it: 0.25 gives minute 22.7, 0.5 gives 20.7, 0.75 gives 19.4 (single-game fans: Basket Toss only wall at minute 2 today, 14 at 0.5, 25 at 0.25). So "no wall" is delivered for the one-game fan (their wall moves from minute 2 to 14 and pays 4.5x) and **not** for the rotating heavy player, whose free play now stops 15 minutes earlier and pays the same 90. That is the Mastery track's job (AC4, AC12); do not promise more in the copy. Rate: **Major** for the framing, no change to numbers.
3. **Week mode front-loads and strands.** Heavy solo under week 270 earns 270, 270, 90, 0, 0, 0, 0 (last paying minute 86, 89, 20, then nothing): four dead days a week, against seven 90-ticket days today. Arcade return days a week fall from 7 to 3 for heavy players. Quests and the gift still pull them back, but the arcade pays for 3 days, not 7 (trend: count return days over 28). Rate: **Major**.
4. **Week mode raises the weekly income of every heavy non-daily player, permanently, every week.** Weekend heavy 180 to 540 (3.0x), three days 270 to 630 (2.3x), five days 450 to 630. Casual and board gamer do not move. This is the opposite of "no weekly total higher than today". It also removes the daily reason to return for arcade tickets. Rate: **Major** (not a Blocker: the ceiling holds and nothing is farmable beyond it).
5. **The rolling-window issue is real and the spec's 1,080 is the wrong number.** With a calendar week pool 630 the most any 7 consecutive UTC days can hold is **1,260** at guard 270 (Fri 270, Sat 270, Sun 90, then Mon 270, Tue 270, Wed 90), checked in the simulator. 1,080 is the 4-day window (Sat, Sun, Mon, Tue). 14 days: 1,890 against 1,260. It cannot be repeated every week: the surplus is one extra pool per shift of the pattern (any horizon is at most (full weeks x 630) + 630). Rate: **Minor** for supply, but it breaks any "7-day" ceiling row.

   | Guard | 2 days | 4 days | 7 days | 14 days | 28 days |
   |---|---|---|---|---|---|
   | Today (90 a day) | 180 | 360 | 630 (about 715 in a real 168 h window: 8 cap windows) | 1,260 | 2,520 |
   | Calendar week, guard 270 | 540 | 1,080 | **1,260** | 1,890 | 3,150 |
   | Guard 180 | 360 | 720 | 1,170 | 1,800 | 3,060 |
   | Guard 135 | 270 | 540 | 945 | 1,575 | 2,835 |
   | Guard 120 | 240 | 480 | 840 | 1,470 | 2,730 |
   | Guard 105 | 210 | 420 | 735 | 1,365 | 2,625 |
   | No guard | 1,260 | 1,260 | 1,260 | 1,890 | 3,150 |
   | Rolling 7-UTC-day pool 630 | 540 (guard 270) | 630 | 630 (900 in a real 168 h window = 630 + guard) | 1,260 | 2,520 |
6. **Does a lower guard fix it? Only if it is near 90.** Guard 180 leaves 1,170 (+86%), 135 leaves 945 (+50%), 105 leaves 735 (+17%); at 90 it is the day pool. **A rolling-window pool** (sum of the last 7 UTC-day buckets at most 630, with a 7-number array in `arcadePool`) holds any 7 UTC days to 630 and a real 168 h window to 630 + guard (900 at 270, 765 at 135). It fixes the window but **not** findings 3 and 4 (still 270/270/90/0/0/0/0 for a daily heavy player; weekend heavy still 540), and its bar drains as old days roll off, which conflicts with the copy rule "fills, never drains" unless it is worded as room rather than total. A guard of 270 or 180 with calendar weeks is not a fix.
7. **Scripted farm and every cap-based ceiling hold in all modes**: 630 a week arcade, 1,050 with a versus hub, in day, calendar-week and rolling forms. A UTC day boundary lets a 24 h window straddle two pools (90 + 90), but today's window has the same property (a 1-ticket payout 24 h earlier starts it), so day mode is no worse than today (720 against about 715 in 168 h).

Newcomers: week and day mode are identical for them (their first three days never reach 90 or a guard). The solo-hint newcomer is faster (day 1 90 not 80, Epic spin 15 min not 19, Super 46 not 51), which is inside fair-first.

### 2. Can versus (cap 60) join a weekly pool?
Not without weakening the collusion ceilings, and it buys honest players nothing (a board gamer never reaches 60: 34.5 a day, 49.5 after R-0047).

| Option (versus) | Pair per day | Pair a week | Hub per day | Hub best 7 days (idle then burst) | Pair best 7 days |
|---|---|---|---|---|---|
| **Daily 60 (today, recommended)** | 120 | 840 | 60 | 420 | 840 |
| Weekly 420, guard 120 | 126 (186 with R-0047) | 840 | **120** | **780** | 882 (1,302 with R-0047) |
| Weekly 420, no guard | 126 (186) | 840 | **420 in one day** | **840** | 882 (1,302) |
| Weekly 420, guard 90 | 126 (180) | 840 | 90 | 630 | 882 (1,260) |

The weekly total is equal to today's in every row (the pair is 2 x 420 = 840), but the day and rolling ceilings double for a hub (60 to 120, or 420 in a day with no guard) and, with R-0047, a pair's day rises from 120 to 186. The daily cap is what makes a hub account worth only 60. **Recommend Decision 1(a): versus stays daily 60 outside the pool.** (Collusion check with R-0047: uncapped pair total 126 to 186, capped at 2 x 60 = 120 either way, hub 60. A draw pays both players 2 or 3, still below a win, so no draw trading.)

### 3. Mastery: pacing, cost to a casual, XP farming
Model: XP per play = 10 x match minutes (assumed 80% of the play minutes in `ASSUMPTIONS`, capped 600 s) + 5 x bonus rate (assumed 50% for versus wins and podiums, 10% for solo personal bests). That is about **8.4 XP per play-minute in every game** (Snake 8.2, Checkers 8.4, Racers 9.3). Level n costs min(100 + 50(n-1), 600): cumulative 450 XP (level 3), 3,250 (10), 9,250 (20), 18,250 (35), 27,250 (50), which is **0.9 h / 6.4 h / 18.3 h / 36 h / 54 h of play in one game**. Not measured: the 80% and the bonus rates.

| Profile | XP a day (games) | Main-game days to L3 / L10 / L20 / L35 / L50 | Total mastery 25 / 60 / 120 at day |
|---|---|---|---|
| Casual 20 min | 163 (6) | 8.9 / 64 / 183 / 361 / 540 | 35 / 134 / 350 |
| 0.6x newcomer 20 min | 150 (6) | same as casual (XP is time-based, not skill-based) | 40 / 147 / 379 |
| Board gamer 45 min | 382 (3) | 3.0 / 21 / 61 / 120 / 180 | 22 / 73 / 168 |
| Regular 45 min | 367 (8) | 4.5 / 32 / 92 / 181 / 270 | 15 / 54 / 143 |
| Heavy solo 120 min | 992 (5) | 1.7 / 12 / 35 / 69 / 103 | 6 / 24 / 60 |
| Heavy all games 120 min | 1,002 (9) | 2.0 / 14 / 41 / 81 / 121 | 5 / 18 / 49 |

- **A real goal for a heavy player: yes.** A heavy player spread over 5 to 9 games reaches the top trail (total 120) at day 49 to 60 and level 50 in a main game at day 103 to 121 (27 days if they focus one game for 2 h a day). All nine tracks to level 50 is 245,000 XP, about 245 days at 1,000 XP a day. There is no wall before month 8.
- **Costs a casual nothing: yes.** Mastery pays no tickets or aura (AC3), so every casual and newcomer ticket number above is unchanged. It is a goal that arrives slowly for them (level 3 in 9 days, total 25 in 5 weeks): fine as a visible bar, it asks for nothing.
- **XP farming, the two-accounts-one-opponent case: the 50% rule is not the problem.** Per account the XP rate is 10 per match-minute whatever the opponent. The 15-second quick-match farm (7.5 XP winner, 2.5 loser, a rematch every 25 s) earns 12 XP/min per account against the honest 8.5, but only for the first 5 same-opponent matches in 24 h (per game); after that 6 XP/min, which is below honest play. **The risk is time, not opponent**: XP is linear in time with no daily limit, so an idle or scripted account in stalled 10-minute matches earns 14,400 XP a day (level 10 in 5.4 h, level 50 in **1.9 days**). Two accounts on one opponent: 7,450 each a day (5 full matches then 50%, never 0), level 50 in 3.7 days. The honest dedicated heavy player needs 27 days. Rate: **Major** (titles at 10 and 50 are a flex you can script). Not a Blocker: no tickets, no aura, never sold.
- **Ethics: the spec removes the "done for today" moment for XP** (`player-motivation`: daily caps are a feature; give a clear "you're done for today"). An uncapped track rewards 6-hour sessions by a child. Recommend **a daily XP ceiling: full rate to 1,500 XP (150 match-minutes), 25% beyond**, with a "great session" results line at the ceiling. It touches nobody I modelled (heavy 120 min is 1,000 XP) and brings a 24 h bot to 4,725 XP/day (level 50 in 5.8 days, still faster than a person, so also count a minute toward XP only when the player made an input in it: Measure `MatchEnd` with input counts first). Whatever the ceiling, keep the trails and titles non-tradeable and unsold (AC19).

### 4. Wishlist meter
Natural cost of a named item at the published odds: 4,286 / 11,200 / 17,600 / 31,250 tickets; first Epic (any) 500. Income per day for the profile, quests and gift included: casual 59.2, board gamer 55.2 (70.2 after R-0047), regular 117.2, heavy solo 110.7, heavy all games 160.7, 0.6x newcomer 52.4. Everything earned is assumed spent on spins as soon as affordable (points = tickets spent / 50). Days to a full meter:

| Option | Casual Common / Rare / Epic / Legendary | Regular | Heavy all games | Zero-spend daily visitor (play points only) | Play share of casual fill |
|---|---|---|---|---|---|
| **A spec: 10/20/40/80, play 2 a day** | 3.1 / 6.3 / 12.6 / 25.1 | 2.3 / 4.6 / 9.2 / 18.4 | 1.9 / 3.8 / 7.7 / 15.3 | 5 / 10 / 20 / **40** | 63% |
| B 10/20/40/80, spins only | 8.4 / 16.9 / 33.8 / 67.6 | 4.3 / 8.5 / 17 / 34 | 3.1 / 6.2 / 12.4 / 24.9 | never | 0% |
| **C 10/20/40/80, play 1 a day (recommended)** | 4.6 / 9.2 / 18.3 / 36.6 | 3.0 / 6.0 / 12.0 / 23.9 | 2.4 / 4.7 / 9.5 / 19.0 | 10 / 20 / 40 / 80 | 46% |
| D double 20/40/80/160, play 2 a day | 6.3 / 12.6 / 25.1 / 50.3 | 4.6 / 9.2 / 18.4 / 36.8 | 3.8 / 7.7 / 15.3 / 30.7 | 10 / 20 / 40 / 80 | 63% |
| E double, play 1 a day | 9.2 / 18.3 / 36.6 / 73.3 | 6.0 / 12.0 / 23.9 / 47.8 | 4.7 / 9.5 / 19.0 / 38.0 | 20 / 40 / 80 / 160 | 46% |
| Natural (no meter) | 72 / 189 / 297 / 528 | 37 / 96 / 150 / 267 | 27 / 70 / 110 / 194 | | |
| First Epic, any, expected (500 tickets) | 8.4 | 4.3 | 3.1 | | |

- **Spec option A is too fast, because of the daily point, not the thresholds.** 2 play points are worth 100 tickets of spins a day, more than a casual's own income (59), so 63% of a casual's fill is free. A visitor who never spends gets a named Common in 5 days and a named Legendary in 40, which undercuts both the wheel and the 0.5% to 12% Legendary odds (and reaches a named Epic 1.5x slower than a random first Epic for a casual, only 2.5x for heavy). Option C keeps the free path real (a named Rare every 20 days, Legendary 80) and spending still sets the pace (54% of the fill).
- **Thresholds 10/20/40/80 are right once the daily point is 1.** They cost 500 / 1,000 / 2,000 / 4,000 tickets of spins, 8.6 / 11.2 / 8.8 / 7.8 times cheaper than natural. A named Epic at 18 days for a casual is a month-long goal, the funnel report's target. If Daniel wants Legendary to stay a quarter-long flex, raise only Legendary to 160 (casual 73 days, regular 48, heavy 38).
- **Not too slow anywhere at option C.** The slowest profile, a 0.6x newcomer, gets a named Common in 4.9 days, Rare 9.8, Epic 19.5, Legendary 39; a visitor who never spends gets them in 10 / 20 / 40 / 80 days.
- **Does it undercut wheel spending? No, it needs it** (spend 500 tickets for a Common target) and it fixes the catalog tail rather than the middle. Days to 25 / 50 / 80 / 95 / 100% of the 150 items, casual with quests and gift, waiting for the rarest item: no meter 39 / 101 / 337 / 853 / **2,055**; A 37 / 94 / 255 / 414 / **477**; C 37 / 97 / 277 / 483 / **568**; E 39 / 99 / 302 / 613 / 811. Heavy all games: 15 / 38 / 125 / 314 / **757** to A 228, C 251, E 355. The 50% mark barely moves; the duplicate-grind tail shrinks 3 to 4 times. Heavy players can finish 150 items in 8 months; the next item wave (135 wave-2 items in `cosmetics-plan-150.md`) must land before then or tickets lose their sink.
- **Does it distort wheel choice? No.** Points are 1 per 50 tickets of wheel cost for every wheel (Basic 1, Epic 2, Super 5), so no wheel is cheaper per point; the best wheel for random items is the same as before.
- **Pick-your-own ticket shop instead (Decision 6c).** At prices equal to the meter's spin cost (500 / 1,000 / 2,000 / 4,000) it matches option B's days exactly (casual 8 / 17 / 34 / 68) but **replaces** spinning: the tickets buy one named item and nothing random comes back, so it undercuts the wheel more than the meter does (the meter's 10 Basic spins also return about 7 random Commons and refunds). It is simpler, has no odds-policy row, and it works the same for a restricted account. If Daniel prefers it, use those four prices, not lower.
- **Robux.** If every ticket were bought, the guaranteed named item costs 250 / 500 / 1,000 / 2,000 R$ (Common to Legendary) at option C or A, 500 to 4,000 at double; its random-spin equivalent is 2,143 / 5,600 / 8,800 / 15,625 R$. Nobody needs to buy (the free path is above), and this is a fixed, known price, not a tier. Decision 8: bought tickets cannot be told from earned ones in a balance, so "earned only" needs a new ticket ledger; recommend 8(a), as the spec does, plus show points only (never "tickets to go" or Robux) on the meter.
- **Odds-policy implications (`docs/review-policy-odds.md`).** (1) The meter is in effect a published pity system: the grant is a separate server grant of an unowned target, the wheel odds and the rolled item are untouched (AC15), the odds list stays correct. (2) It still changes the expected outcome of a spin, so the rule, the target and the fill must be shown beside "Prizes & odds" before every spin, including the Robux-bought spins (AC16); add that row to the file before P6, with "meter fills from spending, not from purchasing; no product sells points". (3) Restricted accounts spin with earned tickets only and still fill the meter; no change to `ArePaidRandomItemsRestricted`. (4) The seasonal wheel has no `cost` key yet (funnel finding 4): P6 must say whether season spins fill the meter (a 125 to 150 price would be 3 points); keep Decision 9(a), no season targets. (5) A target must be unowned at grant time; if the wheel rolls the target by luck the points carry to the next target (AC14).

### 5. R-0047 (board wins Checkers 10, Mancala 10, Four in a Row 13, Spell Volley 9; draws, forfeit wins and versus cap unchanged)
| Profile | Tickets/day today to R-0047 | Basic / Super (min) today to R-0047 |
|---|---|---|
| Casual | 38.5 to 43.5 | 28.2 / 128 to 27.2 / 110 |
| Board gamer 45 min | 34.5 to 49.5 | 69 / 330 to 50 / 229 |
| Friend pair 60 min | 33.8 to 49.5 | |
| Regular | 96.5 to 105.8 | 21 / 112 to 21 / 107 |
| Heavy all games | 140 to 140 (the versus cap binds) | Super 142 to 115 |
| Newcomer mixed / 0.6x | 44.7 to 48.2 / 31.7 to 35.2 | 14.2 to 13.0 / 19.1 to 16.1 |
| Solo-hint newcomer | 78.7 (unchanged) | 5.7 / 51 (unchanged) |

- **Separate card, first (Decision 4a). Not in the pool numbers.** R-0047 changes only board wins; the pool changes only arcade cabinets; versus stays at 60. They do not interact in tickets, so each can be reverted alone and the 287-check spec moves by a few constants.
- **Interaction with versus 60.** The cap is the one place R-0047 bites: board-only play reaches 60 at play minute **54** (today 80), so a 2-hour board-only session pays 0 for 55% of it (today 33%). The 45-minute board gamer (49.5) and the casual never reach it. Collusion ceilings hold (pair 120, hub 60). Keep 60 (Daniel's 2026-11-01 decision); watch `PayoutLimited` reason `versusCap`. If it fires for more than about 5% of board players, the lever is the cap (75 would put the pair at 150), not R-0047.
- **Does not repair the social-games gap alone**: board games go from 0.6 to 1.1 tickets a minute to about 0.9 to 1.6, still 2 to 8 times below the solo cabinets (3 to 13); it is the "weakness 1" fix from the funnel report, not more.

### 6. Fizz Float (R-0027, `pointsPerTicket = 8`, median 5 tickets a play, share 20) in the pool
| Profile (Fizz Float added to the mix) | Own cap 20 on today's rules (the R-0027 plan) | Joins the day pool 90 | Joins a pool of 110 |
|---|---|---|---|
| Heavy solo | 110.0 a day, last pay minute 39.6 | **90.0**, minute 18.8 | 110.0, minute 25.7 |
| Heavy all games | 160 | **150** | 170 |
| Solo-hint newcomer, if added | 93 | 90 | 110 |
| Fizz Float fan, 60 min | 20, wall at minute 4 | **90**, wall at minute 39 | 110 |
| Casual, if added (not recommended) | 35.5 (it dilutes the mix, 5 tickets a minute) | 35.5 | 35.5 |

- Under a pool of 90 Fizz Float **adds a game, not income**: the ceiling stays 90, the plan's "ceiling +20 to 110" from my R-0027 report is **superseded** and its condition (2) ("`ArcadeDailyCap` = 110") must be withdrawn. A Fizz Float fan earns 4.5x what the own cap paid and hits the wall at minute 39, not 4. A median play pays 5, 5, 5, 5 (share 20 used by play 4), then 2 each (50% of 5, rounded down); a best run (13) pays 13, then 10 (7 full plus 3), then 6 each.
- Share 20 is a right size: 4 median plays, so a 10-minute visitor sees full rate for 4 of 10 minutes. Keep Fizz Float out of `FirstSteps.Games` (unchanged rule).
- If Daniel prefers the 110 ceiling (Decision), set `Daily = 110`: heavy solo then reaches it at minute 26. I recommend 90 (the 2026-11-01 "more games add variety, not income").

### Findings, ranked (summary)
1. **Major, spec: Window = "week" is not recommended.** It front-loads (3 paying days a week for a heavy player), raises non-daily heavy income up to 3x, and has a 1,260 ticket 7-day window; neither a lower guard nor a rolling pool fixes all three. Ship Window = "day".
2. **Major, spec: uncapped XP.** Time-based XP with no daily taper lets a script reach level 50 in 1.9 days and removes the "done for today" moment; add a daily XP ceiling (1,500 full, 25% beyond) and count minutes with inputs.
3. **Major, copy and AC8: "no weekly total higher than today" is false for specialists (4.5x) and heavy all-games (+7%)**; state the ceiling only.
4. **Major, framing: the rotating heavy player's wall moves from minute 36 to 21** (70% to 84% of a 2-hour session pays 0). Mastery and rides must carry that moment (AC4, AC12); the copy must not promise a wall-free arcade.
5. **Major, meter: the spec's play fill (2 a day) is 63% of a casual's fill**; use 1 a day.
6. **Minor, window: the spec's 1,080 is the 4-day window; the 7-day window is 1,260.**
7. **Minor: the day pool resets at UTC midnight mid-session for players in the Americas**; same as quests today. Say so in the pool bar ("resets at 00:00 UTC" is a time, not a countdown; leave it out of the copy as the spec does).
8. **Minor: Fizz Float no longer lifts the solo ceiling**; decision text must replace the R-0027 report's +20.

### Recommended Config (the package I would ship; the simulator results are in the tables above)
```
Config.Payouts.Checkers.win   = 10   -- R-0047 (own card, ship first); draws and forfeitWin unchanged
Config.Payouts.Mancala.win    = 10
Config.Payouts.FourInRow.win  = 13
Config.Payouts.SpellVolley.win = 9
Config.Payouts.VersusDailyCap = 60   -- unchanged, outside the pool
Config.Payouts.ArcadePool = { Window = "day", Daily = 90, TaperRate = 0.5,
    Share = { Snake = 20, SnackDrop = 20, BasketToss = 20, RunEscape = 20, MountainRacersPractice = 10, FizzFloat = 20 } }
    -- no Weekly / DayGuard keys until Daniel decides to build P3 (if built: rolling 7-day window, guard 135 at most)
Config.Mastery = { ...spec values..., DailyXpFull = 1500, DailyXpFactor = 0.25 }   -- new keys; the rest as in the spec
Config.Wishlist = { TicketsPerPoint = 50, Thresholds = { Common = 10, Rare = 20, Epic = 40, Legendary = 80 },  -- 160 if Legendary should stay a quarter-long goal
    PlayPoints = 1, PlayPointsDaily = 1, SeasonTargets = false }
```
Results with these: casual, board gamer and the three newcomer profiles unchanged (the board gamer and casual then move only through R-0047: 49.5 and 43.5 a day); regular +2.5 a day, heavy all-games +10, Basket Toss fan 20 to 90 a day, heavy solo 90 (wall at minute 21), pair 120, hub 60, scripted farm 630 a week and 1,050 with a hub, first-spin times as in section 1.

### `economy.spec` and library rows to add or change (the spec stays `ENFORCE_FAIR_FIRST = true`)
**`tests/lib/economy.luau`:** `capFor`/`soloDailyCapTotal` read the pool (`Daily`, the per-game shares and the taper) when `ArcadePool` exists; add profiles `regular` (45 min, 4 cabinets, 4 social), `heavyAll` (120 min, no practice cabinet), single-game fans (Basket Toss only, Basket Toss + Snake), non-daily heavy (`playDays`: Sat/Sun, Mon/Wed/Fri) and a 24 h scripted farm; a `weeklyWindowMax(n, W, e)` helper and a two-account pair simulation for the versus options.
**Change (day mode keeps the numbers, so these mostly keep passing):**
- "solo games never pay past their daily caps" and "the boost never lifts solo earnings past the caps": compare with `ArcadePool.Daily` (90), not the sum of per-game caps; the boost applies inside the pool.
- Lines 136 to 140 ("stays within the solo caps plus the versus cap") and the quest-stack rows (182 to 186, 199): unchanged in day mode (165 / 175 / 205 a day, 1,195 a week). **They fail in week mode** (a day can hold 270; worst day 385) which is one more reason not to build P3.
- "friends who only play each other earn less than varied opponents": unchanged.
- `payout.spec` (takeCapped, line 104 per-game `dailyCap` positive and finite), `tickets.scenario` (lines 159 to 196, 260 to 306: per-game caps and `SnakeCapWindowSeconds`), `gamecopy.spec` (the note "Daily Snake limit reached (20 tickets a day)." and its 4-word form): rewrite for the pool note and the UTC window; `mutations.luau` line 188 follows `takeCapped`.
**Add:**
- pool never pays more than `Daily` in a UTC day and 630 in any 7 UTC days (assert 7 x 90 = `Daily` x 7);
- taper: full rate to the share, then `max(1, floor(x * 0.5))`, never 0 while the pool has room, practice (1 ticket) never tapers below 1, a play that straddles the share splits;
- casual (38.5) and board gamer (34.5) and the three newcomer first-spin minutes equal today's exactly (AC8); the solo-hint newcomer is at least as fast;
- pair 120, hub 60 (`collusionCeilings`) with R-0047 values, and the uncapped pair total 186 `<=` 2 x cap;
- R-0047: wins 10 / 10 / 13 / 9 and a win still above two draws (win > 2 x draw);
- Fizz Float: `pointsPerTicket = 8`, best run 110 points = 13 tickets derived from `Config.FizzFloat`, share 20, solo ceiling stays `Daily`;
- scripted farm at most 630 a week, 90 a day;
- Mastery (`mastery.spec`): level costs, cumulative XP 450 / 3,250 / 9,250 / 18,250 / 27,250, XP never touches tickets or aura, a daily XP ceiling, repeat factor 50% never 0;
- Wishlist (`wishlist.spec`): thresholds, fill by wheel cost (1 / 2 / 5), play fill at most 1 a day, a casual's days to a named Epic at least 2 x the first-Epic expectation (500 tickets), play points at most half of a casual's fill, grant idempotent, target unowned, wheel odds identical with and without the meter, catalog completion for every profile above 90 days (the existing check).

### Ethics check
- No loss-framed pressure: pass for the day pool and the meter (nothing expires, the meter never decays). **Fail if the rolling-window pool is built** unless the bar is worded as room (it drains).
- No grinding to exhaustion / a clear "done for today": pass for tickets; **fail for uncapped Mastery XP** as specced (fix: the daily XP ceiling and a results line).
- Purchases separate from play, no decoys: pass with conditions: the meter shows points only (never tickets to go or Robux), never links to the shop; no product sells points, fills, targets, XP or levels (AC19). Option 6(c) shop is also a pass.
- No pay-to-win: pass (prestige and cosmetics only; boost and bought tickets never touch XP).
- Paid random items: pass after the P0 policy row (section 4). Odds, refunds and `ArePaidRandomItemsRestricted` untouched.
- Social pressure positive: pass; the titles on the aura plate stay a later card (Decision 10a).
- Works for a 9-year-old with no Robux: pass (first spin in 6 to 19 minutes, named Common 10 days and Rare 20 days by play alone at option C).

### Assumptions this rests on, and how to measure them
| Assumption (source) | Where it matters | Replace with |
|---|---|---|
| Minutes per play, scores, 50% win rate, skill 0.6 (`Economy.ASSUMPTIONS`) | every minute figure: wall minutes, first spins, XP pace | `play` event (game, outcome, seconds sit to results, score); medians and the 25th and 75th percentile |
| Regular and heavy mixes are stand-ins; a partner is always free for versus | regular, heavy all-games rows | tickets and minutes per player per day per game; lobby wait seconds |
| Match seconds are 80% of play minutes; bonus 50% (versus) and 10% (solo) | XP per minute 8.4, Mastery pace | `MatchEnd` with match seconds, counted, bonus flag; and input counts per minute (for XP farming) |
| Daily player; non-daily heavy share unknown | week mode (findings 3 and 4); return days | arcade tickets per UTC day per player; days with at least one counted match per 28 days |
| Every ticket is spent on spins as it arrives; the daily play points are always taken | meter days, catalog pace | spins per wheel per player per day; wheel chosen at each balance; share of days with at least 1 counted finish |
| Players do not leave at a wall | wall minutes, zero-pay shares | `PayoutLimited` by game and reason (add `pool` and `taper`), the minute it fires, whether the player leaves within 5 minutes |
| Expected values, no luck; duplicates ignored in "first item" | all wheel and meter figures | the meter's real fills and grants; catalog share per player at day 14, 28, 56 |
| The spec's repo facts: pool, Mastery, Wishlist, Fizz Float and `takePooled` are **not built** (grep of `src/`: no match for mastery, wishlist, arcadePool, takePooled, FizzFloat) | everything above is a forecast | the P2 to P6 builds |

### Decisions for Daniel that these numbers change (recommendation first; none is decided here)
1. **Versus:** (a) stays daily 60 outside the pool. Numbers: (b) and (c) double a hub's day (60 to 120, or 420 in a day) and raise its best 7 days from 420 to 780 / 840; with R-0047 a pair's day goes 120 to 186.
2. **Arcade day guard:** withdrawn if you take day mode (the pool's 90 is the guard). If a week is built anyway: 270 gives 1,260 in 7 days, 180 gives 1,170, 135 gives 945, none gives 1,260; only about 105 is close to today, which is a day pool.
3. **Per-game shape:** (a) full 20 then 50% is right. (b) no limit: a Basket Toss fan reaches the pool in 7 minutes. (c) hard 20: keeps today's walls, a Basket Toss fan stays at 20 a day.
4. **R-0047:** (a) separate card, first, unchanged numbers 10 / 10 / 13 / 9.
5. **Order:** stop after P2 (day pool + taper). **P3 (weekly) is not recommended**; re-spec it as a rolling window only if a weekly feel is wanted, and accept the 3x for weekend heavy players.
6. **Meter thresholds:** (a) 10/20/40/80 with the play fill below; optional 160 for Legendary; (b) double is slower but the daily point still dominates; (c) shop at 500 / 1,000 / 2,000 / 4,000 is the policy-simplest option and the least friendly to wheel spending.
7. **Play fill:** **change the recommendation to 1 a day** (option c), not 2 (a).
8. **Bought-ticket spins fill the meter:** (a) yes; (b) needs a provenance ledger.
9. **Season targets:** (a) no; P6 must still say whether season spins fill the meter once a season price exists.
10. to 12. Unchanged by these numbers.
New decisions: **(13) daily XP ceiling** (1,500 full, 25% beyond; or none and accept scripted level 50 in 2 days); **(14) arcade pool 90 or 110** now that Fizz Float shares it (recommend 90; this retires the "+20 ceiling" request in the R-0027 report); **(15) versus cap stays 60 after R-0047** (board-only play then stops paying at minute 54; watch `versusCap`).
