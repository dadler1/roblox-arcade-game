# Economy: board win payouts (R-0047, phase P1)

Decided by Daniel 2026-11-13. Source: `docs/reviews/economy-funnel-2026-11-13.md`, `docs/reviews/progression-without-a-wall-economy.md`. Run with `lune run tests/run economy` before and after the change. Every figure is a simulator output from `Economy.ASSUMPTIONS` (50 percent win rate, 6/5/4/3 minutes a match), not telemetry.

## The change (`Config.Payouts`, wins only)

| Game | Win before | Win after | Forfeit win | Draw |
|---|---|---|---|---|
| Checkers | 7 | 10 | 1 (same) | 2 (same) |
| Mancala | 7 | 10 | 1 (same) | 2 (same) |
| Four in a Row | 9 | 13 | 2 (same) | 3 (same) |
| Bagel Tennis (`SpellVolley`) | 6 | 9 | 1 (same) | none |

Not touched: every solo daily cap (still 90 in total), `VersusDailyCap` 60, `DiminishingReturns` (full pay for matches 1 to 3 against one opponent, half for 4 to 6, none after), the welcome grant, quests, the gift, Robux products.

## Before and after (7-day simulation, tickets a day on day 1; first spin = minutes of play)

| Profile | Tickets a day before | after | First Basic spin before | after |
|---|---|---|---|---|
| New player, first session (target 14) | 44.5 | 48.0 | 14 min | 13 min |
| New player, 0.6x skill | 29.5 | 33.0 | 19 min | 16 min |
| New player, solo cabinets only | 80.0 | 80.0 | 6 min | 6 min |
| New player with quests and gift | 44.5 | 48.0 | 13 min | 7 min |
| New player 0.6x with quests and gift | 29.5 | 33.0 | 13 min | 13 min |
| Casual, 20 min a day | 38.5 | 43.5 | 28 min | 27 min |
| Casual with quests and gift | 38.5 | 43.5 | 19 min | 18 min |
| Board gamer, 45 min, varied opponents | 34.5 | 49.5 | 69 min | 50 min |
| Two friends farming 2 quick games, 60 min | 33.8 | 49.5 | 78 min | 64 min |
| Colluding pair, this account always wins | 60.0 | 60.0 | 31 min | 22 min |
| Arcade grinder (solo) | 90.0 | 90.0 | 10 min | 10 min |

Ceilings per day:

| | Before | After |
|---|---|---|
| Solo caps | 90 | 90 |
| One hub account (with the cap) | 60 | 60 |
| Two colluding accounts, uncapped | 126 | 186 |
| Two colluding accounts, with the versus cap (60 each) | 120 | 120 |

The cap, not the rate, sets the collusion ceiling: the uncapped pair figure rises but nothing a pair or a hub can earn passes 60 each.

Minutes of board-only play until the versus cap (60 / tickets a minute of the board gamer profile): **78 before (0.77 a minute), 55 after (1.10 a minute)**. The funnel report rounds these to 80 and 54. The board gamer's 49.5 a day stays under 60, so an honest 45-minute session does not hit the cap; the spec asserts at least 50 minutes.

## What the spec now holds (`tests/specs/economy.spec.luau`, "Board wins" block)

- The four win values (10, 10, 13, 9), and that forfeit wins and draws are unchanged and below a win.
- The solo caps total 90, the versus cap is 60, each solo `dailyCap` is 20, the repeat-opponent steps are the same.
- Collusion: `pairCapped` is exactly 2 x 60, `hubCapped` is exactly 60, the always-winning colluder earns exactly 60 every day, and two friends who only play each other stay at or under 60.
- A board-only player needs at least 50 minutes to reach the versus cap (printed in the report).
- Existing rows still pass: first Basic spin within 14 minutes for the new player, the 0.6x player, the solo-hint player and the quest variants; casual at least a Basic spin every 1.3 days; the 165 / 175 / 205 a day and 1,195 a week worst cases.

`tests/scenarios/tickets.scenario.luau` (L2, real service path): three rows tested repeat-opponent pay and the boost after five wins in a row. At the new rates those five wins reach the 60 versus cap on their own, so the rows now clear the versus counter before the measured match (`clearVersusCap`). The dedicated cap scenario ("versus tickets stop at the daily cap...") passes unchanged and still proves the cap holds.

## Findings for later phases

- The P2 pool baseline moves: AC8 and the P2 economy table in the pack compare against casual 38.5 and board gamer 34.5 a day. After this card the baselines are 43.5 and 49.5. P2's "casual and board gamer earn exactly what they earn today" must be read against these numbers.
- Friends farming two quick games earn 49.5 a day (was 33.8), still under 60. The repeat-opponent rule (half pay from match 4) is what holds them there.
- Nothing here changes a Robux product or a pack size.
