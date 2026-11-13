# Economy report: aura Timing Clash after phase P1 (commit 153b199, real `ClashRules` and `Config.AuraClash`)

Reviewer: economy-analyst. Date: 2026-11-12. Follows `docs/reviews/aura-timing-clash-economy.md` (which re-implemented the meter, because `ClashRules` did not exist). Pack `docs/cards/aura-timing-clash.md`, spec `docs/cards/aura-timing-clash-spec.md`, build report `docs/reviews/aura-timing-clash-p1-build.md`.
Trends brief `docs/trends/economy-analyst.md`: `Review again by 2026-12-31`, not past; no `market-researcher` run needed.
**Trend that changed what I checked:** "model the worst case where every equipped slot carries a perk" (the perk test is all-Legendary, `PerksLive = true`, widen 0.05, paired on identical stops); "model spending as weak / flag paid-random exposure" (nothing here sells or randomises anything; the perk stays off). **Quality lessons applied:** "ask for approvals in chat" (the one decision below is options and a recommendation for Daniel, nothing decided for him). The visual-bar lessons do not touch an economy run.
**Not re-run:** the set bonus (P5, not built). Finding B1 of the earlier report (charge the bonus to the battle cap in exact milli-aura) stands unchanged and is still the P5 blocker.

## Verdict
- **Meets fair-first: yes.** Nothing in P1 pays, prices or sells anything (`Enabled = false`; `ClashRules` and `Config.AuraClash` touch no ticket path). A new child (85 ms timing sd) beats the tutorial Rookie 52 percent of matches; skill, not gear, decides a match.
- **Safe against farming: yes.** No grant path exists in P1; aura stays bounded by the repeat factors and the daily caps (unchanged). Ticket simulator untouched: `lune run tests/run economy` = 287 checks, 0 failed; `ENFORCE_FAIR_FIRST` is already `true`.
- **The 5 percent perk cannot change a result: confirmed on the real code.** 200,000 paired matches (identical stops, `PerksLive` off vs on at widen 0.05): **0 results changed**. By reading: `resolve` scores on the integer `off` only; `perfectShownLimit` is the single reader of `PerksLive`, `widen` and `PerkCap`, and nothing scoring calls it.
- **No earlier verdict changes.** Every number reproduces within sampling noise; the only differences are the jitter model and the match length (below).

## Results with the real code
Harness: a scratch Lune script (deleted from `tests/`; copy at `C:\Users\danie\AppData\Local\Temp\claude\549512f029d348a3\f807c583-1cf8-433f-a159-b0bb80d8f0dd\scratchpad\scratch_clash_econ.luau`) that drives the real `ClashRules.new / openRound / stop / resolve / closesAt` and `Config.AuraClash.Levels`, `CrossingWeights`, `HalfPeriods`, `StopWindowSeconds`, `EarlyCloseSeconds` unchanged. Humans aim at the first centre crossing with `Normal(0, sd)` and a 2 percent miss (the earlier report's assumption); NPCs as `Config.AuraClash.Levels` (70 / 30 percent first / second crossing, `comp = 0`). 200,000 matches per NPC cell, 100,000 per head-to-head cell; draws count half. Standard error is 0.1 to 0.2 points.

### a. Human vs NPC level, match win percent (before = earlier report, now = real code)
| Human timing sd | Rookie | Regular | Sharp | Ace | Perfect rate (rounds) |
| --- | --- | --- | --- | --- | --- |
| 26 ms (top) | 91.0 -> **91.1** | 81.0 -> **81.1** | 67.3 -> **67.1** | 48.6 -> **48.5** | 44.6 percent |
| 38 ms | 83.3 -> **83.2** | 67.0 -> **67.3** | 49.1 -> **49.0** | 30.8 -> **30.7** | 31.3 |
| **55 ms (average)** | 71.2 -> **71.1** | 49.9 -> **50.0** | 31.9 -> **32.1** | 17.6 -> **17.6** | 21.8 |
| 70 ms | 61.0 -> **61.3** | 38.7 -> **38.7** | 22.8 -> **22.8** | 11.8 -> **11.7** | 17.4 |
| **85 ms (new child)** | 52.3 -> **52.2** | 30.5 -> **30.4** | 16.9 -> **16.8** | 8.3 -> **8.3** | 14.3 |

Confirmed. The card floors hold for the average player (Sharp 32.1 against a 25 floor; Regular 50.0 against an 85 ceiling); the perfect rate 21.8 percent is inside the 10 to 35 band. The child against Sharp (16.8) is under 25, as before; a bracket seats a lone child against Regular then Sharp, so I still would not retune; measure it.

### b. Skill head to head (row player wins, no cosmetics, 100,000 matches per cell)
| ms | 26 | 38 | 55 | 70 | 85 |
| --- | --- | --- | --- | --- | --- |
| 26 | 49.9 | 67.9 | **81.1** | 87.1 | 90.5 |
| 38 | 32.3 | 50.0 | 67.0 | 76.2 | 82.2 |
| 55 | 19.0 | 32.8 | 49.8 | 61.3 | 69.5 |
| 70 | 13.0 | 23.8 | 38.8 | 50.1 | 59.2 |
| 85 | 9.5 | 17.8 | 30.6 | 40.9 | 49.6 |

Top beats average **81.1 percent** (earlier 80.97; builder 81.1). Equal skill **50.1 percent** at 100,000 matches (builder 49.6 over 4,000 matches, standard error about 0.8, so the same). The 70 percent limit passes with 11 points to spare. Because the perk cannot change a result, the top player against an average **all-Legendary** player is exactly the same number, 81.1.

### c. Perk (paired, 200,000 matches, about 500,000 rounds)
| Test | Result |
| --- | --- |
| Results changed by `PerksLive = true`, widen 0.05, identical stops | **0 of 200,000** |
| Average player's shown Perfect rate, widen 0 -> 0.05 (all-Legendary) | 21.67 -> 22.74 percent of rounds (+1.1 points, presentation only) |
| `perfectShown` vs `isPerfect` at widen 0 | identical (the spec checks 1,001 points) |
| `perfectShownLimit(1)` (a widen far over the cap) | 3.675, under 4: the `ceil` slip (+1.3 to +4.8 points of win rate in the earlier report) cannot happen in this code |

Note for P2 and P5 (Minor): `RoundResult.perfect` is built from `isPerfect` (the unwidened 3 points). The widened Perfect sign must be drawn from `ClashRules.perfectShown(result.xs[id], widen)`, never from `result.perfect` and never from `off <= ceil(...)`. The spec's `ceil` guard covers the first; the P5 spec should assert the second.

## Jitter: which model is realistic, and why 73.0 became 75.5
The server judges a stop at `serverReceive - min(0.12, ping / 2)`. The error left on a stop is the true uplink delay of that one message minus half the measured round trip: a **zero-mean, per-stop random error** (packet jitter plus any path asymmetry) that is **independent of the player's own timing error**, so it adds in quadrature to that player's sd. That is the builder's model (`normal(0, 20 ms)` added to each player's stop). It is the right form. It does not say whose jitter, and that is the whole difference between the two numbers:

| 20 ms jitter on | Top (26 ms) beats average (55 ms) | Source |
| --- | --- | --- |
| nobody | 81.1 | |
| **both players** (two phones) | **75.3** (builder 75.5) | builder's spec; the symmetric case |
| **the top player only** (top on a phone, average on a wired desktop) | **72.9** (earlier report 73.0) | my earlier scratch script: it put the jitter only on the top player, the worst case for the claim "top skill wins" |
| the average player only | 82.8 | |

So the two numbers are both correct and measure different seating: 75 is two phones, 73 is the top player alone on a phone, and there is no model disagreement. Both clear 70. A server-side compensation never makes a stop better than the player's own aim, so the symmetric case is the likely one when both players are on phones (the share of phones is unmeasured; see Assumptions) and the one-sided case is the floor for the claim. Neither moves an earlier verdict.

More jitter shapes with the real rules (top vs average, 200,000 matches):
| Shape | Top wins |
| --- | --- |
| 10 ms both / 30 ms both | 79.5 / **70.3** |
| 30 ms top only | **65.3** |
| per-match constant offset sd 15 ms plus 10 ms jitter, both / top only | 75.9 / 74.4 |
| equal skill (55 vs 55) with 20 ms both | 50.2 (jitter does not tilt a fair match) |
| average human on a phone vs Rookie / Regular / Sharp / Ace (20 ms) | 68.9 / 47.0 / 29.5 / 15.8 (about -2.4 each) |
| child (85 ms) on a phone vs the same | 51.0 / 29.5 / 16.3 / 7.9 |

## Findings (ranked)
1. **Major H1: high ping costs a player skill points the compensation cannot give back.** `MaxCompensationSeconds = 0.12` covers a round trip up to 240 ms. Above that the player lands late by `ping/2 - 0.12`, unadapted: at **300 ms ping the top player drops from 81.0 to 61.6 percent against an average player, at 400 ms to 9.8 percent** (average player at 400 ms vs top: 96.1 for the top). At 240 ms there is no loss (81.0). The spec's own comment says an inflated ping "only shifts an offset you must aim through"; that is true for a cheat and also a punishment for an honest player on a bad connection. Not a farm and not pay-to-win, but a fair-first concern for players far from the server (children on mobile data). Decision D1 below.
2. **Minor J1: the 70 percent line is not robust to the spec's own upper jitter estimate.** The spec says jitter is 10 to 30 ms. At 30 ms on both the top player wins 70.3, and at 30 ms on the top player only 65.3. Skill still dominates everywhere (nothing inverts, equal skill stays 50), so no verdict changes, but AC13 as written ("20 ms on both") is the mildest arrangement. Add a second spec case: top player only with 20 ms, at least 70 (measured 72.9, standard error 0.4 at 10,000 matches).
3. **Minor M1: match length is about 15 to 17 s with human stops at the first crossing, not 17 to 20.** Real rules, 100,000 matches each: a clash alone is **9.4 s** (top vs average) to **10.8 s** (top vs Ace) over 2.4 to 2.7 rounds (the spec's table says 11.5 s: it assumes about 1.6 s of sweep per round, mine is 0.9 s human-vs-human and about 1.2 s against an NPC that aims at the second crossing 30 percent of the time). Add the spec's intro 1.5, winner 2.5 and cannon 1.8 (5.8 s): **15.2 to 16.6 s**. If humans habitually wait for the second crossing it is about 18 to 19 s. The 17 to 20 s band therefore depends on a guess (when humans press, see Assumptions). Economy impact: none. Aura per day is bound by the repeat factors (15 base a day per opponent) and the 100 cap, not by match time; a shorter match only reaches the cap sooner (a few minutes either way), and the ceiling of 53 s is unaffected. The ticket simulator has no clash input (aura only).
4. **Info B1 (unchanged, P5): charge the set bonus to the battle cap in exact milli-aura.** Not re-run, still a Blocker for P5 as an implementation risk (draw farm 9,356 and loss farm 6,271 aura a day when charged as `floor`).
5. **Info bots:** a client that presses exactly on the crossing (sd 10 ms plus 5 ms net jitter) shows a **83 percent** perfect rate and beats Ace 86 percent and a top human 87 percent; at sd 15 ms it is 68 percent perfect (not flagged) and still beats a top human 75 percent. `FlagPerfectRate = 0.8` catches only the sloppiest-tuned bot, with no automatic penalty. This is an integrity issue, not an economy leak: every aura cap holds against a perfect player. Not a blocker; track the flag rate and look at the distribution of `off` (a bot's is much tighter than a human's at the same win rate), plus the lag-injection check in D1.

## Decision for Daniel
**D1. Compensation clamp for high-ping players.** Options:
- **A (recommended for now): keep `MaxCompensationSeconds = 0.12` and measure.** Players above 240 ms round trip are rare and the clamp denies a lag-lie the chance to turn timing into reacting (a player with 200 ms of fake credit could wait for the centre and then press). Log `comp` clamped share in `AuraClashRound`; if more than 5 percent of rounds are clamped, take B.
- **B: raise it to 0.15 (300 ms round trip fully covered).** Removes the 61.6 percent case above and keeps most of the lag-lie guard (150 ms is still under typical reaction time of 200 ms or more). Needs a Studio check of `Player:GetNetworkPing()` units first (the build report lists it as unverified).
- **C: no cap.** Not recommended: it hands a lag switch the whole reaction window.
No Config change is needed before P2; the key is `Config.AuraClash.MaxCompensationSeconds`.

## Recommended Config changes
None. Every value in `Config.AuraClash` (`Levels`, `CrossingWeights`, `HalfPeriods`, `PerfectWindow`, `MaxRounds`, `Perk.PerkCap = 0.05`, `PerksLive = false`, `ScoresOutcome = false`, `DisplayCompare = "raw"`) reproduces the earlier verdict. Two spec additions: (1) top-only 20 ms jitter at least 70 (finding J1); (2) in P5, that the widened Perfect uses `perfectShown(xs[id], widen)` and that `ScoresOutcome` stays false (no code reads that flag today: it is documentation until a spec reads it). `ENFORCE_FAIR_FIRST` is already `true`.

## Ethics check
| Line | Verdict | Note |
| --- | --- | --- |
| No loss-framed pressure | Pass | nothing timed or streak-based in P1 |
| No grinding to exhaustion | Pass | no grant in P1; caps unchanged; B1 still governs P5 |
| Purchases separate from play | Pass | nothing sold |
| No pay-to-win | **Pass** | perk off and display only; 0 of 200,000 paired matches changed; the `ceil` slip is blocked in code |
| Paid random items | Pass | no new random item; the perk stays gated by `PerksLive = false` and the policy re-review |
| Social pressure positive | Pass | a Perfect is celebrated for everyone alike |
| Works for a 9-year-old with no Robux | Pass, with H1 | a child beats the Rookie 52 percent; on a poor connection the loss is larger (D1) |

## Assumptions this rests on and how to measure them
| Assumption | Results that depend on it | Event that replaces it |
| --- | --- | --- |
| Human timing sd 26 to 85 ms, mean 55, normal, 2 percent miss, no bias | every win rate above | `AuraClashRound {off, perfect, comp}` per player and level; fit sd per player |
| Humans press at the first centre crossing | match length (M1), perfect rate | `AuraClashRound.crossing` and the stop time; a human who waits for the second crossing adds about 1 s a round |
| Jitter is zero-mean per stop, independent between players, 0 to 30 ms | 75.3, 72.9, 65.3 | `comp` and the stop's offset from the nearest crossing, split by device and ping band |
| Ping estimate is accurate (symmetric path); no per-match constant | H1 and the constant-offset row | `GetNetworkPing()` against the measured stop error, by region |
| `Player:GetNetworkPing()` is the round trip in seconds on the server | all compensation | the Studio check in P2 (unverified) |
| Human perfect rate 21.8 percent average | the 10 to 35 review band | `AuraClashRound.perfect` |
| NPC second-crossing and miss behaviour as `Config.AuraClash.Levels` | a, b | per-level `off` distribution in the same event |

Playtest metrics: win rate by skill band and level (floors 25 percent against Sharp, 85 percent against Regular); share of rounds whose `comp` is clamped at 0.12 s; share of matches decided by washes (today 0.11 a match); perfect-rate distribution per player (flag at 0.8 over 30 rounds); minutes per clash.
