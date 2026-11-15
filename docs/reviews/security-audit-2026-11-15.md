# Security and economy audit, read-only (2026-11-15)

Scope asked: `src/server/DataService.luau`, `ShopService` (which contains `ProcessReceipt`; there is no separate `ProcessReceipt.luau`), `WheelService`, `TicketService`, and every RemoteEvent and RemoteFunction handler for the remotes in `src/shared/Net.luau`. Method: static reading only, with the `roblox-security-economy` skill's checklist (input validation, rate limits, double grants, rollback and save paths, receipt idempotency, dupes). **Nothing was run** (see "Limits"). **No file under `src/` was changed.** Reviewer: a docs-only Claude session overnight; not an Opus review, so the Risk-high rule in `CLAUDE.md` still wants `code-reviewer` on Opus before any fix to these files ships.

## Verdict

**No Blocker found in the five named files.** Robux purchases, ticket grants, wheel spins and the save path are sound: every ticket change goes through `DataService.addTickets`, receipts are granted once and confirmed only after a save, wheel results are rolled on the server, nothing the client sends carries an amount. **Three Majors** are all on the *remote surface around* that core (unthrottled client-fired remotes, and a report that voids a battle). Nine Minors and eight Info items follow.

| Severity | Count | Rule used |
|---|---|---|
| Blocker | 0 | a way to gain tickets, items or Robux value, or to lose a purchase, today |
| Major | 3 | server-wide abuse a single client can cause, or an integrity hole in a feature the owner plans to publish |
| Minor | 9 | needs unusual timing or only affects the exploiter; or robustness |
| Info | 8 | by design, dead code or a note for later |

## Severity table

Line numbers are for the commit this branch started from (`b491d09`). "Fix" is a suggestion for the card, not applied.

| Id | Sev | file:line | Exploit or failure | Fix |
|---|---|---|---|---|
| M1 | **Major** | `src/server/CosmeticService.luau:294-320`, connected at `:347` | `Equip` has **no rate limit**. Each call for an owned item toggles it, rebuilds the accessory, pet or animation on the server (`applySlot`), pushes the whole profile (`DataService.push`), refreshes perks, and logs `Analytics.custom("CosmeticEquipped")` at `:307`. One exploiter can fire it thousands of times a second: server CPU and instance churn, and it burns the shared custom-event request budget (about 120 + 20 x players a minute per server, from a deprecated docs mirror, unverified) so real analytics, and the planned telemetry, are dropped. | Per-player throttle (for example 0.25 s, same pattern as `GiftService.allow`, `GiftService.luau:27-39`); skip `Analytics.custom` for a no-op or a repeat; cap equips per minute. |
| M2 | **Major** | `src/server/StationService.luau:740-761` (`MatchInput`, `ArcadeInput`); `src/server/Games/RunEscape.luau:48`, `MountainRacers.luau:71`, `SnackDrop.luau:58`, `Snake.luau:65-68` | Both remotes are **unthrottled and unbounded**. The handlers only check `type(payload) == "table"`, then game code iterates client tables in full: `for _, e in payload.inputs`, `for _, s in samples`. The "stop at `MaxEvents`" test sits *inside* the loop, so a table of 100,000 junk entries is walked on every message. `Snake:input` stores `self.turns[turn.step]` for any number above the current step and below +10,000: a **fractional** step (`5.0001`, `5.0002`, ...) gives unlimited distinct keys, so memory grows for the whole match, and the 12 s idle timeout never fires while messages keep coming. One seated client can stall a server shared by up to everyone in the venue. | A per-player token bucket in `StationService` before `station.match:input` (the `MogFlow:allow` pattern already exists); cap `#payload.inputs` and `#samples` (check the length first, drop the message if it is over a game-specific limit); require `turn.step % 1 == 0` in `Snake:input`; reject payloads whose `matchId` is not the current one before any work (already done). |
| M3 | **Major** | `src/server/MogService.luau:2015-2050` (`onReport`), `:1047-1059` (`endNoResult`) | **A report voids a losing battle.** Reporting the opponent in a running battle calls `endNoResult`, "nobody wins because of a report" (`:2042-2044`). A player who is about to lose a casual battle can report to avoid the aura take, every five seconds' gap (`Config.Mog.ReportGapSeconds`), and the rematch is blocked (`reportedBy`). It also lets a griefer end any opponent's battle. Separately, reports are only a `warn` and an in-memory list capped at 200 (`:2037-2038`), lost at shutdown: nobody can act on them. Not an economy exploit (no tickets) but it breaks the integrity of the take, which `docs/review-policy-aura.md` PA-2 relies on. | Owner decision first: (a) limit report-voids per reporter (for example 2 a day), beyond that the report is logged but the battle continues; (b) persist reports (a `DataStore` list or a custom event with the reason only) so repeated reporters and repeated targets are visible; (c) log the battle state at the report (who was ahead) for review. |
| m1 | Minor | `src/server/MogService.luau:1836-1838` | `onStop` clears its own throttle (`flow.lastCall[...] = nil`) when a stop is "TooEarly", so a client spamming early stops has **no throttle at all** and each one runs `commitStop`. | Keep a separate cheap counter for early stops (for example 20 a second) before clearing. |
| m2 | Minor | `src/server/ShopService.luau:70-93`, `:95-106` | `GetShop` and `BuyProduct` are unthrottled. `getShop` calls `priceOf` for every product, and a failed lookup is **not cached**, so a client can force `MarketplaceService:GetProductInfo` calls (a shared, rate-limited service). `BuyProduct` can re-prompt a purchase dialog endlessly (annoys only the caller). | Per-player 1 s gap on both; cache failures for 30 s. |
| m3 | Minor | `src/server/WheelService.luau:78-135` | (a) `spinning[player]` is set at `:123` and cleared only by the `task.delay` at `:129`. If anything between them throws (`grant` calls `Net`, `Analytics`), the delay is never scheduled and the player sees "Already spinning" for the rest of the session with the ticket already spent. (b) `spin` checks `isTemporary` but not `DataService.canSave`; a player whose lock was lost (`s.lost`) and is being kicked can still spin in that window. | Set the flag with `pcall` around the body or clear it in a finally-style wrapper; add `if not DataService.canSave(player)` next to the temporary check. |
| m4 | Minor | `src/server/DataService.luau:335-354`, `src/server/TicketWallet.luau:67-72` | `addTickets` returns `true` for a **negative amount larger than the balance**: it clamps to 0 and the caller gets the item for less. Today every caller checks the balance first with no yield in between (`WheelService.luau:108-125`, `SnackService.luau:137-141`), so it is safe, but the contract is fragile and the next caller will not know. | Add `DataService.spend(player, amount, reason): boolean` that refuses when `tickets < amount`, and use it in wheels and snacks. |
| m5 | Minor | `src/server/StationService.luau:372-395` | `endMatch` sets `station.ending = true` (`:376`) and runs `payout` and the analytics with **no `pcall`**. An error in any of them (a payout edge case, a nil player) leaves `ending` true forever: the station is dead and its players stay "InGame". | `pcall` the payout block and always reset `station.ending` in the cleanup. |
| m6 | Minor | `src/server/SnackService.luau:141-146` | Tickets are taken (`:141`) before it is known a `Backpack` exists; if there is none (a character reset at that instant) the tool is parented to nil and the snack is lost. | Check the Backpack first, or refund through `addTickets` on failure. |
| m7 | Minor | `src/server/ShopService.luau:164-170` | `testReceipt` (grants any product with any purchase id) has **no Studio gate of its own**. Today only `DevCommands`, which is created only when `RunService:IsStudio()` (`DevCommands.luau:741`), can reach it. One flag change away from unlimited tickets. Same for `GiftService.dev`, `QuestService.dev`. | `if not RunService:IsStudio() then return "refused" end` at the top of each. |
| m8 | Minor | `src/server/MogService.luau:1772-1790` (`onRespond`) | The accept path re-checks block and Battles off; **I did not find a friendship re-check** in the handler (`MogFlow:respond` was not read, so it may do it there); `docs/review-policy-aura.md` PA-2.3 says friends are checked at challenge, accept and conclude. The conclude path was not audited here. | Re-check `areFriends` at accept (it yields; re-read the facts after, as `onChallenge` does). |
| m9 | Minor | `src/server/DataService.luau:134-156`, `:349` | `DataService.push` sends the **whole profile** (inventory, equipped, bests, mog slots) on every ticket change. A payout burst or a quest completion sends several copies. Performance, not security. | Send the small delta for ticket changes, the full profile on load and equip. |
| i1 | Info | `src/shared/Config.luau:276` | `MaxReceipts = 50`: older purchase ids are trimmed. Receipts are confirmed only after a save, so a redelivery of an id older than the 50 newest is not realistic. Acceptable; raise to 200 if purchases per player ever grow. | none |
| i2 | Info | `src/server/ProfileSchema.luau:~165-176` (`reconcile`) | Only the *type* of top-level fields is checked on load. `tickets`, `inventory`, `receipts`, `pairs` and the daily records are not range-checked (aura and quests are). Stored data comes from this server and the store refuses NaN, so this needs a hand-edited save. | add `wholeOr` for tickets and a string check for receipts when convenient |
| i3 | Info | `src/server/TicketService.luau:18`, `src/shared/Config.luau:579` | `boostUntil` is never set anywhere in `src/` outside a read; the 2x boost is dead code. A hand-edited save could enable it; nothing sells it. | delete or leave documented |
| i4 | Info | `Games/Snake.luau`, `BasketToss.luau`, `SnackDrop.luau`, `RunEscape.luau` | The replay games trust client inputs inside the simulation's physics limits. A bot can play them perfectly. By design; the daily caps (`Config.Payouts`) are the control. | none |
| i5 | Info | `src/server/DataService.luau:348` | `player:SetAttribute("Tickets", ...)` replicates every player's balance to **all clients**. Not sensitive, but visible. | confirm it is wanted (leaderboard) |
| i6 | Info | `ShopService.luau` | No handling of refunded or reversed Robux purchases (Roblox does not call back). | accept; document |
| i7 | Info | `DataService.luau` | No `GetRequestBudgetForRequestType` guard before `UpdateAsync`; autosave is 60 s per player plus joins, leaves and receipts. Fine at venue size; watch if the CCU grows. | add a budget check before the autosave loop |
| i8 | Info | whole `src/server` | The inventory is a `{ [id]: boolean }` map, so a prize cannot be duplicated by a double grant, only refunded as a duplicate. | none |

## Receipt idempotency, step by step (`ShopService.luau:95-160`, `ReceiptRules.luau`)

1. `buy` refuses when `SHOP_CLOSED`, when the player is restricted (fail closed on any unclear answer, `ShopRules.restrictedFrom`), when the key is not a known enabled product (`ShopRules.canBuy`), and when `DataService.canSave` is false ("never take Robux for a purchase that couldn't be saved", `:99-102`).
2. `processReceipt` waits for the profile (`DataService.waitFor`), finds the product by id, and calls `grantAndSave` with `tostring(receipt.PurchaseId)`.
3. `ReceiptRules.apply` returns `"already"` for a seen id, otherwise runs the grant (`addTickets`, no yield) and **records the id in the same synchronous block**, so a save can never hold the tickets without the id or the reverse.
4. The purchase is confirmed only if `DataService.save` succeeds. A failed save returns `NotProcessedYet`; the redelivery finds the id in memory (`"already"`) and saves again.
5. Paths walked: player leaving mid-grant (final save writes tickets and id, the non-final `save` returns false for a leaving player, so `NotProcessedYet`, then `"already"` on the next join: one grant); lost lock (`canSave` false, `NotProcessedYet`, the new server grants once because the old server never saved the id); two concurrent calls for one `PurchaseId` (the id is recorded before the first yield, so the second sees `"already"`); a non-finite or zero grant (`ShopRules.grantFor` and `TicketWallet.isAmount` refuse, nothing recorded).
6. **Result: idempotent.** The only residual is i1 (50 ids) and i6 (reversals).

## Double grant, rollback and dupe paths

| Path | Walk | Result |
|---|---|---|
| Wheel spin (`WheelService.luau:78-135`) | Cost is taken and the item or refund is granted in one synchronous stretch; the roll uses `Random.new()` on the server; a crash before the next autosave loses both the ticket spend and the item together | consistent; m3 and m4 are the fragilities |
| Duplicate prize | `WheelRules.resolve` sets `inventory[id] = true` or refunds `Config.DuplicateRefunds`; expected refund per spin is 9.55 (Basic) and 33.7 (Super Epic) tickets against costs of 50 and 250 | no ticket loop |
| Paid-ticket accounting | Spends use bought tickets first except for restricted players (`earnedOnly`); refunds from a paid spin stay paid (`TicketWallet.apply`) | holds; a restricted player cannot spin bought tickets (`WheelService.luau:111-114`) |
| Match payouts | `endMatch` runs once per `matchId` (`ctx.finish` checks it, `station.ending` guards re-entry); a forfeit winner earns `forfeitWin` (1 to 2), a forfeiter 0; pair multiplier and the 60-a-day versus cap apply | one payout per match; see m5 for the stuck-station case |
| Daily caps (`TicketService.luau:85-110`) | Rolling 24 h window from the first payout (`PayoutRules.takeCapped`), a damaged record starts fresh, `unitsOf` rejects NaN, negative and infinity | holds |
| Quests and gift | `QuestService.pay` and `GiftFlow.claim` pay inside the state change that marks them paid; the gift refuses without `canSave` and rolls back its stamp if paying throws | holds (the rules modules were not audited) |
| Save and session lock | `UpdateAsync` with a lock id, retries, a lost lock kicks the player and stops saving, a final save releases the lock, `BindToClose` waits `ShutdownSaveSeconds = 25` | holds; a server that loses its lock loses un-saved changes, it never duplicates |
| Inventory dupes | No trading or gifting between players exists; the only writer of `inventory` is the wheel (and `DevCommands` in Studio) | none found |

## Remote handler inventory (every name in `Net.luau`)

Server-to-client remotes need no handler. "Throttle" is a per-player gap in the handler or its service.

| Remote | Dir | Handler | Validation | Throttle | Note |
|---|---|---|---|---|---|
| `LeaveSeat` | C to S | `StationService.luau:721` | none needed | none | idempotent `leave` |
| `PlayAgain` | C to S | `StationService.luau:725` | server state and distance (`SeatRules.playAgainAllowed`) | by rule | fine |
| `MatchInput` | C to S | `StationService.luau:740` | table check, `matchId`, seat | **none** | **M2** |
| `ArcadeInput` (unreliable) | C to S | `StationService.luau:752` | table check, `matchId`, seat; paddle values clamped, NaN dropped | **none** | **M2**; per-game code is otherwise careful |
| `Equip` | C to S | `CosmeticService.luau:347` (`onEquip`) | string, owned, slot rule | **none** | **M1** |
| `SpinWheel` (function) | C to S | `WheelService.luau:143` | string wheel id, loaded, not in game, tickets, restriction | 3 s per player | m3 |
| `GetShop`, `BuyProduct` (functions) | C to S | `ShopService.luau:173-174` | key must be a known enabled product string | **none** | m2 |
| `BuySnack` (function) | C to S | `SnackService.luau:154` | string id, seated at the counter, balance | 0.4 s `busy` flag | m6 |
| `MogChallenge` | C to S | `MogService.luau:2372` (`onChallenge`) | number, target found, block, friends, Battles off, rings | `flow:allow` | good |
| `MogRespond` | C to S | `:2373` (`onRespond`) | number and boolean, re-checks block and Battles off | `flow:allow` | m8 |
| `MogPick` | C to S | `:2374` (`onPick`, `onStop`) | whole round number only; the rest ignored (no time, position or score is read) | `StopGapSeconds`, but m1 | good design |
| `MogLeave` | C to S | `:2375` (`leave`) | none needed | none | idempotent forfeit |
| `MogReport` | C to S | `:2376` (`onReport`) | number, preset reason, only the current or just-finished opponent | 5 s gap | **M3** |
| `MogSetting` | C to S | `:2377` (`onSetting`) | boolean or table of booleans, else dropped | 0.5 s, snaps back | good |
| `MogSlot` | C to S | `:2378` (`onSlot`) | known slot, owned item, fits the slot | 0.5 s per slot | good |
| `MogBlocked` | C to S | `:2379` (`onBlocked`) | `MogFlow.cleanBlocked`: finite whole positive ids, count capped | gap | good |
| `MogSkip`, `MogRematchVote` | C to S | `:2380-2381` | boolean for the vote; state checks | gap | fine |
| `TournamentJoin` | C to S | `TournamentService.luau:555` (`onJoin`) | boolean | `JoinGapSeconds` | fine |
| `QuestRequest`, `QuestSwap` | C to S | `QuestService.luau:269-270` | whole number in range for the swap | gap | fine |
| `GiftRequest`, `GiftClaim` | C to S | `GiftService.luau:197-198` | none needed; server decides the amount | `GiftService.allow` | fine |

Not handled by this audit: `MogShow`, `MogState`, `TournamentState`, `QuestState`, `GiftState`, `Profile`, `Announce`, `Notice`, `WheelResult`, `VenueWheelSpin`, `VenueWheelWin`, `SnackUsed`, `BoardData`, `StationState`, `MatchStart`, `MatchState`, `MatchResult`, `ArcadeFrame` (server to client). `Announce` and `VenueWheelWin` carry `player.DisplayName`, which Roblox already filters.

## Backlog cards and the check that closes each Blocker or Major

No Blocker. For the Majors (card names are suggestions; create them under the standing close-out rule, **not created here**):

| Card name | Closes | The check that would close it |
|---|---|---|
| `Throttle the Equip remote and stop logging every toggle` | M1 | L2 scenario: fire `Equip` 1,000 times in one second as one player; assert at most N applies and at most one `CosmeticEquipped` event per second; a spec on the throttle helper; a second player's equips still work |
| `Rate-limit and size-cap MatchInput and ArcadeInput` | M2 | L2 scenario: 10,000 messages and a 100,000-entry `inputs` table from one seat; assert the server frame stays under budget and the extra messages are dropped; `Snake` spec: a fractional `turn.step` is rejected; per-game cap specs; Opus review (touches the match path) |
| `Limit report-voids and persist reports` | M3 | Owner decision recorded in the card; L2 scenario: a loser reports mid-battle, the first void is allowed, the third in a day is logged and the battle continues; a persisted-report spec; policy check against `docs/review-policy-aura.md` PA-2 |

Minors m1 to m9 are one small card each or can be batched into `Server remote and save-path hardening (m1 to m9)`; they need no owner decision except m8 (friends at accept: the policy says yes).

## Limits (read this before relying on it)

- **Static read only.** None of the checks could run here: `lune`, `selene`, `luau-lsp`, `rojo` and `rokit` are not installed in this container and `github.com` is not reachable to install them, so `scripts/check.sh` did not pass or fail: it could not start. Findings are from reading, not from a failing test or an exploit run. m5 and m3(a) are inferences from control flow.
- **Not audited:** `AuraService`, `AuraLedger`, `MogFlow` internals, `TournamentService` payouts and `QuestRules`, `GiftRules`, `Sim/*`, `Catalog`, every client file, `Venue` code. The aura take and the passive ledger are the biggest unread money-adjacent code and are about to go live behind Gate G: they deserve their own Opus audit (`code-reviewer` on Opus, `docs/reviews/aura-timing-clash-code.md` is still unchecked in the card).
- **Roblox facts used** (event budget, `ProcessReceipt` semantics) are from memory and search summaries; verify with the `roblox-dev-skill` before acting on M1's budget figure.
- Line numbers drift: re-grep before fixing.
