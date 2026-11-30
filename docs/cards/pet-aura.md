# Card pack: Pets earn the aura score
Slug: pet-aura. Trends brief: current (review by 2026-12-31). Date: 2026-11-30.
Lane: Risk high (Economy and UI also apply)
Risk: high (the card touches `ProfileSchema` data and the save path)
Requirement: R-0067. Depends on R-0066 (`Config.AuraBattles.Live`, `docs/cards/hide-aura-battles.md`).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [ ] |
| Built | [ ] |
| Code review (docs/reviews/pet-aura-code.md, Opus) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked after build, if Economy lane | [ ] |
| Playtested, if player-facing | [ ] |
| Close-out: every outstanding item is its own Backlog card (`docs/workflow.md`) | [ ] |

## Acceptance criteria
The economy report changed the Config numbers from the spec. The numbers below use the economy report (option E). Tick values are in milli-aura.
- [ ] AC1 [spec] One tick (`AuraRules.tickMilli`) pays 200 with nothing worn and no pets. It pays 600 with only the starter Common pet worn, 900 with only a Legendary pet worn, and 1,100 at the maximum. The maximum means Legendary worn, collection at its cap, Hat and Back.
- [ ] AC2 [spec][economy] Each owned pet that the player does not wear adds 10 milli (any rarity). The collection total stops at 100 milli. The worn pet does not count twice. Non-pet items and unknown ids add 0. A worn pet that is not in the inventory adds 0.
- [ ] AC3 [spec] The passive cap stays at 100 aura in a rolling 24 h. At 1,100 milli a tick, tick 91 reaches the cap and tick 92 pays 0.
- [ ] AC4 [spec] With `Config.AuraBattles.Live = false`, a new profile that wears the starter pet shows 16 aura after 10 ticks. `flex` does not change.
- [ ] AC5 [spec] A player with the 2x ticket boost gets the same tick as a player without it (0 difference over 10 ticks).
- [ ] AC6 [spec] Starter pet. `ProfileSchema.newPlayer` owns and wears `DicePup`. An old profile with no pet gets `DicePup` in its inventory and (economy condition) it is worn when the Pet slot is empty. An old profile that owns any pet gets nothing. A second reconcile adds nothing. The change does not add, remove or rename any profile field (the key sets before and after are equal).
- [ ] AC7 [spec][ui] The HUD shows the player's own aura total while the HUD is visible, at 750x381, at a tablet size and on desktop. It equals the profile `aura` value and changes within 31 s of a grant. It stays visible when Hide aura is on. Its rect keeps a gap of at least 8 px to the ticket readout, the "+" and the earned-today bar. Size 136x44 (tablet 170x55). The builder measures the left door column first (see Conflicts).
- [ ] AC8 [spec][ui] The "+N" pulse comes at most once in 60 s and lands in the pill.
- [ ] AC9 [spec] With battles off, the server sets `AuraShield` on 0 players.
- [ ] AC10 [spec][ui] With battles off, Hide aura is at most 2 taps from the HUD (a "Hide aura" chip in the Customize header, 44 px). When it is on, the `Aura` attribute is nil within 1 s.
- [ ] AC11 [spec] No aura number and no "Adds aura" text appears on a wheel, the odds list or the shop (`aurahint.spec` stays green). See Conflicts, item 2.
- [ ] AC12 [spec][ui] At the cap, the "Daily aura max reached" toast shows once in the window and the pill shows its rest state (number and flame muted).
- [ ] AC13 [spec] No offline earning: after a leave and a rejoin 2 h later, `auraPassive` is the same as at the leave.
- [ ] AC14 [ui] Customize, Pet category: the worn pet shows "Adds aura" (cyan). An owned pet that is not worn shows "Adds a little" (muted grey).
- [ ] AC15 [economy] Gradient: maximum against typical free player is at most 1.25x for sessions under 45 min. The economy report gives 1.25x with option E.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 tick amounts 200/600/900/1,100 | L1 | `lune run tests/run aurarules` | check output | todo |
| AC2 collection rule and its 100 cap | L1 | `lune run tests/run aurarules` | check output | todo |
| AC3 cap at tick 91, tick 92 pays 0 | L1 | `lune run tests/run auraledger` | check output | todo |
| AC4 16 aura after 10 ticks, battles off | L2 | new `tests/scenarios/petaura.scenario.luau` | check output | todo |
| AC5 boost does not change aura | L2 | `petaura.scenario` | check output | todo |
| AC6 starter pet, idempotent, same key set, old save loads | L1 + data | `lune run tests/run profileschema` | check output | todo |
| AC7 HUD total on 3 devices, no overlap | L1 + L4 | `doorlayout.spec`, `auralayout` (restPill); `scripts/studio/measure-ui.luau` | `reports/2026-11-30-pet-aura/` | todo |
| AC8 pulse at most once in 60 s | L1 | `lune run tests/run auralayout` | check output | todo |
| AC9 no shield with battles off | L2 | `petaura.scenario` | check output | todo |
| AC10 Hide aura in 2 taps, attribute nil in 1 s | L2 + L4 | `petaura.scenario`; Studio tap path | report | todo |
| AC11 no aura on buying surfaces | L1 | `lune run tests/run aurahint` | check output | todo |
| AC12 max toast once, rest state | L2 + L4 | `petaura.scenario` (`maxed` once); Studio capture | report | todo |
| AC13 no offline earning | L2 | `petaura.scenario` | check output | todo |
| AC14 Customize badge states | L1 + L4 | `aurahint` spec; Studio capture | report | todo |
| AC15 gradient | economy | re-run the economy check with the final Config (`docs/reviews/pet-aura-economy.md`) | report | todo |
| Risk high: receipts and data | L2 | `lune run --layer L2`, full `scripts/check.sh`; re-run after fixes | check output | todo |

## Verdict
Needs decisions: the design is ready to build with option B and economy option E, but 4 items need Daniel or the PO first.
1. No save schema change. The new code adds one inventory entry (`DicePup`). It equips that entry for new profiles and for old profiles with an empty Pet slot.
2. The spec numbers fail the gradient limit. The economy report fixes this with Config numbers only (option E).
3. With battles off, the title ladder is 2 to 3 times too slow. The first title takes 16 days at 20 min a day.

## Daniel to approve
- [ ] D1: Option B (worn pet plus a capped collection bonus) against option A (worn pet only). Recommend B (about 10.5 h against about 6 h).
- [ ] D5: Free starter pet `DicePup` for every player, worn when the Pet slot is empty. Recommend yes. A 9-year-old with no Robux needs aura from minute one.
- [ ] Economy option E as the Config numbers. Pet is 0.4/0.5/0.6/0.7. Gear is 0.05 for all four rarities. Collection is 0.01 for all. CollectionMax is 0.1, and DailyCap stays at 100. Recommend yes.
- [ ] Title ladder: change `Config.Aura.Titles` to {200, 400, 800, 1400, 2400, 4000, 9200, 15200, 24000, 40000}. This lowers the top title from 100,000 to 40,000. Recommend yes. If no, the first title takes about 16 days.
- [ ] D2: one pet slot only. Recommend yes (more slots need a schema change).
- [ ] D6: no offline earning. Recommend yes.
- [ ] HUD pill outline colour: cyan, not gold. Recommend cyan.
- [ ] Hide aura home: a chip in the Customize header, and the Mog row stays. Recommend yes.

## Conflicts for Daniel
1. HUD pill size. A 44 px pill pushes the left door column down about 52 px of 323 px at 750x381. `Doors.readoutBottom` must grow. The `ui-designer` gives a fallback: a 28 px pill (`Pulse.SlotHeight`), which is a declared sibling difference. The builder measures first. The PO decides if 44 px does not fit.
2. Aura on the odds list. The economy report asks to show each pet's aura rate in the odds list and on the card (paid-random disclosure). It asks for no nudge near a spin. The `game-designer` keeps D23 (no aura on wheels, odds list or shop) and shows owned pets' rate in Customize only. Recommend D23 for launch, because AC11 and `aurahint.spec` rely on it and aura changes no game result. Daniel or the PO decides.
3. Catalog count. The spec says 57 pets with 17 Rare. The economy report counts 58 pets with 18 Rare. The builder checks `Catalog.luau`. No design effect.
4. Hide aura needs a second home because R-0066 hides the battle menu. Both cards touch `Mog.luau`: build after R-0066 releases the file.

## Card spec
(From `game-designer`. The pack writer shortened it and replaced the Config numbers with economy option E. The full original numbers are in the Economy check.)

**Summary.** Today aura rises a little from the worn pet and mostly from battles. Battles are hidden for launch.

With this card pets make the aura. The worn pet gives the most, rarer pets give more, and each other owned pet adds a little, up to a limit. Every player gets a free Common starter pet, so aura grows from minute one. The HUD shows the aura total under the tickets.

**Option A (worn pet only, retuned):** about 6 h. Owning 2 or 50 pets is the same.
**Option B (recommended):** A plus a capped collection bonus. About 10.5 h. Each new pet adds aura until about 10 to 17 pets.

**Design in 5 points**
1. Pets give aura to the player (never to the pet). The pet never changes. Aura is a collection score, not a skill score.
2. One worn pet (Common 0.4, Rare 0.5, Epic 0.6, Legendary 0.7 aura a tick). Each other owned pet adds 0.01, capped at 0.1 a tick. Hat and Back add 0.05 each. Base 0.2.
3. The daily cap stays at 100. Online only, no offline earning. The 2x ticket boost never touches aura.
4. A free starter pet (`DicePup`) gives a new player 0.6 a tick. The first +1 comes at about 60 s. The cap comes in 83 min.
5. The HUD shows the aura total in a pill under the earned-today bar. The plate over heads stays. The battle shield is off while battles are off.

**Needs:** Competence (a number that only rises), Autonomy (choose which pet to wear and which wheel to spin), Relatedness (plates and pets are visible).

**Trend fit.** It follows the cosmetics and pets rules: no merge, no ageing, no trading, no "limited" labels, no skill implied by a pet. The daily cap supports reasons to return on separate days.

**Ethics check** (with economy option E)
| Line | Result |
|---|---|
| No loss-framed pressure | Pass: aura never falls (no takes). No streak. No offline collect pull. |
| No grinding to exhaustion | Pass: cap 100 a day, reached in 45 to 83 min, with a done-for-today toast. |
| Purchases separate from play | Pass: no new buy surface. No aura on wheels or shop (see Conflicts 2). |
| No pay-to-win | Pass with option E (max against typical 1.25x). Fails with the first spec numbers (1.52x). No product sells aura and no board ranks passive aura. |
| Paid random items | Conditional pass: odds shown before each spin, no trading, no nudge near a spin. |
| Social pressure positive | Pass: Hide aura reachable in 2 taps (AC10). No "your friend has more" text. |
| 9-year-old with no Robux | Pass with the starter pet. |

**Metrics.** Add `minutesToCap` and `petsOwned` to the `AuraPassiveDay` event. If the median non-payer reaches the cap under 30 min, lower the pet weights. Compare shown aura at day 7 for payers and non-payers: if the payer median is above 1.6x, narrow the rarity spread. Track the share of active ticks with a pet worn (under 60% means the wear hint fails).

**How to test.** Offline: the specs in the Test plan.

Studio: run with `Config.AuraBattles.Live = false`, then join with a fresh profile. The starter pet follows, and the pill shows 10, then +1 after about 60 s. Use dev commands to give a Legendary pet and 15 pets (tick 1.1 with Hat and Back). Turn on Hide aura, so others no longer see the plate, and the pill stays. Measure the pill at 750x381.

## UI brief
Short brief, no mockup (launch mode). File: `docs/ui/pet-aura.md`.

A 136x44 pill (tablet 170x55) with a cyan outline, a flame and the number at `DoorLayout.readout().chipPos`. The +N pulse drops into it. The rest state mutes the number and flame.

A Customize chip "Hide aura" (44 px) is the new home of the switch. The pet badge has a second state, "Adds a little" (muted).

New keys: `Config.Aura.RestPill`, `AuraLayout.restPill(size)`, `AuraHint.LabelOwned`, `AuraHint.labelFor`. Quality score 1:4 2:4 3:4 4:4 5:5 6:4 7:5 8:4 9:5 10:4. Line 6 drops to 3 if the door shift is not handled (Conflicts 1).

## Economy check
Verdict: pass with conditions. Report: `docs/reviews/pet-aura-economy.md`. Findings:
- The four claimed tick rates are correct (0.2, 0.6, 0.92, 1.40 as proposed). Reaching the cap takes 250, 83, 54 and 36 min.
- Gradient fails as proposed: max against typical 1.52x (limit 1.25x), max against starter 2.33x (limit 2.2). Option E (Config only) gives ticks 0.6 / 0.88 / 1.10, max against typical 1.25x, max against starter 1.83x. A 6,000 R$ spender is 1.42x a free casual player at day 30 and 1.19x at day 90.
- DailyCap 100 stays. No path from aura to tickets, boost or price.
- The title ladder is too slow with battles off (first title in 16 days at 20 min a day). Recommended ladder: {200, 400, 800, 1400, 2400, 4000, 9200, 15200, 24000, 40000}.
- Old profiles get `DicePup` but do not wear it. They earn 0.21. Equip it when the Pet slot is empty.
- Do not point any board or reward at shown aura or `auraBest`. The hall of fame key is `auraBestBattle`.
- The simulator ran (401 checks, 0 failed). It does not model aura, so aura numbers come from a scratch model.

Recommended Config:
```
Config.Aura.Passive.Pet = { Common = 0.4, Rare = 0.5, Epic = 0.6, Legendary = 0.7 }
Config.Aura.Passive.Gear = { Common = 0.05, Rare = 0.05, Epic = 0.05, Legendary = 0.05 }
Config.Aura.Passive.Collection = { Common = 0.01, Rare = 0.01, Epic = 0.01, Legendary = 0.01 }
Config.Aura.Passive.CollectionMax = 0.1
Config.Aura.Passive.StarterPet = "DicePup"
Config.Aura.Titles = { 200, 400, 800, 1400, 2400, 4000, 9200, 15200, 24000, 40000 } -- if Daniel approves
```

## Proposed docs/design.md changes
1. Cosmetics, "Cosmetic only": add "Pets and worn gear earn aura, a status score that changes no game, ticket or match result. The worn pet earns most, owned pets add a capped bonus, at most 100 aura a day, only in a server."
2. Arcade direction, "Loop": add "Launch (R-0066, R-0067): battles hidden; aura comes from pets."
3. Launch set: add "Every player gets a Common starter pet (Dice Pup)."

## Save change (plain words)
No schema change. The change does not add, remove or rename any field. The only data change is one inventory entry (`DicePup = true`) for profiles that own no pet. The change also sets `equipped.Pet = "DicePup"` for new profiles and for old profiles with an empty Pet slot. Old saves load unchanged. `profileschema.spec` checks idempotence and the key set, and the Opus code review checks this path.

## Files (builder confirms)
`src/shared/Config.luau`, `src/shared/AuraRules.luau`, `src/shared/AuraLayout.luau`, `src/shared/AuraHint.luau`, `src/shared/DoorLayout.luau`, `src/server/AuraService.luau`, `src/server/ProfileSchema.luau`, `src/client/AuraChip.luau`, `src/client/AuraHintBadge.luau`, `src/client/Menus.luau` (Customize header chip. Or `src/client/Mog.luau`), specs `aurarules`, `auraledger`, `profileschema`, `doorlayout`, `auralayout`, `aurahint`, new `tests/scenarios/petaura.scenario.luau`.

Estimate: about 10.5 h for option B (about 6 h for option A). One Opus builder.

## Trello description (paste-ready, under 15 lines)
R-0067 Pets earn the aura score. Battles are hidden (R-0066), so aura must come from pets.
- Worn pet earns most (0.4 to 0.7 a 30 s tick). Each other owned pet adds 0.01, capped at 0.1.
- Free starter pet DicePup for every player. Cap 100 aura a day. Online only.
- HUD aura pill under the earned bar. Hide aura chip in Customize.
- No save schema change. Opus builder, Opus code review.
Acceptance: AC1 to AC15 in `docs/cards/pet-aura.md`.
Economy: `docs/reviews/pet-aura-economy.md`. UI: `docs/ui/pet-aura.md`.

## Decisions (2026-11-30)

Daniel approved the design in chat on 2026-11-30:
- Option B: the collection counts. The worn pet earns most. Each other owned pet adds a small amount.
- Every player gets the free Common starter pet DicePup.
- The title ladder goes down to {200, 400, 800, 1400, 2400, 4000, 9200, 15200, 24000, 40000}.

The PO decided these points on 2026-11-30:
- Use the option E numbers from `docs/reviews/pet-aura-economy.md`: Gear 0.05 for all rarities, Collection 0.01 for all, CollectionMax 0.1.
- Keep D23. The odds list and the shop show no aura text at launch.
- The pill outline is cyan.
- The pill is 44 px high. If the left door column does not fit at 750x381, use the 28 px fallback. The builder measures it.
- The "Adds aura" badge (`AuraHintBadge`) stays, because pets still add aura.
- The build starts after R-0066 (`204f5f1`). R-0066 released `Mog.luau`.
