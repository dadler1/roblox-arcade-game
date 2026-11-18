# Bot report

5 seeds, 0 crashes, 3 findings (console 2, world 1); 3 screenshots copied.

| Seed | Result | Detail |
|---|---|---|
| bot-seed-1 | ok | seed 1 profile new, 6 steps, 1 findings, 26 s |
| bot-seed-2 | ok | seed 2 profile mid, 8 steps, 0 findings, 69 s |
| bot-seed-3 | ok | seed 3 profile rich, 6 steps, 0 findings, 26 s |
| bot-seed-4 | ok | seed 4 profile new, 8 steps, 1 findings, 30 s |
| bot-seed-5 | ok | seed 5 profile mid, 7 steps, 1 findings, 30 s |

## Findings

| Id | Severity | Kind | Step | Detail | Screenshot |
|---|---|---|---|---|---|
| bot-1-1 | major | console | console during seed 1 | major console [console during seed 1]: Error: Maximum event re-entrancy depth exceeded for Object.TextBoundsChanged when calling fit on line 774 in Players.Bigg | bot/bot-1-1.png |
| bot-4-1 | major | console | console during seed 4 | major console [console during seed 4]: Error: Maximum event re-entrancy depth exceeded for Object.TextBoundsChanged when calling fit on line 774 in Players.Bigg | bot/bot-4-1.png |
| bot-5-1 | major | world | play FizzFloat | major world [play FizzFloat]: the server has no station of type FizzFloat | bot/bot-5-1.png |

OPEN every screenshot before you act on a finding: a measured finding is a lead, the picture decides.

## Not tested

- sitting through the real ProximityPrompt, clicking the Goals and Gift buttons, real arcade play (inputs are noise, nothing is won), walking the nav graph (the bot teleports next to a cabinet)
- the Goals and Gift panels' layout (driven through their remotes, not opened); the bot reads server state for them
