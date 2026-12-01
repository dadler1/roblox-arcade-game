# Card pack: NPCs look like real players

Requirement: R-0072. Ticket T6 of the public launch plan. Lane: venue. Risk: medium (server NPC build, outside assets, no save data, no remotes). Builder: Sonnet. Code review: one short review (`docs/reviews/npc-real-looks-code.md`). Studio: yes (asset checks and captures).

## Status
| Step | Done |
|---|---|
| Designed (this pack, PO 5) | [x] |
| Approved by Daniel (plan, 2026-11-30) | [x] |
| Asset list checked (creator Roblox, free, on sale) | [x] |
| Built | [x] |
| Code review | [x] |
| Studio check and captures | [x] |
| Close-out cards | [ ] |

Builder notes (T6, 2026-11-30): 9 pants not 10 and faces off sale (see `reports/2026-11-30-npc-real-looks/assets.md`). Studio run used the check script, not the live service.

## Summary

Daniel, 2026-11-30: "I'd like you to make it so that NPCs look more varied like real players as opposed to bald, basic NPCs wearing hats". His answer to the PO: use free items that Roblox itself made. Today the 24 walkers in `Workspace.Regulars` are R15 rigs from `HumanoidDescription` with painted parts, one face for all (`Config.Regulars.Face`) and Catalog hats (`NpcLooks.luau`, `RegularService.luau:411-472`). T3 retired every hat and back item, so NPCs must not wear them.

## Acceptance criteria

1. An asset table `src/shared/NpcWardrobe.luau` lists hair (at least 12), faces (at least 8), shirts (at least 12) and pants (at least 10). Each id is checked in Studio: creator "Roblox" (the Roblox account, id 1), price free, on sale. The check script and its output go in the report.
2. Each of the 24 NPCs gets hair, a face, a shirt and pants from the table through `HumanoidDescription` (`HairAccessory`, `Face`, `Shirt`, `Pants`), picked by a seeded rule in `NpcLooks` so the cast is the same on every server start.
3. Mix: presentation at least 35% each way, skin tones used evenly (the 8 tones that exist), builds varied (height, width, `BodyTypeScale` and `ProportionScale` inside Roblox limits). No two NPCs share the same hair, shirt and pants set.
4. No Catalog hat or back item on an NPC. The 6 named regulars keep their names and roles.
5. A missing or failed asset falls back to today's look for that part only, with no error in the console (one warning at most per id per server).
6. Performance: the 24 rigs stay inside `AisleWalkPlan` limits; `CrowdLod` still hides far NPCs at low graphics quality. No extra parts beyond the worn items.
7. Hair is scaled to the head (hat rule: at most 1.15 head widths) and does not clip through the face.

## Files (expected, the builder confirms)

New `src/shared/NpcWardrobe.luau`; `src/shared/NpcLooks.luau`, `src/server/RegularService.luau`, `src/server/NpcRig.luau` (only if it shares the build), `src/shared/Config.luau` (only if a tunable is needed; claim it last, hold it at most 15 minutes, release it if the check is red from another builder's file), specs `tests/specs/npclooks.spec.luau` (create or extend), a Studio check script under `scripts/studio/`.

Do not touch `Catalog.luau`, `Menus.luau`, `PetBook`, `CosmeticService` or `Venue` files (T4 and T5 run at the same time).

## Test plan

| AC | Layer | Test | Evidence |
|---|---|---|---|
| 1 | L3 | Studio script: `MarketplaceService:GetProductInfo` per id; creator, price, on sale | `reports/2026-11-30-npc-real-looks/assets.md` |
| 2, 3, 4 | L1 | `npclooks.spec`: seeded cast of 24, mix at least 35%, even tones, no repeat set, no Catalog item | check output |
| 5 | L1 + L3 | spec with a fake failed id; Studio console clean | check output, report |
| 6, 7 | L3 | Studio: count parts per rig, head-width ratio per hair; 3 captures of NPCs near the camera (not HUD only: set the camera in Edit mode) | report with captures |

## Notes

- Studio: `studio-lock.py acquire t6 --wait 600`, stretches of at most 5 minutes. Rojo is often not connected: the fallback is `scripts/studio/README.md` step 5. Never require DataService from a Server `execute_luau` call. Do not save the place.
- Use `search_asset` or the catalog API from Studio to find Roblox-made items. Prefer the classic free Roblox hair, faces and the Roblox-made shirts and pants. No user uploads.
- Venue preference: crowds mix presentation (never below 35%), even skin tones, varied builds and hair.
- PO 6 accepts 9 pants, not 10 (Roblox lists only 9 free classic pants).
- PO 6 removed the faces Stitchface, Sinister and "Err..." because they do not suit a young audience. 5 faces stay.
- Open: the off-sale classic faces need a load check on a live server in Daniel's private test. If a face fails to load, `RegularService` uses the default face (`Config.Regulars.Face`) and warns once. A spec covers this (fake failed id). Not tested live.
