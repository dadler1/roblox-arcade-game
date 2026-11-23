## Code review: 25cc5b1 offline-aura-economy-minors (review)
Lane: economy, tests and docs · Risk: medium · Trends brief: current (review by 2026-12-31). No trend changed the checks.

**Verdict** — READY. No Blocker, no Major.

**Checks**
- No `src/` or Config file in the commit (6 files: 3 specs, `docs/design.md`, the pack, the build report).
- `lune run tests/run clashrules`: pass (11475 checks). `economy`: pass (412 checks). `clashnpc`: pass (4307 checks).
- Mutations on a scratch copy (the tree was not edited):
  - Add a 5th parameter to `Match:stop`: the signature test fails (1 failed).
  - Double the compensation clamp: the hand-worked oracle (36 points off) fails (1 failed).
- Economy numbers: `docs/design.md:96` says 43.5 a day (64.2 with quests and gift). 300/64.2 = 4.7, 300/43.5 = 6.9, 100/64.2 = 1.6, 100/43.5 = 2.3. These match. `economy.spec.luau:274` pins 43.5. Payouts 10, 10, 13, 9 match `Config.lua` (Checkers, Mancala, FourInRow, SpellVolley) and `docs/design.md:87`. The new test bounds the minutes to the versus cap at 55 (measured), at most 60.

**Findings (Minor)**
| Severity | file:line | Problem | Fix |
| --- | --- | --- | --- |
| Minor | tests/specs/clashrules.spec.luau (top-only jitter test) | The "within 4 points of 72.9" check is a measured pin, not a design rule. A later legitimate rules change must edit it. | Accept; the comment says so. |
| Minor | tests/specs/clashnpc.spec.luau (AC5 L1 part) | `debug.info(..., "a")` arity checks fail only if a parameter is added. A changed body that reads a global is not caught. | Accept; the label says "weak" and names the L2 case. |
| Minor | tests/specs/economy.spec.luau | The 60-minute bound was not mutation-tested. It is plain arithmetic: the old rate gives about 78. | None. |

**Acceptance criteria** — The task list is met: fixes for R-0043 P1 and P3 test minors, and R-0047 follow-ups. All are met as shown above.

**Missing tests** — None.

**Test plan** — The commit changes tests only. The listed specs exist and pass.

**Outstanding items** — None.

## Decisions (card 334, 2026-11-23, builder d-batch)

- Minor 1 (clashrules 72.9 pin): accepted. The comment in the spec says it is a measured pin.
- Minor 2 (clashnpc arity check): accepted. The label says "weak" and names the L2 case that covers the rest.
- Minor 3 (economy 60-minute bound): no change. It is plain arithmetic.
