# Build report: first-claw-sooner (R-0076)

Builder: first-claw-sooner (subagent of PO 11). Date: 2026-12-01. Risk high. No Studio.

## What changed
- `Config.StartingTickets` is 40 (it was 20). `Config.FirstSteps.ClawWheel = "Basic"`.
- `FirstSteps.stage` has a new stage "claw". The order is cabinet, arena (only when `battlesLive`), claw. The stage is nil after `FirstSpin`, a prize or `FirstMogFinished`. A later session gets nil when the profile has `ClawOffered`.
- New pure functions: `FirstSteps.clawWheel`, `clawHave`, `clawLine` (returns the text and "can pay"), `pickClaw`. New key `FirstSteps.CLAW_OFFERED_KEY = "ClawOffered"`.
- `DataService.guideStage` sends `battlesLive` and `clawThisSession`. It writes `seen.ClawOffered` one time only. It does not write `ArenaOffered` while battles are hidden. `resetProfile` clears `s.clawOffered`.
- No schema change. An old profile has no `ClawOffered` key, and the code reads a missing key as "not offered yet". `ProfileSchema` keeps unknown `seen` keys, as for `ArenaOffered`.
- `Analytics.HINT_STEPS` has `FirstSpin`, so the first claw play pushes the profile at once and the hint stops.
- `client/FirstHint` tracks `Config.Venue.ClawTag` models. In the claw stage the line is `clawLine`. The arrow is on the nearest Basic cabinet `PromptPart` when the player can pay, else on a guide cabinet. With no cabinet loaded the line shows and no beam draws.
- `docs/design.md`: line 62 (hint stages) and line 99 (grant 40, first spin minutes).

## Extra files (outside the pack list)
- `tests/scenarios/data.scenario.luau`, `shop.scenario.luau`, `stations.scenario.luau`: these scenarios count balances from a 20-ticket grant. Each `boot` now sets `Config.StartingTickets = 20` for its own copy. `firsthint.scenario.luau` and `economy.spec.luau` check the shipped value 40.

## Not done the pack way
- The client does not listen to the `SpinWheel` result (`WheelMenu` and `Menus` are not in the claim list). The hint hides while the Prize Claws menu is open. The `FirstSpin` push sends `guide = nil` in the same server step, so the hint does not come back when the menu closes.
- The new L2 scenario checks the criterion "New profile gets 40 earned tickets". `profile.spec.luau` gives `ProfileSchema.newPlayer` a literal grant. That spec cannot check the Config value.

## Checks run
| Check | Result |
|---|---|
| `lune run tests/run firststeps` | PASS, 111 checks |
| `lune run tests/run --layer L2 firsthint` (new) | PASS, 31 checks |
| `lune run tests/run economy` | PASS, 473 checks |
| `lune run tests/run` (whole suite) | PASS, 271763 checks, 0 failed |

Simulator first Basic Claw minute with grant 40: mixed 6, solo 3, 0.6x slow 7, 0.5x skill at or below 8 (spec check). Baseline was 13, 6 and 16. No payout, cap or odds value changed.

## Not verified
- L3 arrow target (`FirstHintTarget` beacon) at 31 and at 50 tickets: needs Studio.
- L4 line fit at 750x381 and the hint gone after a claw play on screen: needs Studio.
- L6 real `FirstSpin` minutes: needs a publish.

## Fix pass (review findings)
- Code 1 and roblox 4: `guideStage` returns nil for a temporary profile. Scenario "a temporary profile gets no hint".
- Code 2: `FirstHint` reads the tier with `ClawHallPlan.TagAttribute`.
- Code 3: `firststeps.spec` checks that `clawHave` equals `TicketWallet.earned` on eight cases.
- Roblox 1: the hint loop stops when the server sends no stage after a stage was on screen.
- Roblox 2: with no claw cabinet loaded, the claw stage retargets only every `RetargetSeconds`.
- Roblox 3: `clawTarget` keys the prompt parts by the candidate, not by the full name.
- No change (PO decisions): code 4, roblox 5 and roblox 6.
- Checks: `firststeps` 127 checks, `firsthint` 36 checks, `data` 136 checks, all PASS.
