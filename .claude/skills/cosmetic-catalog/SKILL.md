---
name: cosmetic-catalog
description: How Board Game Hangout's wheel prizes are designed, made and added - pets, hats, back items, animation replacements and emotes - including rarity tiers and their look, budgets, naming, the art pipeline (3D modeler agent or Studio generate_mesh), Catalog.luau entries, icons, and replacing the placeholder TEST ITEMS. Use when planning the cosmetic catalog, adding or changing a prize, setting up a season, or reviewing whether prizes feel worth winning.
---

# Cosmetic catalog

Cosmetics are the game's reward: a player plays games, earns tickets, spins a wheel and shows off the prize. A prize has to be **instantly readable as its rarity** and **visible to other players in the hub**. Everything here is cosmetic only and never affects a game.

Read `docs/design.md` (Prize wheels, Cosmetics) and the `player-motivation` skill first. For the art itself, use the 3D modeler's style bible: `C:\Users\danie\dev\agents\3d-modeler\projects\board-game-hangout\style.md`.

## How prizes work today
- **Catalog:** every item is an entry in `src/shared/Catalog.luau` with `id`, `name`, `kind`, `rarity`, an optional `season`, and fields that depend on the kind. Today they're all `test = true` placeholders inside the `TEST ITEMS` block.
- **Wheels:** `WheelService` rolls a rarity by the wheel's odds, then picks an item **uniformly** within that rarity. So the number of items in a rarity doesn't change its odds, only the variety. Seasonal items (`season = Config.Season.id`) drop only from the seasonal wheel.
- **Equipping:** `CosmeticService` equips items.
  - **Pets** are a part that follows the player using AlignPosition and AlignOrientation.
  - **Hats and back items** are an `Accessory` with a `HatAttachment` or `BodyBackAttachment`.
  - **Animations** swap ids in the default `Animate` script.
  - **Emotes** play on the client from the Emotes menu.
- **Current limitation:** pets, hats and back items are built from primitive parts (`color`, `shape`, `material`). Real meshes need the schema change in step 4 below.

## Rarity look and budget
Rarity has to show at a glance, from across the room.

| Rarity | Look | Effects | Tris (mobile) | Share of the launch set |
|---|---|---|---|---|
| Common | Simple shape, 1–2 palette colours, matte | None | ≤ 800 | ~40% |
| Rare | More detail, a trim or second material, a rare-blue accent | Gentle shine (Neon trim on a small part) | ≤ 1,500 | ~30% |
| Epic | Distinct silhouette, purple accents | A subtle `ParticleEmitter` (≤ 5 particles/s) or a slow hover | ≤ 2,500 | ~20% |
| Legendary | A showpiece: unusual shape, gold accents, animated parts | A particle aura, a light trail, or a pet idle animation | ≤ 4,000 | ~10% |

- **Rarity colours** come from `Config.RarityColors`. Use them in UI and as accents on models.
- **Limit effects so a full server stays smooth on phones.** Allow at most one `ParticleEmitter` per cosmetic. No `PointLight` on cosmetics, because 24 glowing pets cost too much.
- **Sizes:** pets should be about 1.5–2.5 studs. Hats must sit on the default avatar head without clipping across body scales, so test on R15 at the smallest and largest scale.
- **Animations and emotes** must be owned by the experience owner (the user or group that owns the place), or they won't play for other players. Avoid stock Roblox animations, except as a temporary placeholder.

## Naming
- **Fit the venue:** use arcade, café and snack themes ("Pinball Pup", "Espresso Beanie", "Joystick Jetpack").
- **Keep it original:** no real brands, characters or franchise names (see `docs/design.md`, Legal and IP).
- **Ids** are PascalCase and stable: `PinballPup`. **Never rename or reuse an id after release**, because saved inventories reference it.
- **Names** are at most 18 characters, so they fit a Customize tile on a phone.

## Workflow: adding items
1. **Plan the set.** Before making anything, write a table: id, name, kind, rarity, a one-line visual idea, and a season if it's seasonal. Check the rarity mix against the table above and against each wheel's odds, so every rarity a wheel can roll has at least 2 items. Get approval.
2. **Make the art.**
   - **3D items:** use the 3D modeler agent (`/new-model board-game-hangout <item>`), one item per model, with the rarity look and tris budget in the brief.
   - **While the Tripo account has no credits:** Studio's `generate_mesh` (Roblox Studio MCP) can make a draft. Check it against the style bible, and ask before using it, because generated assets are uploaded to the account.
   - **Emotes and animations:** made in Studio's Animation Editor, or bought from Creator Store animators with permission. Publish them under the experience owner.
3. **Import the art.**
   - Import with the 3D Importer.
   - Put each item's model in `ReplicatedStorage.Assets.Cosmetics.<id>`, a folder Rojo doesn't touch, so collaborators get it through Team Create.
   - Set `CollisionFidelity = Box`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false` and `Massless = true`.
   - **Hats and back items:** a single `Handle` part with the right attachment (`HatAttachment` or `BodyBackAttachment`) placed so the item sits correctly.
4. **Extend the schema (one-time code change).**
   - Add an optional `model: string?` field to `Catalog.Item`, holding the name under `ReplicatedStorage.Assets.Cosmetics`.
   - Make `CosmeticService.makePart` and `applyAccessory` clone the model when it's set, and fall back to primitives otherwise.
   - Add a Lune spec that checks every non-test item has a valid kind, rarity, slot and a non-empty `model`. The Studio side is checked in a playtest.
5. **Add the entries** in `Catalog.luau`, outside the `TEST ITEMS` block, grouped by kind.
6. **Make the icons.**
   - Each item needs an icon for the wheel reveal and the Customize tiles: a 512 × 512 PNG with a transparent background, the item at a three-quarter view, and a soft rarity-coloured glow behind it.
   - Capture it in Studio with a camera on a plain backdrop. Upload it through the Studio MCP `store_image`/`upload_image` flow, or the Asset Manager.
   - Add the field `icon: string?` (an `rbxassetid`) to the item.
   - Follow `hangout-ui-style`.
7. **Verify.**
   - In a playtest, use `DevCommands` to grant tickets and spin.
   - Equip each new item and check how it looks in the hub, in third person, and next to other players.
   - Check the Customize tile and the reveal card on a phone layout.
   - Ask the `ui-reviewer` and `playtester` agents to do this pass.
8. **Retire the placeholders.** Delete the `TEST ITEMS` block **only once every rarity of every wheel has real items**. Otherwise a wheel can roll an empty rarity, and `WheelService` skips empty rarities, which quietly changes the odds players see.

## Seasons
- A season is `Config.Season` (id, name, odds) plus the catalog items with that `season`.
- Seasonal items are exclusive and stop dropping when the season ends. Players keep them.
- **Rotating a season:**
  1. Add the new items with the new season id.
  2. Change `Config.Season`.
  3. Leave the old items in the catalog, because saved inventories reference them.

## Output
For a catalog plan, return:
- the item table
- the rarity mix for each wheel
- art requests: modeler briefs or `generate_mesh` prompts
- the schema and code changes needed
- the test plan
