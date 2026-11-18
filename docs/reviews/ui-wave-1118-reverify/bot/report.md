# Playtest rig report: bot (2026-11-18-125819)

Date: 2026-11-18 · Suite: bot · Studio stretch: 4m33s of 5m00s · MCP/tool calls: 75 · Owner: playtest-rig

## Verdict

FAIL: 18 checks, 14 passed, 4 failed. bot: 5 seeds, 0 crashes, 3 findings.

## Environment

- Studio priority: `RobloxStudioBeta pid 51868: BelowNormal`
- The stretch ran 4m33s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts).

## Results

FAIL: 18 checks, 14 passed, 4 failed, 221.4 s in the phases, 227 s wall clock

| Id | Result | Detail | Numbers |
|---|---|---|---|
| bot-2-1 | FAIL | minor console [console during seed 2]: Warning: ContentId: rbxassetid://89360513202528 failed due to: No asset content representation found while do_not_fallback_to_baseline is set to true. |  |
| bot-2-2 | FAIL | minor console [console during seed 2]: Warning: ContentId: rbxassetid://117261247016003 failed due to: No asset content representation found while do_not_fallback_to_baseline is set to true. |  |
| bot-5-1 | FAIL | major world [play FizzFloat]: the server has no station of type FizzFloat |  |
| console_server | FAIL | 2 unlisted: [Warning] ContentId: rbxassetid://89360513202528 failed due to: No asset content representation found while do_not_fallback_to_baseline is set to true. / [Warning] ContentId: rbxassetid://117261247016003 failed due to: No asset content representation found while do_not_fallback_to_baseline is set to true. | allowed=1, errors=0, lines=16, unlisted=2, unusedRules=3, warnings=3 |
| bot_hook | pass | DevCommands is up |  |
| bot_player | pass | player, character and profile are ready |  |
| bot_function | pass | ReplicatedStorage.RbxtestRig is the bot's way to the dev hooks (Studio playtest only; nothing in src/) |  |
| bot-seed-1 | pass | seed 1 profile new, 6 steps, 0 findings, 26 s | findings=0, seconds=25.957705599999827, seed=1, steps=6 |
| bot-calib-1 | pass | capture calibration | id=569, ms=1795031924542 |
| bot-seed-2 | pass | seed 2 profile mid, 8 steps, 2 findings, 70 s | findings=2, seconds=69.61383509999996, seed=2, steps=8 |
| bot-calib-2 | pass | capture calibration | id=570, ms=1795031950524 |
| bot-seed-3 | pass | seed 3 profile rich, 6 steps, 0 findings, 26 s | findings=0, seconds=26.26568549999979, seed=3, steps=6 |
| bot-calib-3 | pass | capture calibration | id=573, ms=1795032020172 |
| bot-seed-4 | pass | seed 4 profile new, 8 steps, 0 findings, 70 s | findings=0, seconds=69.81384969999999, seed=4, steps=8 |
| bot-calib-4 | pass | capture calibration | id=574, ms=1795032046453 |
| bot-seed-5 | pass | seed 5 profile mid, 7 steps, 1 findings, 30 s | findings=1, seconds=29.714853400000038, seed=5, steps=7 |
| bot-calib-5 | pass | capture calibration | id=575, ms=1795032116217 |
| console_state | pass | console captured since bot_open |  |

## Bot

See `bot-report.md` (3 findings, each with its screenshot path).

## Not tested

- sitting through the real ProximityPrompt, clicking the Goals and Gift buttons, real arcade play (inputs are noise, nothing is won), walking the nav graph (the bot teleports next to a cabinet)
- the Goals and Gift panels' layout (driven through their remotes, not opened); the bot reads server state for them
