# Pets 90, batch 5 (Bold and Sporty): asset report

Date: 2026-12-01. Builder: t5b5. Pack: `docs/cards/pets-90.md` (R-0071).

Owner: `generate_mesh` made every mesh with Daniel's login, and Daniel's login uploaded every icon. The owner is Daniel (user). The place belongs to the group Aether Sim Studio. Live loading of these user-owned assets in the group place is not verified.

Column "Loads in Studio play": yes means the server cloned the model and it followed the player (3.9 to 4.6 studs away) in a Studio play session. Audit means only the Edit check ran. Column "loads in published server": not tested for all 15.

| Id | Rarity | Mesh asset id | Icon asset id | Owner | View check | Loads in Studio play | Loads in published server |
|---|---|---|---|---|---|---|---|
| HelmetBison | Common | 105752210566433 | 71564332559756 | Daniel (user) | pass | audit | not tested |
| GoggleEmu | Common | 100860814419608 (mesh id in model) | 120764802888455 | Daniel (user) | pass | audit | not tested |
| ScarfRam | Common | 136141233483311 | 80707899004327 | Daniel (user) | pass | audit | not tested |
| SkateIguana | Common | 76767043090016 | 92020347823440 | Daniel (user) | pass | audit | not tested |
| KickKiwi | Common | 70399162381899 | 93703793683454 | Daniel (user) | pass | yes | not tested |
| DashKangaroo | Rare | 124525811585172 | 106810862458597 | Daniel (user) | pass | audit | not tested |
| BoltCheetah | Rare | 114060344419479 | 129498864261421 | Daniel (user) | pass | audit | not tested |
| SurfDolphin | Rare | 119220393720690 | 101718778413992 | Daniel (user) | pass | audit | not tested |
| VisorOstrich | Rare | 123262496734315 | 73297243166379 | Daniel (user) | pass | yes | not tested |
| ThrusterTerrapin | Epic | 83123314363479 | 137782305274215 | Daniel (user) | pass | yes | not tested |
| SummitIbex | Epic | 111321445906308 | 114128858806688 | Daniel (user) | pass | audit | not tested |
| LeapSpringbok | Epic | 82008157601068 | 94654994350299 | Daniel (user) | pass | audit | not tested |
| VisorCondor | Epic | 106292937415477 | 130008930478337 | Daniel (user) | pass | audit | not tested |
| ChromeStallion | Legendary | 79023597556272 | 128455952571881 | Daniel (user) | flag: reads gold, not chrome (accepted) | audit | not tested |
| ChampionOx | Legendary | 112578079096078 | 126097299557966 | Daniel (user) | pass | yes | not tested |

## Notes

- View check: front and back views of all 15, a three-quarter wide shot, and left views of the Rare pets, the terrapin and the emu, in a Studio play session. No teeth, no angry brow, no weapon, no team colours.
- Regenerated before the commit: GoggleEmu twice (the first was a green box, the second a cream goose, the third is a lime emu with blue goggles). VisorOstrich once (the first was a purple egg). ThrusterTerrapin once (the first was pink with no thrusters). Old mesh ids: emu 88709510535686 and 85997286809829, ostrich 81008291349217, terrapin 103933155498743. The mesh asset ids in the table for the regenerated pets are the ids the generation reported or the model reads.
- Rare trim: each Rare has a ring of 18 slim Neon parts (`Trim`, `Trim2` and so on) placed by raycast on the mesh surface, half sunk in: a body collar low on the chest (kangaroo, cheetah, dolphin, ostrich).
- Legendary gold: ChampionOx is gold by texture and has a `GoldShell` (Transparency 0.55). ChromeStallion has a `GoldShell` (Transparency 0.35) and reads gold. Both have one gold `Fx` emitter. Epic pets have one violet `Fx` emitter. No light.
- All models: PrimaryPart `Body`, `PetHover`, `PetStyle`, `PetTricks`, `Rarity`.
- Icons: 512 px PNG with the rarity glow, made with `scripts/studio/cosmetic-icons.py` from a play session on a flat magenta wall with shadows off. Files are in `reports/pets-90/batch-5/` (git-ignored).
- Equip check: KickKiwi, VisorOstrich, ThrusterTerrapin and ChampionOx were granted and equipped one after another. Each showed in `Workspace.Pets` and followed at 3.9 to 4.6 studs. The console showed only the old ContentId warning (`rbxassetid://203785492`).
- Quality flags for the PO: GoggleEmu is thin and narrow. VisorOstrich has a rough grey texture. ChromeStallion is gold, not chrome.
