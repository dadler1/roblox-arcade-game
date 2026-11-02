## Code review: HUD3b, ticket gain and results card (review)
Lane: UI · Risk: normal · Trends brief: current (review again by 2026-12-31). No trend changed what I checked.

**Verdict:** fix first. 0 Blockers, 3 Majors, 4 Minors. The card, fly and held-counter design is sound and server authority is untouched (no remote, no payout change). The problems are all in the counter-hold edge cases and one spec criterion.

**Checks:** `scripts/check.sh` exits "Some checks failed", but 13809 checks pass, 0 failed. The failure is StyLua formatting in other sessions' files: `tests/specs/venuekit.spec.luau` and `src/shared/VenueLayout.luau` (probably more). `stylua --check` is clean on the four HUD3b files (Results, Main.client, UIArcade, Config). The commit hook runs on the whole tree, so the card cannot commit until those are formatted (`scripts/check.sh --fix`) or committed first. There is no Lune spec for Results, which is fine because it is client UI. The ArcadeKit functions it uses (`spinLit`, `flyCount`) are already specced.

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | `Results.luau:179-195` | `flyTickets` is only started inside `task.delay(0.4)`, which returns early if the card is already destroyed (`stub.frame.Parent == nil`, since `Destroy` clears descendants too). `onLand` is then never called. | A tap on OK, Leave or Play again within 0.4 s of the card opening, or a second MatchResult within 0.4 s (`Main.client:343` destroys the old card). `heldCount` stays at `before`. `State.changed` (`Main:151`) keeps writing `heldCount or tickets`, so the HUD counter shows the old value and never pops until the next MatchResult. Player-visible wrong balance (display only). | If the card is gone at 0.4 s, call `opts.onLand(1,1)` instead of returning. Better, make `close` call `onLand(1,1)` itself if the landing hasn't happened yet. |
| Major | `Results.luau:255` with `Main.client:343-345,329-333` | The old card's `task.delay(8, close)` is never cancelled. A second MatchResult destroys the old card directly (`resultsPanel:Destroy()`), so the old `close` still fires its `onClose = closeResults` later. | Result A opens, then result B within 8 s (quick Play again after a short Snake run, or a fast duel). A's timer fires while B's card is up. `closeResults` sets `resultsOpen=false` and `resultsPanel=nil` (B's reference, so the quest-toast gate and the next `Destroy` miss it) and calls `setHudVisible(true)`. Doors pop in under B's card. The counter button is no longer forced visible while B's stubs fly. Old landings also write stale `before`/`total` and clear `heldCount` while B's payout is pending. | Give `Results.show` a returned handle with `close()`. Have Main call that for the previous card instead of `:Destroy()`, so the `closed` flag is set and `onClose` runs exactly once, and cancel the delay (`task.cancel`) in `close`. Guard `closeResults` and `onLand` with a per-card token (`if resultsPanel ~= myPanel then return end`). |
| Major | `Main.client:365` | End of flight sets `ticketStub.set(math.max(total, profile.tickets))`. `max` can only overshoot. | (a) The heuristic at `:348` guesses "profile not yet pushed" but the push already included the payout. This happens when the push's delta differs from `msg.tickets`, e.g. a quest or gift grant landing in the same save, or any concurrent gain. Then `before` already contains the payout, `total = before + tickets`, and the counter ends `tickets` too high until the next profile change. (b) The player spends tickets (snack stool, wheel via a key or remote) during the 1.2 s flight. The counter ends too high. | The profile is the truth once the stubs land: `ticketStub.set(State.profile and State.profile.tickets or total)`. Use `total` only as a fallback when no profile exists. Also release `heldCount` before reading it. |
| Major (Studio) | `Results.luau:179-195` vs HUD3b criterion 3 | Reduced motion: `onLand(1,1)` runs inside the 0.4 s `task.delay`, and `heldCount` holds the old value until then. The spec says the counter shows the new value in the same frame, with no stub. | Reduced-motion player sees the old balance for 0.4 s with the card open. Criterion not met. | When `UI.reducedMotion()`, skip the delay and call `onLand(1,1)` synchronously at the end of `Results.show`. |
| Minor | `Results.luau:105-107,207,225-255` | Layout uses fixed px offsets inside a panel that scales down (0.92 x 0.88, aspect 400:290). Note is at y 168-204 and buttons are 52 tall anchored at the bottom. | Phone portrait 401x778: panel 369x267, content 243 high, so the buttons start at y 191 and the two-line Note (new best plus a note) overlaps them by about 13 px. Phone landscape 750x381: content 260, buttons start at 208, so it just fits. | Measure on PP. Either shrink the Note to one line when the buttons collide, or lay out hero, note and buttons with a UIListLayout. |
| Minor | `Main.client:285`, `:121` | `MatchStart` while a card is still open (a new match from another seat) leaves `resultsOpen` true, so the ticket counter stays on screen in-game. | The counter stays visible for up to 8 s over the new match. | Close the card (via the handle from finding 2) on `MatchStart`. |
| Minor | `Main.client:277,124` | `closeGame` at the 1.5 s mark calls `setHudVisible(true)`, so `Quests.setHudVisible(true)` shows Goals and the gift under the card. Doors and plus are correctly held back. | Goals button visible under the results card. | Pass `visible and not resultsOpen` to `Quests.setHudVisible`, or leave it if the mockup shows Goals. |
| Minor | `Main.client:348` | The `lastGain` race heuristic is correct for both orderings (push first: `before = shown - tickets`; MatchResult first: `before = shown`, and `State.changed` keeps `heldCount` during the push). | A coincidental equal-sized gain within 1.5 s makes `before` too low. The counter dips, then the fix in finding 3 makes the end value correct. | No change once finding 3 is fixed. Add a comment saying the profile is the final authority. |

### Checks you asked for
- **No fly outside MatchResult:** the only caller of `flyTickets` besides the Studio-only gallery (`UIKitGallery:273`) is `Results.luau:184`. Snack buys, spins and pack purchases create no stubs.
- **Stub count and cleanup:** `n = ArcadeKit.flyCount(amount)`. Each stub is destroyed in `tween.Completed` (`UIArcade:683`).
- **Timing by arithmetic:** the first stub leaves at 0.4 s. The last lands at 0.4 + 7 x 0.04 + 0.5 = 1.18 s (FlyMax 8), under 1.5 s. Studio should confirm it.
- **Spin meter values:** `paid` is `State.profile.paidTickets` and `before` is the counter value. `spinLit` subtracts paid tickets, so only earned tickets count. `litAfter` uses `before + msg.tickets`. Correct, because the payout is earned.
- **Gain of 0:** `heldCount = nil`, `onLand(1,1)` is deferred, and the counter is set to `before`. This is fine. `lastGain.delta` is only set for gains greater than 0, so a 0 result never matches the heuristic.
- **Reduced motion and no spin line:** `n == 0` falls back to `onLand(1,1)` (see finding 4 for the delay). "You can spin a prize wheel!" is gone from `src`. It remains only in `docs/ui/hud-overhaul.md` and `docs/sprint-3-plan.md`.
- **onClose twice:** guarded by `closed` (`Results:40-44`).
- **setHudVisible interplay:** `closeResults` calls `setHudVisible(current == nil)`. When the card closes first, `closeGame` later restores the doors. When the game closes first, `resultsOpen` keeps the doors hidden until close. `resultsOpen` is only cleared in `closeResults`, but the 8 s timer fires even if the card was destroyed from outside, so the doors can't stay hidden for more than 8 s.
- **Leaks:** the roll-up, meter and marquee loops are short and finite (at most 0.6 s). Their `.Parent` checks work because `Destroy` clears descendants. `task.defer(marquee.chase)` on a card destroyed in the same frame needs a glance in Studio. Cleanup of the pop and note tweens is ok. No NumberValue is created, and no references to removed things: the old confetti and `BestScores`/`TweenService` requires were removed from Main with no remaining uses (grep clean).
- **Fly origin:** after finding 1's fix, a card closed mid-flight leaves stubs flying from a destroyed frame. `centreOf` is called at 0.4 s, before the close in the normal case.

### Acceptance criteria (HUD3b, `docs/ui/hud-overhaul.md:339-343`)
| Criterion | Status | Where |
| --- | --- | --- |
| Stubs leave <= 0.9 s, counter reaches the new value <= 1.5 s | Needs Studio (arithmetic ok: 0.4 s and 1.18 s). Not met if the card closes within 0.4 s (finding 1) | `Results:180`, `UIArcade:663-690` |
| Stub count = `flyCount`, each destroyed on landing | Met | `UIArcade:659,683` |
| Snack buy, spin, pack purchase create no stubs | Met | only `Results:184` calls it |
| Reduced motion: counter shows the new value in the same frame, no stub | Not met (0.4 s delay) | `Results:179-195` |
| No `You can spin a prize wheel!` string | Met | removed from `Main.client` |
| Mini meter with 10 dashes | Met (`Config.Hud.SpinBulbs` = 10, bulbs named `MeterDash`); count in Studio | `Results:135-147` |
| A `Hero` ticket stub covering >= `HeroMinShare` (0.2) | Needs Studio. The node is named `Hero` and holds the `GainStub`. 80 px of about 260 high content is about 0.25 on PL, but it is a fixed 80 px | `Results:105-117` |
| At most 3 text sizes | Needs Studio. Labels are TextScaled with min/max (16/16/26-16/16), plus button and stub text. Likely 4 or more distinct sizes | `Results:72-102,205-217` |
| Census <= 9 excluding the detail line | Needs Studio. The Note line (server text such as "Daily limit reached...") is not excluded by the spec and can exceed the budget | `Results:198-217` |
| PL left edge >= 191 | Needs Studio. By arithmetic on 750x381 (323 usable): panel 392 wide, left = 375 + 16 - 196 = 195, so it just passes | `Results:36-38`, `Config:158` |

**Missing or untestable criteria:** nothing covers the held counter, a second MatchResult, a quick close before the stubs leave, or the 8 s timer, which are findings 1-3. The "same frame" reduced-motion criterion needs a hook to read `ticketStub.value` on frame 0. "Every stub destroyed <= 0.1 s after landing" is the same as the Completed handler and is only checkable in Studio.

**Needs Studio (queued):**
1. Timings: first stub <= 0.9 s, counter <= 1.5 s.
2. Stub count on a 30-ticket payout (8), and 0 `FlyStub` left after 2 s.
3. Reduced motion (after the fix).
4. Text sizes, census and `Hero` share on PL, PP and T.
5. PP overlap of Note and buttons.
6. PL left edge >= 191.
7. Quick close, double result and Play again flows.
8. Doors return after the card and after a game.
9. `bulbs.chase` on a card destroyed immediately.
10. A board game's WoodRim trim.

**Missing tests:** none required (client UI). Optionally extract the `before` / `total` arithmetic into a pure function with a spec: heuristic push-first, push-last, mismatched delta, gain 0.
