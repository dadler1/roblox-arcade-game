# Card pack: Add a 7-stamp daily gift that never resets (B1b)
Slug: daily-gift · Trends brief: current · Date: 2026-11-01
Lane: Risk high (UI and Economy too)
Risk: high (pays tickets through `DataService.addTickets`, adds `gift` state to `ProfileSchema`, adds `Net` remotes and a claim path)

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-11-01, "I approve all your changes" after the build, the reviews and the TL;DR of every recommended decision (manual claim, mogs not counted, no carry, 50% combined trigger, weekly quest goal stays 30, no holdout, the UI copy and 640x380 panel, playedDay far-future becomes no match) |
| Built | [x] 2026-11-01, offline only (no Studio): `GiftRules`, `GiftFlow`, `DayClock`, `GiftService`, `Gift.luau`, `Config.DailyGift`, `ProfileSchema.gift`, analytics `Gift_Daily` and `DailyGift`, dev command `("gift", ...)`, simulator reads `Config.DailyGift.Rewards`. See "Build notes" |
| Code review (docs/reviews/daily-gift-code.md) | [x] Opus review: 1 Major (payment rollback after the credit) and 5 Minors fixed; roblox-reviewer: no Blocker or Major, 9 Lows (5 fixed, rest accepted) |
| Fixes re-reviewed | [x] pass 1 of 2: ready (docs/reviews/daily-gift-code-2.md) |
| UI checked, if UI lane | [ ] (offline review, then Studio measuring) |
| Economy checked after build, if Economy lane | [x] simulator reads `Config.DailyGift.Rewards`; economy.spec pins 165/175/205 a day and 1,195 a week, gift share and the 50% combined share; 287 checks pass |
| Playtested, if player-facing | [ ] |

## Build notes (2026-11-01, without Studio)
- Built on the Amendments: mogs do not count (`GiftRules.counts` needs `kind == "match"`); a `Rewards` list with `CycleTotal` and `DayCeiling`; `AnalyticsEvents.gift("Daily")` (SKU `Gift_Daily`, Gameplay) and the custom event `DailyGift` (ready or claimed, step, bucket); `GiftRules.view` has `seen`, `GiftService` adds `seen` (also true when the quest board is unlocked) and `canSave`.
- `GiftFlow.claim` (new, pure) holds the claim order so Lune tests it: refuse when the visit can't be saved, move the card, pay, put the card back if paying throws. `GiftService` passes the real `DataService` calls in.
- `DayClock` (new) is the one UTC day for `QuestService` and `GiftService`; `("quest", "day")` and `("gift", "day")` move it together.
- Hook: `QuestService.onMatch` runs the goal work in a `pcall` and then calls `GiftService.onCountedMatch` (also for the match that unlocks the board). `QuestService.onMog` is unchanged and the gift ignores mogs. Not covered by a spec (needs the live services): that a quest error doesn't cost the gift is by construction (`pcall`), to be confirmed in review.
- Client: `Gift.luau` is started by `Quests.start` (it passes the toast kit), so `Main.client.luau`, `Menus.luau` and the HUD layout are untouched. `Gift.placeEntry` reads `Config.DailyGift.Entry`. `Quests.pending()` is exported and `FirstHint` waits on it. New icons `check` and `stamp` (glyphs). Gift cards are not soft and never dropped; the claim card waits for the panel to close.
- Review fixes (docs/reviews/daily-gift-code.md, Roblox reviewer clean): a payment that threw after `addTickets` had already credited keeps the claim (`GiftFlow.claim` takes `credited()`); a `playedDay` more than a day ahead becomes 0 (no match), not today, which differs from the Amendment text "pulled back to today" because that would make a gift ready without a match (a far-future `claimedDay` still becomes today); the ready card only shows when the visit is saved and is dropped from the queue if stale; a throttled claim gets the current gift back; the gift and goals panels close each other; `FirstHint` also waits while either panel is open; `("gift","day")` also refreshes the quests and `("quest","day")` also syncs the gift.
- Not built: gamepad selection of Claim, the optional "Show me", the Studio measuring, the HUD placement (the default entry at (244, 12) sits on the Mog button until the HUD session moves it through `Config.DailyGift.Entry`).
- Docs applied after approval (2026-11-01): the `docs/design.md` changes and the quest-board pack corrections (Amendment 8).

## Acceptance criteria
The checklist under "Card spec" below is the consolidated one ([rules], [save], [service], [analytics], [economy], [UI] tags; the spec's tags map to [spec]). Additions from the other agents:
- [ ] [ui] Gift ready, claimed and error states, copy and animations match `docs/ui/daily-gift.md`; every animation has a reduced-motion version; no new sounds (`Collect` on every claim, `LevelUp` only on stamp 7).
- [ ] [ui] On phone landscape 750x381 the panel (640x380 max) body fits with buttons >= 44 px and text >= 16 px (paper figure: 196 of 214 px); portrait uses two rows (4 + 3).
- [ ] [ui] The "Gift ready!" card shows "+5" (or "+15") and opens the panel when tapped, is never dropped from the queue, and the "+N tickets" card plays after the panel closes.
- [ ] [ui] The entry and panel are hidden for a player who has never finished a counted match; the entry has the stamped-today check.
- [ ] [economy] `Economy.giftReward` reads `Config.DailyGift.Rewards`; `economy.spec` pins the ceilings 165 / 175 / 205 a day and 1,195 a week, checks `perDayGift <= DayCeiling`, weekly gift `<= CycleTotal`, and quest share plus gift share `<= 0.5` for the four quest profiles.
- [ ] [economy] Combined retune trigger is 50%, not 35% (see Amendments).

## Verdict
Ready to approve, with recommendations the build proceeds on. Design, UI brief and economy check agree on the core (manual claim, 5 x 6 + 15 = 45 a cycle, at most 15 a day, no reset, no countdown), and the fair-first targets hold with the gift (casual 0.84 days per Basic spin; new player's first Basic spin 13 min, 16 at 0.6x skill).
1. Worst-case ceilings do not change (165 / 175 / 205 a day, 1,195 a week): the old figures already counted the gift. The quests-plus-gift share is 35.0% for the casual profile, so the spec's 35% retune trigger would fire on healthy data; use 50%.
2. Draft code already in the worktree (`GiftRules.luau`, `Config.DailyGift`, `Economy.giftReward`, a draft client) breaks the spec in places (mogs make the gift ready, the "ready" card can be dropped from the queue, brand-new players see the entry); the build must fix them (see Amendments).
3. The default entry position (244, 12) is where the Mog button sits; the HUD session owns the final spot through `Config.DailyGift.Entry`.

## Daniel to approve
Recommended, build proceeds with the recommendation (Daniel not available in this run):
- [ ] Manual claim button plus an automatic "Gift ready!" card; fall back to automatic payment if under 70% of ready gifts are claimed (designer).
- [ ] Mogs do not count toward the gift (fixed decision; revisit if mog-only visitors appear).
- [ ] No holdout; before/after cohorts (designer).
- [ ] A `Rewards` list in Config instead of the draft's `Reward`/`LastReward` (designer, economy).
- [ ] Own small gift panel, not a tab in the quest panel (designer, UI).
- [ ] First-time line "Stamps never go away. Come back any day." instead of the spec's "Skip a day, keep your place." (UI: the spec line mentions a missed day).
- [ ] Not-ready line "Finish 1 game / to open today's gift." (UI: shorter than 7 words).
- [ ] `PanelMax` 640x380 instead of 560x360 (UI).
- [ ] "+N tickets" card plays after the panel closes (UI).
- [ ] Combined quests-plus-gift retune trigger 50% (economy); the "first Basic spin under 10 minutes" tripwire becomes "under 5 minutes on the mixed path".
- [ ] Weekly quest goal 20 instead of 30: economy repeats its fallback, but Daniel already decided to keep 30 (2026-11-01). NOT applied.
- [ ] Optional "Show me" button on the not-ready state: recommended NO for this card (scope); a toggle exists in the mockup.
- [ ] Move the default entry off the Mog button's spot: left to the HUD session.

## Conflicts for Daniel
Each resolved on a recommendation; none blocks the build.
- **First-time and not-ready copy:** spec vs UI. Recommend the UI lines.
- **FirstHint change:** the spec adds the gift card's name to the toast check (`FirstHint.luau:91`); the UI designer found gift cards are already named `QuestToast`, so no name is needed, but the arena hint can flash in the gap between the two queued cards. Recommend the UI fix: export `Quests.pending()` and have FirstHint wait on it.
- **PanelMax:** spec 560x360, UI 640x380 (portrait two rows do not fit in 360). Recommend 640x380.
- **Metric 4 trigger:** spec 35% combined, economy 50% (35% is the model's own baseline). Recommend 50%.
- **Entry position:** default (244, 12) overlaps the Mog button (`Main.client.luau:189`); not fixed here because the HUD is being redesigned.

## Amendments (override the Card spec text where they differ)
1. Decision 10: replace the one-line FirstHint name change with an exported `Quests.pending()` that FirstHint waits on before showing the arena hint.
2. Decision 11 and Config: `PanelMax = Vector2.new(640, 380)`; also add `NarrowBelow = 480` (portrait two-row switch) to `Config.DailyGift` instead of the draft's inline number.
3. Copy: first-time line "Stamps never go away. / Come back any day."; not-ready "Finish 1 game / to open today's gift."; the claimed card plays after the panel closes.
4. Metric 4: combined trigger 50%; quests alone keep 30%. The "first Basic spin under 10 minutes" tripwire becomes "under 5 minutes on the mixed path" (the baseline solo path is already 5.7).
5. Draft fixes: `GiftService.onMog` (draft) must not make the gift ready; `GiftRules.counts` requires `kind == "match"`; analytics event name and SKU follow Decision 14; `Config` keys follow the Config block; `placeEntry` honours `AnchorPoint`; the "Gift ready!" card is never dropped, shows "+N" and opens the panel; `LevelUp` only on stamp 7; no entry before the first counted match; disabled buttons are not used as status lines.
6. `GiftRules.view` gains `seen` (has finished a counted match) and `canSave` so the client can hide the entry and show the saving-paused state.
7. Add a metric: share of claims made in sessions under 3 minutes (a 15 s game plus a tap pays about 2.6 minutes of casual earnings, thin against the 10-minute floor), from the `DailyGift` playtime bucket.
8. Quest-board pack corrections (docs only, after approval): its Card spec Decision 7 and Config block still list `forfeitWin`; its "gift claimed every day" assumption is replaced by the measured claim rate.

## Card spec
(game-designer, verbatim apart from "Decision 12" numbering notes; amendments above override it)

Label: Rewards

**Summary** — After a player's first counted match of the UTC day, a gift is ready. One tap on the gift panel stamps the next of 7 stamps and pays 5 tickets, or 15 on stamp 7, and then the strip starts again. A missed day never moves the strip backwards, and nothing on screen mentions missed days. This gives players a calm reason to come back on separate days, which is what Roblox's 28-day ranking rewards, and it adds at most 15 tickets on any day.

**Draft code already in the worktree.** `src/shared/GiftRules.luau` (untracked) and a `Config.DailyGift` table in `src/shared/Config.luau` (lines 789-809) already exist. There is no `GiftService`, `Gift.luau`, gift remote in `Net.luau`, gift SKU in `AnalyticsEvents` or `gift` profile field yet. The draft matches most of this spec, with three differences the build must fix:
- **Mogs count in the draft.** `GiftRules.counts` returns `QuestRules.counts(ev)`, which is true for any non-match event, so a mog would make the gift ready. Under the fixed decision only a counted finished match does (Decision 2).
- **Config names.** The draft uses `Reward` and `LastReward`; this spec uses a `Rewards` list (Config).
- **The economy simulator** still used its own constants (`tests/lib/economy.luau:60`, `QUEST_ASSUMPTIONS.gift`) instead of reading `Config.DailyGift` (the economy check found `Economy.giftReward` now reads `Config.DailyGift`; only the key names need to change).

**Player goal & MDA**
- Mechanic: one counted finished match on a UTC day makes that day's gift ready. One tap stamps the next stamp and pays it. After stamp 7 the strip starts over.
- Dynamic: a short "play one game, then open the gift" ritual on each visit. Players see the strip fill toward the big stamp 7. Skipped days simply don't add a stamp.
- Aesthetic: the satisfaction of a filling stamp card, and anticipation of stamp 7. This sits alongside the play itself and never replaces it.
- Needs: competence strong (clear rule, visible progress). Autonomy OK (any game counts, solo or together, win or lose). Relatedness weak, accepted: the gift is personal and the quest board's Together slot carries relatedness; shared gifts would break "tickets are never transferable".

**Trend fit**
- **Followed: "Ranking now rewards 28-day retention" (Adopt).** One stamp per distinct day: a reason to return on a separate day, not to stay longer.
- **Followed: "Chat needs an age check" (Adopt).** Icon, stamp strip, number and one button. No text to type and nobody to talk to.
- **Followed: rejected patterns** (loss framing, streak resets, countdowns, FOMO). No streak, no reset, no timer, no missed-day grid, no "you lost" copy.
- **Tested, with a change: "Daily or event loops" (Test).** The trends row says to test with holdouts. The spec uses before/after cohorts instead, as X2 does: a holdout group would earn up to 45 fewer tickets a week, which strains "fair to everyone". Recommended, build proceeds with this.
- **Ignored: the Creator Rewards 10-minute floor.** The gift adds no minutes and isn't meant to.

**Decisions**
1. **Manual claim with one big button, and the "ready" card shows by itself.** Recommended, build proceeds with this.
   - Why manual: the stamp landing is the reward moment kids remember. If the gift paid automatically it would be one more toast among the quest toasts and the strip would stay invisible. One tap is readable without chat and without reading.
   - Why the card shows by itself: nobody should have to know the gift exists to get it.
   - After the qualifying match: (1) the results panel closes as normal; (2) in the shared toast queue a "Gift ready!" card appears (gift icon and "+5", or "+15" on stamp 7) for `ReadyToastSeconds`, tappable to open the gift panel; (3) the gift entry gets a dot and bounces once (no looping wiggle, no repeat nag); (4) in the panel Claim stamps the stamp (animated, `Collect` sound) and a "+N tickets" card follows for `ClaimedToastSeconds`; (5) the entry then shows a small check and the panel says "Stamped today. Next stamp tomorrow." (a day, not a timer).
   - Fallback decided by Metric 2: if fewer than 70% of ready gifts are claimed, switch to automatic payment on the qualifying match (same rules, same toast, no Claim button).
2. **What makes a gift ready.** A finished match whose event has `kind == "match"` and passes `QuestRules.counts`: outcome win, loss, draw or done (`Config.Quests.CountOutcomes`); at least `Config.Quests.MinMatchSeconds` (15) long when the length is known; no forfeit, left, dnf or forfeitWin; mogs don't count (fixed decision). This replaces the old B1b wording "a play that paid more than 0 (the same rule as X2)", because X2 dropped that rule. Losses and plays after a game's daily cap count. `GiftRules.counts(ev)` is `ev.kind == "match" and QuestRules.counts(ev)`, so the test is shared, not copied.
3. **One hook: `QuestService.onMatch`.** It stays the single place a counted match is seen, including the first match that unlocks the board. Once `QuestRules.counts(ev)` passes, QuestService does its unlock or record work inside a `pcall`, sends `QuestState`, then calls `GiftService.onCountedMatch(player, ev)`, in both the unlock branch and the record branch. The `pcall` means a quest failure never costs the gift. `GiftService.onCountedMatch` calls `GiftRules.record`, which re-applies the shared `counts` (a cheap guard, not a second rule). GiftService does not require QuestService.
4. **Profile not loaded.** `QuestService.onMatch` already returns when `DataService.get` is nil, and so does the gift (in practice a player who left mid-match; nothing recorded is correct). Claims are refused when `DataService.canSave(player)` is false (temporary profile or lost lock), reason `"saving"`, so a kid is never shown a stamp that vanishes on rejoin. A ready state from a counted match is still recorded on a temporary profile, but not saved.
5. **One shared day clock.** New tiny server module `src/server/DayClock.luau` with `today()`, `shift(days)` and `offset()` on top of `QuestRules.dayOf` (UTC). It replaces QuestService's local `today` and `dayOffset`, so `("quest", "day")` and `("gift", "day")` move the same clock. Without it a gift made ready on the quest clock's day could never be claimed on a separate gift clock.
6. **A missed claim or a missed day.** A gift is claimable at most once per UTC day and only after a counted match that day (`playedDay == day and claimedDay < day`). An unclaimed gift on day D is simply not there on D+1 until the player finishes a counted match on D+1; then it is ready again at the same next step. The step moves only on a claim. No copy anywhere mentions yesterday. Any 7 consecutive claims cover each step once and pay exactly `CycleTotal` (45); no day pays more than `max(Rewards)` (15).
7. **Idempotent, safe claims.** The `GiftClaim` handler, synchronous with no yield: (1) throttle with `ClaimGapSeconds`; (2) check profile exists and `canSave`; (3) `GiftRules.claim(g, today())` sets `step` and `claimedDay`; (4) `DataService.addTickets(player, reward, AnalyticsEvents.gift("Daily"))` (never yields); (5) fire `GiftState`. The saved day and the ticket change cannot separate. A double tap is refused with `"claimed"` and changes nothing. Two servers: the session lock means one server holds a profile at a time; for clocks that disagree around midnight, `refresh` uses the quest board's skew rule (a `claimedDay` or `playedDay` more than one day ahead is pulled back to today; exactly one day ahead is left alone, so hopping from a D+1 server to a D server cannot claim twice). Accepted edge: claim day D on one server and day D+1 on another seconds later; each needs its own counted match and belongs to a different day number.
8. **Save state.** One additive profile field `gift = { step, claimedDay, playedDay }`. `step` is the last stamped step (0 = none yet; next claim lands on `step % Steps + 1`). `playedDay` lets a player who leaves and returns the same day keep a ready gift. `GiftRules.sanitize` returns a full, hole-free table in the `QuestRules.sanitize` style: junk, negative, NaN, infinite or non-number values become 0, strings are rejected not parsed, a step past the end becomes the last step. `ProfileSchema.reconcile` calls it and `ProfileSchema.new` defaults it. No `VERSION` bump: the field is additive with a default (reconcile fills it in; an older build keeps it as an extra and writes it back unchanged). Nothing is renamed or removed.
9. **Existing and new players.** Every current save has no `gift` field and gets `{0, 0, 0}`. The first counted match after the build ships makes stamp 1 ready. Nothing is back-paid, no "you missed N days" credits. New players: the first counted match unlocks the board and makes stamp 1 ready. The entry is hidden until the player has finished at least one counted match (`p.quests.unlocked`, or gift `step > 0`, or `playedDay > 0`), the same as the Goals button.
10. **First session and onboarding order.** The gift cannot appear before the first counted match, so it never competes with the S1/ONB1 "cabinet" hint. After the first match: "Goals unlocked!" first, then "Gift ready!" (server fires `QuestState` before `GiftState` in the same call; both cards join one queue). The ONB1 arena hint waits for both: `FirstHint`'s toast check (`FirstHint.luau:91`) gains the gift card's name, a one-line change [superseded by Amendment 1]. Ordering of two remotes fired in the same frame needs confirming in Studio check 2. If it fails, the gift card waits for the quest view before queueing.
11. **Client: its own small panel, sharing the Quests queue.** New `src/client/Gift.luau` holds the entry, the panel (strip of 7 stamps, today's reward, a Claim button, close) and the cards. Cards go through the Quests toast queue: `Quests.enqueue(build, soft)` is exported, so gift and quest cards never overlap and both wait while a game, a seat panel, a results panel or the tournament card is up. Gift cards are not "soft" and are never dropped. Recommended over a tab in the quest panel: it leaves the built X2 panel and its measured layout alone. Build proceeds with this.
12. **Entry placement is owned by the HUD session.** `Gift.placeEntry(button)` reads `Config.DailyGift.Entry` (Position, Size, AnchorPoint): anchor data only. Wiring with no edit to `Main.client.luau` or `Menus.luau`: `Quests.start` calls `Gift.start(hud, busyCheck, toastParent)`, and `Quests.setHudVisible` forwards to `Gift.setHudVisible`. Default position beside the Goals button (244, 12). When R5 (the phone) lands the gift becomes a phone app and the entry moves through `Config.DailyGift.Entry`.
13. **Remotes in `Net.luau`, none with payloads that decide anything.** `GiftRequest` (client to server, no payload; throttled with `RequestGapSeconds`; waits for the profile like `QuestRequest`). `GiftClaim` (client to server, no payload; any payload ignored; amount and step come only from the server). `GiftState` (server to client): `{ view, claimed = {step, reward}?, refused = reason?, becameReady = bool? }`; `view` comes from `GiftRules.view` and has no count of missed days.
14. **Analytics.** `AnalyticsEvents.gift(kind)` returns `{ type = "Gameplay", sku = "Gift_" .. kind }`, following `quest(kind)`. Payment uses `gift("Daily")`, SKU `Gift_Daily`, added to `allSkus`. Type Gameplay because `analytics.spec:47` asserts a type of "Gift" errors; these are earned tickets, so restricted players can spend them on spins. New custom event `DailyGift`: field 1 `ready` or `claimed`, field 2 step "1".."7", field 3 playtime bucket, value = tickets (0 for ready). 56 combinations, no names or ids.
15. **Outside the other caps.** Gift tickets don't move `versus`, `snake`, any other cap record, `flexToday` or the quest `paid` record, and don't raise any cap.
16. **Ceilings and alt accounts.** Per account: at most 1 claim and 15 tickets on a day number, 45 per 7 claims. The economy-analyst's worst cases (175 on a step-7 day, 205 with the weekly) already include the gift. Tickets and cosmetics are not transferable and no transfer code exists, so an alt only adds its own 45 a week to itself. A 15-second solo cabinet game is enough for an alt to qualify, which is acceptable because the alt gains nothing it can move.
17. **Dev commands.** `("gift", action, ...)`: `state` (default), `ready` (a fake counted match through `GiftService.onCountedMatch`), `claim`, `day` [n] (`DayClock.shift`, default +1, also refreshes the quests), `step` n (sets the last stamped step), `reset`. Output like `step=3 next=4 ready=true claimedToday=false day+2`. `("resetProfile")` also clears the gift.
18. **Scope.** One card, size M. If the build runs long, split at the UI: B1b-1 (rules, DayClock, service, save, analytics, dev commands, specs) and B1b-2 (Gift.luau, queue export, FirstHint wait).

**Open questions** (each recommended; build proceeds with the recommendation)
1. Manual claim or automatic payment: manual, with the auto "ready" card; automatic payment as the fallback if the claim rate is under 70% (Decision 1).
2. Should mogs count toward the gift? No, per the fixed decision. Revisit only if Metric 1 shows mog-only visitors.
3. Holdout: none; before/after cohorts.
4. A `Rewards` list or `Reward`/`LastReward`: the list.

**Acceptance criteria**
- [ ] [spec/rules] `GiftRules.counts` is true exactly when `ev.kind == "match"` and `QuestRules.counts(ev)` is true. A spec loops over every outcome, the 14/15-second boundary, a missing length and a mog event.
- [ ] [spec/rules] A claim with no counted match today is refused with "played". A second claim the same day is refused with "claimed". A refusal changes nothing.
- [ ] [spec/rules] Fuzz, 10,000 seeded runs of random matches, mogs, claims, double claims, day gaps 0 to 30, and two simulated servers at day and day+1 sharing one state: never more than 1 successful claim per day number; never more than 15 tickets on a day number; every 7 consecutive claims sum to exactly 45; skipped days never change `step`; `step` stays in 0..7.
- [ ] [spec/rules] Config spec checks: `#Rewards == Steps`, `sum(Rewards) == CycleTotal == 45`, `max(Rewards) == DayCeiling == 15`, all whole and positive.
- [ ] [spec/rules] Skew: `claimedDay` and `playedDay` of day+1 are kept; day+2 or more is pulled back to today. A claim at D+1 followed by a hop to D can't claim twice.
- [ ] [spec/save] `GiftRules.sanitize` gives a complete `{step, claimedDay, playedDay}` from nil, a non-table, junk keys, negative numbers, NaN, +-inf, huge values, string steps ("3"), floats (floored) and missing fields.
- [ ] [spec/save] `ProfileSchema.reconcile` sanitizes `gift`, `new()` contains it, `VERSION` stays 2, and a v2 save without `gift` reconciles to step 0.
- [ ] [spec/service] The first counted match of a UTC day, including the board-unlocking match, makes the gift ready. A forfeit, leave, dnf, forfeitWin, a match under 15 seconds or a mog doesn't.
- [ ] [spec/service] A claim pays once through `DataService.addTickets` with SKU `Gift_Daily`, and changes no cap record, `quests.paid` or `flexToday`. Double-tapping Claim pays once.
- [ ] [spec/service] Claims are refused on a temporary profile or a lost lock. No client payload changes the amount or step.
- [ ] [spec/service] A thrown error in the quest update doesn't stop the gift update for the same match.
- [ ] [spec/analytics] `Gift_Daily` is in `allSkus` and unique, SKUs stay within 100; the `DailyGift` fields validate and combinations stay within 8,000; `gift("Daily").type == "Gameplay"`.
- [ ] [spec/economy] `tests/lib/economy.luau` reads `Config.DailyGift.Rewards`, and `economy.spec` still passes with `ENFORCE_FAIR_FIRST`.
- [ ] [spec/ui] The entry is hidden before the first counted match ever. Its states read with no chat and no reading: ready (dot plus one bounce), stamped today (check), not ready.
- [ ] [spec/ui] The panel shows 7 stamps, the next stamp highlighted with its reward, and a Claim button only when ready. No countdown, missed-day mark or purchase link anywhere in the gift UI.
- [ ] [spec/ui] Gift cards wait in the shared queue during a game, a results panel and the tournament card. On the first match "Goals unlocked!" shows before "Gift ready!", and the ONB1 arena hint waits for both.
- [ ] [spec/ui] Measured at 750x381, 401x778 and 1375x1032.

**UI brief (from the spec)** — Goal: see at a glance whether today's gift is ready, open it with one tap, and watch the strip move toward the big stamp. Information: the 7 stamps (stamped, next, still to come); each stamp's reward, stamp 7 visibly bigger; today's state; a first-time line; loading, error ("Couldn't load your gift") and saving-paused states. Actions: open from the entry or the ready card; Claim; close. Cards: "Gift ready!" and the claimed card. Reduced-motion version needed. Nothing near Claim links to the shop or wheels; no timers, no copy about yesterday.

**Art requests** — Gift-box icon and stamp icon for `src/client/Icons` (Lucide "gift" and "stamp" or Tabler equivalents, MIT); no catalog items. Stamp-landing sound: reuse `Sfx` "Collect".

**Config** (proposed; replaces the draft's `Reward` and `LastReward`)
```
Config.DailyGift = {
	Steps = 7,
	Rewards = { 5, 5, 5, 5, 5, 5, 15 }, -- per stamp; asserted #Rewards == Steps
	CycleTotal = 45, -- asserted == sum(Rewards); the most 7 claims can pay
	DayCeiling = 15, -- asserted == max(Rewards); one claim a day
	RequestGapSeconds = 0.5,
	ClaimGapSeconds = 1, -- the rule itself is one claim per UTC day
	ReadyToastSeconds = 3,
	ClaimedToastSeconds = 4,
	LoadTimeoutSeconds = 5,
	PanelMax = Vector2.new(560, 360), -- AMENDED: Vector2.new(640, 380)
	-- AMENDED: NarrowBelow = 480,
	Entry = { -- anchor data only; Gift.placeEntry reads it so the HUD redesign can move it
		Position = UDim2.fromOffset(244, 12),
		Size = UDim2.fromOffset(48, 48),
		AnchorPoint = Vector2.new(0, 0),
	},
}
```
Why a list: the economy-analyst can retune any single stamp without a code change, the panel draws every stamp's reward from one source, and the spec asserts the totals. No existing key changes; the counting rule reuses `Config.Quests.CountOutcomes` and `MinMatchSeconds`.

**Metrics** (before/after cohorts, no holdout)
1. Distinct play days in the first 7 and 28 days, before and after release, and against the X2-only cohort. If no gain on top of X2, try a bigger mid-cycle stamp (`Rewards[4] = 10`) inside the same 45, or fold the gift into the quest panel.
2. Claim rate (`DailyGift` claimed over ready) per step. Under 70%, switch to automatic payment. If one step is much lower, check that step's copy and art.
3. Claims per player per week, and the share reaching stamp 7 within 14 and 28 days (descriptive only). If stamp 7 is rare among 3-days-a-week players, consider `Steps = 5` with the same `CycleTotal`.
4. Gift share of ticket income (`Gift_Daily` over all sources), expected about 10% for a casual player. If quests plus gift go over 35% [AMENDED: 50%], or a new player's first Basic spin drops under 10 minutes [AMENDED: 5 minutes on the mixed path], ask `economy-analyst` to retune.

**Ethics check** — all pass: no loss-framed pressure (no streak, reset, countdown, missed-day grid or "you lost" copy; an unclaimed gift is simply not offered the next day and the step never moves back); no grinding (one claim a day, one match is enough, "Stamped today" is a clear done moment); purchases separate from play (no shop, wheel or pack link, no "claim double" or Robux catch-up); no pay-to-win; paid random items unaffected (earned Gameplay tickets); social pressure positive (personal, nothing public); works for a 9-year-old with no Robux and no chat.

## UI brief
Written by ui-designer: `docs/ui/daily-gift.md` and mockup `docs/ui/daily-gift.html` (mockup not rendered in a browser; nothing measured on a device).
- A self-contained 48 px gift entry with four states (hidden, not ready, ready = gold dot that bounces once, stamped today = green check in the other corner). The panel is one strip of 7 stamps, stamp 7 about 1.4x bigger (two columns wide in portrait), one gold Claim button, and a status line instead of a disabled button. Claim: an ink mark slams down (`Collect`) and "+5" rises; stamp 7 adds `LevelUp`, in-panel confetti and "Full card!".
- Cards in the Quests toast queue: first match shows "Goals unlocked!", then "Gift ready!" (tap opens the panel), then the arena hint. Reduced-motion version for every animation. No new sounds. New icons needed: `check` and `stamp` (`gift`, `ticket`, `play`, `spinner`, `star` exist).
- Paper layouts: 750x381 panel 640x284, body 196 of 214 px; portrait two rows (4 + 3), panel about 356 tall; tablet one row, 640 wide. Buttons >= 44 px, text >= 16 px.
- Quality score: Clarity 5 · Feedback 5 · Reward moments 5 · Visual appeal 4 · Motivation 5 · Mobile and access 4 · Polish and cost 4. Nothing under 4.
- Changes to the spec: see Conflicts and Amendments. Open UI questions: which first-time line (recommended: UI's), optional "Show me" on the not-ready state (recommended: no), `PanelMax` 640x380 (recommended: yes).

## Economy check
Written by economy-analyst: `docs/reviews/daily-gift-economy.md`. `lune run tests/run economy`: 230 checks pass before and after. Verdict: meets fair-first targets, safe against farming; one change (the combined trigger).
- Casual days per Basic spin: 1.30 play only, 0.95 with quests, 0.84 with quests and gift (1.06 at 0.6x skill). New player's first Basic spin: mixed 14.2 to 13.0 min, 0.6x skill 19.1 to 16.1, solo cabinets 5.7 to 4.2. The gift is not load-bearing: at 0% claimed every target still passes. `ENFORCE_FAIR_FIRST` stays true.
- Ceilings do not change: normal day 165, step-7 day 175, step-7 day with the weekly 205, week 1,195 (weekly 20: 195 and 1,185). A new account's first day 185, first week 1,215. A rolling 24 h window 220. The boost does not touch gift tickets.
- Income shares (28-day, weekly 30), gift / quests / quests+gift: casual 10.9 / 24.1 / 35.0%; board gamer 11.6 / 25.9 / 37.5%; 0.6x casual 13.6 / 30.3 / 43.9%; slow new player 12.3 / 27.4 / 39.8%; grinder 5.8 / 12.9 / 18.7%. Hence: keep the 30% quest-only trigger, set the combined trigger to 50%.
- 28-day gift value by play days a week (claims = play days): 7 days 180 tickets (3.6 Basic spins), 5 days 120, 4 days 100, 3 days 70 (1.4 spins), 2 days 50, 1 day 20. Stamp 7 is first reached in week 1 at 7 days, week 2 at 4-5, week 3 at 3, week 4 at 2; a once-a-week player does not reach it in 28 days.
- At a 70% claim rate: gift 4.5 a day instead of 6.43, casual total 57.3 instead of 59.2, 0.87 days per Basic spin, combined share 32.8%.
- Catalog pace (days to 50 / 80 / 100%), casual: none 42 / 139 / >400; quests 30 / 101 / >400; quests + gift 27 / 90 / 385. Gift alone gives casual 80% on day 119 (against 139). Worth 11 days to casual on top of quests, 1-2 to heavy players. The earlier move of the catalog drop to about day 35 stands. Nobody completes the catalog in 90 days.
- Alt accounts: safe (15 s solo game qualifies, no transfer code in `src/`, an alt adds only its own 45 a week plus the one-time 20 grant).
- Recommended Config: keep `Rewards = {5,5,5,5,5,5,15}`, `CycleTotal = 45`, `DayCeiling = 15`.
- Simulator switch: `tests/lib/economy.luau` already reads `Config.DailyGift` through `Economy.giftReward`, and `QUEST_ASSUMPTIONS.gift` is gone. After the Config rename (`Reward`/`LastReward` to `Rewards`/`CycleTotal`/`DayCeiling`; `GiftRules.rewardFor(step)` to `Rewards[step]`), `giftReward` becomes `Config.DailyGift.Rewards[(claim - 1) % #Rewards + 1]` and the comment above `QUEST_ASSUMPTIONS` is updated. `economy.spec`: line ~150 becomes `giftMax = Config.DailyGift.DayCeiling`; "a gift cycle pays 45" compares to `CycleTotal`; add the totals block (`#Rewards == Steps`, `sum == CycleTotal == 45`, `max == DayCeiling`, whole and positive, any 7 consecutive claims sum to 45, pinned ceilings 165 / 175 / 205 / 1,195), `perDayGift <= DayCeiling`, weekly gift `<= CycleTotal`, and `questShare + giftTotal / (total - grant) <= 0.5` for the four quest profiles. Code for these is in the economy report.
- Assumptions to replace with data: claim rate (manual claim), average round length, near-100% quest completion. A 15 s game plus a tap pays about 2.6 minutes of casual earnings; measure claims made in sessions under 3 minutes.

## Proposed docs/design.md changes
Apply once approved:
- **Economy rules, B1 bullet (line 91):** replace "a claim needs one paid play that day" with: one counted finished match that UTC day (the quest board's rule: win, loss, draw or done, at least 15 s; no forfeit, leave, dnf or forfeit win; mogs do not count) makes the day's gift ready; one tap claims it, one claim a day; the step moves only on a claim and never moves back; rewards in `Config.DailyGift.Rewards` (5 x 6, then 15; 45 per 7 claims; at most 15 a day); gift tickets sit outside the per-game, versus and arcade caps. Add the new worst-case ceilings (165 / 175 / 205 a day, 1,195 a week) and the casual rate 0.84 days per Basic spin with quests and gift.
- **Line 93:** B1b is built ahead of R5 with its own HUD entry and becomes a phone app later.
- **"Superseded review cards":** B1b's "paid above 0" rule is replaced by the quest board's counted-match rule.
- **Measurement:** add SKU `Gift_Daily` and custom event `DailyGift` (ready or claimed, step, bucket); change "Planned with X2" to "Built with X2"; fix the stale custom-events count (11 with QuestDone and DailyGift); define gift share as `Gift_Daily` over all ticket sources; retune trigger combined 50%.
- **UI/UX, HUD:** a top row with the Goals button and the Gift button (anchor in `Config.DailyGift.Entry`; positions owned by the HUD redesign).
- **Tech, save data:** the additive `gift` field (no schema bump) and the one-day-ahead skew rule shared with the quests.
- **`docs/cards/x2-quest-board.md` corrections:** see Amendment 8.

## How to test
**Offline (Lune, this pass; no Studio):**
- `tests/specs/gift.spec.luau` on `GiftRules`: counts parity with `QuestRules.counts` (every outcome, 14/15 s, missing length, mog), claim and the refusals ("played", "claimed"), the 10,000-run fuzz (one claim per day number, at most 15 a day, 7 claims = 45, skipped days never change the step, step in 0..7), skew (day+1 kept, day+2 pulled back, hop cannot double-claim), `sanitize` with junk, view (no missed-day field, `seen`, `canSave`), Config totals.
- Pure-logic part of `GiftService` if split out (claim sequence order: throttle, canSave, claim, addTickets) with a fake `DataService`; a quest `pcall` failure does not stop the gift.
- `tests/specs/profile.spec.luau`: `gift` in `new` and `reconcile`, `VERSION` stays 2, a v2 save without `gift` reconciles to step 0.
- `tests/specs/analytics.spec.luau`: `Gift_Daily` in `allSkus`, `DailyGift` fields and combination limits, `gift("Daily").type == "Gameplay"`.
- `tests/specs/economy.spec.luau`: the test changes listed under Economy check.
- Then `lune run tests/run gift`, `lune run tests/run economy`, `scripts/check.sh`.

**Later in Studio (after sync; stop and restart the playtest after each sync):**
1. `("resetProfile")`: neither the Goals nor the Gift button shows.
2. `("seat", "SnackDrop_1")`, play one round of 15 s or more: "Goals unlocked!" then "Gift ready!" then the arena hint; repeat three times to confirm the order of the two remotes.
3. Tap Claim: +5, stamp 1 lands; a rapid double tap pays once (`("state")` and `("gift")`). The "+5 tickets" card plays after the panel closes.
4. `("gift", "day")`: not ready; play once: ready at stamp 2.
5. `("gift", "day", 3)` without claiming: step unchanged, no "missed" text anywhere.
6. `("gift", "step", 6)`, a match, claim: +15, `LevelUp`, "Full card!", strip wraps to stamp 1 next.
7. Two clients, and a server hop near a shifted midnight: no second claim on the same day number.
8. A forfeit, a match under 15 s and a mog: none makes the gift ready.
9. While in a game run `("gift", "ready")`: the card waits until the results panel closes and is not dropped after a long game.
10. Measure panel and entry with `scripts/studio/measure-ui.luau` at 750x381, 401x778 and 1375x1032 (by re-parenting into fake screens if the device simulator blocks the click tool, as for X2); buttons >= 44 px, text >= 16 px, nothing outside the panel.
11. Reduced-motion on: every animation has its still version. Chat off: every state reads from icon and number.
12. Entry position: confirm with the HUD session that it does not sit on the Mog button.

## Trello description (paste-ready)
B1b Daily gift (7 stamps). Pack: docs/cards/daily-gift.md. UI: docs/ui/daily-gift.md and .html. Economy: docs/reviews/daily-gift-economy.md.
After a counted finished match each UTC day, a gift is ready; one tap stamps the next of 7 (5 tickets, 15 on stamp 7; 45 a cycle, max 15 a day).
- Counted match = quest rule (win/loss/draw/done, 15 s+, no forfeit/leave/dnf); mogs do not count
- A missed day never resets or moves the strip; no countdown, streak, missed-day grid, double offer or Robux catch-up
- Manual claim with an auto "Gift ready!" card; one claim per UTC day, idempotent, server-validated, no client amounts
- Paid via DataService.addTickets, SKU Gift_Daily, outside per-game, versus and arcade caps; `gift` profile field (additive, no schema bump)
- Entry position from Config.DailyGift.Entry (HUD session owns it); no Menus.luau or Main.client changes
- Economy: casual 0.84 days per Basic spin, ceilings 165/175/205 a day, 1,195 a week unchanged; combined retune trigger 50%
- Build offline first (Lune); Studio checks (order of cards, measuring at 3 sizes, two clients, day shift) afterwards
Open points are recommended and the build proceeds on them (see "Daniel to approve").
