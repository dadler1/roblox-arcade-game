# Card pack: Bot partner at once at a co-op cabinet
Slug: coop-bot-at-once · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0078
Lane: Risk high · Product lane: game-design · Risk: high

Short form. No `ui-designer` run: the only screen change is one button on the existing waiting panel, built in the panel's current button style. The Risk is high because the button needs a client-to-server request (a `Net` remote). If the builder reuses an existing remote with no new one, Risk can drop to normal (then Lane is UI); say so in the hand-off. No `economy-analyst` (no payout amount changes).

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0078 | "now that you have the new opengame skills, could you do a full audit of the game and identify feature/ui/economy improvements that we can implement?" (approved audit proposal "P3 Bot partner at once") | A solo player at a co-op cabinet can start with the bot partner at once, with no 20 s wait. Check: coop spec; Studio solo start. |

Source: `docs/reviews/audit-2026-12-02-features.md` finding 6.

## Design decision (the pack says which)
**Both.** A "Play with bot" button shows at once on the waiting panel, beside the old behaviour: the 20 s timer (`Config.CoopPractice.WaitSeconds`) keeps running for a human partner, and the round starts as practice when it ends. A human partner who sits down during the wait still starts a normal pair round. The button starts practice with the bot now. The player chooses, so the wait for a human stays possible.
- Practice rules stay the same: half tickets from the `CoopPractice` pool key (`Config.Payouts.CoopPractice.divisor = 2`, Share 10), no pair record, the idle gate (`MinInputs = 3`).
- Button label says what it does, in a child's words: "Play with bot" (the player-facing bot is the existing practice helper; use its in-game name from `Config.DevBot`/`GameCopy`, builder to confirm; the audit text called it "Buddy Bot").
- The button shows only when the player is alone at a game in `Config.CoopPractice.Games` (Tower Stack, Bottle Splash, Snack Tray Tilt). Brick Buddies stays human-only.
- A rule in the server decides whether the request is valid (player is seated, alone, station is waiting, game allows practice). The client never decides.

## Preferences and lessons applied
Brief slice of `docs/product/preferences/game-design.md` (pasted):
- **Originality and brands.** Games are original: no recreation of a specific existing game, no real brand names. The audience is young (13 to 15 and younger): run the ethics check for any reward, random or paid element; read `docs/review-policy-aura.md`, `docs/review-policy-odds.md` and `docs/review-policy-mog.md` before touching battles or wheels.
- **Naming.** Player-facing text says Aura, the game is "The Aura Arcade". Internal ids keep old names so saved data and remotes work (`mog`, Bagel Tennis is `SpellVolley`).
- **Fun is checked by a child's eye.** Streak, combo and near-miss displays only where they suit the game (Daniel, 2026-11-04); every scoring event still gets feedback. Objectives are clear in five seconds without reading; each game has a distinct hero visual; all arcade games share one shell and art system.
- **The arena** is empty unless a tournament runs; casual battles happen in a private arena and look like idling to others; people can watch tournaments, not private battles.
- **A battle screen shows one decision at a time** with an obvious clock and who is winning.
- **Social spaces come with people and seats** (a dance floor has a DJ and dancers; a lounge has sitters). NPCs can be challenged; a venue rebuild never silently drops an interaction.
- **Small removals use a config switch** (`Config.ArcadeSigns.Disabled`) so the item can return in one line.
- **Daniel decides policy and design-direction questions in the chat** (options, recommendation first), and the answer is recorded in the pack. A ticked box or silence is not approval.
- **Spec, then plan:** `game-designer` writes the card spec with Player goal and MDA, acceptance criteria, a Test plan and the trend it follows; it says which `docs/design.md` lines change.

Lessons: I grepped `docs/quality-lessons.md` for mastery, quest, co-op and bot. No row names them (the only "quest" hits are the word "request"). Two UI rows apply to the new button:
- 2026-11-04, "the door label 'Arena' is ambiguous": "A door, sign or button label says what the thing does or what is behind it, in the words a child would use ... not a bare place name that could mean several things." So the label says "Play with bot", not "Practice" or "Solo".
- 2026-11-18, "there are a lot of issues with the UI having off-center elements ...": "A UI change is not done until someone has opened the screenshots." The builder opens its captures of the waiting panel (phone landscape 750x381 first) and checks the button is centred and does not overlap the countdown or the practice line.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash) | [x] 2026-12-01, the commit "Add Play with bot to the co-op waiting panel (R-0078)" |
| Code review (docs/reviews/coop-bot-at-once-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] (one button; ui-reviewer on phone landscape) |
| Economy checked, if Economy lane | n/a (no payout change) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/shared/Config.luau` (SHARED, named explicitly): a small `Config.CoopPractice` addition only if a tunable is needed (for example the button's delay, default 0). No payout field changes.
- `src/shared/Net.luau` (SHARED): one new client-to-server remote (for example `CoopPracticeNow`), unless an existing station remote can carry the request. This is why Risk is high.
- `src/server/StationService.luau` (waiting block about lines 725 to 750; a new handler that starts the match through the same `startMatch` path and checks the player is seated, alone and at a `CoopRules.canPractice` game).
- `src/server/CoopRules.luau` (a pure check, so Lune can test it).
- `src/client/WaitingPanel.luau` (the button; the panel already reads `practiceLine`).
- `src/shared/GameCopy.luau` (button text).
- `tests/specs/coop.spec.luau` (SHARED spec file), plus an L2 scenario in `tests/scenarios/` for the request.

Parallelism: this pack edits `Config.luau` only if a tunable is added, and pack `new-games-mastery-quests` edits it for sure. Run them one after the other. Names checked: `docs/cards/coop-bot-at-once.md` did not exist before this pack (Glob; `git ls-files` was not available to this agent, so the builder must run it once before commit).

Verify before building: the 20 s wait is real. `StationService.luau` line 727 sets `coopWait` to `Config.CoopPractice.WaitSeconds` when a practice game has one occupant, and `task.delay` calls `startMatch` after it.

## Acceptance criteria
- [ ] [spec] (R-0078) A solo player seated at a co-op practice game (Tower Stack, Bottle Splash, Snack Tray Tilt) sees "Play with bot" at once, and the round starts as practice with no 20 s wait after one tap.
- [ ] [spec] The 20 s timer still starts the practice round if the player does nothing, and a human who sits during the wait still gets a normal pair round.
- [ ] [spec] The request is refused when: the player is not seated at that station, a second player is seated, the game is not in `Config.CoopPractice.Games`, or a match is already running.
- [ ] [spec] Practice pay is unchanged: half tickets from the `CoopPractice` key, no pair record, `MinInputs` gate still applies. No payout amount changes.
- [ ] [ui] The button label is "Play with bot" (or the confirmed bot name), it does not overlap the countdown or the practice line, and it is centred on phone landscape 750x381.
- [ ] [spec] The remote has a server-side rate limit or a once-per-wait guard (a spam of requests starts one match only).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| Solo player starts practice at once | L1 | `lune run tests/run coop` (new cases on the pure rule in `CoopRules`) | test output | done |
| Request starts the match through the real station path | L2 | `lune run tests/run --layer L2 coop` (new scenario: seat one player, send the request, match starts, no 20 s wait) | test output | done |
| Timer still starts practice; human partner still gets a pair round | L2 | `lune run tests/run --layer L2 coop` (two new scenarios) | test output | done (one scenario covers both) |
| Refusals (not seated, two players, game not allowed, match running) and spam guard | L2 | `lune run tests/run --layer L2 coop` | test output | done (two players at L1) |
| Practice pay unchanged, no payout amount change | L1 | `lune run tests/run coop` and `lune run tests/run economy` plus a diff check of `Config.Payouts` | test output, `git diff` of Config | done (Config not touched) |
| Studio solo start | L4 | Studio solo start: `studio-rehearsal`-style run, sit at Tower Stack alone, tap the button, round starts under 2 s; repeat for Bottle Splash and Snack Tray Tilt | `docs/reviews/evidence/coop-bot-at-once/` (console log plus one capture) | todo |
| Button placement and label | L4 | `scripts/studio/measure-ui.luau` at 750x381, then open the capture | `docs/reviews/evidence/coop-bot-at-once/` | todo |
| Risk high: re-run after fixes | L2 | `scripts/check.sh` and the coop L2 scenarios, again after the code review fixes | check output | todo |

## Hand-off
- Done: "Play with bot" on the waiting panel, the pure rule `CoopRules.practiceNowAllowed`, the once-per-wait guard, L1 and L2 tests. The button reuses the `PlayAgain` remote (no new remote), so Risk can drop to normal. Detail: `docs/reviews/coop-bot-at-once-build.md`.
- Unverified: Studio solo start at the three games, and the button measure at 750x381 with a capture (L4).
- Files held: none after the commit.
- Next session needs: the PO Studio rehearsal for the two L4 rows.
- Outstanding items: the two L4 rows of the Test plan.

## Verdict
Ready to approve. Daniel already approved the proposal on 2026-12-02. The 3 things to know:
1. Both options stay: a "Play with bot" button at once, plus the old 20 s timer and the human-partner path. Practice pay stays at half.
2. Risk is high only because the button needs a new `Net` remote. The code review needs Opus plus a re-review. A reused remote lowers it.
3. This pack can touch `Config.luau`, as pack `new-games-mastery-quests` does. Run them one after the other.

## Conflicts for Daniel
None. No payout amount changes.

## Decisions 2026-12-02

PO: reuse an existing station remote if one fits (then Risk normal); a new remote keeps Risk high with the Opus review.
