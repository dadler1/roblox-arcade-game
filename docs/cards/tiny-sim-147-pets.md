# Card pack: the economy simulator counts all 147 pets and plays the 4 new games
Slug: tiny-sim-147-pets · Trends brief: n/a (tiny fix) · Date: 2026-12-02
Requirements: R-0084, R-0048
Lane: Fix (tiny-fix lane) · Product lane: economy · Risk: normal (tests only, no game code)

## Requirements covered

| Id | Why this fix serves it | Check |
|---|---|---|
| R-0084 | The Pet Book milestone numbers (P10) come from the simulator. It must count the live pool. | `lune run tests/run economy` |
| R-0048 | The pity rule numbers (P7) come from the same simulator. | `lune run tests/run economy` |

Source: `docs/reviews/audit-2026-12-02-economy.md`, finding 2.

## Change (at most 3 files)

1. `tests/lib/economy.luau`: `QUEST_ASSUMPTIONS.catalog` reads the live pool (`Catalog.pool(nil)` or the pets in `Catalog`, starter pet left out). Today it is `{ Common = 19, Rare = 18, Epic = 13, Legendary = 7 }`. The live pool is about 49/46/33/19. Update the header comment.
2. `tests/lib/economy.luau`: one new profile that plays the four new games (Mole Mallet, Bottle Splash, Snack Tray, Tower Stack) with assumptions for each.
3. `tests/specs/economy.spec.luau`: one check that the simulator catalog equals the live pool count per rarity. Update any committed expectation that the new counts change.

Also read (no change): confirm that `StationService` sends `MatchScore` for Basket Toss (score) and Tower Stack (floors). Say yes or no in the report, with the line.

## Test plan

| Check | Command | Pass |
|---|---|---|
| Catalog equals live pool | `lune run tests/run economy` | new check passes |
| New profile runs | `lune run tests/run economy` | new profile in the output, no fail |
| Whole suite | commit hook (`scripts/check.sh`) | green |

## Status

| Step | Done |
|---|---|
| Designed (this pack) | [x] PO 10, tiny-fix lane |
| Approved by Daniel | [x] 2026-12-02, PO decision in the approved audit (summary "PO decisions") |
| Built (commit hash) | [x] b75973c (catalog 49/46/33/19, profile `newGames`) |
| Verified by the verifier lane | [ ] |
