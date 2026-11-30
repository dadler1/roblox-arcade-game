# Launch digest: Aura Arcade, 2026-11-30 (C7)

Aura Arcade is ready for a private publish. Claude finished the launch list C1 to C7 and the two core changes R-0066 and R-0067. Claude saved the place in Studio as version 728. Nobody pushed or published.

## Built (on `main`, not pushed)

| Item | Commit | Result |
| --- | --- | --- |
| C1 lobby name sign (card 424) | `85a1dd4` | The "Aura Arcade" sign hangs inside the arch, under the ceiling. |
| C2 shop audit | `aa4ca37` | The shop is safe to open. 0 Blocker, 0 Major, 3 Minor (`docs/reviews/launch-shop-audit.md`). |
| C3 report log (G21) | `a211ca5` | Player reports go to the DataStore `PlayerReports`, one key for each UTC day. |
| C4 bumper cars off | `89a28dc` | `Config.BumperCars.Enabled = false`. The Sky door shows a solid panel. |
| R-0066 aura battles hidden | `204f5f1`, `e6a0e9f` | `Config.AuraBattles.Live = false`. No arena door, no challenge, no battle NPC prompt, no tournament, no battle goal. The server refuses each battle request. The code stays. |
| R-0067 pets give aura | `d2ce9f6`, `845dbd6` | The worn pet gives 0.4 to 0.7 aura each 30 s by rarity. Each other owned pet adds 0.01, at most 0.1. Every player gets the free starter pet DicePup. The HUD shows the aura score in a cyan pill. Lower title ladder. Daily maximum 100 aura. The Opus review found 0 Blocker and 0 Major. |
| F1 first hint | `6a1e193` | The smoke run found that the starter pet hid the first-session hint. The fix ignores starter items. |
| C5 smoke rehearsal | `bc1a2b6`, `41df2c8` | All rows pass after the F1 fix. The battle and tournament stretches show "skipped (R-0066)". The client console is clean. |
| C6 backup and save | `bc1a2b6` | Backup `backups/venue-2026-11-30-134120.json`, 8193 instances. The live hash and the restored hash are both 944342200. `save_place` saved version 728. |

Full smoke report: `docs/reviews/launch-smoke-2026-11-30.md`.

## Off for launch

- Aura battles, tournaments and battle NPC prompts (`Config.AuraBattles.Live`).
- Bumper cars (`Config.BumperCars.Enabled`).
- Perks (`PerksLive`), the hall of fame row, telemetry, the season wheel content.
- The image gate G2 and G3 and the verifier for R-0057 to R-0067. These come after launch.

## Not checked

- Studio 3D captures were blank in this run. Thus C1 and C4 passed by geometry and state checks, with no new picture. An earlier capture of the sign is `reports/2026-11-30/launch-fixes/c1-lobby-sign-750x381.jpg`.
- Nobody tapped Hide aura with a real tap. The check used a script.
- A raycast from 120 angles found no open way into the arena. A gap far from the arena mouth can still exist.

## Your steps (Trello cards 449 to 453)

1. Fill in the Maturity questionnaire in Creator Hub. Use the answers in `docs/launch-checklist.md` section 1a (D1).
2. Set the store page: the name "Aura Arcade", the description, the icon and the thumbnails from `docs/cards/store-page.md` (D2).
3. Set Max Players to 12 (D3).
4. Open the saved place (version 728). Publish it as private (D4).
5. Test with a second account for 30 minutes: one board game, one wheel spin, one Small ticket pack purchase (D5). Aura battles are off, so skip the battle part of D5.
6. Write each problem in chat. Claude sorts each one: first 5 minutes or later.

## Open items (Backlog cards)

- Shop audit: 3 Minor (lost lock between grant and save, no rate limit on `GetShop`, 50 receipt ids kept).
- Report log review: 4 Minor (`docs/reviews/launch-report-log-code.md`).
- R-0066 review: 2 Minor (`docs/reviews/hide-aura-battles-code.md`).
- R-0067 review: 6 Minor and 2 Nit (`docs/reviews/pet-aura-code.md`). Two examples: the pet text "Adds a little" after 10 pets, and no `minutesToCap` telemetry.
