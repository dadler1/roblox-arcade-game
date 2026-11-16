# Build report: fix-fizz-float-pool-tile

Commit c8af2c2 (owner `fix-fizz-tile`, 2026-11-16). Requirements R-0048 (criterion 4), R-0027.

## Change
- `src/shared/PoolLayout.luau`: `Games` gains `"FizzFloat"` (last, after Racers); `GameNames.FizzFloat = "Fizz Float"`. `PoolLayout.tiles` already reads each tile's share from `Config.Payouts.ArcadePool.Share[game]`, so Fizz Float uses `Share.FizzFloat` (20).
- `src/client/Progress.luau`: not edited. It builds and refreshes tiles from `PoolLayout.tiles` with no game list of its own.
- `tests/specs/poollayout.spec.luau`: tile count 6; Fizz Float listed, named, share is the config's 20, half at 20 and full at 19; every game in `Share` has a tile and every tile has a name and a share (criterion 3); exact card numbers.
- `tests/specs/progressui.spec.luau`: the card takes its tiles, names and rates from `PoolLayout.tiles` and types no game name.

## Fit numbers (six tiles)
| Device | Columns x rows | Grid | Card wants | Space |
|---|---|---|---|---|
| Phone landscape 750x381 (323 usable) | 3 x 2 | 120 | 284 | 323 - 32 = 291 |
| Phone portrait 401x778 | 2 x 3 | 184 | 348 | 778 - 32 = 746 |

Landscape and portrait row counts are the same as with five tiles, so the card did not grow.

## Checks
`lune run tests/run poollayout` 280 pass; `progressui` 33 pass; `economy` 411 pass. The commit hook ran `scripts/check.sh` on the tree and passed.

| Criterion | Result |
|---|---|
| 1 | met (spec) |
| 2 | met (spec, exact numbers) |
| 3 | met (spec loops `Config.Payouts.ArcadePool.Share`) |
| 4 | not mine: Studio look and `measure-ui.luau` are the verifier's |

## Flag for the PO
Criterion 4 reads "drawn icon" and "shows the used count". The five sibling tiles have neither: each is a text tile (name, then "Full rate" or "Half rate"). Fizz Float matches its siblings (same art system by construction). Adding icons or counts would be a design change to all six tiles and a criterion decision, so I did not do it. The "Half rate" state is the only used-share display today.
