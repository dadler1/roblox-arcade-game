# Card pack: Aura battles (rename mogs, passive aura, pet and cosmetic aura, titles, hall of fame)
Slug: aura-battles · Trends brief: current (review by 2026-12-31) · Date: 2026-11-03 (rev 2, after Daniel's chat answers)
Lane: Risk high (also UI and Economy)
Risk: high (ProfileSchema, DataService, OrderedDataStore, a player-to-player transfer path, a public score, paid-random items feeding a status number)

**Most important open risks (rev 2).**
1. Passive aura makes Robux touch a status number: rarer pets and worn Hat/Back give more, and rarity can be bought through paid-random wheels. It is a conditional pass only with ALL of: gradient 2.2x (Legendary vs Common set), passive cap 60 a day (a heavy player is identical for everyone), the stakeable pool and the board read the battle ledger only, no aura advertising on any buying surface. Needs the P6 policy re-review (D23).
2. The 10% take still turns a duel into a stake on a public number among children aged 5-15; acceptable only with D3, D5, D6, D13, D15 together. Do not build P2 before the policy re-review.
3. Passive cap: the proposed 100 lets an AFK macro match an honest daily player (750 vs 725 days to the top) and makes the top 25% too fast; the economy report recommends 60 (D16).

## ERRATA after round 2 and P1 (authoritative: it overrides every older line below)
- **Caps:** passive 100, battle 100, tournament sub-cap 60: **combined ceiling 200 a day** (not 160; not 60 passive). AC11 and its test row read 100 / 100 / 60 / 200.
- **Active (AFK) rule dropped (D19: idle earns):** AC10 and its test row, the 'resting' chip state in AC21 and the watch-allowance fields are void. No server activity check in P2.
- **Ladder:** top is 100,000, not 75,000. Final rungs (P1, `AuraTitles`): 500 Aura Farmer / 1,000 Aura Spark / 2,000 Aura Glow / 3,500 Aura Wave / 6,000 Aura Blazer / 10,000 Aura Star / 23,000 Aura Boss / 38,000 Aura Legend / 60,000 Aura Royal / 100,000 Aura God. Days at cap 100 (median): regular daily 966, heavy daily 548, casual 45 min/week 6,385, casual 15 min/week never. An idle macro account reaches the top in 1,000 days (but has no battle aura: it cannot be taken from, take, or be ranked). AC23 reads 'smallest gap 500 vs a 200-aura day'.
- **Built:** P0 (a4d0155), P1 (e9369e6: `Config.Aura`, `AuraRules`, `AuraTitles`, specs `aurarules`, `auratitles`). Policy re-review: `docs/review-policy-aura.md` (go with changes; gates G1 to G6 before P2 goes live; P4 is the paid-random disclosure gate; P7 needs PA-4.1 to PA-4.8). Policy requires on the take: stake text on the challenge card before Send and Accept (P3), a banned-word list (bet, wager, stake, gamble, steal), a kill switch `TakePercent = 0`, and the server friend, block, Battles-off, cool-down and rate-limit checks on the take path; `Config.Mog.StudioSkipsFriendsOnly` stays Studio-only.
- **Decided by Daniel (policy, 2026-11-03):** YES to one neutral aura footnote in the wheel's 'Prizes & odds' popup (AC27 now also allows that popup; still nothing on any buying surface); the hall of fame hides a blocked player on the viewer's own client (per-viewer render).

## Daniel's answers (2026-11-03, in chat)
- **D12 ladder A**: 10 rungs 500 / 1,000 / 2,000 / 3,500 / 6,000 / 10,000 / 17,000 / 28,000 / 45,000 / 75,000, top "Aura God".
- **D13**: server-wide saved top N board (Risk high, DataService OrderedDataStore, Opus). Opt-in and names to be confirmed with Daniel at P7.
- **D3 and D5 approved**: bounded 10% take, tag public by default, casual battles friends-only, tournaments never transfer. **D2**: text-only rename, ids kept, Aura Farm shown as "Flex". **Phase 0 ships first** (being committed now).
- **D1 settled**: aura IS Flex renamed (saved `flex`).
- **D4 settled (his words)**: "Players earn aura passively, increased by pets and cosmetics worn." Base earn is passive.
- **D7/D8 settled (his words)**: "Every pet should give some aura, with rarer pets giving more aura. It should be a small trickle and should happen passively every 30 seconds for the currently equipped pet." This REPLACES the 8 themed pets, equal-at-every-rarity, +1 per game and the `auraPet` ledger.
- **D6/D10 settled (his words)**: "Name tag stays the same but other players cannot challenge you." The default Roblox name tag is NOT replaced. Battles off (the existing Duels off switch) means nobody can challenge you, so your aura cannot be taken, and your aura stays shown.
- **Tag layout settled (his words)**: "Aura tag should be above the player's name tag." A separate billboard (title + flame + number) sits directly above the default name tag. The "replace the default name tag" option is dropped.
- Titles (earlier, mid-session): milestones, difficult but reachable; the aura scoreboard above the arena.
- **Still open**: D9, D11, D14 (earlier) and D15 to D23 (new, below).

## Daniel's answers, round 2 (2026-11-03, in chat) - the whole card is approved
- **D1** aura = Flex renamed. **D4/D7/D8** passive base for everyone; every pet gives aura, more for rarer; a tick every 30 s for the equipped pet. **D6/D10** the Roblox name tag stays; **the aura tag sits ABOVE the name tag**; Battles off = nobody can challenge you.
- **D15** two ledgers (recommended): only the battle ledger is stakeable. **D16 passive cap = 100 a day** (not the recommended 60). **D17** gradient as proposed (Legendary set 2.2x Common). **D19 idle players earn too (no AFK rule)** (not the recommended 40-tick watch rule): the daily cap is the only limit, so the 'active' rule, the 'resting' chip state and the server activity check are DROPPED from P2. **D20** hall of fame: best battle aura ever, opt-in, top 10 stored, top 5 shown.
- **Top title moved to 100,000** (Daniel took the economy analyst's option at cap 100): rescale the 10 rungs so the top is 100,000 Aura God, smallest gap >= 500, heavy player about 550 days and regular about 1,000 (economy-analyst to confirm with the real simulator in P1; if the numbers differ, tell Daniel).
- **All remaining items approved as recommended:** D9 NPC pools, D11 no ticket link, D14 titles keyed to the best aura ever, D18 aura-only rarity exception, D21 separate Hide aura switch, D22 Hat and Back only, D23 aura badge in Customize only (rate in the wheel odds list decided at the P6 policy review).
- **Build order:** P1 maths (now), policy re-review doc `docs/review-policy-aura.md` (now, gates P2), P2 profile/server (Opus), P3 tags and HUD, P4 passive pets/gear, P5 NPCs, P6 docs and rehearsal, P7 hall of fame (re-confirm opt-in/names with Daniel). P0 is done (a4d0155).

## Status
| Step | Done |
|---|---|
| Designed (this pack, rev 2) | [x] |
| Approved by Daniel (every decision, rounds 1 and 2; see "Daniel's answers, round 2") | [x] |
| Built (P0 to P7, one commit each; P0 being committed) | [ ] |
| Code review (docs/reviews/aura-battles-code.md; Opus + roblox-dev:roblox-reviewer, re-review after fixes) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (ui-reviewer, 750x381, with the stack measurements M1-M6) | [ ] |
| Economy checked after build | [ ] |
| Playtested | [ ] |

**Build status by phase.** P0 a4d0155 · P1 e9369e6 · **P2 (profile, server, passive base): built, reviewed (docs/reviews/aura-battles-code.md: Opus code-reviewer + roblox-dev:roblox-reviewer, fixes applied, re-review below), commit hash in the review file.** **P3 (display): built, in review (docs/reviews/aura-battles-p3-code.md, docs/reviews/aura-battles-p3-ui.md; commit hash in those files).** **P4 (2026-11-23, card e11da8): the passive from pets and worn Hat and Back was already in `AuraRules.tickMilli` and `AuraService.tickFor` (P2); the "Adds aura" badge on Pet, Hat and Back cards in Customize is now built (`AuraHint`, `client/AuraHintBadge`, mounted once in `Menus.openCustomize`; `aurahint.spec` keeps the mount list). Not built: the rate on an item detail (Customize has no detail view), the odds-popup footnote (Daniel said yes, wording open), and the phone-landscape measure of the badge.** P5 (the NPC pools) is built in `AuraService` and `AuraRules` with `regulars.scenario` and `aura.scenario`. P6 docs rows wait for the holders of `docs/design.md` and `docs/launch-checklist.md`. P7 (hall of fame) is a human-gated card: Daniel must confirm the opt-in and the display names first.
P2 decisions that P3 and later must know:
- `Config.Aura.TakeLive = false` ships the player take **off** (gate G1): P3 sets it `true` in the same commit that shows the stake line (`incoming.stake` / `outgoing.stake` carry the text) before Send and before Accept. NPC pool takes are not gated (no player consents or loses). `TakePercent = 0` is still the kill switch.
- Extra saved fields beyond the list in the phase row: `auraTourneyToday` (the tournament sub-cap window), `auraLost` (takes suffered, the per-victim limit) and `auraPairs` (per-opponent battles and takes, bounded to 64, keys are user ids or `npc`), so the per-victim, per-pair and repeat limits survive a rejoin and a server hop.
- New message kind on the existing `MogState` remote: `{ kind = "aura", gained, took?, kept?, shown }` (the loser's message has `kept`, never a loss). `MogSetting` takes a boolean (Battles off, as before) or `{ battlesOff?, hideAura?, boardOptIn? }`. `DataService.push` does not yet send `auraHidden` or `auraBoardOptIn`: P3 adds them with the settings rows.
- **Open for Daniel (G6/PA-2.10):** the `AuraTake` analytics event carries amount, clipped or not, and player or regular, but no ids (custom-event fields never hold ids); the ids live in a 50-entry in-memory list (`AuraService.recentTakes`). Decide: add a durable server-side sink (capped MemoryStore map or a DataStore key per day, read from DevCommands) or accept aggregate-only telemetry and amend PA-2.10.
P3 decisions that P4 and later must know:
- Rematch notice (PA-2.4, closed): after `over`, MogService sends `{ kind = "rematchTake", takes = bool }` to both players (`AuraService.rematchTakes` -> `AuraLedger.rematchTakes`, both directions, from the ledgers after settlement). The cutscene's Rematch pedestal shows `AuraRules.rematchHint(takes)` as its second line: "(no take today)" or "Winner may take aura". No message while the take is off, and none against a regular or bot.
- `Config.Aura.TakeLive = true` now ships with the stake line (menu above the Challenge buttons, incoming and outgoing card; `AuraRules.stakeLine`). `Config.Aura.Board.RowLive = false` hides the "On board" switch until P7 (a switch for a board that does not exist would be dead, and the opt-in is re-confirmed with Daniel at P7).
- The shown number's title and shield reach other players as Player attributes `AuraRung` and `AuraShield` (nil while hidden); the owner gets `aura`, `auraBest`, `auraRest`, `auraHidden`, `auraBoardOptIn` in the Profile push and `auraTick` MogState messages for passive ticks (no sound, no toast). "Resting" now means only that the passive daily maximum is reached.
- Studio stack measurements: M6 measured (head top 156 px, 22.0 px/stud at 750x381); M1 to M5 could not be measured (a playtest draws no engine name tag for clones or for yourself), the plate is built to fail safe and a two-client look is still owed. Details in docs/ui/aura-battles.md.
- The `AuraTake` analytics event stays amount-only (no player ids): the default kept, still open for Daniel.
- A take needs the friendship the server remembers from the challenge (within `Config.Mog.FriendCacheSeconds`, 300 s); an older answer fails closed (no take, base still paid). A battle that outlasts the cache simply does not take.
- Battles off or a block turned on mid-battle stops the take (only ever reduces it): a loser can dodge a take this way.

## Income model now (economy v2; numbers in docs/reviews/aura-battles-economy.md)
- **Shown aura = battle ledger + passive ledger.** Battle ledger (saved `flex`): battle base 10/3/2, takes, tournament placings 25/15/10; the ONLY stakeable pool. Passive ledger (new, saved in milli-aura): never taken.
- **Passive tick every 30 s while active:** base 0.2 + equipped pet (Common/Rare/Epic/Legendary 0.2/0.3/0.4/0.6) + worn Hat and Back (each 0.05/0.075/0.10/0.15). Only Pet, Hat and Back count (Catalog has no Outfit kind; Animation and Emote are not worn items); one of each at most (EquipRules). Per active hour: no gear 24, all-Common 60, all-Legendary 132.
- **Caps (rolling 24 h, `takeCapped`):** battle ledger 100, tournament sub-cap 60 (was 100; replaces `FlexDailyCap`), passive **60** (proposed 100), watch allowance 40 ticks. **Combined daily ceiling 160 (58,400 a year), the same as v1.**
- **Days to Aura God (75,000), typical gear:** regular (daily 30 min) 725, heavy (daily 3 h) 527, casual 45 min/wk 4,789, casual 15 min/wk 11,509 (never, as D12 said). First rung: day 5 daily, visit 5 weekly. **Ladder A needs no re-tuning at cap 60 and the top is unchanged.** At cap 100 heavy reaches the top in 412 days (25% too fast); option for Daniel only: keep cap 100 and raise the top to 100,000 (549 days).

## DECISIONS FOR DANIEL (recommendation in bold; relay each in chat)
Settled by Daniel: D1, D2, D3, D4, D5, D6, D7, D8, D10, D12, D13 (principle). Rows rewritten to match his words.
| # | Decision | Options | Recommendation and why |
|---|---|---|---|
| D1 | Aura vs Flex | **Settled: A, aura IS the saved `flex`, renamed.** | Flex was private; now public (D5). |
| D4 | Base earn | **Settled: passive.** Extras (my recommendation, not his words): keep battle base win 10 / draw 3 / finished loss 2 (repeat 1, 0.5, 0 per opponent per rolling 24 h) and tournament placings 25/15/10 inside the 60 sub-cap; start 10. | Keep: they are the instant "I did something" feedback and the only stakeable pool; passive alone would make a battle pointless. |
| D6/D10 | Name tag and opt-out | **Settled.** Default name tag untouched; aura tag is a separate billboard above it; Battles off = cannot be challenged, aura cannot be taken, aura still shown. Server attributes (`Aura` on Player/regular model, hidden = nil), no new remote. | Layout stack in docs/ui/aura-battles.md; M1 to M6 need Studio measuring. |
| D7/D8 | Pet aura | **Settled: every pet (all rarities), more for rarer, tick every 30 s for the equipped pet.** Numbers: D17. | Replaces the themed 8, `auraGlow` perk and `auraPet`. |
| D9 | NPC regulars | A: server-only pool per regular (100-300, floor 50, refill 10 per 10 min; 3 takes a day per player; regulars never take). B: symmetric. C: base only. | **A.** NPCs can never be an endless source. (Still pending.) |
| D11 | Ticket link | A: none. B: milestone tickets. C: cosmetic. | **A.** Status only. (Still pending.) |
| D14 | Title key | A: `auraBest` (high-water of battle + passive, saved, never lost). B: current aura. | **A.** Numbers confirm it: passive never falls, only the battle part can. Title and rounded number above heads, no raw falling number. (Pending; the new numbers do not break it.) |
| D15 | Stake: one number or two ledgers (replaces "which pool is at stake") | A: one stakeable number (battle + passive). B: **two ledgers, only the battle ledger is stakeable**; the take, the 50-minimum and the floor read it; a loser can never lose more battle aura than it holds. | **B.** A bought rarity is never wagered; passive aura (an AFK alt's bank) cannot reach a main; alts needed to saturate a hub's battle cap rise from 2 to 7. A new player with only passive aura is immune until they win battles. Cost: the shown number is a sum of two saved values and `flex` alone is not "the" aura (rename in code docs). |
| D16 | Passive daily cap | A: **60**. B: 100 (game-designer's first number). C: 100 and raise only the top to 100,000. | **A.** At 100 a macro matches a regular (750 vs 725 days), the whale gradient rises to 1.64x for a casual 45 min visitor, heavy reaches the top in 412 days. At 60: macro 1,250 days, heavy 527. Top 75,000 unchanged. Casual and regular are under 60 anyway (24 to 53 a day). |
| D17 | Rarity gradient | A: **as proposed: Legendary 2.2x Common on the whole tick (pet 3x, Hat/Back 3x, base flat)**. B: flatter pet 0.2/0.25/0.3/0.4 + gear 0.05/0.06/0.07/0.08 (1.5x). C: flat. | **A, with the cap at 60.** A whale (about 6,000 R$ median for Legendary pet+hat+back) is 1.24 to 1.44x faster than a Common-only player, 1.00 to 1.15x faster than a typical ticket-earned player, 1.00x at the cap. B if the policy review wants it flatter. |
| D18 | Catalog rule "perk the same size at every rarity" | A: **accept as an aura-only exception** (aura is its own `AuraRules` read of `Catalog.get(id).rarity`, not a Perk kind); update the Catalog header and design.md. B: flat aura. | **A**, with the gradient cap. |
| D19 | Active (AFK) rule | Active = alive in the venue and (moved 3 studs in 90 s, or in a running battle/tournament/game, or chat/emote in 90 s, or **watching** a live station within 14 studs for at most 40 ticks per rolling 24 h). **Seated alone in a waiting seat does NOT count** (economy M2). Idle pays 0, no penalty, no reset. Options: watch 0 / 40 / unlimited. | **40 ticks (20 min).** Kids watching a friend keep earning for 20 min. The rule only beats non-macro idlers; the cap is the real anti-farm control. Cost: a server-side check (no idle detection exists in src today) and a "resting" chip state. |
| D20 | Board metric (replaces "weekly earned") | A: weekly battle aura earned (saturates: 98% of regular weeks exactly 700). B: monthly (a perfect-attendance race, rejected). C: **hall of fame, high-water mark of the battle ledger (`auraBestBattle`), top 10 stored, top 5 shown, opted-in only, display names only, rises only, one write per player per 5 min, read every 60 s.** | **C.** No loss lines, no ties wall, no streak. Honest copy: a newcomer needs about a year to match a veteran. Farm bound: any account gains at most 100 battle aura a day, so a ring of 7 alts equals one heavy player. Confirm opt-in and names at P7. |
| D21 | Separate "Hide aura" switch | A: **keep** (Battles off no longer hides anything). B: drop. | **A.** It is the only way a shy child shows no number; one boolean `auraHidden`, one row beside Battles off. |
| D22 | Cosmetic count | Hat and Back only (A, recommended) / also Animation, Emote / none. | **A.** Only items with an always-visible mesh; one per slot. |
| D23 | Policy: aura hint on paid-random items | A: **"Adds aura" badge on Pet/Hat/Back cards in Customize only, with the rate on the item detail inside Customize; nothing on wheel, shop, odds list or any buying surface.** B: also show the rate in the wheel's odds list (economy M3: paid-random transparency). | **A for build; decide B at the P6 policy review.** UI and economy disagree here (see Conflicts). |

Smaller: HUD chip always visible (flame + number + 4 px bar, no words on phone); setting name "Battles off"; "Aura God" fallback "Aura Legend"; add Hide aura and On board rows.

## Conflicts for Daniel (resolved or still open)
- **Resolved earlier:** UI tier colour order; rolling 24 h windows; leave rule; titles on `auraBest`.
- **Resolved now: tag layout.** Daniel: aura tag above the default name tag (no replacement).
- **Resolved now: passive cap.** game-designer proposed 100/100 (ceiling 200); economy found 100 too generous. Pack carries 60 + 100 = 160 as the recommendation; Daniel decides (D16).
- **Resolved now: board.** UI first drew a weekly board (copied from game-designer); economy showed it saturates. Pack and UI brief now use the hall of fame (D20).
- **Resolved now: stakeable pool.** Both game-designer and economy recommend the battle ledger only (D15).
- **Still open: hint on paid-random items (D23).** UI: neutral badge in Customize only. Economy: also show the rate on the wheel odds list. Recommend A, decide at the policy review.
- **Still open: mockup unrendered** (ui-designer could not open it); stack numbers M1 to M6 are assumptions until measured in Studio.

## Acceptance criteria
- [ ] AC1 [spec] No player-facing string in `src/` matches `\bmog(s|ged|ging)?\b` outside the KEEP allowlist; the facade reads AURA ARCADE.
- [ ] AC2 [spec] Every KEEP identifier is unchanged (saved keys, remotes, tags, contract.json paths).
- [ ] AC3 [spec] The Flex move id stays `Aura`; saved `mogSlots` still load and equip.
- [ ] AC4 [spec] A new profile has battle aura 10 and passive 0; old profiles load with defaults (existing `flex` becomes the battle ledger); bad values sanitised; passive stored as integer milli-aura; VERSION unchanged.
- [ ] AC5 [spec] Casual battle win pays 10, draw 3, finished loss 2 (repeat factors 1, 0.5, 0 per opponent per rolling 24 h); leaving before the reveal pays 0 and no take.
- [ ] AC6 [spec][economy] A take is floor(10%) of the loser's BATTLE ledger, max 50, never below the floor max(50, half of `auraBestBattle`), never from a loser under 50, max 3 a rolling day per victim, 1 per ordered pair, never more than the winner's remaining battle cap (100). Max single battle 60.
- [ ] AC7 [spec] Tournament matches never transfer; placings 25/15/10 inside the 60 sub-cap.
- [ ] AC8 [spec][economy] Passive tick: server-authoritative timer per player, one tick per 30 s of server time, a missed tick is never paid later, no client value is read. Value = 0.2 + pet + hat + back read from `Catalog.get(id).rarity` (pet 0.2/0.3/0.4/0.6; hat and back 0.05/0.075/0.10/0.15); Animation, Emote and unknown rarities add 0; at most 1 pet, 1 hat, 1 back counted.
- [ ] AC9 [spec][economy] Gradient: every kind's Legendary is at most 3x its Common; the full Legendary set tick is at most 2.2x the all-Common set tick.
- [ ] AC10 [spec] Active rule: an idle sample (no 3-stud move in 90 s, no chat or emote, not in a running match/game, not watching) pays 0; seated alone without a running match pays 0; watching pays at most 40 ticks per rolling 24 h; the character must be alive and in the venue.
- [ ] AC11 [spec][economy] Caps (rolling 24 h): passive 60, battle ledger 100, tournament sub-cap 60, combined account maximum 160 under any script (macro, alt ring, forfeit loop).
- [ ] AC12 [spec] Passive aura is never taken: passive ledger is unchanged after any take; the take, 50-minimum and floor read the battle ledger only.
- [ ] AC13 [spec] `auraBest` (saved, high-water of battle + passive) never falls and keys titles; `auraBestBattle` (high-water of the battle ledger, never falls) keys the floor and the board.
- [ ] AC14 [spec] A regular's pool never goes below 50 and refills 10 per 600 s; a player takes at most 3 a day from regulars, rejoins included; regulars never take.
- [ ] AC15 [spec] Aura never changes a battle result.
- [ ] AC16 [spec] No new ticket source, no purchase prompt, no aura text on any buying surface (`addTickets` never called by AuraService).
- [ ] AC17 [spec] Client cannot set aura; attributes written only by the server.
- [ ] AC18 [spec] Hide aura: attribute nil, no tag for others, chip dimmed with a badge. Battles off: tag shows, takes refused, nobody can challenge you.
- [ ] AC19 [ui] The default name tag is untouched. The aura plate is a separate billboard above it with a fixed gap that holds at every distance (62 px plate with title, 40 without, 4 px gap, 40 px transparent spacer; regular NPCs: plate on the NameTag top at head + 3.55 studs). At most 8 plates within 80 studs, a 4 Hz declutter places name tags first so no plate covers another player's name, off at quality 3 or below (own plate kept), hidden for both contestants during the cutscene, number format 999 / 1.2K / 12K / 1.2M, tier tokens only.
- [ ] AC20 [ui] Plate, chip, toasts fit at 750x381 with no overlap with name tags, doors or safe area; own plate stays 8 px or more from the screen top (title row dropped, then compact plate, otherwise); toast max 340 wide on phone landscape; stack numbers measured in Studio (M1 to M6).
- [ ] AC21 [ui] Passive feedback is quiet: no sound on a tick; own number cross-fades; a "+N" pulse on the chip at most once a minute and only when a whole aura was added; idle shows a calm "resting" chip, no red, no minus, no message; one "Daily aura max reached" toast, no streak.
- [ ] AC22 [spec] No leaderboard, `leaderstats` value or announcement shows aura, except the opt-in hall of fame (D20).
- [ ] AC23 [spec][economy] Titles: pure table `src/shared/AuraTitles` (10 rungs per ladder A), keyed to `auraBest`; smallest gap 500 so no rung is skipped by a 60-aura battle or a 160 day; no purchase prompt, no tickets.
- [ ] AC24 [ui] Title shows with the number on the plate, on the HUD chip (2-word caption on tablet) and as a toast on reaching a rung.
- [ ] AC25 [spec][ui] Hall of fame: world SurfaceGui above the arena, top 5 shown of 10 stored, ranks `auraBestBattle` only (never passive, pet or item aura), opted-in players only (default off), display names only, one write per player per 5 min, read every 60 s (data shown every 2 min), redraw 2 Hz or less, only within 80 studs, empty state "BE THE FIRST!", opt-out removes the entry, hidden or blocked never listed, no loss lines, does not touch props the arena-empty sibling edits.
- [ ] AC26 [spec] `src/client/AuraTags`: a model attribute `AuraValue` is authoritative whenever present; only a model without it that belongs to a Player reads that Player's server attribute `Aura` live; no `AuraOwner` attribute; a stand-in never shows the live score during a battle.
- [ ] AC27 [ui][spec] "Adds aura" badge only on Pet, Hat and Back cards in Customize (lit when worn or previewed), never on Animation, Emote, wheel, shop, odds list or any purchase surface (a spec checks the mount list; `Config.Aura.HintSlots`).

## Test plan (tools/rbxtest/templates/test-plan.md)
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 | L1 | `lune run tests/run auranames` (src strings vs KEEP allowlist) | check output | todo |
| AC2 | L1 + L3 | `profileschema`; contract.json world audit | rehearsal report | todo |
| AC3 | L1 | `mogrules`, `mogscript`, `catalog` | check output | todo |
| AC4 | L1 | `profileschema` (battle/passive defaults, milli-aura ints, sanitising) | check output | todo |
| AC5 | L1 + L2 | `aurarules`, `aura.scenario` | check output | todo |
| AC6 | L1 | `aurarules` take table + 1,000-seed fuzz; `aura-sim` `rungs` and `stake` re-run | check output; docs/reviews/aura-battles-economy.md | todo |
| AC7 | L2 | `tournament.scenario` | check output | todo |
| AC8 | L1 + L2 | `aurarules` tick (rarity from Catalog, kinds, slots); `aura.scenario` timer, forged client value ignored, missed tick not repaid | check output | todo |
| AC9 | L1 | `aurarules` gradient ratios over all Catalog items | check output | todo |
| AC10 | L1 + L2 | `aurarules` isActive table (idle, seated alone, running match, watching 40 ticks, dead, outside venue) | check output | todo |
| AC11 | L1 + L2 | `aurarules` caps + adversarial scripts (macro, alt ring, forfeit loop) <= 200/day (100 battle + 100 passive); `auraledger` alt-ring script; `aura-sim` `afk` | check output | L1 done (P2), sim todo |
| AC12 | L1 + L2 | `aurarules` passive unchanged after any take; `aura.scenario` | check output | todo |
| AC13 | L1 | `aurarules` bestOf never falls; `auratitles` | check output | todo |
| AC14 | L1 + L2 | `aurarules` NPC pool; `regulars.scenario` | check output | todo |
| AC15 | L1 | `mogrules` aura-independence property | check output | todo |
| AC16 | L2 | `aura.scenario` spy on `addTickets`; source scan of buying surfaces; `economy.spec` | check output | todo |
| AC17 | L2 + L3 | `aura.scenario` forged attribute ignored | rehearsal report | todo |
| PA-2.4 | L1 + L2 | `auraledger` rematchTakes (both directions, caps, windows), `aurarules` rematchHint + word list, `aura.scenario` rematch notice; pedestal text fit measured in Studio (159 px of 170 at 16 px; 160 px between pedestals at 401x778) | check output; docs/reviews/rematch-notice-code.md | done |
| AC18 | L2 + L4 | `aura.scenario`; device check | screenshot per state | todo |
| AC19 | L3 + L4 | rehearsal `living` count; Studio stack measurement M1-M6 (default tag, hats, scale); `AuraLayout` spec | rehearsal report; docs/reviews/aura-battles-ui.md | todo |
| AC20 | L4 | `measure-ui.luau` at 750x381, tablet, desktop; `overlap-audit.luau` | docs/reviews/aura-battles-ui.md | todo |
| AC21 | L1 + L4 | pulse-rate spec (<= 1 a minute, whole aura only, no Sfx call); device capture of resting state | ui review | todo |
| AC22 | L1 + L3 | source scan for `leaderstats` and aura; world audit | check output | todo |
| AC23 | L1 | `auratitles.spec` (ascending, gap >= 500 vs 160, lookup edges, no Instances) | check output | todo |
| AC24 | L4 | `measure-ui.luau` title plate/chip/toast | ui review | todo |
| AC25 | L2 + L3 + L4 | `auraboard.spec` (filter: hidden, blocked, opted-out, passive excluded, write/read intervals, remove on opt-out); rehearsal 30-stud capture with empty arena | rehearsal report | todo |
| AC26 | L1 | `auratags.spec` (AuraValue wins; stand-in frozen; no AuraOwner) | check output | todo |
| AC27 | L1 | `aurahint.spec` (mount list = Customize only; kinds Pet/Hat/Back) | check output | todo |
Risk high extras: L2 receipts/data tests, economy sim re-run (`aura-sim2.luau` modes gear|passive|afk|rungs|stake|board|extra), full re-run after fixes.

## How to test
Offline: `lune run tests/run aura` (aurarules, auranames, auratitles, auratags, auraboard, aurahint, aura.scenario), then `mogrules`, `perkrules`, `tournament`, `regulars`, `profileschema`, `economy`. Studio (`studio-rehearsal`, Studio preview off first): two clients become friends and battle; take, floor, second take refused; Battles off (aura shown, cannot be challenged) and Hide aura; wear a pet and a hat and watch the 30 s tick, stand idle 90 s and see "resting"; tag count at the arena mouth; stack measurements M1-M6; 750x381; hall of fame at 30 studs with an empty arena; re-text the facade and arena signs; export the venue backup.

## Verdict
Needs decisions: the design is sound and bounded, but D15 (two ledgers), D16 (passive cap 60, not 100), D20 (hall of fame instead of a weekly board) and D23 (aura hint on paid-random items) change Daniel's picture, and P2 waits for the policy re-review. Three things to know: (1) passive aura is the base now, so Robux touches a status number: it is acceptable only at cap 60 with only the battle ledger stakeable and on the board; (2) with cap 60 the ceiling stays 160 a day and ladder A keeps its pace (regular 725 days, heavy 527 to Aura God), cap 100 would break it; (3) the saved hall of fame invites farming but any account gains at most 100 battle aura a day, and the weekly board idea saturates, so it ranks the all-time battle high-water mark.

## Daniel to approve
- [ ] D15 two ledgers, only battle aura stakeable (rec B)
- [ ] D16 passive cap 60 (rec A; or cap 100 and top 100,000)
- [ ] D17 gradient: Legendary set 2.2x Common set (rec A)
- [ ] D18 aura as an exception to "same size at every rarity" (rec A)
- [ ] D19 active rule: move/chat/running match, watching 40 ticks, seated alone not counted (rec 40)
- [ ] D20 board = hall of fame by best battle aura, opt-in (rec C); confirm names at P7
- [ ] D21 keep Hide aura (rec A)
- [ ] D22 Hat and Back count, one each (rec A)
- [ ] D23 hint only in Customize; revisit at policy review (rec A)
- [ ] Earlier pending: D9 NPC pools (A), D11 no ticket link (A), D14 titles on `auraBest` (A)
- [ ] D4 extras kept: battle 10/3/2 and placings 25/15/10 (rec keep)

## Card spec (game-designer; load-bearing parts)
**Summary:** every player-readable "mog" becomes "aura battle", the arcade becomes "The Aura Arcade". Code names, saved keys, remotes, tags, instance names stay. Each player has a saved aura number shown on a plate above their name tag. Aura grows passively (every 30 s while active, more with a worn pet, hat and back by rarity) and from battles and tournament placings. Winning a casual battle moves 10% of the loser's battle aura inside child-safety limits. Aura never decides who wins, is never sold and never becomes tickets. Checked in source: no AuraRules, aura attribute or aura field exists; no server idle detection exists (new); `ProfileSchema` has `flex` and `flexToday {t, earned}`; "Aura" appears only as a move id/name, Catalog `moveFamily`, an icon glyph and a Regulars tell.

**MDA:** mechanic: wear a pet and gear, stay active, win opt-in battles and placings; dynamic: friends rematch (one take per direction per day), climb titles, the number moves from minute one; aesthetic: expression, fellowship, challenge. Weakest need is the loss side, so the stake is limited to battle aura.

### Rename map (P0, player-facing text only; being committed)
| String family (where) | Today | New |
|---|---|---|
| Facade (`ArcadeDressPlan` 171 + saved place) | MOG ARCADE | AURA ARCADE (11 chars vs 10: check fill 0.62) |
| Arena screen, attract ribbon (`Venue` 1438-9, `TournamentRules` 520-530, `MirrorPlan` comment) | MOG ARENA / NEXT MOG / MOG TOURNAMENT | AURA ARENA / NEXT BATTLE / AURA TOURNAMENT |
| Announcer (`TournamentService` 344-397, 523), card (`client/Tournament` 72-107) | The Mog Tournament, Mog Arena | The Aura Tournament, Aura Arena |
| Reward line (`client/Tournament` 57-59) | +%d Flex (total %d), Daily Flex limit reached | aura wording (UI copy table) |
| HUD door (`Config.Doors.Words.mog`/`Labels.mog`) | Mog / Mog arena | Arena / Aura arena |
| `Config.Tournament.Pitch`, FirstSteps | Play, win, mog! | Play, win, aura up! |
| FirstSteps 113, 116 | tap a Regular to mog! / Tap to mog! | for an aura battle! / Tap to battle! |
| Challenge card and notices (`client/Mog` 176, 185, 648; `MogService` 70, 73, 1316/1424/1720) | wants to mog / Mog pad / Mogs are with friends / No mog this time. | wants an aura battle / Aura pad / Aura battles are with friends / No aura battle this time. |
| Menu titles (`client/Mog` 572, 619, 777) | Mog / Mog camera | Aura Battles / Battle camera |
| Regular prompt (`RegularService` 275) | Mog | Aura battle |
| End callouts (`MogMoves` 56-57, `MogSigns`) | %s wins the mog / The mog is a draw | %s wins the aura battle / It's a draw (winner named, loser never) |
| Move name (`MogMoves` 29, SLOT_LABELS, Regulars tell 75) | Aura Farm / Loves Aura Farm. | Flex / Loves to Flex. |
| Perk pause (`Config.Perks.OffReasons.mog`, `client/Perks` 50) | Off in mogs | Off in aura battles |
| Quest text (finishMog) | Finish 1 mog | Finish 1 aura battle |
| Zone label (`ZoneAesthetics` 160 + venue-aesthetic-map.md) | Mog Arena and Backstage | Aura Arena and Backstage |
| Setting | Duels off | Battles off |
| Docs | design, launch-checklist 3a, arcade-redesign, mog-cutscene | P6 |

### KEEP list (with reason)
- Saved keys: `duelsOff`, `mogSlots`, `flex`, `flexToday`, move ids `Aura/Disrespect/Goofy`, Catalog `moveFamily="Aura"`, quest id `finishMog`, quest kind `"mog"`.
- 13 `Mog*` remotes in `Net`; tag `MogChallengePad`; instance names `MogArena`, `MogArena_Staged`, `BO_MogArena`, `"Mog"..group`; module/file names `Mog*`, `Config.Mog`, `MogCutscene`, `MogStage`; perk context `"mog"`, Doors key `mog`, icon ids, DevCommand `mog`, analytics names, `[Mog]` log prefixes, test file names; Studio place name "The Mog Arcade" (Daniel task).
- 13 test assertions in 8 files change in P0 (`mog.scenario` 278; `tournament.scenario` 84, 87, 89; `tournament.spec` 434; `arcadedress.spec` 446; `attract.spec` 153-154; `firststeps.spec` 44, 86; `mogscript.spec` 123 (+109); `perkrules.spec` 133).

### Config.Aura (economy v2 recommendation; do not raise a cap without re-running `rungs`, `afk`, `stake`)
```
Config.Aura = {
  StartAura = 10, WinBase = 10, DrawBase = 3, LossBase = 2, RepeatFactors = { 1, 0.5, 0 },
  TakePercent = 0.10, TakeMax = 50, TakeMinLoserAura = 50,        -- all read the BATTLE ledger
  FloorShareOfBest = 0.5, FloorMin = 50, LoserTakesPerDay = 3, PairTakesPerDay = 1,
  BattleDailyCap = 100, TournamentDailyCap = 60, Placings = { 25, 15, 10 },
  Passive = { TickSeconds = 30, Base = 0.2,
    Pet = { Common = 0.2, Rare = 0.3, Epic = 0.4, Legendary = 0.6 },
    Gear = { Common = 0.05, Rare = 0.075, Epic = 0.10, Legendary = 0.15 },   -- Hat and Back, one each
    DailyCap = 60, MoveStuds = 3, IdleSeconds = 90, WatchRadius = 14, WatchTicksPerDay = 40, StoreScale = 1000 },
  Regulars = { PoolMin = 100, PoolMax = 300, Floor = 50, RefillAmount = 10, RefillSeconds = 600, TakesPerDay = 3 },
  Titles = { 500, 1000, 2000, 3500, 6000, 10000, 17000, 28000, 45000, 75000 },   -- key auraBest
  Board = { Key = "auraBestBattle", Top = 10, Shown = 5, OptInOnly = true, WriteEverySeconds = 300, ReadEverySeconds = 60 },
  HintSlots = { "Pet", "Hat", "Back" },
}
```
Tier display 0 / 100 / 500 / 2,000 / 10,000 (Mist / Cyan / Lime / Purple / Magenta). Draft pure `AuraRules` functions: `tickValue(items)`, `isActive(sample)`, `accrue(state, now, active)` (fractional carry in memory, whole milli-aura out), `clipPassive(rec, now, amount)` and the battle caps through `PayoutRules.takeCapped`, `watchAllowance`, `takeAmount`, `floorOf`, `bestOf`, `boardEligible`. `FlexDailyCap` 100 is replaced by `TournamentDailyCap` 60 (inside the battle cap 100).

### Phase plan (one commit each; claim the files)
| Phase | Files to claim | Model and review | Notes |
|---|---|---|---|
| P0 rename | as in the rename map, the 8 test files, new `tests/specs/auranames.spec.luau` | Sonnet; code-reviewer | Ships first (being committed). Studio: re-text the saved facade and arena signs, then backup. |
| P1 rules and titles maths | new `src/shared/AuraRules.luau` (take, caps, tick, active, best), `AuraTitles.luau`, `Config.Aura`, specs `aurarules`, `auratitles` | Sonnet | pure maths; tick and active rule are testable here |
| P2 profile, server and passive base | `ProfileSchema` (additive: passive milli, `auraPassiveToday`, `auraBest`, `auraBestBattle`, `auraHidden`, `auraBoardOptIn`; sanitise; no VERSION bump), `DataService`, new `server/AuraService.luau` (30 s per-player timer, sampling HumanoidRootPart, `Player` attribute `Aura`), `MogService.conclude` hook, `TournamentService.awardFlex`, `MogSetting` payload, `aura.scenario`, `mog.scenario` | **Opus**; code-reviewer Opus + roblox-dev:roblox-reviewer + re-review | after policy re-review; the passive base ships here so the number moves from minute one |
| P3 display | new `client/AuraTags.luau` (separate billboard above the default name tag; declutter), HUD chip (resting state, +N pulse), `client/Mog` toasts and the 3 settings rows, title toast, `docs/ui/aura-battles.md`, arcade-redesign 5b row | Sonnet; ui-reviewer | 750x381; Studio stack measurements M1-M6 first |
| P4 pets and cosmetics passive | `Catalog` (header: aura is a rarity-scaled exception), `AuraRules.tickValue` wiring to EquipRules slots, Customize "Adds aura" badge (`HintSlots`), specs `aurahint`, `aurarules` | Sonnet | every pet, Hat, Back; no `auraGlow` perk, no per-pet tagging |
| P5 NPCs | `RegularService`, `Regulars`, `AuraRules`, `regulars.scenario` | Sonnet | rebase on varied-NPCs |
| P6 docs and rehearsal | `design.md`, new `docs/review-policy-aura.md` (paid-random items feeding a status number, the stake, the saved list), `launch-checklist.md`, `trends.md` via market-researcher, studio-rehearsal | Sonnet | policy re-review gates P2 |
| P7 hall of fame (own card) | new `client/AuraBoard.luau`, `MirrorPlan`/`Venue.mogScreenGui` (screen face only), `VenueV2` sign mount, `DataService` OrderedDataStore (`auraBestBattle`), `auraboard.spec` | **Opus** (Risk high) | mount above the arena, not on props the sibling edits; confirm opt-in and names with Daniel |

### Policy review summary (`roblox-policy-compliance`)
| Rule in review-policy-mog.md | Changed? | Mitigation |
|---|---|---|
| No public win/loss tallies or most-mogged lists | **Yes, partly**: aura is a public score; the hall of fame is a list | No `leaderstats`, no transfer announcements, rounded tiers, Hide aura, opt-in, display names only, rises only, battle ledger only, no loss lines |
| Opt-in each time; Duels off | No | Battles off: cannot be challenged, aura cannot be taken, aura still shown |
| FriendsOnly | No (kept) | Tournaments never transfer |
| No ridicule; loser not in negative text | Pressure risk | Winner-only callouts; amounts private; "You kept N aura", no red/minus |
| No wagering | **Risk**: forced 10% stake | Only battle aura is stakeable; passive, pet and cosmetic aura can never be taken or wagered; never tickets/items/traded |
| Paid random items (Robux to tickets to wheel to pet to aura) | **New** | Gradient 2.2x, cap 60 (a heavy player is identical for everyone), no aura text on buying surfaces, board and stake read the battle ledger, free Common gear reaches every rung, restricted accounts still earn passive from free gear |
| Engagement bait / time-based reward | **New** | Idle pays 0 with no penalty; no streak; "done for today" moment; cap 60 |
| Harassment (Medium) | Higher | Per-victim cap, once per pair a day, minimum target, floor, block list, report path |
| Social hangout (Medium) | Unchanged | Passive aura rewards being in the venue, not any one game |
Open with Roblox: whether a stake-like transfer on a mostly-read RPS duel draws a wager reading; whether a rarity-scaled status number from paid-random items is acceptable. Hall of fame adds a persistent public ranking of children across servers (opt-in, display names, deletion on opt-out), so it needs its own policy row before P7.

## UI brief
Summary of `docs/ui/aura-battles.md` and `.html` (rev 3): the default Roblox name tag is untouched; the aura plate (title row, flame + number) is a separate pooled billboard directly above it. Stack: 62 px plate with a title (40 without), 4 px gap, 40 px transparent spacer inside one billboard so the gap holds at every distance; regular NPCs get a pixel plate on the NameTag top (head + 3.55 studs, checked in `src/`); own plate at 750x381 lands about 22 px from the screen top (8 needed; pessimistic case drops the title row then compacts); a 4 Hz declutter places name tags first so 4 full or 7 compact plates fit side by side with 0 covering a name. Tiers Mist 0, Cyan 100, Lime 500, Purple 2,000, Magenta 10,000 plus flame size 1 to 5; no Gold. HUD chip under tickets at (12,72): flame, number, 4 px bar, no words on phone, a calm "resting" state when nothing is earning, and a "+N" pulse at most once a minute (no sound on ticks). Toasts 4 words or fewer, phone-landscape max width 340 (toast x 205..545, 45 from the chip). Settings rows: Battles off, Hide aura, On board. Customize "Adds aura" badge on Pet/Hat/Back cards only (never wheel/shop). Titles: ladder A names Aura Farmer, Aura Spark, Aura Glow, Aura Wave, Aura Blazer, Aura Star, Aura Boss, Aura Legend, Aura Royal, Aura God (fallback Aura Legend), keyed to the high-water mark. Hall of fame: 1000x520 canvas at 40 px/stud, top 5, sub-label HALL OF FAME, value in 999/1.2K, "BE THE FIRST!", climb chevron. Quality score 4 on every line (text load 5); line 6 depends on Studio numbers. Needs Studio measuring: M1 default tag anchor (assumed 2.0 studs), M2 default tag box/visible height (50 and 24 px), M3 lift with tall hats and back items, M4 scale with BodyHeightScale, M5 name width, M6 own head-top y and px per stud. The mockup was not rendered by its author. Files: C:\Users\danie\dev\roblox-game\docs\ui\aura-battles.md, C:\Users\danie\dev\roblox-game\docs\ui\aura-battles.html.

## Economy check
Full report v2: C:\Users\danie\dev\roblox-game\docs\reviews\aura-battles-economy.md. Verdict: fair-first yes; safe against farming yes only with passive cap 60 (not 100); ready as proposed no (three changes: cap 60, hall of fame instead of weekly board, seated-alone not active). Ceiling 160 a day (100 battle + 60 passive), 58,400 a year. Days to rungs (typical gear, cap 60): 500 / 6,000 / 75,000 = casual 15 min a week 78 / 918 / 11,509; casual 45 min a week 29 / 379 / 4,789; regular daily 30 min 5 / 57 / 725; heavy daily 3 h 4 / 43 / 527. Free vs whale (regular): rung 1 5 vs 4 days, top 841 vs 637; heavy identical. Gradient: whale 1.24 to 1.44x faster than Common-only, 1.0 to 1.15x vs typical, about 6,000 R$ median for a Legendary set. AFK macro: 1,250 days to the top at cap 60 (750 at cap 100); the rule beats only non-macro idlers; the cap is the control. Alt hub: two ledgers raise the alts needed to saturate a hub from 2 to 7; hub total still 160. Board: weekly earned saturates; use the high-water battle hall of fame. Ticket simulator untouched (`lune run tests/run economy`). Re-run: `aura-sim2.luau` in the session scratchpad (modes gear|passive|afk|rungs|stake|board|extra); copy to `tests/lib/aura-economy.luau` to keep.

## Proposed docs/design.md changes (after approval)
Lines 8 and 102 public name "The Aura Arcade" (check "aura" on search, trademarks, ad standards); line 105 "Aura / aura battles" replaces "Mog / flex" (public score earned passively and from battles, never bought, never tickets); line 106 pitch and move cycle use Flex; line 108 "no tallies" becomes "no tallies or lists except the opt-in hall of fame; aura is the one public number with the safeguards"; economy rules: "Aura is not a currency: no source of tickets, no sink, no purchase; the only stakeable aura is battle aura; Robux may speed rarity but never the board or the stake"; Catalog header: pets, hats and backs give aura by rarity (an aura-only exception to "perk the same size at every rarity"). `market-researcher` to change the trends line "arcade with mogs".

## Quality-lessons rows to add (proposal; not edited)
"A ranked list of children must be opt-in, name display names only, never include anything bought with Robux, and rank a value that only rises" (game-designer, ui-designer, code-reviewer). Lessons applied this revision: the visual-bar row (mockup and plate use brand tokens, no Gold) and "ask for approvals in chat" (every open item above is an option with a recommendation).

## Daniel tasks (Backlog cards "Daniel: ...")
Rename the Studio place and published experience to "The Aura Arcade"; check "aura" on Roblox search/trademarks/ad standards; re-answer the questionnaire if Roblox asks about player-to-player value or paid-random items.

## Trello description (paste-ready)
Aura battles: rename mog to aura battle in all player text (Phase 0, ships first), arcade becomes The Aura Arcade. Aura (Flex renamed) is shown on a plate above the untouched name tag; earned passively every 30 s while active, more with the worn pet, hat and back by rarity (Legendary set 2.2x Common), plus battles and tournament placings. 10% bounded take of BATTLE aura only. Titles Aura Farmer to Aura God (ladder 500 to 75,000) on the best aura ever. Caps 100 battle + 60 passive = 160 a day. Opt-in hall of fame above the arena.
Risk high (ProfileSchema, transfer path, OrderedDataStore): Opus build, code-reviewer Opus + roblox-reviewer, re-review.
Acceptance: AC1-AC27 in docs/cards/aura-battles.md. Phases P0 rename, P1 maths, P2 server + passive (after policy re-review), P3 display, P4 pets and cosmetics, P5 NPCs, P6 docs, P7 hall of fame.
Files: docs/cards/aura-battles.md, docs/ui/aura-battles.md/.html, docs/reviews/aura-battles-economy.md.
Decisions D9, D11, D14 and D15-D23 pending with Daniel.
