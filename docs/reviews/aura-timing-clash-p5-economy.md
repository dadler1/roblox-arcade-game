# Economy report: R-0043 P5 (sets, set bonus, perk flag), built in the working tree, uncommitted

Reviewer: economy-analyst. Date: 2026-11-13. Reviewed against `docs/reviews/aura-timing-clash-economy.md` (B1 to B5, a2, AC13 edge), `docs/cards/aura-timing-clash-spec.md` section 4 (D2) and the pack's AC11, AC12, AC13, E1 to E3.
Trends brief `docs/trends/economy-analyst.md`: `Review again by 2026-12-31`, not past; no market-researcher run needed.
**Trend that changed what I checked:** "model the worst case where every equipped slot carries a ticket perk". I ran the Legendary tick and the set bonus together (the worst case for both), and I checked that the set items add no paid-random Legendary exposure (31 items, 21 Common and 10 Rare, none seasonal).
**Quality lessons applied:** "ask for approvals in chat" (my opinion on the `Enabled` gate below is a recommendation for Daniel, nothing decided). The visual-bar lesson does not touch an economy run.
**No `src/` or `tests/` file was edited.** Throwaway scripts live only in the scratchpad (paths at the end).

## Verdict: **GO** (no Blocker, no Major; five Minor follow-ups)
- **Meets fair-first: yes.** No ticket, price or Robux path is added; sets are Common and Rare only, a free player reaches all 8; `ENFORCE_FAIR_FIRST` is already `true`.
- **Safe against farming: yes.** In every script, a day and a week, with and without relogs, the battle record (base, takes, placings AND bonus) never passes 100.000 in exact milli, the tournament record never passes 60, the tick record never passes 100, combined never passes 200. 100,000 fuzz steps: 0 violations. B1 (exact milli), B4 (bonus last) and B5 (partial sets) are all implemented as recommended.

## What I ran
| Run | Result |
| --- | --- |
| `lune run tests/run economy` | 287 checks, 0 failed (the ticket simulator is untouched: aura pays no tickets) |
| `lune run tests/run aura` | 10 files, 1,993 checks, 0 failed (`auraledger` 335, `aurarules` 614, `aura.scenario` 233) |
| `lune run tests/run cosmeticsets` | 301 checks, 0 failed |
| My own harness `p5_probe.luau adv` | the eight scripts, each as a day at 7 s, a week at 31 s, a day at 5 s and 3 days at 13 s with a **relog (deep copy plus `ProfileSchema.reconcile`) every 6 steps**; separate bookkeeping from the returns and the record |
| `p5_probe.luau fuzz` | 250 seeds x 400 steps = 100,000 mixed steps: players, regulars, placings, draws, losses, forfeits (either side leaving), partial or no set, relogs, jumps to `t + DAY - 0..2 s` and past the window; every step checks the caps and that every milli added to `auraPassive` by a battle is also on `flexToday.bonus` |
| `p5_probe.luau sets` | exhaustive over the 49 Hats, 38 Backs and 58 Pets of `Catalog` (and every id in every slot), the gradient, `perfectWiden` |
| `p5_micro.luau` | the cap margin, bonus-only calls, relog room, an old server's load, the flag off, the kill switch |

## (2) Does the real code reproduce the earlier a2 table? Yes where a cap decides, close elsewhere
Per window, max over the run, Legendary tick plus set bonus worn together. "side" = battle record incl. bonus. "Passive ledger" = max tick record + max bonus. All of them held on every loop and with relogs.

| Script | side (cap 100) | earned / bonus | tournament (60) | ticks (100) | passive ledger | combined (200) | a2 said |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Grind fresh alts, win and take | **100.000** | 97 / 3.0 | 0 | 100 | 103 | **200** | 100 / 100 / 104 / 200 |
| 30 friends trading wins | **100.000** | 100 / 3.0 | 0 | 100 | 103 | **200** | 100 / 100 / 115 / 200 |
| One pair trading wins | 49.75 to 50.75 | 48 / 1.75 to 2.75 | 0 | 100 | 102 | 150 | 63.75 (not a cap case) |
| Draw farm, fresh alt | **100.000** | 80 / **20.0** | 0 | 100 | **120** | **200** | 100 / 100 / 120 / 200 |
| Finished-loss farm, fresh alt | **100.000** | 80 / **20.0** | 0 | 100 | **120** | **200** | 100 / 100 / 120 / 200 |
| 6 regulars, always win | **100.000** | 95 to 100 / 5.0 | 0 | 100 | 105 | **200** | 80 / 100 / 120 / 200 |
| Tournaments only | 60.000 | 60 / 0 | **60** | 100 | 100 | 160 | 60 / 160 |
| Everything at once | **100.000** | 97 to 100 / 4.0 | 15 to 35 | 100 | 104 | **200** | 100 / 100 / 110 / 200 |

- **Every cap-defined number reproduces exactly:** side 100.000, tournament 60, ticks 100, combined 200, and the draw and loss farms reach the **120.000** passive ledger (80 base + 20 bonus + 100 ticks) that B2 predicted. The in-repo `auraledger` spec asserts the same (side fills to exactly 100.000 in the five saturating scripts).
- **Rows that differ are looser, not worse:** the 30-friends, one-pair and six-regulars rows differ from a2 because my loops differ and because the real regular pools take up to 30 aura a win (a2's regular row modelled no pool take), so earned fills with takes and the bonus gets less room. The bonus part is smaller (3 to 5 against 15 to 20), so the passive ledger stays at 103 to 105. No script exceeds a cap.
- **Draw farm and loss farm (the B1 blockers) are shut:** 20.000 of bonus a day against 9,356 and 6,271 under a floored charge. In the fuzz the max bonus held in any window is 12.0 (mixed play) and 20.0 only in the pure draw or loss farms.
- **The bonus is charged at 100 percent:** in every step, the milli added to `auraPassive` equals the milli added to `flexToday.bonus` (0 mismatches in 100,000 fuzz steps and the 32 adversarial runs), and the passive ledger equals ticks plus bonus exactly.

## (3) Gradient, rarity, hall of fame, take
- **Gradient:** `tickMilli(Legendary x3) / tickMilli(Common x3) = 1100 / 500 = 2.2000`; a Rare set ticks 650 (1.3x Common).
- **The bonus reads no rarity:** `setBonusMilli(base, wornSetComplete)` takes a number and a boolean only (`AuraRules.luau:147`); it is exactly `0.25 x base` for base 1, 2, 3, 5 and 10 (250, 500, 750, 1250, 2500). `AuraService.setBonusFor` passes a boolean (`AuraService.luau:152`).
- **Sets are free-reachable:** 31 set items, 21 Common, 10 Rare, none Epic or Legendary, none seasonal; every item has the slot kind its set list says. Exhaustive check over all catalog ids in all slots: exactly **19 complete triples** (the sum of hats x backs x pets of the 8 sets), 0 with a wrong-kind item, 0 mixed-set completions, 0 from nil or non-string ids.
- **Never the hall of fame:** a bonus-only `setBonus` call changes `flex` by 0 and `auraBestBattle` by 0 (only `auraBest`, the shown total that keys titles, rises, as B3 said). `Board.Key` is `auraBestBattle`.
- **Never a take:** `takeAmount` reads only `loser.flex`, `auraBestBattle` and the pair and victim counts. In the fuzz (as loser with a bigger battle ledger) the loser's `auraPassive` moved only by their own bonus in every taken battle.

## (4) Loophole probe
| Probe | Result |
| --- | --- |
| Relog or reload mid-window | The bonus survives: `ProfileSchema.sanitizeAura` keeps `flexToday.bonus` (`ProfileSchema.luau:141-145`); room before and after reconcile is identical (37 and 37). Relog every 6 steps over 3 days changes no cap. A damaged bonus is 0 or at most the cap. |
| Window roll | `rollWindow` clears `bonus` with `earned` (`AuraRules.luau:37-43`); `remaining` of an expired record returns the full cap. Fuzz jumps to `t + DAY - 0..2 s` and past it: no violation. |
| Forfeit | The leaver gets no base and no bonus; the stayer gets the win base and no bonus; a winner who leaves pays nobody a bonus (`AuraLedger.luau:236-245`). No new farm: the forfeit only withholds 25 percent. |
| Regular pools | The bonus never reads or touches the pool; the pool take is clipped by `battleRoom`, which includes the reserve. Six regulars, 3 takes a day each: side stays 100.000. |
| Tournament placings | No bonus; the placing is clipped by the room that includes the reserve (70 earned + 20 bonus: a champion pays 10, side exactly 100.000, tournament record 10). |
| Partial set, wrong slot, unowned, Hat as Pet | `completeFor` needs each id in its own slot's list of the same set; `wornSet` also needs `inventory[id] == true` and `item.kind == slot` (`AuraService.luau:134-148`). Exhaustive check above found no bypass. |
| Cap margin, whole-aura base and milli bonus | Bonus room is exact milli, base room is whole aura minus `ceil(bonus/1000)`. Probes: earned 99 + bonus 0 gives base 1, bonus 0; earned 98 + bonus 1.5 gives base 0, bonus 0.5; earned 90 + bonus 5.5 gives base 4, bonus 0.5. Every case ends at exactly 100,000 milli. The only cost is that a set wearer can lose up to 0.999 aura of base to the reservation at the margin. |
| Any way to charge below 100 percent | Only `Config.AuraClash.SetBonusCountsOnBattleCap = false` (see M2). A bonus computed from the unclipped award is clipped by the exact room, so it cannot exceed it. |
| Order | Base, take, loser base, then bonus, as B4 recommended; the take sees the room reduced only by earlier battles' bonuses (accepted in B4). `rematchTakes` is unaffected because the bonus is paid after the take. |
| Perk | `perfectWiden` is called nowhere in `src/` (only `AuraRules` and specs); `ClashRules` scores on `off` and `perfectShown`'s widen is clamped to `0..PerkCap` and 0 while `PerksLive` is false. With `PerksLive = true` the maximum over all rarity combinations is exactly 0.05 (all Legendary); false gives 0. The AC13 edge stays exactly 0 (D1 = A). |

### The `Enabled` gate: I agree, with three conditions
Paying the bonus only while `Config.AuraClash.Enabled` is true (`AuraService.luau:152-154`) keeps "nothing existing changes until P8", and it means no player earns a reward nobody has disclosed (the PA-3 footnote and the "2/3" line are P6). The kill switch is separate and already works (`SetBonus = 0` gives 0, checked). Conditions: (a) P7 must not flip `Enabled` before P6's disclosure and `setBonus` display ship; (b) P8 removes the `Enabled` test and the scenario step "no set bonus while the Timing Clash is off" in the same commit; (c) the flip is where the whole P5 path first runs in production, so P7's Studio smoke should include one set battle and read `auraPassive`, `flexToday.bonus` and the `setBonus` payload.

## Findings (ranked)
No Blocker. No Major.

1. **Minor M1: E2 documentation is not written.** The pack's E2 asks the docs to say the passive ledger may reach 120 a day (100 ticks + up to 20 bonus) and that at the cap a set moves 20 aura from the battle ledger to the passive one. `docs/design.md:89` (the set bonus line) says neither; only a comment in `tests/specs/auraledger.spec.luau:567-571` does. Add one sentence to design.md line 89 and the `AuraLedger.luau` header, as E2 requires.
2. **Minor M2: a latent switch can reopen the farm.** `AuraRules.luau:158-160` returns the bonus uncharged when `SetBonusCountsOnBattleCap` is false, which is the "not charged" row of a2 (46,382 aura a day from alts). The shipped value is pinned `true` (`clashrules.spec.luau:81`), and `aurarules.spec.luau:575-578` documents the off branch as "not shipped". Safe today; delete the flag and the branch at P8 (or when the bonus ships), and never expose it to a live config.
3. **Minor M3: a rolling deploy or a rollback below P5 loses the reserved bonus.** A pre-P5 server's load drops `flexToday.bonus` (old `cleanRecord`), which restores the bonus room inside the same window (probe: room 40 against 37, up to about 20 aura of extra battle-side a day for a player who hops servers). No exposure while `Enabled` is false. Rule for P7: flip `Enabled` only after every server runs P5 or later, and do not roll back below P5 afterwards.
4. **Minor M4: P6 wiring for the perk.** `perfectWiden` takes rarity strings (`AuraRules.luau:172`). The P6 caller must pass them through `rarityOf` (`AuraService.luau:125`: owned, right kind) and not a raw `Catalog` rarity, or a Hat id in the Pet slot would widen the Perfect display. Add a spec at P6 that a wrong-slot id gives widen 0, and keep the `ScoresOutcome` and `ceil` guards.
5. **Minor M5 (Info): window alignment.** Each record's window starts at its first grant, so the battle window (which holds the bonus) and the passive tick window are independent. The 200 ceiling is per matched window, and a 24-hour sliding span can span two windows: this is how every aura cap already behaves, so P5 does not change it. Note it in any copy that says "a day".

## Recommended Config changes
None. `SetBonus = 0.25`, `SetBonusCountsOnBattleCap = true`, `Perk.PerksLive = false`, `Perk.PerkCap = 0.05`, `Perk.ScoresOutcome = false`, `Perk.DisplayCompare = "raw"` all stay. `ENFORCE_FAIR_FIRST` is already `true` in `tests/specs/economy.spec.luau:8`, nothing to flip.

## Ethics check
| Line | Verdict | Note |
| --- | --- | --- |
| No loss-framed pressure | Pass | a positive line only; no streak, no timer |
| No grinding to exhaustion | Pass | caps hold exactly (100, 60, 100, 200); draw and loss farms stop at 20 bonus |
| Purchases separate from play | Pass | nothing sold; no buy prompt in or after a battle |
| No pay-to-win | Pass | the bonus is a ledger number, never a battle input; perk is display only (edge 0); no take or hall-of-fame effect |
| Paid random items | Pass | set items are Common and Rare, no Legendary exposure added; gate G and the PA-3 footnote still apply at P6 |
| Social pressure positive | Pass | the loser also earns a small bonus; the message never says a loss |
| Works for a 9-year-old with no Robux | Pass | every set is wheel-reachable for tickets, and the bonus is the same for a Common and a Rare set |

## Assumptions this rests on and how to measure them
| Assumption | Used for | Event that replaces it |
| --- | --- | --- |
| Win, draw, loss and the loop timings in my scripts are adversarial, not typical | the a2 reproduction | `aura_battle{outcome, opponentKind, setWorn}` and `AuraPassiveDay{capReached, battles}` (already in the card) |
| A set wearer's share of battles once the clash is on | gap and exposure | share of battles fought in a complete set; days to a first set (non-payers against payers) |
| Servers all run P5 before `Enabled` flips | M3 | a deploy log; `ServerVersion` attribute check in the P7 smoke |
| The human and NPC skill numbers of the earlier report | perk edge (unchanged by P5) | `AuraClashRound {off, perfect, comp}` |

Scratch files (not in the repo): `C:\Users\danie\AppData\Local\Temp\claude\549512f029d348a3\0bafc8e6-d54a-49a0-b84e-49d956fa0f31\scratchpad\p5_probe.luau`, `p5_micro.luau` and a copy of `tests/lib/loader.luau`; run from the repo root with `lune run <path>/p5_probe.luau [adv|fuzz|sets]`.
