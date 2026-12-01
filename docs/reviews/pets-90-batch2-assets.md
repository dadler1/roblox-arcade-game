# Pets 90, batch 2 (Snack Bar): asset report

Date: 2026-11-30. Builder: t5b2. Pack: `docs/cards/pets-90.md` (R-0071).

Owner: `generate_mesh` made every mesh with Daniel's login, and Daniel's login uploaded every icon. The owner is Daniel (user). The place belongs to the group Aether Sim Studio. Live loading of these user-owned assets in the group place is not verified.

Column "Mesh asset id" is the published model package id from `generate_mesh`. The tool gave no package id for the new FryFinch mesh, so its row shows the mesh id. Column "loads in Studio play": yes means the server cloned the model and it followed the player in a Studio play session. After a 30 stud teleport, PretzelDoxie, SlushieYak, FizzFennec and SundaeSwan stood 4 to 5 studs away. Audit means only the Edit check ran. Column "loads in published server": not tested for all 15.

| Id | Rarity | Mesh asset id | Icon asset id | Owner | 4-view check | Loads in Studio play | Loads in published server |
|---|---|---|---|---|---|---|---|
| PretzelDoxie | Common | 116804466256666 | 112507038986228 | Daniel (user) | pass | yes | not tested |
| NachoArmadillo | Common | 139472767796487 | 138391969402545 | Daniel (user) | pass | audit | not tested |
| SodaHippo | Common | 137553043366182 | 74148893878525 | Daniel (user) | pass | audit | not tested |
| FryFinch | Common | 91827245203001 (mesh id) | 125974505600215 | Daniel (user) | pass | audit | not tested |
| CottonLamb | Common | 94872768267008 | 71407232087484 | Daniel (user) | pass | audit | not tested |
| WaffleWombat | Rare | 114376208421695 | 90871735797066 | Daniel (user) | pass | audit | not tested |
| ChurroChameleon | Rare | 122378320802772 | 92791496306137 | Daniel (user) | pass | audit | not tested |
| SlushieYak | Rare | 82231840381610 | 109098690234233 | Daniel (user) | pass | yes | not tested |
| TacoToucan | Rare | 136954831248595 | 123124173327963 | Daniel (user) | pass | audit | not tested |
| ShakeCow | Rare | 139979425818144 | 122114880361735 | Daniel (user) | pass | audit | not tested |
| PopcornPeacock | Epic | 79457441359061 | 74629848917159 | Daniel (user) | pass | audit | not tested |
| FizzFennec | Epic | 79294214877814 | 107459283972530 | Daniel (user) | pass | yes | not tested |
| PretzelPangolin | Epic | 121433666988155 | 91765784631904 | Daniel (user) | pass | audit | not tested |
| SundaeSwan | Legendary | 97160157989927 | 78722226659719 | Daniel (user) | pass | yes | not tested |
| CaramelCamel | Legendary | 112061704190218 | 111168198852335 | Daniel (user) | pass | audit | not tested |

## Notes

- View check: 4 views (front, back, left, three-quarter) of all 15. They ran in a Studio play session, because Edit-mode screen capture returns no 3D layer. No teeth, no angry brow, no gambling or brand look. Images: `reports/pets-90/batch-2/view-*.jpg` (git-ignored).
- Model audit (Edit): all 15 have PrimaryPart `Body`, `PetHover`, `PetStyle`, `PetTricks`, `Rarity`. The longest side is 1.8 to 2.5 studs. Rare pets have one small Neon `Trim` on the belly. PopcornPeacock, FizzFennec and SundaeSwan have one `Fx` emitter (4 particles a second). No light.
- Regenerated once: FryFinch. The first mesh was a paper cone with a small face and did not read as a bird. The second is a round finch with a fry tuft on a red tray. The rejected mesh (84195726234567) is not in the place.
- Quality flags for the PO: CaramelCamel is pale tan, not gold (as with the batch 1 Legendaries). The icon glow gives the gold read. NachoArmadillo is an orange ball with chip plates and reads as an armadillo only from the side. The Rare Neon trims sit as a bar on the belly and do not match the hero feature.
- Icons: 512 px PNG with the rarity glow, made with `scripts/studio/cosmetic-icons.py`, staged in a play session. Files are in `reports/pets-90/batch-2/` (git-ignored).
- Equip check: console showed no error from these pets (one old unrelated ContentId warning, `rbxassetid://203785492`).
