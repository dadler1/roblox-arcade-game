# Card pack: New games in mastery, quests and personal bests
Slug: new-games-mastery-quests · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0077
Lane: Standard · Product lane: game-design · Risk: normal

Short form. No `ui-designer` (no screen changes) and no `economy-analyst` (no payout amount changes: Mastery pays XP only, boards pay nothing, the quest reward amounts stay as they are).

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0077 | "now that you have the new opengame skills, could you do a full audit of the game and identify feature/ui/economy improvements that we can implement?" (approved audit proposal "P2 New games in quests") | 1. Fizz Float, Mole Mallet, Bottle Splash, Snack Tray Tilt and Tower Stack give Mastery XP. Check: mastery spec. 2. These games count for the daily arcade quest. Check: quests spec. 3. These games keep a personal best. Check: bestscores spec. |

Sources: `docs/reviews/audit-2026-12-02-economy.md` finding 3; `docs/reviews/audit-2026-12-02-features.md` findings 5 and 8.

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

Lessons: I grepped `docs/quality-lessons.md` for mastery, quest, co-op and bot. No row names them (the only "quest" hits are the word "request"). No lesson row applies. The brief slice line "Fun is checked by a child's eye" (2026-11-04) applies to the "New best" moment only if one is shown on a results card: keep it to the existing results feedback.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash) | [x] 8f964b9, fix e802fec |
| Code review (docs/reviews/new-games-mastery-quests-code.md) | [x] fixes in, PO checked |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | n/a |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/shared/Config.luau` (SHARED, named explicitly): `Config.Mastery.Tracks` (add `FizzFloat`, `MoleMallet`, `BottleSplash`, `SnackTray`, `TowerStack`: 10 to 15, under `MaxSavedTracks` 24), `Config.Quests.Arcade` (add `MoleMallet`, `BottleSplash`, `SnackTray`, `TowerStack`; `FizzFloat` is already there), `Config.BestScores.Games` and `Units` (add the games that are missing; `FizzFloat` is already there). Also remove the stale comment "Fizz Float joins Tracks when it ships".
- `src/shared/MasteryRules.luau` (line about 187, the comment on games without a track), only if the code needs a game-id mapping.
- `src/server/BoardService.luau` and `src/client/Boards.luau`, only if a co-op game needs a pair id board (see finding 5: "Co-op boards use a pair id, never a public name search"). Verify in code first.
- `tests/specs/mastery.spec.luau`, `tests/specs/quests.spec.luau`, `tests/specs/bestscores.spec.luau` (SHARED spec files).

Parallelism: this pack edits `Config.luau`, as does pack B (`coop-bot-at-once`). Run them one after the other, not in parallel. Names checked: `docs/cards/new-games-mastery-quests.md` did not exist before this pack (Glob; `git ls-files` was not available to this agent, so the builder must run it once before commit).

Verify before building (docs go stale): finding 3 says Quests.Arcade lacks four games. Config at `Quests.Arcade` (line about 2524) confirms only `FizzFloat` is present. `BestScores.Games` (line 736) lists Snake, SnackDrop, BasketToss, RunEscape, FizzFloat: Mole Mallet, Bottle Splash, Snack Tray Tilt and Tower Stack are missing. Fizz Float already has a best score, so criterion 3 is complete for it once the other four are added.

## Acceptance criteria
- [ ] [spec] (R-0077 c1) `Config.Mastery.Tracks` holds Fizz Float, Mole Mallet, Bottle Splash, Snack Tray Tilt and Tower Stack, and `MasteryRules.grant` returns XP (not nil) for a finish in each.
- [ ] [spec] (R-0077 c1) Every game in `GameRegistry` has a mastery track, so the next game cannot be missed. A game that must not have a track goes in an explicit, commented exemption list in the spec.
- [ ] [spec] (R-0077 c2) The five games count for the daily "Play 2 arcade games" quest (`Config.Quests.Arcade`).
- [ ] [spec] (R-0077 c3) Each of the five games has an entry in `Config.BestScores.Games` and `Units`, and a finish records a personal best. A co-op game records the pair score for each player (PO 2026-12-02: a pair id board is out of scope, Backlog card).
- [ ] [spec] No payout amount, cap, share or quest reward amount changes. The tracks count stays under `MaxSavedTracks`.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| c1: five games give Mastery XP | L1 | `lune run tests/run mastery` (new cases for the five ids) | test output in the builder's hand-off | todo |
| c1: every `GameRegistry` game has a track | L1 | `lune run tests/run mastery` (new case that loops `GameRegistry`) | test output | todo |
| c2: five games count for the arcade quest | L1 | `lune run tests/run quests` (new cases) | test output | todo |
| c3: five games keep a personal best | L1 | `lune run tests/run bestscores` (new cases; a player who leaves a co-op run gets no row and no best) | test output | todo |
| No payout or reward amount changes | L1 | `lune run tests/run economy` plus a diff check of `Config.Payouts` and `Config.Quests` amounts | test output, `git diff` of Config | todo |
| Whole suite and type check | L0 | `scripts/check.sh` (runs in the commit hook) | commit hook output | todo |

## Hand-off
- Done: 
- Unverified: 
- Files held: 
- Next session needs: 
- Outstanding items: 

## Verdict
Ready to approve. Daniel already approved the proposal on 2026-12-02. The 3 things to know:
1. Config-only change plus spec checks. No payout, cap or quest reward amount moves.
2. Fizz Float already has a quest slot and a best score, so only Mastery is new for it. The other four games gain all three.
3. This pack edits `Config.luau`: run it before or after `coop-bot-at-once`, not at the same time.

## Decisions 2026-12-02

PO: no decisions open; no payout amount changes.
