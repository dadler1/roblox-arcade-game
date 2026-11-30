# R-0065 economy report: bonus tickets on the Medium pack

Trends brief: `Review again by` is 2026-12-31, so it is still current. The trend "model spending as weak, keep fair-first pricing" shaped the choice. I picked the smallest bonus that is clear.

## Verdict
- Meets fair-first targets: **yes**. Payouts, caps and wheel prices do not change. Every profile keeps its tickets a day and its first-spin times.
- Safe against farming: **yes**. A pack is a purchase, not a payout. The receipt rule (one grant for each PurchaseId) does not change.
- Condition: five checks in the specs and two docs must change (see "Changes").

## Recommendation
**Keep 150 R$ and give 350 tickets** (was 300). No dashboard change: the price stays 150 and `ShopService` will not warn at startup.

`Config.Products.TicketsMedium`: `tickets = 350, robux = 150`.

| | Small | Medium before | Medium after |
| --- | --- | --- | --- |
| Tickets / Robux | 100 / 50 | 300 / 150 | 350 / 150 |
| R$ per ticket | 0.500 | 0.500 | 0.429 (14% cheaper) |
| R$ per Basic spin | 25.0 | 25.0 | 21.4 |
| Bonus | none | none | +50 tickets (+16.7%) |
| Basic spins | 2 | 6 | 7 |
| Days of casual play (43.5 a day, alone) | 2.3 | 6.9 | 8.0 |
| Days of casual play (64.2 a day, quests and gift) | 1.6 | 4.7 | 5.5 |

Why 350 and not 400 (+33%, 8 Basic spins, 9.2 days alone):
- 350 adds exactly one Basic spin. The bonus is easy to explain and easy to check.
- 350 stays near the design limit "largest purchase about 5 days of casual play with quests and the gift" (5.5 days). 400 gives 6.2 days.
- Both are multiples of 50, so the rule "whole Basic spins" still holds. Every wheel cost (50, 100, 150 Season, 250) divides into 350 with no leftover that is smaller than a Basic spin.
- If Daniel wants a bigger bonus, 400 also passes every check in this report.

A lower price (300 tickets for 135 R$) is worse: it needs a dashboard change, and 135 R$ is not a round price.

## Simulator
`lune run tests/run economy`: 401 checks pass, no change. The simulator does not model pack purchases (no `Products` or `robux` in `tests/lib/economy.luau` or `economy.spec.luau`). All profile numbers stay as they are:
new player first session 48.0 a day, first Basic spin at 13 min; casual 43.5 a day, Basic at 27 min; grinder and scripted farm 90.0 a day (the solo cap). Tickets a day and first-spin times: before = after for every profile.

## Findings
1. **Minor.** Earn versus buy. One Medium pack now equals about 8.0 days of casual play (was 6.9). Free play still reaches a Basic spin every 1 to 2 days. Robux stays a shortcut.
2. **Minor.** The Shop already shows a "Best value" tag when one pack gives strictly more tickets for each Robux (`WindowLayout.bestValue`, `Menus.luau` line 1049). After this change the tag shows on Medium with no code change. This is true, not a decoy: two real packs, one volume discount, no countdown, no "limited" word.
3. **Major (docs).** `docs/design.md` lines 93 to 96 say "one flat rate ... no best value badges" and "largest single purchase (300 tickets)". Daniel's R-0065 choice replaces this. Update the lines, or the next review will report a false failure.
4. **Minor (progression).** `docs/reviews/policy-progression-wishlist-draft.md` line 32 and `docs/cards/progression-without-a-wall.md` AC19 say "flat 0.5 R$ a ticket, no extra for Robux". The meter counts tickets, so a Medium buyer fills 16.7% more meter for each Robux. No product sells points, so AC19 (nothing sells points, fills or targets) still holds. The AC19 words "flat 0.5 R$" need a change, and the PO must confirm that bought bonus tickets fill the meter (decision 7 in that pack).
5. **Minor (dashboard).** The Creator Dashboard description for `TicketsMedium` (id 3724360225) can say "300 tickets". Daniel must check it. The buy prompt shows the dashboard text. A wrong number there is a false statement to a child. I could not read the dashboard.
6. **Minor.** `ShopService` grants `grant.tickets` from `Config.Products` at receipt time. A receipt that arrives after the change grants 350. This is correct, and it is the same for any pack change.

## Changes (main session makes them; I changed no code)
- `src/shared/Config.luau` line 2432: `tickets = 350`. Rewrite the comment on lines 2425 to 2429 ("One flat rate of 0.5 R$ per ticket"): Small is 0.5 R$ a ticket, Medium is 350 for 150 R$, each pack is a whole number of Basic spins.
- `tests/specs/shop.spec.luau`:
  - line 90: the check "costs 0.5 R$ a ticket" fails for Medium. Check Small = 0.5. For Medium check `robux / tickets` is below 0.5 and at least 0.4, so a bonus above 25% fails the spec.
  - line 152: change "today's two packs have no badge" to expect `"TicketsMedium"`.
  - line 120: only if the tag text changes (see label).
  - line 81 comment: "a flat 0.5 R$ per ticket".
- `tests/specs/menulayout.spec.luau` line 246: `tagW` uses the text "Best value". Update it if the tag text changes (see label).
- Add to `tests/specs/economy.spec.luau` (optional, recommended): the largest pack divided by the casual rate with quests and the gift is at most 6 days. This fails if someone adds a large bonus later.
- No change in `tests/specs/wallet.spec.luau`, `tests/scenarios/*` or `AnalyticsEvents`: they read `Config.Products` or use Small.
- Docs: `docs/design.md` lines 93 to 96 and 246; AC19 in `docs/cards/progression-without-a-wall.md`.

## Shop label
Keep the line `+350 tickets` (it follows `product.tickets`). Change the text in the tag `BestValue` from "Best value" to:

**`+50 bonus`**

- 9 characters, one less than "Best value", so it fits where the existing layout model already fits the tag. Width check at 750x381: words column 260 px, the tickets text 112 px, gap 8, tag 9 x 8 + 16 = 88 px, total 208 px. At 401 wide the Buy button goes under the name and the column is 293 px.
- It names an exact number, so a child can check it: 350 = 300 + 50.
- Alternative if Daniel prefers a percent: `+17% bonus` (10 characters, same width as today). 50 / 300 is 16.7%, so "17%" is rounded up. I prefer the exact number.
- Do not use "Best deal", "Hot", "Limited", "Save", "Only" or a countdown.

## Ethics check
| Line | Result |
| --- | --- |
| No loss-framed pressure, no countdown | pass |
| Purchases separate from play | pass (the Shop opens only from the ticket counter) |
| No decoy pricing, no confusing price | pass, with a note: a plain volume discount, both packs shown at their real price, no third tier |
| No pay-to-win | pass (tickets buy cosmetic spins only) |
| Paid random items | pass (restricted accounts see no packs; the odds screen does not change) |
| Works for a 9-year-old with no Robux | pass (earning does not change) |
| Cap on spending pressure | pass (+16.7%, no whale tier, no pack above 5.5 days) |

## Assumptions
- The casual rates (43.5 and 64.2 a day) come from `Economy.ASSUMPTIONS` and `QUEST_ASSUMPTIONS`. They guess how well an average player scores. Measure with the `economy` event (sources by SKU `Play_<game>`, `Quest_*`) over the first 28 days.
- The model has no purchase behaviour. I cannot say if 17% changes how many players buy, or which pack. Measure: purchase count and share of Small versus Medium (`purchase` SKU events), buyers' share of players, and the days between a buyer's purchases. If the Medium share is under 20% of purchases or the buyers' share is under 1%, then a bonus is not the lever (trend: spending is weak).
- I did not check the dashboard description (finding 5).
