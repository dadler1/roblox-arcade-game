# Build notes: settings-panel (R-0083)

Builder: settings-panel subagent. Date: 2026-12-01. Pack: `docs/cards/settings-panel.md`. UI brief: `docs/ui/settings-panel.md`.
Status: built, not verified. The builder did not use Studio (the brief forbids Studio in this wave).

## Commits
- Phase 1 (data): `a464c64` "Save volumes, calm motion, camera and vibration in profile.settings (R-0083)".
- Phase 2 (UI): the commit after it ("Add the settings panel ...").

## What was built
- `src/shared/SettingsRules.luau` (pure): `new`, `sanitize`, `checkPatch`, `applyPatch`, `diff`, `calm`, `calmAttribute`, `ambienceOff`, `cameraFor`, `cameraSetting`, `resolvedCamera`, `groupVolumes`.
- `profile.settings` = `{ music, sfx, ambience, calmMotion, cameraMode, haptics }`. Defaults 1, 1, 1, false, "Auto", true. VERSION stays 2. `reconcile` sanitizes the table.
- `DataService.push` sends `settings`. The client applies it from the first push only.
- Remote `SaveSettings` (client to server, no answer). `src/server/SettingsService.luau` does the server rules:
  - A RemoteGuard bucket (`Config.Settings.RateLimit`, 4 a second, burst 8) drops a flood first.
  - `SettingsRules.checkPatch` checks every key. It accepts known keys only and at most `MaxPatchKeys` keys.
  - Volumes must be finite numbers. The rules clamp them to 0..1 and round them to 0.1. Camera modes come from the whitelist.
  - One bad key drops the call.
  - The service writes at most once per `ServerGapSeconds` (0.5 s). A patch inside the gap merges into a pending patch. The service writes it when the gap ends.
  - It writes `profile.settings` only. On PlayerRemoving it writes a pending patch.
- `src/client/PlayerSettings.luau`: `get`, `set`, `onChanged`, `ready`. A change applies in the same frame: SoundGroup volumes (`Sfx.setGroupVolume`), `CalmMotion` (true or nil), `AmbienceOff`, `HapticsOff`, `Haptics.setEnabled`, `CameraDirector.setMode`. Sends at most once a second.
- Calm motion: `UI.reducedMotion()` is now the switch OR the device setting. The switch sets the attribute to true or nil, never false. Six files changed from `GuiService.ReducedMotionEnabled` to `UI.reducedMotion()`: CameraDirector, FirstHint, ListSettle, Menus, Pointer, VenueWheel. `UI.luau` is the only reader. `UI.deviceReducedMotion()` (new) shows the lock.
- The Mog menu camera button now saves through `PlayerSettings` (else the two camera controls disagree). The builder added `src/client/Mog.luau` and `tests/specs/windowlayout.spec.luau` to the claim for this.
- Phase 2 adds `src/shared/SettingsLayout.luau` (pure), `src/client/SettingsPanel.luau`, `Menus.openSettings()` and `Config.SettingsUI`.
- The "Settings" button (gear, 120x44) sits in the How to Play title row.
- Ten new drawn icons have `Icons` entries: `gear`, `speaker`, `wave`, `camera`, `cameraAuto`, `cameraFull`, `cameraOff`, `minus`, `plus`, `phone`.
- `Icons.add` is the drawn plus, because `Icons.plus` is the ticket shop's uploaded plus.

## Decisions made in the build
- Vibration row: added (default on, saved in `profile.settings.haptics`). It fits because the Music row is hidden (`ShowMusic` false): 6 cards, 3 rows of 2. If Music shows, `SettingsLayout.rows` drops Vibration to keep 6 rows. `MaxPatchKeys` is 6 (one per field), not 5.
- The panel is a window of the Menus family (in the "Menus" ScreenGui), not its own ScreenGui. Modal already watches that gui, so other panels close and the HUD steps aside.
- `VenueBeds` stays a Folder. R-0080 already routes every bed Sound to the "Ambience" SoundGroup (music-kind beds to "Music"). The effect of A2 holds. The parent is not a SoundGroup.
- The SoundGroups are in `SoundService.Mix` (R-0080), not directly in `SoundService`.
- Effects sample: `Point` through the Sfx group, at most once per 0.3 s. Ambience has no sample: the beds are the sample.
- Not built from the brief: hold-to-repeat on minus and plus, the "Not saved" toast, the flash of the locked line (a `Denied` sound plays). `UI.switch` is a local function in `SettingsPanel`, not a `UI` helper.

## Layout at three sizes (computed by `SettingsLayout.compute`, held by `tests/specs/settingslayout.spec.luau`)
Usable area = the safe area (`IgnoreGuiInset = false`). Window = `UI.window` family: 12 px inset, 52 px title row.

| Device | Usable | Mode | Window | Body | Grid | Card | Volume flex (pips 136) | Camera segment | Switch label |
|---|---|---|---|---|---|---|---|---|---|
| Phone landscape 750x381 | 750x323 | short | 690x284 at 30,19.5 | 666x208 | 2 col x 3 rows, 208 high | 329x64 (inner 313x52) | 149 | 58x52 | 193 |
| Phone portrait 401x778 | 401x720 | narrow | 369x548 at 16,86 | 345x472 | 1 col x 6 rows, 472 high | 345x72 (inner 329x60) | 165 | 62x52 | 209 |
| Tablet 1375x1032 | 1375x974 | wide | 760x356 at 307.5,309 | 736x280 | 2 col x 3 rows, 280 high | 364x88 (inner 348x76) | 184 | 67x52 | 228 |

- Landscape spare height: body 208, grid 208, 0 px spare (as the ui-designer said). The window is 284 of the 291 px that the family allows.
- Taps: minus and plus 44x44. Mute plate 52x52. Switch 64x44. Camera segments at least 58x52. Settings button 120x44. X 44x44.
- Text: title 26, labels 20, captions 16. Nothing under 16.
- Words visible: 16 (19 with "Set by Roblox"). Limit 20.
- Volume card: plate 52, gap 8, label 20 over pips 16 (40 high), gap 8, minus 44, gap 8, plus 44.
- How to Play title row at 401 wide: window 385, content 361. Tab about 174 + 8 + Settings 120 + 8 + X 44 = 354. The title can step down to 22 px (`rightReserve`).

## Checks run
- `lune run tests/run settings` (L1): sanitizer, patch, calm OR truth table, single reader, camera mapping, routing as source.
- `lune run tests/run --layer L2 settings`: field scope, invalid payloads, gap and coalesce, flood, rejoin, old save.
- `lune run tests/run profileschema`, `settingslayout`, `drawnicons`, `iconweight`, `windowlayout`.
- `scripts/check.sh`: all checks passed before each commit.

## Not verified (needs Studio, a device or ears)
- A1 and A4 in the engine (group volumes, apply in one frame).
- A3: audible silence and the nested volume.
- A12: the contact sheet and the mockup compare.
- A14: Modal and the X and B keys.
- The pip pop, the knob slide, and the contrast of the Mist line on Trim. `scripts/studio/measure-ui.luau` now prints SETTINGS rows (groups, attributes, panel centre, cards inside).

## Fix pass (review findings)
- Code 1: `Icons.gauge` added. `settingslayout` spec checks that every row, camera picture and stepper icon is a drawn `Icons` entry.
- Code 2: `SettingsService` writes every pending patch on BindToClose.
- Code 3 and roblox 1: `onSave` ignores a call from a player who left.
- Code 4: the `settings` spec checks `MaxPatchKeys >= ` the number of fields.
- Code 5 and roblox 2: `PlayerSettings` sends nothing before the first push. It keeps `unsent` and sends it after the push.
- Roblox 3: the load listener disconnects after the first load.
- Code 7: the pack text of A1, A2 and A8 and the file list match the build (pack section "Amendment 2026-12-01").
- Code 6: no change (the PO accepts it).
