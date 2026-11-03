# Policy re-review: aura battles (card `aura-battles`, gates P2)

Reviewed 2026-11-03 with the `roblox-policy-compliance` skill. Inputs: `docs/cards/aura-battles.md` (the "Daniel's answers, round 2" section is final), `docs/review-policy-mog.md` (the earlier review whose rules this card changes), `docs/review-policy-odds.md`, `docs/reviews/aura-battles-economy.md` (v2, written for passive cap 60; Daniel then chose 100, so its cap-100 numbers are the ones to read).

**Status: NOT FINAL.** Four Roblox pages were read (below), but through a page-summarising fetch tool, so the wording is second-hand. Three guessed URLs failed (403/404), the live questionnaire cannot be opened without a login, and the advertising standards, Terms, privacy and data-deletion pages were not read. No Roblox page I could reach says anything about rewarding Robux-linked advantage, so that part rests on the paid-random page and on ethics, not on a rule. Re-read the live pages and take the private-publish test before the first public publish.

**Overall verdict: go with changes.** No feature is a no-go. The take (feature 2) and the hall of fame (feature 4) carry the real risk. Nothing blocks building P2 (see "P2 gate"), but two things block publishing it: the stake text on the challenge card, and the kill switch.

## Pages checked

| Page | Result |
|---|---|
| Community Standards, https://about.roblox.com/community-standards | Read (summary). Harassment and "singling out for ridicule"; simulated gambling banned; "no real money, Robux or items of value exchanged in connection with gambling"; paid random items must disclose exact odds before purchase and every outcome must give the buyer some benefit; personal information; scams and misleading content. |
| Content maturity, https://create.roblox.com/docs/production/promotion/content-maturity | Read (summary). Labels, the questionnaire (answer for the most mature thing a player can see), social hangout limits (16+ without private spaces), Minimal and Mild reach Kids 5-8 and Select 9-15. |
| Paid random items, https://create.roblox.com/docs/production/monetization/paid-random-items | Read (summary). Definition includes prize wheels and indirect purchases (tickets bought with Robux); odds as percentages summing to 100 before purchase; `ArePaidRandomItemsRestricted` treatments; `IsPaidItemTradingAllowed`. **It does not address a gameplay or status advantage from items won**; its only advantage rules are for odds-boosting items. |
| Experience guidelines, https://create.roblox.com/docs/production/promotion/experience-guidelines | Read (summary). Gambling defined as "exchanging real-world money, Robux, or in-game items of value for a game of chance"; playable gambling banned, unplayable must be disclosed; says nothing on pay-to-win, user leaderboards or personal information. |
| `en.help.roblox.com/.../203313410-Roblox-Community-Standards` | 403, not read (the about.roblox.com page was read instead). |
| `.../production/publishing/content-maturity`, `.../monetization/odds-disclosure` | 404, guessed URLs, not read. |
| Advertising standards, Terms of Use, privacy policy, data deletion, the live questionnaire, any age-signal API doc | **Not read.** |

## Verdict per feature

| # | Feature | Verdict | One line |
|---|---|---|---|
| 1 | Public aura number and title above every head, Hide aura, Battles off | **Go with changes** | A number and a fixed title are low harm; make hiding easy, default-visible with a one-time notice, no deltas. |
| 2 | 10% bounded take in friends-only casual battles | **Go with changes (conditional, highest risk)** | Bounded and non-purchasable, so it should not read as gambling, but it is a transfer on a mostly-chance duel among ages 5-15. Needs the stake shown before accept and a one-constant kill switch. |
| 3 | Passive aura from pet, Hat, Back by rarity; paid-random wheels; idle earn | **Go with changes** | A faster status number from a paid-random item is not forbidden by any page I could read, but it must be disclosed where the odds are, and aura must never be sold. Idle earn is acceptable under the cap. |
| 4 | Saved server-wide hall of fame | **Go with changes (gates P7, not P2)** | Opt-in, rises only, battle ledger only. Needs ids stored (not names), removal on opt-out, and a decision on blocked users. |
| 5 | Titles up to Aura God | **Go** | Fixed developer text, no value attached. Keep the one-line fallback. |

Ages 5-15 are included throughout: the game stays Minimal or Mild, so Kids and Select accounts can play, and every line below assumes a 5-year-old is on the other side of the tag.

## 1. Public aura plate, Hide aura, Battles off (go with changes)

Why it passes: the plate shows a number and a fixed title, never a name, id, text or Robux status. The default Roblox name tag is untouched. A shy child has two off-ramps (Hide aura, Battles off).

Acceptance lines (testable):
- **PA-1.1** (L1 source scan) Aura appears only on the plate, the player's own HUD chip, toasts to that player and the opt-in board. No `leaderstats` value, no chat or server announcement, no billboard on any other object.
- **PA-1.2** (L1) The plate text is `number` plus a title from `AuraTitles` only. No player name, user id, free text or Robux hint in the plate. Number format 999 / 1.2K as in AC19.
- **PA-1.3** (L2) Hide aura clears the server attribute `Aura` within 1 s; other clients drop the plate; the setting is two taps or fewer from the HUD chip; the default is visible; it persists across sessions. A hidden player is not eligible for the board (PA-4.3).
- **PA-1.4** (L2, two clients) Battles off: a challenge to or from that player is refused on the server; an in-flight challenge is cancelled when the switch is turned on; no take can happen; the plate still shows. The existing `duelsOff` checks (MogService challenge and accept paths) must stay in the new take path.
- **PA-1.5** (L1 string scan + L4) No plate, chip or toast shows a loss as a number or in red: no minus sign, no "lost", no down arrow, no "-N" on any player's plate. The loser sees "You kept N aura" privately.
- **PA-1.6** (L4) The first time a player's plate appears, one dismissible line: "Your aura shows above your name. You can hide it in Settings." Shown once per profile.
- **PA-1.7** (L2) The challenge card and results panel keep the block and report entries from the mog flow; a blocked pair cannot challenge in either direction.

## 2. The 10% take (go with changes, conditional)

**The question Roblox could ask:** is a transfer of a score in a chance-heavy game a wager? The gambling definition needs "money, Robux, or in-game items of value". Battle aura is not bought (paid-random items feed only the passive ledger, which can never be taken), is not tradable, converts to no ticket, item or Robux, and does not change any battle result. On those facts it is a score, not an item of value. The residual risk is a reviewer reading "winner takes from loser, both children" as a wager, so the design must look and read like a game score: no betting words, a bounded take, consent before the duel, and a way to switch the whole thing off in one line.

Acceptance lines:
- **PA-2.1** (L1 string + L4) **Consent before the duel.** The challenge card shows, before Send and before Accept: "Friends only. The winner takes up to 10% of the loser's battle aura (max 50)." The tournament card says "No aura is taken in tournaments." Without this text the take must not be published.
- **PA-2.2** (L1) **Word list.** No player-facing string contains bet, wager, stake, gamble, steal, rob, loot, destroy or pwned (spec over `src/` strings, like `auranames`). Winner-only callouts; the loser's name never appears in public negative text; amounts are shown only to the two players.
- **PA-2.3** (L2, two clients) **Friends only, checked on the server at challenge, accept and conclude** with `IsFriendsWithAsync`. `Config.Mog.StudioSkipsFriendsOnly` applies only when `RunService:IsStudio()` and is not present in the published config (spec).
- **PA-2.4** (L2) Block list, Battles off, the declined-challenge cool-down (10 minutes) and the per-player challenge rate limit from review-policy-mog.md still apply to every challenge, accept and conclude. A rematch after a take is allowed but the card says "Rematch (no take today)" for that pair. **Status: closed (rematch-notice).** The server tells each player in a `rematchTake` message (sent right after `over`, read from the ledgers after the battle is settled) whether the rematch could still move aura in EITHER direction (`AuraLedger.rematchTakes`): the first battle's loser may win the rematch and take from the winner, so "no take today" is shown only when neither direction can (pair spent, floor, minimum, 3 a day, daily cap, friends, block or Battles off). The Rematch pedestal then reads "Rematch (no take today)"; otherwise "Rematch / Winner may take aura" (the short form of the stake line, `Config.Aura.RematchTakeHint`). Nothing is shown while the take is off or against a regular or bot.
- **PA-2.5** (L1, 1,000-seed fuzz) The take reads the battle ledger only: `take <= min(floor(10% of loser battle ledger), 50)`; none from a loser under 50; the loser never goes below max(50, half of `auraBestBattle`); at most 3 takes a day per victim; 1 per ordered pair a day; never more than the winner's remaining battle cap. The passive ledger is byte-identical after any take.
- **PA-2.6** (L2) Tournaments never transfer; leaving before the reveal pays 0 and takes nothing.
- **PA-2.7** (L1) Aura never changes a result or pairing (AC15); a battle outcome is a function of the picks only.
- **PA-2.8** (L1 source scan) Aura moves between players in exactly one place, the conclude take. No remote accepts an aura amount from a client; no gift, trade, donate or "send aura" path exists; `addTickets` is never called by `AuraService`.
- **PA-2.9** (L1 + L2) **Kill switch.** One constant, `Config.Aura.TakePercent = 0`, turns every take off. Base payouts, caps, titles and the UI keep working; the stake line on the challenge card disappears when it is 0; no data migration. A spec runs the full flow with it at 0. This is the pre-agreed answer if the private-publish test or a moderator objects: ship a one-line change.
- **PA-2.10** (L2) A telemetry event `aura_take` records winner id, loser id, amount and clipped-by (ids only, no names), so repeated same-pair or same-ring takes can be seen. It is read by Daniel, never shown in game.

Also flagged: "friends only" is as strong as the Roblox friend graph, and children accept many friends. The stake bounds (50 a take, 3 a day, floor) are therefore the real child-protection, not the friend check.

## 3. Passive aura from paid-random items (go with changes)

**Is a status number that rises faster with a paid-random item a policy problem?** I found no Roblox rule against it. The paid-random page governs disclosure of odds and outcomes and the restricted-region treatments; its only advantage rules are for odds-boosting items (luck boosts, pity), and aura is not an odds booster. The Community Standards require that every outcome gives the buyer some benefit, and a Common pet that still gives aura satisfies that. So this is not a hard rule risk. It is a **disclosure and perception** risk: a child (or a parent) buys tickets, wins a Legendary pet and does not know it also speeds a public number. Honest practice, and the Community Standards ban on misleading content, point to saying so where the choice is made.

**Disclosure needed.** The badge in Customize alone is not enough, because the buying decision happens at the wheel, not in Customize. Recommendation (needs Daniel's yes; it amends D23/AC27, which said "decide at the P6 policy review"):
- **Customize:** "Adds aura" badge and the hourly rate on Pet, Hat and Back cards (as designed).
- **Wheel "Prizes & odds" popup:** one static, neutral footnote under the list, not a badge on any prize: "Worn pets, hats and backs add aura: Common +x, Rare +y, Epic +z, Legendary +w an hour, up to 100 a day. Aura can't be bought and doesn't change who wins." The same words for every wheel.
- **Nowhere else:** no aura text on the spin button, wheel banner, shop, ticket packs, Robux prompts, receipts, daily deals or any ad. The footnote informs, it must not sell.

**Idle earn.** Acceptable. No page I read bans earn-while-idle, the base is small (0.2 per 30 s, about 24 an hour with no gear), it stops at 100 a day, there is no streak and no loss for leaving. Policy-adjacent concerns, both unverified: (a) AFK accounts occupying server slots and inflating visit counts, which Roblox may treat as engagement manipulation (page not read); (b) kids staying logged in to earn. Mitigations are in PA-3.8.

Acceptance lines:
- **PA-3.1** (L1) Passive is a separate ledger (milli-aura integers), never in the take, the floor or the board (AC12, AC25).
- **PA-3.2** (L1) The tick is server-authoritative, 30 s of server time, no client value read, a missed tick never repaid (AC8). Only Pet, Hat and Back by `Catalog.get(id).rarity` count.
- **PA-3.3** (L1) Disclosure text comes from the same `Config.Aura.Passive` table the server uses; a spec renders it for every Catalog item and compares to `tickValue`, so the words cannot drift from the numbers.
- **PA-3.4** (L1 mount-list) The "Adds aura" badge mounts only in Customize on Pet, Hat and Back; the odds-popup footnote mounts only in the odds popup; nothing in Shop, ticket packs, Robux prompts or any other purchase surface mentions aura. (Replaces AC27's "never odds list".)
- **PA-3.5** (L1 source scan) **Aura is never sold.** No developer product, game pass or subscription mentions or multiplies aura; `Config.Aura` has no product id; no luck boost or any other product touches aura or titles. A "2x aura" product would turn a disclosed side-effect into a sold advantage and is a hard no.
- **PA-3.6** (L1) Gradient: each kind's Legendary at most 3x its Common; the full Legendary set tick at most 2.2x the Common set tick (AC9).
- **PA-3.7** (economy re-run, attach to the P4 commit) The economy numbers in the card were for cap 60. At cap 100 the report says a whale is 1.5 to 1.64x faster than a Common-only 45-minute weekly visitor and a macro matches an honest daily player. The economy analyst re-runs `rungs`, `afk`, `stake` for cap 100 and top 100,000. If a whale is more than 1.25x faster than a typical ticket-earned player, flatten to option B (Legendary about 1.5x Common) by Config only.
- **PA-3.8** (L1 + L4) Quiet earn: no sound on a tick, no streak, no "you are losing aura" copy, no push-style nag; one "Daily aura max reached" toast. The "resting" chip and activity checks are dropped (D19).
- **PA-3.9** (L2) Accounts with `ArePaidRandomItemsRestricted` true: no Robux path to the wheel (existing), yet they earn passive from free and ticket items; the tick never calls `PolicyService`; the badge and footnote show the same for them.
- **PA-3.10** (L2) Telemetry `aura_passive_day{capReached, battles}`. Alert threshold: an account at the passive cap on 7 of 7 days with zero battles is a macro; the response lever is Config (re-enable an activity rule or lower the cap), not a rewrite.

## 4. Saved hall of fame (go with changes, gates P7)

A persistent public list of children across servers is the most privacy-sensitive thing in the card. It is acceptable only as opt-in, display names, rises-only, battle ledger only, removable.

Acceptance lines:
- **PA-4.1** (L2 + L4) Opt-in only, default off. The "On board" row, before it turns on, says: "Your display name and best battle aura will show on a board in the arena for everyone. Turn it off any time and you are removed." One extra confirm tap. Turning Hide aura on turns the board off.
- **PA-4.2** (L2) Store user id and the number only, never name text. Resolve the current display name at each read (`UserService:GetUserInfosByUserIdsAsync`, to be verified in Studio). Entries whose lookup fails (deleted, banned) are skipped. Renamed or moderated names update by themselves.
- **PA-4.3** (L2) Opt-out, Hide aura or a profile delete removes the entry (`RemoveAsync`) within one write cycle (5 minutes) and the local board at once. A dev command removes one user id by hand for a deletion request.
- **PA-4.4** (L1) Ranks `auraBestBattle` only; a spec proves passive, pet, hat and back values cannot change a rank. Rises only; no loss lines.
- **PA-4.5** (L1) The board shows rank, display name and a short number only. No avatar thumbnail, no user id, no profile link, no "challenge this player" action, no rank-change arrows for other people. Copy is honest: "Best battle aura ever".
- **PA-4.6** (L1) One write per opted-in player per 5 minutes, read every 60 s, top 10 stored, top 5 shown (AC25).
- **PA-4.7** (decision, before P7) AC25 says "hidden or blocked never listed". A world SurfaceGui is the same for everyone, so a viewer's block list cannot filter it. Either render the board on the client from a server list and drop the viewer's blocked ids (check `StarterGui:GetCore("GetBlockedUserIds")` in Studio), or remove the "blocked" wording and say so in the questionnaire. Recommend client render.
- **PA-4.8** (Daniel, at P7) Reconfirm opt-in, display-name-only and whether Kids accounts may opt in. I found no confirmed developer age signal, so the game cannot gate by age today; a parent-visible default of off plus the confirm tap is the control.

## 5. Titles up to Aura God (go)

- **PA-5.1** (L1) Titles come from the fixed table `AuraTitles` (developer text, no user input, no purchase). The top rung moves to 100,000 per round 2; smallest gap at least 500 (AC23).
- **PA-5.2** (L1) A title unlocks nothing of value: no ticket, item, perk, chat tag or priority (D11). `addTickets` is not called.
- **PA-5.3** (L2) Rung toasts go only to the player. No server or world announcement.
- **PA-5.4** (L1) Titles key to `auraBest` (never falls) so a take can never remove a title.
- **PA-5.5** (copy) "Aura God" is slang for excellence, no religious or social-issue content found. Keep the one-line fallback "Aura Legend" as a Config string.

## Risks

| Risk | Level | Where | Controls | Residual |
|---|---|---|---|---|
| Bullying and pressure | Medium | Public number; friend challenges; hall of fame | Hide aura, Battles off, block list, decline cool-down, rate limit, per-pair and per-victim caps, floor, minimum 50, winner-only callouts, no loss numbers, no challenge from the board | A "friend" can still target a child once a day; low-aura children can be teased; the report path is the backstop |
| Wagering-like stake | Medium (the main one) | The 10% take | Non-purchasable battle ledger; passive never taken; bounded; consent text before accept; no betting words; no ticket, item or Robux link; kill switch (PA-2.9) | A reviewer may still read it as a wager; unknown until the private-publish test |
| Paid-random disclosure | Medium-low if PA-3.3 to 3.5 hold, Medium if not | Wheels, pets, Hat, Back | Footnote in odds popup, Customize badge, one source of numbers, aura never sold, restricted accounts unaffected | No Roblox page defines the rule for a status effect of won items |
| Pay-to-win perception | Medium-low | Passive gradient at cap 100 | 2.2x gradient, cap, battle ledger separate, board ignores passive, economy re-run | The cap-100 gradient for a 45-minute weekly whale (1.5 to 1.64x in the economy report) is the largest number here |
| Social hangout classification | Medium | Presence-earned status number, plates, idle earn | Arcade games stay the primary activity; no "hangout" in the public name, description or tags (the repo and CLAUDE.md say "hangout"; public copy must not); check the dashboard label after the private publish | Roblox decides; a 16+ result would cut the 5-15 audience |
| Maturity label | Low | Nothing visual is new | Questionnaire re-answered (below); cartoon effects unchanged | A flag on the stake could add a descriptor |
| Privacy of display names | Medium until PA-4 holds | Hall of fame; analytics ids | Opt-in, ids stored not names, removal, resolve at read, no thumbnails | Data-deletion rules not read; Kids opt-in unresolved |
| Exploits | Medium | Passive macro and alt AFK farms; alt rings; throwing matches for Robux or items; forged remotes; tick timing | Daily caps (100 battle, 100 passive, 60 tournament, ceiling 200), per-pair limits, server-only attributes, server clock, battle-only board, `aura_take` and cap telemetry | A macro matches an honest daily player at cap 100 (economy finding); selling aura via thrown matches is possible but slow and tiny, report as off-platform trade |
| Time pressure on children | Low-medium | Daily cap, idle earn | No streak, no loss for leaving, quiet UI, one "done for today" moment | Kids may keep the game open; monitor `aura_passive_day` |
| Name and IP ("aura", "Aura God") | Low, unverified | Public name, signs, titles | Daniel's search and trademark check; ad standards still unread | Not checked |

## P2 gate (what must be true before the profile and server phase)

**Nothing found blocks building P2** once Daniel's round 2 answers are taken as given. P2 must carry these, and the take must not go live before the first two:
- **G1** Publish gate, not build gate: the take (conclude hook) must not reach the live place without PA-2.1 (stake text, a P3 item) and PA-2.9 (kill switch).
- **G2** PA-2.3 and PA-2.4 in the new conclude path (friends, block, Battles off, cool-down, rate limit); `StudioSkipsFriendsOnly` Studio-only.
- **G3** Two ledgers in `ProfileSchema` (battle `flex`, passive milli-aura), take on the battle ledger only (PA-2.5, PA-3.1).
- **G4** Privacy defaults: `auraHidden = false`, `auraBoardOptIn = false`, sanitised to booleans; both can only be changed by their own setting remote.
- **G5** Attributes written only by the server; no remote accepts an aura amount (PA-2.8, AC17); the tick uses server time (PA-3.2).
- **G6** `aura_take` and `aura_passive_day` telemetry (PA-2.10, PA-3.10).

Not in P2: the paid-random exposure. The passive base is 0.2 per tick for everyone until P4 wires pets, Hat and Back, so **P4 is the gate for the paid-random disclosure** (PA-3.3 to 3.5, Daniel's yes on the odds-popup footnote). **P7 is blocked** until PA-4.1 to PA-4.8 are in the card and Daniel reconfirms opt-in and names. These are plain blockers, not nice-to-haves.

## Questionnaire answers to re-check

Wording of the live questionnaire was not available; check each topic and answer for the most intense thing a player can reach:
- **Social hangout / primary activity:** arcade games and cosmetics are primary; a public number and idle earn are not talk or chat.
- **Gambling or simulated gambling:** answer honestly. Nothing of Robux, item or ticket value is staked; describe the friend-duel score transfer and why it is not purchasable. Reconsider after the private publish.
- **Paid random items:** yes (wheels, tickets bought with Robux), now also giving aura by rarity; odds list shown (see odds review).
- **Paid item trading:** no trading in the game; aura cannot be transferred except by the take.
- **Violence and physical effects:** unchanged (cartoon launch of the stand-in, unrealistic, repeated); re-answer if the effect changes.
- **User-visible rankings or public lists of users:** yes, the opt-in hall of fame, if the form asks.
- **Data and privacy:** user id and score stored in an `OrderedDataStore` for opted-in players.
- **Age reach:** Minimal or Mild; the Kids and Select publishing requirements are separate from the label.

## What each Daniel choice changed from `review-policy-mog.md`

| Old rule (mog review) | Now | Why |
|---|---|---|
| "No public win/loss tallies or most-mogged lists" | **Partly retired.** Aura is a public score and the hall of fame is a list. Win and loss tallies and loss lines stay banned. | D5 (tag public by default), D20 (hall of fame). Controls: Hide aura, opt-in, rises only, battle ledger only. |
| "Nothing is staked; never add wagering or trading around mogs" | **Retired and replaced** by the bounded take with PA-2.1 to 2.10 and a kill switch. Trading and gifting stay banned. | D3 (10% take), D5 (casual friends-only, tournaments never transfer). |
| Opt-in each time; "Duels off" | **Kept, widened.** Battles off now also means your aura cannot be taken; aura still shows. | D6/D10. |
| Casual default friends and NPCs "until an age signal is confirmed" | **Made permanent** by design: casual battles are friends-only. Tournaments are opt-in and never transfer. | D3/D5. No age API found. |
| No free text; preset neutral callouts; loser's name not in negative text | **Kept**, extended with the word list (PA-2.2) and the private "You kept N aura". | Pressure on the loser side. |
| Consolation emote and rematch button | **Kept, tightened**: the rematch shows "no take today" for that pair. | Per-pair daily limit. |
| Declined-challenge cool-down, rate limit, report path, block list | **Kept** and now also guard the take. | Same. |
| Signature emote must not decide ties; no paid item gives a battle advantage | **Kept**, and widened to AC15: aura (and its paid-random side) never changes a result. | D4/D7: Robux now touches a status number, not outcomes. |
| Paid random items: low-medium because nothing was at stake | **Raised** to Medium-low with disclosure, because wheel outcomes now carry an aura rate. | D7/D8/D17/D18, D23 (this review recommends the odds-popup footnote). |
| Fixed tournament rewards | **Kept**: placings 25/15/10 fixed. | D4. |
| No "hangout" in name, description or tags; arena as one feature | **Kept**, risk slightly higher because status plates and idle earn reward presence. | D19 (idle earns), D4. |
| Ad copy and "mog" wording to check | **Retired for "mog"** (renamed in P0); **new** check of "Aura Arcade" and "Aura God". | D1, D2. |
| Questionnaire answered for the cannon launch | **Kept**, plus the new topics above. | New features. |

## Open items (need Roblox or a private-publish test)

1. Does Roblox's moderation or the dashboard label treat the friend-duel take as a wager or add a descriptor? Test with a private publish; fallback is `TakePercent = 0`.
2. Does the dashboard classify the place as a social hangout after the public score and idle earn? Check after the private publish.
3. Does Roblox expect disclosure of a status effect of won items beyond odds? No page I read says so; ask support or the developer forum if unsure.
4. Is idle or AFK earning, and server slots held by idle accounts, treated as engagement manipulation under rules I did not read?
5. Data-deletion and privacy rules for storing the ids of opted-in children; Kids accounts on the hall of fame.
6. API checks in Studio: `UserService:GetUserInfosByUserIdsAsync` for display names; `GetBlockedUserIds` for per-viewer filtering; any usable age signal.
7. Live questionnaire wording; advertising standards (still unread); "aura" and "Aura God" on Roblox search and trademarks (Daniel's card).
8. Economy re-run for passive cap 100 and top 100,000 (PA-3.7).

## Card text to update before building

AC10 (activity rule) and the "resting" chip in AC21 are dropped by D19; AC11 and the tournament/passive caps must read passive 100, combined ceiling 200 (not 60 and 160); AC23 and the Config.Aura titles move to the 100,000 top; AC25 wording on blocked users (PA-4.7) and "top 10 stored, top 5 shown"; AC27 allows the odds-popup footnote if Daniel agrees; `Config.Aura` still lists `WatchTicksPerDay`, `IdleSeconds` and `WatchRadius`. These edits are the card owner's, not done here.

## Pre-publish checklist additions

- Take kill switch tested at 0; stake line on the challenge card; word list spec green.
- Friends-only, block list, Battles off, cool-down and rate limit tested with two clients on the published place, not Studio.
- Aura appears on no buying surface; the odds popup footnote matches `Config.Aura.Passive`; no product mentions aura.
- Hall of fame: default off, confirm tap, removal tested, ids stored, display name resolved at read.
- Questionnaire re-answered; live pages re-read; private-publish dashboard label noted.
