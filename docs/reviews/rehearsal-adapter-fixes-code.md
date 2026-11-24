## Code review: rehearsal adapter fixes, e5bbffe cdf23be e71a7cb 059e919 (review)
Lane: Fix (test tooling) · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed the checks.

**Verdict** READY. No Blocker, no Major, 3 Minors.

**Checks** `lune run tests/run rehearsal-hall` 19 checks pass. `adapters` 661 pass. `rehearsal` 292 pass (3 spec files). I did not run the full `scripts/check.sh`. The commit hook ran it.

**Findings**
| Severity | file:line | Problem | Fix |
| --- | --- | --- | --- |
| Minor | tests/adapters/rehearsal.luau (boot, `hall_redressed` block) | The row uses the hard-coded `BASELINE_LAYOUT` ("redesign"). The spec uses `Config.Venue.Layout`. If the layout in Config changes, the two can differ. | Read the layout from Config in both places, or add one spec check that they are equal. |
| Minor | rehearsal.luau `hallProblems` | The check is O(expected x same-name parts). Many parts share a name, so a repeated name costs more. About 300 parts, so it is still milliseconds. | None needed. |
| Minor | rehearsal.luau `hallObserved` | `PrizeHall` (the wheel) is also scanned. Extra saved parts are ignored, so there is no false failure. A wheel part with a plan name could in theory answer a plan part. | None needed. |

**What I checked**
- **Stale or empty hall fails.** The spec covers a missing part, a moved part, a resized part and an empty place. An empty place reports every part as `missing`. A missing `Workspace.Venue` and a plan error both file `ok=false`. I did no extra mutation on a scratch copy, because the spec mutates its inputs and passes.
- **Boot time.** One `require` of the plan and one pass over about 300 parts. No rebuild. This is negligible against the 5 minute stretch.
- **False failures on a fresh build.**
  - `hallSize` in rehearsal.luau mirrors `buildPart` in src/server/PrizeHallDress.luau:115-133 for ball, cyl, cylx, cylz and box.
  - `Part.Position` is the CFrame centre, and the rotations are about the centre, so the position matches.
  - The part name is `spec.name`.
  - The `OffsetX` is applied to x only, as in `buildPart`.
  - The 0.05 tolerance is far above float32 noise (the spec tests 0.0004). A shift of 7 studs fails, as it should.
  - Open point: I could not see the engine run. One run of the `boot` phase on a fresh venue must show `hall_redressed` green. That is the verifier's check (needs Studio).
- **zone_grades (e5bbffe).** The count now comes from `Config.ArcadeLook.RoomTints`. The check needs `graded > 0`, so an empty table cannot pass.
- **Allowlist (e71a7cb).** One entry: plain match on the full message with the id 128534018977593, `kinds` Warning only. The spec shows that another id and an Error of the same text are not allowed. It is narrow. The reason text says what to do if the warning repeats.
- **Decision 059e919.** Only docs and quality-lessons rows changed. No code.

**Acceptance criteria** (from the brief)
| Criterion | Status |
| --- | --- |
| zone_grades room count from Config | met (rehearsal.luau, `graded`) |
| hall_redressed compares hall to PrizeHallPlan | met in code; needs Studio for the live run |
| allowlist narrow (one id, one message) | met (console-allowlist.json, adapters.spec) |
| decision recorded | met |

**Missing tests** None. Pure helpers are covered. The engine side `hallObserved` needs the Studio run.

**Test plan** No card pack (Fix lane). L1 `rehearsal-hall`, `adapters` and `rehearsal` exist and pass. L3 is the verifier's.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Live `hall_redressed` green on the saved hall | Needs the Studio engine | none | Rehearsal `boot` phase, row `hall_redressed` |

## Decisions (card 335, offline part, 2026-11-23, builder d-batch)

- Minor 1 (hall row layout against the spec): fixed. `tests/specs/rehearsal-hall.spec.luau` now builds its plan from `Rehearsal.baselineLayout` (the word the boot row uses). One check ties that word to `Config.Venue.Layout`, and one source check shows the boot row still builds from `BASELINE_LAYOUT`. `rehearsal-baseline.spec` already ties the two for the baseline test.
- Minors 2 and 3: no change, as the review says.
- Left for the engine (a verifier): the hall row on a place saved with another layout word.
