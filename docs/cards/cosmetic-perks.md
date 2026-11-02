# Card pack: Give some cosmetics a small, plainly shown perk
Slug: cosmetic-perks · Trends brief: current (review by 2026-12-31) · Date: 2026-11-01
Lane: Risk high (Economy + UI)
Risk: high

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-11-02 (all recommendations) |
| Built (card A) | [x] 2026-11-02 |
| Code review (docs/reviews/cosmetic-perks-core-code.md) | [x] fix-first findings fixed; re-review pending |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [x] part 1 (docs/reviews/cosmetic-perks-core-ui.md); part 2 measured by script on 3 devices |
| Economy checked after build, if Economy lane | [ ] |
| Playtested, if player-facing | [ ] |

## Amendment (2026-11-02): the snack perk is replaced by an extra quest swap

Snacks have no gameplay effect (`Snacks.luau`: "just for fun"), so `snackBites` (+2 uses) gave nothing of value. It is cut and snacks stay cosmetic. The 6 `snackBites` items (PopcornPack, ChefToque, GumballSnail, IceCreamConeHat, Scoopus, ArcadeDragon) get a new kind instead:

| Kind | Effect | Value | Where | Context |
| --- | --- | --- | --- | --- |
| `questSwap` | One extra swap of an unfinished daily goal per UTC day (2 instead of 1) | +1 swap, never more, same at every rarity | `QuestRules.swap` (`swapDay` becomes a per-day count), card B | hub (quest board), never in a game |

Why this kind: it is real value (dodge a daily goal you don't want), it creates no tickets and changes no payout (the replacement goal pays the same as any goal), it touches no score or match, and the free swap already exists. It is the "extra quest swap" that D8 listed as fine later; it needs a small save change (`swapDay` plus a count), so it goes in card B (Risk high) with `perkTickets`, not in the core card. The core card (A) is then walk plus display only.

Everything below that mentions `snackBites`, "snack" perks or `SnackBitesCap` is superseded: read it as `questSwap`, and apply that when the card is built (spec lines, perk table rows, copy `+1 quest swap`, icon, the Snack Bar pips, the 3-kinds count staying three). The economy report needs a short re-run for the swap (quest share, 'quests plus gift' <= 50%).

## Amendment 2 (2026-11-02): 10 perk kinds, 38 items

**Daniel approved this in chat on 2026-11-02** (all 10 kinds, including the three that wait on unbuilt features, and the snack perk cut). The other open decisions in "Daniel to approve" are still open; the card as a whole is not yet approved.

Daniel asked for 10 kinds in total. The three kept kinds (`walk`, `arcadeBonus`, `questSwap`) plus seven new ones. A player wears at most three perk items (pet, hat, back), so at most 3 kinds are active at once and each kind counts once. Every kind stays hub or solo only, never touches a score, a match or a payout, is free to earn, and is the same size at every rarity. The perk table grows from 25 to 38 items (25% of 150) so every kind has 3 to 7 items and a Common.

| # | Kind | Effect (player-facing meaning) | Needs | Risk |
| --- | --- | --- | --- | --- |
| 1 | `walk` | Walk 6% faster in the hub | `Sprint.luau`, `PerkWalk` (card A) | low |
| 2 | `arcadeBonus` | +1 ticket per paying solo run, 3 a day, inside the game's cap | `TicketService.payCapped`, save `perkTickets` (card B) | high |
| 3 | `questSwap` | One extra daily-goal swap a day (2 instead of 1) | `QuestRules.swap`, save count (card B) | medium |
| 4 | `friendFinder` | Friends in the server show as small pins at the edge of your screen | New client compass; server sends friends' positions only, friends only, hub only | low |
| 5 | `emoteSlot` | One extra favourite emote on the quick bar | `Menus.luau` emote bar (add a base slot count to Config if there is none) | low |
| 6 | `outfitSlot` | One extra saved outfit (2 instead of 1) | A saved-outfits feature that does not exist yet; worth building for 150 items; save field `outfits` | medium (save data) |
| 7 | `fastReveal` | Wheel and results reveals play about 40% faster (2.5 s to 1.5 s), tap to skip stays for everyone | `Config` reveal timings, client only | low |
| 8 | `photoPlus` | Photo booth: one extra frame and backdrop set | The Photo booth (only in `VenueBlockout` today) | low |
| 9 | `giftShield` | One missed day per cycle does not reset your daily gift streak | `GiftRules` streak, save field; never pays more than `CycleTotal` | medium (economy re-run) |
| 10 | `djRequest` | One extra song request a day at the DJ booth | The DJ booth and request queue (a design-doc zone, not built) | low |

Items that depend on an unbuilt feature (`outfitSlot`, `photoPlus`, `djRequest`, and `emoteSlot` if there is no slot bar) are tagged only when that feature exists, and show no perk until then. Kinds 4, 5 and 7 need only client work, so they can join card A.

**The 38 items** (L = live in the catalog, C = candidate, P = plan only; the 21 new ones are all candidates):

| Kind | Common | Rare | Epic | Legendary |
| --- | --- | --- | --- | --- |
| `walk` (6) | EspressoBeanie L, SprintPup C | PulseWolf C, JoystickJetpack L | PaddleWings L, VoltEagle C | |
| `arcadeBonus` (7) | DicePup L, TicketMouse C | GamerGorilla C, NeonTopHat C | CabinetBot C | TicketCrown P, PrizeBear C |
| `questSwap` (4) | PopcornPack L | GumballSnail L | Scoopus C | ArcadeDragon L |
| `friendFinder` (3) | KitFox pet | LanternPack back | PlanetRingHat hat | |
| `emoteSlot` (3) | Boombox back | RoboPup pet | JesterHat hat | |
| `outfitSlot` (3) | RoundBookbag back | CozyTurtleShell back | PixelOtter pet | |
| `fastReveal` (3) | PropellerCap hat | RocketPack back | SparkFox pet | |
| `photoPlus` (3) | SunVisor hat | PainterBeret hat | AuroraCape back | |
| `giftShield` (3) | SnowBeanie hat | GentleRhino pet | CrystalTurtle pet | |
| `djRequest` (3) | PartyConeHat hat | GamerVisor hat | | RainbowWings back |

Totals: 12 Common, 12 Rare, 10 Epic, 4 Legendary. Slots: 12 pets, 15 hats, 11 backs (rough; recount when tagging). Dropped from the first 25 to make room: RacingHelmet, RocketHelmet, GoldenCape (walk), TokenSack, PixelCrown, ClawPack (ticket), ChefToque, IceCreamConeHat (swap). Each new item's perk fits its look (a fox finds friends, a turtle shell shields a streak, a boombox gives a bigger emote bar); the item name and look, not a rarity bonus, carry the theme.

**Rules that apply to all 10:** off in every context in `Config.Perks.NeverContexts`; the value is flat per kind in `Config.Perks`; `perk` is a key of `Config.Perks.Kinds` (the spec fails on anything else); no perk item is sold for Robux; wheel odds unchanged; copy has none of the banned words. 10 perk icons are needed (Lucide/Tabler/Phosphor, MIT), 7 more than the three in the art list below. `economy-analyst` must re-run for `questSwap` (quest share) and `giftShield` (never above `CycleTotal`); the other new kinds create no tickets.

Everything below that mentions the 25-item table, `snackBites`, "three kinds" or the old perk counts is superseded by these two amendments and gets updated when the card is built.

## Card A build notes (2026-11-02)

Built: `Config.Perks`, `PerkRules` (pure, spec `perkrules.spec.luau`), `PerkService` (server: `PerkContext`, `PerkWalk`, `PerkOn`, `PerkPaused` on the player, refreshed on equip, seat, game and every 0.5 s for mogs and tournaments), `Catalog.perk` plus `walk` on EspressoBeanie, JoystickJetpack and PaddleWings, the `PerkEquipped` analytics event (kind, slot, bucket; no item id), the walk multiplier in `Sprint.luau`, the perk token (`client/Perks`), the rack at the top of Customize, a token on Customize and Prizes tiles, hold a Customize perk tile for 0.5 s to read its line, the perk line on the wheel reveal, a "Perks" legend on Prizes & odds, a first-equip toast once per kind per session, `fastReveal` (the wheel spin runs at 60% of its length) and `friendFinder` (edge pins for friends, `client/FriendPins`).

Not built in this card, on purpose:
- `emoteSlot` is switched off: the Emotes menu has no favourites bar, so there is nothing to add a slot to.
- `outfitSlot`, `photoPlus`, `djRequest`: their features don't exist.
- `arcadeBonus`, `questSwap`, `giftShield`: card B.
- From the UI brief: the title-plate rack on phone landscape (the rack is a strip at the top of the Customize list), the avatar `PerkBurst` and token flight, the Sprint badge, the pause badge (dimmed tokens and "Off in tournaments" text in the rack instead), the Snack Bar pips (the snack perk is cut), and the toast at x 12-278 (it uses the shared centred toast).
- Only the three walk items are tagged: every item for `friendFinder` and `fastReveal` is still a candidate, so those two kinds can't be seen in a playtest until candidates are registered. `UI.PerkCopy` was never made; the banned-word check is `PerkRules.configProblems` (in `perkrules.spec`).
- Icons are placeholder emoji glyphs on a cream disc (white PNGs from Lucide/Tabler still to upload); the brief's Ink disc can't show coloured emoji.

## Test plan (card A)

| Test | How | Status |
| --- | --- | --- |
| Rules, contexts, caps, copy, config | `lune run tests/run perkrules` (217 checks), `catalog` | pass |
| Walk 16.96 in the hub, 1.0 seated, in a game or entered in a tournament | Studio playtest: grant and equip EspressoBeanie, `seat`, `tournament open/join` | pass (2026-11-02) |
| First-equip toast once per kind per session | Studio: equip, unequip, equip | pass |
| Rack, tile tokens, legend, reveal line on 750x381, 401x778, 1032x1375 | `measure` by script and screenshots | pass; recheck after the review fixes |
| Other players see nothing | Two-client test | not run |
| Mog dimming within 1 s | Start a mog, read `PerkPaused` | not run (tournament path run) |
| friendFinder pins, fastReveal on a real item | needs candidates registered | blocked |
| Gamepad press equips a perk tile | gamepad or key press on a tile | fixed in code; not run |

## Acceptance criteria

**Rules and data [spec]**
- [ ] `Catalog.Item` has `perk: string?`. Only the 7 live items in D5 carry one. Every value is a key of `Config.Perks.Kinds`.
- [ ] No Animation or Emote item has a perk. TrophyTitan and CheckersCrown have none.
- [ ] Each kind's value is a single number in Config, not split by rarity.
- [ ] Each kind that appears in the ticket pool appears on at least one Common in it.
- [ ] No kind's `contexts` contains anything from `Config.Perks.NeverContexts`. The spec fails if one does.

**Walk perk [spec]**
- [ ] Wearing a walk item in the hub: `PerkWalk` = 1.06, `WalkSpeed` 16.96, and 27.56 while sprinting.
- [ ] A second walk item leaves both at those values.
- [ ] Seated, `InGame`, in any mog (including practice) or signed up for a tournament: `PerkWalk` is 1 (or missing) within 1 second, and `WalkSpeed` is 16 or 26.

**Snack perk [spec]**
- [ ] With a snack item equipped, a bought snack's `Uses` is the menu's uses + 2; without one, the menu's uses. Ticket cost unchanged either way.

**Arcade bonus: Snake, Snack Drop, Basket Toss, Run and Escape (split card B) [spec]**
- [ ] A run that pays at least 1 and leaves room under the cap pays +1 more, logged as `Perk_<Game>`.
- [ ] A run that pays 0 pays 0. A run that reaches the cap gets no bonus.
- [ ] After 3 bonuses in a UTC day, no more until the next day.
- [ ] A game's daily total never passes its `dailyCap` (20).
- [ ] No bonus in board games, Bagel Tennis, Brick Buddies, Mountain Racers (races or practice), mogs or tournaments.
- [ ] The best-score board shows the same score with or without a perk.
- [ ] Daily gift and quest payouts are unchanged with a perk equipped.
- [ ] `economy.spec` passes with `ENFORCE_FAIR_FIRST = true`; worst cases stay 165 / 175 / 205 a day and 1,195 a week.

**Display and analytics [spec]**
- [ ] The Customize tile (token), wheel reveal (line) and Prizes & odds row (token) of every perk item show its perk. Items without a perk show nothing.
- [ ] Equipping a perk item shows a toast (once per kind per session, see Conflicts).
- [ ] Other players' views show no perk marker.
- [ ] `PerkEquipped` fires on equipping a perk item, with no item id. `analytics.spec` passes.

**Card A (core) [ui]** (measure on 750x381, 401x778, 1375x1032; full list in docs/ui/cosmetic-perks.md)
- [ ] Every owned perk item's Customize tile has exactly 1 perk token (28 px phone, 32 tablet, +/-1); non-perk items none; token clear of the art's central 50% box.
- [ ] Perk rack with Espresso Beanie + Dice Pup worn: exactly 2 tokens; with no perk item worn: 0 children and 0 height on portrait and tablet; never an empty socket.
- [ ] A second item of the same kind leaves 1 token for that kind (socket UIScale passes 1.1 within 0.2 s).
- [ ] Phone landscape: rack fits the title plate (gaps >= 4 px); portrait/tablet rack lines `TextFits` at >= 16 px.
- [ ] Press on a perk tile gives BrickPop + press state within 0.1 s; token reaches its socket in <= 0.45 s; local `PerkBurst` lives <= 1.3 s then is destroyed.
- [ ] Two-client test: the other client sees no PerkBurst, Sprint badge or perk UI for that player.
- [ ] First equip of each kind per session shows the toast (exact copy, 36 px token, 4 +/- 0.2 s, <= 6 words); a repeat in the same session shows none; on phone landscape it stays inside x 12-278.
- [ ] Wheel reveal shows the exact perk line with a 28 px token (32 tablet); non-perk prizes none; card and buttons keep >= 8 px spare on phone landscape.
- [ ] Prizes & odds: every perk capsule has the token, a one-word "Perks" legend shows once, and a string diff shows no odds/percent/fine-print change.
- [ ] Holding a tile, capsule or rack token 0.5 s shows its short line or off reason; releasing does not equip.
- [ ] Tournament sign-up or mog: within 1 s tokens dim (transparency >= 0.4) with a pause badge and "Off in tournaments" / "Off in mogs"; leaving restores within 1 s.
- [ ] Snack Bar with Popcorn Pack in the hub: base pips + 2 Orange pips + token; in a tournament sign-up base pips only. Prices identical.
- [ ] Touch: Sprint button shows an 18 px walk token while walk is active; hidden within 1 s when seated, InGame, in a mog or signed up.
- [ ] A Lune check on `UI.PerkCopy` finds no banned word (new, limited, last chance, power, boost, lose, expires, timers).
- [ ] Reduced motion: 0 perk tweens, final states set; nothing perk-related tweens at rest; tweens cancelled when Customize closes.

**Card B (arcade bonus) [ui]**
- [ ] Paying Snake run with the bonus: `+1` tag at 1.0 +/- 0.1 s after the card opens, 26 px Good, lights pip n of 3; the big stub shows the base amount only.
- [ ] 3rd bonus turns the pips Good with a check; the next paying run shows no tag and no text.
- [ ] 0 run, capped run, Checkers, Bagel Tennis, Brick Buddies, Mountain Racers, mog, tournament: no PerkTag and the card word count is unchanged.
- [ ] Portrait: stub, tag and meter row fit with >= 8 px; every card keeps 3 text sizes.
- [ ] Playtester can name the +1 and the pips from a 3 s phone screen recording.

**Economy [economy]** (full list in docs/reviews/cosmetic-perks-economy.md)
- [ ] `economy.spec` passes with `ENFORCE_FAIR_FIRST = true` plus perk profiles; worst cases hold (165 / 175 / 205 a day, 1,195 a week, solo ceiling 90).
- [ ] Grinder with the perk earns exactly what it earns without (90.0).
- [ ] Every profile earns at most 3 more a day than without; boards-only and colluders earn 0 more.
- [ ] Casual perk share <= 5% (4.8% expected); quest share <= 30%; quests plus gift <= 50%.
- [ ] All six fair-first targets pass with no perk equipped (new-player runs start after the first spin).
- [ ] Deep-equal snapshot: `Payouts`, `DiminishingReturns`, `DailyGift`, `Quests`, `Wheels`, `DuplicateRefunds`, `Season`, `Products` unchanged.
- [ ] Wheel odds and `prizeOdds` identical with and without `perk` tags; no Robux route to a perk item.
- [ ] Median days to a first perk item <= 7 for "any perk item", <= 21 per kind (150 pool).
- [ ] `Perk_*` SKUs, `PerkEquipped` and `perkBites` events exist.
- [ ] Live triggers: `Perk_*` over 6% of daily tickets for players using quests and gift, over 9% for anyone, or many accounts pinned at 3 a day: ceiling 2 or `TicketPerksEnabled = false`.
- [ ] If the 150 pool is approved, set `QUEST_ASSUMPTIONS.catalog` to 60/45/30/15.

## Verdict
Needs decisions: the design is sound, every agent agrees it cannot breach a cap or a skill contest, but it reverses the "cosmetic only" rule and has 3 numbers to settle. The 3 things Daniel most needs to know:
1. **The economy stays intact.** The only ticket perk is +1 per paying solo run, at most 3 a day, paid out of the game's existing 20 a day cap. The worst cases (165 / 175 / 205 a day, 1,195 a week, solo ceiling 90) do not move; a casual player gains about 3 tickets a day (a Basic spin every 0.80 days instead of 0.84).
2. **Perks are off wherever a human is the opponent** (mogs, tournaments, duels, versus, races, co-op) and never touch a score or best-score board. Walk +6% and snack +2 bites work only in the hub. Value is the same at every rarity and every kind is on a Common, so a lucky spin buys no extra power.
3. **The 150-item pool is the bigger economy story, not the perks.** It slows collecting 3.5 to 5 times (50% of the pool in 101 days for a casual player; 100% in over 2,000), so the chase needs counts by slot and rarity. The pack recommends one card to build in two steps (core, then arcade bonus).

## Daniel to approve
**Daniel approved every recommendation in chat on 2026-11-02.** Choices that follow: walk +6%; ticket perk kept (+1 a run, max 3 a day); build as the split, with card A = walk plus the client-only kinds (`friendFinder`, `emoteSlot`, `fastReveal`) plus display, and card B = `arcadeBonus`, `questSwap`, `giftShield` and the save changes; the daily-window wording stays loose (a perk counter on the UTC day). Gates that still apply: `economy-analyst` re-run for `questSwap` and `giftShield` before card B; `roblox-policy-compliance` on the Prizes & odds text before card B; kinds that need an unbuilt feature stay untagged until it exists.

- [x] 1. Reverse the "cosmetic only" rule as worded in "Proposed docs/design.md changes" (recommend yes; it is the core of the request).
- [x] 2. Keep a ticket perk at all? A: +1 a run, max 3 a day, inside the caps (recommended, behind `Config.Perks.TicketPerksEnabled`, cut to 2 if casual pace rises more than +5%). B: no ticket perk, economy exactly as today.
- [x] 3. Walk at +6% (recommended) or +8%.
- [x] 4. Same kind in two slots counts once (recommended).
- [x] 5. Snack perk: **cut (2026-11-02).** Snacks are a held prop with no effect, so +2 bites has no real value, and the economy "worth 1.25 to 2.4 tickets" figure below is void. Snacks stay cosmetic. See "Amendment" below.
- [x] 6. Build as the split: A `cosmetic-perks-core` (UI lane, Risk medium: walk, snack, display, no tickets or save data), then B `cosmetic-perks-arcade-bonus` (Economy, Risk high) (recommended), or as one Risk-high card.
- [x] 7. A perk on Legendary pets (Prize Bear, Arcade Dragon) is fine because the value equals a Common's; Trophy Titan stays without one (recommended).
- [x] 8. When the prize counter (R4) exists, stock one Common of each perk kind at a fixed ticket price, so an unlucky child has a non-random route (recommended).
- [x] 9. Phone tile shows only the perk token; the line sits in the rack and hold label (recommended).
- [x] 10. Equip toast once per kind per session, no save data (recommended; once per profile would need a profile flag and push card A to Risk high).
- [x] 11. One neutral token look, kinds differ by icon not colour (recommended).
- [x] 12. New server-written `PerkContext` player attribute for the on/off display (recommended; code-reviewer to confirm).
- [x] 13. Speed puff when sprinting: later (recommended); avatar burst and Sprint badge now.
- [x] 14. The existing reveal `New!` tag conflicts with the trends "no new tags" line; handle in a separate copy card (recommended).
- [x] 15. The 150-item pool: accept the slower collection with no odds or refund change, and add counts by slot and rarity (economy recommendation; separate decision from this card).
- [x] 16. Metric thresholds: use 6% (quest/gift players) and 9% (anyone) instead of the spec's 5% and 8% (economy recommendation).

## Conflicts for Daniel
Small, settled in the pack by the choice shown; confirm or overrule:
- **Snack perk "no ticket effect" (spec D8) is wrong.** Economy found `snackBites` is a discount in effect (17 to 25% more value per snack). It creates no tickets and moves no ceiling, so the worst case passes. Pack treats the spec wording as corrected and adds a `perkBites` log; Daniel chooses +2 or +1 (item 5).
- **Equip toast.** Spec said "once"; UI says once per kind per session. Pack follows the UI brief (item 10).
- **Perk line on the tile.** Spec said the tile shows the perk; UI shows a token on phone tiles (88 px wide) and the line in the rack or on hold. Pack follows the UI brief (item 9).
- **`PerkContext` attribute.** Spec defines only `PerkWalk`; the UI needs an on/off state. Pack adds a server-written `PerkContext` (item 12).
- **Daily window.** The perk counter resets at UTC midnight while caps use 24-hour windows, so up to 6 bonuses can land in under 24 h across midnight. Every cap still holds; only the "3 a day" wording is loose. Not settled; accept or move the counter to a rolling window.
- **Policy follow-up.** A ticket-yielding item sits in the paid-random pool; run `roblox-policy-compliance` on the Prizes & odds text before build of card B.

## Card spec
(game-designer output; criteria moved to the section above.)

### Give some cosmetics a small, plainly shown perk
Label: Economy

**Summary** — About 25 pets, hats and back items get one small perk each, spread over every rarity including Commons. Three kinds: walk a little faster in the hub; snacks last longer; one bonus ticket on a solo arcade run, inside that game's daily cap and at most 3 a day. Perks never touch a score or a match against a person. Every perk is switched off in mogs, tournaments, duels, races and every game against a human, and nothing pays past any existing cap.

**Player goal & MDA**
- Mechanic: an equipped pet, hat or back item adds one small perk. A perk kind counts once, however many slots carry it. The server decides when a perk is active.
- Dynamic: players pick outfits that mix a look and a use, then go use it: walk to the far cabinets, buy a snack, play a solo run to see the bonus ticket.
- Aesthetic: expression and discovery ("my outfit does something"), with fairness kept. Challenge stays a pure skill contest.
- Needs: Autonomy strong (every kind in every slot and rarity); Competence OK (bonus never touches the score or best-score boards); Relatedness weak (no social perk in this card; follow-up D9-D).

**Trend fit**
- Follows "Cosmetics and pets": no merge, mutation, variants, ageing or trading; perks do not grow with equip time; no "limited" perk; a pet's power never implies skill (Trophy Titan has no perk, others see no perk badge).
- Follows Policy watch on paid random items: perks are not probability modifiers, so odds do not change, but Prizes & odds marks perk items.
- Ignores loop idea "Pet that answers the owner" (cosmetic motion, belongs with pet-motion/particle work).

**Decisions**

*D1. Perk model*
- **Catalog:** `Catalog.Item` gets `perk: string?`, a kind id from `Config.Perks.Kinds`. Kind lives on the item, value in Config (values are flat per kind, D3; every tunable lives in Config). This differs from the brief's "kind + value on the item".
- Only Pet, Hat and Back items may have a perk. Animations and emotes never do (emotes skin mog moves).
- **Pure module** `src/shared/PerkRules.luau` (no Instances):
  - `collect(items)`: takes the equipped Pet, Hat and Back items (from `EquipRules.toApply`, so only owned items count) and returns `{ slot, kind }`.
  - `contextFor(state)`: `state` is `{ inGame, gameType, playerCount, inMog, inTournament }`; returns `"hub"`, `"solo"`, `"versus"`, `"coop"`, `"race"`, `"mog"`, `"tournament"` or `"off"`.
  - `effective(perks, context, cfg)`: kind to value; each kind counts once; only allowed contexts; caps apply.
  - `walkMultiplier(eff, cfg)` = `1 + min(value, cfg.WalkCap)`.
  - `arcadeBonus(args)` returns 0 or 1 (D4).
- **Hard rule.** No perk works in `versus`, `coop`, `race`, `mog`, `tournament` or `off`. `contextFor` returns `"mog"` for any mog including practice against a regular, and `"tournament"` for anyone signed up or in a bracket, even while in the hub. The spec fails if Config gives any kind a context from `Config.Perks.NeverContexts`.
- **Leaderboard and best-score runs.** Perks never change a score, a sim or a rule. Nothing under `Sim/` or `Rules/`, and no game module, reads perks. Snake and Snack Drop replays and `BoardService.record` get the same inputs as today. This is why there is no "pickup radius" perk (D8).
- **Server-authoritative:** `CosmeticService` recomputes perks on equip/unequip, spawn, `InGame` change, mog start/end, tournament entry/exit. Walk multiplier goes into a server-written player attribute `PerkWalk`; `Sprint.luau` multiplies `WalkSpeed` and `SprintSpeed` by it when not `InGame` and not seated (1 if missing). Snack and ticket perks are read only on the server, in `SnackService.buy` and `TicketService.payCapped`. A client can fake its own walk speed as it can today, and no tickets depend on it.

*D2. The three perk kinds*

| Kind | Effect | Value | Where read | Contexts |
|---|---|---|---|---|
| `walk` | Hub walk and sprint speed up | +6% (16 to 16.96, 26 to 27.56) | `Sprint.luau`, via `PerkWalk` | hub |
| `snackBites` | A bought snack has more bites/sips | +2 uses | `SnackService.buy` (sets `Uses`) | hub |
| `arcadeBonus` | +1 ticket on a solo run that already paid | 1 per run, max 3 per UTC day | `TicketService.payCapped`, Snake, SnackDrop, BasketToss, RunEscape only | solo |

Global cap: one value per kind, so at most these three at once. `WalkCap` 0.06, `ArcadeBonusDailyCeiling` 3, `SnackBitesCap` 2. Mountain Racers practice is excluded (pays 1 a finish, +1 would double it).

*D3. Value by rarity: the same at every rarity, on purpose.* A Common walk perk equals a Legendary one. Every kind sits on Commons and in all three slots. Better rarity gives more theme and look, not power.

*D4. How the ticket perk stays inside every cap.* In `payCapped`, after `wanted` and `room` are worked out, the bonus is 1 only if all hold: base above 0 (existing early return); `amount = min(wanted, room)` at least 1; `room - amount` at least 1; fewer than 3 bonus tickets today; context `solo`, game on the list, kind active. The bonus is added to `rec.earned` (so it uses the game's daily cap) and after the dormant boost (so the boost never doubles it).
- Daily caps (`Config.Payouts` solo 20/day per game): hold, the bonus counts toward them.
- `VersusDailyCap` 60 and `DiminishingReturns`: never reached; `payMatch` never asks for a perk.
- Daily gift (15/day, 45/card) and quests (10/day, 30/week): untouched.
- Worst case per account unchanged: 165 / 175 / 205 a day, 1,195 a week; solo ceiling 90.
- Casual pace: at most +3 a day, about 59.2 to 62.2 a day, Basic spin about every 0.80 days instead of 0.84 (economy-analyst confirms).
- New save field `profile.perkTickets = { day = 0, n = 0 }` on the `DayClock` UTC day (additive, no schema bump). Bonus tickets are a separate `DataService.addTickets` with SKU `Perk_<GameKey>`; they count as earned tickets (`TicketWallet`).

*D5. Perk table (25 items).* Player-facing lines are meaning only; final copy is in the UI brief. Kinds: walk 9, snack 6, ticket 10. Slots: pets 11, hats 8, back 6. Rarities: Common 7, Rare 8, Epic 6, Legendary 4. L = live in catalog, C = candidate in `ServerStorage.CosmeticCandidates`, P = plan only (C and P get their `perk` tag in the card that registers them).

| id | Kind | Rarity | St | Perk (meaning) | What it does NOT do |
|---|---|---|---|---|---|
| EspressoBeanie | walk | Common | L | Hub: walk 6% faster | Nothing in games, races, mogs |
| SprintPup | walk | Common | C | Hub: walk 6% faster | Does not add to another walk item |
| PulseWolf | walk | Rare | C | Hub: walk 6% faster | Off while seated or in a game |
| JoystickJetpack | walk | Rare | L | Hub: walk 6% faster | No jump, glide or flight |
| RacingHelmet | walk | Rare | P | Hub: walk 6% faster | Nothing in Mountain Racers |
| PaddleWings | walk | Epic | L | Hub: walk 6% faster | No glide |
| VoltEagle | walk | Epic | C | Hub: walk 6% faster | Same as Common walk |
| RocketHelmet | walk | Epic | P | Hub: walk 6% faster | Same as Common walk |
| GoldenCape | walk | Legendary | P | Hub: walk 6% faster | Same as Common walk; not a champion item |
| PopcornPack | snackBites | Common | L | Snacks last 2 more bites | No discount, no tickets (see Conflicts: economy says worth 1.25 to 2.4 tickets) |
| ChefToque | snackBites | Common | P | Snacks last 2 more bites | Same |
| GumballSnail | snackBites | Rare | L | Snacks last 2 more bites | Same |
| IceCreamConeHat | snackBites | Rare | P | Snacks last 2 more bites | Same |
| Scoopus | snackBites | Epic | C | Snacks last 2 more bites | Same |
| ArcadeDragon | snackBites | Legendary | L | Snacks last 2 more bites | Same; no stack with a second snack item |
| DicePup | arcadeBonus | Common | L | Solo arcade: +1 ticket a run, up to 3 a day | Never past a game's daily cap; never on a 0 run; never in versus, race or tournament; score unchanged |
| TicketMouse | arcadeBonus | Common | C | Same | Same |
| TokenSack | arcadeBonus | Common | P | Same | Same |
| GamerGorilla | arcadeBonus | Rare | C | Same | Same |
| NeonTopHat | arcadeBonus | Rare | C | Same | Same |
| ClawPack | arcadeBonus | Rare | C | Same | Same |
| CabinetBot | arcadeBonus | Epic | C | Same | Same |
| PixelCrown | arcadeBonus | Epic | P | Same | Same |
| TicketCrown | arcadeBonus | Legendary | P | Same | Same; 3 a day total even with two ticket items |
| PrizeBear | arcadeBonus | Legendary | C | Same | Same |

Deliberately without a perk: TrophyTitan (trophy look plus perk reads as skill/power), CheckersCrown, every emote and animation.

*D6. Free to earn only.* Perk items drop only from the ticket wheels (and later the seasonal ticket wheel). No perk item is sold for Robux, now or later, including the "direct fixed-price cosmetics" idea in design.md. No kind exists only on seasonal items. The spec enforces every kind on at least one Common in the main ticket pool once any item carries it.

*D7. Shown plainly.* Perk badge on the Customize tile; perk line on the wheel reveal; perk mark on the item's Prizes & odds row; short equip toast; the bonus ticket on the results panel apart from the run's own tickets. No perk marker on other players' avatars or nameplates.

*D8. Rejected kinds.* Solo pickup radius / token-drop preview (changes scores that go to boards and the seeded server replay); higher jump or glide (trivialises Sky Climb, needs physics work); daily gift +1 (would push the 45 card above `CycleTotal`); duplicate-refund bonus (changes value of a paid random result); snack discount in tickets (no clean 5% of 5 tickets; bites do the same job); pet bond (trends rejects ageing by equip time); extra quest swap (needs a save change; fine later).

*D9. Proposed split.* A `cosmetic-perks-core` (UI lane, Risk medium): PerkRules + spec, `Config.Perks`, Catalog `perk` field on the 7 live items, context tracking, `walk` and `snackBites`, Customize/reveal/odds/toast display, `PerkEquipped` event; no tickets, no save data. B `cosmetic-perks-arcade-bonus` (Economy, Risk high): `arcadeBonus` in `TicketService`, `perkTickets` in `ProfileSchema`, `Perk_*` SKUs, results-panel line, simulator cases, economy run. C: perk tags for candidate/plan items go into each registration card. D (later): a social perk (e.g. Boombox jingle plus free dance emote) needing a remote and rate limits.

*D10. Analytics.* Custom event `PerkEquipped` (kind, slot, playtime bucket; no item id). SKUs `Perk_Snake`, `Perk_SnackDrop`, `Perk_BasketToss`, `Perk_RunEscape`. `analytics.spec` must still pass.

*D11. Proposed docs/design.md changes* are in the section below.

**Art requests:** three perk icons from Lucide/Tabler/Phosphor (MIT) in `Icons.luau`: footprints (walk), cookie/bite (snack), ticket-plus. No 3D assets.

**Config (for economy-analyst):** new `Config.Perks`: `Enabled = true`, `TicketPerksEnabled = true`, `Kinds` = `walk {value 0.06, contexts {hub}}`, `snackBites {value 2, contexts {hub}}`, `arcadeBonus {value 1, contexts {solo}, games {Snake, SnackDrop, BasketToss, RunEscape}}`; `WalkCap = 0.06`, `SnackBitesCap = 2`, `ArcadeBonusDailyCeiling = 3`, `Slots = {Pet, Hat, Back}`, `NeverContexts = {versus, coop, race, mog, tournament, off}`, `RefreshGapSeconds = 0.25`. Economy adds `ArcadeBonusPerRun = 1`, `ArcadeBonusMinRoom = 1`. Unchanged and asserted unchanged: `Payouts` (all `dailyCap`, `VersusDailyCap` 60), `DiminishingReturns`, `DailyGift` (`DayCeiling` 15, `CycleTotal` 45), `Quests` (10 / 30), `Wheels`, `DuplicateRefunds`, `Movement`. New save field (B): `perkTickets = { day = 0, n = 0 }`.

**Metrics**
1. Equip share of perk items vs non-perk items by slot and rarity. Over about 70% of equips in a slot after 2 weeks means perks dictate looks: add perks to more items or remove the most-worn kind.
2. `Perk_*` share of daily tickets: target 5% or less for casual players (triggers revised by economy to 6% / 9%, see criteria); many accounts pinned at 3 a day: cut the ceiling to 2 or switch ticket perks off.
3. Days to a free player's first perk item: median 7 or less. If longer, add perks to more Commons.
4. Sky Climb completion and median visit length with and without a walk perk; if walk-perk players clear it clearly more often, switch the perk off in that zone.

**Ethics check** (all pass): no loss-framed pressure (perks never expire, decay, time or reset); no grinding to exhaustion (3 a day inside unchanged caps); purchases separate from play (nothing sold, no buy prompt); no pay-to-win (off in every contest against a human, never touches scores, same value at every rarity; Robux adds at most 3 tickets/day toward cosmetics, which design.md already allows); paid random items (perks are not probability modifiers, odds unchanged, Prizes & odds marks perk items, bonus tickets count as earned, no trading); social pressure positive (no marker on others, no announcement change); works for a 9-year-old with no Robux (every kind on Commons, 70% of Basic spins land on a Common, effects small); Mild label and ages 9-15 pass.

**How to test**
*Offline first.* `lune run tests/run perk`, new `tests/specs/perkrules.spec.luau`:
1. Nothing equipped: empty perks, multiplier 1. 2. Unowned equipped item ignored (via `EquipRules.toApply`). 3. Unknown kind ignored. 4. Each kind counts once (walk on hat and back = 1.06). 5. Three kinds in three slots all active. 6. `WalkCap` holds even if value set to 0.2. 7. Hub has walk and snack, not the bonus. 8. Solo has the bonus only. 9. Versus, co-op, race, mog, tournament, off have nothing. 10. `contextFor`: 2-seat game = versus; Brick Buddies = co-op; Racers with more than 1 racer = race; Racers practice = off; mog incl. practice = mog; tournament entrant in the hub = tournament. 11. Arcade bonus base 0 = 0. 12. Room 0 = 0; room equal to wanted = 0; room above wanted = 1. 13. 3 used today = 0; a new UTC day resets. 14. 30 seeded runs per listed game: day total within `dailyCap`. 15. Racers practice and Brick Buddies get 0. 16. `Enabled` or `TicketPerksEnabled` false = 0/none. 17. Config checks: no kind uses a NeverContext; values flat.
Catalog spec: perks only on Pet/Hat/Back; every perk kind on a Common; TrophyTitan none. Economy spec (B): grinder with the perk equals grinder without at the caps; casual with minus without is 3 or less a day; worst cases unchanged; quest and gift share still under 30% and 50%; days to first perk item reported. Then `scripts/check.sh`, then `economy-analyst` re-runs after the build.
*Studio (under the Studio lock, after offline checks).* `resetProfile`; `("grant","EspressoBeanie")`, equip, read `PerkWalk` and `WalkSpeed` in hub and sprint; `("seat","Snake_1")`, mog practice (`("mog","win")`), tournament sign-up: all back to base. `("grant","PopcornPack")`, buy a snack, read `Uses`. `("grant","DicePup")`, Snake runs: 0-fruit pays 0; paying run shows the +1 beat; none after 3; push a game near 20 and check the bonus stops; read events for `Perk_Snake`, `PerkEquipped`; `("quest","day",1)` resets the count. Play Checkers and Bagel Tennis with a perk: payouts match unequipped. `ui-reviewer` Part 2 measures tile, reveal, odds row, toast and results beat at 750x381, 401x778 and 1375x1032.

*Original request:* "give some of the cosmetics actual uses beyond just cosmetic to make the gameplay loop more interesting", and later "keep the economy intact". Particle effects are a separate item.

## UI brief
Files: `docs/ui/cosmetic-perks.md` and `docs/ui/cosmetic-perks.html`.
- Every perk shows as one wordless "perk token" (cream-on-Ink arcade-token disc) wherever its item appears; kinds differ by icon shape (footprints, bitten cookie, ticket-plus), not colour. The short line shows only where there is room.
- Customize: token on perk tiles; a "perk rack" shows only the kinds the outfit gives (tokens only in the phone-landscape title plate; strip with short lines on portrait/tablet); never empty sockets; a second item of the same kind flies into the same socket ("counts once" without words). Hold a tile 0.5 s for the line.
- Wheel reveal: perk line 0.1 s after the card pops. Prizes & odds: tokens plus a one-word "Perks" legend; odds strings unchanged.
- Equip toast once per kind per session; local token rises off your own avatar; 18 px walk badge on the Sprint button; Snack Bar cards show 2 Orange bonus pips.
- Solo results (card B): `+1` tag at 1.0 s with 3 day pips; the 3rd turns them Good ("done for today").
- Perks off (tournament sign-up, mog): tokens dim with a pause badge and "Off in tournaments" / "Off in mogs" / "Off right now". Games against people, 0 runs, capped runs and used-up days show nothing. No perk marker on other players.
- Copy: walk `Walk faster` / `Walk faster in the lobby`; snackBites `+2 bites` / `+2 bites on every snack`; arcadeBonus `+1 solo ticket` / `+1 ticket per solo run`; legend `Perks`. Banned: new, limited, last chance, power, boost, lose, expires, timers.
- New code: `UI.perkToken/perkRack/perkTag/perkBurst`, `UI.PerkCopy`, `Config.UIKit` Perk* keys, 3 icons in `Icons.luau`, `perkToday` in the profile payload and `MatchResult.perk` (card B).
- **Quality score:** Clarity 4 · Feedback 5 · Reward moments 4 · Visual appeal 4 (3 until the 3 icons are uploaded) · Motivation 5 · Mobile and access 4 · Polish and cost 4 · Immersion 4 · Text load 4. Benchmarks are all L (the rack merge and pause badge are hypotheses for the playtester).

## Economy check
Report: `docs/reviews/cosmetic-perks-economy.md`. **Verdict: ok with changes.** Fair-first met, safe against farming, no Blocker. Baseline `lune run tests/run economy` passes; perk runs used a scratch simulator copy with D4 added.
- **Worst cases do not move:** 165 / 175 / 205 a day, 1,195 a week, solo ceiling 90 (ceilings 2, 3, 5, 10 all peak at 90). Grinder 90.0 with and without the perk: the bonus is paid out of cap room.
- **Casual:** 38.5 to 41.5 tickets a day (ceiling 2: 40.5); days per Basic spin with quests and gift 0.844 to 0.804. Board gamers and colluders unchanged. New player mixed 44.7 to 47.3 is an upper bound (a new player owns no perk item before the first spin; test first-session targets with no perk).
- **Quest share** falls (casual 24.1 to 23.0%); quests plus gift peak 37.6% (limit 50%). Perk share of income: 20-minute casual with quests 4.8% (target 5%); low-income profiles without quests 7-9%.
- **Pools:** rarity odds unchanged (rarity first, items uniform). A Basic spin is a duplicate after 20 spins 51% of the time in the 40 pool and 17% in the 150 pool; refunds about half as large at 150. Casual with quests and gift reaches 50 / 80 / 100% in 27 / 90 / 385 days (40 pool), 101 / 337 / 2,055 days (150 pool). A heavy player near the 150-a-day ceiling needs 739 days for 100% at 150.
- **First perk item (free player, median):** 1-2 days live pool, 2 days at 47, 4-6 days at 150 for any perk item; per kind at 150: walk 12-18, snack 15-21, ticket 10-13. Ticket-perk item owned by day 30 at 150: 78-97%.
- **Pay-to-win:** a perk adds at most 3 tickets a day (21 a week), 1.8% of the weekly ceiling and 7% of a Medium pack; spending cannot raise it. Buying tickets to chase the ticket kind costs about 190-450 R$ to a first item and pays back in 128-301 days.
- **Recommended Config:** `ArcadeBonusDailyCeiling = 3` (fallback 2, spec hard max 3); add `ArcadeBonusPerRun = 1`, `ArcadeBonusMinRoom = 1`; keep the rest; spec guard that ceiling / casual-with-quests income (62.2) <= 5%; deep-equal snapshot of the unchanged tables.
- **Findings:** (Major, not caused by perks) the 150 pool slows collection 3.5-5x; a full set is out of reach, so the chase needs counts by slot and rarity; no odds or refund change recommended. (Minor) `snackBites` is a discount in effect (about 1.25-2.4 tickets per snack; no tickets created, no ceiling moved); log `perkBites`, optionally cut to +1. (Minor) use 6% / 9% metric thresholds. (Minor) UTC-midnight counter vs 24-hour cap windows. (Minor) live pool has only one ticket item (Dice Pup). (Policy) run `roblox-policy-compliance` on the Prizes & odds text.
- Assumptions to measure after build: every solo run pays at least 1 ticket (share of 0 runs), casual makes 3 paying solo runs a day, free players spend on the Basic wheel only; snack volume not modelled.

## Proposed docs/design.md changes
(Not made; Daniel approves first.)
- **Pillar 3:** "Cosmetics as the reward. Some carry one small, plainly shown perk that works only in the hub and solo cabinets."
- **Cosmetics:** replace "Cosmetic only" with "Cosmetic first. Small perks (`Config.Perks`, `PerkRules`): one per item, three kinds, flat across rarity, one count per kind. Never in mogs, tournaments, duels, races, co-op or any game against a human. Never changes a score or a best-score run. Never sold for Robux."
- **Economy rules, anti-farming:** add "The arcade bonus perk is +1 a run, at most `ArcadeBonusDailyCeiling` a day, counted inside each solo game's daily cap. It never pays on a 0 run, and the gift, quests, versus cap and diminishing returns are untouched."
- **Arcade and launch direction, "Mog / flex":** "Cosmetics never add power" becomes "Cosmetic perks are off in every mog, duel and tournament; nothing bought with Robux, and no cosmetic, affects a duel."
- **Prize wheels, paid random:** "Items with a perk are marked in Prizes & odds. Perks don't change any odds."
- **Monetization:** "No item with a perk is sold for Robux, directly or as the only route."
- **Measurement:** the `Perk_*` SKUs and `PerkEquipped`.
- Outside docs/ (main session): header comment in `Catalog.luau`; the `cosmetic-catalog` skill's "cosmetic only" rule; `Snacks.luau`'s "no gameplay advantage" (reword: bites are a small perk); `HowToPlay` stays silent.

## Trello description (paste-ready, under 15 lines)
Cosmetic perks (Economy + UI, Risk high). About 25 pets, hats and back items get one small, plainly shown perk: walk +6% in the hub, snacks +2 bites, or +1 ticket per paying solo run (max 3 a day, inside the game's 20 a day cap).
Off in mogs, tournaments, duels, versus, races, co-op; never touches a score; same value at every rarity; never sold for Robux.
Split: A core (PerkRules, Config.Perks, walk, snack, display; Risk medium) then B arcade bonus (TicketService, perkTickets, results beat; Risk high).
Acceptance: worst cases 165/175/205 a day and 1,195 a week unchanged; grinder 90.0 unchanged; casual +3 a day at most; every kind on a Common; perk token on tile, reveal and odds list; no marker on others.
Pack: docs/cards/cosmetic-perks.md
UI: docs/ui/cosmetic-perks.md and .html
Economy: docs/reviews/cosmetic-perks-economy.md
