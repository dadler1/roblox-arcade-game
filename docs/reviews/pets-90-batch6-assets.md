# Pets 90, batch 6 (Sky, Space and Snow): asset report

Date: 2026-12-01. Builder: t5b6. Pack: `docs/cards/pets-90.md` (R-0071).

Owner: `generate_mesh` made every mesh with Daniel's login, and Daniel's login uploaded every icon. The owner is Daniel (user). The place belongs to the group Aether Sim Studio. Live loading of these user-owned assets in the group place is not verified.

Column "Loads in Studio play": yes means the server cloned the model and it followed the player in a Studio play session. Audit means only the Edit and view checks ran. Column "loads in published server": not tested for all 15. The mesh id is the `MeshId` in the model (the generator also reports a published asset id, listed in `reports/pets-90/batch-6/progress.md`).

| Id | Rarity | Mesh asset id | Icon asset id | Owner | View check | Loads in Studio play | Loads in published server |
|---|---|---|---|---|---|---|---|
| SnowGoose | Common | 93337581513405 | 107716184538676 | Daniel (user) | pass | yes (3.9 to 4.8 studs) | not tested |
| MittenMarmot | Common | 93336240899921 | 89263406728517 | Daniel (user) | pass | audit | not tested |
| SatelliteSheep | Common | 76017231502150 | 134910895625926 | Daniel (user) | pass | audit | not tested |
| KitePigeon | Common | 84229595258655 | 130275204225006 | Daniel (user) | pass | audit | not tested |
| OrbitQuail | Common | 117969135921267 | 126750647536805 | Daniel (user) | pass | audit | not tested |
| AuroraNarwhal | Rare | 117415971757265 | 83855084013241 | Daniel (user) | pass | yes (3.9 to 4.8 studs) | not tested |
| CometPika | Rare | 116362694799737 | 117154335414718 | Daniel (user) | pass | audit | not tested |
| SnowYeti | Rare | 78587339044041 | 86035112733092 | Daniel (user) | pass | audit | not tested |
| LunarLoris | Rare | 107235028319510 | 125867243532716 | Daniel (user) | pass | audit | not tested |
| SnowglobeLemming | Epic | 104762743067166 | 107018513617248 | Daniel (user) | pass | yes (3.9 to 4.8 studs) | not tested |
| PlanetPlatypus | Epic | 89789003563683 | 137646041780396 | Daniel (user) | pass | audit | not tested |
| AuroraCaribou | Epic | 104084313943490 | 107707912478949 | Daniel (user) | pass | audit | not tested |
| WindmillStork | Epic | 114805601240236 | 110949194510560 | Daniel (user) | pass | audit | not tested |
| EclipsePanther | Legendary | 104903498977896 | 124530550966974 | Daniel (user) | flag: dark cat, tan-gold ring (accepted) | audit | not tested |
| GoldenCometHare | Legendary | 132989815962349 | 122567319127013 | Daniel (user) | pass (gold by GoldShell) | yes (3.9 to 4.8 studs) | not tested |

## Notes

- View check: front views of all 15, back views of all 15, and the icon three-quarter shots, in a Studio play session. No teeth, no angry brow, no weapon, no brand look.
- Regenerated before the commit: LunarLoris once (the first had no helmet), SnowglobeLemming once (the first had an opaque dome that hid the lemming). AuroraCaribou and EclipsePanther first failed moderation. I reworded them (reindeer, midnight cat).
- Rare trim: each Rare has a body collar of 18 slim Neon parts (`Trim`, `Trim2` and so on). A raycast placed them on the mesh surface, half sunk in.
- Legendary: GoldenCometHare has a `GoldShell` (Transparency 0.4) and reads gold. EclipsePanther has no shell. Both have one gold `Fx` emitter (4 particles a second). Epic pets have one violet `Fx` emitter. No light.
- All models: PrimaryPart `Body`, `PetHover`, `PetStyle`, `PetTricks`, `Rarity`.
- Icons: 512 px PNG with the rarity glow, made with `scripts/studio/cosmetic-icons.py` from a play session on a flat magenta wall with shadows off. Files are in `reports/pets-90/batch-6/` (git-ignored).
- Quality flags for the PO: EclipsePanther is a dark cat with a tan ring, not saturated gold. WindmillStork reads as a duck and its pinwheels do not turn. SnowglobeLemming is a boxy astronaut, not a dome. SatelliteSheep antennae are small.
- Equip check: SnowGoose, AuroraNarwhal, SnowglobeLemming and GoldenCometHare : I granted and equipped them one after another. Each showed in `Workspace.Pets` with the right mesh and followed at 3.9 to 4.8 studs. `DevCommands cosmetics` reported no problems for every catalog model. The console showed only the old ContentId warning (`rbxassetid://203785492`).
