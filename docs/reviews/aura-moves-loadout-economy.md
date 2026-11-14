# Economy report: aura-moves-loadout (R-0046 slice A)

Reviewer: economy-analyst, 2026-11-13. Inputs: `docs/cards/aura-moves-loadout-spec.md` (sections 2 to 5, 7, AC3, 6, 13, 14, 22 to 24), `docs/cards/aura-timing-clash-spec.md` (presentation table, set bonus, perk), `docs/review-policy-odds.md`, `docs/review-policy-aura.md`, `docs/product/preferences/economy.md`, `Config.luau` (Rarities, RarityColors, DuplicateRefunds, AuraClash, Aura.Passive), `tests/lib/economy.luau` via `lune run tests/run economy` (ran; 287 checks, 0 failed).
Trends: `docs/trends/economy-analyst.md` is dated 2026-11-01, review-by 2026-12-31, not past. The trend "do not assume a spend-willing young audience" and "flag anything that reads as paid random for restricted accounts" decided what I checked (the catalog-emote link and the free-roll classification). No other trend changed a check.
Quality lessons applied: the two rows for this agent (bar of top Roblox games; approvals in chat). Neither changes an economy number here; the approvals row is why the open decisions below are for Daniel.

## Verdict
**Pass with notes.** Meets fair-first targets: **yes** (nothing in the ticket, spin or progression path moves). Safe against farming: **yes** for slice A as designed; the notes below close test gaps, not live holes. I sign AC24 ("slice A adds no source and no sink") once edits E1 to E4 are in the spec; E5 to E9 are cleanups.

| Profile (simulator baseline, unchanged by this card) | tickets/day before -> after | Basic / Epic / Super Epic reached (min) |
|---|---|---|
| Casual, 20 min a day | 38.5 -> 38.5 | 28 / 52 / 129 |
| New player, first session | 44.5 -> 44.5 (+20 grant) | 14 / 34 / 89 |
| New player at 0.6x skill | 29.5 -> 29.5 | 19 / 45 / - |
| Board gamer, 45 min | 34.5 -> 34.5 | 69 / 130 / - |
| Arcade grinder, 120 min | 90.0 -> 90.0 | 10 / 120 / 253 |
| Colluding pair / two friends farming | 60.0 / 33.8 -> unchanged | 31 / 142 / 484 and 78 / 162 / - |

The simulator has no input a move can touch (payouts, caps, diminishing returns, boosts, wheel odds, refunds). Slice A edits none of them, so before equals after for every profile; I did not need a scratch run. Round length and clean-run time: the Timing Clash length is R-0043's, and moves never lengthen a beat (spec section 1), so tickets per minute are unaffected by this card.

## Findings (ranked)

### Q1. Does slice A add a source or a sink? No, confirmed, with one gap in the proof
- Starter roll: free, no price field, no `addTickets`, no aura grant; result is Common or Uncommon moves only.
- Claim path touches `moveOwned`, `moveLoadout`, `moveStarter` only (spec section 5).
- Mastery: display only, and in slice A it cannot move in live play. The only duplicate source is the dev `moves grant` (Studio-only: `DevCommands.start` returns early outside Studio); starter rolls cannot duplicate (one move per beat, a move belongs to one beat). Catalog duplicates keep refunding tickets through `Config.DuplicateRefunds`; linking an emote into the registry does not change that.
- No new currency, Aura Coins and the 8-rank ladder stay out.
- Aura: `Config.Aura.Passive` says "Animation and Emote add nothing", and `AuraRules.setBonusMilli` reads a worn Hat, Back and Pet set only. A move or a linked emote earns no aura today.

**Major (spec edit, E1): AC23 is not sufficient as written.** It scans three files (`BattleMoves`, `MoveService`, `Config.Moves`) for `addTickets`, aura grants, product ids or currency fields. That misses: (a) indirection, e.g. `MoveService` calling a helper that writes `profile.tickets` or `profile.flex`; (b) the M3 hunks in `MogService`, `Regulars`, `ClashShowcase`, which are the files that read moves in battle; (c) AC3 only bans move **ids and rarity names** in `MogService`, `ClashRules`, `AuraRules`, `AuraService`, `AuraLedger`, `RegularRules`, so a function that reads `moveOwned` or `BattleMoves.get(x).rarity` through the module passes the scan. Fix with a runtime proof plus a wider scan:
1. L2 `moves.scenario`: snapshot the whole profile (tickets, `flex`, passive ledger, `auraBest`, `auraBestBattle`, `auraPairs`, daily counters, `inventory`, `wheel*`/pity fields) before and after `MoveClaim`, `MoveEquip`, a full battle with moves on and a full battle with them off. Only `moveOwned`, `moveLoadout`, `moveStarter` may differ. Spy `DataService.addTickets` and the aura grant function and fail on any call from `MoveService`.
2. L1 negative scan: `AuraRules`, `AuraService`, `AuraLedger`, `ClashRules`, `RegularRules`, `TicketService`, `PayoutRules`, `WheelService`, `WheelRules`, `ShopService` must not contain `BattleMoves`, `moveOwned`, `moveLoadout`, `moveStarter`, `Config.Moves`. `MogService` may name only `BattleMoves.animationFor` and the snapshot field `moveLoadout`.
3. Positive scan of `BattleMoves`, `MoveService`, `Config.Moves` as AC23 says, plus the names `MarketplaceService`, `PromptProductPurchase`, `Products`.

**Minor (E8): AC13 can pass vacuously.** `ClashRules` takes no move input (AC3 forbids it), so a 1,000-seed fuzz "with moves on and off" over `ClashRules` compares a function with itself. The meaningful proof is `clash.scenario`/`mog.scenario` end-to-end: same seeds and stops, loadouts random (Mythic included) versus empty, compare results, aura amounts and the profile diff from item 1 above. Say so in the AC.

### Q2. Does any move feed back into aura, take, set bonus, crowd or outcomes?
- **Aura, take, set bonus, tickets: no.** The set bonus reads `wornSetComplete` from Hat, Back, Pet; the take reads the battle ledger; passive reads Pet, Hat, Back by rarity. None names emotes or moves. A catalog emote (paid random through wheels) that is linked as a move therefore has exactly the pre-slice effect: presentation only.
- **Outcomes: no.** `EffectsLive = false`, `EffectCap = 0`, and a catalog Epic or Legendary emote in a Round slot adds a confetti or spotlight tier that already exists in the clash presentation table. The perk (`PerksLive`) is a separate flag and does not read moves.
- **Crowd variety: yes, a presentation change, and it moves in the fair direction.** Variety counts filled kinds 0 to 4 (clash spec table: 0-1 clap, 2 cheer, 3 cheer plus sign wave, 4 roar plus flash pops). Today the Emote kind is filled only by a wheel-won emote. After slice A every player who claims the starter fills it for free. Effect by player:
  - Owns no catalog emote, not claimed: Emote kind 0 (as today).
  - Owns no catalog emote, claimed: Emote kind 1, so a free player can now reach tier 4 if Pet, Hat and Back are also worn. Tier 4 still needs three wheel or ticket cosmetics, so the paid-random advantage on the crowd shrinks, it does not grow.
  - Owns catalog emotes: no change (kind is counted once, whether one slot or three are filled; a filled slot is worth +1 and extra slots add nothing, so there is no reason to buy or collect more).
  - It changes no ticket, aura or result path. The crowd is a client effect keyed off the snapshot; `AuraRules` never receives it (clash spec: Perfect "no aura, no point, no tiebreak").
- **Minor (E5): two ambiguities to remove in the spec.** (1) State that the Emote kind counts from `moveLoadout` only, never from `mogSlots` as well; after M3 `mogSlots` is unread by the clash, but the `MogSlot` remote stays live ("its handler keeps working"), so a client could still write a slot nobody reads. Make the handler a validated no-op or keep it ownership-checked (it already is today); either way the variety count must read one source. (2) The clash table has a row "Highest worn rarity: crowd colour". Say it uses `Config.Rarities` of worn Pet, Hat, Back and the linked emote only, never the six-step `Config.Moves.Rarities`; otherwise a Mythic (slice B) would recolour the crowd and an Uncommon starter move would need a mapping onto the four-step ladder.

### Q3. Farming and exploit review
| Vector | Result | Note |
|---|---|---|
| Re-claim by data rollback or profile wipe | No gain | Roll is `Random.new(hash(userId, salt))`: the same account always rolls the same three moves. Rollback restores `claimed = false`, the claim re-grants the same ids, no new item. |
| Alt accounts | No value | Each alt gets three Common or Uncommon moves; moves cannot be traded, gifted, sold or converted (no ticket, aura or Robux link). Nothing to farm. |
| Forged `MoveClaim` args | Safe | Args ignored; `ClaimGapSeconds = 2`; profile loaded and `Enabled` checked. |
| Same-tick double claim | **Minor (E3)** | If anything yields between "check `claimed`" and "set `claimed`" (telemetry, `DataService` update), two claims in one tick both pass and `grant()` raises each id to 2, so mastery shows 1: a fake status number. AC10 tests sequential claims only. Add: set `claimed` first, no yield before it, and an L2 case firing two claims in one tick. |
| Forged `MoveEquip` (bad beat, huge string, table, NaN, extra args) | Safe if AC4 holds | Look the beat up in a fixed set (`Config.Moves.Beats`), never index `moveLoadout[beat]` with a client string (would let a client write arbitrary keys into saved data). Check `type(id) == "string"` before length. Unknown ids kept in `moveOwned` for forward compatibility are not equippable because `fits` needs a registry row; good. |
| Equip spam | Low | 0.25 s gap is 4 profile mutations a second. **Minor (E7):** skip the push when the slot already holds that id, push only the three move fields (not the whole profile), and make the gap per player, not per beat. |
| Loadout swap mid-battle | Safe | Refused while `MogService.matchOf` is set; the server plays a snapshot taken at match start. A swap between tournament rounds is allowed and harmless because moves change nothing. |
| Mastery cap | Safe | Cap 99, shown only, reconcile clamps 1..100; nothing reads it (AC6, scan in E1). |
| Dev commands | Safe | `DevCommands.start` returns outside Studio; keep `moves grant` and `moves reset` in the same table. |
| Seed predictability | Harmless now, a trap later | `StarterSeedSalt` lives in shared `Config`, and user ids are public, so anyone can precompute any account's roll. Worthless for Common or Uncommon free moves. Do not reuse this derivation for anything with value in slice B (see look-ahead). `moveStarter.seed` is not pushed to the client; keep it that way. |

### Q4. Starter odds (spec section 4)
Per-beat odds are computed correctly and each beat sums to 100:

| Beat | Pool | Rarity step (70 / 30) | Per move | Sum |
|---|---|---|---|---|
| Entrance | Sigma Stare C, Starter Shuffle C, Spotlight Glide U | C 70 split over 2 = 35 each; U 30 | 35 / 35 / 30 | 100 |
| Round | Brain Freeze C, Snack Tax C, Double Take U | same | 35 / 35 / 30 | 100 |
| Finisher | Hype Overload C, Name in Lights U, Slow-Mo Turn U | C 70 on 1; U 30 split over 2 = 15 | 70 / 15 / 15 | 100 |

Check against the move list: pool is 5 Common plus 4 Uncommon = 9 moves, matches. Outcomes: 27 distinct loadouts; expected Uncommon moves per new player 0.9 (30 percent each beat, since the Finisher's two Uncommon share 30); P(three Common) = 0.7^3 = 34.3 percent; P(at least one Uncommon) = 65.7 percent; P(three Uncommon) = 2.7 percent. Every outcome is Common or Uncommon, so the worst case is still a full, usable loadout (endowed progress, no empty slot).
- "Without replacement" is vacuous at 3 rolls: each roll is in its own beat and a move belongs to one beat, so a duplicate cannot happen. It only matters for the optional 4th "Any" roll. Not wrong, but the spec reads as if it protects something; reword.
- **Minor (E4): the 4th "Any" roll is not covered by AC12.** `starterOdds(beat)` returns per-beat tables; an "Any" roll draws from what is left after three rolls, so its odds depend on the first three results and cannot be shown before the claim as one table. Config clamps `StarterRolls` to 2..4, so a Config-only change could ship an undisclosed conditional roll. Set `StarterRollsMax = 3` and drop `"Any"` from `StarterBeatOrder`, or define the Any roll as a fixed shown rule. Also state the rule when a rarity has no members left (renormalise over the remaining rarity), which only the Any roll can hit.
- **Odds-disclosure rule (`docs/review-policy-odds.md`):** the Roblox rule covers paid random items, including tickets bought with Robux. The starter roll costs nothing, takes no ticket and earns nothing, so it is not a paid random item and `ArePaidRandomItemsRestricted` is correctly not consulted (restricted players get the same free claim, which is the right fair-first treatment). Showing every outcome and its percent before the claim is more than required and is the right call for a child audience. What it must still do when shown: use the same `Config.OddsPlaces = 4` formatter (`WheelRules.formatPercent`) so figures are not rounded differently from the wheels, and carry the rounding line if any figure is rounded (today all are whole numbers, so it can be omitted). **E6:** add a row to `docs/review-policy-odds.md` recording "Battle move starter roll: free, one-time, odds shown, not paid random; becomes paid random the moment any price, ticket cost or Robux path is attached, then the whole page applies." That row is also the tripwire for slice B.
- AC9 and AC12 test `rollStarter` against `starterOdds` (100,000 seeds within 1 point). Also test the actual `hash(userId, salt)` over user ids 1..10,000 (AC9 does) and assert the observed frequency per move, because a weak hash of sequential ids can skew `Random.new` streams; allow 3 points on 10,000.

### Q5. Look-ahead for parked slice B (Rare to Mythic sources)
Constraints to write into the slice B card before any design:
1. **No Robux path to a move without the full odds policy.** Moves are free-earned or ticket-paid. If a ticket-priced or Robux-priced action can yield a random move, it is a paid random item (tickets are bought with Robux): all outcomes and odds before the action, 4-place rounding, restricted-account fallback with earned tickets only, every outcome gives the buyer a benefit, no trading, pity stated as a probability modifier, a row in the odds review. A fixed-price direct purchase of a named move with tickets (no randomness) avoids this; prefer it or milestone unlocks.
2. **No sale of progress.** No product, pass or boost touches move XP, mastery, rank or unlocks (copy PA-3.5: `Config.Moves` has no product id; `BoostMultiplier` applies to ticket payouts only and must not scale move progress). No "limited" wording, no merge, no trade (trends brief).
3. **Ticket sinks go through `DataService.addTickets` with a negative amount on the same spend path the wheels use**, atomic check-and-deduct on the server, price from `Config.Moves`, never a client amount, idempotent per request. A sink must not bypass the daily caps or `DuplicateRefunds`.
4. **Model before building.** Add the move sink to `tests/lib/economy.luau` and report days-to-collection for Casual (38.5/day) and the 0.6x new player. The wheel catalog already takes a casual 155 days to 50 percent; a move sink that competes for those tickets must not push the first Basic spin past the first session (14 min new player) or the first Epic spin out of reach. Run the 28-day return-day view for any milestone unlock, not only per-day tickets.
5. **Gate unlocks on the battle ledger, not on titles or passive aura.** Passive aura is earned from paid-random pets, hats and backs (up to 2.2x gradient). If a move unlock keys to a title that passive can reach, a paid-random item becomes a path to a collectible. Verify which ledger `auraBest` includes; key moves to battles played or `auraBestBattle` milestones, which paid-random items cannot raise.
6. **Duplicates of a random source** need a refund or the display-only mastery, never mastery that unlocks anything of value (that would be a hidden sink and source).
7. **Moves keep earning no aura** (`Passive` ignores Emote; keep it ignoring moves) and stay outside the set bonus.
8. **Seeds:** do not derive any rare roll from a public userId plus a shared-config salt. Use a server-only roll and store the result.
9. **Rarity must stay a look**: no comparison UI, `EffectsLive` stays false while any Robux-linked path exists to a Rare or better move, and never above 0.05 (AC14).
10. **Telemetry** for every new source and sink (grant, spend, duplicate), so inflation is visible.

## Recommended spec edits (exact)
| # | Where | Edit |
|---|---|---|
| E1 | AC23 and AC3 | Replace with the three-part proof in Q1: profile-diff L2 case with spies on `addTickets` and the aura grant; negative field-name scan of the ten server files; positive scan of the three new files. Keep AC3's id scan. |
| E2 | AC24 | "Signed by `docs/reviews/aura-moves-loadout-economy.md` (2026-11-13), valid while no file outside the spec's M1 to M5 list reads a move." |
| E3 | AC10 and section 4 "Once" | Set `claimed` before any yield; add a same-tick double-claim case; assert mastery stays 0 after a claim. |
| E4 | Section 4, Config | `StarterRollsMax = 3`, drop `"Any"` from `StarterBeatOrder` (or define its odds); reword "without replacement" (it only protects the Any roll); say what happens when a rarity is empty. |
| E5 | Section 2 | One line: the crowd's Emote kind counts 1 if any `moveLoadout` slot is filled (reads `moveLoadout` only); crowd colour uses `Config.Rarities` worn gear and the linked emote only. Make the `MogSlot` handler a no-op after M3. |
| E6 | `docs/review-policy-odds.md` and AC22 | Add the "free starter roll" row and the tripwire sentence in Q4; the signed policy section repeats it. |
| E7 | Section 5 `MoveEquip` | Skip the push on a no-op equip; push only move fields; throttle is per player. Dev commands stay Studio-only. |
| E8 | AC13 | Name the end-to-end scenario as the proof (profile diff plus results, moves on versus off); the `ClashRules` fuzz alone is vacuous. |
| E9 | Config | Add `Config.Moves.Disclosure.OddsPlaces = Config.OddsPlaces` (or reference it directly) so the reveal and the wheels share one rounding rule. |

## Ethics check (player-motivation lines this touches)
| Line | Verdict |
|---|---|
| No loss-framed pressure | Pass (no timer, expiry or "limited"; the starter claim never expires) |
| No grinding to exhaustion | Pass (no new source, no caps touched) |
| Purchases separate from play | Pass (no price, product or wheel link on any move screen) |
| No pay-to-win | Pass with EffectsLive = false and the clash perk unread by moves; the catalog-emote link adds no outcome effect |
| Paid random items | Pass: the starter roll is free and not paid random; catalog emotes remain paid-random prizes with odds shown on the wheels and are not changed |
| Social pressure positive | Pass (no rarity comparison UI; crowd variety is own-gear, not a comparison; keep E5 so a free player's crowd is never worse than a spender's with the same kinds) |
| Works for a 9-year-old with no Robux | Pass (three free moves fill every slot on day one; variety tier rises for free players) |
| Random reward presentation for kids | Pass if AC18 holds: one reveal, no near-miss, no re-roll |

## Assumptions this rests on
- **Everything above is exact, not estimated**: no number the simulator models changes. `Economy.ASSUMPTIONS` (session length, game mix, quest completion, skill factors) are untouched and the card makes no claim that depends on them.
- The one behavioural guess is claim uptake: the spec's metric "claim rate among players who finished one battle" (60 percent). Measure with analytics events `move_claim{rolledIds, daysSinceFirstJoin}` and `move_equip{beat, id, source}`. They also show whether the free crowd-variety lift matters. If claim rate is low because players never open Battle gear, the crowd tier difference (claimed versus not) becomes a visible gap between players for no reason of their own; the surface-in-result fix in the spec then matters for fairness, not only engagement.
- Slice B and the clash perk are modelled out: nothing here estimates their effect.
- The aura passive and set-bonus numbers are R-0043's (`PA-3.7` re-run); this card adds no input to them.

## Process notes
No `src` edits, no Studio, no scratch scripts (nothing to simulate). `ENFORCE_FAIR_FIRST`: the baseline run above shows the fair-first targets in the simulator hold for the first-session profile (Basic at 14 min, Epic at 34); recommend turning `ENFORCE_FAIR_FIRST = true` in `tests/specs/economy.spec.luau` when the rebalance card closes (not for this card).
