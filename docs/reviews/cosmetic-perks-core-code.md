## Code review: cosmetic-perks-core, card A (review)
Lane: UI · Risk: medium · Trends brief: current (review by 2026-12-31). No trend changed what I checked, except the "cosmetics and pets" line (no paid route, no "new/limited" copy), which I checked in `PerkRules.configProblems` and the `Config.Perks` copy.

**Verdict** — fix first. No Blocker, but 2 Major (gamepad cannot equip a perk item; the pack has no Test plan section).

**Checks** — `scripts/check.sh --summary`: 41928 checks, 0 failed, 68 spec files. All checks passed. (Run with the working tree as it is, including other sessions' hunks.)

Scope reviewed: PerkRules, PerkService, Perks, FriendPins, perkrules.spec (new); the Config.Perks block, Catalog, CosmeticService, AnalyticsEvents, Main.server, Menus, Sprint, Main.client, Icons, catalog.spec (the hunks that touch perks).

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/client/Menus.luau (Customize tile: `local downAt = 0` ... `press.Activated`), diff lines ~620-637 | The "hold 0.5 s to peek" test is `os.clock() - downAt >= 0.5`, and `downAt` is only set in `MouseButton1Down`. `Activated` also fires from a gamepad A press and from keyboard/accessibility activation, where `MouseButton1Down` never fires. `downAt` stays 0, so `os.clock() - 0` is always >= 0.5. | A console or gamepad player presses A on a perk tile: the code takes the "peek" branch, shows a toast and returns. The item can never be equipped. On mouse/touch, `downAt` is also never cleared after a release without Activated (drag off), so the next gamepad press stays stale too. | Reset `downAt = nil` on `MouseButton1Up`/`MouseLeave` and in `Activated` after reading it; treat `nil` as a normal tap. |
| Major | docs/cards/cosmetic-perks.md | The pack has no `## Test plan` section (`docs/testing.md` requires one with a row per acceptance criterion). | Nobody can tell which criteria are L0/L1/L2/L3, and the Studio agents have no list. | Add the Test plan (rows for each applicable criterion, below). |
| Minor | src/client/FriendPins.luau:54-58, 104-105 | `update` runs every RenderStepped for every player, and calls `Perks.on("friendFinder")` first, which does `GetAttribute`, a `gmatch` and a table allocation each frame, even for the large majority who never wear the item. | Roughly 60 small allocations a second on a mid phone for no reason. Not a frame-time problem but avoidable. | Cache the answer in a `PerkOn` `GetAttributeChangedSignal` handler and connect RenderStepped only while the kind is on (or step at 10-15 Hz on Heartbeat). |
| Minor | src/client/FriendPins.luau:22-31 | `IsFriendsWith` failure caches `false` forever (`ok and result == true`). | A transient failure at join hides that friend's pin until they rejoin. | Cache only on `ok`; otherwise retry after a few seconds. |
| Minor | src/server/PerkService.luau:91-98 | Polls all players every 0.5 s, each time rebuilding the worn-items list (`EquipRules.toApply` allocates) and 4 `SetAttribute` calls (no-ops when unchanged). | Cheap at 30 players (about 60 refreshes/s), but it is allocation churn; the poll exists only because mogs/tournaments have no event. | Acceptable for card A. Cache the worn list per player, invalidated by equip (the code already calls `refresh` there), or poll only players with a perk item worn. |
| Minor | src/client/Menus.luau (`Perks.markTile(tile, item)` calls), src/client/Perks.luau:115-126 | Token size is a fixed 28 px; the brief asks 32 px on tablet. The hold-peek toast shows only the short line, not the off-reason. | Fails the tablet size criterion when measured; a paused perk shows no reason on hold. | Pass `if tablet then 32 else 28`; append `Perks.pauseReason()` when `Perks.paused(kind)`. |
| Minor | tests/specs/perkrules.spec.luau | The spec covers the pure rules well, but nothing covers `Perks.kindOf`/`wornKinds` (client) or that `Config.Perks.Kinds[kind].icon` exists in `Icons.luau` (a typo would show a blank token). The `Catalog` check "walk is on three live items" pins an exact count that must change in card B. | A mistyped icon name ships unnoticed until Studio. | Add a spec that every `Kinds[...].icon` is a key of `src/client/Icons.luau`. |

Everything else I checked held up:
- **Server authority.** Perks are computed only on the server (`PerkService.refresh`) from the profile's equipped items filtered by `EquipRules.toApply` (owned only), the context from `TournamentService.isEntrant`, `MogService.matchOf`, the server-set `InGame` attribute and `SeatPart`. The client sends nothing new (no remote added). Attributes are server-written, so a client setting them only changes its own view. Walk speed is client-applied exactly as `WalkSpeed` already was, so there is no new exploit surface: a cheater can already set it to anything.
- **Never in mog/tournament/game; no score/payout/odds effect.** `PerkRules.allowed` rejects every `NeverContexts` entry and the spec asserts no kind lists one. Nothing under `Sim/`, `Rules/`, `TicketService`, `PayoutRules`, `DataService` or the wheel code reads perks; no ticket or save change in card A.
- **Value safety / persistence.** No save field, no `addTickets` call, no receipt path touched. Catalog `perk` is additive.
- **Dependency order.** `CosmeticService` requires `PerkService`, which requires `MogService`/`TournamentService`/`DataService`; none of those requires `CosmeticService`, so no cycle.
- **Toast baseline.** `Perks.start` is connected before the `Profile` listener (Main.client 205 vs 443), so the join profile is the baseline and there is no toast at join.
- **Copy.** `configProblems` checks banned words and the 6-word toast limit, and the spec proves it catches both.
- **Conventions.** `--!nonstrict` headers, tabs, `UI.make`, tunables in `Config.Perks`, pure logic in `src/shared/PerkRules.luau` with a Lune spec. No real brands. The `emoteSlot` kind is `enabled = false` and `Perks.kindOf`/`worn` skip disabled kinds, so no item shows a dead perk.
- **Side note (no action).** `PerkOn`/`PerkPaused` attributes replicate to every client, so another player could read them; no UI does, and a worn pet is visible anyway. The "no marker on others" criterion is met in UI terms.

### Acceptance criteria (card A and the shared ones)
| Criterion | Status | Where |
| --- | --- | --- |
| Catalog.Item has `perk: string?`; value is a key of Kinds | met | Catalog.luau `perk: string?`; catalog.spec perk checks |
| Only the live items carry one | met for walk (3 tags: EspressoBeanie, JoystickJetpack, PaddleWings). The 4 snack/ticket live items are not tagged (card B / cut) | Catalog.luau |
| No Animation or Emote item has a perk; TrophyTitan, CheckersCrown none | met | `PerkRules.worn` filters kind; catalog.spec |
| Each kind's value is one number in Config | met | Config.Perks.Kinds |
| Each kind in the pool is on a Common | met (walk: EspressoBeanie) | perkrules.spec last block. Friend/fastReveal have no item yet |
| No kind's contexts contain a NeverContext | met | `configProblems`, perkrules.spec |
| Walk: `PerkWalk` 1.06, WalkSpeed 16.96 / 27.56 | met in rules; engine value needs Studio | perkrules.spec walk block; Sprint.luau:33-35 |
| Second walk item leaves the values | met | `worn` counts a kind once; spec |
| Seated / InGame / mog / tournament: `PerkWalk` 1 within 1 s | met in code (events plus 0.5 s poll); timing needs Studio | PerkService.luau:71-98 |
| Snack perk | not applicable (cut by the amendment) | |
| Arcade bonus, Card B, Economy | not applicable to card A | |
| `PerkEquipped` fires with no item id | met (kind, slot, bucket only); `analytics.spec` passes | CosmeticService.luau diff, AnalyticsEvents.luau |
| Customize tile token, reveal line, Prizes row token, legend | met in code; measure in Studio | Menus.luau, Perks.markTile/revealLine |
| Equip toast, once per kind per session | met in code | Perks.start |
| No perk marker on others | met (no UI reads others' attributes) | needs a two-client check |
| 1 token per perk tile, 28/32 px | not met on tablet (28 fixed) | Perks.luau:115 |
| Rack: 2 tokens with two kinds, 0 height when none, never an empty socket | met in code (returns nil when none); needs Studio | Perks.rack |
| Same kind twice leaves 1 token; socket UIScale pulse | token count met; the UIScale pulse is not built | |
| Phone landscape: rack in the title plate (tokens only); portrait/tablet lines | not met: one wrapping rack for all sizes | Perks.rack; needs Studio to see the cost |
| Press feedback BrickPop within 0.1 s; token flies to socket; local PerkBurst | not built (no PerkBurst, no flight, no BrickPop on perk press) | |
| Two-client: no PerkBurst/Sprint badge/perk UI for others | met trivially (not built); re-check when built | |
| Hold 0.5 s shows the line or off reason; releasing does not equip | partly: line only (no off reason); gamepad bug above | Menus.luau |
| Tournament sign-up / mog: tokens dim (>= 0.4) with pause badge and "Off in ..." text | partly: dims at 0.5 and the rack text carries the reason; no pause badge on tiles | Perks.token, Perks.rack |
| Snack Bar pips | not applicable (cut) | |
| Sprint button 18 px walk badge | not built | |
| Lune check of `UI.PerkCopy` for banned words | met in spirit: the check runs on `Config.Perks.Kinds` copy via `configProblems`. The pack names `UI.PerkCopy`; it does not exist | PerkRules.luau:150-161 |
| Reduced motion: 0 perk tweens | met (card A adds no perk tweens); `fastReveal` only shortens an existing tween | Menus.luau playSpin |
| Wheel reveal line 28 px token (32 tablet), card keeps >= 8 px spare | needs Studio. The token is 24 px | Perks.revealLine |
| `fastReveal` 2.5 s to 1.5 s | partly: the wheel spin tween is `3.2 * 0.6` (not 2.5 to 1.5); `PerkRules.revealSeconds` is tested but not called anywhere | Menus.luau playSpin, PerkRules.luau:105 |

**Missing or untestable criteria**
- The pack says `fastReveal` goes 2.5 s to 1.5 s, but the only change is the spin tween 3.2 s to 1.92 s. `PerkRules.revealSeconds` is dead code, so the spec tests a function nothing uses. Decide which number the criterion means and have one place compute it.
- `friendFinder` and `fastReveal` are enabled but no live item carries them (the KitFox/Propeller Cap items are candidates), so neither can be seen in a playtest until items are tagged; a `DevCommands` way to test them is not in this diff.
- No criterion for FriendPins itself (friends only, 6 max, edge margin, no pins when the perk is off or seated). Add one.
- No criterion for the new attributes (`PerkContext`, `PerkOn`, `PerkPaused`) except `PerkWalk`.
- The criteria for PerkBurst, token flight, Sprint badge and pause badge are in the pack's card A list but nothing was built; confirm they are meant to wait for a follow-up, or they stay unmet.

**Risk checks** (Risk medium, not high): I still ran the high checks that apply. Value safety: no tickets, Flex, items or products touched. Remote abuse: no remote added or changed. Persistence: no `ProfileSchema` change. Receipts: untouched.

**Missing tests**
- `Perks.kindOf` / `wornKinds` (client, needs Instances; at least test the pure parts through `PerkRules`).
- Every `Kinds[...].icon` exists in `Icons.luau`.
- A spec tying `Menus` reveal timing to `PerkRules.revealSeconds` once one is used.

**Test plan** — the pack has none (Major). Suggested rows:
| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| Config sound, never-contexts, copy, flat values | L0 `perkrules.spec` | yes | yes |
| contextFor / effective / status / walkMultiplier / revealSeconds | L0 `perkrules.spec` | yes | yes |
| Catalog perk fields, Common per kind | L0 `catalog.spec`, `perkrules.spec` | yes | yes |
| PerkEquipped event shape | L0 `analytics.spec` | yes | yes |
| Perk attributes by context (hub, seated, game, mog, tournament) | L2 scenario with fakes | no | |
| Tile, rack, reveal line, legend, toast, dimming on 3 devices | L3 `ui-reviewer` Part 2 | no (Studio) | |
| Walk speed 16.96 / 27.56, friend pins, mog and tournament pause within 1 s | L3 playtester | no (Studio) | |

## Re-review (pass 1 of 2)

**Verdict** - fix first. One new Blocker (the type check now fails in a file the fix added). Both earlier Majors are closed. Studio not used.

**Checks** - `scripts/check.sh --summary`: 41938 checks, 0 failed, 68 spec files, but the type check fails: `src/client/FriendPins.luau (31,29): TypeError: Expected this to be 'boolean', but got 'boolean?'`. This is this card's file (the retry change), not another session's.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | src/client/FriendPins.luau:20, 31 | `friendOf` is typed `{ [number]: boolean }` but the retry line assigns `if ok then result == true else nil`. | `scripts/check.sh` fails, so the commit hook blocks the commit. | Type it `{ [number]: boolean? }` (and `return known == true` or keep as is). |
| Minor | src/shared/PerkRules.luau:106, tests/specs/perkrules.spec.luau:117-120 | `PerkRules.revealFactor` is called only by the spec; the client uses its own `Perks.revealFactor` reading `PerkOn`. The same computation lives in two places, so the spec does not prove what the wheel does. | The two could drift. | Acceptable for card A; have `Perks.revealFactor` call `PerkRules.revealFactor` with the worn items and context, or drop the shared one. |
| Minor | src/client/Menus.luau (Customize press handlers) | `MouseButton1Up` does not bump `pressId`; the hold timer is cancelled only by Activated or Leave. A release that ends without Activated (rare) still toasts at 0.5 s. | Stray toast after a cancelled press. | Bump `pressId` in `MouseButton1Up` too, after `Activated` has had its turn (or cancel on Leave only, as now, and accept it). |
| Minor | src/client/Menus.luau Prizes legend | `LayoutOrder = 0` still ties with the first ribbon row (ties sort by creation order, which currently puts the legend first). | Fragile order only. | Use -1. |

| Previous finding | Status | file:line |
| --- | --- | --- |
| Major: gamepad/key `Activated` took the peek branch | fixed | Menus.luau `pressId` timer started on `MouseButton1Down`, bumped in `Activated` and `MouseLeave`; `showedLine` is only true if the timer fired while held, so a gamepad press (no Down) equips |
| Major: no Test plan | fixed | docs/cards/cosmetic-perks.md:84 `## Test plan (card A)` and Build notes now exist (rows not re-audited line by line) |
| Minor: FriendPins per-frame `Perks.on` allocation | fixed | Perks.luau:21-48 cached sets rebuilt on attribute change |
| Minor: IsFriendsWith failure cached false forever | fixed in intent, but it introduced the type error above | FriendPins.luau:31 |
| Minor: tablet token 32 px / tiles dimming | fixed | Perks.luau:125-138 (32 when the viewport is >= 1000x700), no dim on `markTile` |
| Minor: icon existence spec | fixed (spec passes) | tests/specs/perkrules.spec.luau |
| Minor: `revealSeconds` dead code | fixed, with the revealFactor note above | PerkRules.luau:106 |
| UI Major: wheel reveal art lost on short screens | fixed in code | Menus.luau short branch: `perkExtra = 0`, pill at the card's top right (24 px, short line); needs Studio to confirm it does not cover the rarity/name rows |
| UI Major: FriendPins safe area / touch zones | fixed | FriendPins.luau:74-77 (GuiInset top, `TouchBottom` 112 on touch). Note the UI review suggested ~190; 112 is the author's choice, check on a phone |
| UI Minor: copy "Friends show at the edge", legend up to three kinds | fixed | Config.luau:737, Menus.luau legend loop |

**Remaining for Daniel/Studio:** pill placement on 750x381, pin clearance on a notched phone, the 112 px bottom reserve. Pass 1 of at most 2 used; fix the Blocker and no re-review pass is needed beyond a check.sh run.
