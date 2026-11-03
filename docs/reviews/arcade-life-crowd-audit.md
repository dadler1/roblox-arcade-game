# Arcade life: audit of the regulars today (npc-life, 2026-11-03)

Facts for the card pack `docs/cards/arcade-life-crowd.md`. Everything here was read from the code or measured read-only in Daniel's running preview playtest (Server datamodel, nothing changed).

## Daniel's request
"the arcade should feel more lively. I want more npcs walking around the arcade, and i also want the npcs to be wearing a wider variety of outfits."

## 1. The "25 of 37 aisle corners are cut off" warning

- **It is a boot-time build against the wrong world, not a fault of the redesigned layout.** In the preview (`ReplicatedStorage.PreviewRedesign = true`) `Config.Venue.Layout` is `"redesign"` from the start, but the saved place still holds the old venue (`[Venue] the saved venue is layout 1 but this build expects layout 2`). `Main.server` calls `RegularService.start()`, which builds the graph of the redesign's 37 corners against the OLD walls and cabinets, so 25 corners fail `legClear` and are dropped (the warning). About 6 s later `DevCommands.preview` cuts `VenueV2` over and runs `regulars restart`; that second build prints no warning. The console of the running preview shows exactly one warning (the boot one) and no second one, and the rehearsal's `regulars_no_cutoff` row passes (`docs/reviews/vr8-rehearsal.md`).
- **Consequence today:** during those 6 s six rigs are built and placed on 12 corners of the old venue, then destroyed and rebuilt. Harmless but noisy, and the warning hides a real one.
- **Layout facts** (`VenueLayout.aisleNodes(redesign, 52)`): 37 corners, 38 legs, 9 aisles (Loop w16, EntranceAxis w20, PrizeWalk w12, RaceApron w10, DoorB, RetroWalk, PartyWalk, VideoDoor, VideoSpine w10); bounding box x -40..214, z -158..130 (cutover world coordinates).
- **Stations in the cutover world:** 59 stations, 44 with `Body` and `Screen` (Snake 10, RunEscape 13, SnackDrop 9, BrickBuddies 10, MountainRacers 2). `Config.Regulars.PlayGames` allows only Snake, RunEscape, SnackDrop, BrickBuddies = 42 cabinets that can host a regular. Real spot counts (after `spotFree` and the reachable-node test) are not exposed: the build should add a `stats()` report (corners, dropped, spots per game).
- **Proposed fix:** `RegularService.start` must not build a graph against a venue whose `LayoutVersion` does not match the configured layout (`VenueLayout.versionStatus`); it waits (no warning, one info line) until the cutover or `regulars restart`. A real cut-off after the cutover stays a warning. Add a pure `RegularRules.pruneToLargest` (the "keep the biggest group" step, now inline in `buildGraph` of the service) so Lune can test it, and a rehearsal row that prints corners / dropped / spots.

## 2. How the walkers work today

- `src/server/RegularService.luau`: 6 R15 rigs built with `Players:CreateHumanoidModelFromDescription` (only skin, shirt and pants colours set, the stock face), one hat or back item from `Catalog` each, a BillboardGui name tag ("Name" + "Regular") and a `ProximityPrompt` "Mog" (it becomes "Aura" in the aura rename). Model in `Workspace.Regulars`, network owner nil, driven by `Humanoid:MoveTo` along straight legs of the aisle graph; stock R15 idle and walk animations.
- Logic in `RegularRules` (pure): graph, path (Dijkstra), `startTrip` (65% a free cabinet spot, else a random other corner), idle 3-8 s, play 8-18 s with a cheer, signature emote now and then, `animated()` lets only the nearest `Config.Regulars.MaxAnimated` = 4 within `ActiveRange` = 90 studs move; the rest are anchored and frozen (no tracks). Tick 0.25 s (4 Hz), one server loop.
- **Rig cost measured:** 17-18 BaseParts per regular (16 MeshParts: the R15 body) incl. 1 accessory, 1 BillboardGui, 1 prompt. Six = 104 parts. `workspace.StreamingEnabled = true` (so far-away rigs are not sent to a client).
- Parts budget (`docs/arcade-redesign.md` section 5): 5,000 for `Workspace.Venue`, measured 4,533; the regulars are in `Workspace.Regulars`, outside that count, but inside the 2,500 "streamed in at the worst view" cap (phone). 18 more rigs would be about 320 parts if all were in view at once; in practice a view holds a few.
- Behaviours that exist: wander, stand idle (with signature emote), walk to a cabinet spot and "play" (face the screen, cheer), challenge (mog/aura) on tap, tournament seats (held, placed on the stage by `TournamentService`).
- Behaviours that do not exist: watching a screen that is not a cabinet, stopping to chat, going to the wheel or the snack bar, sitting, anything social between two walkers.

## 3. How a regular is dressed today

- `Regulars.List[n]`: `skin`, `shirt`, `pants` raw `Color3.fromRGB` values (not palette tokens; `venuepalette.spec` scans plan, dress and UI files, not `Regulars.luau`), plus ONE of `hat` or `back` (a Catalog id). No hair, no sleeves/shorts/shoes, no pet, one body size, one face (`Config.Regulars.Face` 144075659, a Decal painted on), same R15 proportions. The spec requires "a themed outfit (hat or back)".
- Hats worn so far: SnackBarCap, EspressoBeanie, CheckersCrown. Backs: JoystickJetpack, PopcornPack, PaddleWings.
- **`Catalog` pool (from `src/shared/Catalog.luau`):** hats: 17 Common, 13 Rare, 8 Epic, 4 Legendary (plus the first-wave ones); backs: 15 Common, 11 Rare, 6 Epic, 3 Legendary; pets: about 18 Common, 17 Rare, 12 Epic, 6 Legendary. All are generated Accessory/Model assets under `ServerStorage.Assets.Cosmetics`; `CosmeticAssets.clone(item)` returns a fresh, non-colliding, massless copy (checked against the asset contract). Only the server clones them (clients never download the models), so a client-built crowd could not wear them without putting models in `ReplicatedStorage`.
- Pets: `CosmeticService` makes a pet follow a player with its own follow code; an NPC pet would need a small follower (one more moving thing per pet).
- Colour tools without any outside asset: `HumanoidDescription` has separate head/torso/arm/leg colours, and after the build any R15 part can be recoloured (UpperArm vs LowerArm = short sleeves, UpperLeg vs LowerLeg = shorts, Foot = shoes, Hand = gloves), plus the scale properties (height, width, head scale). No hair assets and no Shirt/Pants texture ids exist in the project; using Roblox catalogue clothing ids would need a Creator Store search, moderation review and could fail to load.
- **Palette (`src/shared/VenuePalette.luau`):** body colours for NPC clothing should be palette tokens (Coral, Magenta, Peach, Pink, Sun, Lime, Purple, Orange, Lilac, Pearl, Blush, Rosewood tones, Steel, Violet, Trim, Plum). Cyan is glow only (never a body); Gold is for tickets only. Skin tones are not in the palette (the six existing ones are realistic tones) and need a small documented skin set.

## 4. What stays fixed

- The six names, ids -101 to -106, habits, tells, signature emotes, Pixel Pete as `Config.FirstSteps.TutorialRegulars`; the tap-to-challenge flow and tournament seat filling (`RegularService.available/hold/place`).
- Sibling sessions run in parallel: `aura-rename-aura-score-p` (text: mog -> aura, a regular's displayed score) and `aura-arena` (arena empty outside tournaments, casual battles move to a private session, how a regular who starts a battle looks). Edit `RegularService.luau`, `Regulars.luau`, `Config.Regulars` only after `python scripts/agent-claims.py check npc-life <path>` is clean, and re-read before editing.
- New player-facing text says "aura" for battles.
