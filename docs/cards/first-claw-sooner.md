# Card pack: First claw sooner
Slug: first-claw-sooner · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0076
Lane: Risk high (Economy numbers plus a DataService change) · Product lane: game-design · Risk: high

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0076 | "now that you have the new opengame skills, could you do a full audit of the game and identify feature/ui/economy improvements that we can implement?" (approved proposal: "P1 First claw sooner") | 1. After the first match, a hint points the new player to the claw. Check: firsthint spec. |
| R-0076 | (same) | 2. A new player reaches the first claw play before minute 8 of play. Check: economy simulator new-player profile. |

## Preferences and lessons applied
Game-design Brief slice (pasted from `docs/product/preferences/game-design.md`):
- **Originality and brands.** Games are original: no recreation of a specific existing game, no real brand names. The audience is young (13 to 15 and younger): run the ethics check for any reward, random or paid element; read `docs/review-policy-aura.md`, `docs/review-policy-odds.md` and `docs/review-policy-mog.md` before touching battles or wheels.
- **Naming.** Player-facing text says Aura, the game is "The Aura Arcade". Internal ids keep old names so saved data and remotes work (`mog`, Bagel Tennis is `SpellVolley`).
- **Fun is checked by a child's eye.** Streak, combo and near-miss displays only where they suit the game (Daniel, 2026-11-04); every scoring event still gets feedback. Objectives are clear in five seconds without reading; each game has a distinct hero visual; all arcade games share one shell and art system.
- **The arena** is empty unless a tournament runs; casual battles happen in a private arena and look like idling to others; people can watch tournaments, not private battles.
- **A battle screen shows one decision at a time** with an obvious clock and who is winning.
- **Social spaces come with people and seats** (a dance floor has a DJ and dancers; a lounge has sitters). NPCs can be challenged; a venue rebuild never silently drops an interaction.
- **Small removals use a config switch** (`Config.ArcadeSigns.Disabled`) so the item can return in one line.
- **Daniel decides policy and design-direction questions in the chat** (options, recommendation first), and the answer is recorded in the pack. A ticked box or silence is not approval.
- **Spec, then plan:** `game-designer` writes the card spec with Player goal and MDA, acceptance criteria, a Test plan and the trend it follows; it says which `docs/design.md` lines change.

Economy Brief slice (this pack moves a grant a player earns; pasted from `docs/product/preferences/economy.md`):
- **Everything that changes tickets goes through `DataService.addTickets`;** payout math lives in `PayoutRules` and `TicketService`; every tunable number lives in `Config`. The server is the authority; clients send inputs only.
- **Risk high** (Opus on the code review plus `roblox-dev:roblox-reviewer`, and a re-review): `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, remotes, payout paths, Robux products.
- **`economy-analyst` runs before and after** any change to payouts, daily caps, diminishing returns, boosts, wheel costs and odds, refunds, snack prices and products; the simulator report lands in `docs/reviews/<slug>-economy.md`. Fair-first targets are warnings until the rebalance card lands (`ENFORCE_FAIR_FIRST`).
- **Wheels show what can be won:** real prizes, rarities and odds visible; paid random items follow Roblox's rules (odds disclosure) and the ethics check for a young audience. Read `docs/review-policy-odds.md`.
- **A plus button sits wherever the ticket balance shows,** so the path of least resistance is buying more tickets; the balance readout never overlaps it and shows five to seven digits (123K).
- **No pay-to-win pressure;** rewards motivate through goals and variety (`player-motivation`), not guilt, streak loss or fake urgency.
- **A game's payout is decided from a replay** for the client-replay games (Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers): any slice that changes a rule, score or payout is Risk high.

Lessons (`docs/quality-lessons.md`): no row names claws or first-session onboarding. The rows that touch a hint line:
- 2026-11-03: "the tournament pop-up should move to the top so it does not impede the main UI and be easy to dismiss". Applied: the claw line reuses the hint line under the doors row and keeps the x (`UI.closeButton`); toasts and hints drop below a banner.
- 2026-11-18: "there are a lot of issues with the UI having off-center elements... Please adjust the UI update workflow so that it always reviews how the changes actually look before presenting it". Applied: the L3/L4 rows open a capture of the claw line on phone landscape (750x381); stacked panels (banner over hint) share one axis and width.
- 2026-11-13: "never make space exit, make it esc, but otherwise its fine." Applied: the line names no keys.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash) | [x] see `docs/reviews/first-claw-sooner-build.md` |
| Code review (docs/reviews/first-claw-sooner-code.md, Opus plus re-review) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] (one HUD line; see UI brief) |
| Economy checked after build (docs/reviews/first-claw-sooner-economy.md) | [ ] |
| Playtested (first-session pass) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/shared/Config.luau` (shared file): `Config.StartingTickets` 20 to 40 (line 762); new `Config.FirstSteps.ClawWheel = "Basic"`.
- `src/shared/FirstSteps.luau`: stage "claw", `CLAW_OFFERED_KEY`, `clawLine`, `pickClaw`; `stage` takes new view fields `battlesLive` and `clawThisSession`.
- `src/client/FirstHint.luau`: claw stage, tracks `Config.Venue.ClawTag` models, retargets claw or guide cabinet.
- `src/server/DataService.luau` (`guideStage` only; high risk): sends "claw", writes `seen.ClawOffered` once, stops writing `ArenaOffered` while `Config.AuraBattles.Live` is false.
- `src/server/Analytics.luau`: add "FirstSpin" to `HINT_STEPS` so the profile push is at once.
- `tests/specs/firststeps.spec.luau` (existing arena tests get `battlesLive = true`), `tests/specs/economy.spec.luau` (pins at lines 396 and 397), `tests/lib/economy.luau` (new `Economy.TARGETS.firstClawMinutes = 8`). Note: tiny ticket `tiny-sim-147-pets` edits `tests/lib/economy.luau` now. Build after it lands, or claim after it releases.
- `docs/design.md` (after approval only): line ~99 first spin time and the hint description.
- Not touched: `WheelService`, `ProfileSchema`, payout rules, `Net`.

## Acceptance criteria
- [ ] [spec] R-0076 criterion 1: `FirstSteps.stage` returns "claw" for a view with `FirstMatchFinished` and `battlesLive = false`, and "arena" for the same view with `battlesLive = true`.
- [ ] [spec] `stage` returns nil after `FirstSpin`, after a prize, after `FirstMogFinished`, and in a later session once `ClawOffered` is set.
- [ ] [spec] With `battlesLive = false`, `guideStage` never writes `ArenaOffered`. It writes `ClawOffered` once, the first time it sends "claw".
- [ ] [spec] `clawLine` gives "Basic Claw: 50 tickets, you have 62. Follow the arrow!" when have >= cost. When have < cost it gives "Basic Claw: 50 tickets, you have 31. Play to earn 19 more!" and the arrow stays on a guide cabinet. Name and cost come from `Config.Wheels` by `Config.FirstSteps.ClawWheel`. "have" counts earned tickets only for a restricted account.
- [ ] [spec] `pickClaw` picks the nearest enabled `PrizeClaw` cabinet of the Basic tier, falls back to any tier, returns nil for an empty list. With no cabinet loaded the line still shows and no beam draws.
- [ ] [spec] After a first claw play the line, beam and arrow are gone within 1 s.
- [ ] [economy] R-0076 criterion 2: the first Basic claw play is at minute 8 or earlier on `newPlayer` (mixed, 6 min), `newPlayerSolo` (3 min) and `newPlayerSlow` (0.6x skill, 7 min), with `Config.StartingTickets = 40`. Baseline was 13, 6 and 16.
- [ ] [economy] The grant stays below the Basic cost (50). Ceilings stay 90 solo, 60 versus, 120 pair. No payout, cap or odds value changes.
- [ ] [economy] A new profile gets exactly `Config.StartingTickets` tickets, as unpaid (earned) tickets.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| stage claw or arena by `battlesLive` (R-0076 c1) | L1 | `lune run tests/run firststeps` | `docs/reviews/first-claw-sooner-code.md` (run output) | ran (build) |
| stage nil cases and `ClawOffered` (c1) | L1 | `lune run tests/run firststeps` | same | ran (build) |
| `clawLine` copy, both cases (c1) | L1 | `lune run tests/run firststeps` | same | ran (build) |
| `pickClaw` nearest, fallback, empty (c1) | L1 | `lune run tests/run firststeps` | same | ran (build) |
| `guideStage` writes `ClawOffered` once, no `ArenaOffered` while battles off (c1) | L2 | new scenario `tests/scenarios/firsthint.scenario.luau`, `lune run tests/run --layer L2 firsthint` | same | ran (build) |
| New profile gets 40 earned tickets (c2) | L1 | `lune run tests/run --layer L2 firsthint` (first scenario) | same | ran (build) |
| First Basic claw at or below 8 min on three new-player profiles (c2) | L1 economy | `lune run tests/run economy` (`TARGETS.firstClawMinutes`) | `docs/reviews/first-claw-sooner-economy.md` | ran (build) |
| Skill 0.5 profile also at or below 8 (c2, robustness) | L1 economy | `lune run tests/run economy` | same | ran (build) |
| Grant below 50, ceilings unchanged (c2) | L1 economy | `lune run tests/run economy` (existing checks, line 170) | same | ran (build) |
| Arrow on a guide cabinet at 31 tickets, on a Basic claw at 50 (c1) | L3 | `studio-rehearsal` skill, `FirstHintTarget` beacon | `docs/reviews/first-claw-sooner-rehearsal.md` | todo |
| Hint gone after first claw play; line fits at 750x381 (c1) | L4 | `scripts/studio/measure-ui.luau`, one capture | `docs/reviews/first-claw-sooner-ui.md` | todo |
| Median minute of `FirstSpin` and share within 8 min (c2, real play) | L6 | analytics after publish | ledger evidence | todo |
| Risk high: data and receipt tests, re-run after fixes | L2 | `lune run tests/run --layer L2` | code review report | todo |

## Verdict
Needs decisions: the hint (criterion 1) is cheap and safe, but criterion 2 needs a gift of 20 more starting tickets, which is a product choice.
1. The hint alone cannot meet minute 8: the simulator shows 13 min mixed, and it cannot measure a hint. The number that moves it is `Config.StartingTickets` 20 to 40 (mixed 6, solo 3, slow 7).
2. The gift costs 20 tickets per new player (0.4 of a Basic claw). No payout, cap or odds changes. Farming ceilings stay the same.
3. The hint stage also fixes a small bug: with battles off, the server used up the arena offer on a hint that never shows.

## Daniel to approve
- [ ] Raise the welcome grant `Config.StartingTickets` from 20 to 40. Recommended (B40: one Config number, no new code path, works for slow players).
- [ ] Add the claw hint stage after match 1, shown in one session, with the ticket price and balance line.
- [ ] Risk high review: Opus code review plus re-review, because `DataService.guideStage` changes.

## Conflicts for Daniel
- **Grant or claw-only gift.** B40 gives 40 tickets, which can buy a cosmetic, not only a claw. Option C30 (first Basic claw costs 30) gives the same minutes but needs a new profile field and a `WheelService` price change, so more risk. D (free claw token) gives minute 0. Recommendation: B40. Only Daniel can choose, because it changes what a new player receives.
- **Slow player margin.** At 0.6x skill the first claw is at minute 7, one play under the line. A grant under 40 leaves it at 13. A value under 40 fails the slow profile.
- **Hint length.** Does the claw stage last 1 session or 2? A player who leaves at 31 tickets gets no hint on day 2. Recommendation: 1 now, then decide from the `FirstSpin` metrics.
- **UI lane skipped.** `ui-designer` did not run: the change is one text line on the existing hint panel, with the existing beam and arrow. The copy above is the game-designer draft. If Daniel wants a mockup, run `ui-designer` before the build.
- All simulator numbers rest on `Economy.ASSUMPTIONS` guesses (minutes per game, scores). The hint effect is not modelled. Real `FirstSpin` times decide.

## Card spec
Source: game-designer report, summarised to the decisions (it edited no files).
- **Stage order:** `cabinet`, then `arena` (only when `battlesLive`), then `claw`. `FirstSteps.stage(view)` rules in order: (1) nil if `FirstMogFinished`, a prize, or `seen.FirstSpin`; (2) "cabinet" if `FirstMatchFinished` is nil; (3) "arena" if `battlesLive` and (`ArenaOffered` nil or `offeredThisSession`); (4) "claw" if `ClawOffered` is nil or `clawThisSession`; (5) nil.
- **Server:** `DataService.guideStage` sends the stage in the Profile push. It sets `s.clawOffered` and `seen.ClawOffered = playSeconds` the first time it sends "claw" (same pattern as `ArenaOffered`). `FirstSteps.CLAW_OFFERED_KEY = "ClawOffered"`.
- **End:** the first claw play (`seen.FirstSpin`, written by `Analytics.step` in `WheelService.spin`, already built) or the end of the session. The client also stops when a `SpinWheel` call succeeds.
- **Copy:** see criteria. When the player cannot afford the claw, the arrow stays on the nearest free guide cabinet and switches to the claw within 1 s (`RetargetSeconds`) of the balance reaching the cost.
- **Pointer:** the client tracks models with tag `Config.Venue.ClawTag` ("PrizeClaw") through tag signals. A candidate has an enabled `PromptPart.ClawPrompt`. `pickClaw` matches `ClawTier` to `Config.FirstSteps.ClawWheel`. The arrow sits on `PromptPart`.
- **Unchanged:** hides while seated, in a menu or under a toast; x closes it; nothing pays; nothing points at the shop plus button.
- **Metrics:** share of new players with `FirstSpin` in session 1 (target 40% or more); median `FirstSpin` minute (target under 8); x-close share in the claw stage (over 30% means the copy is too pushy); D1 return.
- **Ethics check:** pass on all points (no loss framing, no grind, the hint never points at the shop, uses the existing spin path with odds and `ShopRestricted` rules, works for a child with no Robux).
- **Config:** `Config.FirstSteps.ClawWheel = "Basic"`.

## UI brief
No new screen. One text line on the existing first-hint panel and the existing beam and arrow. `ui-designer` not run (see Conflicts). The L4 row checks the line at 750x381.

## Economy check
Source: economy-analyst, read-only scratch run. `lune run tests/run economy` passes today (468 checks). Verdict: meets fair-first with B40. Safe against farming.

| Option | Extra tickets per new player | Mixed | Solo | 0.6x slow |
|---|---|---|---|---|
| Baseline (hint alone) | 0 | 13 | 6 | 16 |
| StartingTickets 30 | +10 | 7 | 4 | 13 |
| **StartingTickets 40 (recommended)** | +20 | 6 | 3 | 7 |
| StartingTickets 50 | +30 | 0 | 0 | 0 (a free paid-random spin before play, fails `economy.spec` line 170) |
| First claw costs 30 (new profile field) | 20 forgiven | 6 | 3 | 7 |
| Free claw token | 50 forgiven | 0 | 0 | 0 |

Recommended Config: `Config.StartingTickets = 40`. It is read only in `DataService.luau` lines 222 and 386 (`ProfileSchema.newPlayer`, `resetInPlace`); existing players are unaffected. Also: skill 0.5 and 0.4 reach Basic at minute 7 with grant 40. Pins at `economy.spec.luau` lines 396 and 397 change to `< 7.5`; add `Economy.TARGETS.firstClawMinutes = 8`. Epic claw: mixed 38, solo 21, slow 59 min.

## Proposed docs/design.md changes
- Line ~99: starting tickets 20 becomes 40, and "first Basic spin at about 14 minutes" becomes about 6 minutes mixed, 3 solo, 7 at 0.6x skill.
- First-session hint: "cabinet, then arena" becomes "cabinet, arena (only while battles are live), then claw until the first claw play or the end of that session".

## Trello description (paste-ready, under 15 lines)
First claw sooner (R-0076, audit P1). Risk high, Lane Risk high.
1. After match 1 a hint points to the Basic Claw: "Basic Claw: 50 tickets, you have 31".
2. New player reaches the first claw play by minute 8: `Config.StartingTickets` 20 to 40 (mixed 6, solo 3, slow 7 min; baseline 13, 6, 16).
3. No payout, cap or odds change. Farming ceilings unchanged.
4. Also stops `guideStage` from using up the arena offer while battles are off.
Tests: `firststeps` spec, new `firsthint` L2 scenario, `economy` spec, L3 beacon row, L4 phone capture.
Pack: `docs/cards/first-claw-sooner.md`. No UI files (one text line).

## Decisions 2026-12-02

Daniel: "40 tickets (Recommended)" (StartingTickets 20 to 40). PO: the claw hint shows for 1 session; no mockup for one text line.
