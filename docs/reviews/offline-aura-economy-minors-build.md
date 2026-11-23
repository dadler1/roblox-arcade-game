# Build report: offline-aura, test and doc minors for R-0043 and R-0047

Owner: `offline-aura`. Date: 2026-11-23. Result: I fixed all four items in one commit. No `src/` file and no Config value changed.

## Economy note
No number in a spec changed. I added one row: `economy.spec` now requires at most 60 minutes to the versus cap. The measured value is 55 minutes.

## Item 1: R-0043 P1 test minors (`tests/specs/clashrules.spec.luau`)
- **Forged extras test.** The old test passed extra arguments that Luau ignores, so it cannot fail. The test now reads `debug.info(match.stop, "a")`. It requires five parameters (self, id, round, serverNow, comp) and no varargs. A new client-supplied parameter makes it fail.
- **Circular oracle.** Three rows used `ClashRules.offAt` as the expected value. They now use hand-worked literals:
  - 0.68 s at round 1 speed is 36 points off.
  - 0.8 s is 60 points off.
  - 0.9 s is 80 points off.
- **Top-only jitter.** A new test adds 20 ms of jitter to the top player only. It requires at least 70 percent, and a value within 4 points of the measured 72.9. `simulate` has a new optional `jitterB` argument. The existing both-players test stays as it was.

## Item 2: R-0043 P3 test minor (`tests/specs/clashnpc.spec.luau`)
- The AC5 L1 test cannot fail, because `stopPlan` has no player parameter. The test is now labelled "L1 part, weak". Its comment names `clash.scenario` as the real evidence.
- Two new arity checks can fail: `stopPlan` has four parameters and `clashRng` has three. A new human input parameter breaks them.
- The pack row for AC5 in `docs/cards/aura-timing-clash.md` now reads "L1 (weak) + L2" and names the scenario case.
- No server code and no tutorial changed.

## Item 3: R-0047 follow-ups
- **(a) `docs/design.md`.** The pack-size line now says 4.7 and 6.9 days for 300 tickets, and 1.6 and 2.3 days for 100 tickets. It states the rates (43.5 a day, 64.2 with quests and the gift). It keeps the old figures as pre-R-0047 history.
- **(b) `economy.spec` label.** Already fixed before this commit. The label reads `("Casual (%.1f)"):format(results.casual.perDay[2])`. The output shows "Casual (43.5)". I did not change it.
- **(c) Upper bound.** New row: the board-only minutes to the versus cap must be at most 60. The old rates give about 78 minutes, so a rate drop now fails a behaviour row.

## Item 4: design.md payout wording
The sentence on board wins (line 87) says Checkers 10, Mancala 10, Four in a Row 13 and Bagel Tennis 9. These match `Config.Payouts` (Checkers 10, Mancala 10, FourInRow 13, SpellVolley 9). I did not change it.

## Files and scope
- `tests/specs/clashnpc.spec.luau` was not on the allowed list. Item 2 needs it, because the weak AC5 test lives there. I edited only that test.
- The clash scenario under `tests/scenarios/` needed no change.

## Checks
- `lune run tests/run clash`: 17185 checks, 0 failed.
- `lune run tests/run economy`: 412 checks, 0 failed.
- The commit hook runs `scripts/check.sh` on the whole tree.

## Not done
Nothing. The other review items (R-0043 P3 seed packing, the P3 tutorial pointer, the R-0047 pack Test plan row) are outside this task.
