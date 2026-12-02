# Build notes: coop-bot-at-once (R-0078)

Builder: subagent `coop-bot-at-once` of PO 11. Date: 2026-12-01.

## Result
A lone player at Tower Stack, Bottle Splash or Snack Tray Tilt sees "Play with bot" at once on the waiting panel. One tap starts the practice round through `startMatch`. The 20 s timer and the human-partner path did not change.

## Remote: reused, no new remote
- The button fires the existing `PlayAgain` remote with no payload. The PO decision of 2026-12-02 prefers a reused remote.
- The server reads `PlayAgain` from a seated player as "Play with bot". A seated player had no use for `PlayAgain` before (`sit` clears `lastSolo`), so the old path does not change.
- The `Net.luau` comment on `PlayAgain` now gives both meanings. `Net.luau` has no other change.
- With no new remote, the pack says Risk can drop to normal and Lane to UI. The PO decides this.

## Server rule
- `CoopRules.practiceNowAllowed(s)` is pure. It refuses the request in these conditions:
  - The player is not seated at the station, or is not alone.
  - The game is not in `Config.CoopPractice.Games`.
  - A match runs or ends there, or a dev bot holds a seat.
  - The station has fewer than 2 seats, or the wait already took a request.
- `StationService` builds `s` from server state only. The station is the one the server seated the player at. The client sends nothing.
- Once-per-wait guard: `station.practiceNowToken` takes the `lobbyToken` of the wait. The rule refuses a second request in the same wait. `startMatch` also sets `station.match` at once, so later requests see a running match.
- The server sends `botOffer` in the waiting `StationState` only when the same rule allows the request.

## Client
- `WaitingPanel` shows a primary `UI.chunkyButton`, 200 x 48, text at most 24 px, one line. It sits above the practice line, centred on the panel, with an 8 px gap.
- One tap sends one request. The button then locks and its text fades until the round starts.
- Paper check at 750x381 (short mode, safe height 323): panel top 215, practice line 185 to 211, button 129 to 177. No overlap. Studio did not measure this.

## Payout
No payout field changed. Practice still pays half from the `CoopPractice` key, writes no pair record and keeps the `MinInputs` gate. The L2 scenarios check this through the real services.

## Checks run
- `lune run tests/run coop`: coop.spec 76 checks, coop.scenario 87 checks, 0 failed.
- `scripts/check.sh --summary`: all checks passed (271834 checks, 222 spec files).

## Not verified
- Studio solo start at the three games (L4).
- Button placement with `scripts/studio/measure-ui.luau` at 750x381, and a capture that a person opened (L4).
- The L2 scenarios use Brick Buddies as the sample game (with practice switched on for the test), as the older coop scenarios do.
