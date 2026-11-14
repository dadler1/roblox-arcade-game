# Build hand-off: R-0047 board payouts (phase P1 of progression-without-a-wall)

Owner id `board-payouts`, 2026-11-14. Risk high (payout path): the plan is an Opus review of this diff by the PO.

## What changed

| File | Change |
|---|---|
| `src/shared/Config.luau` | `Config.Payouts` wins only: Checkers 7 to 10, Mancala 7 to 10, FourInRow 9 to 13, SpellVolley 6 to 9; a comment records R-0047. `forfeitWin`, `draw`, `VersusDailyCap`, every solo cap and `DiminishingReturns` untouched. |
| `tests/specs/economy.spec.luau` | New "Board wins" block: exact win values, draws and forfeit wins unchanged, every cap unchanged (solo 90, versus 60, each solo cap 20, repeat-opponent steps), collusion ceilings (pair 120, hub 60, always-winning colluder exactly 60 a day, friend pair at most 60), minutes to the versus cap printed and asserted at least 50. |
| `tests/scenarios/tickets.scenario.luau` | Three rows (a new opponent pays in full; boosted and reduced; after the boost ended) clear the versus counter before the measured match: five wins at the new rates reach the 60 cap by themselves, which made them measure the cap instead of the repeat-opponent rule. Helper `clearVersusCap`. The dedicated cap scenario is unchanged and passes. |
| `docs/design.md` | Economy rules: new "Board game wins" bullet (decided 2026-11-13); pack-size sentence corrected from "10 to 12 days" to 5.1 days (300 tickets) and 1.7 days (100 tickets), 7.8 and 2.6 for play alone. |
| `docs/reviews/economy-board-payouts.md` | Before and after simulator numbers. |
| `docs/cards/progression-without-a-wall.md` | Status row and Hand-off "Done" for P1. |

No Robux product, pack size, `PayoutRules` or `TicketService` code changed. Nothing hard-codes the old numbers elsewhere (`HowToPlay` reads `Config.Payouts`).

## Results (details in the economy report)

- New player first Basic spin 14 to 13 min (target 14); at 0.6x skill 19 to 16; solo-hint 6 unchanged.
- Board gamer 34.5 to 49.5 a day, Basic spin at 50 min instead of 69. Casual 38.5 to 43.5.
- Versus cap: board-only play reaches it after about 55 minutes (was 78). Pair ceiling with the cap 120, hub 60, solo 90: unchanged. Uncapped pair figure 126 to 186, so the cap is what holds.

## For the reviewer

- Look at the `clearVersusCap` edits in `tickets.scenario.luau`: they are the only test changes that loosen anything. Alternative: lower the number of repeat wins in those rows.
- Friends who only play each other now earn 49.5 a day (was 33.8), still under 60.
- P2 must use the new baselines (casual 43.5, board gamer 49.5): AC8 and the pack's P2 economy table cite 38.5 and 34.5.

## Unverified

- All figures are simulator output from `Economy.ASSUMPTIONS`, not telemetry.
- No Studio run (none needed: pure config and specs). Full suite green when committed (the commit hook runs it).
