# Plan: 150 cosmetics before launch

Daniel's goal (2026-11-01): 150 different cosmetics at launch. Today there are 47 (15 in the catalog, 32 candidates in `ServerStorage.CosmeticCandidates`, see `docs/cosmetics-batch-1.md`). This plan gets to 150 in waves of about 10, in the same rhythm as batches 1 to 3. It replaces the 40-item launch pool in `docs/design.md` once Daniel approves it.

## Status (2026-11-02): 150 reached

The count is **150 items: 15 in the catalog and 135 candidates** in `ServerStorage.CosmeticCandidates` (every one passes `CosmeticAssets.problems`). The 25 animations and emotes Daniel was going to make were replaced by 25 more meshes, so the final split differs from the targets below. The emote and animation briefs in `docs/cosmetics-batch-1.md` stay as optional extras.

| Kind | Catalog | Candidates | Total |
| --- | --- | --- | --- |
| Pet | 4 | 54 | 58 |
| Hat | 3 | 46 | 49 |
| Back item | 3 | 35 | 38 |
| Animation | 2 | 0 | 2 |
| Emote | 3 | 0 | 3 |
| **Total** | **15** | **135** | **150** |

Rarity: 60 Common, 45 Rare, 30 Epic, 15 Legendary (exactly the proposed split). 77 candidates carry a particle effect (every Rare, Epic and Legendary mesh item). Wave tables are in `docs/cosmetics-waves.md`. ArcadeColossus became ArcadeMascot (moderation), and four weak items were re-rolled on 2026-11-02 (SkateDeck, PoolFloatRing, SoftHalo, GoldenCape). Still open: CraneBot has no claw, and a few back items are small as modelled (the wear scale enlarges them).

The sections below are the original plan, kept for the reasoning.
## Registered (2026-11-02)

Daniel approved registering them. All 135 candidates are now entries in `src/shared/Catalog.luau` (wave 2 block, id, name, kind, rarity, model; two names shortened to fit 18 characters: Butterfly Clip, Astro Helmet) and their models are copied into `ReplicatedStorage.Assets.Cosmetics` in the place (the candidates also stay in `ServerStorage.CosmeticCandidates`). The ticket wheels now draw from 150 items: 60 Common, 45 Rare, 30 Epic, 15 Legendary, and `tests/lib/economy.luau` uses the same counts (a casual player reaches half the catalog in about 101 days with quests and the gift, 155 without). Nine candidates carry a perk of a switched-on kind: SprintPup, PulseWolf, VoltEagle (walk), KitFox, LanternPack, PlanetRingHat (friendFinder), PropellerCap, RocketPack, SparkFox (fastReveal). Checked in a Studio playtest: every Catalog model exists with the right class and `CosmeticAssets.problems` is empty for all 145 model items; hats, back items and a pet equip and show; a perk follows the worn item; 11 wheel spins ran.

Not done, and why it matters before this goes live:
- **Place file.** The models live in the place, not in git. Nothing is saved or published: Daniel must save the place.
- **Generated-mesh ownership (resolved 2026-11-02).** The meshes belong to Daniel's user (10596657806) and the place to the group (59372278), and they are not public (anonymous fetch returns 401). Daniel published a test version and a second account saw the models, so the group's experience loads them without a grant. `scripts/grant-asset-permissions.py` and `scripts/cosmetic-asset-ids.json` stay as a fix if that ever changes (for example after moving the place to another group); nothing needs granting now.
- **Icons (done 2026-11-02).** All 135 wave-2 items have a 512x512 transparent icon with a soft rarity glow, uploaded under Daniel's account and set as `icon` in `Catalog.luau`. Made from Studio screenshots of each model on a flat magenta backdrop (two items per shot) cut out with `scripts/studio/cosmetic-icons.py`; the steps are in that file's header. Checked in a Studio playtest on Prizes & odds. Particle effects don't show in the icons. Like the meshes, the images belong to Daniel's user; the Catalog icons for other players still rely on the same group-loading behaviour confirmed for the meshes.
- **Load time (done 2026-11-02).** The 145 models now live in `ServerStorage.Assets.Cosmetics` (moved from `ReplicatedStorage.Assets.Cosmetics`). Only the server clones them, so clients no longer download them; `CosmeticAssets` looks in ServerStorage first and still falls back to ReplicatedStorage for an older place. Checked in a Studio playtest: a pet, a hat and a back item equip and show, `DevCommands` reports no asset problems, and the client has no `Assets` folder. The duplicate `ServerStorage.CosmeticCandidates` folder (a second copy of the 135 wave-2 models) was deleted on 2026-11-02 after checking every model exists in `ServerStorage.Assets.Cosmetics` with the same class and part count; the raw generations and replaced versions are still in `ServerStorage.ArtDrafts.CosmeticBatch1Raw`.
- **Customize (done 2026-11-02).** A row of filter chips sits above the list: All, Pets, Hats, Backs, Moves, Emotes, the four rarities and Perks, each with how many you own out of how many exist ("Pets 34/58"); kind and rarity combine, tapping the active chip clears it, and the row scrolls sideways. Section headers carry the same count ("Pets · 34 of 58"). Logic is `CustomizeFilter` (pure, `customizefilter.spec`). Measured on phone landscape (750x381), phone portrait (401x778) and a tablet (1032x1375): chips 44 px tall, text 16 px. Not done: a collection screen that shows items you don't own yet (Customize lists owned items only).
- **Items that were not registered as perks:** every kind that waits for card B or an unbuilt feature (arcadeBonus, questSwap, outfitSlot, photoPlus, giftShield, djRequest, emoteSlot) stays untagged.

## Targets

| Kind | Have | Target | To make | Made by |
| --- | --- | --- | --- | --- |
| Pet | 29 | 50 | 21 | Claude (`generate_mesh`) |
| Hat | 7 | 40 | 33 | Claude |
| Back item | 6 | 30 | 24 | Claude |
| Animation (idle, walk, sit) | 2 | 10 | 8 | Daniel (must be published to the group) |
| Emote | 3 | 20 | 17 | Daniel (same) |
| **Total** | **47** | **150** | **103** | 78 by Claude, 25 by Daniel |

| Rarity | Have | Target (40/30/20/10 percent) | To make |
| --- | --- | --- | --- |
| Common | 20 | 60 | 40 (mesh 32, anim/emote 8) |
| Rare | 14 | 45 | 31 (mesh 25, anim/emote 6) |
| Epic | 9 | 30 | 21 (mesh 15, anim/emote 6) |
| Legendary | 4 | 15 | 11 (mesh 6, anim/emote 5) |

Claude can make 78 of the 103: meshes only. The 25 animations and emotes cannot be made by Claude (they need the Animation Editor and must be published by Daniel to the group), so for those Claude writes briefs, as in batch 1.

## How each wave works
1. Pick about 10 items from the tables below (a mix of kinds, 2 or 3 themes per wave).
2. `generate_mesh` 3 at a time (5 at once hits "Too Many Requests"), prompts with the colours in them (retexturing fails), at the rarity's triangle budget (Common 800, Rare 1,500, Epic 2,500, Legendary 4,000).
3. Build to the asset contract, check with `CosmeticAssets.problems`, look at each on an avatar and re-roll the ones that do not read. Pets get `PetStyle`, `PetHover` and `PetTricks` attributes.
4. Append the wave to the batch doc (prompt, asset ids, screenshot description, Catalog entry) and commit.
Roughly 10 items take 25 to 30 minutes of generation and checking. All 78 is about 8 waves.

## Rules every item follows
- Original: no real brands, characters, franchises or meme characters; no team names, flags or logos; no letters or numbers on meshes.
- Names 18 characters or fewer, ids PascalCase and unique, never renamed after release.
- A Mild look: nothing creepy, scary, violent, sharp or armed (`docs/trends.md`, "Cosmetics and pets").
- No theme gets more than about a quarter of a kind. A wide mix of styles: cute and plush, bold and sporty, techy, silly, cosy, cafe and arcade.
- Hats must sit on a default head and scale with the wearer (`WearScale`). Back items are 1.5 to 2.5 studs. Pets are 1.5 to 2.5 studs.
- Never call a cosmetic by gendered words in player-facing text.
- Free to earn: every item can drop from the ticket wheels; nothing here is sold for Robux.

## Items to make (78 meshes)

### Hats (33)
| Rarity | Items (id, idea) |
| --- | --- |
| Common (14) | ChefToque (tall white chef's hat), PropellerCap (cap with a spinning propeller), BucketHat, PaperBoatHat (folded paper boat), PizzaSliceHat, BunnyEarHeadband (soft bunny ears), SnowBeanie (Snow Day pom-pom beanie), SunVisor, ButterflyHairClip (a pastel butterfly clip), GoggleCap (cap with pushed-up goggles), PartyConeHat, PancakeStackHat (pancakes with syrup), BearEarHeadband (soft bear ears), PixelHeadband (pixel-art band) |
| Rare (10) | PainterBeret, RacingHelmet (no logos), AstroBubbleHelmet (clear dome), CaptainHat (sailor's captain hat), SoftHalo (a glowing halo ring), BuilderHardHat, CatEarHeadset (headphones with cat ears), DinoHood (green hood with plates), IceCreamConeHat, DaisyCrown (a flower crown) |
| Epic (6) | RocketHelmet (a rocket on the head), JesterHat (arcade jester, purple), PixelCrown (a crown of pixel blocks), StormCloudHat (a cloud with sparkles), PlanetRingHat (a small planet with a ring), AuroraHood (a hood with a soft aurora pattern) |
| Legendary (3) | TicketCrown (a crown of gold prize tickets; no slots or jackpots), GalaxyTopHat (a top hat full of stars), MiniCabinetHat (a tiny gold arcade cabinet on the head) |

### Back items (24)
| Rarity | Items |
| --- | --- |
| Common (11) | PixelBackpack, SkateDeck (a skateboard on the back), PlushBackpack (a soft plush bag), PoolFloatRing (an inflatable ring), PicnicBasket, Boombox (a retro radio, no brands), RoundBookbag, BlanketCape (a cosy blanket cape), GiantCoffeeCup, GiantPretzel, TokenSack (a sack of arcade tokens) |
| Rare (8) | RocketPack (a rocket booster), ButterflyWings, CozyTurtleShell, RetroCassette (a giant cassette), BalloonBunch (a bunch of balloons), StarryCape, RetroCameraPack (a chunky retro camera, no brand), PinballPack (a pinball table) |
| Epic (4) | CrystalWings, PanelWings (cyan and purple, rounded panels, no blades), JellyfishFloat (a floating jellyfish dome), ClockworkPack (gears and a key) |
| Legendary (1) | GoldenCape (a gold hero cape with a star clasp, not a champion item) |

### Pets (21)
| Rarity | Items |
| --- | --- |
| Common (7) | BathDuck, HamsterBall, BobaFrog, MiniPenguin, EggChick (a chick in a cracked egg), SnackPanda, TabbyCat |
| Rare (7) | GentleRhino, OrcaPal, TigerCub, SpaceCorgi (a corgi in a bubble helmet), Axolotl, StegoBuddy (a plant-eating dinosaur), Capybara |
| Epic (5) | CraneBot (a claw-machine crane robot), LavaLampSlime, DiscoOwl (a disco-ball owl), LanternKoi (a koi carrying a lantern), PixelOtter (a pixel-art otter) |
| Legendary (2) | GoldenElephant (a gentle gold elephant), CosmicStag (a gentle star-antlered stag) |

### Animations and emotes (25, made by Daniel; Claude writes the briefs)
Emotes 17 (Common 6, Rare 4, Epic 4, Legendary 3) and animations 8 (Common 2, Rare 2, Epic 2, Legendary 2). They skin the mog move slots (`Aura`, `Disrespect`, `Goofy`) and the idle, walk and sit slots. Briefs come after the meshes.

## Particle effects (added 2026-11-01 at Daniel's request)
Rule from the `cosmetic-catalog` skill and `CosmeticAssets`: at most one `ParticleEmitter` per item and no lights, so a full server of 24 players with a pet, a hat and a back item each stays smooth on phones. Proposed split by rarity:

| Rarity | Effect | Rate | Items with it |
| --- | --- | --- | --- |
| Common | none | 0 | 0 |
| Rare | a gentle theme sparkle on about a third of them (bubbles, snow, notes, stars) | at most 3 per second | about 15 |
| Epic | a subtle emitter on every item | at most 5 per second | 30 (9 existing, 21 new) |
| Legendary | an aura or trail on every item | at most 10 per second | 15 |

About 60 of the 150 items would have one. Each emitter's colour and sprite follow the item (snow on the Snow Beanie, bubbles on the Orca, pixel squares on the Glitch Cat). The emitters are added in Studio on top of the generated meshes (the generator cannot make particles), using Roblox's built-in particle textures, so nothing new is uploaded. Two additions to the checks: `CosmeticAssets.problems` will also reject an emitter whose rate is above its rarity's cap, and the existing candidates (Scoopus, Cabinet Bot, Star Bunny, Mech Raptor, Volt Eagle, Neon Wizard Hat, Prize Bear, Trophy Titan and the others of Epic and Legendary rarity) get theirs in the first wave.

## Perks: cosmetics with a use (added 2026-11-01 at Daniel's request)
**This reverses a rule.** `docs/design.md` and the `cosmetic-catalog` skill say cosmetics are cosmetic only and never affect a game. Daniel wants some of them to do something so that the loop is more interesting. It is a design card of its own (`game-designer`, then `economy-analyst`, then a code review at Risk high because it touches payouts and movement), not something to add inside the mesh waves. The proposal below sets the guardrails.

**Guardrails (proposed; they follow the `player-motivation` skill, `docs/trends.md` and the Roblox paid-random rules)**
- **Never in a skill contest.** A perk is switched off in mogs, tournaments, duels, ranked or leaderboard runs, and in every game against another human. The mog stays a pure skill duel.
- **Small and capped.** A perk is a few percent, not a doubling. One perk per slot (pet, hat, back), a global cap on the total, and every ticket-affecting perk is inside the existing daily caps (`Config.Payouts`, `DiminishingReturns`).
- **Free to earn only.** They drop from the ticket wheels. Nothing with a perk is sold for Robux, and no perk is only in a paid product.
- **Not a must-have.** A Common must be as good for fun as a Legendary; the better rarities get more variety of perk and more theme, not strictly more power.
- **Shown plainly.** The tile and the reveal say what it does ("Hub: walk 8 percent faster"), no hidden effects.
- **Server-authoritative.** Perks are computed in a pure module (`PerkRules`, Lune-tested) and applied by the server; a client cannot claim one.

**Where a perk can be useful without touching fairness (menu for Daniel):**
1. **Hub movement:** a little more walk speed, a higher jump, a short glide or double jump, only outside games (back items: wings, jetpack; pets: Hover Racer, Sprint Pup).
2. **Small ticket nudges inside the caps:** the snack bar costs 5 percent fewer tickets (Chef Toque), the daily gift pays one extra ticket (Token Sack), a quest board bonus.
3. **Solo arcade helpers that do not change the score:** a pet that shows where the next token will drop for a second, a longer pickup radius in the solo collecting games (Snake, Snack Drop, Run Escape), within the daily ticket caps.
4. **Exploration and collecting:** a pet that sniffs out hidden things in the venue (needs hidden collectibles, a venue task), a hat that unlocks a secret room's door animation.
5. **Pet bond:** a pet that earns small cosmetic upgrades (a new idle trick, a trail colour) the more it is equipped, with no power effect.
6. **Social perks:** a Boombox that plays a short jingle and makes nearby players do a free dance emote, a pet that cheers when a friend wins.

About 20 to 30 of the 150 items would carry one, mostly Rare and above, spread over pets, hats and back items. Items without a perk stay purely cosmetic.

**What it costs in work:** a `perk` field on `Catalog.Item`, `PerkRules` and a spec, applying and removing perks in `CosmeticService`, the places that read them (movement, snack prices, the daily gift, solo-game pickup), perk text in the tile and the reveal (`ui-designer`), economy simulator cases and a re-run of `economy-analyst`, and `code-reviewer` on Opus because it touches payouts.

## Things that change at 150 (flags for Daniel)
1. **Economy.** The wheels pick a rarity and then an item uniformly within it, so 150 items spread the same odds over many more items. A player who spins 20 times will rarely see a duplicate, and completing a rarity gets very unlikely. That can feel great (always something new) or hollow (nothing to chase). `economy-analyst` has to re-run on the 150 pool, and the duplicate refunds, a "collection" shelf with a count (`Pets n/N`) and the wheel odds need a look. The rarity split above (60/45/30/15) is my proposal.
2. **Asset ownership.** Every generated mesh is owned by Daniel's user, not the group. The private-publish test must pass before any of the 78 (and the 32 candidates) go live. If it fails, all of them need re-uploading under the group.
3. **Load time.** The catalog models live in `ReplicatedStorage.Assets.Cosmetics`, which every player downloads on join. 120 models at up to 4,000 triangles plus textures is a lot to load for items most players never see. Before launch, move the models to `ServerStorage` (the server attaches them, and clients get them through replication when equipped); Customize and the reveal use icons, not models. I will do this when the catalog is registered.
4. **Icons.** 150 items need 150 icons (512 x 512, three-quarter view, rarity glow) for the wheel reveal and Customize tiles. A Studio capture script can make them in bulk; they are uploaded under Daniel's account, like the meshes.
5. **Customize screen.** 150 tiles need scrolling, filters by kind and a count. The `ui-designer` and `ui-reviewer` should see it before launch.
6. **Trend and policy.** The `market-researcher` run (2026-11-01) said one mythic creature per pool, four rarity tiers, no merge, no mutation, no trading, no "limited" labels and season-first supply. This plan keeps all of that. The researcher should check this plan's theme mix before the first wave.

## Audience research (added 2026-11-01 by market-researcher; the item tables above are unchanged)
Full evidence, ratings and caveats are in `docs/trends.md` ("Trends" rows dated 2026-11-01 and the "Cosmetics and pets" block). Short version:

- **How strong the evidence is.** No source I could reach measures what 9 to 15 year olds wear, collect or share, by age band. Roblox's own survey covers US Gen Z aged 13 to 28 (H as a Roblox publication, company-commissioned). Item-level data (favourites lists, vendor blogs) is L. Treat every rank below as a hypothesis to read against equip rates, which is why the first build should log `equip` events by item id and kind (no age or gender).
- **Demand ranking (confidence in brackets):** 1 emotes and dances (medium for 13+, none for under 13); 2 headwear such as ears, headbands, crowns and beanies (low-medium); 3 soft or cute-core items such as plush backpacks and bows (low); 4 pets as a collection (low-medium); 5 wings and capes (low); 6 sparkle or retro-Y2K style (low); 7 winter headwear (low, fits Season 1); 8 arcade, pixel, cafe and snack items (pillar fit, no demand data); 9 aura and trail effects (low); 10 techy, sporty, robot and space (test only).
- **Swaps proposed (15, same rarity each).** Hats: BurgerBunHat to BunnyEarHeadband, MarshmallowBeanie to BearEarHeadband, NewsboyCap to ButterflyHairClip, AviatorCap to DaisyCrown, CozyKnightHelm to SoftHalo, SunburstCrown to MiniCabinetHat. Back items: MiniSurfboard to PlushBackpack, UmbrellaBack to BlanketCape, PizzaBoxPack to PoolFloatRing, BeeWings to BalloonBunch, MiniPlanet to RetroCameraPack, CloudWings to JellyfishFloat. Pets: GlitchCat to PixelOtter, CometFox to LanternKoi, EmberPhoenix to GoldenElephant. Reasons are near-duplicate silhouettes, a Mild or echo risk, or one theme leaning too hard; they are not demand findings. Daniel decides; nothing above is changed until he does.
- **Build first (Tier A).** Hats: CatEarHeadset, BunnyEarHeadband, BearEarHeadband, ButterflyHairClip, PixelCrown, TicketCrown, DaisyCrown, SoftHalo, BucketHat, SnowBeanie (for Season 1). Back: PlushBackpack, PixelBackpack, ButterflyWings, CrystalWings, StarryCape, GoldenCape, BlanketCape, RocketPack. Pets: TabbyCat, MiniPenguin, Axolotl, Capybara, SnackPanda, BobaFrog, TigerCub, OrcaPal, DiscoOwl, LanternKoi, CosmicStag. Tier B and C lists are in `docs/trends.md`.
- **Particles.** Go as a test, not a promise of appeal: no data shows effects raise equip rate. Worst case 24 players with three Legendary effects is about 1,440 live particles (my arithmetic), so add distance culling and an Effects setting. Icons for effect items must be 3D captures, because particles do not render in ViewportFrames (L).
- **Perks.** Common where cosmetics are progression; no data on how 9 to 15s or parents feel about a small perk. Start with perks that do not touch tickets (hub movement, social), hold ticket perks until the economy worst case passes, and never touch wheel odds (a probability modifier under the paid-random page, H). A wheel item is still a paid random item because tickets can be bought with Robux, so the restricted-user path needs a free route to the perk items.

## Decisions log
- 2026-11-01, market-researcher audience run: 15 swaps accepted (shown above) to remove duplicate silhouettes, Mild or echo risks and over-weighted themes. Renames: RubberDucky became BathDuck, MechWings became PanelWings. Conditions on kept items (no numbers or team colours, no armour or blades, no money-bag look, no jackpot text, etc.) are in `docs/trends.md`.
- Build order: Tier A first (the researcher's list of hats, back items and pets with the best odds of being liked), then the rest. A wave is at most 3 of 10 on one theme.
- Perks: start with hub movement and social perks, which do not touch tickets. The daily-gift ticket and snack-discount perks wait until the economy worst case passes `economy-analyst`. Perks never touch wheel odds, luck or pity. Restricted accounts must have a free route to perk items.
- Particles: a test, not a proven lever. Open follow-ups: distance culling and an Effects setting for the many-emitters case; icons are captured in 3D because particles do not render in ViewportFrames; log equip events by id and kind (no age or gender) from the first build so effects and perks can be judged by equip rate.
