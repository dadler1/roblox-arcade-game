# Build report: C1-economy

Owner: c1-batch. Date: 2026-11-23. Offline only: no Studio, no Trello, no push.

## Result by card
| Card | Status | Commit |
|---|---|---|
| 8820ab Season wheel price | DONE (Daniel must confirm 150) | a31ce70 |
| e5edfe R-0047 Test plan row | DONE | 755ee2b |
| c62c7a A3d inert boost code | PARTIAL | f127e32 |
| f3430a AR1 registry and SoloReplay | DONE | 774e041 |
| 654388 A3c season ticket wheel | PARTIAL | 59e8c12 |

## 8820ab: price of the season wheel
- Config.Season.cost is 150 tickets. The economy analyst checked it (`docs/reviews/season-wheel-price-economy.md`). The fallback price is 125.
- New rows in `economy.spec` check four facts. The price exists. It lies between the Epic and Super Epic prices. Its refund-value ratio lies between theirs. A casual player with quests earns one spin in 3 days.
- `catalog.spec` now checks the season pool only once it holds an item. Before, any price made it fail.
- `docs/design.md` names the price.
- Review: `docs/reviews/season-price-code.md`. I fixed all findings.
- Decision for Daniel: do you confirm 150 tickets for the season wheel?

## e5edfe: Test plan row
- Added the R-0047 row to the Test plan of `docs/cards/progression-without-a-wall.md`.

## c62c7a: A3d inert boost code
- Removed: the boost argument of `PayoutRules.amount`, the boost helpers in `TicketService`, `boostUntil` in the Profile type, the defaults, the client push, `State` and the 2x badge in `Main.client`. Removed the boost scenarios and the `arcadeGrinderBoosted` simulator row.
- Old saves with `boostUntil` still load. `reconcile` ignores the field. `extras` keeps it. Two spec rows prove it.
- Not done: `Config.BoostMultiplier` and `Config.BoostSeconds` (Config.luau lines 681 and 682). Another agent (b-batch) kept a claim on `src/shared/Config.luau` for the whole session. Nothing reads these keys now. The next session must delete them (a 2-line edit) and add a spec row that `Config.BoostMultiplier` is nil. Do not touch the racer keys at about line 916.
- Review: `docs/reviews/remove-ticket-boost-code.md`. No Majors. The 3 stale-text Minors are fixed.

## f3430a: AR1 registry and SoloReplay
- New `src/shared/GameRegistry.luau` (kind and payout kind for each game), `src/server/GamePayouts.luau` (payout and results card of each solo cabinet) and `src/server/SoloReplay.luau` (the shared base).
- `StationService.payout` has no branch for a solo game now. The five solo server modules extend the base.
- The `GameModules` and `GameUIs` tables keep their literal lines, because `gamekit.spec` reads them.
- Changed specs: `replaycontract` (new checksums, and the base is pinned too: this is the approved X-card for those files), `gamecopy` and `bumpernoreward` (they read the moved text). New spec: `gameregistry` (5 mutations, all caught).
- The pack is `docs/cards/game-registry-solo-replay.md`. Review: `docs/reviews/game-registry-solo-replay-code.md`. The review found no behaviour change.
- Not verified: no Studio run of a solo round.

## 654388: A3c season ticket wheel
- Server side done. `SpinWheel` with `Config.Season.id` takes `Config.Season.cost`, rolls from the season pool and stays shut when the season pool has no item of one rarity. Duplicates and the earned-tickets rule work as on the ticket wheels.
- New: `WheelRules.find` and `WheelRules.seasonWheel`, the season id in the analytics wheel list, the L2 scenario `seasonwheel` (7 scenarios, 6 mutations caught).
- Not built (AC7): the wheel list row, "Prizes & odds" for the season and `UI.Colors.Season`. The wheel list has three fixed cabinets. A fourth cabinet needs a new layout and a Studio check on three screen sizes. Open question: should the season wheel be a fourth cabinet, or replace the Basic cabinet while a season runs?
- Risk to close before A4h or A4i: a client can call `SpinWheel` with the season id before the row exists. Today it always refuses, because the season pool is empty. When season items arrive, the row (with its odds list) must ship first, or a flag must gate `WheelRules.find`.
- Review: `docs/reviews/season-ticket-wheel-code.md`. I fixed the Blocker (a global in `analytics.spec`) and the Minor.

## Leftovers (each needs its own Backlog card)
1. Delete `Config.BoostMultiplier` and `Config.BoostSeconds`, and add the nil spec row (another agent kept a claim on Config.luau).
2. Build the season row in the wheel list (ui-designer card, then build, then Studio check) and `UI.Colors.Season`.
3. Daniel: confirm the price of 150 tickets.
4. Update the Config comment above `Config.Season` ("There is no seasonal wheel until A3c"). another agent kept a claim on Config.luau.
5. Verifier: run one solo round of each of the five cabinets in Studio (AR1).

## Other notes
- The commit check stayed red for long periods because of other agents' files (`MogService`, `UI`). I committed only when it was green.
- `remoteguard.scenario` failed once when two checks ran at the same time (a 10 Hz timing test). It passes alone.
