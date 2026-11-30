## Code review: launch shop audit, Robux ticket packs (review)
Lane: launch audit · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: open safe. The code has no Blocker and no Major. Before launch, Daniel must do two checks on the Creator Dashboard (see Outstanding items).

**Checks**: `lune run tests/run shop`: PASS, 298 checks (`shop.spec` 75, `shop.scenario` 223). `lune run tests/run catalog`: PASS, 1264 checks. `lune run tests/run receipt`: PASS, 12 checks. I did not run the full `scripts/check.sh` because this audit changes no code.

### 1. Release gate (G6)
- `src/server/ShopService.luau:33-41`: `SHOP_CLOSED` is true only when a ticket-wheel item has `test = true`. `src/shared/Catalog.luau` has no `test = true` item. The only match is the comment on line 24. Thus live servers sell packs with today's catalog.
- The ticket pool has 150 items and no item has a `season`. The `add({ ... })` lines that state a rarity give Common 57, Rare 41, Epic 29 and Legendary 14. Nine multi-line entries make up the rest. This is much more than the 30 items that G6 asks for.
- `tests/specs/catalog.spec.luau:66-70` checks that the ticket pool has 2 or more prizes for each rarity. It passes. G6 is met.

### 2. ProcessReceipt path for ticket packs (G11)
| Check | Result | Where |
| --- | --- | --- |
| Idempotency | Met. The PurchaseId is recorded in `profile.receipts` with the grant and with no yield between them. A redelivery returns "already", saves, and then confirms. | `ReceiptRules.luau:30-39`, `ShopService.luau:129-147` |
| Grant goes through `DataService.addTickets` | Met. `ShopRules.grantFor` refuses NaN, infinite, zero or negative amounts. | `ShopService.luau:110-122`, `ShopRules.luau:67-78` |
| Save before `PurchaseGranted` | Met. A failed `DataService.save` returns `NotProcessedYet`. | `ShopService.luau:142-146` |
| Profile not saveable (temporary, lost lock, released) | Met. Returns `NotProcessedYet` before the grant. | `ShopService.luau:130-134`, `DataService.luau:173-176` |
| Player left or not loaded | Met. `GetPlayerByUserId` nil or `waitFor` nil returns `NotProcessedYet`. Roblox delivers the receipt again at the next join. | `ShopService.luau:150-153`, `DataService.luau:164-169` |
| Player leaves during the receipt | Met. A non-final save for a leaving player returns false, so the result is `NotProcessedYet`. If the final save holds the receipt id, the next delivery returns "already" and does not grant again. | `DataService.luau:306-309` |
| Unknown product id | Met. It logs a warning and returns `NotProcessedYet`. No grant. | `ShopService.luau:154-158` |
| Restricted accounts | Met. `buy` refuses when `PolicyService` says restricted or the result is unclear. `GetShop` lists every pack as disabled. The paid-ticket wheel gate counts an unknown attribute as restricted. | `ShopService.luau:92-97`, `ShopRules.luau:16-18`, `WheelService.luau:103-106` |
| `Config.Products` | Met. TicketsSmall: id 3724359636, 100 tickets, 50 Robux. TicketsMedium: id 3724360225, 350 tickets, 150 Robux. | `Config.luau:2432-2435` |
| Dev fake receipt | Studio only. `DevCommands.run` and `start` refuse outside Studio. | `DevCommands.luau:1079-1093` |

### 3. Other products that open with the shop
None. The only developer products are the two ticket packs. The code has no game pass, premium, bundle or subscription prompt (`PromptProductPurchase` occurs only at `ShopService.luau:104`). Only `ShopService.luau:175` sets `ProcessReceipt`.

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `src/server/ShopService.luau:135-145` | The grant is applied in memory before the save. If the server loses the data lock between the grant and the save, the player can spend the tickets in this visit. The next join then grants the same receipt again. | A DataStore lock is taken by another server during a purchase. The player keeps up to 350 tickets two times. This is rare and the value is small. | Accept for launch. Later, keep the paid tickets locked until the save succeeds, or log the case. |
| Minor | `src/server/ShopService.luau:84-106`, `src/shared/Net.luau:104` | `GetShop` and `BuyProduct` have no rate limit. `priceOf` does not cache a failed `GetProductInfo`. | A client spams `GetShop`. Each call does 2 `GetProductInfo` requests and can use up the server budget for price lookups. A `BuyProduct` spam only opens prompts for that same player. | Add a short per-player throttle, or cache a failed price lookup for some seconds. |
| Minor | `src/server/ReceiptRules.luau:17-21`, `Config.luau:330` | Only the last 50 purchase ids are kept. | A player makes more than 50 purchases, and Roblox then delivers a very old receipt again. The receipt is granted a second time. This is not probable. | Accept. |

**Risk checks** (Risk high): I ran value safety, remote abuse, persistence and receipts and purchases.

Value safety: one rare case with a lost lock (Minor 1). Remote abuse: `ShopRules.productEnabled` checks types and state. No rate limit exists (Minor 2).

Persistence: `receipts` has a default in `ProfileSchema.luau:85`. Receipts: the receipt is idempotent. The save occurs before `PurchaseGranted`. The code obeys the policy gate.

**Trend that changed what I checked**: "paid-random gating uses `PolicyService` with unclear counting as restricted". I checked `ShopRules.restrictedFrom` and the wheel attribute check. Both count an unclear result as restricted.

**Quality lessons applied**: none apply. The rows are about visuals. This audit has no visual change. Thus I did not use the design review lens.

**Missing tests**: none for the code paths above. `shop.scenario` covers the receipt path with fakes.

**Outstanding items**
| Item | Why not closed | Check that closes it |
| --- | --- | --- |
| Confirm on the Creator Dashboard that ids 3724359636 and 3724360225 are developer products of this universe, at 50 and 150 Robux | Only the dashboard or a live server can show it. `ShopService.start` writes a warning on a price mismatch (`ShopService.luau:188-199`). | Daniel looks at the dashboard, or reads the server output after publish for the "costs R$" warning |
| One live test purchase (G11 ST-11) | A Daniel decision | Daniel buys the Small pack and sees +100 tickets once, also after a rejoin |
