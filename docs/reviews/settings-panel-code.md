## Code review: settings-panel, R-0083, commits a464c64 (data) and 4888833 (UI) (review)
Lane: ui · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict** — fix first. One Major (a missing icon entry puts an emoji glyph on the Calm motion row). The server, data and remote paths are sound and have no Blocker.

**Checks** — `scripts/check.sh --summary`: 272601 checks, 0 failed, 228 spec files, "All checks passed". Also run: `lune run tests/run settings` (211 checks, 0 failed, 3 files), `lune run tests/run profileschema` (277, 0 failed), `lune run tests/run --layer L2 settings` (46, 0 failed).

Skills: the Skill tool is not available in this session, so `roblox-security-economy` and `roblox-datastore-persistence` did not load. I did the Risk-high checks by hand (below).

Trends: the brief tells the reviewer to check remote validation on every new hook. That made me test the `SaveSettings` handler against non-string keys, NaN, inf, huge tables and floods. No other trend applies.

Quality lessons applied: "this does not look like a professional Roblox game" (the top-games bar: finding 1, an emoji fallback icon fails it). Also "never Space as an exit key" (A14: the panel binds X and gamepad B only).
Design review lens: the colours are `UI.Colors` tokens. The panel stops its motion under `UI.reducedMotion()`. The copy is short.

Lens item 9 (quality floor) fails on finding 1. The visual gate (contact sheet, mockup compare) needs Studio, and `ui-reviewer` owns it.

### Findings

| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 1 | Major | `src/shared/SettingsLayout.luau:17`, `src/client/SettingsPanel.luau:244`, `src/client/Icons.luau` | The Calm motion row asks for icon `"gauge"`. `Icons.luau` has no `gauge` entry (only `DrawnIcons` has the kind). `UI.icon` falls back to `Icons.help`, which is the glyph "❓" (`Icons.luau:35`). | Every player who opens Settings sees an emoji question mark on the Calm motion card. This breaks the "draw icons in code, never emoji" rule and the top-games bar. | Add `gauge = { drawn = "gauge", color = "Text" }` to `Icons.luau`. Add a spec: every `icon` in `SettingsLayout.Rows` and `SettingsLayout.Camera` has an `Icons` entry with `drawn`. |
| 2 | Minor | `src/server/SettingsService.luau:90-97` | `BindToClose` does not flush a pending patch. DataService's `BindToClose` saves at once. | A player changes a volume, and the server shuts down less than 0.5 s later. That change is not saved. Settings only, no value. | In `SettingsService.start`, bind a close handler that flushes every `state` entry, or let DataService call a pre-save hook. |
| 3 | Minor | `src/server/SettingsService.luau:51-62` | A `SaveSettings` call that arrives after `PlayerRemoving` but before DataService drops the session (it waits 0.5 s) makes a new `state[player]` entry and a new limiter bucket. Nothing clears them. | Each such leave keeps a `Player` reference and two small tables for the life of the server. | At the top of `onSave`, return when `player.Parent == nil`, or keep a `leaving` set filled in `PlayerRemoving`. |
| 4 | Minor | `src/shared/Config.luau` (`Config.Settings.MaxPatchKeys = 6`), `src/server/SettingsService.luau:63-66,31` | The server merges patches into `pending`, and `write` checks the merged patch again with `checkPatch`. This works only while `MaxPatchKeys` is at least the number of `SettingsRules.Fields`. The pack says 5. | A future edit sets `MaxPatchKeys = 5` to match the pack. A merged pending patch with 6 keys then fails `applyPatch`, and the server drops it with no warning. | Add a spec that `MaxPatchKeys >= #Fields`, or let `write` merge with `sanitize` and skip the key count. |
| 5 | Minor | `src/client/PlayerSettings.luau:47-56,121-125` | A change made before the first Profile push is re-applied from `unsent`. But `send()` sets `unsent = nil`, so a change that was sent before the push is not re-applied. The server drops it when the profile has not loaded (`SettingsService.luau:55`). | A player who opens the Mog menu fast after joining and taps Camera sees the choice snap back when the push arrives. | Keep a separate copy of all changes made before ready, and apply that copy in `fromProfile` (and send it again). Or do not send until ready. |
| 6 | Minor | `src/client/SettingsPanel.luau:25,365,379,381` | All panels use one bind name, and the unbind runs from `Destroying`. With deferred signals, the handler of an old panel runs after a new panel binds in the same frame. | Not reachable today: the Settings button is only in the How to Play window. A later second entry point that rebuilds the panel in one frame loses the X and B keys. | Use a unique bind name for each build, for example `BIND .. tostring(body)`. |
| 7 | Minor | `docs/cards/settings-panel.md` (A1, A2, A8, "Files this ticket will touch") | The pack text no longer matches the build. A1 says the groups are in `SoundService` (they are in `SoundService.Mix`). A2 says the "VenueBeds" parent is "Ambience" (it is a Folder, and each bed Sound routes to the group). A8 says more than 5 keys (the build uses 6). The file list does not have `Mog.luau`, `SettingsLayout.luau`, `Icons.luau`, `Config.SettingsUI` or `windowlayout.spec.luau`. | The verifier checks the literal text and marks A1, A2 and A8 as failed. | The PO amends A1, A2 and A8 and the file list. The builder notes give the reasons. |

Files outside the list: the `Mog.luau` change is correct. The camera button now saves through `PlayerSettings` (`Mog.luau:559`), and `PlayerSettings.set` calls `CameraDirector.setMode` before `buildMenu()` reads it, so both camera controls agree. `SettingsLayout.luau` is pure, has a spec, and all its tunables are in `Config.SettingsUI`.

### Acceptance criteria

| Criterion | Status | Where |
|---|---|---|
| A1 three groups, Volume = saved value | needs Studio (and pack wording, finding 7) | `Sfx.luau:66-77,86`; `PlayerSettings.luau:28-30` |
| A2 Sfx routing, VenueBeds under Ambience | met in effect, wording differs (finding 7); L3 needs Studio | `Sfx.luau:142`; `AmbientAudio.luau:73` |
| A3 per-group silence, AmbienceOff | met at L1; audible part needs Studio | `SettingsRules.ambienceOff`; `PlayerSettings.luau:34` |
| A4 applies in one frame | met in code (synchronous `apply()` before `queueSend`); needs Studio | `PlayerSettings.luau:88-97` |
| A5 calm OR | met | `UI.luau:381`; `SettingsRules.calm` |
| A6 single reader | met | `tests/specs/settings.spec.luau:109-128` |
| A7 camera mapping | met | `SettingsRules.cameraFor`, `resolvedCamera`; `PlayerSettings.luau:37` |
| A8 sanitizer and patch | met (6 keys, see finding 7) | `SettingsRules.luau:87-112` |
| A9 field scope, gap, coalesce, reject | met | `SettingsService.luau:25-80`; `settings.scenario.luau` |
| A10 rejoin | met | `settings.scenario.luau:143-160`; `DataService.luau:175` |
| A11 old and damaged saves | met | `ProfileSchema.luau:303`; `profileschema.spec.luau` |
| A12 phone-first layout | not met until finding 1 is fixed; the rest needs Studio. `Menus.openSettings` does not read `L.fits` (0 px spare at 750x381), so the measure run must confirm no clipping. | `SettingsLayout.luau`; `Menus.luau:1857-1868` |
| A13 Hide aura in step | met in code; needs Studio read-back | `SettingsPanel.luau:345-353` (reads `State.profile.auraHidden`, fires `MogSetting`, refreshes on `State.changed`) |
| A14 Modal and close keys | met in code (a Menus window, so `open` replaces other panels; X and ButtonB through `ContextActionService`; no Space, no Esc); needs Studio | `Menus.luau:1857-1868`; `SettingsPanel.luau:365-386` |

**Missing or untestable criteria**
- The Vibration row and the saved `haptics` field have no criterion (a decision made during the build).
- No criterion covers the Mog menu camera button, which now persists its choice (a behaviour change).
- No criterion covers the Mute plate. It keeps the last level and restores `DefaultVolume` when it has no level.
- No criterion covers the Effects sample (`Point`, at most once per `SampleGap`).
- No criterion covers the Settings entry button in the How to Play title row (size, title shrink at 401 px).

**Risk checks** (Risk high, all four run)
- Value safety: no ticket, Flex, item or Robux path changes. `write` changes `profile.settings` only, on the session profile from `DataService.get`. The autosave and the final save store it. No duplication or loss of value is possible.
- Remote abuse: `SaveSettings` drops a flood first (`RemoteGuard` 4/s, burst 8). Then `checkPatch` rejects a non-table, an empty patch and more than `MaxPatchKeys` keys. It also rejects a non-string or unknown key, NaN, inf, a wrong type and a camera mode not in the whitelist. One bad key drops the call. The loop stops at key 7, so a huge table costs little.
- Remote abuse, continued: the service keys its state by the sender, so a client cannot change another player. The server sends no answer, so no echo loop occurs. The client applies only the first push (`PlayerSettings.luau:114-116`). Gaps that stay: findings 3 and 4.
- Persistence: `ProfileSchema.new` gives defaults. `reconcile` sanitizes (a missing, junk or damaged table gives defaults per field, and unknown keys drop). VERSION stays 2. The field is six small values. No new DataStore writes: it uses the autosave.
- Persistence, continued: the `PlayerRemoving` flush runs before DataService's final save, because DataService waits 0.5 s first (`DataService.luau:527`). Finding 2 is the shutdown gap.
- Receipts and purchases: not touched.

**Missing tests**
- A spec that every `SettingsLayout` row and camera icon has a drawn `Icons` entry (finding 1).
- A spec that `Config.Settings.MaxPatchKeys >= #SettingsRules.Fields` (finding 4).

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 groups and volumes | L4 | `measure-ui.luau` settings case added | Studio (not run) |
| A2 routing | L1 + L3 | `settings.spec.luau` | L1 yes; L3 Studio |
| A3 silence, AmbienceOff | L1 + L4 | `settings.spec.luau` | L1 yes; L4 Studio |
| A3 nested volume | L4 | Studio only | Studio |
| A4 applies at once | L4 | `measure-ui.luau` | Studio |
| A5, A6 calm OR, single reader | L1 | `settings.spec.luau` | yes |
| A7 camera mapping | L1 | `settings`, `mogscript` specs | yes |
| A8 sanitizer and patch | L1 | `settings.spec.luau` | yes |
| A9 remote | L2 | `settings.scenario.luau` | yes |
| A10 rejoin | L1 + L2 | `profileschema.spec.luau`, `settings.scenario.luau` | yes |
| A11 old and damaged saves | L1 | `profileschema.spec.luau` | yes |
| A12 layout | L1 + L4 | `settingslayout.spec.luau` | L1 yes; L4 Studio |
| A13 Hide aura | L2 + L4 | `aura`, `mog` scenarios (MogSetting) | L2 yes; L4 Studio |
| A14 Modal, keys | L4 | `measure-ui.luau` | Studio |

Every criterion has a row. All listed L0, L1 and L2 tests exist and pass.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Finding 1: `gauge` icon entry and icon spec | Reviewer does not edit `src/` | `docs/cards/settings-panel.md` | New spec passes; Calm motion row shows the drawn gauge in the contact sheet |
| Findings 2 to 6 (Minor) | Reviewer does not edit `src/` | `docs/cards/settings-panel.md` | Re-review pass 2 |
| Finding 7: amend A1, A2, A8 and the file list | PO decision | `docs/cards/settings-panel.md` | PO edit to the pack |
| A1, A3 audio, A4, A12, A13, A14 in the engine | Needs Studio | `docs/cards/settings-panel.md` | `measure-ui.luau` at 750x381, 401x778, 1375x1032; contact sheet; `ui-reviewer` |
| Criteria for Vibration, the Mog camera persist, Mute memory and the entry button | Not in the pack | `docs/cards/settings-panel.md` | PO adds criteria or records them as accepted build decisions |

## Re-review: settings-panel, fix commit 1869b92 (re-review pass 2 of 2)
Lane: ui · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict** — ready. No Blocker or Major is open. Finding 6 (Minor) stays open as a Backlog item.

**Checks** — `scripts/check.sh --summary`: 272637 checks, 0 failed, 228 spec files, "All checks passed".

| Previous finding | Status | file:line |
|---|---|---|
| 1 Major: `gauge` icon missing | fixed | `src/client/Icons.luau:60`. The new spec in `settingslayout.spec.luau` checks every row, camera, minus, add and gear icon against `Icons` and `DrawnIcons`. |
| 2 Minor: no flush at shutdown | fixed | `src/server/SettingsService.luau:101-106` (see the BindToClose answer below) |
| 3 Minor: late call leaks state | fixed | `src/server/SettingsService.luau:52-54` |
| 4 Minor: `MaxPatchKeys` and the field count | fixed | `tests/specs/settings.spec.luau` checks `MaxPatchKeys >= fieldCount` |
| 5 Minor: change before the first push snaps back | fixed | `src/client/PlayerSettings.luau:65-67` (nothing is sent before ready), `:136-138` (`queueSend({})` sends `unsent` after the push) |
| 6 Minor: one bind name for every panel | not fixed (not reachable today) | `src/client/SettingsPanel.luau:25,365,379` |
| 7 Minor: pack text drift | fixed | `docs/cards/settings-panel.md`: A1, A2, A8, the file list and "Amendment 2026-12-01" |
| roblox 1: late call leaks state | fixed | same as finding 3 |
| roblox 2: change sent before load | fixed | same as finding 5 |
| roblox 3: `State.changed` stays connected | fixed | `src/client/PlayerSettings.luau:127-130` (`loadConn:Disconnect()`) |

New findings on the changed lines: none. In the new client path, `queueSend({})` runs after `isReady = true`. It schedules one send with the merged `unsent`. The source-text specs are brittle (they match exact strings). They hold the fixes.

**BindToClose answer (the builder's open point).** The settings write lands before the shutdown save. It cannot be lost on a live server.
- DataService serializes the profile inside the `UpdateAsync` transform (`DataService.luau:296-310`, `ProfileSchema.serialize(s.profile, ...)`). Roblox calls that transform only after the store read returns, so the save thread first yields.
- Roblox starts all `BindToClose` callbacks at shutdown. Two orders are possible:
  1. SettingsService runs first. Its `flush` is synchronous, so `p.settings` changes before any save starts.
  2. DataService runs first. Its save threads yield in `UpdateAsync` (and in `acquire` while an autosave holds the session), and its wait loop yields. SettingsService then runs and changes `p.settings` on the same session profile before the transform reads it.
- A retry of the transform reads the profile again. It also sees the new values.
- Smallest fix: no fix is necessary. To make the order explicit, DataService's `BindToClose` can call `SettingsService` flush through a pre-save hook. Do this only if a later change serializes the profile before `UpdateAsync`.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Finding 6: unique bind name for each panel build | Minor, not reachable today | `docs/cards/settings-panel.md` | `BindAction` name includes a per-build id |
| A1, A3 audio, A4, A12, A13, A14 in the engine | Needs Studio | `docs/cards/settings-panel.md` | `measure-ui.luau` at three sizes, contact sheet, `ui-reviewer` |
| Criteria for Vibration, the Mog camera persist, Mute memory and the entry button | Not in the pack | `docs/cards/settings-panel.md` | PO adds criteria or records them as accepted build decisions |
