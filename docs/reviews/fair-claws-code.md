## Code review: fair-claws, commits 94551c3 (P1+P2) and cfa6cb3 (P3) (review)
Lane: Risk high (also Economy and UI) · Risk: high · Trends brief: current (review again by 2026-12-31)
Requirement: R-0048 criterion 3.

**Verdict:** fix first. The value paths are safe. A client can flood one remote. One acceptance criterion needs a PO ruling.

**Checks:** `scripts/check.sh --summary`: 274472 checks, 0 failed, 232 spec files. All checks passed (whole working tree on 2026-12-02).

The Skill tool was not available in this run, so `roblox-security-economy` and `roblox-datastore-persistence` did not load. The risk checks below follow the agent's own Risk-high list.

Trend that changed what I checked: "perks ... never change wheel odds" and "paid-random gating uses `PolicyService` with unclear counted as restricted". I checked that no product, perk or boost adds meter points. I also checked that the restricted test stays `ShopRestricted ~= false` (`WheelService.luau:113`).

Quality lessons applied: "visible prizes on wheels" (the pick shows as a picture on the meter, on the Legendary chip and in the odds list). Design-review lens: not run here, because no screenshots exist yet. The `ui-reviewer` visual gate (UI AC1 to AC27) owns it.

### Findings

| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 1 | Major | `src/server/WheelService.luau:168-195` | `SetPityTarget` has no `RemoteGuard` limiter. Each call, also a call refused by `PickGapSeconds`, sends a `Notice` and a full `DataService.push` (the whole Profile view: inventory, quests, pool, settings, pity). | An exploit client fires `SetPityTarget("x")` 500 times a second. The server builds and sends 500 Profile pushes and 500 Notices each second to that client. This costs server CPU and outbound bandwidth for the whole server. Other remotes (`CosmeticService:144`, `SettingsService:22`, `Telemetry:35`) drop calls over a limit. | Add `RemoteGuard.limiter(Config.RemoteGuard.PityTarget)` before any work, and drop calls over it with no answer. For a refusal inside `PickGapSeconds`, send the push once at most (or no answer). The client tile already recovers after `WaitSeconds`. Add an L2 row: 50 calls in one second give at most N pushes. |
| 2 | Major | `src/client/WheelMenu.luau` (`withLuck = mode ~= "short" and ...`), card pack criterion 2 | On a phone held sideways (750x381) the claw cards show no cost line. The UI brief says that the landscape cards show "About 10,000" and "by luck alone". The PO decision says "cuts the landscape copy", not "removes it". | A player on a phone held sideways never sees the luck cost on the claw card. Criterion 2 ("each claw card ... on 750x381") is not met as written. The odds list, one tap away, still shows it. | Ask the active PO to rule: show the short form (ticket icon, "About 10,000", "by luck alone") on landscape cards, or amend criterion 2 in the pack to "odds list only on 750x381". |
| 3 | Minor | `src/client/Menus.luau` (`ThisPlay` label with the rarity sections) | On the play that fills the meter, the list shows "This play: <pet> 100%." above the unchanged rarity odds. The rule card explains it ("Before that, the odds above apply"). But the rarity rows do not say that they do not apply to this play. | A child reads "Legendary 0.5%" and "This play: X 100%" together, with no mark that the 0.5% is for later plays. The disclosure is correct but can confuse. The policy row says "odds update while active". | When `fills` is true, dim the rarity sections or add a short line "Odds above: from the next play." Check this with the policy owner and the `ui-reviewer`. |
| 4 | Minor | `src/server/WheelService.luau:56` | `WheelPrize` analytics does not tell a meter prize from a lucky prize. | The card metric "Legendaries per 1,000 tickets before and after" cannot split meter prizes from luck prizes. The build notes list this as outstanding. | Log `"meter"` in place of `"new"` when `viaMeter`, or add a `PityPrize` event (item id, kind and rarity only, as the trends brief says). |

No Blocker found.

### Checks requested by the caller

- **Server alone decides the meter prize:** yes. `PityRules.spin` runs on the server after every refusal (`WheelService.luau:131`). It reads only `p.pity`, the wheel and `p.inventory`. The client sends only a pet id. `WheelResult.pity` is output only.
- **The pick is a winnable prize:** yes. `PityRules.pickable` (`PityRules.luau:33-57`) applies the same filter as `Catalog.pool` (`Catalog.luau:906`: no season, no starter, no retired) plus kind `Pet` and rarity `Legendary`. The check refuses Epic pets ("rarity") and owned pets. Only the wheel and the Studio-only `DevCommands` write the inventory. If the player owns the pick at spin time, the target clears and the play rolls the published odds (`PityRules.luau:113-118`). `sanitize` clears an owned pick on each load.
- **Switching the pick just before the fill:** this is in the design (decision 6: changing is free). It gives no extra value. One fill gives one pet and takes `MeterSize` points. The spin code does not yield between the meter test and the grant. Thus a `SetPityTarget` cannot land between them. The 1 s gap stops pick churn. Finding 1 covers the flood cost.
- **No farming and no double count:** spin points come only from `PityRules.spinPoints` (ticket claws, `cost * PointsPerTicket`, 0 on the season claw). Game points come from `WheelService.onMatch`, called once for each present player in `endMatch` (`StationService.luau:574`), only for non-bot matches. `QuestRules.counts` excludes forfeit, leave and dnf outcomes and matches under `MinMatchSeconds`. `addPlay` caps at `PlayDailyCap` for each UTC day. A temporary profile adds nothing. No `Config.Products`, perk or `ShopService` path adds points (`pity.spec`).
- **Old profiles:** `ProfileSchema.reconcile` calls `PityRules.sanitize` after the inventory is final (`ProfileSchema.luau:318`). A missing or damaged `pity` gets defaults. `sanitize` cleans NaN and infinite values, negative values, values over the limit, a future `playDay`, and unknown or owned targets. `serialize` copies every profile field. `VERSION` stays 2.
- **Odds shown stay true:** the rarity odds do not change. The fill play shows "This play: <pet> 100%." from `PityRules.nextPlay`, which matches the server rule (`points + spinPoints >= MeterSize` with a target). The server also needs `pickable`. The client hides owned pets, thus the two agree. `docs/review-policy-odds.md` has the "Probability modifier (pick meter)" row and five more rows.
- **No server announce for a meter prize:** `WheelRules.shouldAnnounce` returns false when `viaMeter` is true. `AnnounceMaxOdds = 3` (`Config.luau`). Basic 0.5 and Epic 3 announce, Super Epic 12 and season 5 do not.
- **Earlier behaviour kept:** WheelService keeps the refusal order, the restricted earned-only test, the paid-refund tagging, `VenueWheelSpin` and the 4 s announce delay. StationService adds one `task.spawn` after the payout and the quest call. Nothing reads its result, so payouts, outcomes and messages do not change. WheelService does not require StationService, thus no require cycle occurs. DataService adds one field to `push`. In WheelMenu the header reserve grows only when the caller gives `meterW`. The meter disconnects its `State.changed` connection on `Destroying`. The picker's delayed callback checks `done`, `tile.Parent` and `panel.Parent` before it acts.

### Acceptance criteria

| Criterion | Status | Where |
|---|---|---|
| 1 ticketsFor / about | met | `WheelRules.luau` `ticketsFor`, `about`; `wheel.spec` |
| 2 cost line on cards and list, 3 devices | not met as written on 750x381 (finding 2); needs Studio for the rest | `WheelMenu` `luckTag`, `Menus` `Luck` label |
| 3 shouldAnnounce table | met | `WheelRules.shouldAnnounce`; `wheel.spec` |
| 4 announce fires or not | met | `WheelService.luau:70`; `pity.scenario` |
| 5 spin points | met | `PityRules.spinPoints`, `spin` |
| 6 play points, counted rule, cap | met | `WheelService.onMatch`, `PityRules.addPlay`, `StationService.luau:574` |
| 7 no change to match outcomes | met | call after `payout`, result unused; `pity.scenario` |
| 8 by play 80 / 40 / 16 | met | `pity.spec` |
| 9 lucky pick clears, points stay | met | `PityRules.onPrize` in `grant` |
| 10 change or clear keeps points | met | `PityRules.setTarget` |
| 11 no pick: cap, published odds | met | `PityRules.spin` clamp; `pity.spec` |
| 12 meter prize exact, no refund, `pity = true` | met | `WheelService.luau:131-138`, `WheelResult` |
| 13 SetPityTarget refusals | met (rate limit gap: finding 1) | `WheelService.setTarget`, `PityRules.pickable` |
| 14 saved state round trip, cleaning | met | `PityRules.sanitize`, `ProfileSchema.reconcile` |
| 15 restricted player | met | `WheelService.luau:113-116`; `pity.scenario` |
| 16 no Robux path to points | met | `pity.spec` data scan |
| 17 push carries pity | met | `DataService.push` `pity = PityRules.view(...)` |
| 18 rule and 100% line | met in code (L1); needs Studio for the device capture | `Menus` `MeterRules`, `ThisPlay`; `PityRules.nextPlay` |
| 19 pick in 2 taps on phone | needs Studio | `WheelMenu.meter` Pick button, `openPicker` (tap 1 opens, tap 2 picks) |
| 20 UI equals server state | needs Studio | meter `refresh` on `State.changed` |
| 21 policy row | met | `docs/review-policy-odds.md` |
| 22 to 25 economy | met by the economy spec rows; post-build economy check still open | `economy.spec`, `tests/lib/economy.luau` |

### Missing or untestable criteria

- No criterion covers the remote's cost under a flood (finding 1).
- No criterion covers the meter analytics (finding 4). The card's metrics need it.
- The client and server "fills" tests differ by `pickable`. No criterion pins that the client never shows "100%" when the server will roll. Today they agree, because the client hides owned pets.

### Risk checks (Risk high)

- **Value safety:** ran. The ticket price goes through `DataService.addTickets(-cost)`. The player never owns a meter prize, thus the refund is 0. No path grants two items or skips the price. The meter subtracts `MeterSize` once for each prize and clamps points to `[0, MeterSize]`. A refused spin adds no points.
- **Remote abuse:** ran. Type, length, catalog, kind, rarity, season, pool and owned checks pass. The profile state check passes. The call acts only on the caller's profile. Throttle: only a state gap, with no limiter on the answer (finding 1).
- **Persistence:** ran. `sanitize` handles defaults, floors and junk values. There are no new DataStore writes. The field saves with the normal autosave.
- **Receipts and purchases:** ran. No change to `ProcessReceipt` or `ShopService`. Bought tickets fill the meter (Daniel's decision). The restricted gate does not change.

### Missing tests

- An L2 flood row for `SetPityTarget` (after the fix for finding 1).
- An L1 `PityLayout` spec for the capsule width rule (`capsuleWidth`). The build notes list this as outstanding.

### Test plan

| Row | Layer | Exists | Passes |
|---|---|---|---|
| 1, 3 | L1 `wheel.spec` | yes | yes |
| 4, 6, 7, 10, 12, 13, 15, 17 | L2 `pity.scenario` | yes | yes |
| 5, 6, 8, 9, 10, 11, 16, 18 (L1 part) | L1 `pity.spec` | yes | yes |
| 14 | L1 `profileschema.spec` | yes | yes |
| 21 | L0 spec grep | yes | yes |
| 22 to 25 | economy sim `economy.spec` | yes | yes |
| 2, 18 (device), 19, 20, UI AC1 to AC27 | L4 | for the Studio agents | not run |

Every criterion has a row. All L0, L1 and L2 rows pass in `scripts/check.sh`.

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Rate limit on `SetPityTarget` (finding 1) | builder fix | `docs/cards/fair-claws.md` | re-review plus an L2 flood row |
| Landscape cost line ruling (finding 2) | needs a PO ruling | `docs/cards/fair-claws.md` | pack criterion 2 updated or short form built, then the `ui-reviewer` check |
| Odds list clarity on the fill play (finding 3) | design choice | `docs/cards/fair-claws.md` | `ui-reviewer` and policy row re-check with P3 screenshots |
| Meter prize analytics (finding 4) | not built | `docs/cards/fair-claws.md` | spec on the event fields |
| Studio rows 2, 18, 19, 20 and UI AC1 to AC27 | need the engine | `docs/cards/fair-claws.md` | `studio-rehearsal`, `measure-ui.luau`, `ui-reviewer` |
| Security and persistence skills not loaded | Skill tool not available in this run | `docs/cards/fair-claws.md` | `roblox-dev:roblox-reviewer` second opinion |

## Re-review: fair-claws fix 20ae62d (re-review pass 1 of 2)
Lane: Risk high · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict:** ready. No Blocker or Major is open.

**Checks:** `scripts/check.sh --summary`: 274770 checks, 0 failed, 232 spec files. All checks passed.

| Previous finding | Status | file:line |
|---|---|---|
| Code 1 (Major): `SetPityTarget` flood | fixed. `pickLimiter` (`Config.RemoteGuard.PityTarget`, 2 a second, burst 4) drops calls first. A refusal sends no push and at most one toast in `NoticeGapSeconds`. Only a real target change pushes. The L2 flood row (50 calls give 1 push) passes. | `src/server/WheelService.luau:187-218` |
| Code 2 (Major): no cost line on 750x381 | fixed in code (PO ruling: short form, criterion 2 unchanged). `luckSticker` shows "About" over "10,000" on the cabinet art, or "This play" over "100%" when the next play fills the meter. The on-screen check needs Studio (`ui-reviewer`). | `src/client/WheelMenu.luau` (`luckSticker`, `mode == "short"` branch) |
| Code 3 (Minor): odds list on the fill play | fixed. While `fills` is true, the list shows "The odds below apply from the next play." and the rarity rows dim (`DimOdds`). | `src/client/Menus.luau` (`OddsLater`, `oddsRows`) |
| Code 4 (Minor): meter prize analytics | fixed. `WheelPrize` logs `"meter"`. The allowed values include it. The scenario and `analytics.spec` check it. | `src/server/WheelService.luau:56`, `src/server/AnalyticsEvents.luau` |
| Roblox 1 (Medium): push and toast on every call | fixed (same change as code 1) | `src/server/WheelService.luau:187-218` |
| Roblox 2 (Low): `lastPick` set on refused calls | fixed. `lastPick` updates only after an accepted pick. | `src/server/WheelService.luau:214` |
| Roblox 3 (Low): meter before the charge | fixed. `addTickets` (returns a boolean) runs first. On false the spin lock clears and the play refuses with no meter change and no grant. An L2 row checks it. | `src/server/WheelService.luau:131-145` |
| Roblox 4 (Low): duplicate pool filter | fixed. `Catalog.inPool` is the one filter for `Catalog.pool` and `PityRules.pickable`. A spec checks that pickable pets equal the pool's Legendary pets. | `src/shared/Catalog.luau` (`inPool`), `src/shared/PityRules.luau` |

**New findings in the changed lines:** none.

Note: a refused or same-pick call now gets no push. The picker tile recovers after `Config.Pity.UI.WaitSeconds` (3 s), as designed. Roblox finding 5 (Low, the picker connection stays open until the wait ends) was not in scope and stays open as an optional item.

**Outstanding items:** Studio rows 2, 18, 19 and 20, and UI AC1 to AC27, which include the new sticker at 750x381. The post-build economy check also stays open.
