## Code review: 14de6d7, 5a1856d, 208e87f, 275e146 (review)
Lane: Fix/tooling · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed the checks.

**Verdict: READY** (0 Blocker, 0 Major, 3 Minor).

**Checks** - `lune run tests/run`: 221815 checks, 0 failed, 173 spec files, suite 18.9 s (limit 90 s). `scripts/check.sh --summary`: all checks passed, 26 s in total, so the planted-defect step adds about 7 s. It ran on Windows Git Bash here (node and Chrome found, PASS, no `check-*` folder left in `scripts/mockjudge/out`, which is git-ignored).

Priority: check.sh planted-defect step
- Hang: each audit is a `spawnSync` with a 180 s timeout (`plant.mjs:74`). `run.mjs` also has CDP timeouts. Worst case is 2 audits x 2 tries, so a few minutes, not an endless hang.
- Windows: uses `$$`, `command -v node`, and `taskkill /T /F` on win32 (`run.mjs:671`). It ran here.
- Fails on a miss: `--quick` exits 1 when the good page fails, the all-defects page does not exit 1, or any planted defect is not named (`plant.mjs:145-150`). check.sh sets `failed=1` for exit 1. Exit 2 (no Chrome or Node under 22) skips. I did not edit files, so I did not run a live plant test. The logic reads correctly.
- Cleanup: the out folder is removed after each run, also after the retry.

sync-to-head.py: `ls-tree -r -z` split on NUL, decoded as UTF-8 (`sync-to-head.py:97`). Spaces stay in one path. The selftest adds `src/shared/Odd Name.luau` and asserts it. Trailing empty element is dropped by the `.luau` filter. Fine.

New specs can fail: crowdmix has negative cases (90/10 crowd, a lone value, an empty crowd, and a pin that fails when a crowd becomes measured). tooltips.spec is 131 lines. I did not mutate it.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | scripts/check.sh:62-80 | A retry after a real defect miss runs the audit twice. Worst-case wait is about 12 min if Chrome stalls on both tries. | A frozen Chrome blocks every commit hook for minutes. | Lower the `spawnSync` timeout for `--quick` (for example 60 s). |
| Minor | scripts/check.sh:80 | "Skipped" is a silent pass. Missing Chrome on one machine hides a missed defect there. | A defect regression lands from a machine without Chrome. | Fine for now. Print the skip reason in `--summary` too. |
| Minor | scripts/po/closeout-drafts.py:33 | The `(daniel)` end-of-line cue matches any item ending in "(Daniel)", also an item Daniel only reviews. | A builder item is tagged human-only. | The PO confirms each draft, as the comment says. No change needed. |

**Acceptance criteria** - no card pack given. Commit subjects match their diffs.

**Missing tests** - none. Tooling selftests cover the new cases.

**Test plan** - not applicable (no pack). L0 and L1 pass as above.

**Outstanding items** - none.

Lessons applied: crowd presentation mix and tooltip lessons (specs exist and can fail).

## Decisions (card 333, 2026-11-23, builder d-batch)

- Minor 1 (check.sh retry wait): fixed. The `--quick` audit in `scripts/mockjudge/plant.mjs` now times out after 60 s (it was 180 s), so a frozen Chrome costs at most about 2 minutes with the retry.
- Minor 2 (a skip is a silent pass): fixed. `scripts/check.sh --summary` now prints the `skipped:` line.
- Minor 3 (the `(daniel)` cue in closeout-drafts): no change. The PO confirms each draft.
