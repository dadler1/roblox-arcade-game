## Code review: medium-pack-bonus, commit 139feaa (review)
Lane: economy · Risk: high · Trends brief: current (review again by 2026-12-31)
Requirements: R-0065

**Verdict:** ready. No Blocker and no Major. Two Minor items and two outstanding items (A2 Studio captures, A4 Trello card) stay open for other lanes.

**Checks:** `scripts/check.sh --summary` passed: 231446 checks, 0 failed, 201 spec files. `lune run tests/run shop` passed (298 checks). `lune run tests/run menulayout` passed (247 checks).

**Skills:** the session has no Skill tool. Thus `roblox-security-economy` and `roblox-datastore-persistence` did not load. I did the Risk high checks by hand from the code (see Risk checks).

**Trends:** the guidance line "paid-random gating uses `PolicyService` with unclear counted as restricted" made me trace the restricted path to the new tag. A restricted account gets `enabled = false` on every pack, so `bestValue` and `bonusTickets` return nil and no tag shows.

**Quality lessons applied:** "visuals at the bar of top games" and "copy that is true and clear" (2026-11-25). The tag text states a true number. The width check covers it. The captures belong to `ui-reviewer`. The venue aesthetic map does not apply: the Shop is a screen window, not a venue zone.

**Design review lens:** the only visual change is the tag text. The tag keeps its Accent plate, outline and padding. The words state a fact with no urgency and no countdown, as the PO decision asks. The text clip check at 3 sizes needs Studio (A2).

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `tests/specs/menulayout.spec.luau:246` | The tag width check uses the literal strings `"Best value"` and `"+50 bonus"`. It does not get the text from `WindowLayout.bonusTickets` and the live `Config.Products`. | A later Config change gives a bonus of 1,000 or more. The tag becomes `+1,000 bonus` (12 characters) and can clip on 750x381. The spec stays green. | Make the tag string from `bonusTickets` on the live products and `UI.formatNumber` rules, then measure that string. |
| Minor | `docs/cards/medium-pack-bonus.md:27-53` | The pack Status table and the Test plan are not updated after the build. "Built" is not ticked, every Test plan row says "open", and the A2 evidence path says "to be set by the builder". | The verifier lane cannot find the commit hash or the evidence paths in the pack. | The main session records `139feaa`, the test results above and the A2 capture path in the pack. |

### Acceptance criteria

| Criterion | Status | Where |
|---|---|---|
| A1: Medium gives 350 tickets for 150 Robux, Small 100 for 50 | met | `src/shared/Config.luau:2433-2434`; `tests/specs/shop.spec.luau:99-100` |
| A2: only Medium shows `+50 bonus`, no clip at 750x381, 401x778 and 1375x1032 | met in code, needs Studio for clips | `src/client/Menus.luau:1051,1155`; `tests/specs/shop.spec.luau:162-164` (Medium 50, Small nil). Clip check needs the captures. |
| A3: a Medium purchase grants 350 through `DataService.addTickets` | met | `tests/scenarios/shop.scenario.luau:47-66` (one call, amount 350, balance, `paidTickets` and the save). Path: `ShopService.luau:110-121` gives `grant.tickets` from Config to `DataService.addTickets`. |
| A4: a `Needs Human` card asks Daniel to check the dashboard text for Medium | not met in this commit | No Trello card id in the commit or the pack. This is a close-out item, not a code item. |

### Missing or untestable criteria
- No criterion covers the "Best value" fallback text, that is, a best pack with a bonus under 1 ticket. The spec covers it (`shop.spec.luau:167`). The pack does not name it.
- No criterion says that a receipt for Medium bought before the release grants 350 when it arrives after the release. The economy report item 6 accepts this. The code grants from Config at receipt time. This is correct.
- No criterion pins the largest pack at about 6 days of casual play. The economy report recommends an optional spec in `tests/specs/economy.spec.luau`. It is not built.

### Risk checks (Risk high)
- **Value safety:** checked, and the grant path did not change. `ShopRules.grantFor` (`ShopRules.luau:70-81`) returns `product.tickets` (350) only when it is finite and above 0. `grantProduct` makes one call to `DataService.addTickets` (`ShopService.luau:121`). A refused call returns false. Then `ReceiptRules.apply` records nothing and the receipt is `NotProcessedYet`. The new scenario proves one call with 350.
- **Remote abuse:** checked. No remote is new or changed. `BuyProduct` still takes only a key. The server looks up the amount in Config. The client tag value is display only, and the server never reads it.
- **Persistence:** checked. `ProfileSchema` did not change. The save write count did not change: one save for each receipt, as before.
- **Receipts and purchases:** checked. `ReceiptRules.apply` records the `PurchaseId` with the grant and does not yield. `DataService.save` runs before `PurchaseGranted` (`ShopService.luau:139-146`). The existing duplicate-delivery scenario covers the shared path. The commit does not change the `PolicyService` gate (`ShopRules.restrictedFrom`, unclear counts as restricted). Restricted accounts see no packs and no tag.

### `WindowLayout.bonusTickets` (`src/shared/WindowLayout.luau:185-202`)
- It returns nil unless the key is the `bestValue` pack. Thus Small and a tie never get a number.
- The base rate is the best rate of the other packs on sale (enabled, price above 0, tickets above 0). Thus the tag never counts against a worse pack (the `ladder` test gives 40, not 70).
- `math.floor` with `1e-9` rounds down. The `1e-9` only absorbs float error on whole-number results. Today 350 - 150 x 2 = 50 exactly.
- The tag uses the live dashboard price (`product.price`). If the dashboard price drifts, the tag follows the real price, not Config. The tickets come from Config, which is the amount the server grants. Thus the tag cannot claim more than the player gets.
- It is pure, has no `math.random` and no `pairs` order (it iterates `order`).

### Missing tests
- None for the logic. Optional: the economy spec ceiling from the economy report (largest pack at most 6 days of casual play).

### Test plan

| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 `lune run tests/run shop` | L1 | yes (`shop.spec.luau:90-100`) | yes |
| A2 Shop captures at 3 sizes | L4 | no (for the Studio agents) | not run |
| A3 purchase grant scenario | L2 | yes (`shop.scenario.luau:47`) | yes |
| A4 Trello card id | manual | no | not applicable |

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| A2 Shop captures at 750x381, 401x778 and 1375x1032 | needs Studio | `docs/cards/medium-pack-bonus.md` | `ui-reviewer` Part 1 captures show `+50 bonus` on Medium only, with no clip |
| A4 `Needs Human` card: Daniel checks the dashboard text for Medium | a Trello write by the main session | `docs/cards/medium-pack-bonus.md` | the card id is in the pack |
| Tag width check from live Config (Minor 1) | a test change, out of this review | `docs/cards/medium-pack-bonus.md` | `menulayout.spec` measures the string that `bonusTickets` gives |
| Optional largest-pack ceiling spec | recommended by the economy report, not built | `docs/reviews/r0065-medium-bonus-economy.md` | `economy.spec.luau` fails when the largest pack is above 6 days of casual play |
