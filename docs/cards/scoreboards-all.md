# Card: Scoreboards on every score station, and a live board over the air hockey tables
Slug: scoreboards-all · Owner id: scoreboards-all · Date: 2026-11-03
Lane: client UI + one small server publish · Risk: low (scores still pay no tickets; no DataService change)

Daniel's playtest: (a) add a live scoreboard above the centre of each air hockey table; (b) "I'm only seeing scoreboards above the basket toss game, and I'm not seeing them above ..." (message cut off, so every score station is in scope).

## Inventory (59 stations in the built venue, `VenueLayout.get("redesign")`)

| Station type (`GameType`) | Count | Board before | Score kind | Why not / fix |
|---|---|---|---|---|
| Basket Toss `BasketToss` | 3 | **yes** | high score (points) | Its hidden `Marquee` part survives the hoop skin, so `Boards` found its anchor. Kept, now pooled. |
| Snake `Snake` | 10 | **no** | high score (fruit) | In `Config.BestScores.Games`, but `VenueKit.dress` destroys the `Marquee` part (the sign plate lives on the shell now) and `Boards.build` waited 10 s for a part that never comes, then gave up. Fix: anchor above the top of the `Shell`. |
| Snack Drop `SnackDrop` | 9 | **no** | high score (points) | Same as Snake. |
| Run and Escape `RunEscape` | 13 | **no** | high score (points) | Same as Snake. |
| Bagel Tennis / air hockey `SpellVolley` | 3 | **no** | live match score (first to 3) | Air hockey **is** Bagel Tennis (`Venue.airHockeyTable`, `station(parent, "SpellVolley", n)`; `Config.GameNames.SpellVolley = "Bagel Tennis"`), not a separate table. Not a best-score game (a win/lose duel), so it needs a live board, not the high-score board. Fix: new `TableBoards`. |
| Brick Buddies `BrickBuddies` | 10 | no | levels cleared per match, 2 players | No stored best, no server-validated score, so nothing to rank. Left out; follow-up below. |
| Mountain Racers `MountainRacers` | 2 (4 seats each) | no | finishing place | Placing, not a score. Left out. |
| Checkers / Mancala / Four in a Row | 9 (3 each) | no | win / draw | No score. Left out. |

So 35 of 59 stations have a high score to show (Snake 10, Snack Drop 9, Run and Escape 13, Basket Toss 3) and only 3 of them showed it. The 3 air hockey tables get the new live board. The other 21 (Brick Buddies, racers, board tables) have no score concept today.

Also found: `Boards` made a gui for every score cabinet as soon as it streamed in (35 in the worst case) and never turned them off at low graphics quality.

## Decision: per station, but only near the camera (pooled), not per zone

A static board over each of the 35 cabinets would be 35 more parts and 35 SurfaceGuis built into the venue: the venue is at 114 / 114 guis (`venue_guis`, raised on 2026-11-03 for the doorway signs) and the Arcade at 1,886 / 1,900 parts, so it cannot be built into the place. Zone boards would show fewer scores and not "above this machine". So the boards stay client-made and per station, which keeps the one-board-per-machine look Daniel expects, but there are only ever a few at once, like `ScreenMirrors`:

| Budget | Number |
|---|---|
| Venue SurfaceGuis (built into the place, `venue_guis`) | **114, unchanged** |
| Venue and Arcade parts, lights | **unchanged** (all board parts are client-made, under the station model) |
| Cabinet high-score boards alive at once | at most **6** (the nearest within 50 studs), 1 gui each |
| Air hockey live boards alive at once | at most **3** (the nearest within 60 studs), 4 guis each (one per face) = 12 |
| Client guis made by this card, worst view (Sports Court: 3 tables + 3 hoops) | 12 + 3 = **15** of 18 allowed (`Config.Scoreboards`), none at the arena mouth (the Sports Court is more than 80 studs from the arena's mirrors) |
| Loops | one `Heartbeat` loop per module at 2 Hz, text is event-driven |
| Graphics quality 3 or below | no boards at all (`ScoreboardPlan.enabled`) |
| Remotes | none new: the table board reads attributes the server puts on the station model |

## What was built

- `src/shared/ScoreboardPlan.luau` (pure, spec `tests/specs/scoreboardplan.spec.luau`): `pick` (the nearest N within range with a little hysteresis), `enabled` (quality gate), `tableView` (what a face shows in each state) and `tableLayout` (the label boxes).
- `src/client/Boards.luau`: the cabinet board is anchored on `BoardAnchor`, else the marquee part, else above the `Shell`; made and removed by `Boards.step` for the nearest few.
- `src/client/TableBoards.luau`: the air hockey live board, a 5.2 x 3.9 x 5.2 stud block hung 5.8 studs above the table top, the same board on all four faces: title, big scores (P1 cyan, P2 coral, the winner turns Sun), the two names, and a state line (SIT AT AN END TO PLAY, WAITING FOR A PLAYER, GET READY, FIRST TO 3, ANN WINS!, ... BY FORFEIT). The game-over view stays 8 seconds, then the table returns to idle.
- `StationService` `ctx.publish` (attributes on the station model; only while the match is the live one) and `SpellVolley` publishes names, scores, `Phase` (serve / rally). `StationService.endMatch` publishes `over` with the winner for any game that published.
- `Config.Scoreboards` (one block).

## Test plan

| Layer | Check | Result |
|---|---|---|
| L1 | `scoreboardplan.spec`: pick, quality gate, every table state, palette tokens, layout bounds and overlaps, phone-readability numbers, config budgets, loop count | see Results |
| L0 | `scripts/check.sh` | see Results |
| L3 | one Studio pass: every score station type has a board when the camera is near; screenshot the air hockey table (idle, live, over) and one cabinet bank; budgets row | see Results |

## Results

Studio pass 2026-11-03 (live venue, one playtest, rojo-synced code):
- Inventory confirmed from `GameStation` tags: Basket Toss 3, Snack Drop 9, Mountain Racers 2, Four in a Row 3, Checkers 3, Mancala 3, Bagel Tennis 3, Brick Buddies 10, Snake 10, Run and Escape 13 = 59.
- Sports Court: 3 table boards (12 guis) and the 3 Basket Toss boards made at once; Snake bank: boards over the nearest Snake cabinets at y 12.8 (the shell top plus 0.6), facing the front.
- Screenshots: the three states read on the table boards (idle at the first run, then live `2 : 1 FIRST TO 3` and `3 : 1 ANN WINS!` with attributes set by hand). First run showed 8 px text (a TextScaled label on a part's gui kept its first size), so the labels now get an explicit size from `ScoreboardPlan.fitSize`; the second run reads well from about 15 studs.
- Code review (docs/reviews/scoreboards-all-code.md): ready, 0 Blocker, 0 Major, 4 Minor; the shell-not-streamed slot fix is in, the rest are listed below.

Not verified: a real two-player Bagel Tennis match (live serve/rally/forfeit publishing went through no client, only the attribute reader); the budgets row check (nothing is built into the place by this card; the guis are client-made); a phone-landscape device simulator view and graphics quality 3 (the gate is in the spec as source scans and `ScoreboardPlan.enabled`); the Snack Drop, Run and Escape banks were not walked (same code path as Snake); the venue was not changed, so no backup was exported.

## Follow-ups (not built)

- Brick Buddies (levels cleared) and Mountain Racers (best finishing time) could get high scores; that needs server-validated records in `BoardService` and `Config.BestScores.Games`, so it is its own card.
- A cabinet's board is a flat 6.4-stud square over the shell; if Daniel finds a bank too busy, `Config.Scoreboards.MaxStationBoards` is the one dial.
