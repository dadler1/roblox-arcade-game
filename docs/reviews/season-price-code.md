## Code review: 8820ab "Economy: the seasonal wheel has no price" (review)
Lane: Economy · Risk: high · Trends brief: current (review again by 2026-12-31)

Scope: the uncommitted diff of `src/shared/Config.luau` (`Config.Season.cost`), `tests/lib/economy.luau`, `tests/specs/economy.spec.luau`, `tests/specs/catalog.spec.luau` and `docs/design.md`. I did not review the other dirty files.

**Verdict:** fix first. One Blocker (format) and one Major (no card pack with a test plan). The logic is correct.

**Checks:** `scripts/check.sh --summary` fails.
- StyLua flags `tests/specs/economy.spec.luau:457-459`. This file is in this diff.
- `hudlayout.spec.luau` fails 2 checks ("wheels plate"). The cause is the dirty `src/client/WheelMenu.luau` and `src/shared/WheelLayout.luau`. They are not in this diff. The agent that holds them must fix them.
- `lune run tests/run economy`: 417 checks, 0 failed. `lune run tests/run catalog`: 1110 checks, 0 failed.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | tests/specs/economy.spec.luau:457 | StyLua wants the `label = (...):format(...)` call on one line. | The commit hook runs `scripts/check.sh` and stops the commit. | Run `scripts/check.sh --fix`, or join lines 457-459 by hand. |
| Major | (no pack) | No card pack `docs/cards/<slug>.md` for 8820ab. There are no acceptance criteria and no `## Test plan`. | A Risk high card has no written criteria. The verifier cannot mark rows. | Write the pack. Add one criterion for each spec row below and an L1 test plan row that points to `economy.spec` and `catalog.spec`. |
| Minor | tests/specs/economy.spec.luau:122-128, 141 | The three price checks run only when the `Epic` and `SuperEpic` wheels are found by id. | A rename of a wheel id skips the three checks with no failure. | Add `t.check("the Epic and Super Epic wheels exist", epic ~= nil and super ~= nil)`. |
| Minor | tests/specs/economy.spec.luau:460 | When `Config.Season.cost` is nil, `questIncome * 3 >= nil` gives a Lua error. | A future edit removes `cost`. The spec stops with an error and the other target rows do not report. | Use `type(Config.Season.cost) == "number" and ...` in `ok`. |
| Minor | tests/specs/economy.spec.luau:143-146 | The ratio band is narrow. With today's odds and refunds, the band is 113.8 to 150.2 tickets. 150 passes by 0.011 on the ratio. | Daniel picks 175 (it is between 100 and 250). The "between Epic and Super Epic" row fails, but the comment at line 129 says only "between the wheels". | Add the band to the comment at line 129, so the next editor knows 150 is the ceiling with these odds. |
| Minor | docs/design.md:128 | "The wheels cost 50, 100, 150 and 250 tickets" puts the seasonal price in the list of ticket wheels. | A reader thinks that a fourth ticket wheel costs 150. | Write "The ticket wheels cost 50, 100 and 250 tickets." |

**Mutation check (each new row can fail).** I changed the values in my head and calculated the result. I did not edit a file.
- `cost = nil`: "has a ticket price" fails. The target row gives a Lua error (see the Minor above).
- `cost = 100`: "costs more than the Epic wheel" fails. The ratio is 4.94, below the Epic ratio 5.62, so the ratio row also fails.
- `cost = 250`: "costs less than the Super Epic wheel" fails.
- `cost = 151`: the ratio is 7.457, above the Super Epic ratio 7.418. The ratio row fails.
- Season `Legendary = 4` (cost 150): the value goes to 19.25 and the ratio to 7.79. The ratio row fails.
- The affordability target: `questIncome` is about 64.2 a day (economy analysis, line 53). The row fails when `cost` is 193 or more. `cost = 200` fails. `ENFORCE_FAIR_FIRST` is `true` (economy.spec.luau:8), so the row is a hard check, not a warning.

**catalog.spec change.** The change is correct and does not hide a bug.
- The old guard was `if Config.Season.cost then`. With `cost = 150` the old block runs on an empty pool and fails 4 checks. The change is necessary.
- The new guard checks the season pool when it has one or more items. A partial pool (for example, only Common items) fails. This is stronger than the old guard, because it does not depend on the price.
- An empty pool is not checked. At runtime, `WheelRules.available` (`src/shared/WheelRules.luau:68`) returns false when a rarity with odds has no prize. A seasonal wheel that uses it stays closed. Today no season item exists (`git grep 'season = "'` in `src/shared` gives no result).
- The risk that stays: A3c must call `WheelRules.available` for the seasonal wheel. I put this in Outstanding items.

**Inline numbers.** `src/` has no new inline number. The price is in `Config.Season.cost` and the target is in `Economy.TARGETS.casualDaysPerSeasonSpin`. The spec uses `100` (percent to share) and `1e-9` (float tolerance), which are not tunables. `docs/design.md` repeats 150 and 125 as prose. That prose must change if the price changes.

**Other users of `Config.Season`.** `git grep Config.Season` finds `Catalog.luau:3` (a comment), `catalog.spec`, `economy.spec` and `wheel.spec.luau:76,106`. `wheel.spec` reads only `id` and `odds`. No server or client code reads `Config.Season`, and `WheelService` does not use it. The new `cost` field breaks nothing.

**Acceptance criteria.** There is no pack. I used the recommendations in `docs/reviews/season-wheel-price-economy.md` (lines 116-125) as the criteria.

| Criterion | Status | Where |
| --- | --- | --- |
| `Config.Season.cost` is set in tickets, between Epic and Super Epic | met | Config.luau:1582 |
| The spec checks the price order against the neighbour wheels | met | economy.spec.luau:139-140 |
| The spec checks the cost per refund value against the neighbour wheels | met | economy.spec.luau:143-146 |
| `Economy.TARGETS.casualDaysPerSeasonSpin = 3` and a target row | met | economy.luau:78, economy.spec.luau:456-461 |
| design.md records the price, the fallback and that Daniel must confirm it | met | design.md:128 |
| Daniel confirms the price | not met | Decision pending. It must go to Daniel in chat. |

**Missing or untestable criteria.** The catalog.spec change has no criterion in the analysis. No criterion says how the seasonal wheel stays hidden with an empty pool (this is A3c work).

**Risk checks (Risk high).** I checked all four. The Skill tool was not available in this session, so I did not load `roblox-security-economy` and `roblox-datastore-persistence`. The diff has no runtime code, so this has a small effect.
- Value safety: no path adds or removes tickets. No runtime code reads `Config.Season.cost`.
- Remote abuse: no remote is new or changed.
- Persistence: no `ProfileSchema` change and no new DataStore write.
- Receipts and purchases: no change. The seasonal wheel moves to tickets and is not a Robux product. A3c must keep the `PolicyService` paid-random gate if any Robux path to the wheel stays.

**Missing tests.** None for this diff. A3c needs an L2 scenario: a seasonal spin takes `Config.Season.cost` through `DataService.addTickets`, and the server refuses the spin when the pool is not complete.

**Test plan.** There is no pack, so there is no plan. The tests that exist:

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| Price order and cost per refund value | L1 | yes (economy.spec) | yes |
| Affordability target | L1 | yes (economy.spec) | yes |
| Season pool complete once started | L1 | yes (catalog.spec) | yes |
| Format and type check | L0 | yes (check.sh) | no (StyLua, economy.spec.luau:457) |

**Trends and lessons.** The trends brief is current. Its paid-random line ("`PolicyService`, unclear counts as restricted") made me check the Robux-to-tickets change. No new gate is necessary, because tickets are not Robux.

Quality lesson applied: "Ask for approvals in the chat". The price is a decision for Daniel. The diff marks it "Daniel must confirm" in Config and design.md.

**Outstanding items.**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Daniel confirms 150 (fallback 125) | Needs Daniel | (none) | Daniel's answer recorded in design.md:128 and the pack |
| A3c gates the seasonal wheel with `WheelRules.available` | A3c is not built | (A3c pack) | L2 scenario: an empty or partial season pool refuses the spin |
| `hudlayout.spec` fails 2 checks | Another agent's dirty files | (other card) | `lune run tests/run hudlayout` passes |
