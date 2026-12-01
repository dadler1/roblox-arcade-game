# Pets 90, batch 3 (Cafe Corner): asset report

Date: 2026-12-01. Builder: t5b3. Pack: `docs/cards/pets-90.md` (R-0071).

Owner: `generate_mesh` made every mesh with Daniel's login, and Daniel's login uploaded every icon. The owner is Daniel (user). The place belongs to the group Aether Sim Studio. Live loading of these user-owned assets in the group place is not verified.

Column "Mesh asset id" is the published asset id from `generate_mesh`. Column "Loads in Studio play": yes means the server cloned the model and it followed the player in a Studio play session (3.9 to 4.5 studs away). Audit means only the Edit check ran. Column "loads in published server": not tested for all 15.

| Id | Rarity | Mesh asset id | Icon asset id | Owner | 4-view check | Loads in Studio play | Loads in published server |
|---|---|---|---|---|---|---|---|
| BiscuitBeagle | Common | 111426246227115 | 119969620378999 | Daniel (user) | pass | yes | not tested |
| MuffinMole | Common | 83470648090045 | 103884224700252 | Daniel (user) | pass | audit | not tested |
| CocoaGoat | Common | 132643441059558 | 139510737489077 | Daniel (user) | pass | audit | not tested |
| HoneyHamster | Common | 76075124378901 | 124369156676572 | Daniel (user) | pass | audit | not tested |
| ChaiChinchilla | Common | 95956831794412 | 83682730854121 | Daniel (user) | pass | audit | not tested |
| BaristaBadger | Rare | 134101712083417 | 95256298977166 | Daniel (user) | pass | yes | not tested |
| MatchaDormouse | Rare | 107283945504324 | 123383631368932 | Daniel (user) | pass | audit | not tested |
| PastryParrot | Rare | 106650841828559 | 106487170157730 | Daniel (user) | pass | audit | not tested |
| KettleKoala | Rare | 104026493462519 | 95271213022482 | Daniel (user) | pass | audit | not tested |
| FoamManatee | Rare | 109172536552355 | 96277213279038 | Daniel (user) | pass | audit | not tested |
| ChandelierMoth | Epic | 129971678034878 | 114382644610179 | Daniel (user) | pass | yes | not tested |
| TeapotSeahorse | Epic | 109922905619415 | 84981049499161 | Daniel (user) | pass | audit | not tested |
| LatteArtLynx | Epic | 124574645105937 | 105752142995353 | Daniel (user) | pass | audit | not tested |
| BruleeTortoise | Legendary | 112765414494608 | 124332523270825 | Daniel (user) | pass | yes | not tested |
| GildedHeron | Legendary | 98503149490263 | 73889691153205 | Daniel (user) | pass | audit | not tested |

## Notes

- View check: 4 views (front, back, left, three-quarter) of all 15 in a Studio play session (Edit-mode capture has no 3D layer). No teeth, no angry brow, no gambling or brand look. No mesh was regenerated. Images: `reports/pets-90/batch-3/view-*.jpg` (git-ignored).
- Model audit (Edit): all 15 have PrimaryPart `Body`, `PetHover`, `PetStyle`, `PetTricks`, `Rarity`. The longest side is 2.0 to 2.4 studs. ChandelierMoth and BruleeTortoise have one `Fx` emitter (4 particles a second). No light, no collidable part.
- Rare Neon trim: each Rare has a ring of 18 small Neon parts (`Trim`, `Trim2` and so on) as the hero feature: a collar (BaristaBadger, PastryParrot), a halo under the cap (MatchaDormouse) or round the kettle hat (KettleKoala), a necklace arc (FoamManatee). This is more parts than the pack's "one small Neon part", by design: the earlier belly bar did not read as a hero.
- Legendary gold: a texture ignores `MeshPart.Color`, so the gold is real parts. BruleeTortoise has a Metal gold glass crust (`Trim`, Transparency 0.15) on the shell. GildedHeron has a Metal gold rim ring and a gold glaze ball over the cup (`Trim` ring, `TrimGlaze`). Both read saturated gold in the icon and in the 4 views. Neither stands on a base or plate.
- Icons: 512 px PNG with the rarity glow, made with `scripts/studio/cosmetic-icons.py` and a pink-fringe clean-up (not for PastryParrot, whose head is pink). The backdrop was a flat SmoothPlastic magenta wall with no shadows and no bloom (a Neon wall left a pink fringe). Staged in a play session. Files are in `reports/pets-90/batch-3/` (git-ignored).
- Equip check: BiscuitBeagle, BaristaBadger, ChandelierMoth and BruleeTortoise were equipped one after another. Each showed in `Workspace.Pets` with its mesh and followed at 3.9 to 4.5 studs. The console showed no error from these pets (the old unrelated ContentId warning `rbxassetid://203785492` only).
- Quality flags for the PO: PastryParrot's collar is small beside the wings. GildedHeron's body under the glaze is pale peach. The gold rim ring floats just above the cup rim.
