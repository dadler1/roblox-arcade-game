# Economy report: aura Timing Clash, set bonus and perfect-window perk (R-0043, Risk high)

Reviewer: economy-analyst. Date: 2026-11-12. Card pack target `docs/cards/aura-timing-clash.md`; spec read from the card draft (sections 1, 3, 4, Config table, AC11, AC13). Trends brief `docs/trends/economy-analyst.md`: `Review again by 2026-12-31`, not past; no market-researcher run needed.
**Trends that changed what I checked:** "model the worst case where every equipped slot carries a perk, and the feedback loop ticket -> spin -> perk item" (the perk run is all-Legendary, and I also ran the rounding slip that makes a single Rare pay the full amount); "flag paid-random exposure" (the set bonus is Common/Rare only, so I checked it adds no Legendary exposure).
**Quality lessons applied:** "ask for approvals in chat" (D1, D2 below are options with a recommendation for Daniel, nothing decided for him). Visual-bar lessons do not touch an economy run.
**Re-run (scratch scripts, not in the repo):** from the repo root with `export PATH="$HOME/.rokit/bin:$PATH"`:
`lune run <scratchpad>/aura_set.luau [daily|gradient|adv|week]` (real `AuraRules`/`Config.Aura`, scratch set-bonus accounting) and `lune run <scratchpad>/clash_sim.luau [basic|npc|skill|perk|perfect] <matches>` (`ClashRules` does not exist yet; the meter, scoring, washes, MaxRounds and NPC levels are re-implemented from the card's text). Scratch dir `C:\Users\danie\AppData\Local\Temp\claude\549512f029d348a3\43f24ccc-5eeb-4a8a-aa6c-a4557112996a\scratchpad`.
Ticket simulator untouched: `lune run tests/run economy` = 287 checks, 0 failed (aura and the clash pay no tickets: `AuraService` calls no `addTickets`). `ENFORCE_FAIR_FIRST` is already `true` in `tests/specs/economy.spec.luau`; nothing to flip.

## Verdict
- **Meets fair-first: yes.** No ticket, price or Robux path is added; the set bonus is Common/Rare only (a free player reaches all 8 sets); skill, not gear, decides a match.
- **Safe against farming: yes, but only if the set bonus is charged to the battle cap in exact milli-aura** (finding B1). The two obvious implementations that charge the cap in whole aura leak: one by 4 aura a day, one without limit (thousands a day with drawn or lost battles). That is a **Blocker for P5 as an implementation risk**, not for the design.
- **5 percent perk: GO under D1 = A** (edge exactly 0, proven by 500,000 paired matches per skill level: 0 results changed). **NO-GO under D1 = B** on principle (it fails "no pay-to-win" and `docs/design.md` lines 82 and 108), even though the measured edge is small (+0.23 points of win rate at average skill, +0.88 at top skill, all-Legendary). One spec problem: as written the perk **does nothing at all** (finding P1).
- **Ready as proposed: no, three changes:** (1) account the bonus in exact milli on the battle record (B1); (2) define the displayed Perfect on the raw score or drop the perk number (P1); (3) say "passive ticks stay at 100, the passive ledger can grow 120" in AC11 (B2).

## Model
Meter, scoring and NPC levels exactly as the card: triangle wave, `H` = 1.0 / 0.85 / 0.75 by decided round, `off = round(|x|*100)`, window 3.0 s, exact tie replayed at the same speed, max 5 rounds then leader wins or draw. Humans aim at the first centre crossing with `Normal(bias, sd)` error and a 2% miss; NPCs aim at the 1st crossing 70% / 2nd 30% with their level's sd, bias and miss. Seeded draws; the paired perk test reseeds per match so perk-on and perk-off see identical stops.
Set-bonus days: 3000 simulated days per row; battle win / draw / loss 49 / 2 / 49 against players, 50 / 1 / 49 against regulars; active share 80% of a visit; tick every 30 s (the same profiles as `aura-battles-economy.md`).

## (a) Set bonus (+25% of base, after the repeat factor)

### a1. Mean aura per play day (D2 = A "exact" = passive ledger, charged exactly to the battle cap; D2 = B = battle ledger, whole aura)
Total = battle ledger + passive ledger (ticks + bonus). "Today" = no bonus.

| Profile | Outfit | today total | with A (exact) total | bonus part | with B total | battle ledger today / A / B |
| --- | --- | --- | --- | --- | --- | --- |
| Casual 15 min | none | 22.6 | n/a | | | 17.8 |
| Casual 15 min | 2 of 3 pieces (no set) | 28.8 | no bonus | 0 | | 18.0 |
| Casual 15 min | Common set | 29.7 | **34.3** | +4.5 | 32.8 | 17.7 / 17.9 / 20.8 |
| Casual 15 min | Rare set | 33.5 | **37.9** | +4.5 | 36.4 | 17.9 / 17.8 / 20.8 |
| Casual 15 min | all Legendary, no set | 44.2 | no bonus | | | 17.8 |
| Casual 45 min | Common set | 83.5 | **96.1** | +12.0 | 91.4 | 47.5 / 48.1 / 55.4 |
| Casual 45 min | Rare set | 94.2 | **106.3** | +11.9 | 102.2 | 47.4 / 47.6 / 55.4 |
| Casual 45 min | all Legendary, no set | 126.6 | no bonus | | | 47.4 |
| Regular 30 min daily | Common set | 84.8 | **95.8** | +11.9 | 92.6 | 60.8 / 59.8 / 68.6 |
| Regular 30 min daily | Rare set | 91.2 | **102.7** | +11.9 | 98.8 | 60.0 / 59.6 / 67.6 |
| NPC-only 10 min | Common set | 44.2 | **53.1** | +9.0 | 50.3 | 36.2 / 36.1 / 42.3 |
| Heavy 3 h | any outfit | 200.0 | 200.0 | +19.4 (moved) | 200.0 | **100 / 80.6 / 100** |

- Under A the bonus is 25% of battle-side aura for anyone below the cap (+4.5 on a 15-minute visit, +12 on a 45-minute one). It is the same for a Common and a Rare set.
- Under B the bonus is floored to whole aura (win +2, draw +0, loss +0), so it pays about two thirds of A (+3.0 on a 15-minute visit) unless B carries fractions.
- Note the free outfit itself is worth more than the bonus: wearing a Common set instead of nothing adds 7.2 (the worn pet, hat and back tick), the bonus adds 4.5 on top.

### a2. Adversarial play (one day and a week, max over days; Legendary outfit and a set bonus worn together, which no real player can do: the worst case for both)
Limits: battle ledger 100, tournament 60, tick record (passive cap) 100, combined 200. "side" = battle ledger + bonus, the quantity the 100 battle cap is meant to bound.

| Script (7 s loop, a week long too) | Variant | battle ledger | side | tournament | ticks | passive ledger | total |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Grind fresh alts, always win and take | today | 100 | 100 | 0 | 100 | 100 | 200 |
| | **A exact** | 96 | **100** | 0 | 100 | 104 | **200** |
| | A charged `ceil` | 95 | 98.75 | | 100 | 103.75 | 198.75 |
| | A charged `floor` | 97 | **100.75** | | 100 | 103.75 | 200.75 |
| | A not charged | 100 | **46,382** | | 100 | 46,382 | 46,482 |
| | B | 100 | 100 | | 100 | 100 | 200 |
| 30 friends trading wins | A exact | 85 (100 over a week) | 100 | | 100 | 115 | 200 |
| | A charged `floor` | 100 | **115** | | 100 | 115 | **215** |
| | A not charged | 100 | **152.5** | | 100 | 152.5 | **252.5** |
| One pair trading wins non-stop | all variants | 61 to 63 | 63.75 | | 100 | 102.75 | 163.75 |
| Draw farm (fresh alt each time) | A exact | 80 | 100 | | 100 | 120 | 200 |
| | A charged `floor` | 100 | **9,356** | | 100 | 9,356 | **9,456** |
| Finished-loss farm (loss base 2, bonus 0.5) | A exact | 80 | 100 | | 100 | 120 | 200 |
| | A charged `floor` | 100 | **6,271** | | 100 | 6,271 | **6,371** |
| 6 regulars, always win | A exact | 80 | 100 | | 100 | 120 | 200 |
| Tournaments only (a champion placing every loop) | every variant | 60 | 60 | **60** | 100 | 100 | 160 |
| Everything at once | A exact | 90 to 97 | 100 | 25 | 100 | 110 | 200 |
| | B | 100 | 100 | 25 | 100 | 100 | 200 |

- **A exact:** battle <= 100 (side), tournament <= 60, ticks <= 100, combined <= 200, never above, in every script. The passive **ledger** reaches 120 on a day (100 ticks + up to 20 bonus); see B2.
- **B:** every cap holds trivially (the bonus is one more battle grant). Tournament untouched.
- **Win-trading pairs:** the repeat factor (1, 0.5, 0 per opponent per window) is applied first, so the bonus on the third battle is 0. One pair yields at most 11 + 7 base and 2.75 + 1.75 bonus in a day. Not a farm; the alt grind hits the cap exactly as today.
- **Gradient (PA-3.6):** the Legendary set tick / Common set tick is **2.2000** (1100 / 500), unchanged; the bonus reads no rarity (Legendary/Common ratio 1.0 by construction, and sets contain no Epic or Legendary). Day totals whale / free set-wearer (A exact): casual 15 min 1.28 (1.49 today), casual 45 min 1.32 (1.52), regular 1.17 (1.33), NPC-only 1.01 (1.21), heavy 1.00. The bonus **narrows** the gap between a paying and a free player. The 2.2x gradient is unchanged.
- **D2 = B in short:** keeps the battle ledger at 100 at the cap and lets the bonus feed takes and `auraBestBattle` (ranks the hall of fame): PA-3.1 and PA-4.4 would need re-signing. A is the right choice (recommended), with the one cost in B3.

## (b) Perk and the clash itself

### b1. Average human, per level (rule A, 400,000 matches per cell)
Match win / draw / loss of a human vs each NPC level; spec estimate of round win rate vs an average human was 65 / 50 / 39 / 28 (human decided-win); mine are 64.6 / 49.9 / 37.7 / 26.5, so the card is about 1.5 points optimistic for the human against Sharp and Ace. Two average humans tie 4.9% of rounds (spec 5.6%), 0.11 washes and 2.61 rounds a match.

| Human (timing sd) | Rookie | Regular (Jo: -20 ms early) | Regular | Sharp | Ace |
| --- | --- | --- | --- | --- | --- |
| 26 ms (top) | 91.0 | 82.8 | 81.0 | 67.3 | 48.6 |
| 38 ms | 83.3 | 69.7 | 67.0 | 49.1 | 30.8 |
| **55 ms (average)** | **71.2** | 53.2 | **49.9** | **31.9** | **17.6** |
| 55 ms + 20 ms jitter (phone) | 68.6 | 50.1 | 47.1 | 29.5 | 15.8 |
| 55 ms, 15 ms late | 69.7 | 51.4 | 48.2 | 30.5 | 16.6 |
| 70 ms | 61.0 | 41.7 | 38.7 | 22.8 | 11.8 |
| **85 ms (new child)** | **52.3** | 33.1 | **30.5** | **16.9** | **8.3** |

- **Average human perfect rate:** 21.9% of played rounds (round 1: 24.3%, round 2: 20.9%, round 3: 18.5%); top skill 44%, child 14%. Inside the card's 10 to 35% review band for the average.
- **Against the metric floors in the card:** average human vs Sharp 31.9% (floor 25%: pass), vs Regular 49.9% (ceiling 85%: pass). A 85 ms child vs Sharp is 16.9%, below 25%; Sharp is Benny's level and not a bracket opponent for a lone child (a bracket seats Regular then Sharp), so I would not retune now; measure it (Assumptions).
- Joystick Jo's -20 ms bias makes him weaker than "Regular" (53% for the average human, close to Pixel Pete). Probably intended ("Quick on the button"), but then he is a Rookie-plus, not a Regular.
- A new child (85 ms) beats the tutorial Rookie 52% of the time, so about 77% win at least one of two first battles; a loss still pays 2 base. Fair-first holds.

### b2. Skill head-to-head (no cosmetics, rule A, 300,000 matches): win rate of the row player
| ms | 26 | 38 | 55 | 70 | 85 |
| --- | --- | --- | --- | --- | --- |
| 26 | 49.9 | 67.8 | **81.0** | 87.0 | 90.5 |
| 38 | 32.0 | 50.0 | 67.0 | 76.2 | 82.3 |
| 55 | 18.9 | 33.0 | 49.9 | 61.3 | 69.5 |
| 70 | 12.9 | 23.7 | 38.8 | 50.0 | 59.0 |
| 85 | 9.4 | 17.8 | 30.4 | 41.0 | 50.1 |

Each 5 ms of timing sd is worth about 4.4 points of win rate (sd 50 vs 55: 54.4%). Skill dominates: the top player beats the average one 81.0% of the time; the spec's estimate of 81% is confirmed.

### b3. The perk (widen = 0.05 x mean rank / 3; all-Legendary = +5%, perfect window 3.00 -> 3.15 points)
Paired change in the perk wearer's win rate against an equal-skill opponent, in points of win rate (500,000 matches each; "changed" = the share of matches whose result differs).

| Reading of the perfect window | Rule | one Rare | all Rare | all Epic | **all Legendary** (avg / top / child skill) |
| --- | --- | --- | --- | --- | --- |
| **Literal spec: integer `off <= 3.15`** | A (presentation only) | 0.000 | 0.000 | 0.000 | **0.000 / 0.000 / 0.000** (changed 0.000%) |
| Literal spec | B (perfect counts as 0) | 0.000 | 0.000 | 0.000 | **0.000 / 0.000 / 0.000** |
| Raw score `|x|*100 < 3.5 x (1+w)` | B | +0.02 | +0.08 | +0.15 | **+0.23 / +0.88 / +0.09** |
| Rounded up `off <= ceil(3.15)` = 4 (an implementation slip) | B | +1.31 | +1.31 | +1.31 | **+1.31 / +4.82 / +0.54** |

- **D1 = A:** exactly 0, by construction and by the paired run; AC10's outfit fuzz will pass trivially.
- **D1 = B (raw):** +0.23 points average, +0.88 top skill: under AC13's 1 point, but nonzero and a paid-random item changing a duel (ethics fail). Top-skill players gain most, because more of their rounds are decided by perfects.
- **The rounding slip** is the real risk: a threshold of `ceil(3 x 1.05)` is 4, so a single Rare item buys the full +33% window, +4.8 points for a top player. It breaks AC13 (1 point) and the 5% cap. Add a spec: the perfect window used in scoring is never above `PerfectWindow * (1 + PerkCap)` in raw points.
- **AC13 head-to-head** (top skill 26 ms, no cosmetics, vs average skill 55 ms all Legendary, 500,000 matches): **A 80.97%** (vs no-cosmetics average 80.92%, difference +0.05 within the +/-0.06 sampling noise; the paired result is exactly 0); B literal 82.5%, B raw 82.2% (-0.44 against no-cosmetics), B rounded-up 80.9% (-1.76). All >= 70%: pass. With 20 ms of phone jitter the same top player wins 73.0% (thin margin); a good 38 ms player wins 67.2% against an all-Legendary average, which is not part of AC13.
- Skill-equivalent size of the perk: the maximum measured edge (+0.88) equals about 1 ms of timing sd; the slip (+4.8) about 5.5 ms. Skill dominates the perk at every setting.

## Findings (ranked)
1. **Blocker (implementation risk) B1: charge the set bonus to the battle cap in exact milli-aura.** `AuraRules.grantCapped` floors `wanted`, so a 2.5 / 0.75 / 0.5 bonus cannot go through `battleGrant`. Charged `floor` (the obvious fix): a draw (bonus 0.75) or a finished loss (0.5) charges 0, so a draw farm or a loss farm against fresh friends gives **9,356 and 6,271 aura a day**; a win charges 2 for 2.5, leaking 0.5 a win (side 100.75 / 115 over a day). Not charged at all: **46,382** a day. Charged `ceil`: safe but the cap eats 30%, not 25%. **Exact:** keep a milli field `bonus` inside the same `flexToday` record (reset by the same window roll, nil-safe read so no profile migration), grant the bonus only while `earned*1000 + bonus + amount <= 100*1000`, and reserve it when granting base, takes and placings: room = `100 - earned - ceil(bonus/1000)`. Result: side exactly 100, combined exactly 200 in every script above. Spec it with the adversarial scripts in a2 (draw farm, loss farm, 30 friends, regulars, everything) over a day and a week.
2. **Major P1: the perk as written is a no-op.** `off` is an integer, so `off <= 3.15` is the set `off <= 3`: the Perfect sign, the pet reaction and the roar fire for exactly the same stops at Common and at Legendary. The `perfectWiden` number never changes anything the player can see. Pick: (a) display Perfect on the raw score (`|x|*100 < 3.5 x (1 + widen)`): the perfect rate shown rises from 21.9% to 23.0% of rounds for an average player with all-Legendary (+1.1 points; for a child 14.3 to 15.0%), outcome-neutral under A, barely noticeable; or (b) drop the number and keep the perk as presentation only. Either is safe under A. Under A the cap could be much higher at no fairness cost (it is display only), but keep 0.05 as the safeguard in case D1 ever flips to B.
3. **Major B2: "passive <= 100" is true of the tick record, not of the passive ledger.** With D2 = A the passive ledger grows up to 100 (ticks) + 20 (bonus) = **120 a day**; the battle ledger grows at most 80 + the bonus share. The two caps and the 200 ceiling hold (a2), but any spec or copy that says "the passive ledger gains at most 100 a day" would fail. Write AC11 as: tick record <= 100, battle record incl. bonus <= 100, tournament <= 60, combined <= 200.
4. **Minor B3: at the cap, a set costs a battle-ledger player 20 aura a day.** The bonus uses 20 of the 100 battle-cap room (a heavy player's battle ledger is 80.6 with a set, 100 without; the total stays 200). Hall-of-fame competitors (ranked on `auraBestBattle`) would take the set off at the cap. Titles are unaffected (they use `auraBest`, the shown total). Acceptable; do not let a UI line say "adds aura" to a player who is at the cap. D2 = B removes this but needs PA-3.1 and PA-4.4 re-signed.
5. **Minor B4: grant order.** Pay the bonus last (base, then take, then bonus), as in a2, so the take's room is only reduced by earlier bonuses, and AC15 ("take behaves exactly as before") holds except at the cap margin. State in the card that a forfeit's stayer is paid win base and no bonus on the leaver's side; the card says "never applies to a forfeit" without saying which side.
6. **Minor B5: partial sets.** Two of three matching pieces give no bonus (verified): the UI line must show "2/3" progress and not "bonus" until complete. All 8 starter sets are Common and Rare; the Rare sets tick 0.65 / 30 s against 0.50 for a Common set, so a set wearer earns 1.0x to 1.3x as many passive ticks as all-Common and a Legendary wearer 2.2x to 1.7x as many.
7. **Info NPC fairness:** a 20 ms phone jitter costs the average human 2.5 to 2.9 points of win rate against every level; the card's own jitter estimate (10 to 30 ms) is therefore worth about 2 to 4 points. Not a blocker.
8. **Info time and aura:** the clash (17 to 20 s) replaces a match whose ceiling is 53 s; aura per day is bound by the repeat factors (15 base a day per opponent) and the 100 cap, not by battle time, so a shorter match does not raise income. An average human earns about 35 base aura a day from the 6 regulars (the card's NPC-only profile), less for a child (about 27).

## Recommended Config changes (nothing existing changes before P8)
| Key | Value | Result |
| --- | --- | --- |
| `Config.AuraClash.SetBonus` | `0.25` (keep) | a1 / a2 |
| `Config.AuraClash.SetBonusCountsOnBattleCap` | `true`, with the exact-milli rule in finding 1 (a milli `bonus` inside `flexToday`) | side 100.00, combined 200.00 in all eight scripts, day and week |
| `Config.AuraClash.Perk.PerkCap` | `0.05` (keep); GO under D1 = A | edge exactly 0 at all ranks and skills |
| `Config.AuraClash.Perk.PerksLive` | `false` until the gate G section is signed (keep) | |
| `Config.AuraClash.Perk.ScoresOutcome` | `false` plus a spec that fails if scoring reads `widen`; a second spec that the scoring window never exceeds `PerfectWindow * (1 + PerkCap)` raw points | catches the `ceil` slip (+1.3 to +4.8 points) |
| `Config.AuraClash.Perk.DisplayCompare` | `"raw"` (display Perfect on `\|x\|*100 < 3.5 x (1 + widen)`), or remove the perk number | the perk then changes 1.1 points of displayed perfects |
| `Config.AuraClash.Levels`, `HalfPeriods`, `PerfectWindow`, `MaxRounds` | keep | average perfect 21.9%, average win vs Regular 49.9% |
| `AuraRules` | `setBonusMilli(base, worn) = floor(base * SetBonus * 1000 + 1e-9)`; `battleRoom(rec, now)` subtracts `ceil(bonus/1000)` | |

## Ethics check
| Line | Verdict | Note |
| --- | --- | --- |
| No loss-framed pressure | Pass | no streak, no timer; the bonus line is positive only |
| No grinding to exhaustion | Pass with B1 | caps hold only with the exact accounting; otherwise a draw or loss farm is unbounded |
| Purchases separate from play | Pass | nothing sold; no buy prompt in or after a battle |
| No pay-to-win | **Pass with D1 = A; Fail with D1 = B** | the paired edge is exactly 0 under A; under B it is +0.2 to +0.9 points (rounded-up slip +4.8) from a paid-random item |
| Paid random items | Pass with gate | sets are Common and Rare only, so the bonus adds no Legendary exposure; the PA-3 footnote line and the gate G re-review still apply |
| Social pressure positive | Pass | perfects are celebrated for everyone alike; the loser's gear still gets its entrance |
| Works for a 9-year-old with no Robux | Pass | a child (85 ms) wins 52% against the tutorial Rookie and 31% against Regular; every set is free; skill decides |

## Assumptions this rests on and how to measure them
| Assumption | Used for | Event that replaces it |
| --- | --- | --- |
| Human timing sd 26 to 85 ms, mean 55 ms, normal, aims at the first crossing, 2% miss, no bias | all of (b) | `AuraClashRound {off, perfect, comp}` per player and level (already in the card): fit sd by player; the card's flag rule uses `FlagPerfectRate` |
| Residual jitter 0 to 20 ms for humans, 0 for NPCs | NPC win rates, phone margin | `comp` and the stop's offset from the crossing, by device and ping |
| Win / draw / loss against players 49 / 2 / 49, against regulars 50 / 1 / 49 | a1 days | `aura_battle{outcome, opponentKind, level}` |
| Active share 80% of a visit; 3 to 25 battles a day by profile | a1 | `aura_passive_day{capReached, battles}` (PA-3.10) |
| Humans do not wait for the second crossing | b | `AuraClashRound.crossing` |
| NPC second-crossing and miss behaviour equals the card text | b1 | per-level `off` distribution in the same event |
| An exact tie is replayed at the same speed index | match length and draws | `AuraClashRound.wash` |

Playtest metrics to collect: share of battles fought in a complete set and days to a first set (non-payers vs payers); share of players at the battle cap wearing a set (finding 4); rematch rate against today's baseline; average human perfect rate (target 10 to 35%) and win rate against each level (floors 25% against Sharp, 85% against Regular); average aura per day by outfit.
