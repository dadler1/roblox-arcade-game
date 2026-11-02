## Code review: B1b Daily gift, 7 stamps (daily-gift) (re-review pass 2 of 2)
Lane: Risk high (UI and Economy too) · Risk: high · Trends brief: current (review again by 2026-12-31)

Scope: the fix diff on the uncommitted worktree `claude/trusting-elion-e57a86`, checked against `docs/reviews/daily-gift-code.md` and the pack's "Review fixes" note (`docs/cards/daily-gift.md:24`). Only the changed lines were reviewed. This was an offline pass, with no Studio. Trend that changed what I checked: none new. The `DailyGift` event's fields are unchanged, so the earlier no-PII check still holds.

**Verdict:** ready. The Major is fixed, all five Minors are fixed, and the three Roblox reviewer Lows are in. No new Blocker, Major or Minor.

**Checks:** `scripts/check.sh --summary` passes: 12,771 checks, 0 failed, 42 spec files.

| Previous finding | fixed / not fixed / regressed | file:line |
|---|---|---|
| Major: the rollback ran even after `addTickets` had credited | fixed | `GiftFlow.luau:27-35`: on a throw, `credited()` true keeps the stamp and returns success, otherwise it rolls back. `GiftService.luau:105-110`: `ticketsBefore = p.tickets`, and the closure compares against it. `p` is the session profile that `addTickets` mutates (`DataService.luau:152-155, 325-327`). Every reward is >= 5 and `TicketWallet.apply` has no upper cap, so a credit always changes the balance. The two cases are pinned in `gift.spec.luau:251-261` (throws before paying: rolls back, retry pays) and `262-275` (credits, then throws: the claim stands and a second claim is refused with "claimed"). |
| Minor: a stale "Gift ready!" card | fixed | `Gift.luau:535-537` returns 0 when the panel is open or the gift is no longer ready. The pump handles 0: `type(0)=="number"`, so it does `task.wait(0)`, then `removeToast()` with `currentToast` already nil (no card was built, `Quests.luau:147-156, 171-178`), then 0.2 s, then the next item. Nothing is left on screen, and `playing` resets when the queue drains. |
| Minor: `becameReady` sent when the visit can't be saved | fixed | `GiftService.luau:95` (`becameReady = DataService.canSave(player)`), and the client only shows the card when it is truthy (`Gift.luau:681`). `playedDay` is still recorded first (`GiftService.luau:92`). |
| Minor: a far-future `playedDay` made the gift ready | fixed | `GiftRules.luau:75-77` sets it to 0, and `claimedDay` is still pulled back to today (72-74). Spec: `gift.spec.luau:162-167`. A one-day hop is still left alone. |
| Minor: the dev day commands left the other board stale | fixed | `DevCommands.luau` `commands.gift` calls `QuestService.dev("refresh", player)` after "day". `QuestService.luau:239-246` "day" calls `GiftService.sync`, and the new "refresh" action only refreshes. No require cycle: `QuestService` requires `GiftService` and `DayClock`; `GiftService` requires neither `QuestService` nor `DevCommands`. `DayClock` is the one shared offset, so the two boards can no longer disagree on the day. |
| Minor: both panels open at once | fixed | `Quests.luau:1068` calls `Gift.closePanel()`, and `Gift.luau:486` calls `kit.closeOtherPanels` (the Quests local `closePanel`, `Quests.luau:468-477`). No recursion: neither close function opens anything. Each `openPanel` sets its own `panelOpen` only after closing the other one, and Quests' `closePanel` clears only quest state. Closing the gift panel this way still plays a held "+N" card (`Gift.luau:104-108`), as intended. |
| (pack) FirstHint waits on the panels and the queue | done | `FirstHint.luau:95-101`. The `Quests` ScreenGui holds only the two `UI.panel` Frames (`Quests.luau:1076`, `Gift.luau:491`), and both are destroyed synchronously on close, so the Frame check is exact. `Quests.pending()` (`Quests.luau:1260-1262`) covers the gap between two cards. Require order: FirstHint → Quests → Gift, and Gift requires neither, so there is no cycle. |
| (Roblox Low) a throttled claim gets no answer | fixed | `GiftService.luau:138-145` sends the current gift back. |
| (Roblox Low) camera nil | fixed | `Gift.luau:389-390`. |
| (Roblox Low) `stateOf` repairs any bad field | fixed | `GiftService.luau:48-50` re-sanitizes if the table or any of the three fields isn't a number. |

**New findings in the changed lines:** none at Blocker, Major or Minor. Two notes, both below the bar:
- The throttled-claim reply (`GiftService.luau:138-145`) is not throttled itself. A client spamming `GiftClaim` gets one `GiftState` back per event. This is 1:1 and cheap (`stateOf` plus a `FireClient`), and Roblox already caps incoming remote rates, so it is not worth a finding.
- The stale-card check (`Gift.luau:535`) checks `view.ready` but not `canSave`. The server now gates the card on `canSave`, so this only matters if saving pauses while the card waits in the queue. The panel would then say "Saving is paused", which is correct.

**Acceptance criteria:** unchanged from pass 1, apart from:
- The [spec/service] "pays once via `addTickets`" criterion is now met in every path: `GiftFlow.luau:27-35` and `gift.spec.luau:262-275`.
- The [ui] "Gift ready! ... is never dropped" criterion is met in code, with the stale-card drop limited to a gift that was already claimed or a panel that is already open. It needs Studio.
- The Studio-only items are still needs Studio: the layout measurements, the order of the two remotes, and the look of the two panels closing each other.

**Risk checks** (re-run on the changed lines):
- **Value safety:** a payment that throws after the credit now keeps the stamp, so it can't be repeated. One that throws before the credit rolls back, so nothing is lost. There is no other new value path.
- **Remote abuse:** there are no new remotes and no new payloads. The throttled branch only echoes the current state to the sender.
- **Persistence:** no schema change. `refresh` now writes `playedDay = 0` for a far-future value, which is a valid saved value.
- **Receipts and purchases:** not touched.

**Missing tests** (carried over, not blocking):
- A GiftService-level spec with a fake `DataService` that throws inside `push`, so the `p.tickets` closure itself is exercised. Today only `GiftFlow` with a stub `credited` is tested.
- A `QuestService.onMatch` ordering spec: a quest error still records the gift.
