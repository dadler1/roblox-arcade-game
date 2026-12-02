## UI brief: Settings panel
Card: settings-panel (R-0083) · Trends brief: current (review by 2026-12-31). Trend used: no chat, so every state reads by icon, colour and the pips, with a calm-motion version of every animation.

Mockup: `docs/ui/settings-panel.html` (all states, 3 devices, working taps). Render to `docs/ui/settings-panel-mockup-<device>.png`.

Not-built check (2026-12-01): `Config.Settings`, `profile.settings`, `ShowMusic`, `VolumeStep` and `SettingsPanel` do not exist in `src/`. `DrawnIcons.Kinds` has `note` and `eyeOff`, `Icons` has `plus`, but there is no `gear`, `speaker`, `wave`, `camera`, `minus` or camera-style picture. The Hide aura switch exists twice (`Mog.luau` ~491 and the chip in `Menus.luau` ~417, event `MogSetting`, state `profile.auraHidden`). `AmbientAudio` already owns one SoundGroup "VenueBeds". `UI.reducedMotion()`, `Menus.openHowToPlay()` and `window(...)` exist.

**Player goal & moment** — A 9 to 15 year old taps Help, finds the sound too loud, the camera shaky or the aura in the way. Goal in 10 seconds: change one thing, hear it, close. One screen, no tabs.

**Trend & benchmark** — Patterns (mechanics only; from my own knowledge of current mobile games, not fetched this run, so all rated L = hypothesis):
1. Segmented bars with step buttons (party and racing games on phones, L): a thin slider thumb fails on a thumb, so we use 44 px steppers plus a 10-pip bar. Ours adds a per-row sample sound.
2. Pictured choice (camera or quality cards in console and mobile settings, L): a small picture beats a description. Ours: four drawn camera pictures with one word.
3. Mute on the row icon (L): ours is a labelled plate ("Mute" / "Muted"), so it states its purpose before it is pressed.
Ours is better in: no tiny thumb, no scroll at 750x323, the lock explains itself in 3 words, and Hide aura matches the Mog row.
Reference patterns (`docs/ui/references/README.md`): 1 colour has meaning (coral selected, green on, red close, purple volume), 2 chunky (3 px outline, lips), 3 title is an object (tilted purple tab with gear), 7 stickers (icons carry their word), 8 even tight space (12 / 8 px grid). Not used: 4, 5, 6 (no prices, no offers).

**Sibling table** (the panel is a window; the entry button and controls sit beside siblings)
| Element | Size (L / P / T) | Label and baseline | Icon | Corner, outline | Source |
|---|---|---|---|---|---|
| How to Play window | 690x284 max / 369 wide / 760 wide | title tab 26 px | none | 16 panel, 3 px | `Menus.window`, `Config.HowToPlayUI.Window` |
| Settings entry button (new) | 120x44 all | "Settings" 20 px, vertically centred | gear 24 | 16, 3 px, secondary | `UI.chunkyButton` |
| Close X | 44x44, top-right inset 4 | none | close | 999 | `UI.closeButton` |
| Mute plate (new) | 52x52 | "Mute" 16 px under icon | note / speaker / wave 24 | 12 | chunky |
| Stepper - and + | 44x44 each | none (universal symbols) | minus / plus 22 | 12 | chunky |
| Switch | 64x44 | none; tick, cross or lock in knob | 18 | 999 | new `UI.switch` |
| Camera segment | 57x52 L, 62x52 P, wider T | "Auto" etc. 16 px under picture | picture 28x24 | 12 | chunky |
Differences: the entry button is 44 high like the 44 X and sits 8 px from it. Plates and segments are 52 high so icon plus word fit; all are at least MinTap on both axes. The switch is 64x44 (bigger than the Mog chip) for the thumb; its state is shared with the Mog row.

**Numbers that must hold** (a pure `SettingsLayout` module and a Lune spec assert them)
1. Landscape panel at most 690x284 with all 6 cards visible, no scroll: 12 + 44 + 8 + 3x64 + 2x8 + 12 = 284 within 323 usable. Portrait: 12 + 44 + 8 + 6x72 + 5x8 + 12 = 548 within 720. Tablet: 12 + 44 + 8 + 3x88 + 2x8 + 12 = 356.
2. Every tap target at least 44x44 (`Config.UIKit.MinTap`): step 44, switch 64x44, mute 52, segment 57x52, X 44, entry 44 high. 8 px between targets, except 4 px between the segments of one choice (declared).
3. All text at least 16 px (`MinText`); labels 20, captions 16, title 26.
4. Volume card inner width 323: 8 + 52 + 8 + pips 136 (10 x 10 wide, gap 4) + 8 + 44 + 8 + 44 + 8 = 316 at most.
5. Volume 0 to 10 steps of `Config.Settings.VolumeStep` (0.1); lit pips = round(value x 10).
6. Panel centre equals usable-area centre (1 px); icon centre equals its plate centre (1 px); a last odd card spans both columns with its content group centred.
7. Visible words at most 20: default 17, Music hidden 15, locked 20.
8. Zero unintended overlaps in 5 states x 3 devices.

**Layout** — Window family of How to Play: purple accent, tilted tab with gear and "Settings", X top-right. Body is a 2-column grid (landscape, tablet) or one column (portrait) of equal cards (64 / 72 / 88 high), gap 8. Order: Music, Effects, Ambience, Calm motion, Camera, Hide aura. Changes apply at once, so there is no confirm button and the X is the exit; the only coral on screen is the selected camera picture. Hero visual: the gear tab and the purple pip bars like a mixing desk.

**Layout map** (L = 750x381, 323 usable; P = 401x778, 720; T = 1375x1032, 974)
| Region | Anchor | Size | Parent | Min gap | Built by |
|---|---|---|---|---|---|
| Panel | centre | L 690x284, P 369x548, T 760x356 | ScreenGui "Settings" | 19 px to edges (L) | `UI.panel` + `UISizeConstraint`, shrinks to rows |
| Title row | top | full x 44 | Panel | 8 below | UIListLayout horizontal |
| Tab | left | auto x 44 | Title row | 8 to X | tilted frame (one art object) |
| X | right | 44x44 | Title row | 8 to tab | `UI.closeButton` |
| Card grid | below title | full | Panel | 8 | UIGridLayout, 2 columns (L, T) or 1 (P), CellPadding 8 |
| Volume card | cell | cell | Grid | 8 | UIListLayout horizontal: mute, label + pips, minus, plus |
| Switch card | cell | cell | Grid | 8 | UIListLayout: icon 40, label, switch |
| Camera card | cell | cell | Grid | 8 | plate 60 + UIListLayout of 4 segments |
| Odd last card (Music hidden) | spans 2 columns (L, T) | full | Grid | 8 | content group centred, gap 16 |
Intended overlaps: the knob rides inside its switch track, with the tick, cross or lock in the knob: one art object, `IntendedOverlap = "switch knob"`. No other overlap. No-overlap check: L 6 cards = 3 rows x 64 + 16 = 208 = body room 284 - 24 - 44 - 8, pass; Music hidden 5 cards, still 3 rows, pass. P 6 x 72 + 40 = 472 inside 634, pass. T 3 x 88 + 16 = 280, pass. Locked reason: label 20 + 4 + line 16 = 40 in a 64 card, pass. Long text: labels `TextTruncate`; "Ambience" at 20 px is about 90 of 136 px.

**Spacing and centring** — Margin round the panel 12; cards 8 apart (the same 8 as the How to Play tiles); card padding 8; title row to grid 8. Panel centre = area centre. Plate icon and word are one centred stack. There is no empty state (rows always show). Cut: a number per row (the pips show it), a footer Done button (X does it), a description per row.

**States** (all in the mockup switcher)
- Default: pips lit to saved value; plates purple; switches off (dark track, grey cross in knob); camera Auto selected (coral).
- Muted row: plate grey with word "Muted", pips grey, - and + stay live; + or the plate unmutes. At 0 the - button is disabled (dimmed) and all pips are dark.
- Roblox Reduced Motion lock: Calm motion switch on (green) with a lock in the knob, card outline Mist, reason line "Set by Roblox". Tap: `Denied` sound and the line flashes once (no flash under calm). Camera defaults to Calm and stays changeable.
- Hide aura on: green switch with tick; same `profile.auraHidden` as the Mog row; both re-read on `MogSetting`.
- Music hidden (`ShowMusic` false): no Music card; Hide aura spans both columns on L and T.
- Loading: none; values come from `profile.settings` before the panel opens. Save fails: toast "Not saved"; the control keeps the value for the session.

**Dismissal** — X top-right (`UI.closeButton`, 44 px), key X, gamepad B. Never Space or Esc. Opening Settings goes through `Modal`: other panels close and the HUD steps aside; closing restores them. No exception.

**Feedback map**
| Trigger | Visual | Sound | Motion and time | Calm motion |
|---|---|---|---|---|
| Tap Settings (How to Play) | press pop 0.94 | `BrickPop` | panel opens 0.15 s Quad Out | opens at once |
| Tap + or - | top lit pip pops to 1.25 and back | row sample through its SoundGroup | 0.16 s; one sample per 0.3 s at most; hold repeats after 0.4 s every 0.12 s | no pop; sample stays |
| Tap Mute plate | plate grey, pips grey | row sample stops, then `BrickPop` | 0.08 s colour swap | instant |
| Tap camera picture | segment lights coral, others dim | `BrickPop` | press pop 0.08 s | instant |
| Tap switch | knob slides, track green, tick | `BrickPop` | 0.12 s | knob jumps |
| Tap locked switch | reason line flashes cream | `Denied` | 0.2 s | no flash, line already visible |
| Tap X, key X, B | X press pop | `BrickPop` | 0.15 s close | instant |
Samples reuse existing sounds: Music = the music jingle (about 1 s), Effects = `Point`, Ambience = `MallMurmur` (about 0.8 s). The main session picks the nearest `Sfx` name if one is missing; no new asset IDs.

**Reward moment** — none. Settings give no reward, no tickets, no numbers.

**Copy** (STE, child words)
- Title and entry button: `Settings`.
- Rows: `Music`, `Effects`, `Ambience`, `Calm motion`, `Camera`, `Hide aura`.
- Plate: `Mute` / `Muted`. Steppers have no text (accessible names "Quieter", "Louder").
- Camera pictures: `Auto`, `Full`, `Calm`, `Off`.
- Lock reason: `Set by Roblox`. Save failure toast: `Not saved`.

**Text budget**
| Surface | Words visible | Limit | Replaced by picture |
|---|---|---|---|
| Panel default (L, P, T) | 17 (Settings 1, six labels 8, Mute x3 3, Camera plate 1, four style words 4 = 17) | 20 | pips for numbers, pictures for camera, icons in knobs for On and Off |
| Panel locked | 20 (+ "Set by Roblox" 3) | 20 | lock icon |
| Panel Music hidden | 15 | 20 | n/a |
| Entry button | 1 | 1 | gear |
Title is 1 word (limit 3). Text sizes: 26, 20, 16 (three).

**Immersion** — A cabinet mixing panel: purple neon edge, tilted gear tab, glowing pip bars, candy switches with sticker tick, cross or lock, drawn camera pictures. Cover the words test: gear tab reads as settings; lit bars with note, speaker and wave read as volume; camera pictures read as shake, steady and off; the eye with a slash reads as hide. Nothing moves while idle.

**Checks** — No chat: pass. Ethics: pass (no loss framing, no timers, no purchase). Accessibility: 44 px taps, 16 px text, colour is never the only signal (pips count, tick/cross/lock in knob, word on mute plate, picture plus word on camera). Contrast: cream on trim and Ink on coral per `docs/venue-palette.md`; the Mist reason line on trim must reach 4.5:1 (measure in the run). Rubric: U1 pass, U2 pass (the only coral is the selected style), U3 pass (a word on every control except universal + / - / X), U4 to U9 pass, U10 n/a, U11 pass (changes apply at once, no cost), U12 n/a (every change is undoable). S1 to S8 pass: tokens `Panel`, `PanelLight`, `Primary`, `Good`, `Bad`, `Muted`, `Text`, `Purple` only; references `Menus.openHowToPlay` (window) and the Mog menu header chip (Hide aura). Principles to pass: P01 each state in its shot, P06 full frame, P11 no large empty band (the panel shrinks to fit in portrait), P12 glyph centred in plate and knob, P15 true claims. Design-review lens: plan was base Wall and Trim, Purple accent, Coral for selected only; Fredoka heads, Gotham captions; two columns of equal cards with centred stacks; volumes are bars you can see, not sliders. Finding fixed: the first draft overflowed the volume label by 6 px (pip 11 to 10 wide).

**Quality score** — 1 Clarity 5. 2 Feedback 4 (0.1 s sample needs the build to confirm). 3 Reward moments n/a (counted 5). 4 Visual 4. 5 Motivation 5. 6 Mobile 4 (landscape body has 0 px spare; 19 px outside the panel). 7 Polish 4 (about 70 instances, no idle motion). 8 Immersion 4 (more panel than world). 9 Text load 5. 10 Fun 4 (a 10-year-old taps + to hear the pips ping and see the coral camera picture light). Nothing under 4.

**New tokens/components** (the main session adds them; never inline)
- `Config.Settings`: `VolumeStep = 0.1`, `ShowMusic`, `Defaults`, `SampleGap = 0.3`, `RepeatDelay = 0.4`, `RepeatEvery = 0.12`.
- `Config.SettingsUI`: `Window` (short 690x284, narrow 369 wide, wide 760 wide), `Card` (64 / 72 / 88), `Gap 8`, `Pad 12`, `Pips` (10, 10 x 16, gap 4), `Plate 52`, `Switch` (64 x 44, knob 34), `SegmentH 52`, `EntryW 120`.
- `src/shared/SettingsLayout.luau` (pure) and `tests/specs/settingslayout.spec.luau`.
- `DrawnIcons.Kinds`: `gear`, `speaker`, `wave`, `camera`, `cameraAuto`, `cameraFull`, `cameraCalm`, `cameraOff`, `minus` (reuse `note`, `eyeOff`, `plus`, `tick`, `cross`, `lock`, `close`); matching `Icons` entries.
- `UI.switch(parent, {on, locked, onToggle})`, a stepper-row helper, `Menus.openSettings()` and a `SettingsPanel` ScreenGui watched by `Modal`.
- Data: `profile.settings = {music, effects, ambience, mutes, camera}` through a new remote; the server clamps to 0 to 1 in 0.1 steps. Hide aura keeps `MogSetting`.

**Acceptance criteria**
- [ ] Settings button in the How to Play title row, 44 px high, on 3 devices.
- [ ] Panel 690x284 at 750x381 with 6 rows visible and no scroll; no overlap in 5 states x 3 devices.
- [ ] Every tap target at least 44x44, text at least 16 px, 8 px gaps (4 px inside one choice).
- [ ] X, key X and gamepad B close; Space and Esc do nothing.
- [ ] Each volume change plays a sample within 0.1 s; values save and reapply on rejoin.
- [ ] Roblox Reduced Motion on: Calm motion shows on, locked, with "Set by Roblox".
- [ ] Hide aura here and in the Mog row always show the same state.
- [ ] Calm motion on: no panel tween, pip pop, knob slide or flash.
- [ ] Music row absent when `ShowMusic` is false and the last card spans.
- [ ] `lune run tests/run settingslayout` passes.

**measure-ui.luau plan** — run `scripts/studio/measure-ui.luau` and `overlap-audit.luau` for 5 states (default, muted, locked, aura on, Music hidden) x 3 devices (750x381, 401x778, 1375x1032). Record: panel size and centre against usable centre (1 px), each card rect inside the panel, step, switch, plate and segment sizes at least 44, min gap 8, text sizes at least 16, 10 pips per row, glyph centre against plate centre, off-screen count 0, X carries `CloseButton`, no scroll bar at 750x381, Mist line contrast. Save `docs/ui/settings-panel-built-<device>.png` for the reviewer compare.

**Mockup** — `docs/ui/settings-panel.html`
