# Card pack: Fair claws (pick meter, cost line, rare-only announcements)
Slug: fair-claws · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0048 (criterion 3)
Lane: Risk high (also Economy and UI) · Product lane: economy · Risk: high
Audit source: P7; `docs/reviews/audit-2026-12-02-economy.md` findings 1, 4, 5, 10; `docs/reviews/audit-2026-12-02-features.md` finding 3.

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0048 | "help me brainstorm a system that wont penalize players for playing a game too much but will still make progression feel meaningful" and "I would like to have a conversation around how we can keep people playing the game for longer periods of time and also incentivizing people to pay robux for tickets and other items" (Daniel, 2026-11-13); criterion 3: "A published pity rule: a player picks a target item, spins and play fill a meter, a full meter guarantees the item; the rule and odds are shown before every spin and it changes no match outcome" | check: "odds policy re-review (docs/review-policy-odds.md) before it is built; spec on the meter; UI shows the rule". This ticket covers criterion 3 only. Criteria 1, 2 and 4 belong to `progression-without-a-wall` and later tickets. Daniel confirmed P7 on 2026-12-02: "Build both (Recommended)". |

## Preferences and lessons applied
Economy Brief slice (`docs/product/preferences/economy.md`):
- Everything that changes tickets goes through `DataService.addTickets`; payout math lives in `PayoutRules` and `TicketService`; every tunable number lives in `Config`. The server is the authority; clients send inputs only.
- Risk high (Opus on the code review plus `roblox-dev:roblox-reviewer`, and a re-review): `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, remotes, payout paths, Robux products.
- `economy-analyst` runs before and after any change to payouts, daily caps, diminishing returns, boosts, wheel costs and odds, refunds, snack prices and products; the report lands in `docs/reviews/<slug>-economy.md`.
- Wheels show what can be won: real prizes, rarities and odds visible; paid random items follow Roblox's rules (odds disclosure) and the ethics check for a young audience. Read `docs/review-policy-odds.md`.
- A plus button sits wherever the ticket balance shows; the balance readout never overlaps it.
- No pay-to-win pressure; rewards motivate through goals and variety (`player-motivation`), not guilt, streak loss or fake urgency.

UI Brief slice (`docs/product/preferences/ui.md`; two long lines of the slice were not readable when this pack was written, so the UI builder reads lines 5 to 18 of that file):
- The bar is the top Roblox games, not our own mockup. Controls are labelled, glossy, bouncy, with sound; each says what it does before it is pressed. Build against `docs/ui/references/README.md`.
- Look at it before presenting it (2026-11-18). Every UI build opens its own screenshots (three sizes) and fixes what it sees.
- Centred, spaced, fun. Measure the AbsolutePosition centres; draw icons in code (`DrawnIcons`), never emoji or text glyphs.
- Phone landscape first: 750x381 (323 px usable) is the binding layout; also 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau`.
- Keyboard: never Space as exit; the Exit key is X.
- Built in code with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- Visual gate: `ui-reviewer` with the contact sheet on three devices and a compare against the mockup render.

Lessons (`docs/quality-lessons.md`):
- 2026-11-02 "The prize wheels are kind of empty... the player has no visibility over what prizes they can get." A wheel must show real prizes, rarities and odds before the spin, and a reason to spin.
- 2026-11-02 "a lot of the UI elements were overlapping each other in weird and unpredictable ways." No overlap unless the design names it.
- 2026-11-02 "Do one more pass over the prize wheels menu: make the shapes look more artistically balanced, neaten up the negative space..." One centred group on the 4, 8, 12, 16, 24 scale; drawn icons only.
- 2026-11-02 "Whenever the player's ticket amount is visible, there should always be a plus button..." Not on a prize reveal and not while a wheel turns.
- 2026-11-02 "The outer rim of the wheel looks very similarly coloured to the inside..." A frame must contrast with its fill.
- 2026-11-02 "I'm not really sure how I feel about the pie chart wheel..." Each rarity keeps its true share of the wheel.
- 2026-11-03 "every optional widget needs an exit button..." Every window has `UI.closeButton`.
- 2026-11-04 label and tooltip rows: a control states its purpose.
- The odds policy: the pity meter is an odds modifier and must be published (`docs/review-policy-odds.md`; trend row in `docs/trends.md`).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash), P1 / P2 / P3 | [x] P1+P2 94551c3; P3 in the next commit (see docs/reviews/fair-claws-build.md) |
| Code review (docs/reviews/fair-claws-code.md; Opus plus `roblox-dev:roblox-reviewer`) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (docs/reviews/fair-claws-ui.md) | [ ] |
| Economy checked after build (docs/reviews/fair-claws-economy.md, post-build section) | [ ] |
| Policy re-review row in docs/review-policy-odds.md (before P2 ships) | [x] 94551c3 |
| Playtested | [ ] |
| Verified by the verifier lane | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- Shared: `src/shared/Config.luau` (`Config.Pity`, `Config.AnnounceMaxOdds`, comment on `AnnounceRarities`), `src/shared/PityRules.luau` (new; name checked free), `src/shared/WheelRules.luau`, `src/shared/Net.luau` (`SetPityTarget`).
- Server: `src/server/WheelService.luau`, `src/server/StationService.luau` (one call beside `QuestService.onMatch`), `src/server/ProfileSchema.luau`, `src/server/DataService.luau` (`push` view).
- Client: `src/client/WheelMenu.luau`, `src/client/Menus.luau`.
- Tests: `tests/specs/pity.spec.luau` (new), `tests/specs/wheel.spec.luau`, `tests/specs/profileschema.spec.luau`, `tests/specs/economy.spec.luau` (15 rows from the economy report), `tests/scenarios/pity.scenario.luau` (new), `tests/lib/economy.luau`.
- Docs: `docs/review-policy-odds.md`, `docs/ui/fair-claws.md`, `docs/ui/fair-claws.html`, `docs/reviews/fair-claws-economy.md`.
- Shared files to claim by name: `Config.luau`, `Net.luau`, `economy.spec.luau`.

## Phases (one commit each)
- P1: announce gate and cost line. Normal risk, no saved state.
- P2: meter rules, server, save, remote. Risk high. P2 does not start before the policy re-review row passes.
- P3: meter UI. P2 must not go live without P3.

## Acceptance criteria
Numbers use the economy-analyst values (MeterSize 4,000; PlayDailyCap 60), which replace the game-designer's 5,000 and 50 (see Conflicts).

P1
- [ ] 1 [spec] `WheelRules.ticketsFor` and `WheelRules.about` give 10,000 / 3,300 / 2,100 for `Config.Wheels` as built; with the Epic Legendary odds at 6% in a test copy they give 1,700.
- [ ] 2 [spec][ui] Each claw card and each "Prizes & odds" list shows the cost line from that function ("by luck alone") on 750x381, tablet and desktop; no text cut.
- [ ] 3 [spec][economy] `WheelRules.shouldAnnounce(wheel, item, viaMeter)`: true for a Basic and an Epic-claw Legendary; false for Super Epic, season, any Epic-rarity item and any meter prize.
- [ ] 4 [spec] In a scenario `WheelService` fires `Announce` and `VenueWheelWin` for a forced Basic Legendary and not for a forced Super Epic Legendary.

P2
- [ ] 5 [spec] A ticket-claw play adds `cost * PointsPerTicket` points; a season-claw play and a refused play add 0.
- [ ] 6 [spec] A counted match (`QuestRules.counts`: win, loss, draw, done, at least 15 s) adds `PlayPoints`; forfeit, forfeit win, leave, dnf, under 15 s, mog and bot matches add 0; at most `PlayDailyCap` a UTC day.
- [ ] 7 [spec] With the meter on and off, the same matches give the same tickets, outcomes, mastery XP and result messages ("it changes no match outcome").
- [ ] 8 [spec][economy] In 10,000 seeded runs for each claw (empty meter, a pick set, spins only) the pick arrives by play 80 (Basic), 40 (Epic) and 16 (Super Epic), never later.
- [ ] 9 [spec] A lucky win of the pick clears the pick and keeps the points; any other Legendary keeps both.
- [ ] 10 [spec] Changing or clearing the pick keeps the points.
- [ ] 11 [spec] With no pick, points stop at `MeterSize` and plays use the published odds (50,000-roll check).
- [ ] 12 [spec] A meter prize is the exact pick, never a duplicate, refunds 0, costs the normal price, and `WheelResult` carries `pity = true`.
- [ ] 13 [spec] `SetPityTarget` refuses a non-string, over 64 characters, an unknown id, a non-pet, a non-Legendary, a season item, an owned pet, a loading or temporary profile and a second call within `PickGapSeconds`; it accepts an unowned pool Legendary and `""`.
- [ ] 14 [spec] `pity` survives `serialize`, `migrate` and `reconcile`; damaged values (NaN, negative, over limit, unknown or owned target, future playDay) are cleaned; a save with no `pity` gets defaults and `VERSION` stays 2.
- [ ] 15 [spec] A restricted player fills and gets the meter with earned tickets; bought tickets stay blocked for them.
- [ ] 16 [spec][economy] No entry in `Config.Products`, `Perks` or `ShopService` adds meter points.
- [ ] 17 [spec] The next `Profile` push after a play or counted match carries the new `pity` view.

P3
- [ ] 18 [spec][ui] Before every ticket-claw play the odds list shows the rule with `Config.Pity` numbers, the player's points and pick, and the pick at 100% when this play fills the meter (`PityRules.nextPlay`).
- [ ] 19 [spec][ui] On phone landscape a player picks, changes and clears the pick in at most 2 taps from the claw list.
- [ ] 20 [spec] After a play and after a finished game, the meter shown equals the server state.
- [ ] 21 [spec] `docs/review-policy-odds.md` has a "Probability modifier (pick meter)" row marked Done before P2 ships.

Economy (from `docs/reviews/fair-claws-economy.md`)
- [ ] 22 [economy] First pick for a casual is day 17 to 60: casual daily about day 33, casual 4 days a week about day 57, regular about 25, heavy about 18, best free player not under 14 days.
- [ ] 23 [economy] Worst case for one chosen Legendary is 4,000 tickets (about 1,714 R$ exact, 1,800 R$ in whole Medium packs).
- [ ] 24 [economy] Farming holds: ticket ceilings do not rise (solo 90, versus cap 60); the 15 simulator rows in the report pass in `economy.spec`.
- [ ] 25 [economy] Announcements: Basic 0.10 and Epic 0.30 per 1,000 tickets stay; Super Epic 0.48 and season 0.33 fall to 0.

UI ([ui] criteria AC1 to AC27 and the 9 numbers that must hold are in `docs/ui/fair-claws.md`; the builder and `ui-reviewer` check each).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 cost line function | L1 | `lune run tests/run wheel` | check.sh output | done (builder) |
| 2 cost line on cards and list, 3 devices | L4 | `scripts/studio/measure-ui.luau` on claw list and odds list | reports/2026-12-xx-fair-claws/ | todo |
| 3 shouldAnnounce table | L1 | `lune run tests/run wheel` | check.sh output | done (builder) |
| 4 announce fires or not | L2 | `lune run tests/run --layer L2 pity` (`pity.scenario`) | check.sh output | done (builder) |
| 5 spin points by claw | L1 | `lune run tests/run pity` | check.sh output | done (builder) |
| 6 play points, counted rule, daily cap, UTC day | L1 + L2 | `pity` spec; `pity.scenario` through StationService | check.sh output | done (builder) |
| 7 no change to match outcomes | L2 | `pity.scenario` (meter on and off) | check.sh output | done (builder) |
| 8 guarantee by play 80 / 40 / 16 | L1 | `lune run tests/run pity --seed 7` | check.sh output | done (builder) |
| 9 lucky pick, other Legendary | L1 | `pity` spec | check.sh output | done (builder) |
| 10 change or clear keeps points | L1 + L2 | `pity` spec; `pity.scenario` remote | check.sh output | done (builder) |
| 11 no pick: cap and published odds | L1 | `pity` spec (50,000 rolls) | check.sh output | done (builder) |
| 12 meter prize exact, no refund | L2 | `pity.scenario` | check.sh output | done (builder) |
| 13 remote refuses bad picks | L2 | `pity.scenario` | check.sh output | done (builder) |
| 14 saved-state round trip, cleaning | L1 | `lune run tests/run profileschema` | check.sh output | done (builder) |
| 15 restricted player | L2 | `pity.scenario` (ShopRestricted true and nil) | check.sh output | done (builder) |
| 16 no Robux path to points | L1 | `pity` spec data scan | check.sh output | done (builder) |
| 17 profile push carries pity | L2 | `pity.scenario` | check.sh output | done (builder) |
| 18 rule and 100% line | L1 + L4 | `pity` spec (`nextPlay`); device capture of odds list | reports/2026-12-xx-fair-claws/ | todo |
| 19 pick in 2 taps on phone | L4 | `measure-ui.luau` at 750x381 | reports/2026-12-xx-fair-claws/ | todo |
| 20 UI equals server state | L4 | Studio play: spin, then a match, read the view | reports/2026-12-xx-fair-claws/ | todo |
| 21 policy row present | L0 | spec greps `docs/review-policy-odds.md` | check.sh output | done (builder) |
| 22 to 25 economy targets | Economy sim | `lune run tests/run economy` (15 new rows) before and after build | docs/reviews/fair-claws-economy.md | done (builder) |
| UI AC1 to AC27 | L4 device matrix + visual gate | `ui-reviewer` contact sheet on 3 devices vs `docs/ui/fair-claws.html` | docs/reviews/fair-claws-ui.md | todo |
| Risk high: code review and re-run after fixes | L2 | `code-reviewer` Opus + `roblox-dev:roblox-reviewer`, then re-review and rerun `lune run tests/run` | docs/reviews/fair-claws-code.md | todo |

## Hand-off
- Done: criteria 1, 3 to 17, 21 to 25 by spec and scenario; P3 UI built in code (meter capsule or block, picker, luck line, odds list rule card and 100% line).
- Unverified: criteria 2 (on screen), 18 (device part), 19, 20 and UI AC1 to AC27 need Studio; mockup not rendered. Landscape cards carry no luck line (PO cut to the text budget).
- Files held: none after the P3 commit (claims released).
- Next session needs: this pack, `docs/reviews/fair-claws-economy.md`, `docs/ui/fair-claws.md`
- Outstanding items: see docs/reviews/fair-claws-build.md, "Outstanding items" (Studio pass, mockup render, analytics events, feedback polish, PityLayout spec, reviews).

## Verdict
Needs decisions: the design is ready, but Daniel must choose between the player-picked meter and the simple per-claw rule, and accept a large Legendary uplift.
1. The meter ceiling for one chosen Legendary is 4,000 tickets (at most about 1,800 R$). Today it averages 63,300 tickets with no limit.
2. The meter raises casual Legendaries by about 147% (0.30 to 0.74 per 1,000 tickets), so the claws give more Legendaries. The cost line must say "by luck alone".
3. Super Epic and season wins stop announcing; Basic and Epic still announce. A meter prize never announces.

## Daniel to approve
- [ ] Rule: player-picked shared meter (recommended, matches the ledger) over the per-claw counter (fallback).
- [ ] Numbers: `MeterSize` 4,000, `PlayPoints` 10, `PlayDailyCap` 60 (analyst; the designer's 5,000 and 50 fail the 60-day limit). Recommended.
- [ ] Accept about +147% casual Legendary rate (or choose 6,000 size for slower, see the economy report). Recommended: accept.
- [ ] Epic pets as pick? Recommended: no in v1, measure first.
- [ ] Do bought tickets fill the meter? Recommended: yes (one rule; a ceiling on spend).
- [ ] Server message when a player gets their pick from the meter? Recommended: no.
- [ ] Phone-landscape copy: show "About 10,000" and "by luck alone" on the card and the full sentence in the odds list (UI proposal). Recommended: yes.
- [ ] `docs/design.md` changes below.

## Conflicts for Daniel
1. **Which pity rule.** Option A (recommended): player-picked shared meter, 4,000 points, 10 a finished game, 60 a day. Casual first pick day 33 (day 57 on 4 days a week); chosen pet costs at most 4,000 tickets; Legendary rate +147%. Matches Daniel's wording. Option B (audit fallback): per-claw counter `Config.Pity = { Basic = 80, Epic = 40, SuperEpic = 16 }`, next prize any Legendary. Casual first Legendary p90 day 62; rate +37%; a chosen pet still averages 44,650 tickets with no limit; a duplicate 53% of the time at 10 owned. Both pass fair-first and policy. The analyst says B is a safe fallback only if P3 slips. B does not meet the ledger wording.
2. **Spec versus analyst numbers.** Designer proposed 5,000 and a cap of 50. The analyst found 5,000 gives 78 days for a casual on 4 days a week and 85 for a slow child, over the 60-day limit. Settled in favour of 4,000 and 60 (the analyst ran the simulator). Daniel confirms.
3. **Uplift.** The designer estimated +67% (spins only). With play points it is +103% at 5,000 and +147% at 4,000/60. A casual owns 8 new Legendaries by day 180 instead of 3. Daniel must accept this on purpose.
4. **Cost line honesty.** The designer wrote "About N tickets for a Legendary". With the meter, the real casual cost is about 1,850 / 1,350 / 1,150. Resolved: the copy says "by luck alone".
5. **UI text budget.** The mandated rule copy gives about 24 words on the landscape list (budget 20) and 36 for the rule card; "the odds above" forces the rule card after the odds, one tap from each card. The ui-designer asks the PO to accept it. The mockup was not rendered or viewed (no browser in that session): the render and the design-review lens must run first in the build step.
6. **Edge note.** `shouldAnnounce` uses `<= 3` and Epic is exactly 3; a later change to 3.5 would silently stop Epic announcements. Builder adds a spec row that pins Epic.

## Card spec
(game-designer output, from its report; numbers marked with the economy values in Acceptance criteria above)

**Publish a fair pick meter on the prize claws** · Label: Rewards

**Summary.** A player picks one Legendary pet they do not own. Every ticket spent on a ticket claw and every finished game fills one shared meter. The claw play that fills the meter gives that pet for sure. Each claw shows the real cost of luck, and only a rare Legendary is announced. Today one chosen Legendary on the Epic claw costs 63,300 tickets on average, with no top limit.

**Player goal and MDA.** Mechanic: pick a goal pet; spins and finished games fill one meter; a full meter makes the next claw play give the pick. Dynamic: each play moves a visible bar toward a chosen pet. Aesthetic: expression and challenge; fellowship helped because games with friends fill the meter like solo games. Needs: autonomy strong, competence strong, relatedness OK.

**Trend fit.** Followed: paid-random-items row (pity is a probability modifier, explained in numbers, odds update while active). Followed: reasons to return on separate days (daily play cap). Followed: no limited labels (no expiry, no countdown).

**Decisions.**
1. Phases P1, P2, P3 (above). P2 waits for the policy row.
2. The pick is a Legendary pet in `Catalog.pool(nil).Legendary` (19 pets), not owned. Season items are excluded. Epic pets are not pickable in v1 (question).
3. One shared meter, 1 point per ticket. Plays to fill (spins only, 4,000 points): Basic 80, Epic 40, Super Epic 16.
4. A counted finished match adds 10 points (`QuestRules.counts`), the same for win and loss, added after payout in `StationService` beside `QuestService.onMatch`. It changes no outcome, ticket, cap, XP or message. Cap 60 a UTC day.
5. When the meter fills, the server adds points first; if points reach `MeterSize` and the pick is valid, that play gives the pick and the meter drops by `MeterSize`; the rest stays. Normal price. The reveal (R-0074) is unchanged: the server decides before the animation. With no pick, points stop at `MeterSize` and plays roll the normal odds.
6. Changing or clearing the pick is free; points stay.
7. If luck gives the pick first, the pick clears and points stay. Another Legendary by luck changes nothing.
8. The pick is never owned, so a meter prize refunds 0. If the pick is owned at grant (a race), the server clears the pick, rolls normally and keeps the meter.
9. Bought tickets fill the meter like earned tickets. No Robux product, perk or boost adds points. The shop never shows the meter. The season claw adds no points.
10. Restricted players use earned tickets only; the meter works the same.
11. Saved state: `pity = { target = "", points = 0, playDay = 0, playToday = 0 }`, cleaned by `PityRules.sanitize` in `ProfileSchema.reconcile`; default present, so `VERSION` stays 2; `DataService.push` sends `PityRules.view(p.pity)`; no change while `DataService.isTemporary`.
12. Remote `SetPityTarget(itemId)` with the checks in criterion 13. The word "pity" never shows to a player.
13. Cost line: `WheelRules.ticketsFor(wheel, "Legendary") = wheel.cost * 100 / wheel.odds.Legendary`; `WheelRules.about(n)` rounds to two significant figures. The meter does not change it.
14. Announce gate: `WheelRules.shouldAnnounce(wheel, item, viaMeter)` is true only when `Config.AnnounceRarities[item.rarity]`, `wheel.odds[item.rarity] <= Config.AnnounceMaxOdds` and not `viaMeter`.
15. Rule copy before every play (a policy disclosure): "Pick a Legendary pet. Each ticket you spend on a claw adds 1 point. Each finished game adds 10 points, up to 60 a day. The play that reaches 4,000 points gives your pick. Before that, the odds above apply." When this play fills the meter: "This play: <pet name> 100%." Numbers come from `Config.Pity`.
16. Dropped from the fallback: per-claw counter, "any Legendary", reset on any Legendary, spins as the only filler.

**Config.**
```
Config.Pity = {
	MeterSize = 4000, PointsPerTicket = 1, PlayPoints = 10, PlayDailyCap = 60,
	TargetRarity = "Legendary", PickGapSeconds = 1, MaxTargetId = 64,
}
Config.AnnounceMaxOdds = 3 -- percent
```
Fix the comment on `Config.AnnounceRarities` so it names `AnnounceMaxOdds`.

**Art requests.** None. The pick uses existing pet art and rarity colours.

**Metrics.** Share of claw players with a pick; median and p90 days from pick to prize (over 60 days for casual: lower `MeterSize` or raise play points; under 14: raise it); Legendaries per 1,000 tickets before and after (retune if 25% above model); share of plays paid with bought tickets and spend in the first 10 minutes (a rise means the meter nudges buying: review copy); announcements per server hour (must fall).

**Ethics check.** No loss-framed pressure: pass (no expiry, no reset on change or luck, no countdown). No grinding to exhaustion: pass (play cap 60). Purchases separate from play: pass (meter not in shop, no Robux source of points). No pay-to-win: pass (no match effect). Paid random items: pass when P3 ships with P2 (rule, numbers and 100% line shown; odds update; `ArePaidRandomItemsRestricted` kept; no trading). Social pressure positive: pass (fewer announcements, meter prize not announced). Works for a 9-year-old with no Robux: pass.

**How to test.** Offline: `lune run tests/run pity`, `wheel`, `profileschema`, `lune run tests/run --layer L2 pity`, then the economy spec. Studio (with the lock, after a sync check): give tickets, set a pick, spin the Epic claw 40 times through the `SpinWheel` handler and check play 40 gives the pick; change the pick and check points stay; finish a 15 s match and check +10; finish 7 matches and check the day stops at 60; force a Super Epic Legendary and see no announcement; measure the lists at 750x381.

## UI brief
- Summary (from `ui-designer`): the claw card gets a luck line, the odds list gets the rule card and the player's points and pick, and a meter capsule shows points over 4,000. On phone landscape the meter sits in the window header (280x44 capsule); on portrait and tablet it is the first block above the claws. A claw card lights "This play: <pet> 100%." when points plus the claw cost reach 4,000. Pick, change and clear are at most 2 taps from the claw list. Landscape cards show a ticket icon, "About 10,000" and "by luck alone"; the full sentence is on portrait, tablet and in the odds list. No shop or Plus button next to the meter, no countdown, no loss words.
- Quality score: Clarity 4, Feedback 4, Reward 4, Visual 4, Motivation 5, Mobile 4, Polish 4, Immersion 4, Text load 4, Fun 4 (lines 4, 8 and 10 unseen on a render).
- 27 [ui] criteria (AC1 to AC27) and 9 numbers that must hold.
- Paths: `docs/ui/fair-claws.md`, `docs/ui/fair-claws.html`. Not yet rendered or committed: the builder or the PO session must render the mockup at three sizes, run `docs/design-review-lens.md` and commit both files.
- Open for the PO: the mandated rule copy exceeds the text budget (about 24 words on the landscape list; 36 on the rule card).

## Economy check
Verdict: pass with changes (`docs/reviews/fair-claws-economy.md`). Fair-first holds, farming is safe, no blocker. Recommended Config: `MeterSize` 4,000, `PlayPoints` 10, `PlayDailyCap` 60, `AnnounceMaxOdds` 3. First pick: casual daily day 33, casual 4 days a week day 57, 10-minute player day 42, 0.6x-skill child day 36 (60 on 4 days a week), regular day 25, heavy day 18, best free player day 17. Worst case for a chosen Legendary: 4,000 tickets (1,714 R$ exact). Real casual cost with the meter: about 1,850 / 1,350 / 1,150 tickets; "by luck alone" is 10,000 / 3,300 / 2,100. Robux: policy-safe if no shop or Plus button sits next to the meter, no Robux wording, no countdown. Duplicate refunds rise 2 to 6 tickets per 1,000 spent. The report holds 15 simulator rows for `economy.spec` and the policy row for `docs/review-policy-odds.md`. Reviews after build: `code-reviewer` on Opus, `roblox-dev:roblox-reviewer`, a re-review, then `economy-analyst` again.

## Proposed docs/design.md changes
- Prize wheels, "Big wins": a Legendary is announced only from a claw whose Legendary odds are at most `Config.AnnounceMaxOdds` (3%); a meter prize is never announced.
- Prize wheels: new bullet "Pick meter" (decisions 2 to 10 in short form and the rule copy in decision 15, numbers 4,000 / 10 / 60).
- Paid random items list: the odds list shows the meter rule with its numbers, the player's points and pick, and the pick at 100% when the next play fills the meter; each claw shows "about N tickets for a Legendary by luck alone", computed from its odds.
- Economy rules, Ethics: the meter never expires, never resets on a changed pick, and no Robux product adds points.

## Trello description (paste-ready, under 15 lines)
Fair claws (R-0048 criterion 3, audit P7). Risk high, Economy and UI lanes.
- A player picks a Legendary pet. Claw spins (1 point a ticket) and finished games (10 points, 60 a day) fill one meter. At 4,000 points the next claw play gives the pick.
- Each claw shows "About N tickets for a Legendary by luck alone" (10,000 / 3,300 / 2,100).
- Only Basic and Epic Legendary wins announce (`Config.AnnounceMaxOdds = 3`). A meter prize never announces.
- Meter saved in the profile (`ProfileSchema`, `DataService`); remote `SetPityTarget`. Changes no match outcome.
- Acceptance: 25 spec and economy criteria plus 27 UI criteria.
- Pack: `docs/cards/fair-claws.md`. Economy: `docs/reviews/fair-claws-economy.md`. UI: `docs/ui/fair-claws.md` and `.html`.
- Reviews: `code-reviewer` on Opus, `roblox-dev:roblox-reviewer`, a re-review, then `economy-analyst`.

## Decisions 2026-12-02

Daniel: "Picked meter (Recommended)" (4,000 meter, 1 point per ticket, 10 per finished game, 60 a day; about +147% casual Legendaries accepted with the choice). Daniel: "Yes (Recommended)": tickets bought with Robux fill the meter. PO: AnnounceMaxOdds 3; no Epic pets as the pick; no server message for a meter prize; the builder cuts the landscape copy to the text budget.

## Fix 503 (card 503, R-0048, owner card503, 2026-12-02)

The builder fixed the three failures of verifier pass 2. The builder measured them in Studio. A verifier must set `verified`.

### Changes
- AC7: `Config.Pity.Copy.ThisPlayShort` now has one percent sign, because the sticker shows the string without `:format`. The other copy strings with `%%` go through `:format`.
- AC13: `Config.Pity.UI.CardShortH` = 202. The 4 px go between the card block and the buttons, thus the sticker is 7.5 px above the buttons.
- AC14: `Config.Pity.UI.BlockGap` (12) now applies on phone portrait. The tablet shows the block (`BlockHWide` 76, button 112 x 52) above the cards, with 12 px between cards (`CardGapWide`).
- Specs: `tests/specs/pity.spec.luau` (percent signs) and `tests/specs/wheellayout.spec.luau` (card height, tablet block).

### Measured in Studio (px)
Studio was equal to the working tree (`rig/sync-check.luau`: 0 differ, 323 scripts). The builder did not save or publish. The builder used `measure-ui.luau` through a temporary ModuleScript, because `loadstring` is not available in a playtest. The builder removed the module. State: 3,750 / 4,000 points, pick Arcade Dragon.

| Device | Measure | Spec | Result |
|---|---|---|---|
| 750x381 | claw card | 171.5 x 202 | 171 x 202 (4 cards), row 215 |
| 750x381 | sticker on Super Epic | "This play" / "100%" | "This play" / "100%" |
| 750x381 | header capsule | 280 x 44 | 280 x 44 |
| 401x778 | meter block | 361 x 68 | 361 x 68, button 88 x 44, bar 189 x 24 |
| 401x778 | block to first card | 12 | 12 (80 + 68 = 148, card at 160) |
| 1032x1375 | meter block | 936 x 76 | 936 x 76, button 112 x 52 |
| 1032x1375 | cards and gaps | 225 wide, 12 | 225 x 462, 12 between, 12 under the block |
| 1375x1032 | meter block | 936 x 76 | 936 x 76, button 112 x 52 |
| 1375x1032 | cards and gaps | 225 wide, 12 | 225 x 462, 12 between, 12 under the block |

Screenshots: `docs/reviews/card503/claws-<device>-nextplay.jpg`. The builder took the 401x778 data before the last change (cards start at the top under the tablet block). That change does not apply to a phone.

`measure-ui.luau` found no button under 44 px and no text under 16 px. On 401x778 it lists cards below the fold as off-screen, because the list scrolls.

### Not done
- Tablet cabinet name "Season 1 Claw" uses two lines. Verifier pass 2 saw a related finding.
- The builder did not run `overlap-audit.luau`.

## Fix 503 pass 2 (card 503, R-0048, owner card503, 2026-12-02)

The builder fixed the four failures of `docs/reviews/fair-claws-verify.md`. A verifier must set `verified`.

### Changes
- AC10 and AC21: a sentence in the meter's state line now gets two lines (`Config.Pity.UI.LineTwoH` = 34, `MeterPadY` = 3). A pet name stays on one line. The copy did not change.
- AC23: `Main.client` shows a refused-pick notice at once, over the open picker (`PityRules.isPickNotice`). Other notices still wait for the window to close.
- AC26: `paw` is now a drawn icon (`DrawnIcons`, `Icons.paw`). `WheelMenu` is its only user: the empty disc, and a pet disc without a picture.
- AC27: `node scripts/mockjudge/run.mjs docs/ui/fair-claws.html --frames ".dev"` made `docs/ui/fair-claws-mockup-750x381.png`, `-401x778.png` and `-1375x1032.png`. The mockup has no 1032x1375 frame.
- Specs: `tests/specs/pity.spec.luau` and `tests/specs/drawnicons.spec.luau`.

### Measured in Studio
Studio was equal to the working tree (sync check: 0 differ, 323 scripts). The builder did not save or publish, and removed the temporary measure module. State: no pick, 4,000 / 4,000, 123,456 tickets.

| Device | State line | Meter number | Ticket stub |
|---|---|---|---|
| 750x381 | none in the capsule | '4,000 / 4,000' fits 132 x 24 | '123K' fits |
| 401x778 | 189 x 34, full sentence on two lines, fits | '4,000 / 4,000' fits 189 x 24 | '123K' fits |
| 1032x1375 | 740 x 34, one line, fits | '4,000 / 4,000' fits 740 x 24 | '123K' fits |
| 1375x1032 | 740 x 34, one line, fits | '4,000 / 4,000' fits 740 x 24 | '123K' fits |

- AC23, real taps: the builder gave the pet to the player while the picker was open, then tapped its tile. The toast "Pick another pet." showed in the picker at 401x778 (320 x 40 at 40, 116) and at 750x381 (334 x 40 at 208, 84). At 401x778 the builder then tapped the X, and the toast stayed on the screen.
- AC26: all four devices show the drawn paw on the empty disc. The text search found no paw emoji.
- Screenshots: `docs/reviews/card503/pass2-*.jpg`.

### Open
- The toast covers the picker's top row in part for its short life: 8 px on 401x778, and the row's centre on 750x381. It takes no taps. With a pick, it can cover a part of Clear.
- The stub shows the compact form '123K'. The PO must rule if this meets AC21.
- The builder did not compare the mockup PNGs with the build (AC27 is a reviewer step). `mockjudge` reports audit failures on the mockup page itself.
- Verifier findings 4 (temporary profile) and 5 (all owned on landscape) are not in this fix. The builder did not run `overlap-audit.luau`.

## PO rulings (PO 13, 2026-12-02)

- R1, AC21: the stub shows the compact form '123K' for 123,456 tickets. This meets AC21. The full number stays in the tickets pill.
- R2, AC10: on phone landscape the capsule keeps the bar and '4,000 / 4,000' when the player owns all pets. This is accepted. The States table row "all owned: no bar" applies to the block, not the capsule.
- R3, AC20: the Season 1 chip veil overlap belongs to R-0056 (f73d79b), not to fair claws. The fix pass adds `IntendedOverlap` to the veil, and the audit runs again.
- Still to fix: AC10 temporary profile. The client must show 'Meter paused.' when the profile is temporary (`DataService.luau:177` sends `pity`).

## Fix 503 pass 3 (card 503, R-0048, owner card503b, 2026-12-02)

The builder fixed the last two items: AC10 temporary profile and AC20. A verifier must set `verified`.

### Changes
- AC10: `WheelService` sets the player attribute `PityPaused` (`Config.Pity.PausedAttribute`) on a temporary profile. The builder did not change `DataService`.
- AC10: the client reads the attribute through `PityRules.shownView`. The meter then shows a grey bar with no number and a disabled button.
- AC10: the block and the odds list's card show 'Meter paused.' in the state line. The phone landscape capsule has no line, thus it shows the words in the bar.
- AC20: the shut cabinet's veil in `WheelMenu` has an `IntendedOverlap` reason.
- Specs: `tests/specs/pity.spec.luau` and `tests/scenarios/pity.scenario.luau` (a real temporary profile gets the attribute).

### Measured in Studio
Studio was equal to the working tree (sync check: 0 differ, 323 scripts). The builder did not save or publish. The builder cannot make the Studio data store fail. Thus the builder set `PityPaused` on the player from the Server datamodel. The L2 scenario covers the server part. The builder installed the audit kit in Edit before Play and removed it after.

| Device | Words | Meter | Overlap audit (Menus) |
|---|---|---|---|
| 750x381 | 'Meter paused.' in the bar 132x24, fits | capsule 280x44, button 'Pick' 88x44 | 0 overlaps, 0 clipped, 0 text overflow |
| 401x778 | state line 189x34, fits | block 361x68, button 88x44 | 0 overlaps, 0 clipped, 0 text overflow |
| 1032x1375 | state line 740x34, fits | block 936x76, button 112x52 | 0 overlaps, 0 clipped, 0 text overflow |
| 1375x1032 | state line 740x34, fits | block 936x76, button 112x52 | 0 overlaps, 0 clipped, 0 text overflow |

Screenshot: `docs/reviews/card503/pass3-401x778-paused.jpg`. On 401x778 the Season 1 card is below the fold. The other three devices show 24 intended veil overlaps.

### Open
- The style check still reports `ClawArt/PieTap` as an unlabelled button (MAJOR). Verifier pass 2 saw the same finding. It is not part of this fix.
- In the paused state the Play buttons stay enabled. The server refuses a play on a temporary profile.
