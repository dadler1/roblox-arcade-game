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

Commits: 479 a53c3a7, 496 1f521d7, 497 6642460, 498 in the commit that holds this section.

- 479: The 11 extra stations are the R-0073 cabinets (Mole Mallet 3, Bottle Splash 2, Snack Tray 3, Tower Stack 3). Each cabinet adds 1 light, so `arcade_lights` is 40. `venue_guis` is 119 (measured, 11 cabinet screens added, 3 other changes not traced). The contract (layout 3) now says 75 stations. The `adapters` and `westannex` specs follow.
- 496: The Hide aura chip is the 44 px icon alone on a short screen (`layout.hideLabel`). The words stay on a tall screen.
- 497: The beds already play in `SoundService.Mix` (Ambience). The rehearsal row looked for a SoundGroup inside `VenueBeds`, so the row was stale. The volumes (0.026, 0.019) are correct: the "not above 0.1" text is only the limit.
- 498: The lookup used a recursive search that found a same-named button first. It now takes the direct child Frame named `Settings` of Menus. Not run in Studio.

Not done (findings):
- The Mog Arena is removed (R-0066, R-0068). The `arena_parts`, `arena_lights` and `crowd_parts` budget rows and the `Arcade/MogArena/*` paths plus the `MogChallengePad` tag in the layout 3 contract still fail. The fix needs `budgets.luau`, `contract.luau` and pinned specs (more than 3 files), so it needs its own card.
- `venue_guis` 119: 3 of the rise have no traced commit. The verifier must confirm 119 in the rehearsal.
- 496: the chip words are gone on a phone held sideways. The Settings panel still has the Hide aura switch with words.

### Pass 2 (tinyfix2)

- 496 (R-0084): The count pill had `AutomaticSize X` with a scale-wide Meter inside it. It grew to fill `HeaderRight` (696 px). The pill now has a fixed width, `Config.PetBook.PillWidth` = 176 px, and stays 44 px high. Layout: at 750x381 the content is about 720 px wide. The pill spans x 492 to 668, the Hide aura chip (icon, 44 px) spans x 440 to 484, and the Close starts at x 676. The gaps are 8 px. The title tab ends well before x 440. At 1032x1375 the header is wide with the words: chip 150 px, pill 176 px, so the row needs 342 px of 744 px. The chip stays on screen. Not run in Studio.
- 498 (R-0083): `measure-ui.luau` now takes the `Menus` ScreenGui that holds the `Settings` Frame. `style-menu-check.luau` uses the same rule (it needs the gui that holds a panel). `FirstHint.luau:96` only needs any Menus panel to be open, so it stays. Not run in Studio.
- Cause of two `Menus` guis: `src/client/Menus.luau:46` is the only place in `src` that creates a gui named `Menus`. The second one is not from the source tree. Likely cause: a stale copy of a client script in the place file, or `Menus` required twice in one playtest. Not confirmed. No runtime rename was made. A verifier can list `PlayerGui` children and their script owners in Studio.

### Card 501 (card501)

- 501: The rehearsal `budgets` row now drops `arena_parts`, `arena_lights` and `crowd_parts` while `Config.AuraBattles.Live` is off (`Adapter.budgetsWithoutArena`). The `contract` row already dropped the arena paths and the `MogChallengePad` tag. The JSON files keep the rows, because the switch can go back on. Not run in Studio (card 502).
