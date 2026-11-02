# Test report: <slug or run name>

Date: <YYYY-MM-DD> · Layer(s): <L1 | L2 | L3 | L4 | L5> · Commit: <short hash> · Duration: <seconds>

## Verdict

<pass or fail, in one sentence>, then the three facts that matter most.

## Results

| Id | Layer | Result | Detail and numbers | Evidence path |
|---|---|---|---|---|
| <check id> | <layer> | pass or fail | <measured value against the budget or expected value> | <path to JSON, log or screenshot> |

## Failures

For each failure: the id, steps to reproduce (a command or the seed), expected, actual, and the console output. Severity: **Blocker** (a criterion fails, value is lost or duplicated, a crash), **Major** (a clear problem for a player, errors in the console), **Minor** (rough edges).

## Not tested

What was skipped and why.

## Environment

Studio id, device or viewport, tool versions, and anything that differs from a normal run.
