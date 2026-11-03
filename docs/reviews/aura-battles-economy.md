# Economy report v2: aura battles with passive aura (Risk high)

Reviewer: economy-analyst. Date: 2026-11-03. Replaces v1 (same day). Trends brief `docs/trends/economy-analyst.md` is current (review-by 2026-12-31 not passed).
**Trends that changed what I checked:** "10-minute day is a satisfied visit" (NPC 10-min profile); "count return days" (casual = 1 visit a week, days are calendar days); "model spending as weak / worst case" (whale = every slot Legendary; pet to aura is a paid-random loop); catalog counts for the Legendary route (7 pets, 4 hats, 3 back of 15 Legendary).
**Quality lessons applied:** "ask for approvals in chat": every cap and ladder value below is an option with a recommendation for Daniel. Nothing is decided for him, and the top rung (75,000) is not changed.
**Re-run:** `cd C:/Users/danie/dev/roblox-game; export PATH="$HOME/.rokit/bin:$PATH"; lune run C:/Users/danie/AppData/Local/Temp/claude/C--Users-danie-dev-roblox-game/26ef7898-eb58-4455-ae57-fefe27e09907/scratchpad/aura-sim2.luau [gear|passive|afk|rungs|stake|board|extra]` (about 40 s; scratch, not in the repo; run from the repo so rokit finds lune). Ticket simulator untouched (`lune run tests/run economy`: 287 checks, 0 failed; aura pays no tickets).

## Verdict
- Meets fair-first: **yes**. No tickets, no price, no loss of progress; a free player with Common gear reaches every rung; Robux only shortens time-to-cap.
- Safe against farming: **yes with the passive cap at 60** (recommended). With the proposed 100 an AFK macro matches an honest daily player (finding M1).
- Ready as proposed: **no, three changes**: passive cap 60 (not 100), the board must not rank "weekly earned" (it saturates), seated-alone must not count as active. Ladder A (top 75,000) holds unchanged under cap 60.

## Model (what the numbers use)
Tick every 30 s while active: 0.2 + pet (0.2/0.3/0.4/0.6) + hat + back (0.05/0.075/0.10/0.15). Per hour (60 active min): none 24, all-Common 60, all-Legendary 132. **Legendary is 2.2x Common** (3.0x on the pet part, 5.5x vs no gear). Active share 80% of a visit (guess). Battle ledger: battle cap 100, tournament sub-cap 60, take rules unchanged, 100 seeds, equal peers, exact best-of-3 odds (win 45.7 / loss 45.7 / draw 8.6%).
**Gear mix (what players really own).** Wheel odds are 70/25/4.5/0.5 up to 10/40/38/12; items are uniform inside a rarity. A ticket spender who equips the best item per slot (all tickets on the Basic wheel):

| Spender | day 7 | day 30 | day 60 | day 90 | day 180 |
| --- | --- | --- | --- | --- | --- |
| casual (38.5 tickets/day) tick value | 0.54 | 0.70 | 0.76 | 0.80 | 0.86 |
| regular (78 tickets/day) tick value | 0.63 | 0.76 | 0.82 | 0.86 | 0.92 |

So **"typical" = 0.80 (about day 60 to 90)**; free all-Common = 0.50 (day 1 to 3 only); whale = 1.10. Epic-wheel spenders are about 0.05 to 0.1 higher. Whale route: Legendary pet+hat+back on the Super Epic wheel needs a median **48 spins = 6,000 R$** (p90 111 spins = 13,875 R$); the pet alone 13 spins = 1,625 R$. A free regular needs the same spins at 250 tickets: about 154 days (pet alone 42 days). Same items, same odds: Robux only shortens it.

## 1. Passive aura per play day (active share 80%; cap shown 100 / 60)
| Profile (min per visit) | no gear | free (Common) | typical | whale |
| --- | --- | --- | --- | --- |
| Casual 15 min, weekly | 4.8 | 12.0 | 19.2 | 26.4 |
| Casual 45 min, weekly | 14.4 | 36.0 | 57.6 | 79.2 (60 at cap 60) |
| Regular 30 min, daily | 9.6 | 24.0 | 38.4 | 52.8 |
| Heavy 3 h, daily (capped) | 57.6 | 100 / 60 | 100 / 60 | 100 / 60 |
| NPC-only 10 min, daily | 3.2 | 8.0 | 12.8 | 17.6 |

Share of the cap (cap 60): casual-15 free 20% / whale 44%; casual-45 free 60% / typical 96% / whale 100%; regular free 40% / typical 64% / whale 88%. **Active minutes to reach the cap:** cap 100: none 250, free 100, typical 62, whale 45; **cap 60: none 150, free 60, typical 37, whale 27.** At 60% active share every figure drops 25%. IdleSeconds 60 / 90 / 150 gives a regular 21 / 24 / 27 a day (free gear): the exact value barely matters.

## 2. Days to each rung (shown = battle + passive, key `auraBest`, median calendar days, recommended cap 60, typical gear)
| Rung | Casual 15 min/wk | Casual 45 min/wk | Regular daily 30 min | Heavy daily 3 h |
| --- | --- | --- | --- | --- |
| 500 | 78 | 29 | 5 | 4 |
| 1,000 | 155 | 57 | 9 | 7 |
| 2,000 | 302 | 120 | 19 | 14 |
| 3,500 | 533 | 218 | 33 | 25 |
| 6,000 | 918 | 379 | 57 | 43 |
| 10,000 | 1,527 | 638 | 96 | 71 |
| 17,000 | 2,640 | 1,079 | 164 | 120 |
| 28,000 | 4,348 | 1,779 | 270 | 197 |
| 45,000 | 6,924 | 2,871 | 434 | 317 |
| 75,000 Aura God | 11,509 | 4,789 | 725 (2.0 yr) | 527 (1.4 yr) |

Free (all Common) / whale, same cap: casual-45 rung 1 36 / 29, rung 5 470 / 372, rung 10 5,958 / 4,684; regular rung 1 5 / 4, rung 5 67 / 50, rung 10 841 / 637; heavy identical for everyone (both at the cap).
Steady gain per calendar day (battle + passive): casual-15 6.4, casual-45 15.7, regular 103, heavy 142, NPC 10-min grinder 106 (free gear).
**Pace judgement.** v1 (before passive): heavy 560 d, regular 753 d to the top. Now (cap 60) heavy 527, regular 725: **the approved ladder keeps its pace within 6%, so no rung needs re-tuning.** With the proposed passive cap 100 the heavy player reaches the top in **412 days** (ceiling 200/day, 375 days at the absolute maximum): too fast by 25% against the intent of D12, and the first reason to take 60. Top rung is neither too fast nor unreachable for daily players; weekly casuals reach rung 4 to 6 in 0.6 to 1.7 years and never rung 10, as D12 already said ("casual never"). First title for a daily player: day 5; for a weekly 45-min visitor: visit 5. A weekly 15-minute visitor needs 11 visits for rung 1: acceptable, no change.
**Options for Daniel (not applied):** (a) keep ladder A, cap 60 (recommended). (b) keep cap 100 and raise only the top to 100,000 (heavy 549 d; arithmetic, flagged because it changes his top). (c) nothing else; do not insert rungs.

## 3. Pay-to-win gradient
Days(free) / days(whale), cap 60, rungs 1 to 10: casual-15 1.44 to 1.34; casual-45 1.24 to 1.37; regular 1.25 to 1.38; **heavy 1.00**. Against a typical ticket-earned player the whale is 1.00 to 1.15x faster (regular 725 vs 637 days). With cap 100 the gradient rises to 1.5 to 1.64x for the casual-45 visitor (the whale is not stopped by the cap) and heavy stays 1.0. **Recommendation:** keep Legendary 2.2x Common on the tick (inside your 3x line) and **cap passive at 60**. The cap trims the casual-45 gradient from 1.5 to 1.27x and means a whale hits the ceiling in 27 min instead of 45. Optional flatter curve if Daniel wants it (closed form, not simulated): pet 0.2/0.25/0.3/0.4 and gear 0.05/0.06/0.07/0.08 gives Legendary 0.76 vs Common 0.50 = 1.5x.
Cost for the gradient: about 6,000 R$ (median) buys up to 1.4x speed over a Common-only player, 1.0 to 1.15x over a typical free one. That is "convenience only" and a poor purchase, but it is a Robux effect on a status number, so the ethics line is a conditional pass (below).

## 4. AFK farmer (one account, stands in the venue 24 h)
| Gear | No AFK rule, or a macro that defeats it | Rule, no allowance | Rule + 40 watch ticks |
| --- | --- | --- | --- |
| none | 100 / 60 a day | 0 | 8 a day |
| Common | 100 / 60 | 0 | 20 |
| typical | 100 / 60 | 0 | 32 |
| Legendary | 100 / 60 | 0 | 44 |

- Days to rung 1 / rung 10 for the macro farmer: cap 100: **5 / 750** (an honest regular: 5 / 725, so the farmer equals a daily player who actually plays); cap 60: **9 / 1,250** (1.7x slower than the regular, 2.4x slower than heavy, and 57% of a 9-minute NPC session's 106 a day). With the rule and the allowance only: Common 20 a day = rung 1 in 25 days and rung 10 in 10 years.
- The AFK rule beats an idle (non-macro) player: Roblox disconnects a player with no input after about 20 minutes (my general knowledge, not verified here), so a real idle player gets about 40 ticks anyway, the same as the allowance. **The rule does not stop a macro that walks 3 studs; only the cap does.** Cap 60 is the real anti-farm control.
- Watch allowance 0 / 20 / 40 / 80 ticks = 0 / 10 / 20 / 40 aura a day (Common). 40 equals the idle-kick window and a 20-minute honest visit; keep it, but a station counts as live only when a human is seated and a match is running (NPC-only demo matches do not).
- Hole to close: "seated" must not count when the player is alone in a waiting seat; otherwise a macro needs no movement and the allowance is bypassed with no signal. Count seated only with a running match.

## 5. Stake: two ledgers or one number
Alt hub (one human, k alts all friends, alts AFK on a macro; hub battle cap 100):

| Design | k=1 | k=2 | k=3 | k=6 | k=7 |
| --- | --- | --- | --- | --- | --- |
| One stakeable number, alt passive 60 a day | day 30: 65 | **100 by day 10** | 100 by day 5 | 100 | 100 |
| One number, alt passive 100 a day | 65 | **100 by day 5** | 100 | 100 | 100 |
| Two ledgers (battle only stakeable) | 18 | 36 | 54 | 100 by day 30 (90 before) | **100 on day 1** |

Per-alt yield: one number 15 base + 50 take = 65 a day sustained (alt regrows 60 to 100 passive against the 50 lost); two ledgers 15 base + about 3 (the alt's loss base is all it can lose back) = 18. **Two ledgers cut the alts needed to saturate the hub from 2 to 7 (3.5x work).** The bound does not change: hub total is capped at battle 100 + passive 60 = 160 a day, the same as an honest heavy player; the ring adds no ceiling. What the ledger really buys: (1) policy: Robux-influenced pet aura is not in a wager; (2) no stored "bank" that can be taken (an AFK alt otherwise holds 3,000 aura a month, 50 a day to anyone); (3) the take is flat 50 above 500 aura, so a whale's extra passive would not even change the stake size, only the optics.
**Recommend:** stakeable pool = battle ledger only; take = min(floor(10% of battle ledger), 50); `MinTargetAura` 50 and the floor read the battle ledger; a loser can never lose more than the battle aura it holds ("never above what the loser earned in battle" is this same rule). A minimum battle count (for example 5 finished) adds almost nothing: two alts finish 5 battles in 5 minutes and in a 4-account ring each alt earns about 27 base a day, so it is armed in 2 days. Optional, cheap, not needed for safety. Passive never leaves an account, so an alt's idle aura cannot reach a main at all.

## 6. Caps and the closed loop
| Cap (rolling 24 h, `takeCapped`) | Proposed | Recommended | Reason |
| --- | --- | --- | --- |
| Battle ledger (base + takes + tournaments) | 100 | 100 | binds a regular (98% of weeks gross at 700) and an NPC session in about 10 min |
| Tournament sub-cap | 60 | 60 | about 4 tournaments at 15 expected; regular plays 2 |
| Passive | 100 | **60** | macro farmer matches a regular at 100; 40% of an honest regular's pace at 60 |
| Combined ceiling | 200 (73,000 a year) | **160 (58,400 a year)** | same ceiling as v1; keeps ladder pace |
| Watch allowance | 40 ticks | 40 ticks | 8 to 44 a day |

Net battle gain per day falls below gross because takes lost are not capped: regular gross 100 but net 65 (battle only, 1 year = about 24,000), heavy gross 100, net 82 (about 30,000 a year). In a population of equals takes net to zero; only base, placings, NPC pool takes and passive add aura.
**Conservation now.** Faucets: battle base, tournament placings, NPC pool takes (refilled 10 per 10 min, 3 a day), **passive (new, the largest faucet for casual players, about 38% of a weekly 45-min visit)**. Sinks: none. Player-to-player takes conserve exactly (loser loses what the winner gains, within the winner's remaining cap). Total aura is linear in account-days, at most 160 each, never compounding. Fine for a status meter as long as no ticket, item or Robux price ever keys off aura (D11 holds) and the ladder is sized to 160.

## 7. Board guard (server-wide saved top N)
- **Do not rank "battle aura earned this week" (or any capped daily flow):** a regular who plays 15 battles a day hits the cap, so 98% of regular weeks and 100% of heavy weeks are exactly 700; a 10-minute NPC grinder is 685. The board would be a wall of ties.
- A monthly total (max 2,800) ranks by days played at the cap, so it becomes a perfect-attendance race: a daily-pressure mechanic for children, which the ethics line "streaks pause, not reset" forbids in spirit. Not recommended.
- **Recommend: rank the high-water mark of the battle ledger (`auraBestBattle`, saved, never falls), top 10, opted-in players only, display names only, passive and pets never read.** It rises only, so there are no loss lines and no dropping off. It is a hall of fame: after one year a daily regular holds about 24,000 and a heavy player about 30,000, so a newcomer needs a year to reach a veteran's slot; say so honestly in copy ("Hall of Aura").
- Farm bound: any account gains at most 100 battle aura a day, so no ring beats an honest capped player; a hub with 7 alts equals a heavy player's 100/day and cannot exceed it, and the top 10 would need ten such rings. Passive (60) is irrelevant to the ranking.
- Write budget: one OrderedDataStore write per opted-in player per 5 minutes while the value changes (50 concurrent battlers = 10 writes a minute, far inside the per-minute budget); read top 10 every 60 s.

## Rung table at cap 100 (P1, 2026-11-03; supersedes sections 2 and 6 where they say cap 60 and ceiling 160)
Daniel's round 2: passive cap 100, battle cap 100, tournament sub-cap 60, no AFK rule (D19), top moved to 100,000. **Combined ceiling is now 200 a day (73,000 a year), not 160.** Ladder (`Config.Aura.Titles`, names in `AuraTitles`): the first six rungs are ladder A unchanged, the upper four rescaled by 4/3 and rounded: 17,000 / 28,000 / 45,000 / 75,000 became 23,000 / 38,000 / 60,000 / 100,000. Gaps 500, 1,000, 1,500, 2,500, 4,000, 13,000, 15,000, 22,000, 40,000 (the smallest is the first, 500).
Median calendar days, typical gear (tick 0.80), 100 seeds, active share 80%, same simulator as above with cap 100 (`aura-sim3.luau p1`, scratch; a `-` means under half of 100 runs got there in 12,000 days):

| Rung | Aura | Casual 15 min/wk | Casual 45 min/wk | Regular daily 30 min | Heavy daily 3 h | Idle macro (100/day) |
| --- | --- | --- | --- | --- | --- | --- |
| 1 Aura Farmer | 500 | 78 | 29 | 5 | 3 | 5 |
| 2 Aura Spark | 1,000 | 155 | 57 | 9 | 6 | 10 |
| 3 Aura Glow | 2,000 | 302 | 120 | 19 | 11 | 20 |
| 4 Aura Wave | 3,500 | 533 | 218 | 33 | 20 | 35 |
| 5 Aura Blazer | 6,000 | 918 | 379 | 57 | 33 | 60 |
| 6 Aura Star | 10,000 | 1,527 | 638 | 96 | 55 | 100 |
| 7 Aura Boss | 23,000 | 3,571 | 1,457 | 222 | 127 | 230 |
| 8 Aura Legend | 38,000 | 5,867 | 2,416 | 366 | 209 | 380 |
| 9 Aura Royal | 60,000 | 9,213 | 3,837 | 580 | 330 | 600 |
| 10 Aura God | 100,000 | - | 6,385 | 966 (2.6 yr) | 548 (1.5 yr) | 1,000 |

Steady gain per calendar day: casual-15 6.4, casual-45 15.7, regular 103, heavy 182, NPC 10-min grinder 111. Gear sensitivity at the top (days): regular free Common 1,121, typical 966, whale 848; heavy 548 for everyone (at the cap). NPC-only 10-min daily grinder 904. Absolute ceiling (200 a day) 500 days. A non-macro idle player is kicked after about 20 minutes (general knowledge, unverified) and earns about 20 a day: 5,000 days.
**Plain statements for Daniel.**
- A heavy player reaches Aura God in 548 days, not under 450: not too fast. Regular 966 days.
- An idle macro account (no play, no battles) reaches the top in 1,000 days, 3.5% slower than a typical regular (966) and **faster than a regular who owns only Common gear (1,121 days)**. It is slower than a 10-minute daily NPC grinder (904). For rungs 1 to 6 it matches a regular within a few days. This is the M1 finding, accepted by choosing cap 100 and dropping the AFK rule (D19); the cap is the only control. An idle account does **not** beat a typical regular, and it earns no battle aura, so it cannot be staked, taken from, or ranked on the hall of fame.
- The first title is day 5 for a daily player and visit 5 for a weekly 45-minute visitor; a weekly 15-minute visitor needs 11 visits for rung 1 and never reaches the top (as D12 said).

## Findings (ranked; changes from v1 marked)
**Blocker**
- None open. (v1 B1, the 5,000,000 top, is resolved by D12 ladder A and, new, it survives the passive income only with cap 60.)

**Major**
- **M1 (new). Passive cap 100 lets a macro farm at an honest player's pace.** 100 a day = 750 days to the top against 725 for a regular; 5 days to rung 1. Fix: `PassiveDailyCap = 60` (macro 1,250 days, whale gradient 1.5 to 1.27x, heavy top 412 to 527 days). Casual and regular are not touched (24 to 53 a day, under 60).
- **M2 (new). Seated-alone counts as active.** Gives a macro the cap with no movement signal and bypasses the watch allowance. Count seated only with a running match; "live station" needs a seated human.
- **M3 (changed from v1 M3). Pet aura is now part of shown aura and titles, by Daniel's choice, so Robux touches a status number.** Bounded: whale 1.00 to 1.15x a typical free player, 1.00x at the cap, 6,000 R$ median. Conditions: board and takes read the battle ledger only; cap 60; the item card shows "+x aura/hour" for every pet and the numbers appear in the wheel's odds list (paid-random transparency); `ArePaidRandomItemsRestricted` accounts still earn passive from free gear.
- **M4 (new). The weekly-earned board saturates (see 7).** Use the battle high-water board.
- Kept from v1: **M1 rolling 24 h** now covers five records (battle cap, tournament sub-cap, passive cap, watch ticks, takes per victim and pair; v1 also had pet daily cap, now gone); **M2 leave rule** (leaver after the first reveal loses, before it is a no-contest) holds; **M4 title key `auraBest`** holds (high-water of battle + passive); **M5 no raw falling number** holds and is easier: passive never falls, only the battle part can.

**Minor**
- m1 (new). Fractional ticks (0.05, 0.075) need integer storage: store passive in milli-aura (200/300/400/600, 50/75/100/150) and show the floor; avoid float drift over 2.9 million ticks a year.
- m2 (new). Hangout chat with no movement counts idle at 90 s (active share could be 60% not 80%, -25% passive). Add "sent chat or used an emote in the last 90 s" as an active signal; a macro gains nothing the cap does not already bound.
- m3. v1 m1 ("10%" is really "up to 50" above 500 aura) holds; copy says "up to 50".
- m4. NPC route stays the most efficient battle farm: a 10-minute NPC grinder earns 106 a day (gross hits 100 in about 10 min), the same as a 30-minute regular (103). The cap makes extra battles pointless after about 10 minutes, a healthy "you're done" moment; a 3-hour player gains only +40 a day more, all passive. No change.
- m5. Windows desync (v1 m5) holds: separate rolling records can sum above 160 for a few hours; the 24-hour average is unchanged.
- m6. Ladder is slow for weekly 15-minute visitors (rung 1 at 78 days = 11 visits). Accept; the first-session number (10 + about 19) is visible at once.
- m7. v1 m3 (tournament sub-cap) and m4 (all-time board favours tenure) are superseded by sections 6 and 7.

## Recommended Config values
```
Config.Aura = {
  StartAura = 10, WinBase = 10, DrawBase = 3, LossBase = 2, RepeatFactors = { 1, 0.5, 0 },
  TakePercent = 0.10, TakeMax = 50, TakeMinLoserAura = 50,          -- all read the BATTLE ledger
  FloorShareOfBest = 0.5, FloorMin = 50, LoserTakesPerDay = 3, PairTakesPerDay = 1,
  BattleDailyCap = 100, TournamentDailyCap = 60, Placings = { 25, 15, 10 },
  Passive = { TickSeconds = 30, Base = 0.2,
    Pet = { Common = 0.2, Rare = 0.3, Epic = 0.4, Legendary = 0.6 },
    Gear = { Common = 0.05, Rare = 0.075, Epic = 0.10, Legendary = 0.15 },
    DailyCap = 60,                       -- was 100
    MoveStuds = 3, IdleSeconds = 90, WatchRadius = 14, WatchTicksPerDay = 40, StoreScale = 1000 },
  Regulars = { PoolMin = 100, PoolMax = 300, Floor = 50, RefillAmount = 10, RefillSeconds = 600, TakesPerDay = 3 },
  Titles = { 500, 1000, 2000, 3500, 6000, 10000, 17000, 28000, 45000, 75000 },   -- key auraBest = high-water of battle + passive
  Board = { Key = "auraBestBattle", Top = 10, OptInOnly = true, WriteEverySeconds = 300 },
}
```
Simulator result: table in section 2 (heavy 527 d, regular 725 d, daily first title day 5). Do not raise `Passive.DailyCap` or `BattleDailyCap` without re-running `rungs`, `afk` and `stake`.
Tests to add: per-account day maximum is at most 160 under random and adversarial scripts (macro, alt ring, forfeit loop); passive never enters a take; seated-alone gives 0; watch ticks stop at 40 per rolling 24 h; no rung skipped (smallest gap 500 against 160); board reads no passive.

## Ethics check
| Line | Result |
| --- | --- |
| No loss-framed pressure | Pass: titles on `auraBest`; passive never falls; board rises only; no attendance race (monthly board rejected) |
| No grinding to exhaustion | Pass: battle cap reached in about 10 minutes, passive cap at 60 min of active play; both need a "you're done for today" moment; no streak |
| Purchases separate from play | Pass: no purchase touches aura |
| No pay-to-win / leaderboards | **Conditional pass**: Robux speeds a title by 1.0 to 1.15x vs a typical free player and never touches the board or a take; fails if the board reads passive or the cap goes back to 100 (gradient 1.64x) |
| Paid random items | Pass if each pet card states aura per hour and the wheel list shows it; restricted accounts earn passive from free gear |
| Social pressure positive | Pass: friends-only battles, floor, immunity under 50, opt-in board |
| Works for a 9-year-old with no Robux | Pass: first rung day 5 (daily) or visit 5 (weekly); Common gear reaches every rung |
| Autonomy (expression) | Minor risk: kids may feel they must wear the highest-rarity pet for aura; 1.3x gradient is small, so no change, but do not show "wear this for more aura" nudges |

## Assumptions this rests on (measure these)
- **Active share 80%** and the 30/45/15/180-minute visit lengths are guesses. Event `aura_passive_day{activeTicks, idleTicks, watchTicks, capReached, minutesToCap}`.
- **Gear mix**: players equip the best item per slot and spend all tickets on one wheel; real players pick looks, which lowers the typical value. Event `pet_equipped{rarity}`, equipped-slot rarity per active player per week.
- **Macro prevalence and the 20-minute idle kick** (general knowledge, not verified): measure share of accounts at the passive cap on 7 days in 7 with no battles; expect near zero.
- **Opponent pool and peer aura equal to mine** (battle part, mean-field; 0.5x and 2x moved daily players under 1% in v1). Event `aura_take{loserLedger, winnerLedger, amount, clippedBy}`.
- **Battles per visit** (3/5/15/80) and the 45.7% win rate are not measured. Event `aura_day_summary{battles, tournaments, capReached, minutesToCap}`.
- **NPC regular count (6)** drives the NPC route; more regulars lift the cap hit time down, not the cap.
- Not modelled: Robux-only whales' real equip behaviour, several humans colluding beyond the per-account 160, and seasonal gear drops.
