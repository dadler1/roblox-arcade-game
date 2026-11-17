# Studio results, 2026-11-16 (verifier-fix-wave)

Studio id 1dde1cd8-56cd-4fb9-99bf-94eda29c9716 (place 138310403112781). Sync check first: repo=265 studio=265 differ=0 (`sync-check.md`). Studio had lost its server connection (RCC-275, place closed); "Try connecting" in its dialog reopened the place, no other change. Playtests on the test store; nothing saved, no game file edited. Studio runs at about 15 fps here, so sizes and positions are measured, not frame cost. Screenshot files are in `img/`.

## Check 1: Earned-today card over a casual aura battle (pack fix-earned-card-over-battles, criterion 3)
Driver: `("pool", 20, 0, "Snake")`, the card opened by a mouse click on the bar, then `("mog", "win")` against the practice bot. A client recorder sampled every 0.1 s: bar visibility, `Hud.Enabled`, the Earned-today card and Mastery window rects, and the rect of every Mog/MogHud button that overlaps one (`hits=`).

| Device | Card open at battle start | Card at the `MogState start` event | Battle beats | Bar after Final |
| --- | --- | --- | --- | --- |
| 750x381 | yes, 85,19 580x284 | gone 0.03 s after the event (t=1.07 s event, t=1.10 s sample: `Hud.Enabled=false`, no card) | start, round 1, rounds, Final: no progress window in PlayerGui at any sample, `hits=0`; Leave, Stop, meter not touching any progress window | Done pressed, `bar=true HudEn=true` at t=30.92 s (bar 12,64 136x44), then card opens again on a click |
| 401x778 | yes, 8,186 385x348 | gone at t=0.12 s (event t=0.08 s) | start, round 1, round 2, Final: `hits=0` at every sample; Leave 12,8-124,52; Stop 12,656-389,712; Rematch 12,656-196,712, Done 204,656-388,712 | Done pressed, `bar=true HudEn=true` at t=30.01 s; a click on the bar opens the card again (8,186 385x348) |

Reviewer's two questions: (a) the bar returns after Final: yes on both devices. (b) the card cannot reopen in the gap while the Hud hides: the only opener is the bar, which was not visible in any 0.1 s sample between the start event and the exit event (`bar=false` throughout); no sample had a card. Evidence: `img/phone750-battle-start-card-closed.jpg` (the failing baseline `docs/reviews/overnight-merge-verify/phone750-battle-start-card-open.jpg` shows the card on the same beat), `phone750-battle-round1-card-closed.jpg`, `phone750-battle-final-card-closed.jpg`, `portrait401-battle-start-card-closed.jpg`, `portrait401-battle-round1.jpg`, `portrait401-battle-final.jpg`, `recorder-750.txt`, `recorder-401.txt`.
Not run: 1032x1375 and 1375x1032 battles (the pack names two devices), tournament battle start path, a battle started while the Mastery window (not the card) is open.
Observation (not part of the criterion): on 750x381 the Tournament sign-up banner (the playtest opens a tournament by itself) sits at the top centre (362,16-478,60) during the battle, next to Leave and Skip; it overlaps no progress window.

## Check 2: Fizz Float tile (pack fix-fizz-float-pool-tile, criterion 4)
Card opened with `("pool", 20, 0, "Snake")`; six tiles, all `inside=true`, no label overflow.

| Device | Card | Tiles frame | Tile size, gap | Fizz Float tile (3rd col, 2nd row) | Label |
| --- | --- | --- | --- | --- | --- |
| 750x381 | 85,19 580x284 (bottom 303 of 381) | 97,135 556x120, centred in the card (margins 12 / 12) | 179x56, 8 px gaps (x 97/284/471; y 135/199) | 471,199 centre 561,227, "Fizz Float" 69x16 text, "Full rate" 58x16 | legible, same two-line shape as its siblings |
| 401x778 | 8,186 385x348 (bottom 534 of 778) | 20,302 361x184 | 176x56, 8 px gaps (2 columns x 3 rows) | 204,430 centre 292,458 | same |
| 1032x1375 | 226,516 580x284 (centreX 516) | 238,632 556x120 | 179x56 | 612,696 centre 702,724 | same |

The tile row and column spacing equals its siblings' on all three devices. The tile is text only (name plus Full or Half rate), like the five siblings: no drawn icon and no used count; the pack's criterion 4 wording ("drawn icon", "used count") does not match the five existing tiles either (the builder raised this already). Evidence: `img/phone750-earned-today-card.jpg`, `img/portrait401-earned-today-card.jpg`, `img/tablet1032x1375-earned-today-card.jpg`.

## Check 3: pool DevCommand (pack dev-fill-arcade-pool)
Commands run in the Server datamodel through `game.ServerStorage.DevCommands:Invoke`, profile read with `("profile")`:

| Step | Result |
| --- | --- |
| fresh profile | tickets 20, flex 10 (Battle aura ledger), mastery.today 0, pool earned 0 day 0 |
| `("pool", 90)` | "pool earned 90 of 90, day 20774 (today)"; tickets 20, flex 10, mastery.today 0 unchanged |
| `("pool", 90, -1)` | day 20773 "(not today)", earned 90; tickets 20, flex 10 unchanged; client bar fill 0 px and no done badge (yesterday's pool does not show full) |
| `("pool", 999)` | clamped to 90 |
| `("pool", -5)` | 0 |
| `("pool", 30, 0, "Snake")` | earned 30, games {"Snake":20}; the card shows Snake "Half rate" and the other five "Full rate" |
| `("pool", 0)` | earned 0, games empty |
The command created no tickets and no aura in any step. Client: with the pool at 90 the card changes to "Today's play tickets are done" with a Mastery button (all three devices); at 20 of 90 the six tiles show.
NOT driven in the engine: "the next payout rolls a past-day pool" (no way to pay out through DevCommands; every real payout path runs through a played game; the repo scenario `lune run tests/run devpool` covers it offline and passed 37 checks per the build report, re-run below).

Mastery window (opened from the card's Mastery button), measured:
| Device | Window | Margins | Contents | Result |
| --- | --- | --- | --- | --- |
| 750x381 | 30,19 690x284 (bottom 303) | 30 / 30, centreX 375 = viewport centre | rail 176x208 at left (4 of 12 rows visible, scrolls), pane 478x208; Trophies pane: "Total 0", 0 / 25 bar, medals, "No title"; Snake pane: Level 0, bar, 5 badges, 2 title chips (bottom 267 of 303) | no clipping, no overlap, no text overflow |
| 401x778 | 16,180 368x360 (bottom 540) | 16 / 17, centreX 200 vs 200 | narrow layout: the rail is a horizontal strip (Trophies, Snake visible; the other 10 are off to the right in the scroller) above the pane | fits; rail needs scrolling to reach 10 of 12 entries |
| 1032x1375 | 171,329 690x658 (bottom 987) | 171 / 171, centreX 516 = viewport centre | rail 11 of 12 rows visible, pane content 150 px tall in a 582 px pane | fits and is centred; most of the pane is empty |
Finding: the medal and badge row order is alphabetical, not numeric: Trophies reads 120, 25, 60 and the Snake badges 10, 20, 3, 35, 50 (the sockets are named `Trail<n>` / `Badge<n>` in a UIListLayout with the default Name sort order and no LayoutOrder). Seen on all three devices (`img/phone750-mastery-trophies.jpg`, `phone750-mastery-snake.jpg`, `portrait401-mastery-trophies.jpg`, `tablet1032x1375-mastery-trophies.jpg`).

Results XP line (the server's `MatchResult` message fired to the client with `xp = {gained 15, level 3, toNext 80}`, done, tickets 0; the server's real finish path could not be run in a few calls):
| Device | Card | Note label | Result |
| --- | --- | --- | --- |
| 750x381 | at the right, Done 255-303 of 381 | 526x40, two lines, text 207x32: "Today's play tickets are done / +15 XP · Level 3 · 80 to go" | fits, legible (`img/phone750-results-xp-line.jpg`) |
| 401x778 | 20..381 wide, Done 470-518 | 361x40, two lines | fits. The Tournament banner (160-204) overlaps the card's Close (202-246) by 2 px and their x ranges overlap (345-389 vs 337-381) while a tournament sign-up is open (`img/portrait401-results-xp-line.jpg`) |
| 1032x1375 | 305,528 420x259, stage scale 0.75 | 402x30 holding two lines, TextScaled drops to text size 8 (6 px on screen at scale 0.75); the capture shows only "Today's play tickets are done", the +15 XP line is not visible; the meter count "20/50" renders "20/5" (36x18 box, text 32 wide) | FAIL: the XP line is not legible or not shown, the count is clipped (`img/tablet1032x1375-results-xp-line.jpg`) |
Mistake of mine, recorded so nobody repeats it: a first attempt to read the profile with `require(ServerScriptService.Server.DataService)` from `execute_luau` loaded a second copy of `Shared.Net`, which re-created `ReplicatedStorage.Remotes` and hung every later remote call; that playtest was discarded and the pool checks were run again on a fresh one (the results above are all from the fresh playtests).
