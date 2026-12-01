## Code review: coop-shared, R-0073 (review)
Lane: Economy · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict**: fix first. 1 Blocker, 3 Major, 2 Minor.

**Checks**: `scripts/check.sh --summary` passes: 236796 checks, 0 failed, 212 spec files. `lune run tests/run coop` passes (103 checks, 2 files). `lune run tests/run economy` passes (443 checks). `lune run tests/run diminishing` matches 0 spec files.

Scope: the uncommitted diff of `src/server/CoopRules.luau` (new), `StationService.luau`, `TicketService.luau`, `PayoutRules.luau`, `Games/BrickBuddies.luau`, the co-op hunks of `src/shared/Config.luau` and `src/shared/GameCopy.luau`, `tests/lib/economy.luau`, `tests/specs/{coop,economy,poollayout}.spec.luau` and `tests/scenarios/coop.scenario.luau`. I did not review the other dirty files.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Blocker | src/server/StationService.luau:660; src/client/WaitingPanel.luau:27; src/client/Main.client.luau:425 | C7 is not met. The server puts `practiceLine` in the `StationState` "waiting" message, but no client code reads it. `WaitingPanel.show` uses only `data.game` and `data.startsAt`. The scenario checks the payload only. | A lone player sits at Brick Buddies. The player sees a countdown with no line about practice or half tickets. After 20 s a round starts without warning. | Show `data.practiceLine` in `WaitingPanel` when it is a string. Use `UI.make` and the `hangout-ui-style` rules. Measure it at 750x381. Add a UI spec row (layout or copy) for C7. |
| Major | src/shared/Sim/Bricks.luau:52-58; src/server/Games/BrickBuddies.luau:28-29, 211-217; src/server/StationService.luau:641-651 | Practice starts Brick Buddies with one player, but the game is still a two-paddle game. Paddle 1 is held to the left half. Paddle 2 stays fixed at 0.75 of the width. The client also draws a red partner paddle (`src/client/Games/BrickBuddies.luau:96-97`). A seat-2 sitter is mapped to match index 1, so that player controls the left paddle. | After 20 s alone, a player gets a round where any ball that goes to the right half falls. The round ends in seconds with 0 levels and pays 0 ("Practice needs a cleared step."). Before this diff, a lone sitter waited and nothing broke. This is a broken first experience and a weak "fair economy" signal. | Choose one: (a) when `#ctx.players == 1`, let match index 1 use the full width in `Bricks.limits` on the server and the client and hide paddle 2, or (b) do not start practice for Brick Buddies until it has a solo mode (a per-game opt-in in `Config.CoopPractice`). Add an L2 row that a practice round of the sample game can clear level 1. |
| Major | docs/cards/coop-shared.md, Test plan | The Test plan has no row for C7. The C1 row command `lune run tests/run diminishing` matches 0 spec files, so it proves nothing. | A reader takes C1 and C7 as covered by tests. Nothing runs for C1 under that command, and nothing checks the practice line on the screen. | Change the C1 row to `lune run tests/run coop` (the spec and the scenario cover C1). Add a C7 row with an L1 copy check and an L3/L4 Studio check of the waiting panel. |
| Major | src/server/CoopRules.luau:23-25; src/server/Games/BrickBuddies.luau:244-253 | The idle gate needs only 1 moved paddle input in the whole round. An input during the launch countdown also counts. | Two accounts of one person play. One account moves the paddle once at the start, then stays idle. The gate pays it the full co-op rate. C2 says "a player with no valid input gets 0", so the code meets the letter of C2. But an almost idle alt account gets full pay. The value stays under CoopSteps and `VersusDailyCap` 60, so no ceiling rises. | Put a threshold in `Config` (for example `Config.CoopPractice.MinInputs` or a co-op `MinMoves`), and count moves only after launch. Or ask the PO to accept a threshold of 1 and record it in the pack. |
| Minor | tests/specs/economy.spec.luau (co-op block, `coopPracticeFarm` check) | The practice-farm check uses the pool ceiling of 90. The real practice ceiling is the `CoopPractice` share (10) plus the taper, which is much lower. | A later change lets practice pay much more than its share. The check stays green while the result is below 90. | Also assert the share ceiling: the per-day practice tickets are less than or equal to the share plus the largest taper amount. |
| Minor | src/server/StationService.luau:641-643 | `Config.LobbySeconds[gameType]` takes priority over `CoopPractice.WaitSeconds`. For a co-op game with a `LobbySeconds` entry, the practice line goes out, but the wait is the `LobbySeconds` value. No co-op game has a `LobbySeconds` entry today. | A later co-op game adds `LobbySeconds` and its lone players wait for a different time. | Use `coopWait` first for co-op games, or add a spec that no co-op game has a `LobbySeconds` entry. |

**Acceptance criteria**

| Criterion | Status | Where |
|---|---|---|
| C1. CoopSteps 6 full, 4 half, then 0, used for kind "coop"; versus keeps `Steps` | met | `Config.luau` `DiminishingReturns.CoopSteps`; `CoopRules.stepsFor`; `TicketService.recordPair` passes it to `PayoutRules.record`; coop spec and scenario "the same pair keeps full pay for 6 rounds" |
| C2. Idle partner gets 0, the active partner gets normal pay, the server counts inputs, no new client message | met (see the Major on the threshold) | `StationService.luau` `payCoopSeat`, input counts in the `MatchInput` and `ArcadeInput` handlers after the rate limiter; `BrickBuddies:arcadeInput` returns true only for a move |
| C3. Practice alone: pool key `CoopPractice` (Share 10), half rounded down, progress only, no pair record, no `VersusDailyCap` | met for the economy; the game itself is not playable alone (Major) | `TicketService.payCoopPractice`, `CoopRules.practiceTickets`; `players[2]` is nil, so `recordPair` does not run; scenario checks `profile.pairs` and `profile.versus` |
| C4. Co-op inside `VersusDailyCap` 60, pool 90, no ceiling rises | met | `payMatch` takes from `profile.versus`; scenario "co-op rounds count against the versus cap"; economy spec `coopFriends` |
| C5. Tickets only through `DataService.addTickets`, no change to `DataService`, `ShopService`, `ProcessReceipt` | met | `payMatch` and `payPooled` are the only payers; `git status` shows no change to `DataService.luau`, `ShopService.luau`, `Net.luau` |
| C6. Simulator knows `CoopPractice` and co-op payout shapes | met | `tests/lib/economy.luau` `ASSUMPTIONS.CoopPractice`, `basePayout`, `isVersus` with `COOP_GAMES`; economy spec passes |
| C7. Soft practice line before the start | not met | The server sends it (`StationService.luau:660`); no client shows it |

**Missing or untestable criteria**
- No criterion says that the sample game is playable by one player. The diff turns on practice for Brick Buddies, a game that is not built for one player.
- No criterion sets the idle-gate threshold (how many inputs count as "playing").
- No criterion covers a seat-2 lone sitter (the server maps that player to the left paddle).

**Risk checks** (all 4 done)
- Value safety: tickets go only through `DataService.addTickets` (in `payMatch` and `payPooled`). A leaver gets base 0. `BrickBuddies:leave` ends the match while the leaver is still in `seatedAt`. Thus a pair round where one player leaves still writes the pair record, and leave and sit again cannot skip CoopSteps.
- Pair record: an idle round still writes the pair record for both players. That is correct: without it, an active player with an idle alt can skip CoopSteps.
- Practice timer: `leave` resets the lobby when the station is empty. `startMatch` increments `lobbyToken`. A partner who sits in time starts a pair round (the scenario covers it). I found no duplicate pay.
- Remote abuse: no new remote. The input count runs after the existing `matchId` check, the `seatedAt` check and `inputAllowed`. A client can only count for its own match index. `BrickBuddies:arcadeInput` rejects NaN, non-numbers and unknown indexes. The only weakness is the low threshold (Major).
- Persistence: no `ProfileSchema` change. `arcadePool.games.CoopPractice` is a new key in an existing table. `legacyFieldFor("CoopPractice")` has no legacy field, so an older server ignores it and `arcadePool.earned` still counts it. No new DataStore writes.
- Receipts and purchases: not touched. No paid-random path.

**Missing tests**
- A spec or scenario that a one-player Brick Buddies round can clear a level (after the fix for the practice Major).
- A client copy or layout check that the waiting panel shows `practiceLine` (C7).

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| C1 `lune run tests/run diminishing` | L1/L2 | no: 0 spec files match | n/a (C1 is covered by `coop`) |
| C2, C3, C4 `tests/scenarios/coop.scenario.luau` | L2 | yes | yes |
| C5 code review | review | this report | met |
| C6 `lune run tests/run economy` | L1 | yes | yes |
| C7 | none | no row | n/a |

**Trends**: the guidance "remote validation also covers any new hooks" made me check that the new input count runs only after the existing remote checks. No other trend applied.

**Quality lessons applied**: "an interaction audit proves the interaction, not the prompt" (2026-11-13). The scenario proves the practice-line payload, not the panel the player sees, so C7 is not met. The visual lessons do not apply, because the diff has no UI. The design-review lens has nothing to review until the C7 panel exists.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Show the practice line in the waiting panel | Client not in the diff | docs/cards/coop-shared.md | L1 copy check and Studio check at 750x381 |
| Make Brick Buddies playable alone, or opt it out of practice | Gameplay change outside the shared rules | docs/cards/coop-shared.md | L2 scenario: a one-player round clears level 1 |
| Idle-gate threshold decision | Needs a PO decision | docs/cards/coop-shared.md | Config value and spec, or a PO note in the pack |
| Fix the Test plan rows for C1 and C7 | Pack edit | docs/cards/coop-shared.md | Rows name real commands that pass |

## Code review: coop-shared, R-0073 (re-review pass 2 of 2)
Lane: Economy · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict**: ready. No open Blocker or Major. 2 new Minor findings.

**Checks**: `scripts/check.sh --summary` passes: 236806 checks, 0 failed, 212 spec files. `lune run tests/run coop` passes.

| Previous finding | Status | file:line |
|---|---|---|
| Blocker: no client shows the practice line (C7) | fixed | src/client/WaitingPanel.luau:109-123 draws `data.practiceLine` as `PracticeLine` above the panel |
| Major: Brick Buddies starts practice with one paddle limited to half the court | fixed | src/server/CoopRules.luau `canPractice`; src/shared/Config.luau `Config.CoopPractice.Games = {}`; src/server/StationService.luau:534, 641. No game starts practice today. A lone Brick Buddies sitter waits as before. |
| Major: Test plan has no C7 row, and the C1 command matches no file | fixed | docs/cards/coop-shared.md:32, 36 |
| Major: idle gate needs only 1 move | fixed | src/server/CoopRules.luau `hasInput` uses `Config.CoopPractice.MinInputs` (3). Moves during the launch countdown still count. I accept that, because the threshold is in Config now. |
| Minor: practice-farm check uses only the pool of 90 | not fixed | tests/specs/economy.spec.luau (co-op block). Still a Minor. |
| Minor: `LobbySeconds` overrides `WaitSeconds` | not fixed (left on purpose) | src/server/StationService.luau:641-642 |

**New findings**

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | src/client/WaitingPanel.luau:119-121 | The line uses fixed numbers (30, 26, 18) outside `GameLayout.waiting`. The layout specs do not see the line. | On a short phone screen, the line can overlap a HUD item above the panel, and no spec catches it. | Add a `PracticeLine` rect to `GameLayout.waiting` and take the sizes from `Config.UIKit`. |
| Minor | src/shared/Config.luau (`Config.CoopPractice`) | `MinInputs` is in the `CoopPractice` table, but it applies to every pair round too. | A tuner changes practice values and also changes the pair idle gate without knowing it. | Move `MinInputs` to a co-op table (for example `Config.Coop.MinInputs`), or make the comment say that it applies to pair rounds too. |

**Acceptance criteria**: C1 to C6 are met (see the first review). C3 is met by the rules. No game can start practice until it lists itself in `Config.CoopPractice.Games`. C7 needs Studio: the server message and the copy pass in L1, and a Studio agent must check the panel at 750x381.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Check the practice line on screen at 750x381 | Needs Studio | docs/cards/coop-shared.md | L4 `measure-ui.luau` run on the waiting panel |
| Brick Buddies solo mode, or keep it out of `Config.CoopPractice.Games` | Gameplay work | docs/cards/coop-shared.md | L2 scenario: a one-player round clears level 1 |
| Tighten the practice-farm ceiling check | Minor, not fixed | docs/cards/coop-shared.md | Economy spec asserts the share ceiling |
