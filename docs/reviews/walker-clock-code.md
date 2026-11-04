## Code review: walker-clock (review)
Lane: Standard + Venue · Risk: medium · Trends brief: current (review by 2026-12-31). No trend changed what I checked (no pets, perks, duels or analytics in this diff). Quality lessons applied: the private-battle rule (a walker made busy by a challenge must still be where it truly is, and the way home must not fail), nothing else touches art.

**Verdict** — fix first (0 Blocker, 2 Major, 4 Minor). The plan lifecycle in `RegularService.tick` holds up on the busy, held, challenge, hold, place and first-tick paths. The two Majors are a missing client hand-over on mid to near and no L2 test of the lifecycle.

**Checks** — `lune run tests/run walkclock`: PASS (1440 checks). `lune run tests/run regulars` (spec and scenario): PASS (539 checks). I did not run the whole `scripts/check.sh` or touch Studio, as asked. Type check, lint and format are unchecked by me.

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/client/CrowdGlide.luau:42,61-63 (design: card "How a walker rejoins", step 1) | The card says the client keeps gliding a promoted model until the replicated root is within 0.75 studs. The code stops drawing as soon as `WalkTier` is not `mid` or `far` (`entry.gliding = false`). | A mid walker is promoted to near. The server pivots it to `plan(now)`, unanchors it and clears `WalkPlan`. The client drew `plan(now)` this frame, but the replicated root is about one latency (60 to 100 ms, about 1 stud at speed 12) old, so the walker snaps back about 1 stud. That is over AC4's `speed x dt + 0.5`. The same applies to the end of a trip (`WalkPlan` cleared while the client clock is behind). | Keep a `releasing` state: while the tier is near and the replicated root is more than 0.75 studs from the last drawn point, keep drawing it and ease onto the replicated root. Check with `walker-clock-check` (AC4, needs Studio). |
| Major | tests/scenarios/regulars.scenario.luau (unchanged); card Test plan row AC3 | The plan promises an L2 test with a fake clock. None was added. No Lune test drives `tick` through `startPlan`, `endPlan`, `setTier` (near, mid, far), `planArrived`, challenge mid-trip, hold or place. `walkclock.spec` covers only the pure module and `RegularRules.tiers`. | The riskiest code (RegularService.luau:570-790, 905-1010) can regress with every Lune test green. | Add a scenario with the fake clock: a far walker's plan advances with nobody in the server, a tier change keeps the place continuous, a challenge on a mid walker starts at its plan place, hold/release leaves no plan and the walker walks again. |
| Minor | src/server/RegularService.luau:1071-1075 | `challenge` calls `endPlan` before the range, busy and policy checks. A failed challenge (too far, `startRegular` refuses) still drops the walker's plan. | Any player can fire `MogChallenge` (once per 3 to 4 s, `MogService.lua:1869`) at a distant walker. It is pivoted to its plan place, loses the plan, and restarts it next tick after a 0.5 s `PlanLead` pause. This is a harmless hitch, but a remote does state work on a walker it did not win. | Measure range with `placeOf(npc, clockNow())` and call `endPlan` only after `startRegular` returns ok (before `standStill`). |
| Minor | src/server/RegularService.luau:~790 (the `RegularRules.hold(w, now)` call before `update`), RegularRules.luau (`LegTimeoutSeconds`, the `snap` branches), Config `ActiveRange` | `RegularRules.hold` runs every tick, so `stuck` in `update` can never be true. The `snap` branches, `LegTimeoutSeconds` and `ActiveRange` are dead. | Misleading tunables and tests (the "stuck" paths in `regulars.spec` still pass on a path production never reaches). | Note it in the card, or delete them in a later cleanup card. Not worth blocking. |
| Minor | src/server/RegularRules.luau:~585-600 (`tiers`) | The pack's table says "near: at most `MaxNear` 8", and AC6 says "at most 8 near". Code caps near walkers that walk at 8 (`MaxWalking`) but lets standing walkers be near without a slot, up to 16 with mid. The spec locks this in ("a standing walker is near and uses no walking slot"). `regulars_tiers` checks only unanchored and animated counts, and the new `stats().tiers.near` is not asserted. | At a crowded cabinet row, `tiers.near` can read more than 8 without breaking the physics cap (standing near walkers are anchored). Cost is fine, wording is wrong. | Update AC6's wording to "at most 8 walking on physics", or add `MaxNear`. Record Daniel's pick. |
| Minor | src/client/CrowdGlide.luau:75-79 | The clock slew is 0.1 s per second. After a 0.5 s server-time step, the drawn plan is up to 5 s behind the server's. | The drawn walker is up to about 5 studs off what the server placed, then the server's placement replicates and the client overrides it each frame. Hard to see, but a client at high latency can see a walker a few studs off from its prompt (the prompt sits on the client-drawn root). | Acceptable; check with the client sampler in `walker-clock-check`. |

### Focus-area results
1. **Lifecycle.** First tick: `npc.tier == nil` goes through `setTier` (near-like with no plan anchors; mid or far anchors and clears `nextPlace`). Busy and held: `busy` includes `npc.held`; `setTier` moves a mid or far walker to its plan place (set before `endPlan`, so there is no double pivot), `endPlan` and `standStill` follow. After the mog, `holdUntil` builds a fresh wanderer at the nearest corner. Prompt `Enabled = not busy and not held` is kept (RegularService.luau:945-947). Plan restarts after an interrupted challenge: `update` returns `move` each tick while walking, so `startPlan(fresh=false)` resumes on the same leg from the place the plan put it, so no unchecked line. A yielded trip (cabinet taken) returns `idle`, so `endPlan` runs. Mid to near: pivot to `plan(now)`, attribute cleared, unanchored, `lastS` set from the clock. Near to mid: the plan has been rebased to the body every tick, so it is published as is. `planArrived` slack is 3 studs near and 0.001 mid or far; `marks` are remapped after dedupe, correct.
2. **Acceptance criteria** (AC1, AC4, AC6 time series, AC7 and AC8 rehearsal rows are all **needs Studio**; the Studio agents own them):
   - Every tier moves: met by design. `tiers` never returns nil. `distance == nil` gives far. Mid and far are placed from the plan.
   - MogPrompt busy/held rule: met (:945).
   - Six named regulars: tags and habits untouched. Signature emote, cheer and wave only at near, which is an intended pack decision.
   - Caps: 8 walking and 16 animated enforced by `tiers` and the spec. See the Minor on wording above.
   - No unchecked line: `WalkClock.build` always routes through the walker's own corner (WalkClock.luau:173-181); the `walkclock.spec` real-graph case counts bad legs as 0.
3. **Client/server clock.** Server `clockNow()` is `GetServerTimeNow` for the tick, `RegularRules.update` and `build`. No stray `os.clock` comparisons remain (only the pcall fallback). `encode` rounds to 0.01 so the client plan differs by less than 0.01. `decode` patterns accept `-0.00`; a speed of 0 or less is rejected. A model streamed in is `isNew` and placed at once.
4. **Authority, performance, leaks.** No new remote; `WalkPlan` and `WalkTier` are server-written (a client's local edit affects only itself). Per tick: one `project` (window 12) and one `MoveTo` per near walker; one `PivotTo` per mid walker; one per second per far walker; floor raycasts are cached by point (bounded by the number of corners and places, cleared in `devRestart`). `notes` is capped at 20 and Studio only. `dropPlan` sets the attribute only when a plan existed or `place()` is called; unchanged attribute writes do not replicate. The client cache is weak-keyed.
5. **Conventions.** `--!nonstrict` on both new modules; tunables in `AisleWalkPlan.Tuning` (as agreed in the card); comments say why.

**Acceptance criteria**
| Criterion | Status | Where |
| --- | --- | --- |
| 1 Always moving | needs Studio (design met) | RegularService.luau:948-1010, `tiers` |
| 2 Pure position | met | walkclock.spec (1440 checks) |
| 3 Mid-walk on arrival | met in the pure module; needs Studio for a client | WalkClock.at, CrowdGlide isNew |
| 4 No jump on rejoin | **not met by design** (first Major), needs Studio | CrowdGlide.luau:42-63 |
| 5 Walls | met for segments (spec); stall and teleport counts need Studio | WalkClock.build |
| 6 Caps and cost | caps met (standing near wording is a Minor); cost needs Studio | `tiers` |
| 7 Challenges | met in code for all tiers (see Minor on failed challenges); Studio rows needed | challenge :1056 |
| 8 Six named regulars | met in code; rehearsal rows need Studio | buildNpc, apply |

**Missing or untestable criteria** — no criterion covers the client-side hand-over for the end of a trip (`WalkPlan` cleared while the client clock lags). Also nothing says a walker challenged unsuccessfully keeps its trip. AC1's "both positions" needs the client sampler in Studio.

**Risk checks** — Risk is medium (no save data, no economy, no new remote). I checked remote abuse (only the existing rate-limited `MogChallenge`), authority (attributes are server-written) and the interaction with `MogService`, `TournamentService` (`hold`, `place`) and `AuraRooms` stand-ins (busy branch unchanged). No Risk-high checks apply.

**Missing tests** — plan lifecycle in `RegularService` (second Major); the client `CrowdGlide.step` is not Lune-tested (it needs `game.ReplicatedStorage`; could be tested by moving the ease into `WalkClock`).

**Test plan**
| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| AC2 pure position | L1 `walkclock` | yes | yes |
| AC3 mid-walk (pure) | L1 `walkclock` | yes | yes |
| AC3 mid-walk (service) | L2 `regulars.scenario` | no (unchanged) | n/a |
| AC5 wall legs | L1 `walkclock` real graph + `regulars.spec` | yes | yes |
| AC1/AC4 always moving, no jump | L3/L4 `walker-clock-check.luau` | script present, not run | not run |
| AC5/AC6 10-minute route | L3 | row `regulars_far_moves` added | not run |
| AC7/AC8 | L3 rehearsal `regulars_*` | yes | not run |
