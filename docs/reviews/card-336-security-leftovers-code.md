## Code review: card 336, security leftovers (review)
Lane: Fix (no card pack) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. The logic is correct and safe. Two spec files fail the StyLua format check, so `scripts/check.sh` fails.

**Checks**
- `lune run tests/run` (whole suite): 224292 checks, 0 failed, 188 spec files, 19.9 s.
- `scripts/check.sh --summary`: tests pass, but the format check fails. `stylua --check` names `tests/specs/remoteguard.spec.luau` and `tests/specs/replaycontract.spec.luau` from this card.
- Scope: the nine files the caller named. The other dirty files are not part of this review.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | `tests/specs/remoteguard.spec.luau:108`, `:110-111` | StyLua wants to wrap the long `for ... in { ... } do` line. Lines 110-111 also have a different line ending from the rest of the CRLF file. | The commit hook runs `scripts/check.sh`. The hook stops the commit. | Run `scripts/check.sh --fix` (or `stylua` on these two files). Keep the file CRLF. |
| Blocker | `tests/specs/replaycontract.spec.luau:33` | The new comment line has a different line ending from the rest of the CRLF file. StyLua flags it. | The same as above: the commit hook stops the commit. | The same fix. The `HEAD` version of this file passes the format check. |
| Minor | `tests/specs/remoteguard.spec.luau:108` | The spec lists the limiter names by hand. It does not find them in the source. | A third `RemoteGuard.limiter` in `StationService` without a `:clear(player)` call passes this spec. The bucket table then grows for each player that leaves. | Collect the names with `source:gmatch("local (%w+) = RemoteGuard%.limiter")` and check each one. Read every file in `src/server` that requires `RemoteGuard`. |
| Minor | `tests/specs/remoteguard.spec.luau:110-111` | The check reads only the first `PlayerRemoving:Connect(function(player)` and only the 400 characters after it. | A longer handler can push a `:clear` call past 400 characters. The spec then fails although the code is correct. This is a false alarm, not a hole. | Read to the matching `end)`, or use a larger window. |
| Minor | `src/shared/Config.luau:1616` | `Open` is PascalCase. The other keys of `Config.Season` (`id`, `name`, `cost`, `odds`) are lowercase. | No failure. A later reader can write `Config.Season.open` by mistake. Then `find` stays closed and nobody sees an error. | Use the same case as the table. Change the spec and the scenario at the same time. |

### What I checked

**1. Snake turn step (`src/server/Games/Snake.luau:63`)**
- A fractional step (2.5) is now dropped. Before this change, it went into `self.turns` (2.5 is in the range `> sim.step` and `< sim.step + 10000`). The replay never reads that key, so this was only junk in a table. It was not a value exploit.
- NaN: `NaN % 1` is NaN, and NaN is not equal to 0. The range check already dropped NaN before this change.
- Infinity: `math.huge % 1` is NaN. The range check already dropped it.
- Negative step: `-3 % 1 == 0` is true, but `-3 > sim.step` is false. The server drops it.
- A huge step (1e300): it is whole, but it fails `< sim.step + 10000`. The server drops it.
- The client sends `s.step` from the shared Sim (`src/client/Games/Snake.luau:217`, `:241`). This is always a whole number, so honest turns stay.
- The new spec rows (`tests/specs/snake.spec.luau:83-91`) catch a regression for the fractional case. The NaN and infinity rows pass with or without the new check, because the range check covers them.
- The replaycontract hash for `src/server/Games/Snake.luau` matches the new file (the suite passes).

**2. Deleted boost keys**
- Nothing in `src`, `tests`, `tools`, `scripts` or `docs/cards` reads `Config.BoostMultiplier` or `Config.BoostSeconds` at the top level.
- `src/shared/Sim/Racer.luau:10` sets `local C = Config.MountainRacers`. Lines 133 and 182 read `C.BoostMultiplier` and `C.BoostSeconds`. These keys stay at `src/shared/Config.luau:935-936` inside `Config.MountainRacers`.
- `tests/specs/shop.spec.luau:98-99` fails if a person adds the top-level keys again.

**3. Season wheel gate**
- `WheelRules.find` is the only server path to the season pool. `WheelService.spin` (`src/server/WheelService.luau:79`) calls it, and `seasonId` comes only from `wheel.season`.
- Other readers of the season do not grant items. `AnalyticsEvents.luau:88`, `:184` only register a SKU name. `ShopService.luau:35` only reads `item.season` for the release gate. `WheelShowcaseService`, `WheelMenu` and `Menus` read only `Catalog.pool(nil)`.
- The client calls `SpinWheel` only with ids from the ticket wheels (`Menus.luau:175`, `WheelMenu.luau:979`). The server does not trust this.
- `DevCommands.grant` can grant a season item, but `DevCommands.start` returns at once outside Studio (`DevCommands.luau:839`).
- The scenario `tests/scenarios/seasonwheel.scenario.luau:53-63` shows that a closed season refuses the spin with "Unknown wheel." and takes no tickets, even with a full pool. `tests/specs/wheel.spec.luau:133-137` pins `Open == false` in the shipped Config.

**4. RemoteGuard cleanup**
- Today the spec passes and the code is correct: `StationService.luau:768-769` and `CosmeticService.luau:366-367` clear all four limiters. These two files are the only users of `RemoteGuard`.

### Risk checks (Risk high)
- **Value safety**: checked. No path adds or removes tickets, items or Robux products in this diff. A closed season spin returns before `addTickets` (`WheelService.luau:80-81`).
- **Remote abuse**: checked. The server refuses `SpinWheel` with the season id while `Open` is false. The Snake `turn` input now rejects non-whole steps. No new remote.
- **Persistence**: not affected. No `ProfileSchema` or DataService change.
- **Receipts and purchases**: not affected. No receipt change. The `PolicyService` restricted-ticket gate in `WheelService.luau:105-108` has no change.

### Acceptance criteria
The card has no pack. These are the three changes from the brief.

| Criterion | Result | Where |
| --- | --- | --- |
| Snake drops a turn with a non-whole step. The replaycontract hash is new. | met | `Snake.luau:63`, `replaycontract.spec.luau:58` |
| The top-level boost keys are deleted. The racer keys stay. A spec row checks nil. | met | `Config.luau:701`, `:935-936`, `shop.spec.luau:98-99` |
| `Config.Season.Open = false` closes the season wheel. | met | `Config.luau:1616`, `WheelRules.luau:64` |
| Each limiter is cleared on PlayerRemoving (source-text spec). | met (with the Minor gap above) | `remoteguard.spec.luau:105-116` |

### Missing or untestable criteria
- The daily limit on report-voids is not built. It waits for a decision from Daniel.
- No row says what the client UI shows for the season wheel when the season opens. Today no client UI offers the season wheel.

### Missing tests
- None for the logic. The Minor about limiter names makes the RemoteGuard spec stronger.

### Test plan
No card pack, so no `## Test plan`. The rows below are the tests the diff adds.

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| Snake fractional, NaN and infinite steps | L1 | yes | yes |
| Boost keys are nil | L1 | yes | yes |
| `find` returns nil for a closed season | L1 | yes | yes |
| A closed season refuses a spin and takes no tickets | L2 | yes | yes |
| Limiters are cleared on PlayerRemoving | L0/L1 source text | yes | yes |

### Trends and quality lessons
- The trends brief is current. The "remote validation" guidance made me look for other paths to the season wheel. The "paid-random gating" guidance made me confirm the `ShopRestricted` gate has no change.
- No quality lesson applies. The rows are about art, signs, props and crowds. This diff has no visual change, so the design review lens does not apply.

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Format the two spec files | The format check fails | none | `scripts/check.sh` passes |
| Daily limit on report-voids | Waits for a decision from Daniel | none | A spec for the limit, after the decision |
