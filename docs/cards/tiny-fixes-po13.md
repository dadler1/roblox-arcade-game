# Card pack: four tiny fixes from the audit-wave Studio close-out
Slug: tiny-fixes-po13 · Trends brief: n/a (tiny fix) · Date: 2026-12-02
Requirements: R-0080, R-0083, R-0084
Lane: Fix (tiny-fix lane, `docs/workflow.md`) · Risk: normal (no DataService, ShopService or payout change)

Source: the audit-wave Studio close-out (`reports/2026-12-02-audit-wave/closeout-studio.md`, local) and Trello cards 479, 496, 497, 498. One commit per card. Studio checks go to the verifier wave (card 495).

## Requirements covered

| Ticket | Card | Id | Check |
|---|---|---|---|
| tiny-rehearsal-budgets | 479 | R-0080, R-0083 | rehearsal world rows `stations_by_type`, `contract`, `budgets` pass |
| tiny-petbook-pill | 496 | R-0084 | `measure-ui.luau` at 750x381: Hide aura pill and Pet Book title tab do not overlap, gaps 8 px or more |
| tiny-ambience-soundgroup | 497 | R-0080 | rehearsal row `living/audio_beds` passes; `lune run tests/run audiobeds` |
| tiny-measure-ui-settings | 498 | R-0083 | `measure-ui.luau` at 750x381 prints the `SETTINGS panel` and `SETTINGS card` rows |

## Changes (at most 3 files each)

1. **479 rehearsal budgets.** `tests/adapters/contract.json`, `tests/adapters/budgets.json`. The close-out saw 75 `GameStation` stations (contract 64; TowerStack, MoleMallet, BottleSplash, SnackTray groups expected 0), `arcade_lights` 40 (max 29), `venue_guis` 119 (max 114), and root `Arcade/MogArena` missing. Confirm with `git log` that each rise comes from a committed, intended change, then set the new numbers with the usual headroom. A rise with no cause is a finding, not a new budget.
2. **496 Pet Book pill.** The Pet Book screen in `src/client/Menus.luau` (and its layout module if one exists). The Hide aura pill (150x44 at 241,15) covers the title tab ("Pet B"). Move or shrink the pill so the full title shows and every gap is 8 px or more at 750x381. Keep the pill 44 px tall (touch size). Lessons: `docs/quality-lessons.md` rows on overlap and centring.
3. **497 ambience SoundGroup.** `src/shared/AudioBeds.luau` or `src/client/Sfx.luau`, plus `tests/adapters/rehearsal.luau` only if its threshold is stale. MallMurmur and ArcadeHum play in no SoundGroup. Put both beds in `SoundService.Mix` Ambience. The row also says volume 0.026 and 0.019 are "not above 0.1": compare with the sound-pack levels (`docs/cards/sound-pack.md`) and fix the side that is wrong.
4. **498 measure-ui Settings.** `scripts/studio/measure-ui.luau`. The SETTINGS block looks for a Frame named `Settings` under `menus`. `Menus.luau:2447` builds it with `window("Settings", ...)`: read `window` to find the real instance name and parent, then fix the lookup.

## Test plan

| Check | Command | Pass |
|---|---|---|
| Touched specs | `lune run tests/run audiobeds`, `lune run tests/run rehearsal` | green |
| Whole suite | commit hook (`scripts/check.sh`) | green |
| Engine rows | verifier wave (card 495) | rows above pass |

## Hand-off

Builder fills: commits, what was not done, outstanding items.
