## Code review: R-0043 P3, commit 5a6d216 (review)
Lane: build · Risk: normal (no DataService/Shop/receipt/ProfileSchema/remote touched; no ledger or cap code touched) · Trends brief: current (review by 2026-12-31); no trend changed the checks.
Quality lessons: none touch this diff (no visuals).

**Verdict: READY** (0 Blocker, 0 Major, 2 Minor).

**Checks:** `scripts/check.sh --summary`: 134956 checks, 0 failed, 141 spec files; all checks passed.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | src/server/RegularRules.luau (clashRng) | Seed packs as `seed*100000 + ...`; the tournament passes `self.seed*31 + ...`. Exact only below 2^53. | A tournament seed above about 2.9e9 would lose low bits and two rounds could share a stream. Today seeds are well below that, so nothing fails. | Run the match seed through `SeedMix` before packing, or assert the range in the spec. |
| Minor | tests/specs/clashnpc.spec.luau (AC5 case) | `stopPlan` has no player parameter, so "plan unchanged across five human behaviours" cannot fail at L1. | None today. The real check is the L2 scenario (same stop whether the human stopped or idled). | Keep the scenario as the AC5 evidence; say so in the pack row. |

**Review points**
- Same stop path: `scheduleNpcStop` (MogService ~1351) calls `commitStop` -> `ClashRules:stop(part.id, round, stopAt, 0)`. Round, phase, window, duplicate and first-stop-stands checks apply. The delay callback re-checks ended, cancelled, same clash, same round and phase "sweep". A miss never stops, so a human who stops wins that round and pays normally. No payout or ticket code touched.
- Determinism and exploitability: the plan is a pure function of level, halfPeriod, bias and `clashRng(seed, round, id)`. The match seed is `Random.new():NextInteger` per `runNpc`, so a rematch gets a new seed (the rematch path calls `runNpc` again). The plan is drawn at round open, before any human input, and is never sent to a client. The human sees only their own lamp. Not predictable.
- Ace: `_closeSignup` drops Ace from `free` before `fillSeats`, and `fillSeats` can never return one. Carl stays a regular a player can challenge in a private ring. The spec only bars Ace from bracket seats, and I found no other exclusion in it.
- Simulate: calls `simulate(m.a.regular, m.b.regular, ...)` with the regular def, so `level` and `bias` are read correctly. It uses the same `stopPlan` and `ClashRules` with comp 0. Spot check, Regular vs Sharp: `clashnpc.spec` 374-383 asserts Sharp is favoured; the human-vs-level bands (71.5/50.2/32.1/17.7) match the economy report within 3 points.
- Anti-farming (`review-policy-aura.md`): untouched. No cap, take or ledger edits.
- Flag off: `simulate`, `_closeSignup` and `fillSeats` are gated on `Config.AuraClash.Enabled == true`; `runNpc` only changes inside `if m.clash`. The RPS path, `choose`, `habit`, `signatureOn` and `tell` are unchanged. `Enabled` is still false.
- Economy extra case (top 26 ms + 20 ms jitter on the top player only vs average 55 ms): present at clashnpc.spec ~284-292, asserts >= 70. It fails if skill stops dominating (measured 72.5).
- Conventions: `--!nonstrict` kept; tunables are in Config (no new keys); the spec is not a tautology (rates are measured against Config over 10,000 to 20,000 draws).

**Acceptance criteria:** AC5 (NPC no peeking): met at L1 (weak, see Minor) and by the L2 scenario. AC7 (no Ace in brackets, fill table): met by `tournament.spec` (40 seeds for each of 1, 2 and 3 humans) and `clashnpc.spec`. The `studio-rehearsal` rows need Studio.

**Missing or untestable:** real `task.delay` wake-up timing for `scheduleNpcStop` is tested only on the virtual clock. The stop time passed to the rules is the planned one, so scoring is unaffected. A late wake-up only delays the lamp and early-close slightly.

**Test plan:** the L1 and L2 rows exist and pass (check.sh green).

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Tutorial and HowToPlay still read `tell`, not `clashTell` | Out of P3 files; the flag is off | docs/cards/aura-timing-clash.md | P7 flag flip: point readers at `clashTell` |
| NPC stop wake-up timing | Needs the real scheduler | same | L3/L4 Studio rehearsal in P7 |
