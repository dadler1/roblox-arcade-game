## Code review: R-0043 P1, commit 153b199 (review)
Lane: game-design · Risk: high overall, P1 is pure logic with no payout path (Sonnet review) · Trends brief: current (review by 2026-12-31); it changed nothing here beyond checking that cosmetics and perks cannot score.

**Verdict: READY.** 0 Blocker, 0 Major, 2 Minor.

**Checks:** `scripts/check.sh --summary`: 129582 checks, 0 failed, 139 spec files, all passed. `lune run tests/run clashrules`: 11475 checks, 0 failed.

**Server authority.** `Match:stop(id, round, serverNow, comp)` (ClashRules.luau:202) reads only the round number from the client. The time is the caller's server time. `comp` is re-clamped to 0..0.12 inside the rules (line 215) and NaN or inf is rejected (209). No position or score is accepted. Wrong round, wrong phase, non-number round, a duplicate (first stand, line 212), early (not spent) and late (scores 100) are all covered. P2 must pass `serverNow` from `os.clock` or `workspace:GetServerTimeNow()` and `comp` from `ClashRules.compensation(serverPing)`, never client values. This is an integration point, not a finding.

**Correctness against the spec.**
- Triangle wave: start at -1, centre at H/2, end at H, constant speed (ClashRules.luau:60-69).
- Speeds: 1.0 / 0.85 / 0.75, taken from `decided`, so a wash replays the same speed (167).
- Perfect: 3 or less (`isPerfect`, 99).
- Exact tie: wash, replayed (245-249).
- MaxRounds 5: the leader wins, level is a draw (260-269).
- Compensation: `min(0.12, ping/2)` (95).
- Forfeit: the other player wins at once, no round scored (295).

**Perk.** `perfectShown` and `perfectShownLimit` are used only for display. `resolve` uses `off` and `isPerfect(stop.off)` on the integer score, and `perfect[id]` never feeds the winner. Display compares raw `|x|*100 < (3+0.5)*(1+widen)`, so with widen 0 it matches exactly `off <= 3`. The widen is gated on `PerksLive` (false) and clamped to `PerkCap`.

**Config.** Everything is in `Config.AuraClash` (Config.luau diff), and `Enabled=false` leaves RPS untouched. Nothing is inline except the structural `1`/`2` in the wave maths. `EarlyCloseSeconds` and `Config.Mog.MaxClones` are reused. The file starts with `--!nonstrict` and uses tabs. The module is pure, requires only Config, and has no clock, random or `pairs` order.

**design.md.** The four edits match spec section 7 and Daniel's text:
- Loop line: Timing Clash, best of 3, ties replayed, at most 5 rounds.
- "A cosmetic may change how a stop is celebrated, never how it is scored" appended to the "Mog / flex" line.
- MG1 and cutscene lines: the Stop button replaces the pedestal picks, and "exact ties are replayed" replaces the seeded-draw tie-break.
- Set-bonus bullet: 25 percent, passive ledger, battle cap, Common and Rare only, no stacking, never on tournament placings or a forfeit.

**Spec quality.** The spec is meaningful. The wave is checked against hand-computed values (-1, 0, 1, +-0.5, 0.8) and a constant-speed sweep. The score and compensation tests use literal expected values, with NaN, inf, string and nil cases. I read the tie, clamp and wave assertions. Removing the compensation clamp (line 215) would fail the "5 s of compensation" test (line 293), and changing `<` to `<=` at lines 245/247 would fail the tie and wash tests. I did not mutate the source; I judged this by reading the assertions.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | tests/specs/clashrules.spec.luau:305-318 | The "forged extras" test passes extra arguments that Luau ignores by construction, so it proves little. | It can never fail. | Rename it to document the signature, or drop it. The real guard is the P2 remote spec. |
| Minor | tests/specs/clashrules.spec.luau (several) | Some expectations use `ClashRules.offAt` as their own oracle, which is circular. | A bug inside `offAt` would pass those rows. | The independent `position` and `off` rows cover it, so low risk. |

**Acceptance criteria.** AC1, AC3, AC4, AC10 and AC13 (the spec header's list) are met by rules and spec. The rest belong to later phases (P2 and after).

**Test plan.** The L1 rows exist and pass; I did not audit L2 and above (those are P2 and later).

**Outstanding items.** None for P1.
