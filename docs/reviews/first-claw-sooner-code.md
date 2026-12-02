## Code review: first-claw-sooner, commit 7dc34c4 (review)
Lane: Risk high · Risk: high · Requirement: R-0076 · Trends brief: current (review by 2026-12-31)

**Verdict:** pass. There is no Blocker and no Major. Four Minor findings are optional fixes. The re-review that the pack asks for needs only the fixes that the builder accepts.

**Checks:** `scripts/check.sh --summary`: all checks passed (271763 checks, 0 failed, 222 spec files). Touched specs: `firststeps` 111 checks, 0 failed. `--layer L2 firsthint` 31 checks, 0 failed. `economy` 473 checks, 0 failed.

Note: the Skill tool is not available in this session. Thus I did not load `roblox-security-economy` and `roblox-datastore-persistence`. I did the Risk-high checks by hand (see "Risk checks").

### Findings

| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 1 | Minor | `src/server/Analytics.luau:68`, `src/server/WheelService.luau:121` | `Analytics.step` returns early for a temporary profile. Thus `seen.FirstSpin` is not written and the `FirstSpin` push does not occur. The client does not stop on a successful `SpinWheel` call (the pack spec asks for this; the build notes say that it was not done). | The DataStore is down and the player gets a temporary profile. The player plays a Basic Claw. The claw line and the arrow stay on the claw for the remainder of the session. This is a breach of criterion 6 in that edge case. No value is at risk. | Let `FirstHint` hide the claw stage after a successful `SpinWheel` result. Alternatively, let `guideStage` read a session flag that `WheelService` sets. |
| 2 | Minor | `src/client/FirstHint.luau:277` | The attribute name `"ClawTier"` is a literal. The owner of the name is `ClawHallPlan.TagAttribute` (`src/shared/ClawHallPlan.luau:29`). | Someone renames the attribute in `ClawHallPlan`. `pickClaw` then gets `tier = nil` for all cabinets and falls back to the nearest cabinet of any tier, possibly an Epic claw that the player cannot pay for. No test detects this. | Use `ClawHallPlan.TagAttribute`. |
| 3 | Minor | `src/shared/FirstSteps.luau:163` | `clawHave` copies the "earned tickets only when restricted" rule from `TicketWallet.earned` and `WheelService.luau:105`. The client rule is the same today (`ShopRestricted ~= false` counts as restricted, which agrees with the trends brief: "unclear" is restricted). | A later change to the server spend rule, for example a floor or a bonus, is not made in the hint. Then the line says "Follow the arrow!" but the server refuses the claw. | Add a spec check that `FirstSteps.clawHave` and `TicketWallet.earned` agree on a small table of values. Alternatively, move the rule to a shared module. |
| 4 | Minor | `src/server/DataService.luau:140` with `src/shared/FirstSteps.luau:68` | Existing players get the claw stage one time after the publish. This applies to a player with `FirstMatchFinished`, no `FirstSpin`, no prize and no `FirstMogFinished`. The scenario "an old profile with no ClawOffered key gets the claw stage" makes this intentional, but no acceptance criterion and no PO decision names it. | A returning player who has played many matches but never played a claw sees the new-player claw hint in the next session. | The PO must accept this and record it in the pack. If the PO does not accept it, gate the stage on playtime or on a cut-off. |

### Acceptance criteria

| Criterion | Status | Where |
|---|---|---|
| `stage` gives "claw" with `battlesLive = false` and "arena" with `battlesLive = true` | met | `FirstSteps.luau:51-71`; `firststeps.spec.luau:56`; `firsthint.scenario.luau` (last scenario) |
| `stage` gives nil after `FirstSpin`, a prize, `FirstMogFinished`, and in a later session after `ClawOffered` | met | `firststeps.spec.luau:71-80`; scenario "a later session does not offer the claw again" |
| With battles off, `guideStage` never writes `ArenaOffered`, and it writes `ClawOffered` one time | met | `DataService.luau:128-146`; scenario "with battles hidden ..." |
| `clawLine` copy, both cases, Config-driven, restricted counts earned only | met | `FirstSteps.luau:163-181`; `firststeps.spec.luau:182-206` |
| `pickClaw`: nearest enabled Basic, fallback to any tier, nil for an empty list. No cabinet: line shows, no beam | met (pure part); needs Studio (no-beam part) | `FirstSteps.luau` `pickClaw`; `firststeps.spec.luau:216-224`; `FirstHint.luau` `clawTarget` |
| The line, beam and arrow go within 1 s of the first claw play | met on the server (push sends `guide = nil`); needs Studio for the screen; not met for a temporary profile (finding 1) | `Analytics.luau:20,85`; scenario "the first claw play ends the hint within 1 s" |
| First Basic claw at minute 8 or earlier on three new-player profiles | met | `economy.spec.luau` (new block after line 170), `Economy.TARGETS.firstClawMinutes = 8` |
| Grant below 50; ceilings 90, 60, 120 the same; no payout, cap or odds change | met | `Config.luau` (`StartingTickets = 40`); `economy.spec.luau:170`, ceilings pins unchanged; diff touches no payout values |
| New profile gets exactly `Config.StartingTickets` as earned tickets | met | `DataService.luau:402`; scenario "a new profile gets the welcome grant as earned tickets" |

### Missing or untestable criteria
- Existing players get the claw stage one time (finding 4). No criterion covers this.
- The server uses up the claw offer when it sends the stage, not when the client shows it. A player who quits right after match 1 never sees the claw hint. This is the "1 session" decision (2026-12-02), but no criterion states it.
- The client switches the arrow from the guide cabinet to the claw within `RetargetSeconds` after the balance reaches the cost. Only Studio can see this (L3 row).

### Risk checks (Risk high)
- **Value safety:** The only value change is `Config.StartingTickets` 20 to 40. Only `DataService.luau:237` (`resetInPlace`, dev only, refuses on the live store) and `:402` (`newPlayer`) read it. Existing profiles do not get the grant again. The grant goes in as earned tickets (`paidTickets = 0`, scenario check). The grant alone is less than the Basic cost (50) and never pays for a random spin.
- **Value safety (2):** The hint does not add or remove tickets. I found no ticket transfer path that lets alt accounts move the larger grant to a main account.
- **Remote abuse:** The commit adds or changes no remote. `guide` is server output only. The client sends nothing new.
- **Persistence:** No `ProfileSchema` change. `reconcile` copies the `onboarding` table whole (`ProfileSchema.luau:261-265`), so `seen.ClawOffered` survives a save. An old profile without the key reads as "not offered" (scenario). A junk non-nil value reads as "offered", so the stage is nil and nothing crashes. `stage` indexes `seen` only after the `FirstMatchFinished` guard.
- **Persistence (2):** `guideStage` writes `ClawOffered` one time into the session profile. The normal save keeps it. There are no extra DataStore writes.
- **Receipts and purchases:** not touched. The hint respects the paid-random gate: it counts earned tickets only when `ShopRestricted` is not exactly `false`, which is the same as `WheelService.luau:105`.

### Test changes that set StartingTickets = 20
`data.scenario`, `shop.scenario` and `stations.scenario` set `Config.StartingTickets = 20` in their own world before `Game.start`. This is safe. `w:require` gives the per-world module instance (the same pattern as `UseLiveStoreInStudio` in `data.scenario`). The shipped Config does not change. Those scenarios count balances, not the grant.

`firsthint.scenario.luau` and `economy.spec.luau` pin the shipped value 40. The one hard 20 that remained in `data.scenario` now reads `Config.StartingTickets`. No finding.

### Missing tests
- No spec checks that `clawHave` agrees with `TicketWallet.earned` (finding 3).

### Test plan
| Row | Layer | Exists | Passes |
|---|---|---|---|
| stage claw or arena by `battlesLive` | L1 | yes | yes (111) |
| stage nil cases and `ClawOffered` | L1 | yes | yes |
| `clawLine` copy | L1 | yes | yes |
| `pickClaw` nearest, fallback, empty | L1 | yes | yes |
| `guideStage` writes `ClawOffered` once, no `ArenaOffered` | L2 | yes (`firsthint.scenario.luau`) | yes (31) |
| New profile gets 40 earned tickets | L2 (the pack row says L1, the command is L2) | yes | yes |
| First Basic at or below 8 min, three profiles, 0.5x skill | L1 economy | yes | yes (473) |
| Grant below 50, ceilings unchanged | L1 economy | yes | yes |
| Risk high: data and receipt tests | L2 | yes (`data`, `shop` scenarios in full suite) | yes |
| Arrow target at 31 and 50 tickets | L3 | left to Studio agents | todo |
| Hint gone after claw play, line fits 750x381 | L4 | left to Studio agents | todo |
| Real `FirstSpin` minutes | L6 | after publish | todo |

### Design review lens
The visual change is one text line on the current hint panel. The longest line is "Basic Claw: 50 tickets, you have 31. Play to earn 19 more!" (58 characters). It uses `Config.FirstSteps.MaxWidth`. Only the L4 capture at 750x381 can prove the fit.

The line names no shop and no key. This agrees with the pillars (fair economy, no shop push). The `frontend-design` skill is not available in this session.

### Trends and lessons applied
- Trend (code-reviewer guidance): "paid-random gating ... with 'unclear' counting as restricted". It changed what I checked: I compared the client rule `ShopRestricted ~= false` with `WheelService.luau:105` (finding 3).
- Lesson 2026-11-25 (copy must be true and clear): for a restricted account, "you have N" shows the spendable tickets, not the total.
- Lesson 2026-11-14 (git is not the published place): the hint and grant are not live until Daniel publishes. L6 stays todo.

### Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Hint stays after a claw play on a temporary profile (finding 1) | Minor, the builder did not claim `WheelMenu`/`Menus` | `docs/cards/first-claw-sooner.md` | L2 scenario with a temporary profile, or a client stop on `SpinWheel` success |
| Use `ClawHallPlan.TagAttribute` in `FirstHint` (finding 2) | Minor | same | code read |
| Spec: `clawHave` agrees with `TicketWallet.earned` (finding 3) | Minor | same | `lune run tests/run firststeps` |
| PO decision: existing players get the claw hint one time (finding 4) | Product choice | same | decision recorded in the pack |
| L3 arrow target and L4 phone capture | Needs Studio | same | `studio-rehearsal` beacon, `measure-ui.luau` |

## Re-review: fix commit 92f564a (pass 2 of at most 2)

**Verdict:** pass. The fix commit closes every finding, except code 4, which the PO accepted. I found no new Blocker, Major or Minor.

**Checks:** `scripts/check.sh --summary`: all checks passed (271784 checks, 0 failed, 222 spec files).

| Previous finding | Status | file:line |
|---|---|---|
| Code 1: hint stays after a claw play on a temporary profile | fixed | `src/server/DataService.luau:125` (`guideStage` returns nil when `s.temporary`); scenario "a temporary profile gets no hint" |
| Code 2: literal `"ClawTier"` | fixed | `src/client/FirstHint.luau` `clawTarget` reads `ClawHallPlan.TagAttribute` |
| Code 3: `clawHave` can drift from the server rule | fixed | `tests/specs/firststeps.spec.luau` (eight cases against `TicketWallet.earned`) |
| Code 4: existing players get the claw hint one time | accepted (PO 11 decision, build notes "No change (PO decisions)") | no code change |
| Roblox 1: loop polls after the hint ends | fixed | `src/client/FirstHint.luau` loop: `break` when `shownStage ~= nil` and `State.profile.guide == nil` |
| Roblox 2: retarget every 0.25 s with no claw loaded | fixed | `src/client/FirstHint.luau` loop: `eager` is false in the claw stage while `claws` is empty |
| Roblox 3: parts keyed by `GetFullName()` | fixed | `src/client/FirstHint.luau` `clawTarget`: `parts[candidate]` |
| Roblox 4: temporary profile gets new-player hints | fixed | same as code 1 |

**New lines checked:**
- The temporary-profile gate does not hide the hint in Studio. With no data store in Studio, `load` does not set `temporary` (`DataService.luau:450`). Thus the L3 and L4 rows can still see the hint.
- The loop `break` occurs only after a stage was on screen. The server sends `guide = nil` only for an end condition (a claw play, a prize, a mog, an offer from an earlier session). After the break, `hide()` runs. A dev `resetProfile` does not bring the hint back until the player rejoins. Only a developer can do this. It is not a finding.
- `parts[candidate]` uses the table that `pickClaw` returns. `pickClaw` returns a candidate from the same list. The lookup is correct.

**Outstanding items:** the L3 arrow target, the L4 phone capture and the L6 real `FirstSpin` minutes. These need Studio or a publish.
