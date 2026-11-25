# Card pack: the seasonal wheel as a 150-ticket wheel (A3c)

Slug: season-ticket-wheel. Trello card 654388 (also 8820ab for the price). Lane: Economy. Risk: high (WheelService spends tickets). Owner: c1-batch.

## Summary
The seasonal wheel is a ticket wheel. It costs `Config.Season.cost` tickets, never Robux. It rolls only from the season pool (`Catalog.pool(Config.Season.id)`). It stays shut while that pool misses a rarity. Daniel must confirm the price of 150 tickets (`docs/reviews/season-wheel-price-economy.md`).

## Acceptance criteria
- [x] AC1 `Config.Season.cost` is 150 (built in commit a31ce70, card 8820ab).
- [x] AC2 `SpinWheel` with `Config.Season.id` takes `Config.Season.cost` tickets through `DataService.addTickets` and drops a season item.
- [x] AC3 The spin refuses with "This wheel is coming soon." while the season pool is empty or misses a rarity. No ticket moves.
- [x] AC4 The ticket wheels never drop a season item. The season wheel never drops a ticket-pool item.
- [x] AC5 A duplicate refunds by rarity (`Config.DuplicateRefunds`). A restricted account can spend only earned tickets.
- [x] AC6 The wheel analytics list takes the season id. Other ids stay "Unknown wheel."
- AC7 [ui] REPLACED by card `docs/cards/season-wheel-cabinet.md` (R-0056). The season cabinet is always in the wheel list. It is shut while the season pool misses a rarity or the season is closed.

## Not built (AC7)
The wheel list (`WheelMenu`, `WheelLayout`) has a fixed layout of three cabinets (`Cab1` to `Cab3`). A fourth cabinet needs a new layout on phone landscape, portrait and tablet. It also needs a Studio check on each size, and `UI.luau` for the colour. No season item exists yet (cards A4h and A4i), so the row would stay hidden today. The UI work is a separate ui-designer card. The server side is ready for it: `WheelRules.find`, `WheelRules.seasonWheel` and `WheelRules.available(Catalog.pool(Config.Season.id), Config.Season.odds)` decide the row.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 | L1 | `lune run tests/run economy` (price rows) | `docs/reviews/C1-economy-build.md` | pass |
| AC2, AC3, AC4, AC5 | L2 | `lune run tests/run --layer L2 seasonwheel` | same | pass |
| AC2 to AC6 | L1 | `lune run tests/run wheel` and `lune run tests/run analytics` | same | pass |
| Risk high: review | review | `code-reviewer` agent (Opus) | `docs/reviews/season-ticket-wheel-code.md` | see review |
| AC7 | L4 | `scripts/studio/measure-ui.luau` at 750x381, 401x778 and 1375x1032 | not run | blocked (no layout yet) |

## Hand-off
- Done: server spin, rules, analytics, specs.
- Open: AC7 (the wheel list row and the season colour).
- Not verified: no Studio run.
