# Playtest rig report: bot (2026-11-18-012144)

Date: 2026-11-18 · Suite: bot · Studio stretch: 4m19s of 5m00s · MCP/tool calls: 26 · Owner: ui-cheap-fixes

## Verdict

FAIL: 16 checks, 15 passed, 1 failed. bot: 5 seeds, 0 crashes, 1 findings.

## Environment

- Studio priority: `RobloxStudioBeta pid 33556: BelowNormal`
- The stretch ran 4m19s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts).

## Results

FAIL: 16 checks, 15 passed, 1 failed, 220.0 s in the phases, 227 s wall clock

| Id | Result | Detail | Numbers |
|---|---|---|---|
| bot-5-1 | FAIL | major world [play FizzFloat]: the server has no station of type FizzFloat |  |
| bot_hook | pass | DevCommands is up |  |
| bot_player | pass | player, character and profile are ready |  |
| bot_function | pass | ReplicatedStorage.RbxtestRig is the bot's way to the dev hooks (Studio playtest only; nothing in src/) |  |
| bot-seed-1 | pass | seed 1 profile new, 6 steps, 0 findings, 26 s | findings=0, seconds=26.00729689999571, seed=1, steps=6 |
| bot-calib-1 | pass | capture calibration | id=837, ms=1794990120764 |
| bot-seed-2 | pass | seed 2 profile mid, 8 steps, 0 findings, 69 s | findings=0, seconds=69.21355230000336, seed=2, steps=8 |
| bot-calib-2 | pass | capture calibration | id=838, ms=1794990146831 |
| bot-seed-3 | pass | seed 3 profile rich, 6 steps, 0 findings, 26 s | findings=0, seconds=26.04896749999898, seed=3, steps=6 |
| bot-calib-3 | pass | capture calibration | id=839, ms=1794990216045 |
| bot-seed-4 | pass | seed 4 profile new, 8 steps, 0 findings, 69 s | findings=0, seconds=69.34715080000024, seed=4, steps=8 |
| bot-calib-4 | pass | capture calibration | id=840, ms=1794990242078 |
| bot-seed-5 | pass | seed 5 profile mid, 7 steps, 1 findings, 29 s | findings=1, seconds=29.49892980000004, seed=5, steps=7 |
| bot-calib-5 | pass | capture calibration | id=841, ms=1794990311425 |
| bot_console_state | pass | console captured since bot_open |  |
| console_server | pass | 0 errors and 1 warnings, all on the allowlist (1 lines) | allowed=1, errors=0, lines=14, unlisted=0, unusedRules=3, warnings=1 |

## Bot

See `bot-report.md` (1 findings, each with its screenshot path).

## Not tested

- sitting through the real ProximityPrompt, clicking the Goals and Gift buttons, real arcade play (inputs are noise, nothing is won), walking the nav graph (the bot teleports next to a cabinet)
- the Goals and Gift panels' layout (driven through their remotes, not opened); the bot reads server state for them
