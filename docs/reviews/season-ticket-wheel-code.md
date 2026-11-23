## Code review: A3c season-ticket-wheel (review)
Lane: Economy · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. One Blocker: the new analytics spec row writes a global, and the type check (`luau-lsp analyze`) fails on it. The server logic is correct. After the one-word fix, the card is ready.

**Checks**: `scripts/check.sh --summary` fails with two causes.
- `tests/specs/analytics.spec.luau(140,3): GlobalUsedAsLocal: Global 'e'`. This line is in this diff.
- `auranames.spec` fails on `src/server/MogService.luau:1816`. That file is not in this card. Another agent has an uncommitted change in it.
- Touched specs pass: `seasonwheel` 40 checks, `wheel` (6 files) 1337 checks, `analytics` 122 checks, `economy` 401 checks. All have 0 failures.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Blocker | tests/specs/analytics.spec.luau:140 | `e = AnalyticsEvents.economy(...)` assigns a global. The `local e` at line 13 is in a different `do` block. | The type check step of `scripts/check.sh` fails. The commit hook blocks the commit. | Write `local e = ...`. |
| Minor | tests/specs/analytics.spec.luau:141 | The row "a season spin is a sink of its price" passes on the old code too. `economy` takes the amount from its first argument and ignores the wheel id. | A regression in `AnalyticsEvents.wheel(Config.Season.id)` does not make this row fail. | Also check `e.sku == "Wheel_" .. Config.Season.id`, and check that `allSkus()` contains it. |
| Minor | docs/cards/season-ticket-wheel.md:23-25 | The Evidence path `docs/reviews/C1-economy-build.md` does not exist. | A verifier cannot find the evidence for AC1 to AC6. | Point to an existing file, or write the build note. |
| Minor | src/shared/WheelRules.luau:62-64 | `find` opens the season wheel for any number cost. No spec row requires `cost > 0`. | A Config edit to `cost = 0` makes free spins. Only Config can do this, not a client. | Add a `wheel.spec` row: `Config.Season.cost > 0` and integer. This is optional. |

**Server authority and ticket safety (what I checked)**
- **Cost through `DataService.addTickets`**: yes, at `WheelService.luau:119`, with `-wheel.cost` and `AnalyticsEvents.wheel(wheel.id, restricted)`. `wheel.cost` comes from `Config.Season.cost` through `WheelRules.seasonWheel()`. The client sends only the id string.
- **Paid and earned rule**: the same path as the ticket wheels (`:105-108`). An unset `ShopRestricted` counts as restricted. A scenario row in `seasonwheel` proves this for the season wheel.
- **Spinning cooldown**: unchanged. The code sets `spinning[player]` at `:117` before `addTickets`. Nothing yields between the check at `:86` and the set, so two parallel calls cannot both pass.
- **Forced rarity**: it reads `pool[force]` (`:111`). This is the same pool that `roll` uses (`seasonId` at `:84`). A forced season spin cannot give a ticket-pool item. Only Studio sets `forced`.
- **No cross-pool spin**: `seasonId` comes only from `wheel.season`. Only `WheelRules.seasonWheel()` sets that field (`WheelRules.luau:50`). Config ticket wheels do not have it. The client cannot supply the pool. The AC4 scenario fails if either wheel uses the wrong pool, because each of the 30 spins checks `item.season`.
- **`WheelRules.find`**: it refuses a value that is not a string. It searches `Config.Wheels` first, then it accepts only an exact match to `Config.Season.id`. The old id "Seasonal", "Season99", "", numbers and booleans all get "Unknown wheel." (scenario "other wheel ids are still unknown"). A ticket wheel id that is the same as the season id keeps the ticket wheel. A spec row makes sure that the ids are different.
- **"Coming soon" and honest odds**: `WheelRules.available(pool, wheel.odds)` now uses the season pool (`:97`). The old code used `Catalog.pool(nil)`, which was wrong for a season wheel. The ticket pool is complete, so that check opens the season wheel with no season items. The new check refuses before a ticket moves. It ignores rarities with 0 odds. The first two scenarios fail if the check goes back to the ticket pool.
- **Analytics fields**: `WHEELS` changes from the literal "Seasonal" to `Config.Season.id` (`AnalyticsEvents.luau:65`). `allSkus` adds `Wheel_<season id>` (`:153`). `WheelPrize` logs wheel id, rarity and new or duplicate only. It does not log an item id or a name (trends brief: "log item id, kind and rarity only"). No caller in `src/` sends "Seasonal". The client sends `wheel.id` from `Config.Wheels` only (`WheelMenu.luau:961`, `Menus.luau:174`).

**Config.Season.id rotation**: `Catalog.pool(Config.Season.id)` is correct after a rotation. The server reads the id on each spin, so a new id rolls only the new season's items. Old season items stay in inventories but leave every pool. The analytics list and the SKU follow the id when the module loads.

During a rollout, an old server spins the old season and a new server spins the new one. Each server is consistent. Analytics shows two SKUs for that time. This is acceptable.

**Can a client reach the season wheel before the UI exists?** Yes. An exploit client can call `SpinWheel(Config.Season.id)`. Today the season pool is empty, so the spin always refuses with "coming soon" and no ticket moves. After A4h or A4i adds season items, a direct call spins for 150 tickets. This happens with no "Prizes and odds" list on screen.

The value is safe: the player pays the published price, gets an item from the honest pool, and the earned-only gate still applies. Normal players have no button, so the game does not offer a paid random item without odds. I accept this as a risk, but the order of release matters. Do not ship season items (A4h, A4i) before AC7, or add a `Config.Season` open flag that `find` checks. I list this below as an outstanding item.

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| AC1 cost 150 | met | `Config.luau:1593`; `economy` spec passes |
| AC2 takes cost through `addTickets`, drops a season item | met | `WheelService.luau:84-85,109,119`; scenario "a complete season pool spins..." |
| AC3 coming soon, no ticket moves | met | `WheelService.luau:97-99`; first two scenarios |
| AC4 no cross-pool items | met | `WheelService.luau:84,109,111`; AC4 scenario |
| AC5 duplicate refund, earned-only | met | `WheelService.luau:39-43,105-108`; last scenarios |
| AC6 analytics id, other ids unknown | met | `AnalyticsEvents.luau:65,153`; `WheelRules.luau:54-68` |
| AC7 client row | not met (not built on purpose) | The pack moves it to a separate ui-designer card |

**Missing or untestable criteria**
- No criterion covers a remote call to the season wheel with no UI after season items ship (see above).
- No criterion covers a season rotation (a new `Config.Season.id`). The code handles it, but no row proves that old season items leave the pool.
- AC7 must move to its own card so the pack can close with all criteria met.

**Risk checks**
- Value safety: checked. One debit and one optional refund per spin. A refusal moves no tickets. A duplicate refund keeps the paid share (`paidUsed`).
- Remote abuse: checked. No new remote. `SpinWheel` gets one more accepted string. The server checks the type and the state (InGame, profile, temporary save, spinning). The cooldown is 3 s. A client acts only for itself.
- Persistence: no `ProfileSchema` change. One `addTickets` and one `push` per spin, as on the ticket wheels.
- Receipts and purchases: not touched. The diff keeps the paid-random gate (`ShopRestricted`, unclear counts as restricted).

**Missing tests**: none for logic. A rotation row (an item of an old season id does not drop) is optional.

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC1 `economy` | L1 | yes | yes (401 checks) |
| AC2 to AC5 `seasonwheel` | L2 | yes (`tests/scenarios/seasonwheel.scenario.luau`) | yes (40 checks) |
| AC2 to AC6 `wheel`, `analytics` | L1 | yes | yes, but the type check fails on `analytics.spec.luau:140` |
| Risk high review | review | this file | fix first |
| AC7 | L4 | no | blocked (no layout) |

Can the new rows fail? Yes for the `find` rows, the "seasonal prize" analytics row (the old list had "Seasonal", not "Season1") and every scenario. The scenarios fail if the pool or the availability check goes back to `Catalog.pool(nil)`. No for the "sink of its price" row (Minor above).

**Trends and lessons applied**: the trends brief made me check two things. These are the paid-random gate (unclear counts as restricted) and the analytics fields (no item ids or names). Quality lesson R-0021 (git compared with Studio): this review proves the repo only, not the published place. No visual change, so the design review lens does not apply.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| AC7 season row in the wheel list | It needs a fourth cabinet layout and Studio measurement | docs/cards/season-ticket-wheel.md | `measure-ui.luau` at 750x381, 401x778, 1375x1032 |
| Gate season items behind AC7 (or a `Config.Season` open flag) | Without it, a direct remote call can spin with no odds list | docs/cards/season-ticket-wheel.md | A spec row: `find(Config.Season.id)` is nil while the flag is off |
| Evidence path for AC1 to AC6 is missing | `docs/reviews/C1-economy-build.md` does not exist | docs/cards/season-ticket-wheel.md | The file exists, or the rows point to an existing file |
| `auranames.spec` fails on `MogService.luau:1816` | Another agent's uncommitted file | not this card | `lune run tests/run auranames` passes |
