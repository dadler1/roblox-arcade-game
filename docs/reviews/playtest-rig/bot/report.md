# Playtest rig report: bot (2026-11-17-184149)

Date: 2026-11-17 · Suite: bot · Studio stretch: 4m06s of 5m00s · MCP/tool calls: 16 · Owner: playtest-rig

## Verdict

FAIL: 18 checks, 15 passed, 3 failed. bot: 5 seeds, 0 crashes, 3 findings.

## Environment

- Studio priority: `RobloxStudioBeta pid 33556: BelowNormal`
- The stretch ran 4m06s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts).

## Results

FAIL: 18 checks, 15 passed, 3 failed, 220.1 s in the phases, 220 s wall clock

| Id | Result | Detail | Numbers |
|---|---|---|---|
| bot-1-1 | FAIL | major console [console during seed 1]: Error: Maximum event re-entrancy depth exceeded for Object.TextBoundsChanged when calling fit on line 774 in Players.BiggestBoy20001.PlayerScripts.Client.UI |  |
| bot-4-1 | FAIL | major console [console during seed 4]: Error: Maximum event re-entrancy depth exceeded for Object.TextBoundsChanged when calling fit on line 774 in Players.BiggestBoy20001.PlayerScripts.Client.UI |  |
| bot-5-1 | FAIL | major world [play FizzFloat]: the server has no station of type FizzFloat |  |
| console_state | pass | console captured since bot_open |  |
| console_server | pass | 0 errors and 1 warnings, all on the allowlist (1 lines) |  |
| bot_hook | pass | DevCommands is up |  |
| bot_player | pass | player, character and profile are ready |  |
| bot_function | pass | ReplicatedStorage.RbxtestRig is the bot's way to the dev hooks (Studio playtest only; nothing in src/) |  |
| bot-seed-1 | pass | seed 1 profile new, 6 steps, 1 findings, 26 s | findings=1, seconds=25.74483240000336, seed=1, steps=6 |
| bot-calib-1 | pass | capture calibration | id=558, ms=1794966116256 |
| bot-seed-2 | pass | seed 2 profile mid, 8 steps, 0 findings, 69 s | findings=0, seconds=69.18074030000207, seed=2, steps=8 |
| bot-calib-2 | pass | capture calibration | id=560, ms=1794966142121 |
| bot-seed-3 | pass | seed 3 profile rich, 6 steps, 0 findings, 26 s | findings=0, seconds=26.082946899998205, seed=3, steps=6 |
| bot-calib-3 | pass | capture calibration | id=561, ms=1794966211286 |
| bot-seed-4 | pass | seed 4 profile new, 8 steps, 1 findings, 70 s | findings=1, seconds=69.6970341999986, seed=4, steps=8 |
| bot-calib-4 | pass | capture calibration | id=562, ms=1794966237386 |
| bot-seed-5 | pass | seed 5 profile mid, 7 steps, 1 findings, 29 s | findings=1, seconds=29.4148486999984, seed=5, steps=7 |
| bot-calib-5 | pass | capture calibration | id=564, ms=1794966307032 |

## Bot

See `bot-report.md` (3 findings, each with its screenshot path).

## Not tested

- sitting through the real ProximityPrompt, clicking the Goals and Gift buttons, real arcade play (inputs are noise, nothing is won), walking the nav graph (the bot teleports next to a cabinet)
- the Goals and Gift panels' layout (driven through their remotes, not opened); the bot reads server state for them
