# LB1 build report: bot seat for solo board games

Requirement source: `docs/product/launch-scope.md`, row LB1. Studio run 2 finding 1.
Owner id: `lb1-bot-seat`.

## What was built

The command `dev:Invoke("botseat")` puts a scripted bot in the empty seat of the table where the player sits. It works for Checkers, Four in a Row and Mancala.

1. `DevCommands.botseat` calls `StationService.seatBot(player)`.
2. `seatBot` refuses outside Studio. It also refuses in four cases. The player does not sit. The game has no bot. A match runs. Two seats are free.
3. `seatBot` marks the free seat as the bot seat and calls the normal `checkStart`. `startMatch` then builds the match as usual.
4. The bot is not a Player. It is not in the roster, so `payout` never pays it and never calls `DataService` for it. `recordPair` does not run, because the second player does not exist.
5. `startMatch` gives the bot the match seat after the last human and the name `Config.DevBot.Name`. It calls `match:setBot`.
6. `TurnGame:setBot` and `TurnGame:queueBot` play the bot turn. The bot waits `Config.DevBot.MoveSeconds` (0.8 s). Then it plays `spec.randomMove`, the same move a timeout plays. The rules module checks every move.
7. `endMatch` clears the bot seat. A leave, a forfeit, a disconnect and a timeout end the match through the same code as for two humans.

## Files

| File | Change |
| --- | --- |
| `src/server/DevCommands.luau` | New command `botseat` and one header line. |
| `src/server/StationService.luau` | `seatBot`, a `botSeat` field, a check in `checkStart`, the bot index in `startMatch`, a reset in `endMatch`. |
| `src/server/Games/TurnGame.luau` | `setBot` and `queueBot`. |
| `src/shared/Config.luau` | New block `Config.DevBot` (`MoveSeconds`, `Name`, `Games`). |
| `tests/scenarios/botseat.scenario.luau` | New L2 spec, 6 scenarios. |

## What the checks prove

- `lune run tests/run botseat`: 74 to 75 checks pass (seeds 1 to 7).
- `scripts/check.sh --summary`: 224469 checks pass. The type check, lint and format check pass.
- `tests/specs/devcommands_gate.spec.luau` stays green. The command lives in the `commands` table. The gate refuses it outside Studio.
- The spec plays a whole match in each of the three games with a scripted human. Before each bot move it copies the board. After the move it checks that the move is in the legal list of the rules module (`Rules.legal`). A move outside the list fails the test.
- The bot takes a turn in every match, and each match ends on a result and not on a timeout.
- Every `DataService.addTickets` call in the matches is for the human. The bot is never paid.
- A leave and a forfeit end the match. The human gets "You forfeited" and 0 tickets. The seats are free. The bot makes no later move. The next sitter waits for a human.
- The command goes through `StationService.sitAt`/`sit` for the human and `checkStart` for the match. Outside Studio `seatBot` answers with a refusal and no match starts.

## Limits

- The bot plays random legal moves. In Checkers it ends a jump chain after one jump. It is a test partner, not a strong player.
- The human still earns the normal board payout for a win against the bot. This works only in Studio and with the test store. A solo player can farm tickets that way in a Studio test. No live server can do it.
- The bot match counts as a match with one player in analytics and in quests (`humans` is 1). This only affects Studio test data.
- The bot shows in the match screen as seat 2 with the name "Practice Bot" and user id 0. The client was not checked with this name.
- The Odds tap, two-tap `Leave`, Done lit and THEIR TURN checks need a real client in Studio (wave LS6).

## Hand-off
- Done: one commit, `LB1 bot seat`, files in the table above.
- Unverified: a solo player against the bot in the Studio engine and on a real client. This covers the match screen with the bot name, the `Leave` button and THEIR TURN. The check is wave LS6 (`docs/product/launch-scope.md`). The requirement stays `built`, not `verified`.
- Files held: none, released.
- Next session needs: LS6 session runs `python scripts/studio/sync-to-head.py`, sits at `Checkers_1`, `FourInRow_1` or `Mancala_1` with `dev:Invoke("seat", "<name>")` and then `dev:Invoke("botseat")`. Read `src/server/StationService.luau` (`seatBot`) and `docs/studio-gotchas.md`.
- Outstanding items (no Trello write, named for the PO): (1) Bot for Bagel Tennis (`SpellVolley`) and Brick Buddies, if a two-seat arcade test needs it. (2) A bot that finishes Checkers jump chains, if a longer test needs it. (3) A decision on whether a bot match pays the human in Studio.

## Verdict
Ready to approve.
1. The bot works in Lune for the three games. The Studio run is wave LS6.
2. The bot never earns tickets and never writes to `DataService`.
3. The command is Studio-only and the gate spec is green.
