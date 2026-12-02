# Preferences: economy lane

Tickets, payouts, wheels, prices, daily rewards and Robux. Read at PO session start; paste the **Brief slice** into economy-lane briefs (and into any ticket that moves a number a player earns or pays). Sources: `CLAUDE.md` (tickets, `Config`), `docs/quality-lessons.md` rows on wheels and the plus button, `docs/review-policy-odds.md`, skills `player-motivation`, `roblox-economy-balancing`, `roblox-security-economy`, `roblox-policy-compliance`.

## Brief slice

- **Everything that changes tickets goes through `DataService.addTickets`;** payout math lives in `PayoutRules` and `TicketService`; every tunable number lives in `Config`. The server is the authority; clients send inputs only.
- **Risk high** (Opus on the code review plus `roblox-dev:roblox-reviewer`, and a re-review): `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, remotes, payout paths, Robux products.
- **`economy-analyst` runs before and after** any change to payouts, daily caps, diminishing returns, boosts, wheel costs and odds, refunds, snack prices and products; the simulator report lands in `docs/reviews/<slug>-economy.md`. Fair-first targets fail the economy spec (`ENFORCE_FAIR_FIRST = true` since the B1a rebalance, `tests/specs/economy.spec.luau`).
- **Wheels show what can be won:** real prizes, rarities and odds visible; paid random items follow Roblox's rules (odds disclosure) and the ethics check for a young audience. Read `docs/review-policy-odds.md`.
- **A plus button sits wherever the ticket balance shows,** so the path of least resistance is buying more tickets; the balance readout never overlaps it and shows five to seven digits (123K).
- **No pay-to-win pressure;** rewards motivate through goals and variety (`player-motivation`), not guilt, streak loss or fake urgency.
- **A game's payout is decided from a replay** for the client-replay games (Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers): any slice that changes a rule, score or payout is Risk high.

## Rules Daniel has stated (with dates)

| Date | Rule |
| --- | --- |
| 2026-11-02 | Whenever the ticket amount is visible there is a plus button to the Robux purchase. |
| 2026-11-02 | A wheel must show its prizes and odds; a generic pinwheel is rejected. |
| 2026-11-03 | The Spin halo pulse is allowed while a first wheel is affordable (an exception he decided). |
| 2026-11-04 | The ticket readout fits tens of thousands without overlapping the plus. |

## Decisions Daniel made

- Developer products and meshes belong to the group's experience; Daniel is new to the Creator Dashboard product flow, so explain manual steps (`place-owner-and-asset-pipeline`).
- Robux and launch decisions are `Daniel: <task>` Backlog cards (cards 103 to 110 and later).

## Corrections log

| Date | Correction | Change here | Req |
| --- | --- | --- | --- |
| 2026-11-04 | (seeded from memory notes, `CLAUDE.md` and lessons rows) | whole page | none |
