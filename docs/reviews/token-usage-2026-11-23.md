# Token use note: Backlog clean-up follow-up session (2026-11-23)

Result: this session finished 5 cards and used about 8 percent of the 5-hour limit. The context grew to about 248,000 tokens (25 percent of the window).

## Numbers

| Item | Value |
| --- | --- |
| Cards finished (committed) | 5: 336 (earlier session), 429778, e59cbe, 3c72ea, 14d2cf |
| Commits in this session | 4: 83053fb, 36e504e, 61ffafb, 184c154 |
| Context at the end | about 248,000 tokens: messages 183,000, tools 36,000, system and skills 26,000 |
| 5-hour limit used | 8 percent (6 percent at the half) |
| Weekly limit used | 16 percent |
| Subagents | 1 Opus review (about 92,000 tokens), 1 Haiku Trello batch |

## Where the tokens went

1. **Reading big files.** The 3c72ea script (381 lines) and the Telemetry rules were printed in full. This cost about 25,000 tokens.
2. **Long results.** The triage list and the policy draft were printed with long lines. Each cost about 8,000 tokens.
3. **Checks.** `scripts/check.sh` prints little. The hook runs the full suite at each commit and costs few tokens.
4. **Wrong list.** The first edit of `Net.luau` went into `Net.Functions`. The fix cost 3 calls.
5. **Chat updates.** Waiting for the reviewer cost no tokens.

## Areas to optimise

1. Use `Grep` with a line range before you print a file. Print only the part that changes.
2. Put the 15-line brief for a reviewer in a file once. Reuse the file for the re-review.
3. Cut the triage files to one row for each card the session needs. Do this at sprint start.
4. Before you insert a line in a list file, use `Grep -n` to find the right list. One insert went into the wrong list in `Net.luau`.
5. Start a fresh session at about 250,000 tokens. This session reached that point, so the Studio runs go to a new session.
6. Keep Opus for Risk high cards only. The one Opus review here found 2 Majors, so it paid for itself.
