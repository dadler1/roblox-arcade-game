## Economy report: R-0048 P2, the shared daily arcade pool (commit baf9c84, with the review fix b69ccc1)

Date 2026-11-15. Analyst: economy-analyst. Pack: `docs/cards/progression-without-a-wall.md` (AC6 to AC11, Lane Economy + UI, Risk high). Pre-build model: `docs/reviews/progression-without-a-wall-economy.md`. Code review already filed: `docs/reviews/progression-p2-code.md`.

Trends brief: last run 2026-11-01, review again by 2026-12-31. It has not expired. Two of its lines changed what I checked:
- "Count return days over 28 days". I confirmed that `Window = "day"` is the only mode. The arcade still pays on 7 days a week. Week mode would have paid on 3 days a week (pre-build finding 3).
- "A 10-minute day is the lower bound of a satisfied visit". I added a 10-minute casual profile. It earns 26.0 a day before and after.

Quality lessons applied: "Ask for approvals in the chat" (2026-11-02). The two owner decisions below are written as options with a recommendation for the main session to put to Daniel. I did not decide them. The 2026-11-01 visual-bar row does not apply: this review covers no art or UI.

How the numbers were made:
- `lune run tests/run economy` on HEAD (407 checks pass).
- The same command on a scratch export of `baf9c84^` (333 checks pass).
- Three scratch Lune probes in the session scratchpad, outside the repo. They load the real `PayoutRules`, `Config` and `tests/lib/economy.luau`, and cover: rounding, minutes to fill the pool, a 200,000-play fuzz, clock skew, damaged records, mixed-version servers, and extra profiles.

Nothing in `src/` or `tests/` was edited.

**Verdict**:
- **Meets the fair-first targets: yes.** Casual and board-gamer income is unchanged. Every newcomer target still passes, and the solo-hint newcomer is faster.
- **Safe against farming: yes for a single build.**
  - On one build version with a sane clock, no account can earn more than 90 in a UTC day or 630 in 7 UTC days. A 60-day fuzz confirms it: worst day 90, worst 7 UTC days 630.
  - **No while two builds run at the same time.** This covers a rolling update without "Migrate to latest update", and a rollback. In that window an account can still take **180 a day** (Major 1). The b69ccc1 mirror fix closes only one of the three paths.
- **Ship condition:** publish P2 with "Migrate to latest update" (or shut down all servers), and add the reconcile guard in Major 1.

| Profile | tickets/day before → after (7-day sim, day 2) | Basic / Epic / Super Epic reached (play min) before → after |
|---|---|---|
| Casual, 20 min, mixed | 43.5 → 43.5 | 27 / 46 / 111 → same |
| Casual 20 min, quests + gift | 43.5 → 43.5 | 18 / 33 / 69 → same |
| Casual, 10 min (trend lower bound) | 26.0 → 26.0 | 22 / 36 / - → same |
| Board gamer, 45 min | 49.5 → 49.5 | 50 / 94 / 229 → same |
| New player, first session (mixed) | 48.0 → 48.0 (steady 48.2 → 49.2) | 13 / 30 / 87 → 13 / 30 / 83 |
| New player 0.6x skill | 33.0 → 33.0 | 16 / 40 / 118 → same |
| New player, solo-hint path | 80.0 → 90.0 (steady 78.7 → 90.0) | 6 / 19 / 51 → 6 / 15 / 46 |
| Regular, 45 min (4 cabinets, 4 social) | 105.5 → 110.5 | 21 / 44 / 108 → 21 / 43 / 102 |
| Heavy, all games, 120 min | 140.0 → 150.0 | 21 / 44 / 167 → 21 / 43 / 163 |
| Arcade grinder, solo, 120 min | 90.0 → 90.0 | 10 / 120 / 253 → 9 / 120 / 251 |
| Grinder with the 2x boost | 90.0 → 90.0 | 4 / 120 / 246 → 4 / 120 / 244 |
| Grinder with quests + gift | 90.0 → 90.0 | 9 / 38 / 244 → 9 / 18 / 244 |
| Basket Toss only, 60 min | 20.0 → 90.0 (week 140 → 630) | 121 / 242 / - → 7 / 61 / 130 |
| Snake only, 60 min | 20.0 → 90.0 | 124 / 248 / - → 28 / 64 / 160 |
| Racers practice only, 60 min | 10.0 → 31.0 | 255 / - / - → 95 / 190 / - |
| Colluding pair (one account) | 60 → 60; pair 120 → 120 | unchanged |
| Hub account | 60 → 60 | unchanged |
| Scripted farm, 24 h | 90 → 90 (630 a week) | - |
| Scripted farm across two builds (Major 1) | 90 → **180** | - |

### Findings (ranked)

**Blocker**: none.

**Major 1: two builds at once still pay a second pool. The b69ccc1 mirror closes only the rotating new-then-old path.** Files: `src/server/TicketService.luau:105-110`, `src/server/ProfileSchema.luau:202-205`, `src/server/PayoutRules.luau:136`.

Old servers keep `arcadePool` as an extra (`ProfileSchema.extras`) and pay from the legacy per-game records. New servers read the legacy records only when `arcadePool` is missing. Results of a scratch probe that uses the real mirror code:

| Path (one UTC day, both builds live) | Paid |
|---|---|
| Rotating player: new, then old, then new | 90 + 7 + 0 = **97** (the mirror works) |
| Basket Toss specialist: new, then old, then new | 90 + **70** + 0 = **160**. The mirror marks only that game's share (20), so the old server pays the other 20 + 20 + 20 + 10 |
| Visit a new server once without playing, then old, then new | 0 + 90 + 90 = **180**. The saved pool exists, so the old server's pay is never folded into it |
| Old servers outlive a UTC midnight: day D+1 old first, then new | 90 + 90 = **180** |

- **Bound:** at most +90 per account per UTC day, for as long as old servers live. A hangout's old servers can live for days unless they are shut down. Anyone can reach one by joining a friend.
- **Fix, release step:** publish P2 with "Migrate to latest update", and roll back only with a full shutdown. The launch checklist already lists this step for save-format changes (`docs/launch-checklist.md:256`). P2 did not bump `VERSION`, so the trigger may be missed. Write it into the pack hand-off.
- **Code defence:** in `reconcile`, when the saved pool is today's, set `earned = max(earned, sum of legacy earned whose window t falls in today's UTC day)`. Mirror windows that start today never exceed the pool, so this costs a new-build player nothing. It closes rows 3 and 4. To close row 2 as well, spread pay beyond the game's share over the other legacy records, up to their caps.

**Minor 1: the floor of 1 pays full rate for 1-unit plays past the share. Snake is the only game where this speeds up the day's 90.** File: `src/server/PayoutRules.luau:165`.

Post-share pay by wanted amount w:

| w | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 13 |
|---|---|---|---|---|---|---|---|---|
| pays | 1 (**100%**) | 1 (50%) | 1 (33%) | 2 (50%) | 2 (40%) | 3 (50%) | 3 (43%) | 6 (46%) |

Honest plays get 46 to 50%, and boosted plays (always even) get exactly 50%. Minutes to fill 90 from one game:

| Game and play | Minutes to fill 90 |
|---|---|
| Snake, average run (12 fruit, 2 min) | **54.0** (24 taper events) |
| Snake, deliberate 2-fruit deaths at 15 s each | **22.5** (0 taper events) |
| Snake, deliberate 2-fruit deaths at 30 s each | 45.0 |
| Snake, 4-fruit runs | 32.0 |
| Basket Toss, average | 14.0 |
| Snack Drop, average | 25.0 |
| Racers practice (1 per finish, about 113 s) | 169.5. The taper is a no-op here |

- **Snack Drop (55 s) and Basket Toss (45 s)** have fixed-length rounds, so a short play is impossible. A low score only pays less.
- **Run and Escape:** a 1-ticket run still carries the 25 s overhead from `ASSUMPTIONS`, so it is no faster than an honest run.
- **Racers practice:** 1 ticket per finish means the 10-ticket share does nothing. Practice is still the slowest source (0.53 a minute). It goes from 10 a day to 31 in 60 minutes of play, and can reach 90 only in about 170 minutes.
- **Verdict on acceptability:** acceptable for practice, Snack Drop, Basket Toss and Run and Escape. For Snake, it rewards dying early (2.4x the honest pace to the same 90). The ceiling holds, so this is not a farm.
- **Fix: owner decision.** Keep it and measure (recommended), or carry the half-ticket remainder per game in `arcadePool.games`. Carrying would break "never 0" for alternate 1-unit plays, which is why this is Daniel's call.

**Minor 2: a day mismatch in either direction resets the pool.** File: `src/server/PayoutRules.luau:155` (`rec.day ~= today`).

- A save dated a day ahead, written by a server whose clock is fast, gets a fresh pool on a server with the true clock. The scratch probe showed 360 within about 10 minutes of UTC midnight, against 180 without skew. This needs clock skew larger than the time a session takes to hand over to another server (several seconds), so it is rare.
- A far-future day from a damaged save also resets, which is correct (AC11).
- **Fix:** when `rec.day == today + 1`, treat the record as today's (use its `earned`). Reset only for older days, or for days 2 or more ahead.

**Minor 3: the update-day seed can withhold up to one day's 90.** File: `src/server/PayoutRules.luau:136`.

- `seedPool` counts legacy windows opened in the last 24 hours, and the pool runs until the next UTC midnight.
- Example: windows opened yesterday at 00:30, loaded today at 00:20. The seed is 90, so nothing pays until tomorrow's midnight. The old rules would have refreshed at 00:30.
- This is a one-time cost, only for heavy players. It is the conservative side of the trade the owner chose ("no double day").
- **Fix:** none needed. Optionally count only windows opened since 00:00 UTC yesterday, and accept a double-dip of at most one window.

**Minor 4: analytics changes.** Files: `src/server/AnalyticsEvents.luau:75` and `src/server/TicketService.luau` (the `taper` and `pool` events).

- `PayoutLimited` lost the `dailyCap` value. Its successor is `pool`, plus part of `taper`, so any dashboard on `dailyCap` breaks on the update day. Note the switch date on the dashboard.
- `taper` is new and fires on almost every post-share play (13 to 24 events a day for a specialist). That volume is trivial.
- The 1-unit overpay in Minor 1 fires nothing (`taperLost = 0`), so Minor 1 cannot be seen in `PayoutLimited`.
- No event records the minute a player spends the pool (the pre-build "wall minute": 21 for a grinder).
- The source reason (`AnalyticsEvents.play(gameKey)`) is unchanged, so source totals stay continuous.
- **Fix:** add a `floor` value to `PayoutLimited` (or log it from `MatchScore`), and a one-time-per-day `ArcadePoolDone` funnel step carrying the minute of play.

**Minor 5: Fizz Float's share of 20 is already in `Config`.** File: `src/shared/Config.luau:543-546`.

- When Fizz Float ships, the shares add to 110 against a pool of 90. A rotating player then gets slightly more full-rate pay before the ceiling. The ceiling does not move.
- **Fix:** none. Re-run this report when Fizz Float ships (P4).

### Checks asked for

1. **Can anyone earn more than 90 in a UTC day, or 630 in 7 UTC days?**
   - On one build, no. The fuzz shows worst UTC day 90, worst 7 UTC days 630, worst rolling 24 h 150 and rolling 168 h 692. The theoretical maximum is 180 and 720 across midnight. That is the same property as the old rolling windows (about 715 per 168 h).
   - The boost applies before the taper: it doubles the pace, not the ceiling.
   - A play that straddles the share splits exactly. A play that straddles the pool is cut at the room left.
   - Damaged records start fresh, and a future-dated record resets (Minor 2).
   - Players cannot write the save.
   - Two builds at once: up to 180 (Major 1).
2. **Pays more or less than before?**
   - Casual and board gamer: exactly the same (AC8 met).
   - More: single-game fans (20 to 90), solo-hint newcomer (+10), regular (+5), heavy all-games (+10), practice-only (+21). None exceeds the old daily maximum of 150 (90 solo + 60 versus) or 1,050 a week.
   - Less: only the one-time seed case (Minor 3).
3. **The double-dip on the update day.** The seed prevents it on a single build. The opposite case, over-restriction, is at most one day (Minor 3). Across builds, see Major 1.
4. **Rounding:** see Minor 1.
5. **Versus:** unchanged. The versus code path was not touched. Simulator ceilings: pair 120, hub 60, uncapped pair 186.
6. **Analytics:** see Minor 4.

### Recommended Config changes
None. `Daily = 90`, `TaperRate = 0.5` and the shares reproduce the pre-build model: solo-hint newcomer 90 a day, Epic spin at 15 min, casual and board unchanged. `ENFORCE_FAIR_FIRST` is already `true` in `tests/specs/economy.spec.luau:8`. Leave it on.

**Owner decisions for the main session to put to Daniel:**
- (a) **1-unit floor.** Keep and measure (recommended), or carry the half-ticket remainder.
- (b) **Release step.** "Migrate to latest update" for P2 is required, not optional.

### Ethics check
| Line | Result |
|---|---|
| No loss-framed pressure | **Pass.** "Half rate for X today." and "Today's play tickets are done." are informative. There is no countdown, and the pool renews without loss. |
| No grinding to exhaustion | **Pass.** The 90 ceiling is unchanged, and a clear "done for today" moment now exists. The Snake early-death pattern (Minor 1) is a mild grind incentive inside the ceiling. Watch it. |
| Purchases separate from play | **Pass.** Nothing was added. |
| No pay-to-win | **Pass.** The boost reaches 90 faster (Snake 54 to 28 min) but not further. |
| Paid random items | **Pass.** Unchanged. |
| Positive social pressure | **Pass.** No social messaging was added. |
| Works for a 9-year-old with no Robux | **Pass.** A child who loves one cabinet now earns 90 a day instead of 20. |

### Assumptions this rests on, and how to measure them
- **Average scores and run lengths** (Snake 12 fruit in 2 min, Basket Toss 40 points a minute, Snack Drop 400 in 1.25 min, practice run about 113 s). The AC8 "unchanged" rows depend on these: a casual who plays Basket Toss twice in 20 min with 60+ points would start to taper. Measure with `MatchScore` per game and the time between `MatchFinished` events.
- **The Snake early-death pace (15 to 30 s per 2-fruit run)** is a guess. Measure the share of post-share Snake runs with fruit 3 or fewer from `MatchScore`. If it is above 20%, choose the carry fix.
- **Server clock skew at midnight** (Minor 2) cannot be measured from inside the game. Treat it as rare.
- **How long old servers live after a publish** (Major 1). Measure with a server-start event carrying the build version, counted per hour after each publish.
