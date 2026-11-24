## Code review: card 76c422, mog and tournament analytics events, MaxPlayers 12 (review)
Lane: no card pack (diff only) · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. One Major is open.

**Checks**: `scripts/check.sh --summary`. The first run failed one check: `remoteguard.scenario` ("50 batches at 10 Hz all reach the game", got 45). That scenario passes alone. The second full run passed (224172 checks, 0 failed).

The `remoteguard` scenario has a timing risk under load, and this diff does not touch it. The touched tests pass: `mogevents` (42 checks) and `analytics` (194 checks).

Trend applied: "no PII or age data in custom events". Because of it, I checked each field value against `AnalyticsEvents.FIELDS`. No name, UserId or item id can reach a field: `AnalyticsEvents.custom` refuses every value that is not in the list (`src/server/AnalyticsEvents.luau:263-281`).

Quality lessons applied: the 2026-11-03 row (the central arena is for tournaments, casual battles use a private ring). `ArenaVisit` counts the public rotunda only, which agrees with that row.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | `src/server/MogService.luau:1814`, `:1831-1833` | Each `MogSlot` call that passes the checks logs one `MogMoveSet` event. The throttle is per slot (`"slot:" .. slot`, `Config.Mog.SettingGapSeconds` = 0.5). Four slots give 8 events a second from one client. The event is also logged when nothing changes: "cleared" on an empty slot, "set" with the item that is already in the slot. | A modified client sends `MogSlot("Aura", nil)` and the three other slots in a loop. That is 480 events a minute. The AnalyticsService budget at 12 CCU is 120 + 20 x 12 = 360 requests a minute for the whole server. Roblox then drops events for all players, which includes the economy and `MatchFinished` events. | Log only when `p.mogSlots[slot]` really changes (compare the old and new value before the write). Also add one per-player gap for the event, for example `flow:allow(player.UserId, "slotLog", <Config value>, now)`, so one player can send at most a few events a minute. Add a scenario: 20 fast calls give at most N events. |
| Minor | `src/server/MogService.luau:1397-1399`, `:2048-2052`, `:902-907` | The loop-error path (`run`) and the tournament timeout (`MogService.abort`) call `conclude(m, nil, true, true, nil)`. The outcome chain then logs "draw" for both players. | A mog loop error or a tournament match that runs too long shows in the dashboard as a draw. The draw rate becomes too high, and a loop fault is not visible. | Pass `noResult` for these two paths in the analytics only, or add an outcome word such as "aborted" (5 x 4 x 4 grows to 6 x 4 x 4 = 96 combinations, still far below 8,000). |
| Minor | `src/server/MogService.luau:823-828`, `:1065-1068` | `MogRematch` is not logged when the window closes because of `m.noRematch`. A player who presses Done or leaves in the rematch window sets `noRematch` (`forfeit`, line 1067), so that "no" has no event. | The accept rate is accepted / (accepted + declined + timeout). The common "no" (Done or walk away) is missing, so the dashboard shows a rematch accept rate that is too high. | Log "declined" for the window when `noRematch` comes from Done or a leave, and log nothing when it comes from a report or a timeout. A flag on `m` (for example `m.noRematchWhy`) can tell them apart. |
| Minor | `src/server/TournamentService.luau:571-575` | A player who leaves the server while signed up is removed by `rules:leave` in `PlayerRemoving`. That path logs no "withdrew". | The sign-up funnel shows more players who stay signed up than are really in the bracket. The withdraw count is too low. | Log "withdrew" there too (wrapped in `pcall`), or add a third word "leftServer" so the two causes stay separate. |
| Nit | `src/server/MogService.luau:1466-1467` | `MogStarted` is logged in the parts loop before `matchOf` is set. In a rematch, `startMatch` runs in a `pcall` (line 747). If a later line in `startMatch` fails, the server logs a start for a battle that never began. | Rare: a rematch that fails to start shows one `MogStarted` and no `MogFinished`. | Log `MogStarted` at the end of `startMatch`, after the setup can no longer fail. |
| Nit | `src/server/MogService.luau:781`, `src/server/DataService.luau:198-202` | For a leaver who leaves the server, `Analytics.bucket` can run after `DataService` removed the session. `playSeconds` then returns 0, so the bucket is "under20m". | A long-session player who disconnects mid-battle shows as a new player in `MogFinished` "left". | Optional: read the bucket at `startMatch` and keep it on the part, then use it in `conclude`. |
| Nit | `src/server/MogService.luau:787` | `arenaVisited` is a weak-key table on `Player`. It works, but the entry goes away only when the garbage collector runs. `BallPitService` clears its table in `PlayerRemoving` (`src/server/BallPitService.luau:54`). | No failure: a rejoin gives a new `Player` object. | Optional: clear the entry in `onRemoving` to match `BallPitService`. |

### Checks the caller asked for

- **Analytics cannot break a battle, a conclude, a slot change or a sign-up.** Met. `logMog` wraps each call in `pcall` (`MogService.luau:780-782`). `onSlot` (`:1831`) and both sign-up paths (`TournamentService.luau:207`, `:217`) also use `pcall`. The arena pass runs in `pcall` in the 1-second loop (`:2182`).
- **No yield and a second guard.** `Analytics.custom` also has its own `pcall` around the validation and the send (`src/server/Analytics.luau:52`, `:36`). Nothing yields: `LogCustomEvent` does not yield, and the `conclude` block calls only `mogKind` and `math.floor` outside `pcall`. Neither of these can fail with a valid match.
- **Once per player at the right moment.** The `m.concluded` guard (`:893`) stops a second `MogFinished` for one match. A rematch is a new match, so it logs its own `MogStarted` "rematch" and `MogFinished`. NPC and practice parts have no `player`, so `logMog` skips them (`:779`).
- **Leaver, report, timeout.** A leaver gets "left" and the other player gets "win" (`ClashRules` `forfeit` sets the winner). A report and a ring timeout give "noResult" for both. The gaps are in the Minors above (abort as "draw", Done not logged as a rematch answer, server leave not logged as withdrew).
- **No id, name or item id.** Met. Every field goes through the fixed lists. `MogMoveSet` sends the slot name from `MogMoves.Slots`, never `itemId`.
- **Name and field-combination budget.** Met. There are now 24 custom event names (limit 100). The six new events add 8 + 32 + 80 + 12 + 32 + 4 = 168 combinations. The spec sums all events and checks the total against 8,000 (`tests/specs/analytics.spec.luau:216-227`), which is stricter than the limit for one event.
- **Request budget (120 + 20 x CCU a minute).** A normal battle costs about 6 events (2 starts, 2 ends, 2 rematch answers). `ArenaVisit` is at most 1 a session. `JoinGapSeconds` throttles `TournamentSignup`. The 1-second poll sends nothing by itself. The only risk is `MogMoveSet` (the Major).
- **Arena lookup cost.** Low. The rim polygon has 8 points (`src/shared/VenueLayout.luau:792`). One pass is at most 12 players x 8 edges a second, and the pass skips a player who visited.
- **Arena polygon cache and height.** The pass reads the polygon once and keeps it (`arenaRim`). A layout without an arena keeps `false` and the pass returns at once. The test is XZ only, so a player on the balcony over the rim also counts. That agrees with "the arena rotunda".
- **Config.MaxPlayers 24 to 12.** Safe. No code in `src`, `tests`, `tools` or `scripts` reads `Config.MaxPlayers`. Only the `BumperCars.Cars` comment names it. The place setting is still Daniel's (card 108).
- **Can the tests fail (mutation view)?** Partly. The tests catch these mutations:
  - a second log in `conclude` or a rematch counted twice
  - "win" and "loss" swapped, or an item id in `MogMoveSet`
  - an `ArenaVisit` on each pass, or a sign-up event on a refused leave

  The tests do not catch these mutations:
  - `mogKind` that always returns "casual"
  - no `part == leaver` branch, or no `noResult` branch
  - no rematch "accepted" log (see Missing tests)

**Acceptance criteria**: no card pack, so there are no written criteria. Against the brief:

| Criterion | Result | Where |
| --- | --- | --- |
| Six events in the plan, fixed words only | met | `src/server/AnalyticsEvents.luau:46-51`, `:112-117` |
| Within 100 names and 8,000 combinations | met | `tests/specs/analytics.spec.luau:216-227` |
| No names, UserIds or item ids | met | `AnalyticsEvents.custom`, spec lines 177-199 |
| Logged at the right moment | met with gaps (Minors) | `MogService.luau:826`, `:832`, `:899-910`, `:1467`, `:1831`, `:801-803`; `TournamentService.luau:207`, `:217` |
| Within the request budget | not met (Major) | `MogService.luau:1814`, `:1831` |
| `Config.MaxPlayers` = 12 | met | `src/shared/Config.luau:205` |

**Missing or untestable criteria**: the brief does not say what a fault or a timeout abort logs, or what Done in the rematch window logs. It also does not say if a server leave is a "withdrew". Lune and Studio cannot show live delivery to AnalyticsService (Studio sends nothing). Only the Creator Hub dashboard after publish can show it.

**Risk checks**: Risk is normal. The diff does not touch `DataService`, `ShopService`, `ProcessReceipt` or `ProfileSchema`. No remote is new. `MogSlot` and `TournamentJoin` keep their type, range and state checks. No value changes hands in the new code.

**Missing tests** (add to `tests/scenarios/mogevents.scenario.luau`):
- A practice-bot battle logs kind "practice" for the player only. A regular battle logs "regular", and a tournament battle logs "tournament".
- A leaver gets "left" and the other player gets "win".
- A report mid-battle gives "noResult" for both.
- Both players vote yes: `MogRematch` "accepted" for each, then `MogStarted` "rematch".
- `MogSlot` spam gives at most N `MogMoveSet` events (with the Major fix).

**Test plan**: no card pack, so there is no plan table.

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| Field lists and limits | L1 `analytics.spec` | yes | yes |
| Server logs each event (casual, arena, move slot, sign-up) | L2 `mogevents.scenario` | yes | yes |

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| `MogMoveSet` spam can use all of the server request budget | Major, builder to fix | none | Scenario: fast `MogSlot` calls give at most N events |
| Abort and loop error logged as "draw" | Minor | none | Scenario: `MogService.abort` logs no "draw" |
| Done or leave in the rematch window has no `MogRematch` | Minor | none | Scenario: Done in the window logs "declined" |
| Server leave while signed up has no "withdrew" | Minor | none | Scenario: a signed-up player leaves the server |
| `remoteguard.scenario` failed once under full-suite load | Timing-sensitive test, not this diff | none | Five full runs with no failure |

## Fix status (c2-batch, 2026-11-23)

- Major (MogMoveSet flood): fixed. The event now logs only when the slot really changes and at most once per `Config.Mog.MoveSetLogGapSeconds` (10) for a player. The scenario `mogevents` checks a flood of 24 changes.
- Minors (draw on loop error and abort, no MogRematch after Done or a leave, no "withdrew" on a server leave): not fixed. They are rare paths. They are leftovers in docs/reviews/C2-telemetry-tooling-build.md.
