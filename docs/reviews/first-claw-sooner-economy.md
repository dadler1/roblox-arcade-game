# Economy report: first claw sooner (R-0076), commit 7dc34c4
Date: 2026-12-01 · Reviewer: economy-analyst · Pack: `docs/cards/first-claw-sooner.md`
Trends brief: current (review by 2026-12-31). The trend guidance "use a 10-minute day as the lower bound of a satisfied visit" changed what I checked: I looked at the first Basic claw inside a 10-minute first visit. Quality lessons applied: none of the three rows touches economy numbers. The "copy that is true and clear" row of 2026-11-25 applies to the claw line, which is a UI check and not part of this report.

## Verdict
- Meets fair-first targets: **yes**. Safe against farming: **yes**.
- `lune run tests/run economy` passes (473 checks, 0 failed). `ENFORCE_FAIR_FIRST` is already true.
- Criterion 2 (first claw before minute 8) is met on all three profiles and on skill 0.5 and 0.4.

## Numbers (scratch run, grant 20 against grant 40, 7-day simulation)
| Profile | Tickets in day 1 (play only) | Tickets in 7 days (play only) | Basic / Epic / Super Epic reached (min), grant 20 | Basic / Epic / Super Epic reached (min), grant 40 |
|---|---|---|---|---|
| New player, mixed, 6 min | 48 → 48 | 343 → 343 | 13 / 30 / 83 | **6** / 19 / 78 |
| New player, solo cabinets, 3 min | 90 → 90 | 630 → 630 | 6 / 15 / 46 | **3** / 10 / 42 |
| New player, 0.6x skill, 7 min | 33 → 33 | 244 → 244 | 16 / 40 / 118 | **7** / 34 / 105 |
| Skill 0.5 (robustness) | not set | not set | 18 / - / - | **7** |
| Skill 0.4 (robustness) | not set | not set | not reached in day 1 | **7** |
| Mixed with quests and gift | 48 → 48 | 343 → 343 | 7 / 19 / 59 | **2** / 18 / 45 |

Target: first Basic claw play by minute 8 (`Economy.TARGETS.firstClawMinutes`). All rows pass. The slow profile is the closest, at 7. The margin is one minute.

## Findings
1. **Pass.** Earn rates do not change. Day-1 and day-7 play earnings are the same with grant 20 and grant 40 (table). The grant is one number, added once. Total 7-day tickets rise by exactly 20.
2. **Pass.** Ceilings stay the same: solo 90, versus 60, colluding pair 120 with the versus cap (186 without), one hub account 60. The report prints them, and the existing spec checks hold.
3. **Pass.** The grant (40) is below the Basic cost (50), It is never a free spin. The spec "the welcome grant alone is less than a Basic spin" holds. A restricted account cannot spin on 40 either.
4. **Pass, no new farm.** Only `DataService.luau` reads `Config.StartingTickets`, at line 237 (`resetProfile`) and line 402 (`ProfileSchema.newPlayer` on migration "new"). Line 237 refuses to run on the live store. I found no player-to-player ticket transfer, gift or trade in `src/`, and `docs/design.md` has no such path. An extra account gains 40 tickets for itself and cannot move them to a main account. The gain is 20 tickets per new account. A new account must also earn 10 more tickets to reach a claw. The value of a throwaway account stays below one Basic spin.
5. **Minor.** The grant can buy a cosmetic, not only a claw. This is the product choice that Daniel made on 2026-12-02. It is a 20-ticket change per new player, 0.4 of a Basic claw.
6. **Minor.** The slow-player margin is thin: 7 of 8 minutes. If the real minutes per game are longer than the model assumes, a slow player passes minute 8. The grant cannot rise to 50 (a free spin, and it fails the spec). The fix must be the hint, not the number.
7. **Minor, correct as built.** The simulator cannot see the hint. The hint only speeds the walk to the claw. It does not pay tickets.

## Recommended Config changes
None. `Config.StartingTickets = 40` is the value that meets the target and keeps the grant under 50.

## Ethics check
| Line | Result |
|---|---|
| No loss-framed pressure (no countdown, no expiry) | pass: the line shows price and balance, and the x closes it |
| No grind to exhaustion; caps stay | pass: no cap or payout changed |
| Purchases separate from play | pass: the hint never points at the shop plus button (pack, "Unchanged") |
| No pay-to-win | pass: the grant touches no match outcome |
| Paid random items | pass: the claw uses the existing spin path with odds and the restricted-account rule; earned tickets only count for a restricted account |
| Positive social pressure | pass: single player only |
| Works for a 9-year-old with no Robux | pass: the grant is free and earned-type |

## Assumptions this rests on
All first-spin minutes depend on `Economy.ASSUMPTIONS`: minutes per game, score per game and the share of solo against board games for a new player. The hint effect is not modelled. How to measure:
- `FirstSpin` is already a hint step in `Analytics.luau`. Find the median playtime bucket of `FirstSpin`. Find the share of new players with `FirstSpin` within 8 minutes (target: 40% or more in session 1, median under 8 minutes).
- Share of new players who close the claw hint with the x (over 30% means the copy is too pushy).
- Day-1 return of the new cohort against the cohort before 7dc34c4.
- Share of new players who spend the 40 on a cosmetic and never reach a claw. This tests finding 5.

## Not checked here
- The L3 beacon and L4 phone capture (pack rows "todo"). They are for the UI and rehearsal lanes.
- The `DataService.guideStage` code review (Risk high: Opus plus re-review). It is a separate card step.
- Economy rows of the pack Test plan: "ran (build)" rows for the economy spec pass in this run.
