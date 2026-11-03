## Code review: PA-2.4 rematch notice, card aura-battles (review)
Lane: Build (card aura-battles, policy item PA-2.4) · Risk: high · Trends brief: current (last run 2026-11-01, review again by 2026-12-31)

Scope: the uncommitted diff in `src/server/AuraLedger.luau`, `src/server/AuraService.luau`, `src/server/MogService.luau`, `src/shared/AuraRules.luau`, `src/shared/Config.luau`, `src/client/Mog.luau`, `src/client/MogCutscene.luau`, `src/client/MogStage.luau`, `tests/specs/auraledger.spec.luau`, `tests/specs/aurarules.spec.luau`, `tests/specs/auratags.spec.luau`, `tests/scenarios/aura.scenario.luau`. Other uncommitted files were not reviewed.

**Verdict** — ready. No Blocker or Major; three Minors and one needs-Studio check.

**Checks** — `scripts/check.sh --summary`: All checks passed (101,037 checks, 0 failed, 105 spec files). `lune run tests/run aura`: 1,650 checks, 0 failed.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/server/AuraLedger.luau:176-186 | The answer is worked out at the first battle's `now`, but the rematch's take runs at the rematch's own conclude, up to `RematchSeconds` plus a whole battle later. Every record (`auraPairs`, `auraLost`, `flexToday`) is a rolling 24 h window from its first entry, so a window can run out in between. | The pair's earlier take was made 23 h 59 min ago. The pedestal says "Rematch (no take today)", the window ends during the rematch, and the rematch winner takes up to 50. The loser was told nothing would move. Rare, but it is the one wrong answer that matters for consent (the opposite case, "may take" with nothing taken, does no harm). | Read the windows as if they had already ended for any record that ends before `now + RematchSeconds + Config.AuraRooms.MaxSessionSeconds`, so in doubt the answer is "may take". Or pass a `horizon` to `pairView`, `lostCount` and `battleRoom`. Add one spec row next to the "a day later" case. |
| Minor | src/client/MogStage.luau:341-352 | The new hint "Winner may take aura" has 20 characters at a fixed 16 px (Min = Max = 16, `TextScaled`) in a 170 x 18 line. The longest hint so far was "beats Disrespect" (16 characters). | On a phone the line may wrap into an 18 px row and get clipped to "Winner may take", or crowd the Done pedestal next to it. | Measure the Rematch stack at 750x381 with `measure-ui.luau` (L4). If it overflows, shorten the line (for example "Winner takes aura" is weaker on consent, so better widen the stack or drop to 14 px for this line). |
| Minor | tests/specs/aurarules.spec.luau:528, tests/specs/auratags.spec.luau:82 | The word checks on the new lines skip part of the PA-2.2 list: rob, loot, destroy and pwned are missing from both. | A later rewording such as "Winner loots aura" passes both specs. | Use the full PA-2.2 list (bet, wager, stake, gamble, steal, rob, loot, destroy, pwned) in both loops, or one shared list. |

**Acceptance criteria** (PA-2.4 as closed, plus PA-2.1, 2.2 and 2.5 where this diff touches them)

| Criterion | Status | Where |
| --- | --- | --- |
| PA-2.4: a rematch after a take is allowed; the card says "Rematch (no take today)" only when neither direction can move aura | met | `AuraLedger.rematchTakes` checks both directions (AuraLedger.luau:176-186); `auraledger.spec` rows (spent pair, floor, small ledgers, cap, base fills the cap, one side with room); `aura.scenario` "the rematch notice..." (true after a 300/300 take) and the floor case (false) |
| PA-2.4: the server decides and the client only picks the words | met | MogService.luau:825-832 sends a boolean; `AuraRules.rematchHint` (AuraRules.luau:213-218) turns anything that is not a boolean into no text; the client never sends anything back |
| PA-2.4: block, Battles off and friends count toward the answer | met | `pairOk` (MogService.luau:820) is friendsCached, not isBlockedPair and duelsOff for both, passed as `canTake` |
| PA-2.4: nothing shown while the take is off, or against a regular or bot | met | `AuraService.rematchTakes` returns nil when `stakeText()` is nil (AuraService.luau:268-269), so nothing is sent; bots and regulars return earlier in `settleAura` (MogService.luau:804-818); scenario row "with no take there is no rematch notice either"; rematchHint spec rows with TakePercent 0 |
| PA-2.4: the timing (after settlement, no yield, before the pedestals) | met | `settleAura` is started with `task.spawn` after every `over` has been sent (MogService.luau:910). Nothing in settlePlayers yields (FireClient, table writes, Analytics `send`), so `rematchTake` reaches the client right after `over` on the same remote and before `riseStage("end")` reads `r.rematchTakes` (MogCutscene.luau:189) |
| PA-2.4: no ledger changes | met | `rematchTakes` uses only `pairView`, `battleRoom`, `lostCount` and `takeAmount`, never `pairRecord` (which writes). Spec row "asking changes no ledger" |
| PA-2.5: the mirror matches the real take | met | Same `takeAmount` arguments as `AuraLedger.take`. The winner's room is cut by `battleAward("win", repeats)` and clamped at 0, which equals what `battleGrant` leaves after the base is paid first in `settleBattle`. The loser's flex is the value before the loss base, as in `settleBattle`. `keeps` (profiles, canSave, isLeaving) matches settlePlayers |
| PA-2.2: no banned words; kind to the loser | met (see the Minor on the word list) | "Winner may take aura" and "(no take today)" contain no banned word and no loss text; both players see the same neutral line and no name |
| 6-word label limit | met | "Rematch" + "Winner may take aura" = 5 words; "Rematch (no take today)" = 4. The spec checks 4 words or fewer and 24 characters or fewer |
| The line fits the pedestal on a phone | needs Studio | see the Minor on MogStage.luau:341-352 |

Edge cases checked:
- **Leaver, forfeit or report:** `rematchOffered` is false, so `ending.rematchUntil` is nil and nothing is sent (MogService.luau:847, 825).
- **Leaving after `over`:** the notice was already sent; `noRematch` ends the vote.
- **Draw:** `pairOk` is passed without the "not drawn" part, so a rematch after a draw can say "may take". That is correct.
- **Tournament:** `settleAura` is never started (MogService.luau:909).
- **A rematch of a rematch:** `initMatch` resets `r.rematchTakes` (MogCutscene.luau:501) and each conclude sends a new message.
- **The handler when no cutscene is running:** `MogCutscene.handle` returns early when `run` is nil (MogCutscene.luau:580-583).
- **Winner skip:** the skip opens at `winnerAt`, after the message has gone out.

**Missing or untestable criteria**
- The pack's Test plan (docs/cards/aura-battles.md:131) has no row for PA-2.4 or the rematch notice. The tests exist and pass (`auraledger`, `aurarules`, `aura.scenario`), but nothing in the pack points to them, and nothing covers the L4 fit of the line on the pedestal. Add a row: PA-2.4 | L1 + L2 + L4 | auraledger "rematch notice", aurarules "Rematch pedestal's second line", aura.scenario "the rematch notice"; L4 measure the Rematch stack at 750x381.
- The window-rollover case (first Minor) is not covered by any criterion.

**Risk checks** (Risk high, all four run)
- **Value safety:** pass. The new code only reads; no path adds or removes aura, tickets or items. `pairRecord`, `finishBattle` and `take` are not called. The spec checks that no ledger changes.
- **Remote abuse:** pass. No new client-to-server remote. `rematchTake` goes server to client on the existing `MogState` event, only to the two players in the match (`m.parts`). A forged value on the client changes only that client's own label (spec row "a forged value shows nothing").
- **Persistence:** pass. No `ProfileSchema` change and no extra writes. A nil profile, a temporary profile (canSave false) and a leaving player all give `false` or nothing.
- **Receipts and purchases:** not touched.

**Missing tests** — none needed beyond the window-rollover row and the full word list (both Minors above).

**Test plan**

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| auraledger: rematch notice block (9 checks) | L1 | yes | yes |
| aurarules: rematchHint words, kill switch, forged value, length, word list | L1 | yes | yes |
| auratags: new lines added to the policy word scan | L1 | yes | yes |
| aura.scenario: notice after a take that ends at the floor (false), the new both-directions scenario (true), the no-take cases (never true) | L2 | yes | yes |
| Rematch pedestal line fits at 750x381 | L4 | no (no row in the pack) | Studio agents |

**Trends applied:** the code-reviewer guidance ("honour block lists, 'Duels off'") is why I checked that `pairOk` includes `isBlockedPair` and `duelsOff` for both players. No analytics event was added, so the PII rule did not apply.

**Quality lessons applied:** "shared stage shows only what is for everyone" (2026-11-03): the notice goes only to the two players in the match, and `spectate` gets nothing new. "Ask for approvals in chat": nothing to decide. The art and mesh lessons do not apply.

**Design review lens:** the only visual change is one muted 16 px body-font line under the Rematch label, the same style as the existing move hints. No colour, plate or material changes, so the zone aesthetic map does not apply. The only open point is fit on a phone (needs Studio).
