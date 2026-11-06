# Results score against the game's own final score (AR-g, second half)

Method: the HUD's pixel digits are read as text by `tools/verify-digits.luau` (maps each digit sprite's rect to d0 to d9) or read from the screenshot; the Results card's text is read from `PlayerGui.Seat...Results` (`tools/verify-rec.luau` keeps the last values). Input came from real key presses through `user_keyboard_input`. Rounds are real station rounds (`DevCommands seat`).

| Game | Device | HUD final score | Results card | Scores above zero | Result |
|---|---|---|---|---|---|
| Snake | 1375x1032 | 1 (HUD digits at 3.4 s after the intro, apple eaten; crash 2 s later with no input) | `You ate 1 fruit.` (`Best 1`) | yes | pass (score and fruit counted as 1; no second fruit was possible between the read and the crash) |
| Snack Drop | 750x381 | 10 (digits read at 11 s left and at 0 s, both 10) | `Score 10 · 1 snacks caught · stunned 3×` | yes | pass |
| Run and Escape | 750x381 | 11 (screenshot `750x381-runescape-lockedin-score11`, timer 0) | `Tokens 11/0/0/0 = 11 · time bonus 0 · score 11` | yes | pass |
| Basket Toss | 750x381 | 0 (digits at 0 s, round 2 and 3, 13 shots each) | `Score 0 · 0 baskets from 13 shots` | no | blocked: round 1 scored (`Score 2 · 1 baskets from 12 shots`, screenshot `750x381-baskettoss-results-score2`) but the HUD was not read before the card; three later rounds scored 0 with timed holds |
| Mountain Racers | 750x381 | place 1, speed 78 (no score) | `Out of time` · `Time DNF · 18 crashes · 0 boosts` · `+0` | no | blocked: a blind-steered solo run did not finish, so there is no scored finish to compare |

Brick Buddies and Bagel Tennis are live games (the server decides the result); they are not part of AR-g.

`replaycontract` spec: 77 checks, 0 failed (run 2026-11-05). `economy` spec: 287 checks, 0 failed.
