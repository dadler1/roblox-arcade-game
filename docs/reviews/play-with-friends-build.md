# Build notes: play-with-friends (R-0082)

Builder: play-with-friends (PO 11 wave). Pack: `docs/cards/play-with-friends.md`. Status: built, not verified. Daniel did not publish it.

## What changed

- `src/server/StationService.luau`: a new "Play again together" vote. `endMatch` asks `SeatRules.playTogetherOffered`. If it is true, the two `MatchResult` messages get `together = { name, userId }` and the server opens a vote (`MogTimeline.newRematchVote`). The remote `PlayTogether` takes a boolean only. The server seats the pair only after both said yes, in the same seat indexes. A watcher checks distance, seats and the window every 0.5 s.
- `StationService.noteJoin` logs `JoinedFromInvite` from `GetJoinData` (in a pcall).
- `src/server/SeatRules.luau`: `playTogetherOffered` (D1) and `playTogetherAllowed` (D4, D6).
- `src/shared/InviteRules.luau` (new): `visible`, `cacheFresh`, `canTap`, `promptOptions`, `fromInvite`, `shortName`.
- `src/client/Invite.luau` (new): the only caller of `SocialService:PromptGameInvite` (`Invite.onTap`). `CanSendGameInviteAsync` runs in a pcall, with a cache of 300 s.
- `src/client/Results.luau`: the Play button with the partner chip, the waiting and partner-ready states, the fall back to Done, and the Invite button. The card waits while a vote is open or the invite prompt is open. Then it closes 8 s later. The win jingle and the win tap stay.
- `src/shared/GameLayout.luau`: `results` takes `together` and `invite`. It packs the buttons into rows and centres each row.
- `src/shared/Config.luau` (`Config.PlayTogether`, `Config.Invite`), `Net.luau` (`PlayTogether`), `GameCopy.luau` (`playTogether`, `waitingFormat`, `invite`), `AnalyticsEvents.luau` (`PlayTogether`, `JoinedFromInvite`), `DrawnIcons.luau` and `Icons.luau` (`invite`).

## Server rules (Risk high)

- Only the two players of the finished match can vote. The server ignores a player in no vote, a non-boolean value and calls past `MaxVotes` (4).
- A repeat yes does nothing. These end the vote: a no, a close of the card, a leave, a walk past 12 studs.
- These also end it: a sit at any station, a third player in a seat, the end of the 12 s window. Both cards then show Done.
- The server checks both players again before it seats one. If one cannot sit, the other stands up and both cards show Done.
- No ticket, quest or badge for an invite or a vote. A rematch pays through `TicketService.recordPair` as any match.

## Layout numbers (from `GameLayout.results`, one note line, header, fit)

| Device (safe area) | State | Card | Rows | Buttons (W x H at x, y in the card) |
|---|---|---|---|---|
| L 750x381 (750x323) | two players + Invite | 550x298 | 1 | Play 240x48 at 19, 238. Leave 120x48 at 275. Invite 120x48 at 411. Row 512 of 526. |
| L | two players | 550x298 | 1 | Play at 87. Leave at 343. |
| L | solo + Invite | 550x298 | 1 | Again 170 at 29. Leave 170 at 215. Invite 120 at 401. Row 492. |
| L | Done + Invite | 550x298 | 1 | Done 170 at 122. Invite 120 at 308. |
| P 401x778 (401x720) | two players + Invite | 385x376 | 2 | Play 240 at 72.5, 260. Leave 120 at 64.5, 316. Invite 120 at 200.5, 316. |
| P | solo + Invite | 385x376 | 2 | Again 170 at 14.5, 260. Leave 170 at 200.5, 260. Invite 120 at 132.5, 316. |
| P | Done + Invite | 385x320 | 1 | Done 170 at 39.5. Invite 120 at 225.5. |
| T 1375x1032 (1375x974) | two players + Invite | 560x298 | 1 | Play 240 at 24, 238. Leave 120 at 280. Invite 120 at 416. Row 512 of 536. |

- Invite adds no height on L and T. The L card stays at 298 (the limit is 307).
- The layout centres every row on the card (1 px). The gap is 16 px in a row and 8 px between rows.
- The partner chip is 32x32, 8 px from the right edge of the button and 8 px above and below. The text box beside it is 180 px.
- The portrait card with two rows is 376 high (the limit is 396). It has more than 8 px clear above and below.

## Checks run

- `lune run tests/run seatrules`, `invite`, `resultsinvite`, `stations`, `gamecopy`, `gamelayout`, `iconweight`: pass.
- `scripts/check.sh --summary`: all checks pass (273,867 checks).

## Not verified (needs Studio, a device or a published place)

- Criterion 1: the real Roblox invite prompt. `PromptGameInvite` does not run in Lune.
- Criterion 12 on the glass: `measure-ui.luau` and gate shots on 3 devices (waiting and partner-ready states).
- L5: two real players in the Studio Test tab (Checkers and TowerStack).
- The partner face (`GetUserThumbnailAsync`) and the sounds.

## Differences from the UI brief

- The partner-ready sound is `Equip` (a soft pop) at 0.6, not `Point`. The R-0080 sound pack keeps `Point` off the results card (`resultsounds.spec`).
- The Waiting state has no spinner. The label "Waiting for <name>" on the violet face carries the state.
- `Results.luau` builds the chip (no new `UI.partnerChip`), and the layout numbers are in `GameLayout.C.Results` (not `Config.UIKit`).
- When a vote ends on portrait, Done and Invite take the bottom row. The card keeps its two-row height.
