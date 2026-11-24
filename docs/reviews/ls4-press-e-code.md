# LS4 press E (R-0021): code investigation, no Studio (2026-11-23)

Result: the code does not show why E fails on every third NPC. No server fault reproduces in Lune. One cause is likely in the test method and the client. One small server flaw is real. Studio data will settle the rest.

## What I checked

Source: `docs/reviews/launch-ls2-ls4-studio.md` (LS4, item 3) and `ls4-press-e.txt`. Code state: `55e9c41` plus the working tree.

| Area | File | Finding |
| --- | --- | --- |
| Prompt set-up | `RegularService.luau` (`MogPrompt`) | Enabled, `HoldDuration` 0, reach 12, no line of sight needed. `showPrompt` keeps it enabled. No code disables it. |
| Challenge range | `RegularService.challenge` | Server range 24 studs from where the plan puts the walker now. Failure gives a notice, never silence. |
| Start rules | `MogService.startRegular` | Order: own match, `InGame`, tournament entrant, NPC busy, rings full, 3 s gap, `flow:begin`. No counter of challenges. The window rule (`MaxChallengesPerWindow`) is for player-against-player only. |
| Rings | `Config.AuraRooms` | 6 rings. The failed windows showed no "rings busy" notice. |
| Close of a forfeit | `MogService.conclude`, `MogTimeline.afterMatch` | The leaver exits at once. The match closes after `ForfeitEndSeconds` (2.5 s) plus the wait for the way home (1 s at most). The flag `busy[player]` stays until then. |
| Client | `CrowdGlide.luau` | The client draws mid and far walkers at the plan position. The server root part moves once a second (far) or each tick (mid). The prompt belongs to the root part. No client code edits prompts. |

## Test I added

`tests/scenarios/regulars.scenario.luau`: one player presses E on 9 walkers in a row. After each match the player dies, respawns and waits 4.5 s. Each walker starts on the first press. The test passes. The existing scenarios use a new player for each press, so none covered this case. The test stays as a regression guard.

## Why the cause stays open

1. The server sent the notices "One moment before the next challenge." and "Finish what you're doing first." They belong to the NPC whose prompt the client triggered. The client triggered Marquee Max or Bubble Bea in the failed windows, not the target NPC. The Roblox prompt service gives E to the nearest prompt only. So the press went to another NPC.
2. For Turbo Tam the client fired no prompt at all. The test put the player 2.5 studs from the NPC. Suppose the test used the server root position of a mid or far walker. Then the client drew the walker up to 10 studs away. The reach is 12 studs, so the prompt does not show.
3. The code has no rule with a period of three. The same period showed on three screen sizes. It looks like a test pattern (park time, walker tier change, walker order). It does not look like a game rule.

## Small real flaw (not fixed)

`MogService.startRegular` records the 3 s gap with `flow:allow` before `startNpc` runs. Then `flow:begin` can fail, because the last match is still closing. The player sees "Finish what you're doing first." The next press within 3 s sees "One moment before the next challenge." A real player who presses E at once after a forfeit can see two refusals in a row. The gap must start only after a start works. I did not change `MogService` because this does not explain the 25 s failures, and the file is large and shared. Backlog card proposed.

## Studio data that will settle item 3

1. In the failed window, log on the client the distance to each of the 24 prompts. Also log the nearest prompt each second.
2. In the same window, log on the server: the walker root position, `WalkTier`, `placeOf` position and the player position.
3. Log `matchOf[player]` and `flow.busy[player]` once a second in the window.
4. Run the second method (no forced respawn): the player walks to each NPC by `character_navigation` and presses E.

## Item 4: earned-today count 1/90 then 2/90

Not a proven fault. `PayoutRules.mergeLegacy` runs on load. It reads the old per-game cap records (`snake`, `snackDrop`, `basketToss`, `runEscape`, `racePractice`). It counts any record whose window began today (UTC). It only raises the pool count. An old record from an earlier test on the same profile can lift 1 to 2 after a restart.

Tickets stay at 122 because the merge changes only the count, not the balance. To settle it, read the five legacy records (`t`, `earned`) and `pool.earned` before and after the restart in Studio. The count is a fault if it rises with no old record.
