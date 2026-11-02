# Card pack: Add a quest board with daily and weekly goals (X2, re-spec)
Slug: x2-quest-board · Trends brief: current · Date: 2026-11-01
Lane: Risk high (UI and Economy too)
Risk: high (pays tickets through `DataService.addTickets`, adds quest state to `ProfileSchema`, daily and weekly claims)

## Status
Added by the main session after the run: this pack was written before the status table existed in the card-pipeline format.

| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-11-01, with the economy re-run done |
| Built | [x] X2a (rules, service, payouts, hooks, dev commands), X2b-1 (Goals button, panel, toasts) and X2b-2 (lobby QuestBoard with prompt, Show me beam, confetti) 2026-11-01. Left out on purpose: the shared UI kit parts (UI.pips, progressBar, questRow, countUp stay local helpers in Quests.luau) and FirstHint.pointAt (the beam is its own Pointer.luau so FirstHint is untouched). The board is a part-built placeholder at x 47.5 between the lobby planters; the venue redesign (VR6) replaces it |
| Code review (docs/reviews/x2a-code.md) | [x] X2a: Opus review, 1 Blocker and 1 Major fixed |
| Fixes re-reviewed | [x] X2a: pass 1 of 2 ready (docs/reviews/x2a-code-2.md); its one Minor (clock skew) fixed |
| UI checked | [x] X2b-1: offline review done (docs/reviews/x2b-ui.md, 1 Blocker and 5 Major fixed). Studio 2026-11-01: HUD row at 750 wide matches the brief; the panel was measured at the three device sizes by re-parenting it into fake screens (the device simulator blocks the click tool): no button under 44 px, no text under 16 px, nothing outside the panel on phone landscape (640x284, compact), phone portrait (368x600) and tablet (640x600); goal done, All done today, unlock and swap flows ran end to end |
| Economy checked after build | [x] 2026-11-01: the simulator (tests/lib/economy.luau) now models quest and gift income and an expected-value catalog pace; quest share is 24.1% for the casual profile (analyst: 24.1%), 12.9% for the grinder, all under the 30% trigger, and the first Basic spin with quests is 13 minutes for a new player. Its 80%-of-catalog days run about 10% slower than the analyst's Monte Carlo medians (casual 90 against 82) |
| Playtested | [ ] X2a/X2b-1 ran in Studio with dev commands (pay once, ceilings, day roll, swap); no two-client or real-match playtest yet |

## Verdict
Needs decisions: the design, UI brief and economy check agree on the core (3+3+4 a day, 30 a week, per-slot pause-not-reset, UTC days, losses count, fair-first targets met), but six spec points need your call or a spec fix before build.
1. Quests lift a casual player from 38.5 to 52.8 tickets a day (59.2 with the daily gift): a Basic spin every 0.84 days instead of 1.3, and progression about 54% faster than the catalog was sized on. Re-run the 90-day catalog sim before approving.
2. `forfeitWin` must come out of `CountOutcomes` (an alt pair can finish Together goals in seconds), and Decision 7's "at most 4 tickets a day" claim for alt pairs is wrong (the ceiling is 10 a day + 30 a week per account).
3. ~~The Together slot and the starter mog goal depend on NPC regulars (NPC1), which is not built.~~ **Corrected by the main session:** NPC regulars are built (NPC1, commit 5c1e0dd; TN1 uses them and ONB1 leads a new player to a tutorial regular), so a solo player can finish `finishMog`. The agents trusted `docs/arcade-plan.md`, which still lists NPC1 as to do.

**Build notes (X2a, 2026-11-01):** `MinMatchSeconds` (15) applies to every counted match outcome, not only solo "done" plays, and a match under it does not unlock the board either (review finding: two accounts could clear Together goals with instant matches). Mogs have no minimum; the ceilings (10 a day, 30 a week per account) cap what an alt can gain. A refresh with Duels off replaces any unfinished mog goal. X2b should show its unlock toast on the `QuestState` change `{ kind = "unlocked" }` and the weekly moment on `{ kind = "weeklyDone" }`.

## Daniel to approve
**Economy re-run done (docs/reviews/x2-quest-board-economy.md, 2026-11-01): Daniel keeps the weekly at 30.** The weekly-20 fallback fired but moves heavy players by at most one day; the real lever is the planned 10-item catalog drop, which Daniel approved moving from about day 45 to about day 35 (2026-11-01, applied in `docs/design.md`).

Decided by Daniel on 2026-11-01: everything ticked below, taking the recommended option each time. For the economy: ship in the soft launch only after the 90-day catalog re-run; keep 3/3/4 and a weekly 30, with a weekly 20 as the fallback. For the score targets: fix the copy and tune later. Later the same day Daniel approved the rest: the proposed `docs/design.md` changes (applied), the metric definition (quest share = quest tickets over total daily tickets including the daily gift, retune trigger 30%; the "first Basic spin under 10 minutes" tripwire is measured on the mixed new-player profile and watched in data), the UI-raised gaps (weekly wording "Goal days", quest toasts queue during a game or results panel, a locked board and an "unlocked" toast around `FirstMatchFinished`, a toast when a mog goal swaps for Duels off) and the catalog drop move. All of it goes into the build spec.
- [x] Build X2 for the soft launch rather than after it (arcade-plan.md line 108 says after). Designer recommends: for the soft launch.
- [x] Remove `forfeitWin` from `CountOutcomes` (economy-analyst, required). Optional `MinMatchSeconds` ~15 for `done` outcomes.
- [x] Define the weekly goal: pays once per UTC week, needs 3 new distinct days since the last payout, count resets to 0 on payment, unfinished days carry over (economy-analyst finding 4; spec only says "carry").
- [x] Rewrite Decision 7's farming line as per-account ceilings (10 a day + 30 a week each).
- [x] Keep slots 3/3/4, weekly 30, ceilings 10 and 30 (economy-analyst: keep). Fallback: weekly 20 if the 90-day catalog re-run shows heavy players hitting 80% before day 45.
- [x] Order of work: no change needed, NPC regulars are already built (the economy-analyst's finding 8 rested on a stale doc).
- [x] No holdout; before/after cohort comparison (designer recommends).
- [x] Studio-only practice bot counts toward the mog goal (designer recommends yes).
- [x] UI: add "Show me" (a beam on each goal row, reusing FirstHint via new `FirstHint.pointAt`). UI designer recommends yes (Clarity 4 to 5).
- [x] UI: HUD top-row change (ticket counter 168, Goals 48, Mog 96, tournament chip from x 360, 378 wide). UI designer recommends yes.
- [x] Reset wording: "New goals tomorrow" (spec) or a local clock time such as "New goals at 7 PM" (UI designer raised it; UTC midnight is evening in the Americas). Not a countdown either way.
- [x] Starter Score goal follows the game of the player's first match, not always Snake (UI designer recommends; first match itself does not count).
- [x] Goal copy: replace the spec's 5-8 word lines with the UI brief's short lines (game name counts as one word, e.g. "Snake: 10 fruit", "Play 1 game together", "Goals on 3 days") to meet "up to 4 words".
- [x] Score targets: either fix the copy ("1.5x the median round") or the numbers; against the simulator assumptions Snake 10 is 0.83x, Snack Drop 300 is 0.75x, Basket Toss 15 is 0.38x. Tune from `MatchScore` after the playtest.
- [x] Move "Finish a Mountain Racers run" out of the Score pool (it counts finishes, and Racers is 1-4 players).
- [x] Proposed docs/design.md changes (below): applied 2026-11-01.

## Conflicts for Daniel
Agents are cold-started and cannot be continued, so these were not sent back for a second pass; each has a recommended resolution above.
- **forfeitWin:** spec Config includes it, economy-analyst says it is an integrity hole (StationService ~line 299). Recommend the economy view.
- **Decision 7 farming claim** ("at most 4 tickets a day for alt pairs") is contradicted by the economy report (20 a day for a pair, plus welcome grant and gift each). Recommend rewriting.
- **"Up to 4 words" vs spec goal lines:** the spec's own pool breaks its acceptance criterion; UI designer supplies short lines. Recommend the UI lines.
- **Metric 4 and the "24%" figure:** the spec treats 24% as a pre-release estimate; economy-analyst finds 24.1% is the full-completion share of total income including the gift (27% without the gift, 31% for 0.6x skill) and that the 2026-10-31 figure measured something else. Define it as share of total daily tickets including the gift, retune trigger 30%. Its second tripwire ("first Basic spin under 10 minutes") is already tripped on the solo-cabinet path (6 min before quests); define it on the mixed new-player profile (14 min now, 11-13 with quests).
- **Spec vs unbuilt things:** (NPC1 is built; the agents' note was wrong.) The daily gift (B1b) is not in Config, so the gift numbers are provisional; the old B1b text says gift claims use X2's "paid above 0" rule, which X2 dropped, so the gift rule must be stated on its own.
- **UI-raised gaps not in the spec:** weekly-goal wording ("Goal days", not "this week"), quest toasts queue while in a game or on a results panel, a locked board and an "unlocked" toast before and at `FirstMatchFinished`, a toast when a mog goal swaps automatically for Duels off. Recommend adding to the spec.

## Card spec
(game-designer, verbatim apart from the pack-local note at "Proposed docs/design.md changes")

Label: Rewards

**Summary** — Once a player finishes their first match, they get three small daily goals and one weekly goal. Goals show as icons and numbers on a board in the Lobby (the lobby promenade after the redesign) and in a panel they can open from anywhere. Each daily goal takes about 2 minutes, so a full day is a short, complete 5-8 minute visit that ends with a clear "You're done for today" moment. The weekly goal rewards coming back on separate days without ever punishing a missed one. All quest tickets stay inside the fair-first ceiling: at most 10 a day plus 30 a week, paid through `DataService.addTickets`.

**Player goal & MDA**
- Mechanic: three goals, one per slot (Play, Score, Together), plus one weekly goal: "Finish a daily goal on 3 different days". Progress comes from server events only. A goal pays as soon as it is done; there is no claim button.
- Dynamic: each visit has a short checklist that sends players to different games, to a mog or to another player. Finished slots refill the next UTC day and unfinished ones wait. Separate days add up toward the weekly goal.
- Aesthetic: fellowship first (the Together slot pays the most), then challenge, then the satisfaction of finishing something.
- Needs: competence is strong (clear goals, progress like "1 / 2", losses count). Autonomy is OK: one free swap a day, and the slots pick from pools. Relatedness is OK: the Together slot covers mogs, board games and co-op, and NPC regulars count for mogs, so a player on their own is never stuck. The weakest is relatedness for players with Duels off and nobody to play with; see Metrics.

**Trend fit**
- **Followed: "Ranking now rewards 28-day retention" (Adopt).** Separate days over longer visits. Daily slots refill every UTC day; the weekly goal counts distinct days with a daily goal finished, not consecutive days.
- **Followed: "Chat needs an age check" (Adopt).** Every goal reads from an icon, a number and up to 4 words. No goal asks anyone to talk.
- **Followed: Rejected trends (resets, countdowns, FOMO).** Nothing expires. No countdown to new goals (copy says "New goals tomorrow"), no grid of missed days, no streak.
- **Tested: "Daily or event loops" (Test).** No public uplift numbers, so Metrics compares play days before and after release. The holdout is an open question.
- **Deliberately ignored: "Creator Rewards 10-minute floor" (Adopt as a target).** Goals are not stretched to 10 minutes. They are the short, complete core of a visit; tournaments, the wheel and boards fill the rest.

**Decisions**
1. **Three daily slots with fixed rewards.** Each slot draws from its own pool. Goals never mention tickets, spending, spinning, buying or exploring.
   - Play (3 tickets): "Play 2 different games"; "Play 2 arcade games".
   - Score (3 tickets): a running total at one solo game, such as "Eat 10 fruit in Snake", "Score 300 in Snack Drop", "Score 15 in Basket Toss", "Score 30 in Run and Escape" or "Finish a Mountain Racers run". Targets start at about 1.5 times the median round from the `MatchScore` analytics and are tuned after the playtest.
   - Together (4 tickets): "Finish a mog (regulars count)"; "Play a game with another player"; "Play a board game"; "Clear a Brick Buddies level together".
   - Why: Together pays the most because pillar 1 is now "Play together first". Mogs against NPC regulars count, so a solo player can always finish the slot.
2. **"Pause, not reset", now per slot.** Replaces the old rule that "a new set arrives only when the old set is finished".
   - At the first check after UTC midnight, finished slots get a new goal. Unfinished goals keep their progress and stay, however many days pass.
   - Why: under the old rule, a player with one goal unfinished got nothing new on return, so the return visit could be 1 minute long, against "short and complete".
   - Each slot can finish at most once per UTC day, so the 10-a-day ceiling holds by construction. `QuestRules` also keeps a `paidToday` record as a second safeguard.
3. **The day boundary is UTC midnight.** Matches X1's server-best-today board. Players see "New goals tomorrow", never a timer.
4. **The weekly goal is "Finish a daily goal on 3 different days" and pays 30.** The week starts Monday 00:00 UTC; pays at most once per UTC week. If not finished, the days already counted carry into the next week.
   - Progress shows as 3 pips, not a week calendar, so the board never shows "missed" days.
   - Why: this is the direct return-days goal that the 28-day ranking rewards.
5. **The tournament goal is folded into the mog goal for now.** Any finished mog counts, casual or tournament bracket. A daily "Enter a tournament" goal doesn't fit a 5-8 minute visit, because sign-ups open every 10-15 minutes (`Config.Tournament.IntervalMin`/`IntervalMax`). Instant forfeits and leavers don't count, same rule as `FirstMogFinished`.
6. **Duels off.** A player with Duels off is never dealt a mog goal. If they turn Duels off while holding one, it swaps automatically, without using their daily swap.
7. **Any finished match counts, including losses and plays after a game's daily cap is reached.** A match counts when its outcome is win, loss, draw, done (not forfeitWin, removed from `CountOutcomes` before build). Forfeit, left, dnf and forfeitWin never count.
   - Replaces the old rule that "only plays that paid more than 0 count". The old rule shut out weaker players and players who had already hit a cap.
   - Farming is not a concern: the fixed quest ceiling holds whatever the play count. A pair of alt accounts can gain at most 4 tickets a day from the Together slot.
8. **Goals pay automatically when they finish.** A toast shows the goal icon and the tickets earned. No claim button, so no "unclaimed rewards" nudge and no rewards piling up across days.
   - Payment uses `DataService.addTickets(player, n, AnalyticsEvents.quest("Daily"|"Weekly"))`, a Gameplay reason with SKU `Quest_Daily` or `Quest_Weekly`. These are earned tickets, so restricted players can spend them on spins.
   - Quest tickets don't count toward per-game caps, `VersusDailyCap` or the future AR2 shared arcade cap, and don't raise any of them.
9. **One free swap a day.** Replaces any unfinished daily goal with another goal the player can do; the slot keeps its reward. Never paid rerolls.
10. **First-session unlock with a head start.** Quests unlock at `FirstMatchFinished`, so they never crowd the first-minute hint.
    - First set is a fixed starter set: "Play 2 different games" already at 1 / 2 (the head start), a Score goal for a solo cabinet, and "Finish a mog (regulars count)".
    - Lines up with the ONB1 "arena" stage, which points the player at Pixel Pete. With Duels off, the third goal is "Play a game with another player".
11. **Exploring goals are dropped.** The old pool had "Visit the stage", which breaks "No tickets from exploring or roleplay". Secrets and the Sky Perch stay badge-only.
12. **Where the board lives.** A Model tagged `QuestBoard`. Its SurfaceGui is drawn on each client from that player's own goals.
    - For now, `Venue.ensure` adds a placeholder board in the current Lobby, following the `addSnackDropCabinets` pattern. A `VenueLayout` entry puts it in the lobby promenade for VR6.
    - The panel opens from the board's prompt and from a HUD entry, so players needn't walk back to the Lobby.
    - The R5 phone isn't built, so the phone app is out of scope.
13. **Save data.** One additive profile field, `quests`, no schema bump: `{ slots = {{id, progress, doneDay}}, swapDay, weekly = {days, progress, doneWeek}, paidToday = {day, earned}, unlocked }`.
14. **Scope.** One card of size M: rules, service, hooks, panel and placeholder board. Promenade art goes to VR6. If the build runs long, split at the UI: X2a (rules, service, payouts, dev commands) and X2b (panel, HUD entry, board).

**Open questions for Daniel (designer's)**
1. **When to build it.** `docs/arcade-plan.md` (line 108) puts X2 after the soft launch. Trends says the first week decides distribution, so the designer recommends building it for the soft launch.
2. **Holdout.** A holdout gives a clean measurement, but a group without quests earns up to 10 fewer tickets a day, which strains "fair to everyone". Recommendation: no holdout, a before/after comparison by cohort.
3. **Practice bot.** Should the Studio-only practice bot (`DevCommands("mog")`) count toward the mog goal for testing? Recommendation: yes, it can't exist in live servers.
4. **Tournament goal later.** Is a weekly alternative such as "Enter 2 tournaments" worth a follow-up card once the arena is in the redesign?

**Acceptance criteria**
- [ ] A new player sees no goals until their first finished match. The starter set then appears with "Play 2 different games" at 1 / 2.
- [ ] Progress comes only from server events: StationService match results, MogService match end and validated scores. No client remote can advance a goal.
- [ ] A loss counts. A forfeit, a leave or a dnf does not.
- [ ] A finished goal pays its slot reward exactly once, through `DataService.addTickets` with SKU `Quest_Daily` or `Quest_Weekly`. Replaying the same event pays nothing more.
- [ ] However events are combined, quests never pay more than 10 tickets in a UTC day or more than 30 for the weekly goal in a UTC week. A Lune fuzz test checks this.
- [ ] After a skipped day (or several), unfinished goals keep their progress, and finished slots have new goals.
- [ ] The weekly goal counts distinct UTC days with at least one daily goal finished. If it isn't finished, the count carries into the next week.
- [ ] A player with Duels off is never given a mog goal. Turning Duels off swaps an active mog goal without using the daily swap.
- [ ] Only one swap works per UTC day, and it never costs tickets or Robux.
- [ ] When all three dailies are done, the player sees a "You're done for today" moment. No countdown is shown anywhere.
- [ ] A spec checks that the pool has no spend, spin, buy, explore or "earn N tickets" goals.
- [ ] Quest tickets don't move `versus`, `snake`, the other cap records or `flexToday`.
- [ ] Every goal can be understood with chat off: an icon, a number and up to 4 words.
- [ ] The UI was measured on phone landscape (750x381), phone portrait (401x778) and tablet (1375x1032).

**UI brief (from the spec)** — Goal: know what to do this visit, see how close each goal is, and know when they're done.
- Information: per daily slot an icon, a short goal line, progress ("1 / 2") and the reward; for the weekly goal 3 pips and the reward; state of each goal (in progress, done today, new tomorrow); whether the free swap is used today; the "done for today" state; a first-time line explaining that goals wait for you.
- Actions: open the panel from the HUD and from the board; swap one goal; close.
- Toasts: progress steps and completion (icon plus tickets). The board's SurfaceGui shows the player's own goals, readable from where players stand.
- No purchase links, countdowns or missed-day grids.
- UI brief: run `ui-designer` (`docs/ui/x2-quest-board.md`).

**Art requests**
- Quest board about 8 x 6 studs: neon-80s mall notice board, marquee header, one flat SurfaceGui face. 3D modeler or `generate_mesh` delivers it for VR6; placeholder built from parts until then.
- Goal icons: one per goal kind (play, different games, score, mog, with a friend, board game, co-op, weekly days). Reuse existing game icons; otherwise Lucide, Tabler or Phosphor (MIT). No cosmetic-catalog items.

**Config**
```
Config.Quests = {
	Slots = { -- reward per daily slot; the sum is the daily ceiling
		{ pool = "play", reward = 3 },
		{ pool = "score", reward = 3 },
		{ pool = "together", reward = 4 },
	},
	DailyCeiling = 10, -- asserted == sum of Slots rewards
	Weekly = { id = "days", target = 3, reward = 30 }, -- distinct UTC days with a daily goal done
	WeeklyCeiling = 30,
	SwapsPerDay = 1,
	UnlockStep = "FirstMatchFinished",
	CountOutcomes = { "win", "loss", "draw", "done" }, -- forfeitWin removed before build (see the economy check)
	Starter = { "playTwoGames", "scoreSnake", "finishMog" }, -- playTwoGames starts at 1
	StarterNoDuels = "playWithPlayer",
	Pool = {
		-- { id, slot, kind, target, game?, text, icon, needsDuels? }
		-- play: playTwoGames (distinctGames 2), playArcade (arcadePlays 2)
		-- score: scoreSnake (10), scoreSnackDrop (300), scoreBasketToss (15),
		--        scoreRunEscape (30), finishRace (1)  -- start values, tune from MatchScore medians
		-- together: finishMog (1, needsDuels), playWithPlayer (1), playBoardGame (1), brickBuddiesLevel (1)
	},
}
```
- No existing key changes.
- Analytics changes: add `AnalyticsEvents.quest(kind)`, the SKUs `Quest_Daily` and `Quest_Weekly`, and the custom event `QuestDone` (goal kind, daily or weekly, playtime bucket). No names or ids.

**Metrics**
1. Play days: distinct play days in the first 7 and 28 days, for cohorts before and after release. If no gain, test the weekly goal at 2 days, or pair it with the daily gift (B1b).
2. Minutes to finish all three dailies: median should be 5-8. Over 10, lower targets. Under 3, raise Score targets.
3. Swap rate per goal id: over 40%, replace the goal. If Together finishes far less often with Duels off, add a solo-friendly Together goal.
4. Share of a casual player's daily tickets from quests: the 2026-10-31 estimate was 24%. Over 30%, or a new player's first Basic spin under 10 minutes, ask `economy-analyst` to retune.

**Ethics check** — all pass: no loss-framed pressure (goals pause, nothing expires, no streak, countdown or missed-day grid); no grinding to exhaustion (fixed ceiling, "done for today"); purchases separate from play; no pay-to-win; paid random items unaffected (quest tickets are earned tickets); social pressure positive (Together goals can be swapped, regulars count, no rankings or messages naming players); works for a 9-year-old with no Robux and no chat.

**How to test**
- Offline (Lune `tests/specs/quests.spec.luau`) on `QuestRules`: starter set, head start and the Duels-off variant; drawing by slot; which outcomes count; distinct games; unfinished goals waiting across skipped days; per-slot refills at UTC midnight; a single payout per goal; fuzz (no more than 10 a day and 30 a week); weekly goal distinct days and carry-over; one swap a day; pool check (no spend, spin, explore or ticket goals); `AnalyticsEvents` SKU and field limits. Then `scripts/check.sh` and ask `economy-analyst` to re-run the simulator with quest income.
- In Studio: (1) `("resetProfile")`, `("seat", "SnackDrop_1")`, play one round; goals appear with "Play 2 different games" at 1 / 2. (2) Play Snake; the Play slot finishes with exactly one payout; read via `("state")` or a new `("quests")` dev command. (3) `("mog", "win")` and check the Together slot. (4) New `("questDay", 1)` dev command moves the quest clock a day; finished slots refill, unfinished keep progress; do it three times and check the weekly goal pays once. (5) Use the swap twice in one day; the second is refused. (6) Turn Duels off; the mog goal swaps. (7) Measure the panel with `scripts/studio/measure-ui.luau` on the three devices.

*Original request:* "Slug: x2-quest-board. Re-spec card X2, the quest board with daily and weekly goals (existing spec at docs/cards-2026-10-31.md section 'X2: Add a quest board with daily and weekly goals', line ~605), against what has changed since it was written: the mog duels and tournaments are built, the arcade is being redesigned (docs/arcade-redesign.md puts the quest board in the lobby promenade), pillar 1 is now 'Play together first', and docs/trends.md says ranking now rewards return days over 28 days, chat may be unavailable (so goals must read without chat), and loss framing, reset streaks and FOMO timers are rejected. Goals should create reasons to come back on separate days with a short, complete daily visit (aim for 5-8 minutes), may include a mog or tournament goal, and must stay inside the fair-first economy (10 tickets a day plus 30 a week with its own ceiling, paid through DataService.addTickets)."

## UI brief
Written by ui-designer: `C:\Users\danie\dev\roblox-game\docs\ui\x2-quest-board.md` and mockup `C:\Users\danie\dev\roblox-game\docs\ui\x2-quest-board.html` (mockup not opened in a browser).
- Panel from a 48 px Goals button in the top HUD row (three pips for today) and from the board; two columns on phone landscape (rows use 208 of 214 px), one column on portrait and tablet. No gold primary button; gold only on rewards and "All done today!".
- Weekly goal shown as pips titled "Goal days", never a calendar. Swap is two steps: tap "Swap a goal", then pick a row.
- Quest toasts queue while the player is in a game, on a results panel or has the tournament card open; order on a busy day: goal-done toast, weekly card, "All done today" card (about 10 s, tappable away). Locked board and unlock toast before `FirstMatchFinished`; a toast when a mog goal auto-swaps for Duels off.
- Optional "Show me" beam per goal row (needs approval); HUD row resize needs approval (see Daniel to approve).
- Quality score: Clarity 4 · Feedback 5 · Reward moments 5 · Visual appeal 4 · Motivation 5 · Mobile and access 4 · Polish and cost 4. Nothing under 4. Benchmarks: daily-quest apps, stamp collections (missed day does not reset), Apple activity rings (pips used instead).

## Economy check
Verdict (economy-analyst): meets fair-first targets, safe on ceilings, but fix `forfeitWin` and the weekly-reset definition before build. Simulator run: `lune run tests/run economy`, 92 checks pass, `ENFORCE_FAIR_FIRST` already true. The simulator has no quest or gift income yet; the figures come from a deleted scratch spec assuming every goal is done daily.
- Casual: 38.5 -> 52.8 (+quests) -> 59.2 tickets/day (+quests+gift); days per Basic spin 1.30 -> 0.84. Quest share of all income 24.1% (27% without the gift, 31% at 0.6x skill).
- First Basic spin, mixed new player: 14 min now, realistically 11-13 with quests (7 only as an upper bound); slow player 19 -> 14-18; solo cabinets 6 -> 4.
- Worst case per account: a day 165 (175 on a gift step-7 day, 205 if that day also pays the weekly 30); a week 1,195 (was 1,050). Colluding pair 120 -> 150 a day; hub account 60 -> 75. No ticket or item transfer code exists in `src/`, so alt accounts only multiply their own ceilings.
- 28-day return value (casual): 7 days a week 33.2 Basic spins, 3 days 15.4, 1 day 4.3 (4.9 with carry). The weekly goal peaks at day 3 and is flat after, so there is no extra push beyond 3 days a week; optional A/B: tiered weekly (3 days = 20, 5 days = 10, same 30 ceiling).
- Progression is about 54% faster than the catalog sizing assumed: Epic every 1.7 days, Super Epic every 4.2. Re-run the 90-day catalog sim with quests and gift before approving.
- Recommended Config: keep Slots 3/3/4, DailyCeiling 10, Weekly 3 days / 30, WeeklyCeiling 30. `CountOutcomes = { "win", "loss", "draw", "done" }`. Optional `MinMatchSeconds` ~15 for `done`. If the catalog re-run shows heavy players at 80% before day 45, Weekly.reward and WeeklyCeiling 20.
- Tests: extend `tests/lib/economy.luau` and `tests/specs/economy.spec.luau` with quest and gift income and a quest-share output; raise the "solo caps plus versus cap" check from 150 to 175, plus 30 on a weekly-payout day.
- Ethics: pass. Caution: Together pays most, so it must stay finishable alone (NPC regulars) or it quietly excludes players with Duels off.
- Other findings: spec SKU wording in old X2 text is `Quest`, new is `Quest_Daily`/`Quest_Weekly`; update docs and `AnalyticsEvents`. Rests on assumptions (near-100% daily completion, average rounds, gift claimed every day, no transfers) to replace with `QuestDone`, `MatchScore` and gift-claim data. [B1b built 2026-11-01: the gift is manual, so "claimed every day" is replaced by the measured claim rate from the `DailyGift` event; at a 70% claim rate the casual share is 32.8% combined.]

## Proposed docs/design.md changes
Apply once approved (and with the spec fixes above):
- **Economy rules, "No tickets from exploring or roleplay" bullet:** X2 quest board: three daily slots paying 3, 3 and 4, refilled per slot at UTC midnight, and a weekly goal paying 30 for finishing a daily goal on 3 different days (pays once per UTC week, count resets on payment). Unfinished goals pause and never expire. Finished matches count, losses included (not forfeits or leaves). Quests never reward exploring, spending or spinning. Quest tickets sit outside the per-game, versus and arcade caps.
- **Hub world zone table:** Lobby: add "quest board (X2)".
- **Measurement:** add SKUs `Quest_Daily` and `Quest_Weekly`, and custom event `QuestDone` (goal kind, daily or weekly, playtime bucket).
- **Open questions, "Progression beyond cosmetics":** note X2 was re-specced on 2026-11-01 around return days.
- **"Superseded review cards":** note X2's "paid > 0" rule is replaced by "finished matches, losses included".
- **Economy numbers:** once the simulator includes quests and the gift, record the new casual rate (about 0.84 days per Basic spin) and the new worst-case ceilings.

## Trello description (paste-ready, under 15 lines)
X2 Quest board (re-spec 2026-11-01). Pack: docs/cards/x2-quest-board.md. UI: docs/ui/x2-quest-board.md and .html.
After the first finished match: 3 daily goals (Play 3, Score 3, Together 4) and a weekly "goals on 3 days" (30). Max 10 a day + 30 a week via DataService.addTickets.
- Server-only progress; finished matches count, losses included; forfeit/leave/dnf do not
- Unfinished goals pause (never expire); finished slots refill at UTC midnight
- One free swap a day; Duels off never gets a mog goal
- No claim button, countdown, streak or missed-day grid; every goal readable without chat
- Quest tickets outside per-game, versus and arcade caps; SKUs Quest_Daily/Quest_Weekly
- Fuzz test: never above 10/day or 30/week; weekly pays once per UTC week
- Lobby board (QuestBoard tag) plus HUD panel; measured on 750x381, 401x778, 1375x1032
Blocked on: the approvals listed in the pack (NPC1 is built).
