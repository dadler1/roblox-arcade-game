## Code review: T3 pets-only, R-0070 (review)
Lane: game-design (economy and ui also apply) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: ready. No Blocker and no Major. Two Minor items and three Nit items are below. Studio must still confirm AC 3 and AC 8.

**Checks**: `scripts/check.sh --summary`: 232107 checks, 0 failed, 205 spec files. All checks passed (type check, lint, format, tests). The shared tree also holds T1 and T2 work. This result covers the whole tree.

Scope: the T3 files only (the list in the brief). The `Config.BallPit` line and the `auralayout` and `ballpit` specs are T1 and T2 work and are not reviewed here.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | tests/specs/aurarules.spec.luau (tick gradient check, "at most 1.5") | The PA-3.6 guard (R-0067 option E) changed from "under 1.5" to "at most 1.5 + 1e-9". With gear at 0, the Legendary outfit over the Common outfit is now exactly (0.2 + 0.7) / (0.2 + 0.4) = 1.5. The test was loosened to pass. | A later change to `Config.Aura.Passive.Pet` that lifts the ratio a little above 1.5 by rounding still passes. The original rule said "under". | The economy review (`docs/reviews/pets-only-economy.md`) must accept 1.5 as the new limit, or change one pet term so the ratio stays under 1.5. Record the decision in the pack. |
| Minor | src/server/MogService.luau:1838 | The `MogSlot` remote still accepts an owned retired emote (`MogMoves.fitsSlot` does not read `retired`). `reconcile` also keeps retired emotes in `mogSlots`. | Battles are off (`Config.AuraBattles.Live`), so nothing plays today. When battles come back, a retired emote plays as a battle flourish. That is against AC 1 ("nobody wears it"). The pack says `MogMoves` stays as it is, so this is not a defect of this diff. | Log a Backlog card: when battles return, refuse `Catalog.isRetired(itemId)` in `onSlot` and drop retired ids from `mogSlots` in `reconcile`. |
| Nit | src/server/EquipRules.luau:18 | `toggle` returns "retired" before the unequip check, so a retired item that is worn cannot be taken off through `Equip`. | Only DevCommands can put a retired item in a slot now (`reconcile` clears all non-Pet slots at load). No player path reaches it. | Optional: let an unequip of a retired item through. |
| Nit | src/shared/Config.luau:460-461 | `Config.Doors.Order` and `Top` still list "emotes". The layout skips a door that is not added, so nothing breaks. `doorlayout` and `hudcentring` specs still test with "emotes" present. | A reader thinks the Emotes door still exists. | Remove "emotes" from the door lists when T2 releases `Config.luau`, and update the two specs. |
| Nit | tests/specs/cosmeticsets.spec.luau (SetsLive = true, then false at the end) | The spec sets `Config.AuraClash.SetsLive = true` and puts it back at the end. A thrown error between the two leaves it on for any later spec that shares the module. `clashlayout.spec` does the same. | Only if a spec throws (a failed `t.check` does not throw). | Optional: restore the flag in a `pcall` wrapper or a per-spec fresh load. |

### What I checked for the focus points

1. **`ProfileSchema.clearRetiredSlots` and `reconcile`** (src/server/ProfileSchema.luau:109-124, 299-302).
   - Old saves load. The new spec block loads a save with Pet, Hat, Back, Anim_idle, Anim_walk and Emote slots. Only `{ Pet = "ClawCrab" }` stays.
   - The diff adds, removes or renames no field. The spec compares the key set of the loaded profile and the serialized profile with the schema's key set.
   - The inventory keeps every item, retired ones too (spec `deepEqual` on the inventory).
   - Idempotent: a second `reconcile` of the serialized profile is equal, and a second `clearRetiredSlots` returns false.
   - The stored table is not changed: line 301 clones `p.equipped` before the clear, and the spec compares `stored` with a deep copy.
   - Failed load and session lock: `DataService.load` (src/server/DataService.luau:376-386) returns before `reconcile` on "newer" and "held". A failed `UpdateAsync` saves nothing. `reconcile` is pure, so a retry runs it again on fresh data with the same result. A worn hat is not value, so clearing it loses nothing.
   - Server only: `ProfileSchema` is in `src/server`. No client code requires it.
   - The property loop in `profileschema.spec` now also puts a random Hat in half of the saves and checks that only Pet survives.
2. **Wheel pools and `prizeOdds`** (src/shared/Catalog.luau:341-350, src/shared/WheelRules.luau:139).
   - `Catalog.pool` skips `retired`, so `WheelService.roll`, `WheelService` availability, the client prize list (`Menus.luau:201`, `:246`), `WheelMenu` and `WheelShowcaseService.candidates` all read pets only from one source.
   - `wheel.spec` checks that every ticket wheel is open and that each rarity with odds holds at least 2 pets. It also checks that every listed prize is a live pet and that the shares add up to 100. Last, 500 Basic rolls give pets only.
   - The season wheel has no items and `Config.Season.Open = false`, so `WheelRules.shut` keeps it shut. That is not changed.
   - `Config.Wheels` prices and odds are not in the diff.
   - `docs/review-policy-odds.md`: the client builds the odds list from the same pool that the server rolls. The list shows every prize that can drop, with its odds. The `PolicyService` gate in `ShopService` is not changed.
3. **Equip remote** (src/server/CosmeticService.luau:147-178, src/server/EquipRules.luau:14-27).
   - Type check and rate limit come first (not changed). Then ownership ("notOwned"), then "retired". Every other result returns before `DataService.push`, so a refused request does no work and raises no error.
   - A client cannot equip a pet it does not own ("notOwned"), and cannot equip for another player (the handler uses only the calling `player`).
   - `EquipRules.toApply` skips retired items, so `applyAll` and `PerkService.refresh` (src/server/PerkService.luau:30) never use one.
   - `equipguard.scenario` fires `Equip` for four owned retired items (hat, back, animation, emote): no push, no slot, no accessory, no handler error. A pet then equips with one push.
4. **Acceptance criteria**: the table is below.

**Acceptance criteria**

| Criterion | Status | Where |
|---|---|---|
| 1. Non-pets get `retired = true`, ids kept, `Catalog.isRetired` | met | Catalog.luau:306-311, 335-339; catalog.spec counts 49, 38, 2, 3 and 58 pets |
| 2. Pools skip retired, every wheel pets only, 2 or more per rarity, prices and weights unchanged | met | Catalog.luau:346; wheel.spec R-0070 block; `Config.Wheels` is not in the diff |
| 3. Prize list and odds list complete (pets only), showcase pets only | met in code, needs Studio for the showcase | Menus.luau:201, 246; WheelShowcaseService.luau:92 |
| 4. Server applies no Hat, Back, Anim, Emote. Retired equip refused with no error. No grant path gives a retired item | met | CosmeticService.luau:121-130; EquipRules.luau:18-20; the only item grant is the wheel pool (WheelService.luau:25, 39). ShopService and GiftService grant no item. DevCommands is Studio only |
| 5. Save safety at load | met | ProfileSchema.luau:109-124, 299-302; profileschema.spec R-0070 block; petaura.scenario (load through DataService) |
| 6. Gear 0 through Config, sets off through a Config switch, pet terms and cap unchanged | met | Config.luau `Aura.Passive.Gear`, `AuraClash.SetsLive`; CosmeticSets.luau:16-18, 76-78, 92; aurarules.spec tick table updated |
| 7. Perks on retired items stop, the 5 pet perks work | met | PerkRules.luau:43-45; perkrules.spec R-0070 block |
| 8. No Emote menu or HUD door, Style shows Pets only, no perk rack, `Categories = 1` | met in code, needs Studio | Main.client.luau:185; Menus.luau (openEmotes and rack removed); CustomizeFilter.luau:13; StyleMenuLayout.luau:12. Set hints were never in Menus (CosmeticSets is read only by ClashStage and Mog, battles off) |
| 9. No player-facing text names hats, back items, emotes or animations as prizes | met | Grep of HowToPlay, Quests, FirstSteps, WheelMenu text found none. The "Use in Emotes" pill and the emote toast are removed (Menus.luau:824, 873) |

**Missing or untestable criteria**

- No criterion covers `MogSlot` and `mogSlots` (Minor above). The pack excludes `MogMoves`, so a card for the battle return must cover it.
- No criterion covers `Config.Doors` lists (Nit above).
- `CustomizeFilter.counts` now counts only `Kinds` (pets). Any "collection X of Y" text that reads `counts.all` now shows pets only. That is the intent, but no criterion names it.
- AC 6 keeps the pet terms. That makes the R-0067 PA-3.6 ratio exactly 1.5 (Minor above). The pack does not say which rule wins.

**Risk checks** (Risk high, all four run)

- Value safety: the diff changes no path that adds or removes tickets, Flex or Robux products. Items: the inventory is never changed by `reconcile` or `clearRetiredSlots`. No item is lost or duplicated. Result: no finding.
- Remote abuse: the `Equip` remote keeps its type check, rate limit and ownership check, and adds the retired refusal. It acts on the calling player only. `MogSlot` is not changed (Minor, latent while battles are off).
- Persistence: the diff adds, removes or renames no schema field. `schemaVersion` is not changed, which is correct because the key set is the same. Old saves with junk slots (`[1] = "junk"`) clear. A stale Pet id stays and `toApply` skips it. No new DataStore write: the clear rides the existing load `UpdateAsync`.
- Receipts and purchases: `ShopService` and `ProcessReceipt` are not in the diff. The `PolicyService` gate is not changed. The shop placeholder gate counts `test` items. No catalog item has `test = true` now, so retired items do not close the shop.

**Missing tests**

- None required. Optional: a spec for `MogSlot` refusal when the battle card adds it.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC 1, 2: catalog, wheel | L1 | yes (catalog.spec, wheel.spec R-0070 blocks) | yes |
| AC 3: `prizeOdds` shares sum to 100 per wheel | L1 | yes (wheel.spec) | yes |
| AC 4, 7: cosmetics, perkrules, equip scenario | L1 + L2 | yes (cosmetics.spec, perkrules.spec, equipguard.scenario) | yes |
| AC 5: old save fixture, key sets, second load | L1 (+ L2 petaura) | yes (profileschema.spec, petaura.scenario) | yes |
| AC 6: aurarules, cosmeticsets | L1 | yes | yes |
| AC 8, 9: stylemenulayout, customizefilter | L1 | yes | yes |
| AC 8, 9: Studio stretch | L3 | for the Studio agent | not run |
| economy | sim | for `economy-analyst` | not run |

**Trends and lessons applied**

- Trends brief (code-reviewer guidance): "no catalog id is renamed or reused" and "no pet property is trusted from the client" changed what I checked. I confirmed every id stays and the equip path reads only the server catalog and profile. "Paid-random gating uses `PolicyService`": the gate is not changed.
- Quality lessons: the rows are about venue art, signs and crowds. None touches this diff. The design review lens applies to the Style rail: it now has one button with empty height under it (`StyleMenuLayout.luau:78-82`, gap 0). T4 replaces this window. I log no finding for it. The Studio stretch must look at it.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| PA-3.6 ratio is exactly 1.5 | Economy decision | docs/cards/pets-only.md | `economy-analyst` accepts 1.5 or a pet term changes; aurarules.spec |
| `MogSlot` accepts retired emotes | Battles off, `MogMoves` out of scope | docs/cards/pets-only.md | a spec that fires `MogSlot` with a retired emote and gets no change |
| "emotes" in `Config.Doors` lists and two specs | `Config.luau` is shared with T1 and T2 | docs/cards/pets-only.md | doorlayout.spec and hudcentring.spec without "emotes" |
| Studio check: Style shows Pets only, no Emote door, showcase pets only | Needs the engine | docs/cards/pets-only.md | `reports/2026-11-30-pets-only/` |
