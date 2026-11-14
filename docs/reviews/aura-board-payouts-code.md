## Code review: R-0047 board win payouts, commit e9ddbdf (review)
Lane: Economy · Risk: high · Trends brief: current (review again by 2026-12-31). No trend changed what I checked: the brief's guidance is about duels, pets, emitters and perks, and none of those is in this diff.
Pack: `docs/cards/progression-without-a-wall.md` (phase P1, R-0047 row 13, Phases table row 68). Evidence: `docs/reviews/economy-funnel-2026-11-13.md`, `docs/reviews/progression-without-a-wall-economy.md`, builder hand-off `docs/reviews/aura-board-payouts-build.md`, numbers `docs/reviews/economy-board-payouts.md`.

**Verdict:** READY. There is no Blocker or Major. Three Minor items are listed below. Fix the design.md one before P2 copies those numbers.

**Checks**
- `lune run tests/run economy`: PASS (333 checks). `lune run tests/run payout`: PASS (42). `lune run tests/run tickets` (L2 scenario through the real `TicketService` / `DataService` path): PASS (585).
- `scripts/check.sh --summary`: FAIL, but the failures do not come from this commit.
  - Lint `if_same_then_else` at `src/shared/ClashLayout.luau:365`. That file is untracked work by another agent.
  - "Some files need formatting".
  - `iconweight.spec` "stop main stroke is not a blob (0.370, ceiling 0.34)".
  - The commit touches none of these files: its 7 files are Config, economy.spec, tickets.scenario, design.md, the pack and two review docs. They belong to their owners.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | docs/design.md:94 | The pack-size sentence quotes the funnel report's figures (100 tickets = 1.7 days with quests and gift, 2.6 play only; 300 = 5.1 / 7.8). Those were measured at casual 38.5 a day, before this commit. This same commit raises casual to 43.5 a day (spec output: "Casual, 20 min a day ... 43.5"). | A reader, or P2's AC8 baseline check, takes the 300-ticket pack to be 5.1 / 7.8 days. After R-0047 it is about 4.7 days with quests and gift (300 / 64.2) and 6.9 play only (300 / 43.5). 100 tickets is about 1.6 days and 2.3 play only. The direction is safe: packs now look smaller relative to play, which supports "no whale tier". But the sentence says "measured" and it no longer is. | Restate the line at the post-R-0047 casual rate, or label it "at the pre-R-0047 rates". Add the same note in `economy-funnel-2026-11-13.md` section E. |
| Minor | tests/specs/economy.spec.luau:67 | The catalog-pace label is still `"Casual (38.5)"`. The value beside it is computed and is now 43.5. The line was not changed by this diff but is wrong because of it. | The printed economy report shows "Casual (38.5)" next to pace numbers computed from 43.5. That misleads the P2 analyst who reads this table. | Build the label from `results.casual.perDay[2]`. |
| Minor | tests/specs/economy.spec.luau:150-153, 186 | The only spec rows that react to a rate change are the four `t.equal` pins. Mutation run in a scratch copy: Checkers 10 back to 7 fails 1 check, and Four in a Row 13 back to 9 fails 1 check. In both cases the failing check is the pin. The behaviour row "at least 50 minutes to the versus cap" has no upper bound, so it passes at the old rates (78 min) and at any lower rate. | A later edit can quietly halve board wins and update the pins in one line. No behaviour row would object. This is acceptable for a pure Config change, so it is only Minor. | Optional: add an upper bound such as `minutesToCap <= 60`, or assert the board gamer's day-1 figure lies in a band around 49.5. |

Checked and found no issue:
- **Only wins changed.** In the diff of `src/shared/Config.luau:517-521`, `forfeitWin` and `draw` are untouched, SpellVolley still has no `draw`, and nothing else in `Config.Payouts` moved. Solo games, `VersusDailyCap` 60 (`Config.luau:533`), `DiminishingReturns`, `StartingTickets` and `Config.Products` (`TicketsSmall` / `TicketsMedium`, 100 / 300 tickets) are unchanged.
- **No inline numbers.** A grep of `src/` for the old or new values outside Config finds nothing. The How to Play pages read `pay.win` and `P.SpellVolley.win` from Config (`src/client/HowToPlay.luau:12,113`), so they update by themselves.
- **The payout path reads the new values.**
  - `StationService.luau:303` sets `base = cfg.forfeitWin or cfg.win`. `TicketService.payMatch` (`TicketService.luau:45`) then applies `PayoutRules.amount` (multiplier, then boost, then floor) and then `takeCapped` against `profile.versus` with `Config.Payouts.VersusDailyCap` (`:49`). Every grant goes through `DataService.addTickets` (`:52`).
  - At the new rates, half pay rounds down to 5 / 5 / 6 / 4. A boosted win (26 max) is still below the cap, so the cap still clamps.
  - The per-opponent multiplier still comes from `recordPair`, `PayoutRules.record` and `pairKey(gameType, opponent)` (`TicketService.luau:28-38`).
- **Collusion.** I ran a mutation in a scratch copy: removing the `takeCapped` line from `TicketService.luau:49` fails 8 checks in `tickets.scenario`. So the L2 cap scenario (`tests/scenarios/tickets.scenario.luau:126-147`) really proves the cap, and it is written in terms of the rate (`math.ceil(cap / base) + 2` opponents, last payout = what the cap leaves).
  - Sim: the always-winning colluder holds exactly 60 every day, and two friends who only play each other stay at or under 60 every day.
  - Uncapped, a pair rises from 126 to 186 a day. The cap holds the pair at 120 and a hub account at 60.
  - Note: `pairCapped` / `hubCapped` in `tests/lib/economy.luau:477-486` are `min(total, 2*cap)` and `cap`, so they are true by construction. The real proof is the L2 scenario and the per-day sim rows, which use `PayoutRules.takeCapped` (`economy.luau:306`).
- **tickets.scenario `clearVersusCap`** (lines 30-32, 84, 117, 121). The helper resets only the versus window, so the repeat-opponent and boost rows still measure the multiplier. It does not hide a cap regression, because the dedicated cap rows (126-164) are untouched and pass.
- **Fair-first.** `ENFORCE_FAIR_FIRST = true` (`economy.spec.luau:8`). The new player gets a first Basic spin at 13 min (target 14), and every first-spin target row passes (`:321-327`). Solo caps still total 90 (spec row plus the "arcade grinder 90.0" output).
- **Report numbers match the code.**
  - `economy-board-payouts.md` matches the spec output line for line: 48.0 / 13 min, 33.0 / 16, 43.5, 49.5 / 50 min, 60.0, 186 / 120 / 60.
  - Board-only play reaches the cap at 55 min (1.10 a minute). design.md says "about 55 (was about 78)" and the funnel says 54 / 80. The report explains the rounding gap. Consistent.

### Acceptance criteria (R-0047 row of the pack; this phase has no numbered AC of its own)

| Criterion | Status | Where |
|---|---|---|
| Board wins Checkers 10, Mancala 10, Four in a Row 13, Spell Volley 9 | met | `src/shared/Config.luau:518-521`; pinned at `economy.spec.luau:150-153` |
| Versus cap 60 unchanged | met | `Config.luau:533`; `economy.spec.luau` "the versus cap is still 60" |
| Draws, forfeits, solo caps, diminishing returns, Robux products unchanged | met | diff; spec rows in the R-0047 block |
| Own card, ships first, before P2 | met | commit e9ddbdf; pack status row 53 |
| AC9 collusion (pair 120, hub 60) still holds at the new rates | met (versus part) | `tickets.scenario.luau:126-164` (L2), `economy.spec.luau` colluder and friendPair rows |
| First Basic spin within 14 min (AC8, first-spin part) | met | `economy.spec.luau:321-327`, output "Basic 13min" |

**Missing or untestable criteria**
- R-0047 has no numbered AC or Test plan row of its own in the pack. The Test plan rows all belong to R-0048 (AC1 to AC20). The builder covered it through the economy and tickets rows. Add a one-line "R-0047 \| L1 + L2 \| `economy`, `tickets` \| this report \| done" row so the verifier has something to tick.
- AC8's wording, "earn exactly what they earn today", now means 43.5 and 49.5, not 38.5 and 34.5. The hand-off says so, but the AC text does not.

**Risk checks (Risk high)**
- **Value safety:** checked. The only change is base win amounts. The grant still goes through `DataService.addTickets`. Flooring and the cap clamp make overshoot impossible, and no failure or retry path changed.
- **Remote abuse:** none. No remote was added or changed.
- **Persistence:** none. `ProfileSchema` is untouched, and the `versus` and `pairs` records keep their shape.
- **Receipts and purchases:** none. Products and `ShopService` are untouched, so the policy gate is unaffected.

**Missing tests:** none required. The Minor above suggests one optional upper-bound row.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| economy.spec R-0047 block plus fair-first rows | L1 / Economy | yes | yes (333) |
| payout.spec | L1 | yes | yes (42) |
| tickets.scenario (versus cap, repeat opponent, boost) | L2 | yes | yes (585) |
| Mutation: rate revert / cap removed | ad hoc (scratch copy) | n/a | caught (1 / 1 / 8 failures) |

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| design.md pack-size line still at pre-R-0047 casual rate | reviewer does not edit | docs/cards/progression-without-a-wall.md | design.md:94 says ~1.6/2.3 and ~4.7/6.9 days, or is labelled pre-R-0047 |
| `"Casual (38.5)"` stale label | reviewer does not edit | same | label derived from `results.casual.perDay[2]` |
| R-0047 Test plan row missing in the pack | pack edit | same | row present |
| check.sh red from ClashLayout lint, formatting and iconweight.spec | other agents' files | n/a | `scripts/check.sh --summary` green |

Lessons applied: none of the quality-lesson rows touch a pure Config payout change (they cover art, UI, venue and NPC work). I applied the general "prove it, don't assume" rule by running mutations.
