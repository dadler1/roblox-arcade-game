# Pets 90, batch 4 (Game Night): asset report

Date: 2026-12-01. Builder: t5b4. Pack: `docs/cards/pets-90.md` (R-0071).

Owner: `generate_mesh` made every mesh with Daniel's login, and Daniel's login uploaded every icon. The owner is Daniel (user). The place belongs to the group Aether Sim Studio. Live loading of these user-owned assets in the group place is not verified.

Column "Loads in Studio play": yes means the server cloned the model and it followed the player (3.9 to 4.5 studs away) in a Studio play session. Audit means only the Edit check ran. Column "loads in published server": not tested for all 15.

| Id | Rarity | Mesh asset id | Icon asset id | Owner | View check | Loads in Studio play | Loads in published server |
|---|---|---|---|---|---|---|---|
| CardMagpie | Common | 131267306282809 | 95531538476218 | Daniel (user) | pass | audit | not tested |
| DominoDalmatian | Common | 137133688515299 | 139034508081492 | Daniel (user) | pass | yes | not tested |
| SpinnerHare | Common | 138123417758693 | 97525696449888 | Daniel (user) | pass | audit | not tested |
| CheckerZebra | Common | 94784217253272 | 135538520599675 | Daniel (user) | pass | audit | not tested |
| MeepleFerret | Common | 138182341149463 | 118362292892324 | Daniel (user) | pass | audit | not tested |
| KnightPony | Rare | 84299041074037 | 80236710185945 | Daniel (user) | flag: small horn | audit | not tested |
| JigsawJaguar | Rare | 115744854569939 | 125147931285724 | Daniel (user) | pass | audit | not tested |
| TileTanuki | Rare | 96179646473449 | 108991895367785 | Daniel (user) | pass | audit | not tested |
| RiddleRaven | Rare | 107050641908665 | 71588663680526 | Daniel (user) | pass | audit | not tested |
| QuestQuokka | Rare | 112924261039200 | 77515156248013 | Daniel (user) | pass | yes | not tested |
| WizardWallaby | Epic | 134146810256526 | 126962120384272 | Daniel (user) | pass | yes | not tested |
| DiceDragonfly | Epic | 133826932096649 | 81939620844370 | Daniel (user) | pass | audit | not tested |
| StorybookStoat | Epic | 89700883248868 | 83162343630724 | Daniel (user) | pass | audit | not tested |
| CrownLion | Legendary | 99428487860791 | 127647438462302 | Daniel (user) | pass | audit | not tested |
| GildedDodo | Legendary | 78991677210465 | 127705819432126 | Daniel (user) | pass | yes | not tested |

## Notes

- View check: front, back and three-quarter views of all 15 in a Studio play session. The left view was not shot. No teeth, no angry brow, no gambling or brand look.
- Regenerated: KnightPony twice (the first two meshes had a unicorn horn; the third still has a small horn, so it reads partly as a unicorn: flag for the PO, the pool already has Starlight Unicorn). GildedDodo once (the first was a pale yellow chick). CrownLion once (the first texture loaded flat grey). Old mesh ids: KnightPony 108345174511916, GildedDodo 126390877941070, CrownLion 139221481372694.
- Rare trim: each Rare has a ring of 18 Neon parts (`Trim`, `Trim2` and so on) placed by raycast on the mesh surface, half sunk in (flush, none float): a neck collar (KnightPony, JigsawJaguar, QuestQuokka, RiddleRaven) or a halo under the leaf (TileTanuki). RiddleRaven has a collar, not the eye ring in the pack. The collar is chunky on the pony and the raven.
- Legendary gold: a texture ignores `MeshPart.Color`, so the gold is real parts. Both Legendaries have `GoldShell` (a Metal gold copy of the body mesh, scaled 1.03, Transparency 0.5 on CrownLion and 0.62 on GildedDodo) over the whole body, so neither reads pale peach. CrownLion also has 20 Metal gold beads round the mane (`GoldBead`) and a gold chest ball. GildedDodo has a gold chest ball (`GoldGlaze`). The beads and the ball sit on the surface. No base or plate.
- Epic and Legendary have one `Fx` emitter (4 particles a second, violet or gold). No light. All models: PrimaryPart `Body`, longest side 2.2 to 2.5 studs, `PetHover`, `PetStyle`, `PetTricks`, `Rarity`.
- Icons: 512 px PNG with the rarity glow, made with `scripts/studio/cosmetic-icons.py`. Staged in a play session on a flat SmoothPlastic magenta wall with shadows off. Each pet is scaled to fit width and height. Files and views are in `reports/pets-90/batch-4/` (git-ignored).
- Equip check: DominoDalmatian, QuestQuokka, WizardWallaby and GildedDodo were equipped one after another. Each showed in `Workspace.Pets` with its parts and followed at 3.9 to 4.5 studs. The console showed only the old unrelated ContentId warning (`rbxassetid://203785492`).
- Quality flags for the PO: KnightPony horn. CrownLion body under the shell is still pale in the 4 views, the gold comes from the shell and beads. The Neon collars on the pony and the raven are thick.
