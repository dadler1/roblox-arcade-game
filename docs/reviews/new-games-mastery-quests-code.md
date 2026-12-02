## Code review: new-games-mastery-quests, commit 8f964b9 (review)
Lane: Standard · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked.

**Verdict** - fix first. One Major (criterion c3 "pair id" is not met and has no test). No Blocker.

**Checks** - `scripts/check.sh --summary`: 271679 checks, 0 failed, 221 spec files. All checks passed.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | src/server/StationService.luau:397 (`BoardService.record(p, gameType, scores[i])`), src/server/BoardService.luau:149-160 | Pack criterion 4 says "A co-op game uses a pair id, never a public name search". The commit adds no pair id. Snack Tray, Tower Stack and Bottle Splash record the same pair score once per player under `DisplayName`. The bestscores spec has no pair-id case, though the test plan row asks for one. | The pair board shows two separate rows with the same score and each player's display name. No criterion test fails if this is wrong. | Either add the pair-id board (BoardService and Boards) and a spec, or ask the PO to change criterion 4 and the test plan row to say "per-player record, named gap". The builder named the gap but did not get the criterion changed. |
| Minor | src/server/StationService.luau:293, 319, 345 | `scores[i]` is set for the seat that left (`result.leaver == i`), so the leaver gets a personal best and a board row for a run they quit. The leaver earns 0 tickets and no Mastery (outcome "forfeit"). | A player quits a Tower Stack run after 20 floors and still posts 20 floors. Boards pay nothing, so it is celebration only. | Set `scores[i] = nil` when `result.leaver == i`. |

**Focus checks**
- No payout amount changed: the diff of `Config.lua` touches only `Mastery.Tracks`, `BestScores.Games`/`Units`, `Quests.Arcade` and comments. No `Config.Payouts` or quest reward line changed. Met.
- Server path: `StationService.payout` calls `MasteryService.onMatch` for every finished seat (StationService.luau:404-415) and `BoardService.record` when `scores[i]` is set. Fizz Float and Mole Mallet get `scores` through `GamePayouts.solo` (GamePayouts.luau:38-69). Snack Tray (:293), Tower Stack (:319) and Bottle Splash (:345) set `scores[i]` in their own branches. Quest progress reads `Config.Quests.Arcade` in `QuestRules.luau:290`. All five reach XP and quest progress on the real server path, not only in specs. Idle Fizz Float and Mole Mallet rounds return "idle" and score nil (by design).
- `BoardService.isBoardGame` reads `Config.BestScores.Games` (BoardService.luau:36), so the four new games are accepted. Co-op score in `record` is the pair total, not a pair id.
- Saved data: 15 tracks, limit `MaxSavedTracks` 24 (spec asserts it). `BestScores.sanitize` keeps old saves loading (no schema change).
- UI: the Mastery rail is built from `Config.Mastery.Tracks` (Progress.luau:606), so it has 17 entries. It scrolls, with text buttons. Rail fit at 750x381 needs Studio.

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| 1. Five tracks and `grant` returns XP | met | Config.luau Mastery.Tracks; mastery.spec "gives 10 XP" loop |
| 2. Every GameRegistry game has a track (exemption list) | met | mastery.spec `noTrack` loop (empty list) |
| 3. Five games count for the arcade quest | met | Config.Quests.Arcade; quests.spec loop |
| 4. Best-score entry and unit, finish records a best; co-op uses a pair id | partly: entry, unit and record met; pair id not met | bestscores.spec loop; no pair id anywhere |
| 5. No amount changes; tracks under `MaxSavedTracks` | met | git diff of Config; mastery.spec save-limit check |

**Missing or untestable criteria** - no spec runs `StationService.payout` for the three co-op games to confirm `BoardService.record` gets a score (L2 scenario would cover it). Rail fit with 17 entries needs Studio.

**Missing tests** - a pair-id case in bestscores.spec (test plan row) or a changed row. An L2 scenario for a co-op finish with a leaver.

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| c1 five games give XP | L1 mastery | yes | yes |
| c1 GameRegistry loop | L1 mastery | yes | yes |
| c2 arcade quest | L1 quests | yes | yes |
| c3 best score incl. pair id | L1 bestscores | partly (no pair id case) | yes |
| No amount change | L1 economy + diff | diff checked by me | yes |
| Whole suite | L0 | yes | yes |
The pack's Status, Hand-off and test plan Status cells are still empty (build commit hash not filled).

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Co-op pair-id board, or PO change of criterion 4 | Not built | docs/cards/new-games-mastery-quests.md | bestscores spec pair-id case |
| Leaver posts a board score | Minor, not fixed | same | L2 scenario with a leaver |
| Mastery rail with 17 entries at 750x381 | Needs Studio | same | measure-ui.luau |
