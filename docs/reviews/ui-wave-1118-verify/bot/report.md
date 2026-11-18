# Playtest rig report: bot (2026-11-18-002931)

Date: 2026-11-18 · Suite: bot · Studio stretch: 4m22s of 5m00s · MCP/tool calls: 20 · Owner: verifier-ui-wave

## Verdict

FAIL: 18 checks, 14 passed, 4 failed. bot: 5 seeds, 0 crashes, 3 findings.

## Environment

- Studio priority: `RobloxStudioBeta pid 33556: BelowNormal`
- The stretch ran 4m22s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts).

## Results

FAIL: 18 checks, 14 passed, 4 failed, 221.2 s in the phases, 228 s wall clock

| Id | Result | Detail | Numbers |
|---|---|---|---|
| bot-1-1 | FAIL | major console [console during seed 1]: Error: Maximum event re-entrancy depth exceeded for Object.TextBoundsChanged when calling fit on line 774 in Players.BiggestBoy20001.PlayerScripts.Client.UI |  |
| bot-4-1 | FAIL | major console [console during seed 4]: Error: Maximum event re-entrancy depth exceeded for Object.TextBoundsChanged when calling fit on line 774 in Players.BiggestBoy20001.PlayerScripts.Client.UI |  |
| bot-5-1 | FAIL | major world [play FizzFloat]: the server has no station of type FizzFloat |  |
| console_server | FAIL | 0 errors and 1 warnings, all on the allowlist (1 lines) | allowed=1, errors=0, lines=14, unlisted=0, unusedRules=3, warnings=1 |
| bot_hook | pass | DevCommands is up |  |
| bot_player | pass | player, character and profile are ready |  |
| bot_function | pass | ReplicatedStorage.RbxtestRig is the bot's way to the dev hooks (Studio playtest only; nothing in src/) |  |
| bot-seed-1 | pass | seed 1 profile new, 6 steps, 1 findings, 26 s | findings=1, seconds=26.21026329999586, seed=1, steps=6 |
| bot-calib-1 | pass | capture calibration | id=817, ms=1794986987690 |
| bot-seed-2 | pass | seed 2 profile mid, 8 steps, 0 findings, 69 s | findings=0, seconds=69.49768230000336, seed=2, steps=8 |
| bot-calib-2 | pass | capture calibration | id=819, ms=1794987013955 |
| bot-seed-3 | pass | seed 3 profile rich, 6 steps, 0 findings, 26 s | findings=0, seconds=25.98265309999988, seed=3, steps=6 |
| bot-calib-3 | pass | capture calibration | id=820, ms=1794987083402 |
| bot-seed-4 | pass | seed 4 profile new, 8 steps, 1 findings, 30 s | findings=1, seconds=70.04790850000427, seed=4, steps=8 |
| bot-calib-4 | pass | capture calibration | id=821, ms=1794987109435 |
| bot-seed-5 | pass | seed 5 profile mid, 7 steps, 1 findings, 30 s | findings=1, seconds=29.53180560000328, seed=5, steps=7 |
| bot-calib-5 | pass | capture calibration | id=823, ms=1794987179482 |
| bot_console | pass | console captured since bot_open |  |

## Bot

See `bot-report.md` (3 findings, each with its screenshot path).

## Not tested

- sitting through the real ProximityPrompt, clicking the Goals and Gift buttons, real arcade play (inputs are noise, nothing is won), walking the nav graph (the bot teleports next to a cabinet)
- the Goals and Gift panels' layout (driven through their remotes, not opened); the bot reads server state for them
