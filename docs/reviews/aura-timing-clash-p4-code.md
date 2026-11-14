## Code review: 5248a9b R-0043 P4 ClashShowcase and sweep drift shot (review)
Lane: build, data only · Risk: normal · Trends brief: current (review by 2026-12-31); its emitter/pet guidance does not apply, the diff builds no effect

**Verdict: READY** (0 Blocker, 0 Major, 2 Minor)

**Checks.** `lune run tests/run clashshowcase` PASS (402 checks); `lune run tests/run mogshots` PASS (2384 checks). Full `scripts/check.sh` not run, as briefed.

**Scope.** The diff touches only `src/shared/ClashShowcase.luau` (new), `Config.luau` (+8), `MogShots.luau` (+48), the new spec and docs. No client or server script changed. Nothing reads the table yet, so there is no fairness, payout or remote surface.

**Verified**
- Beats come from existing tunables (`Config.AuraClash.Showcase` -> `CloseUpSeconds` 1.4, `Mog.MoveSeconds` 1.5, `WinnerSeconds` 2.5); `Config.luau:1529-1531` sits after those blocks, so load order is fine. `build()` clamps `at` and `seconds` into the beat (`ClashShowcase.luau:112-114`), so overrides can't run long. The Legendary hat (0.6 + 0.8 = 1.4) ends exactly at its beat.
- Every kind x rarity is in TABLE for its beats; an unknown kind or rarity gets `DEFAULT`; a known kind off its beat returns nil.
- `effectFor` returns nil for "sweep" before the `ById` lookup (`ClashShowcase.luau:121-123`), so no override can play in the sweep. The `ById` seam is empty, takes `ById[id][beat]`, and the spec covers an override, a clamp and an override attempted in the sweep.
- Sweep shot: a crane (height only, 1.6 studs, FOV fixed). It is built for casual, singles and portrait, and is deliberately not in `CasualBeats`. `sweepShot` gives Off nil, Calm the still, Full the drift. The existing mogshots loops iterate every shot in every set, so the 16:9 pair-fit rule (`mogshots.spec.luau:~228`), turn-rate, FOV and calm checks cover the sweep. The new spec adds a 750x381 meter-strip edge check.
- Tests can fail: they assert on specific ids, counts, layer growth, clamps and the sweep.

| Severity | file:line | Problem | Scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/shared/ClashShowcase.luau:104-110 | An override `Spec` with an empty `layers` makes `effect = nil` (`s.layers[#s.layers]`). | R-0046 adds `ById[x] = { entrance = { layers = {} } }`, and a client reading `entry.effect` errors. | Treat empty `layers` as no entry (fall through to the table), or assert in the spec that every `ById` entry has at least one layer. |
| Minor | tests/specs/mogshots.spec.luau | The brief lists mogshots.spec, but it is unchanged. The sweep is covered by its generic loops and by clashshowcase.spec. | None today. | Optional: one line in mogshots.spec asserting that `sweep` exists in each set. |

**Acceptance (P4 / AC9, as briefed).** Effects fit the fixed beats: met. Nothing in the sweep: met. `ById` seam and safe defaults: met. Avatars in frame in the sweep: met (existing fit rule plus the edge check). Tunables in Config: met. Tests can fail: met. Studio feel (drift smoothness, effect look) needs Studio; no effect is built yet.

**Missing or untestable.** Nothing consumes `effectFor` yet. Wiring the client, and checking per-effect cost and emitter caps (trend guidance), belong to the next phase.

**Test plan.** Not re-audited (scope limited to the two named specs). Both pass.

**Outstanding items.** None.
