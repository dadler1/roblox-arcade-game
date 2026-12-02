## Code review: coop-bot-at-once, R-0078, commit f8ba4d3 (review)
Lane: Risk high · Risk: high (kept high: the `PlayAgain` handler has a second meaning) · Trends brief: current (review by 2026-12-31)

**Verdict**: ready. No Blocker and no Major. 2 Minor findings. The two L4 rows (Studio solo start, button measure at 750x381) stay open for the Studio lane.

**Checks**: `scripts/check.sh --summary` passed: 271835 checks, 0 failed, 222 spec files. `lune run tests/run coop` passed: 163 checks, 0 failed (coop.spec and coop.scenario).

### Findings

| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 1 | Minor | `src/server/StationService.luau:947-949`, `src/client/Results.luau:339-342` | The seated branch of `PlayAgain` cannot tell the "Play with bot" tap from a tap on an old results card. | A player finishes Snake. The results card shows "Play Again" for 8 s (`Config.Hud.ResultsSeconds`). In that time the player sits alone at Tower Stack, then taps the old "Play Again". The server starts practice at once. The player loses the 20 s wait for a human partner and did not ask for the bot. Pay does not change, so no value is lost. | Option A: the waiting panel sends one fixed string (for example `"bot"`) and the seated branch requires it. Option B: `Main.client` closes `resultsPanel` when a `StationState` "waiting" message arrives. Add an L2 case for the old-card tap. |
| 2 | Minor | `src/server/StationService.luau:562`, `:720`, `:733` | The once-per-wait token does not do the work that the build notes give it. `startMatch` adds 1 to `lobbyToken` at line 562, so `practiceNowToken == lobbyToken` is false after each start. The real spam guard is `station.match`, set at line 641 with no yield between. | If `GameModules[...].new(ctx)` raises an error after line 562, `station.match` stays nil and the token no longer matches. Each later tap runs `startMatch` again and sends `MatchStart` again. The timer path has the same failure once. This path can repeat it once for each tap. | Set `station.practiceNowToken = station.lobbyToken` after `startMatch` returns, or keep a `practiceNowUsed` flag that `sit` clears when it opens a new wait. Correct the comment at line 727. |

### Server authority and remote security (what I checked)
- **Inputs only:** the request has no payload. The server ignores all arguments (the spam scenario sends `{ junk = true }`). The station comes from `seatedAt[player]`, so a client cannot name a different station or a different player.
- **Seated, alone, game allowed, no match:** `CoopRules.practiceNowAllowed` (`src/server/CoopRules.luau:36-62`) gets its state only from server tables (`StationService.luau:706-722`). It refuses these cases: not seated here, not alone, game not in `Config.CoopPractice.Games`, a match, a dev bot, one seat, a used wait.
- **No double start:** request then timer: `startMatch` changes `lobbyToken`, so the `task.delay` check at line 777 fails. Timer then request: `startMatch` sets `station.match`. The rule then refuses. Spam: handlers run in sequence and `startMatch` sets `station.match` with no yield (I checked the three co-op `new` functions, `Analytics.custom` and `Telemetry.runWord`). See finding 2 for the error path.
- **No payout change:** `startMatch` sets `station.practice` at line 629 the same way for both paths. Practice pays from the `CoopPractice` pool key, which has a daily share of 10 (`Config.luau:707`). Faster rounds cannot pass that ceiling. `Config.Payouts` did not change.
- **Rate limit:** `PlayAgain` has no token bucket. The seated branch costs one loop over 2 seats. It starts at most one match each wait. This is acceptable. It meets the "once-per-wait guard" criterion.
- **Old path for non-seated players:** the lines after the new branch (951-962) did not change. Before this commit, a seated player always returned early there, because `sit` clears `lastSolo` (line 758). So no old behaviour was lost. `tests/scenarios/stations.scenario.luau` still covers the solo Play Again path and passes.
- **State cleanup:** `practiceNowToken` is never cleared. This is safe because it is only compared with the current `lobbyToken`. `endMatch` clears `practice`, `inputs`, `botSeat` and `roster` as before. A player who leaves during the wait goes through the old `leave` branch (lines 686-699), which this commit does not change.

### Acceptance criteria

| Criterion | Status | Where |
|---|---|---|
| A solo player at a practice game sees "Play with bot" at once; one tap starts practice with no wait | met on the server, needs Studio for the screen | `StationService.luau:791`, `:726-735`; `WaitingPanel.luau:130-153`; L2 "Play with bot starts the practice round at once" |
| The 20 s timer still starts practice; a human who sits in time gets a pair round | met | `StationService.luau:772-780` unchanged; L2 "with no tap the 20 s timer still starts practice" |
| Refused when not seated, a second player sits, game not allowed, match running | met | `CoopRules.luau:36-62`; coop.spec refusal rows; L2 refusal scenario |
| Practice pay unchanged | met | `StationService.luau:629`; L2 checks 3 tickets, the `CoopPractice` share, no pair record and the idle gate |
| Label "Play with bot", no overlap, centred at 750x381 | needs Studio | `GameCopy.luau:209`; the build notes give only a paper check |
| Rate limit or once-per-wait guard | met | `station.match` guard plus token; L2 spam scenario (see finding 2) |

**Missing or untestable criteria**
- No criterion covers the second meaning of `PlayAgain` for a player with an old results card (finding 1).
- No criterion says what the client shows when the server refuses a tap. The button stays locked at 0.35 text transparency until the 20 s timer starts the round. This is acceptable, but no criterion names it.

### Risk checks (Risk high)
- **Value safety:** done. Only one path starts the round (`startMatch`), and the payout is the same as for the timer path. No duplicate or lost tickets.
- **Remote abuse:** done. The handler validates seat, station, game, match state and occupancy from server state. A client cannot start a round for another player (the L2 case with Cid checks this).
- **Persistence:** not applicable. No `ProfileSchema` or DataService change.
- **Receipts and purchases:** not applicable. No product change.

### Missing tests
- An L2 case for finding 1: a player with a fresh `lastSolo` entry who sits at a co-op station and fires `PlayAgain`.
- The L2 scenarios use Brick Buddies with practice switched on. The three real practice games appear only at L1. The Studio L4 row covers them.

### Test plan

| Row | Layer | Exists | Passes |
|---|---|---|---|
| Solo player starts practice at once | L1 | yes (coop.spec) | yes |
| Request starts the match through the real station path | L2 | yes | yes |
| Timer still starts practice; partner gets a pair round | L2 | yes (one scenario) | yes |
| Refusals and spam guard | L2 | yes (two players at L1) | yes |
| Practice pay unchanged | L1 and L2 | yes | yes |
| Studio solo start | L4 | no (Studio lane) | not run |
| Button placement and label | L4 | no (Studio lane) | not run |
| Risk high re-run after fixes | L2 | after the fixes | not run |

### Trends, lessons and design lens
- Trend: the brief is current. No trend changed what I checked (the guidance is about duels, pets, perks and emitters).
- Quality lessons applied: "a button label says what it does" (the label "Play with bot" meets it). "A UI change is not done until someone has opened the screenshots" (the placement row stays "needs Studio").
- Design review lens: one primary button in the existing `UI.chunkyButton` style, centred on the panel and above the practice line. I cannot judge the result without a capture. The ui-reviewer must open the 750x381 capture.

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Studio solo start at Tower Stack, Bottle Splash and Snack Tray Tilt | Needs the engine | `docs/cards/coop-bot-at-once.md` | Round starts in less than 2 s after one tap, console log and one capture in `docs/reviews/evidence/coop-bot-at-once/` |
| Button measure at 750x381 | Needs the engine | `docs/cards/coop-bot-at-once.md` | `scripts/studio/measure-ui.luau` shows no overlap and a centred button, and a person opens the capture |
| Finding 1 (old results card tap) | Minor, not fixed in this commit | `docs/cards/coop-bot-at-once.md` | A new L2 case passes |
| Finding 2 (token guard on the error path) | Minor, not fixed in this commit | `docs/cards/coop-bot-at-once.md` | A code change and a comment fix, then `lune run tests/run coop` |

## Re-review: coop-bot-at-once, fix commit 8fdcbe8 (re-review pass 1 of 2)
Lane: Risk high · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict**: ready. Commit 8fdcbe8 fixes both findings. I found no new finding in the changed lines.

**Checks**: `scripts/check.sh --summary` passed: 272027 checks, 0 failed, 224 spec files. `lune run tests/run coop` passed: 174 checks, 0 failed. `lune run tests/run stations` passed: 112 checks, 0 failed.

| Previous finding | Status | file:line |
|---|---|---|
| 1 Minor: an old results card tap starts practice | fixed | `src/server/StationService.luau:953-955` starts practice only when the argument equals `Net.PracticeNow` (`src/shared/Net.luau:69`). `src/client/WaitingPanel.luau:145` sends it. `src/client/Results.luau:341` sends no argument. The new L2 case "an old results card's Play Again" passes. |
| 2 Minor: the token guard does not work on the error path | fixed | `src/server/StationService.luau:737` sets `practiceNowUsed` before `startMatch`. `:777` clears it when a new wait opens. `:700-702` clears it when the station becomes empty. The new L2 case shows one `startMatch` and one `MatchStart` for 5 taps after an error. |

**New findings in the changed lines**: none.
- The non-seated `PlayAgain` path ignores the new argument. Its behaviour does not change.
- `practiceNowUsed` stays true after a round ends until the next `sit` opens a wait. This is safe because `startMatch` clears `lobbyEndsAt`, so the next `sit` always clears the flag.
- A seated player who sends some other value gets no result. This is correct.

**Still open**: the two L4 Studio rows (solo start at the three games, button measure at 750x381).
