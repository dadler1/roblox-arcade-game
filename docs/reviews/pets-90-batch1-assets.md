# Pets 90, batch 1 (Arcade Floor): asset report

Date: 2026-11-30. Builder: t5. Pack: `docs/cards/pets-90.md` (R-0071).

Owner: `generate_mesh` made every mesh with Daniel's login, and Daniel's login uploaded every icon. The owner is Daniel (user). The place belongs to the group Aether Sim Studio. Live loading of these user-owned assets in the group place is not verified.

Column "loads in Studio play": yes means the server cloned the model and it followed the player in a Studio play session. Audit means only the Edit check ran. Column "loads in published server": not tested for all 15 (Daniel publishes. The gate in the pack, step 7, is open).

| Id | Rarity | Mesh asset id | Icon asset id | Owner | 4-view check | Loads in Studio play | Loads in published server |
|---|---|---|---|---|---|---|---|
| JoystickNewt | Common | 91950317377470 | 94539827090866 | Daniel (user) | pass | yes | not tested |
| TokenGecko | Common | 92598053915879 | 104692851585605 | Daniel (user) | pass | audit | not tested |
| PixelPig | Common | 110586592876060 | 110476682401448 | Daniel (user) | pass | audit | not tested |
| ScoreSeal | Common | 70376061885307 | 86368096834569 | Daniel (user) | pass | audit | not tested |
| ButtonBeetle | Common | 76185519365891 | 122448557794079 | Daniel (user) | pass | audit | not tested |
| TicketTapir | Rare | 85488234359188 | 118848892954735 | Daniel (user) | pass | yes | not tested |
| PrizePug | Rare | 118060126090485 | 137603174028222 | Daniel (user) | pass | audit | not tested |
| BumperPuffin | Rare | 81785766201911 | 123374782139358 | Daniel (user) | pass | audit | not tested |
| RhythmRaccoon | Rare | 116706912050753 | 89243063949519 | Daniel (user) | pass | audit | not tested |
| QuarterLlama | Rare | 97523748890777 | 79774287714932 | Daniel (user) | pass | audit | not tested |
| JoystickOctopus | Epic | 119616290953206 | 82519034541759 | Daniel (user) | pass | audit | not tested |
| MarqueeManta | Epic | 79790081877065 | 80703032285209 | Daniel (user) | pass | audit | not tested |
| CartSalamander | Epic | 79152054251069 | 125149765290516 | Daniel (user) | pass | yes | not tested |
| GildedClawMoose | Legendary | 132581388990408 | 82369309988860 | Daniel (user) | pass | yes | not tested |
| HighscoreGiraffe | Legendary | 87347091698255 | 133793442340841 | Daniel (user) | pass | audit | not tested |

## Notes

- Model audit (Edit): all 15 pets pass. Each has a PrimaryPart `Body`, `PetHover`, `PetStyle` and `PetTricks`. The longest side is 1.5 to 2.5 studs. Each has at most one ParticleEmitter and no light.
- Emitters (4 particles a second): CartSalamander and GildedClawMoose only. Rare pets have one small Neon trim part (`Trim`) placed on the front surface by raycast.
- Equip check: four pets followed the player after a 30 stud teleport (distance about 4 studs) and moved while idle. They are JoystickNewt (Common), TicketTapir (Rare), CartSalamander (Epic) and GildedClawMoose (Legendary). The console showed no error from these pets.
- Regenerated once: MarqueeManta, GildedClawMoose and HighscoreGiraffe. The first manta had teeth-like bulbs at its mouth. The first moose and giraffe were cream, not gold. The rejected first meshes are not in the place.
- Quality flags for the PO: the two Legendaries are tan and amber, not gold. A `Color` tint on a textured MeshPart has almost no effect. The moose antlers are plain antlers, not crane claws. ButtonBeetle reads as a dark red beetle with a big red belly shell, not clearly a button. The icon glow gives the gold read.
- Icons: 512 px PNG with the rarity glow, made with `scripts/studio/cosmetic-icons.py`. Files and a contact sheet are in `reports/pets-90/batch-1/` (git-ignored).
- Facing: a `generate_mesh` MeshPart set to identity orientation faces -Z, so `Body` is the MeshPart itself with `CFrame` identity, as in the older pets.
