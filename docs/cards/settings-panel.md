# Card pack: Settings panel (sound, calm motion, camera)
Slug: settings-panel · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0083
Lane: Risk high · Product lane: ui · Risk: high

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0083 | "now that you have the new opengame skills, could you do a full audit of the game and identify feature/ui/economy improvements that we can implement?" (approved proposal "P9 Settings panel") | 1. A settings panel sets music, sound and ambience volume through SoundGroups. Check: settings spec; measure-ui.luau. 2. The panel has a calm-motion switch and the camera mode. Check: settings spec. 3. Settings stay after a rejoin. Check: profileschema spec. |

## Preferences and lessons applied
Brief slice (ui lane, pasted from `docs/product/preferences/ui.md`):
- The bar is the top Roblox games, not our own mockup. Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- Look at it before presenting it (2026-11-18). Every ui build opens its own screenshots (three sizes) and fixes what it sees before reporting.
- Centred, spaced, fun. Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- Phone landscape first. 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- Keyboard keys (Daniel, 2026-11-13): never use Space as an exit, leave or confirm key. Esc is not used either; the keyboard Exit shortcut is X (gamepad B) beside an on-screen Exit button.
- Built in code with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- Visual gate: `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.

Lessons (`docs/quality-lessons.md`):
- 2026-11-04: "the hover tooltips just repeat the label and run off the screen" (labels say what the control does; no dead rows).
- 2026-11-04: "the door label 'Arena' is ambiguous" (child words; a Music row with no source stays hidden).
- 2026-11-04 Style menu rail: vertical layout, no sideways scrolling.
- 2026-11-03: "every optional widget needs an exit button, because I do not always want to reach for a button in the top corner".
- 2026-11-13: exit key is X, never Space.
- 2026-11-25: "The Plus next to the 520 tickets ... is off-center from the circle it's in" (glyphs centred; Claude opens its own gate shots first).
- 2026-11-01: "this doesn't look like a professional Roblox game" (top-games bar).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash) | [x] a464c64 (data), phase 2 UI commit after it; notes `docs/reviews/settings-panel-build.md` |
| Code review (docs/reviews/settings-panel-code.md; Opus + roblox-dev:roblox-reviewer) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
Shared files, claim explicitly: `src/shared/Config.luau` (new `Config.Settings`), `src/shared/Net.luau` (`SaveSettings`), `src/client/Main.client.luau` (start `PlayerSettings`), `src/client/Sfx.luau` (`Sfx.group`; shared with R-0080), `src/client/UI.luau` (`reducedMotion`), `src/client/Menus.luau` (Settings button in How to Play), `src/client/DrawnIcons.luau`, `src/server/Main.server.luau`.
Phase 1 (data, Risk high): `src/shared/SettingsRules.luau` (new), `src/server/ProfileSchema.luau`, `src/server/DataService.luau` (push), `src/server/SettingsService.luau` (new), `src/client/PlayerSettings.luau` (new), `src/client/AmbientAudio.luau`, `src/client/CameraDirector.luau`, `src/client/FirstHint.luau`, `src/client/ListSettle.luau`, `src/client/Pointer.luau`, `src/client/VenueWheel.luau`, `tests/specs/settings.spec.luau` (new), `tests/specs/profileschema.spec.luau`, `tests/scenarios/settings.scenario.luau` (new).
Phase 2 (UI): `src/client/SettingsPanel.luau` (new), `src/shared/SettingsLayout.luau` (new), `tests/specs/settingslayout.spec.luau` (new), `src/client/Icons.luau`, `Config.SettingsUI` (in `Config.luau`), `scripts/studio/measure-ui.luau`, `docs/ui/settings-panel.md`, `docs/ui/settings-panel.html`.
Added in the build: `src/client/Mog.luau` (the camera button saves through PlayerSettings), `tests/specs/windowlayout.spec.luau` (its source check follows Mog).
Names were checked by Glob (no `git ls-files` shell): none of the new files exist.

## Shared interface (R-0080 sound pack, R-0081 hit feel, this card)
- SoundGroups under `SoundService`: **"Music"**, **"Sfx"**, **"Ambience"**. One function `Sfx.group(name)` in `src/client/Sfx.luau` makes each once. The card that lands first adds it; the other uses it. Every sound `Sfx.play` makes routes to "Sfx". R-0080 must route jingles and stingers to "Music" or "Sfx" and say which.
- "VenueBeds" stays and becomes a child of "Ambience" (nested volumes multiply; confirm in Studio, row T4).
- Calm-motion flag: no new flag. `UI.reducedMotion()` returns true when Roblox Reduced Motion is on OR the LocalPlayer attribute `Config.Settings.CalmAttribute` ("CalmMotion") is true. R-0081 only calls `UI.reducedMotion()`.
- Saved path: `profile.settings = { music, sfx, ambience: number 0..1; calmMotion: boolean; cameraMode: "Auto"|"Full"|"Calm"|"Off" }`, defaults 1, 1, 1, false, "Auto".
- Risk decision: no existing path saves volumes or camera mode (`auraHidden` is the only precedent and is a boolean with its own remote). A client cannot save data by itself in Roblox. So `ProfileSchema`, `DataService` push and a new remote change: Risk high. VERSION stays 2 (new field with a default, per the schema header).

## Acceptance criteria
- [ ] A1 [spec] SoundService.Mix (the R-0080 folder) holds one SoundGroup each named "Music", "Sfx", "Ambience"; each Volume equals the saved value. (R-0083 c1)
- [ ] A2 [spec] Every Sound from `Sfx.play` has `SoundGroup = Sfx`; every bed Sound in the "VenueBeds" folder has `SoundGroup = Ambience` (a music-kind bed: Music). (c1)
- [ ] A3 [spec] Effects at 0: effects silent, bed plays. Ambience at 0: effects play, beds stop, "AmbienceOff" true. (c1)
- [ ] A4 [spec] A volume change applies within one frame, before the server answers. (c1)
- [ ] A5 [spec] `UI.reducedMotion()` is true when calm motion, Roblox Reduced Motion or both are on. (c2)
- [ ] A6 [spec] No client file outside the allowed readers reads `GuiService.ReducedMotionEnabled`. (c2)
- [ ] A7 [spec] Camera choice sets the mode `CameraDirector` resolves; Auto gives Calm when calm motion is on, else `Config.CameraDirector.DefaultMode`. (c2)
- [ ] A8 [spec] `SettingsRules.applyPatch` clamps to 0..1, rounds to VolumeStep; rejects NaN, inf, wrong types, unknown keys, more than `MaxPatchKeys` (6, one per field) keys, bad camera modes; changes nothing on reject. (c3)
- [ ] A9 [spec] `SaveSettings` writes only `profile.settings`, at most one write per `ServerGapSeconds`, saves the latest patch from inside the gap, drops invalid payloads. (c3)
- [ ] A10 [spec] After leave and rejoin the five values are equal and apply from the first Profile push. (c3)
- [ ] A11 [spec] A save without `settings` loads defaults; VERSION stays 2; a damaged table is sanitized. (c3)
- [ ] A12 [ui] At 750x381, tablet and desktop: panel opens in 2 taps; every row visible; controls at least `Config.UIKit.MinTap`; text at least `MinText`; no overlap. Mockup: 690x284 panel, 2 columns, 3 rows of 64 px cards, no scroll; portrait 1 column. (c1)
- [ ] A13 [ui] The Hide aura row and the Mog menu row show the same state. (c2)
- [ ] A14 [ui] Opening closes other panels (`Modal`); close by on-screen button, X, gamepad B; never Space. (lesson 2026-11-13)

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 three groups, volumes match | L4 | `scripts/studio/measure-ui.luau` settings case | `reports/<date>-settings-panel/measure-ui.json` | todo |
| A2 routing | L1 + L3 | `lune run tests/run settings`; Studio read-back of VenueBeds.Parent | `reports/<date>-settings-panel/groups.json` | L1 pass; L3 todo |
| A3 per-group silence, AmbienceOff | L1 + L4 | `settings` (`ambienceOff`); Studio PlaybackLoudness per group | `reports/<date>-settings-panel/mix.json` | L1 pass; L4 todo |
| A3 nested volume multiplies | L4 | Studio: Ambience 0.5, bed loudness about half | `reports/<date>-settings-panel/mix.json` | todo |
| A4 applies at once | L4 | measure-ui settings case | `reports/<date>-settings-panel/measure-ui.json` | todo |
| A5, A6 calm OR, single reader | L1 | `lune run tests/run settings` (truth table; grep spec over `src/client`) | `scripts/check.sh` output | pass |
| A7 camera mapping | L1 | `settings`, `mogscript` | `scripts/check.sh` output | pass |
| A8 sanitizer and patch | L1 | `lune run tests/run settings` | `scripts/check.sh` output | pass |
| A9 remote gap, coalesce, reject, field scope (Risk high) | L2 | `lune run tests/run --layer L2 settings` | `scripts/check.sh` output | pass |
| A10 rejoin keeps values | L1 + L2 | `lune run tests/run profileschema`; settings scenario save and reload | `scripts/check.sh` output | pass |
| A11 old and damaged saves | L1 | `lune run tests/run profileschema` | `scripts/check.sh` output | pass |
| A12 phone-first layout | L1 + L4 | `lune run tests/run settingslayout` (numbers); measure-ui at 750x381, 401x778, 1375x1032; contact sheet; compare to mockup | `reports/<date>-settings-panel/` | L1 pass; L4 todo |
| A13 Hide aura in step | L2 + L4 | existing MogSetting scenario; panel read-back | `reports/<date>-settings-panel/aura-row.json` | todo |
| A14 Modal and close key | L4 | measure-ui; key-binding check | `reports/<date>-settings-panel/measure-ui.json` | todo |
Risk high adds a code review by Opus and `roblox-dev:roblox-reviewer`, then a re-review and a re-run of L1 and L2 after fixes. Daniel listens to the sample sounds on a phone speaker (R-0080 owns the listening pass).

## Hand-off
- Done: phase 1 (data, remote, PlayerSettings, calm OR) and phase 2 (panel, layout, icons, entry button). A Vibration row is in (Music hidden, so it fits).
- Unverified: everything that needs Studio: A1, A4, A3 audio, A12 screenshots and mockup compare, A13 read-back, A14 keys and Modal.
- Files held: none after the commit (claims released).
- Next session needs: this pack, `docs/ui/settings-panel.md`, `docs/ui/settings-panel.html`
- Outstanding items: Studio measure and contact sheet; hold-to-repeat on minus and plus; the "Not saved" toast; the flash of the locked line; the `docs/design.md` bullet (PO); Opus and roblox-reviewer code review.

## Verdict
Ready to approve with two decisions.
1. Risk is high: a new saved field and a new remote. No existing path can save volumes or camera.
2. Calm motion reuses `UI.reducedMotion()`; six client files that read the Roblox flag directly change to it, so R-0081 needs no new flag.
3. The game-designer proposes two phases (data first, then UI); split into two cards if phase 1 runs long.

## Daniel to approve
- [ ] Risk high with Opus review and re-review (recommended).
- [ ] Hide aura copied into the panel, older entries kept (recommended; remove them in a later card).
- [ ] Hide the Music row while nothing plays through "Music" (`Config.Settings.ShowMusic` false; recommended). Depends on R-0080.
- [ ] Camera choices Auto, Full, Calm, Off (Auto added to keep today's "follow Reduced Motion").
- [ ] Split into two cards if phase 1 is over half a sitting (recommended).

## Conflicts for Daniel
None between agents. Cross-ticket: R-0080 must use the group names above. The ui-designer flags the landscape body at 0 px spare height and a text budget at the limit (20 words when locked); the measure run must confirm.

## Card spec (game-designer; condensed by the pipeline, decisions and criteria kept)
Summary: players can lower music, effects and ambience separately, switch calm motion, pick a camera style, and keep it after rejoin. Opens from the Help door (How to Play window), no new HUD door.
MDA: mechanic = three volumes, a switch, a camera choice, Hide aura; dynamic = set once, every visit sounds and moves right; aesthetic = comfort and control. Autonomy strong, competence OK.
Decisions: D1 three SoundGroups and `Sfx.group`; D2 VenueBeds child of Ambience, music-kind bed layers to child "VenueMusic" under "Music"; D3 Music row only when something plays through Music; D4 Ambience 0 sets `Config.VenueAudio.OffAttribute` true; D5 profile field as above; D6 pure `SettingsRules` (`new`, `sanitize`, `applyPatch`, `calm`, `ambienceOff`, `cameraFor`); D7 `ProfileSchema.new` and reconcile, `DataService.push` adds `settings`; D8 remote `SaveSettings` (patch table, max 5 keys, no partial apply, server gap, latest pending applied, no echo) handled by `SettingsService`; D9 client `PlayerSettings` (`get`, `set`, `onChanged`, `ready`; saves coalesced every `SendGapSeconds`); D10 calm OR in `UI.reducedMotion()`, six files switch from `GuiService.ReducedMotionEnabled`, Roblox setting cannot be turned off by the switch; D11 Hide aura row fires `MogSetting`; D12 entry in How to Play, panel is its own ScreenGui under `Modal`; D13 two phases.
Config (`Config.Settings`): `Groups`, `DefaultVolume = 1`, `VolumeStep = 0.1`, `CameraModes`, `DefaultCameraMode = "Auto"`, `CalmAttribute = "CalmMotion"`, `ShowMusic = false`, `SendGapSeconds = 1`, `ServerGapSeconds = 0.5`, `MaxPatchKeys = 5`, `PreviewSfx`.
Metrics: `settings_open` (under 2 percent after 2 weeks: check entry), `settings_change` (over 30 percent lower Effects below 0.5: mix too loud), camera Off share (over 25 percent: review cuts), session length of changers.
Ethics check: all seven items pass (no rewards, no purchase surface, free, privacy gain from Hide aura).
Art: drawn gear icon in `DrawnIcons`; effects, ambience, camera icons drawn in code.
Code facts verified: `AmbientAudio` already has "VenueBeds" group and "AmbienceOff" attribute; `CameraDirector.setMode` takes Full, Calm, Off or nil; no music plays today (R-0026 retired the layers); `docs/venue-audio.md` says "no audio settings screen yet" and needs an update.

## UI brief
690x284 panel on phone landscape, 2-column grid of 3 rows of 64 px cards (no scroll); volume rows have a labelled Mute plate, 10 pips, 44 px minus and plus; 64x44 switches; camera row has four small pictures with a word; locked calm motion shows "Set by Roblox". Settings entry button sits in the How to Play title row beside the X. Quality score 4 or 5 on all lines (min 4). Paths: `docs/ui/settings-panel.md`, `docs/ui/settings-panel.html` (not yet rendered in a browser; render PNGs before approval).

## Economy check
No economy change.

## Proposed docs/design.md changes
Add a bullet "Settings (R-0083)" near the HUD lines: Help door, then Settings; volumes through SoundGroups; calm motion OR'd with the Roblox setting; camera Auto, Full, Calm, Off; everything saved in `profile.settings`. Update `docs/venue-audio.md`.

## Trello description (paste-ready)
Settings panel (R-0083). Help door opens Settings: Music, Effects, Ambience volumes via SoundGroups "Music", "Sfx", "Ambience"; calm motion; camera style; Hide aura copy. Saved in `profile.settings` (Risk high: ProfileSchema, DataService, new remote SaveSettings). Calm motion reuses `UI.reducedMotion()`.
Criteria: groups and volumes; calm and camera; stays after rejoin; fits 750x381.
Pack: `docs/cards/settings-panel.md`. UI: `docs/ui/settings-panel.md`, `.html`. Shares `Sfx.group` with R-0080.

## Decisions 2026-12-02

PO: SoundGroups Music, Sfx, Ambience; calm flag = UI.reducedMotion() or attribute CalmMotion; Music row hidden until a sound uses Music; the builder measures the 750x381 body (0 px spare).

## Amendment 2026-12-01 (review fix pass, finding 7)
The coordinator asked the builder to match the text to the build. A1: the groups are in `SoundService.Mix` (R-0080 made them there). A2: "VenueBeds" is a folder, and each bed Sound routes to the Ambience group. A8: `MaxPatchKeys` is 6 because the build added the Vibration field (`haptics`). The file list now names the files the build touched. Reasons: `docs/reviews/settings-panel-build.md`.
