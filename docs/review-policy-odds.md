# Paid random items re-check (P0-3, 2026-11-01)

Checked against https://create.roblox.com/docs/production/monetization/paid-random-items on 2026-11-01.

| Requirement | Where it lives | Status |
| --- | --- | --- |
| Odds rounded to 4 or more places past the first non-zero digit | `Config.OddsPlaces = 4`, `WheelRules.formatPercent` (commit 66c68a5), `wheel.spec.luau` | Done, no change needed |
| Rounding disclaimer next to the odds | `Menus.luau` ("Odds are rounded, so the odds shown may not add up to exactly 100%.") | Done |
| Every outcome and its odds shown before a spin, including spins bought with Robux tickets | "Prizes & odds ›" button on each wheel, per-prize list | Done; the label is descriptive (not a bare icon) |
| Remaining odds updated when a prize can only be won once | `WheelRules.available` | Done |
| Restricted players (`ArePaidRandomItemsRestricted`) get a treatment | `ShopRules.restrictedFrom` fails closed; `ShopService` closes ticket packs; `WheelService` and `TicketWallet` let restricted players spin only with earned tickets | Done; matches the "free earnable path" treatment in the docs |
| Trading of paid outcomes (`IsPaidItemTradingAllowed`) | The game has no trading | Not applicable; any future trading card must check it |
| Odds-boosting items explain their numeric effect | No boosts sell odds changes | Not applicable |
| Probability modifier (pick meter) | `Config.Pity`, `shared/PityRules`, `WheelService` (card fair-claws, R-0048 criterion 3; `docs/reviews/fair-claws-economy.md`) | Done (re-review 2026-12-02, before P2 ships). The rule and its numbers (from `Config.Pity`) are on the Prizes & odds list of every ticket claw, with the player's points and pick, and "This play: <pet> 100%." when the next play fills the meter (`PityRules.nextPlay`). The odds list keeps the published odds for every other play. Re-check with the P3 screenshots. |
| Meter points come only from tickets spent on a ticket claw (bought and earned tickets count the same) and counted games (`PlayDailyCap` a UTC day) | `PityRules.spinPoints`, `PityRules.addPlay`, `WheelService.onMatch`; `pity.spec` checks that no `Config.Products` entry, perk or `ShopService` line adds points | Done. No product, boost or perk adds points; the season claw adds none |
| Worst case for a chosen Legendary | `MeterSize` tickets (4,000, about 1,714 R$ at the Medium rate); the meter prize is never a duplicate and never announced (`WheelRules.shouldAnnounce`) | Done |
| Restricted players and the meter | `WheelService` restricted path: earned tickets only; the meter works the same | Done |
| The meter is not in the shop and has no buy prompt, countdown or loss word | P3 UI (`WheelMenu`, `Menus.openPrizes`); no Plus next to the meter | Done in code; re-check with the P3 screenshots |
| Trading of meter prizes | The game has no trading | Not applicable; a future trading card must check it |

The docs do not list specific regions, so restriction is decided per player by the API only. Nothing in the code names a country.

Left for the publish checklist (`roblox-release-operations`): declare paid random items in the experience's maturity questionnaire, and re-read this page right before publishing because the rules change.
