# Card pack: pets are the only cosmetic

Requirement: R-0070 (first half; the Pet Book is T4 `pet-book`). Ticket T3 of the public launch plan. Lane: game-design (economy and ui also apply). Risk: high (save data at load, wheel pools). Builder: Opus. Reviews: Opus code review (`docs/reviews/pets-only-code.md`) and `economy-analyst` (`docs/reviews/pets-only-economy.md`). Studio: one check stretch.

## Status
| Step | Done |
|---|---|
| Designed (this pack, PO 5) | [x] |
| Approved by Daniel (plan, 2026-11-30) | [x] |
| Built | [ ] |
| Opus code review | [ ] |
| Fixes re-reviewed | [ ] |
| Economy check | [ ] |
| Studio check | [ ] |
| Close-out cards | [ ] |

## Summary

Daniel, 2026-11-30: "I want non-pet cosmetics removed from the game. Let's shift the focus to collecting pets so we don't compromise player's abilities to express themselves by forcing new clothing items on them." Players keep their own avatar look. Pets are the only thing to collect. Ids are never removed (`Catalog.luau:28`), because saved inventories refer to them.

## Acceptance criteria

1. Every non-pet Catalog item (49 hats, 38 back items, 2 animations, 3 emotes) gets `retired = true`. No id is removed or renamed. A `Catalog.isRetired(id)` helper exists.
2. `Catalog.pool` skips retired items. Every wheel (Basic, Epic, SuperEpic, season) draws only pets. Every rarity keeps at least 2 pets, so `WheelRules.roll` never meets an empty rarity it needs. Wheel prices and rarity weights in `Config.Wheels` do not change.
3. The wheel prize list and the odds list show every prize that can drop (pets only) with its odds (`WheelRules.prizeOdds`). The wheel showcase shows pets only.
4. The server does not apply Hat, Back, Animation or Emote slots (`CosmeticService`). An equip request for a retired item is refused with no error. Shop, gift and quest paths never grant a retired item.
5. Save safety. At load, the server clears non-pet keys of `equipped` (Hat, Back, Anim_*, Emote slots). No profile field is added, removed or renamed. The inventory keeps every item, retired or not. An old save with hats, back items and emotes loads, keeps them in the inventory, wears none of them and keeps its pet. A second load changes nothing.
6. Aura: gear rate is 0 (the Hat and Back terms in `AuraRules.tickMilli` add 0 through a Config value) and the set bonus is off (`CosmeticSets` through a Config switch). The pet terms and the 100 a day cap do not change. Update the tick table in `aurarules.spec`.
7. Perks: perks on retired items stop. Perks on the 5 pets keep working.
8. Client: the Emote menu and its HUD entry go away. The Style menu shows only the Pets category (T4 replaces it with the Pet Book). The perk rack and set hints in the Style menu go away. `StyleMenuLayout.Categories` becomes 1.
9. No player-facing text names hats, back items, emotes or animations as prizes (How to play, wheel text, first steps, quests).

## Files (expected, the builder confirms)

`src/shared/Catalog.luau`, `src/shared/Config.luau` (after T1 releases it), `src/server/CosmeticService.luau`, `src/shared/EquipRules.luau`, `src/shared/CosmeticSets.luau`, `src/shared/AuraRules.luau`, `src/server/AuraService.luau`, `src/shared/PerkRules.luau`, `src/server/PerkService.luau`, `src/server/ProfileSchema.luau`, `src/server/ShopService.luau` and `src/server/GiftService.luau` (refusal only), `src/server/WheelShowcaseService.luau`, `src/client/Menus.luau`, `src/shared/StyleMenuLayout.luau`, `src/shared/CustomizeFilter.luau`, `src/client/HowToPlay.luau` (text), specs `catalog`, `wheel`, `customizefilter`, `stylemenulayout`, `profileschema`, `aurarules`, `cosmetics`, `cosmeticsets`, `perkrules`.

Shared file rule: T1 (`remove-stadium-and-ball-pit`) holds `Config.luau` first. Do the other files first, then claim `Config.luau` when `agent-claims.py check` shows it free. Do not touch `NpcLooks` (T6 owns NPC looks; NPCs keep Catalog hats until T6), `AuraChip`, `AuraLayout` or `DoorLayout` (T2). `MogMoves` and `ClashShowcase` stay as they are (battles are off).

## Test plan

| AC | Layer | Test | Evidence |
|---|---|---|---|
| 1, 2 | L1 | `lune run tests/run catalog`, `lune run tests/run wheel` (pools pets only, every rarity at least 2) | check output |
| 3 | L1 | `wheel` spec on `prizeOdds` (shares sum to 1 per wheel) | check output |
| 4, 7 | L1 + L2 | `cosmetics`, `perkrules` specs; a scenario sends an equip for a retired hat and gets a refusal | check output |
| 5 | L1 | `profileschema` spec: old save fixture with hat, back and emote equipped; key sets equal before and after; second load is a no-op | check output |
| 6 | L1 | `aurarules`, `cosmeticsets` specs | check output |
| 8, 9 | L1 + L3 | `stylemenulayout`, `customizefilter` specs; one Studio stretch: Style menu shows Pets only, no Emote button | `reports/2026-11-30-pets-only/` |
| economy | sim | `economy-analyst` re-runs the wheel odds with pets only | `docs/reviews/pets-only-economy.md` |

## Notes

- Studio: `studio-lock.py acquire t3 --wait 600`. Never require DataService from a Server `execute_luau` call.
- Paid random items: Robux buys tickets and tickets spin the wheels, so the odds list must stay complete (`docs/review-policy-odds.md`).
- The Pet Book (T4) starts after this card commits. Keep the Pets view working so the menu is usable in between.
