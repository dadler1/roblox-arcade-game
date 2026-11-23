## Code review: offline-ui-spec-minors (43ebc1d, 0ed5375, aa41f7a, d2c7db4, a0186c8, fd7a880, 8b1f432) (review)
Lane: Fix · Risk: low · Trends brief: current (review by 2026-12-31). No trend changed the checks.

**Verdict** - READY. No Blocker, no Major. Three Minors.

**Checks** - The seven commits touch only `tests/specs/*.spec.luau`, `docs/ui/ui-board-games-arcade-family.html` and `docs/cards/ui-art-and-content.md`. No `src/` or Config change. I ran `lune run tests/run <name>` for wheellayout, hudstepaside, arcadelayout, arcadescreens, gamekit and tablelayout. All pass with 0 failed (928, 121, 2896, 653, 133 and 1471 checks).

**Can each spec fail?**
- arcadelayout: the values are now literals (24, 30, 54, 117, 6, 18, 0.40). Config holds the same numbers today (`Config.luau:1350`, `:1354`). A retune in Config fails the spec. Config is no longer compared with itself.
- wheellayout: the check cuts the Count block from its Name to the close of the call. It fails on any `AutomaticSize` in that block. A guard check proves the block holds Size and Text lines, so a wrong cut fails loudly.
- hudstepaside: the tests run the real `Modal.luau` on a fake PlayerGui. The build report lists 6 mutations that all fail.
- I did not edit files to run my own mutations. I judged the two spot-checks by reading the code. The build report lists mutation proofs for the other specs.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | tests/specs/wheellayout.spec.luau (Count block) | The block ends at the first `\n\t})` after the Name. | A reformat that changes the indent makes the "block is found" check fail. It fails loudly, but the failure is a false alarm. | Accept, or match the end by pattern. |
| Minor | tests/specs/hudstepaside.spec.luau (source pins) | Main applier greps still read source text. | A rename in Main fails the spec without a real bug. The spec comment says Main's own assert is the real guard. | Accept. |
| Minor | tests/specs/tablelayout.spec.luau (Mancala banner) | The numbers 0.36 and 0.14 come from a source grep, not from a run. | A change to the `UDim2.fromScale` call style hides the numbers. The `t.equal` on `tonumber(nil)` then fails loudly. | Accept. |

**Acceptance criteria** - The fix cards have no pack. Each commit subject matches its diff. The pack text in 8b1f432 matches the built chip layout and records Daniel's answer of 2026-11-08.

**Missing or untestable criteria** - None found.

**Risk checks** - Not needed (Risk low, no remote, no data).

**Missing tests** - None. The diff only adds tests.

**Test plan** - Test-only cards. All six specs exist and pass.

**Outstanding items** - None.

STE note: the build report and this report use short active sentences. I did not run `scripts/ste-lint.py` on the build report.

## Decisions (card 332, 2026-11-23, builder d-batch)

- Minor 1 (wheellayout Count block end): fixed. The spec now finds the close of the call with a pattern that accepts any indent.
- Minor 2 (hudstepaside source pins): accepted. Main's own assert is the real guard, as the spec comment says.
- Minor 3 (tablelayout Mancala numbers from a source grep): accepted. A changed call style fails the spec loudly.
