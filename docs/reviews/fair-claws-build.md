# Build report: fair-claws (R-0048 criterion 3)

Builder: fair-claws subagent of PO 11. Date: 2026-12-02. The builder did not use Studio or Trello.

## Commits
- `94551c3` P1 and P2: announce gate, cost line, pick meter rules, server, save, remote, specs, L2 scenario, policy row.
- P3 commit (meter UI, this report): see `git log --oneline -3`.

## What is built
- `Config.Pity` holds the meter numbers: 4,000 points, 1 a ticket, 10 a game, 60 a day, Legendary only. It also holds the pick gap, the id limit, the UI sizes and every player word.
- `Config.AnnounceMaxOdds = 3`. The `AnnounceRarities` comment names `AnnounceMaxOdds`.
- `src/shared/PityRules.luau` (new): `pickable`, `choices`, `sanitize`, `spinPoints`, `spin`, `addPlay`, `onPrize`, `setTarget`, `nextPlay`, `view`.
- `WheelRules`: `ticketsFor`, `about`, `commas`, `luckLine`, `shouldAnnounce`.
- `WheelService`: the meter runs after every refusal. The play that fills the meter gives the pick in place of the roll, at the normal price. `WheelResult` carries `pity = true`. Announcements go through `shouldAnnounce`.
- `WheelService.onMatch` adds game points. Remote `SetPityTarget` checks type, length, profile, temporary profile, pick gap and `PityRules.pickable`. A refusal sends a `Notice` toast.
- `StationService`: one `WheelService.onMatch` call beside `QuestService.onMatch`, never for a bot match.
- `ProfileSchema`: field `pity`, default `PityRules.new()`, cleaned by `PityRules.sanitize` in `reconcile`. `VERSION` stays 2.
- `DataService.push` sends `pity = PityRules.view(p.pity)`.
- `ShopService` and `ProcessReceipt`: not changed. Points come from tickets spent, so bought tickets fill the meter with no shop change.
- UI (`WheelMenu`, `Menus`): the meter as a header capsule (phone held sideways, tablet) or a block above the claws (phone held upright). It shows the pick disc, a bar "1,240 / 4,000" (gold when full) and a Pick / Change button. The picker window has Back, the pick name, an owned count, Clear and a tile grid of unowned Legendary pets. The Legendary chip on each ticket claw shows the pick. The portrait and tablet cards show the luck line, or "This play: <pet> 100%." in gold. The Prizes & odds list shows the meter card, the luck line, the 100% line, a gold "Your pick" tile and the rule card after the odds.

## Checks run
| Criterion | Check | Result |
| --- | --- | --- |
| 1, 3 | `wheel.spec` (cost line, announce gate, Epic pinned at the limit) | pass |
| 4, 5, 6, 7, 10, 12, 13, 15, 17 | `pity.scenario` (L2, 11 scenarios) | pass |
| 5, 6, 8, 9, 10, 11, 12, 13, 16, 18, 21 | `pity.spec` (10,000 runs a claw, 50,000 rolls a claw) | pass |
| 14 | `profileschema.spec` (pity rows) | pass |
| 22 to 25 | `economy.spec` (15 pick-meter rows) | pass |
| Full suite and the commit hook | `scripts/check.sh` | pass |

Economy model, first pick on the Epic claw: casual daily day 33, casual 4 days a week day 57. Slow 0.6x on 4 days: day 60. Heavy: day 24. 10-minute solo player: day 29. The analyst's light player was day 42 with a different game mix. Casual Legendaries per 1,000 tickets: 0.79 (limit 0.8).

## Not verified (needs Studio, a device or ears)
- Criteria 2 (on screen), 19, 20 and UI AC1 to AC27: no Studio in this wave. The PO rehearsal and `ui-reviewer` must measure them.
- The mockup `docs/ui/fair-claws.html` is not rendered. The build was not compared with it.

## Changes from the brief
- Phone held sideways: the claw cards have no luck line. The PO cut the landscape copy to the text budget. The full line is on the Prizes & odds list, one tap away. Landscape list words: about 12.
- Not built: the "+n" float on the bar, the `Collect` sound at a gold bar and the rule-card icons.
- Not built: the `PityLayout` module and spec, `UI.meterBar` in `UI.luau`, and new drawn icons (`sun`, `controller`). The empty disc uses the existing `paw` icon.
- No analytics events (`PityPoints`, `PityGrant`, `PityPick`): `AnalyticsEvents` is outside the files list.
- Decision 5 stays: points stop at a full meter with no pick (finding 4 of the economy report).

## Outstanding items
1. Studio pass: meter, picker and luck line on 750x381, 401x778 and 1375x1032.
2. Measure the capsule gaps (16 px) and the card heights.
3. Render `docs/ui/fair-claws.html` and compare it with the build (visual gate).
4. Add analytics events `PityPoints`, `PityGrant`, `PityPick` (`AnalyticsEvents.luau`).
5. Feedback polish: "+n" float, `Collect` on the gold bar, rule-card icons.
6. `PityLayout` pure module with a layout spec for the numbers that must hold.
7. Code review (Opus plus `roblox-dev:roblox-reviewer`) and the post-build economy check.

## Fix pass (review findings)
- Code 1 and roblox 1, 2: `SetPityTarget` runs behind a `RemoteGuard` limiter (`Config.RemoteGuard.PityTarget`). A refused call sends no push and at most one toast in `NoticeGapSeconds`. Only a real change is pushed. `lastPick` changes only on an accepted call. L2 flood row added.
- Code 2: on 750x381 each open claw card shows a sticker "About" over "10,000" on the cabinet art. It shows "This play" over "100%" in gold when the next play gives the pick.
- Code 3: while this play gives the pick, the Prizes & odds list shows "The odds below apply from the next play." and dims the rarity rows.
- Code 4: `WheelPrize` logs `meter` for a meter prize.
- Roblox 3: the server charges first. The meter and the prize follow only when `DataService.addTickets` returns true. L2 row added.
- Roblox 4: `Catalog.inPool` is the one filter of `Catalog.pool` and `PityRules.pickable`. A spec row checks that they agree.
