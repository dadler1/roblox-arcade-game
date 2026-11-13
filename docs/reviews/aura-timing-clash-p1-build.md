# R-0043 P1 build report: Timing Clash rules (owner `aura-clash-p1`)

Pack: `docs/cards/aura-timing-clash.md`; spec: `docs/cards/aura-timing-clash-spec.md`. Phase P1 only: pure rules, Config, spec, design.md.

## Built
| File | What |
| --- | --- |
| `src/shared/ClashRules.luau` | Triangle-wave meter `position`, `off`/`offAt`, `crossingAt`, `halfPeriod`, `compensation`, `isPerfect`, `perfectShown`/`perfectShownLimit` (raw display compare, clamped to `PerkCap`, 0 while `PerksLive` is false), `canSpawnClone`, and a `Match` (`new`, `openRound`, `stop`, `closesAt`, `resolve`, `forfeit`) |
| `src/shared/Config.luau` | `Config.AuraClash` only (every key of the spec's Config table, plus `SetBonusCountsOnBattleCap`, `Perk.ScoresOutcome = false`, `Perk.DisplayCompare = "raw"`). `Enabled = false`, `PerksLive = false`. `EarlyCloseSeconds` reads `Config.MogCutscene.EarlyCloseSeconds` |
| `tests/specs/clashrules.spec.luau` | 11,475 checks, about 0.8 s |
| `docs/design.md` | The four approved edits (Loop line, no-pay-to-win sentence on the Mog / flex line, MG1 and cutscene lines, new Economy bullet "Aura set bonus") |

## Acceptance criteria covered by this spec
- **AC1** fully: rounds, `off` scoring, lower wins, exact tie and double miss replayed, `MaxRounds` 5 (draw level, leader wins on the cap), speeds 1.0 / 0.85 / 0.75 by decided rounds (a wash keeps the speed).
- **AC3, pure part**: stop time is `serverNow - clamp(ping/2, 0, 0.12)`; the only client input is the round number; extra trailing arguments (a forged time, position or score) change nothing. The handler half (`onPick` reads nothing else) is P2.
- **AC4, pure part**: `TooEarly` (not spent), `TooLate` (scores 100), `Already` (first stands), `NoRound` (wrong, replayed, non-integer, NaN, string, nil), `BadTime`, `NotPlayer`; missing scores 100; two missing is a wash. The remote-level cases and the throttle stay with `clash.scenario` (P2).
- **AC10**: 1,000-seed outfit fuzz (random hat/back/pet rarities, `PerksLive`/`PerkCap` varied up to 1.0): identical rounds and match result.
- **AC13, pure part**: 10,000 seeded matches, top skill (sd 26 ms) beats average (sd 55 ms) 81.1 percent (limit 70), 75.5 percent with 20 ms jitter on both players (the economy report's 73.0 had a different jitter model); equal skill 49.6 percent; average human Perfect rate 23.9 percent. The `ceil` guard: `isPerfect(4)` is false and `perfectShownLimit(1)` is 3.675, below 4. `perfectWiden` itself is `AuraRules`, P5.
- Not here: AC2 (`mogtimeline`), AC5 (`clashnpc`), AC11/E1/E2, AC12, AC14.

## Mutation check
Ten one-line bugs each made `clashrules` fail: `ceil` on the perfect window, early and late bounds shifted, duplicate guard removed, ties won by player B, `decided` not counted, `MaxRounds + 1`, unclamped ping, `off` truncated instead of rounded, wrong-round check removed.

## Spec findings (ambiguous or different from the text)
1. **`stop` signature.** The spec writes `ClashRules.stop(id, serverNow, comp)`, but its table has a `NoRound` case judged by the round number the client sends. Built as `match:stop(id, round, serverNow, comp)`; `round` is the only client value. P2's `onPick` should pass the remote's integer straight through.
2. **Speed index vs round number.** The spec says rounds 1, 2, 3+ use 1.0 / 0.85 / 0.75 and a wash replays "at the same speed index". Built so the speed follows the count of decided rounds (a wash after one decided round plays at 0.85), and `round` (washes included) is what the client sends. `MogTimeline` (P2) must take the speed from the result's `speedIndex`, not from the round number.
3. **Perk no-op (pack Conflict 1).** Built as the pack says: scoring is integer `off`; the perk affects only `perfectShown` (raw `|x|*100 < 3.5 * (1 + widen)`), and `widen` is ignored while `PerksLive` is false and clamped to `PerkCap`. The spec's table text (`off <= 3.15`) is the integer reading that does nothing; the pack's resolution is the one implemented.
4. **Spec section 7 line numbers** (108, 109, 112, 113) matched the file; line 108 is the Mog / flex line (the no-pay-to-win sentence), not line 82.
5. **Late stop** is rejected without being recorded, so a late stop does not count as "locked" for the early close. A late press after the window is only a missed round.
6. **Early close** is measured from the server receive time of the second accepted stop (`at`), not the compensated time.
7. Source files here are LF (git eol=lf), not CRLF as CLAUDE.md says.

## Unverified
- Server `Player:GetNetworkPing()` units (Studio check, spec section 2) and everything in P2 to P8.
- The first-centre-crossing human model is the economy report's assumption, not measured.
- `scripts/check.sh` result is whatever the commit hook reports.
