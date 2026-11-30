## Code review: pet-aura, R-0067, commit d2ce9f6 (review)
Lane: Risk high (Economy and UI also apply) · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict**: ready. No Blocker and no Major. Six Minor findings and two Nit findings are open. Fix them in a follow-up or log them as Backlog cards.

**Checks**: `scripts/check.sh --summary`: 231792 checks, 0 failed, 204 spec files. All checks passed. Each test plan spec passes alone. The counts: `aurarules` 628, `auraledger` 342, `profileschema` 243, `auralayout` 160, `aurahint` 462, `catalog` 1265, `doorlayout` 998, `petaura.scenario` 45 (0 failed in each).

**Trend that changed the check**: the pet guidance in `docs/trends/code-reviewer.md`. I checked that no pet property comes from the client. The tick reads only the saved profile. I also checked that no catalog id changed. `DicePup` keeps its id, and the change only adds `starter = true`.

**Quality lessons applied**: the UI-bar lesson ("visuals must reach the bar of top Roblox games") for the Hide aura chip label (finding 5). The interaction lesson for the Hide aura chip: it uses the same `MogSetting` handler as the Mog row, and `petaura.scenario` fires that handler.

**Skills**: this session has no Skill tool. Thus I did not load `roblox-security-economy` or `roblox-datastore-persistence`. I ran the four Risk-high checks from the agent brief by hand (below).

### Findings

| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 1 | Minor | `src/server/ProfileSchema.luau:102` | The grant equips the starter pet only when the Pet slot is empty, junk, or holds an id that is not owned. An OWNED non-pet id in the Pet slot (for example a Hat id) is kept. | A damaged save has `inventory = { HatTop = true }, equipped = { Pet = "HatTop" }`. The player gets `DicePup` but does not wear it. The tick is 210 milli (base plus collection), not 600. `rarityOf` reads the Hat as no pet. The comment at line 101 says "whatever the slot holds is not an owned pet", but this case is not covered. Only a save that an older bug or a hand edit made can reach this state (`EquipRules` checks the kind). | Treat the slot as empty unless `Catalog.get(worn)` is a `Pet` and is owned. Add the case to `profileschema.spec`. |
| 2 | Minor | `src/shared/DoorLayout.luau:224` | The left column moves right of the aura pill only as far as the free width lets it (`(size.X - leftW - rightW - between) // 2`). When that width is less than `pillBound`, the column stays over the pill. No spec covers this branch. | A sweep of `AuraLayout.restPill` against `DoorLayout.slots` (scratch script, 400 to 1400 by 260 to 1000, step 10) gives 260 overlaps. All are at widths 400 to 490. With no touch, Goals overlaps the pill by up to 42 px at heights 260 to 350 (for example 450x300: gap -17). On touch, the overlap is up to 30 px at heights 500 to 520. The real phone sizes (320 to 412 wide portrait, 750x381, 750x323) and the tablet have no overlap. | When the column cannot move clear, put it under the pill, or keep the column at `Margin` and accept the 28 px fallback for that size. Add a size sweep (or a 450x300 case) to `auralayout.spec`. |
| 3 | Minor | `src/shared/TournamentLayout.luau:73-76` (not in the diff) | The banner that cannot dock drops to `readout.poolBottom + NoticeGap`. The resting pill now sits at `poolBottom + ChipGap` (8 px), so the banner covers it. | No player can see this now: `TournamentService` stops while `Config.AuraBattles.Live` is false. When battles come back, a tournament banner on a wide 626 px window covers the aura pill. | Use `readout.pillBottom + Config.Doors.NoticeGap`, the same as `DoorLayout.below` and `readoutLimit` do in this diff. |
| 4 | Minor | `src/client/Menus.luau:509` | The timeout callback checks `hideChip.Parent` to see if the chip is alive. The repo rule (agent brief, Correctness) is `IsDescendantOf(game)`. | The Customize window is closed by moving it out of the tree (not destroyed). After 3 s the callback calls `showHidden` on a detached chip. The effect is small, but this is the exact pattern the rule names. | `if hideWaiting and hideChip:IsDescendantOf(game) then`. |
| 5 | Minor | `src/client/Menus.luau:477` | When `layout.content.w < Config.Aura.HideChip.WideFrom` (560), the chip shows only the `eyeOff` icon, with no words. The UI brief (`docs/ui/pet-aura.md` line 63) specifies a chip with "Hide aura" text. The UI-bar lesson asks for labelled buttons. | Portrait phone 401x778: content width is about 345 px, so the only way to hide aura with battles off is an unlabelled eye icon. A 9-year-old cannot tell what it does (AC10 asks for the switch in 2 taps, and the player must also find it). | Keep the words on a second line, or a shorter word ("Hide"), or give the chip a caption. Ask `ui-reviewer` to measure it at 401x778. |
| 6 | Minor | `src/server/AuraService.luau:204` | The pack (Card spec, "Metrics") asks for `minutesToCap` and `petsOwned` in the `AuraPassiveDay` event. The diff does not add them. | The pack's tuning rules ("median non-payer under 30 min", "share of ticks with a pet worn") have no data after launch. | Add the two fields (numbers only, no PII), or log a Backlog card. |
| 7 | Nit | `src/shared/AuraHint.luau:28` | Every owned pet that is not worn says "Adds a little", also the 11th and later pets. The collection bonus stops at 10 pets (`CollectionMax` 0.1). | A player with 40 pets reads "Adds a little" on 30 pets that add nothing. The money is not affected, but the text is not exact. | Accept as design (the game-designer decides), or note the cap in How to play. |
| 8 | Nit | `docs/cards/pet-aura.md` Status | The "Built" row and the Test plan "Status" column still say todo. | The next agent cannot see the build state. | Tick "Built" and set the L0 to L2 rows to "pass". |

### Acceptance criteria

| Criterion | Result | Where |
|---|---|---|
| AC1 tick 200 / 600 / 900 / 1,100 | met | `AuraRules.tickMilli` (`src/shared/AuraRules.luau:120`), Config `Passive` (`src/shared/Config.luau:1975-1982`); `aurarules.spec` |
| AC2 10 milli a pet, cap 100, worn pet once, non-pets and unknown ids 0 | met | `AuraRules.collectionMilli`, `AuraService.otherPets` (`src/server/AuraService.luau:159`); `aurarules.spec` |
| AC3 tick 91 reaches the cap, tick 92 pays 0 | met | `auraledger.spec` (1,100 x 91 = 100,100 is at least 100,000) |
| AC4 16 aura after 10 ticks, battles off, flex unchanged | met | `petaura.scenario` |
| AC5 boost does not change the tick | met | `petaura.scenario`. `tickFor` reads no boost. |
| AC6 starter pet, idempotent, same key set | met | `ProfileSchema.grantStarterPet` and `reconcile` (`src/server/ProfileSchema.luau:91-106, 281-287`); `profileschema.spec` (key set, stored data not changed, round trip, 200-seed fuzz) |
| AC7 HUD total, visible with Hide aura on, 8 px gaps, 136x44 and 170x55 | met (L1), needs Studio (L4) | `AuraChip.refreshPill` reads `State.profile.aura` (the owner's number is sent also while hidden); `auralayout.spec` on 4 sizes. Finding 2 covers the odd window sizes. |
| AC8 pulse at most once in 60 s, lands in the pill | met (L1), needs Studio | `AuraLayout.pulseDue`; `AuraChip.luau:141` centres the slot on the pill |
| AC9 no `AuraShield` with battles off | met | `src/server/AuraService.luau:67`; `petaura.scenario` |
| AC10 Hide aura in 2 taps, `Aura` nil in 1 s | met (L2), needs Studio | `Menus.luau:470-520` fires `MogSetting { hideAura }`. `MogService.onSetting` checks the type and the rate, and it is not gated on `Live`. See finding 5. |
| AC11 no aura text on wheels, odds list, shop | met | `AuraHint.labelFor` is used only in Customize; `aurahint.spec` |
| AC12 max toast once, pill rest state | met (L2), needs Studio | `AuraChip.onTick` `msg.maxed`; `refreshPill` mutes the number, the flame and the outline |
| AC13 no offline earning | met | `petaura.scenario` |
| AC14 "Adds aura" cyan when worn, "Adds a little" muted when owned | met (logic), needs Studio | `AuraHintBadge.markTile`; Customize lists owned items only (`CustomizeFilter.view`) |
| AC15 gradient at most 1.25x | met (Config) | The Config numbers are option E from `docs/reviews/pet-aura-economy.md`. A re-run after the build is the economy lane's step. |

### Missing or untestable criteria
- No criterion covers the wheel pools without `DicePup`. `catalog.spec` checks it, but the pack has no AC for it. `Catalog.pool` feeds the server roll (`WheelService:25, 85`) and the showcase (`WheelShowcaseService:92`). It also feeds the odds lists (`Menus:254`, `WheelMenu:163, 532, 935, 1353`). Thus the server roll and the odds list use the same items.
- `ShopService.placeholderPrizes`, `CustomizeFilter` counts and `NpcLooks` read `Catalog.Items`, so the flag does not change them. No set (`CosmeticSets`) uses `DicePup`.
- No criterion covers the lower title ladder (`Config.Aura.Titles`). The builder updated `auratitles.spec`. On the first load after the update, `AuraChip.checkRung` takes its baseline before it toasts, so an old player gets no burst of title toasts.
- No criterion covers the Customize header layout with the chip at 750x381 compact (the title tab shares the right column). It needs a Studio measure.
- The pack's Metrics and "Proposed docs/design.md changes" have no criterion and are not in the diff.

### Risk checks (Risk high)
- **Value safety**: Aura is not a currency. No path goes from aura to tickets, Flex, items or Robux. The only item grant is `inventory.DicePup = true` for a profile that owns no Catalog pet. `grantStarterPet` returns false when the profile owns any pet. Thus it cannot give a second copy or replace a pet.
- **Value safety, other values**: The grant does not change tickets, `paidTickets` or Flex. Result: no finding.
- **Remote abuse**: The diff adds no remote. The Hide aura chip uses the existing `MogSetting` (`MogService.luau:1773`: boolean type check, `flow:allow` throttle, the player's own profile only).
- **Remote abuse, tick inputs**: The tick reads `equipped` and `inventory` from `DataService.get` only. Equips go through `EquipRules` (owned and right kind). A client cannot change an aura amount. Result: no finding.
- **Persistence**: The schema has no new, removed or renamed field (`profileschema.spec` compares key sets before and after `serialize`). `reconcile` clones `inventory` and `equipped` before the grant. Thus the grant does not change the `stored` table in the `UpdateAsync` callback (`DataService.luau:375-388`), and a retry gives the same result. The grant runs in the load `UpdateAsync` that already writes the lock. It adds no DataStore write.
- **Persistence, edge cases**: `reconcile(nil)` returns the defaults with no grant. `newPlayer` and `resetInPlace` grant. A player who takes the starter pet off keeps it off (spec). Old saves load (fuzz over 200 seeds, junk `false` entries, empty-string slot, unknown ids). Finding 1 is the one gap.
- **Receipts and purchases**: The diff does not touch `ProcessReceipt`, `ShopService` or the `PolicyService` gate. The diff does not change the paid-random gate. Fewer Common prizes change nothing in the gate, and the odds list reads the same pool as the server. Result: no finding.

### Server authority and determinism
- `AuraService.otherPets` uses `pairs` order, but the sum is the same in any order. `collectionMilli` applies the cap once. It is server code only, so the shared determinism rule does not apply.
- The cost of the tick: one pass over the inventory (about 150 items at most) per player every 30 s. This is a very small cost.

### Design review lens (pill and chip; `frontend-design` is not available in this session)
- Lens 1 and 8 (palette): pass. The pill uses `UI.Colors` tokens (cyan outline, `PanelLight` to `Ink` gradient), and gold stays for tickets only.
- Lens 3 and 6 (text): pass. The pill has a number and no words. "Hide aura" and "Hidden" are short.
- Lens 4 (structure has a meaning): pass. The outline goes from cyan to `Border` grey at the rest state.
- Lens 5 (motion): pass. The pulse drops into the pill and respects reduced motion (`UI.reducedMotion`).
- Finding 5 (the chip has an icon and no label on narrow windows) is the one lens finding. The contact sheet and the 750x381 measure belong to `ui-reviewer` and `playtester`.

### Missing tests
- `DoorLayout.slots`: the branch that moves the column right of the pill (`DoorLayout.luau:221-225`) has no spec case that triggers it and checks the result (finding 2).
- `grantStarterPet` with an owned non-pet id in the Pet slot (finding 1).

### Test plan

| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC1, AC2 `aurarules` | L1 | yes | yes (628) |
| AC3 `auraledger` | L1 | yes | yes (342) |
| AC4, AC5, AC9, AC10, AC12, AC13 `petaura.scenario` | L2 | yes (new) | yes (45) |
| AC6 `profileschema` | L1 | yes | yes (243) |
| AC7 `doorlayout`, `auralayout` | L1 | yes (the pill checks are in `auralayout`) | yes (998, 160) |
| AC7 `measure-ui.luau` | L4 | Studio | left to the Studio agents |
| AC8 `auralayout` | L1 | yes | yes |
| AC10 tap path | L4 | Studio | left to the Studio agents |
| AC11, AC14 `aurahint` | L1 | yes | yes (462) |
| AC12, AC14 captures | L4 | Studio | left to the Studio agents |
| AC15 economy re-run | economy | economy lane | not run here |
| Risk high: full `scripts/check.sh` | L0 to L2 | yes | yes (231792, 0 failed) |

Every criterion has a row. The plan has the layers that its Lane and Risk require.

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Starter pet not worn when an owned non-pet is in the Pet slot | Minor, found in review | `docs/cards/pet-aura.md` | a `profileschema.spec` case |
| Left column over the pill at 400 to 490 px wide windows | Minor, found in review | `docs/cards/pet-aura.md` | a size sweep in `auralayout.spec` |
| Tournament banner covers the pill when battles come back | Minor, latent while `Live` is false | `docs/cards/pet-aura.md` | a `tournamentlayout` spec case at 626 px |
| `hideChip.Parent` alive check | Minor convention | `docs/cards/pet-aura.md` | code read |
| Hide aura chip has an icon and no label below 560 px content width | Minor, needs a UI decision | `docs/ui/pet-aura.md` | `ui-reviewer` measure at 401x778 |
| `minutesToCap` and `petsOwned` telemetry | Not built | `docs/cards/pet-aura.md` (Metrics) | `AuraService` analytics field check |
| `docs/design.md` changes from the pack | Not in the diff | `docs/cards/pet-aura.md` (Proposed docs/design.md changes) | doc diff |
| AC7, AC8, AC10, AC12, AC14 L4 checks and AC15 economy re-run | Need Studio or the economy lane | `docs/cards/pet-aura.md` | `measure-ui.luau`, captures, economy report |
