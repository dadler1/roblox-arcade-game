## Code review: launch report log, gate G21 (review, one pass, uncommitted)
Lane: launch mode, no card pack. Risk: handled as high (a remote and a DataStore). Trends brief: current.

**Verdict:** fix first. There are 0 Blockers, 1 Major and 4 Minors.

**Checks:** `scripts/check.sh --summary` passed (231507 checks, 0 failed, 201 spec files).

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | `src/server/MogService.luau:1862-1901`, `src/server/ReportLog.luau:25-27` | The handler does not remove a repeat report after a mog. The duplicate check at line 1888 operates only for `m and not ends`. The day key keeps the newest 500 rows. | A player reports the same last opponent each 5 s for 180 s. This makes approximately 36 equal rows for each mog. Approximately 14 mogs (7 with two accounts that report each other) fill 500 rows. The oldest real reports of that day are then deleted. | Before the insert, return with the thanks notice when `m == nil` and `reportedBy[player][userId]` is true. A limit for each reporter for each day also prevents this. Add a scenario: two reports after one mog make one saved row. |
| Minor | `src/server/ReportLog.luau:36,52-57` | The shutdown loop cannot stop the 60 s retry wait. | A write fails, then the server closes in less than 60 s. The writer sleeps, `BindToClose` waits 10 s, and the queued rows are lost. Only the server log line remains. A report in the 7 s gap has only approximately 3 s for its write. | Set a closing flag. Use a wait that this flag can stop, then write immediately. |
| Minor | `src/server/ReportLog.luau:23-34,43-45` | An overflow during a write moves the queue indexes. | The queue holds 500 rows and a write is in progress. `add` removes row 1 and adds a new row. `table.move` then removes 500 rows, which includes the new row that was not written. This needs a very long store failure. | Copy the batch before `UpdateAsync`. After success, remove only the rows that are in that batch. |
| Minor | `src/server/ReportLog.luau:19-28` | All queued rows go to the day of the first row. | A retry or the 7 s gap crosses 00:00 UTC. A report from the new day goes into the old key. The owner can miss it if the owner read that key before. The row keeps the correct `at`. | Make the batch from the first rows that have the same day only. |
| Minor | `src/server/ReportLog.luau:20-31` | A retry is not idempotent. | `UpdateAsync` saves the rows but returns an error. The retry adds the same rows again. No value changes, but the list shows duplicates. | Skip a row that is equal in `reporter`, `reported`, `at` and `reason`. |

**Risk checks**
- Throttle: confirmed. Above the insert are type and reason checks (line 1852), a 5 s gap for each player (line 1855) and the target check (lines 1860-1872). A client cannot send free text or file a report as a different player. The repeat after a mog is the Major finding.
- Player save: not touched. `ReportLog` uses only `DataService.storeName`, and its store is `PlayerReports` (Studio: `PlayerReports_studio`).
- Queue: one writer operates at a time. The transform does not yield and starts from `old` on each call, so a conflict retry does not add rows twice. Rows that arrive during a write stay in the queue, except in the overflow case.
- Yields: `UpdateAsync` is in `task.spawn` and `pcall`. `onReport` does not wait for it.
- DataStore limits: one write each 7 s or more for each server. 500 small rows are much less than the 4 MB value limit. Many servers write the same day key. This is acceptable at low report volume.
- `BindToClose`: it operates in parallel with the other callbacks and stops after 10 s.
- The security and persistence skills were not loaded, because this session has no Skill tool.

**Acceptance criteria:** no card pack. Gate G21 (the game saves each filed report in its own store) is met in the normal case at `MogService.luau:1901` and `ReportLog.luau:17-38`. The live read in Creator Hub needs a published place.

**Missing tests:** repeat report after a mog, queue overflow during a write, midnight batch, shutdown during the retry wait.

**Test plan:** no card pack. The new L2 scenario (failed save, then retry) and the saved-report check exist and pass.

**Quality lessons and trends:** no visual or crowd lesson applies. The trends guidance on personal data changed one check: the rows hold user ids and a preset reason only.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Repeat reports can delete real reports (Major) | The reviewer does not edit code | `docs/launch-checklist.md`, G21 | New scenario passes |
| Four Minor findings | The same reason | The same | Specs for overflow, midnight and shutdown |
| Saved report visible in the live store | Needs a publish | The same | The owner reads the key in Data Stores Manager |
