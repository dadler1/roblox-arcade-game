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

The docs do not list specific regions, so restriction is decided per player by the API only. Nothing in the code names a country.

Left for the publish checklist (`roblox-release-operations`): declare paid random items in the experience's maturity questionnaire, and re-read this page right before publishing because the rules change.
