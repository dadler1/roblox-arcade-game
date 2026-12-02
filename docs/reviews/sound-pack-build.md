# Build report: sound-pack (R-0080)

Built 2026-12-01 in one commit. No Studio was used.

## What changed
- `src/client/Sfx.luau`: 10 new ids (candidate A), `Mix` folder with the groups Music, Sfx and Ambience, pitch jitter, `opts.rise`, `Sfx.stop`, `Sfx.group`, `setGroupVolume`, `getGroupVolume`. `Sfx.play` now returns the Sound.
- `src/shared/SoundMix.luau`, `src/shared/ResultSounds.luau`: new, pure.
- `src/shared/Config.luau`: `Config.Sound`; `Config.ClawReveal` gets `Sounds`, `Volumes`, `MotorFadeSeconds`, `GrabSoundDelay`.
- `src/shared/ClawReveal.luau`: `cues` (motor, grab, motor, crack, stinger, pop) and `finalCues` (Skip and calm motion).
- `src/client/WheelMenu.luau`: plays the cues, stops the motor at `stopAt`, on Skip, and when the panel closes.
- `src/client/Results.luau`: open sound, ticks with rise, one catch on land (the old `Point` is gone).
- `src/client/UI.luau`: `closeButton` plays UiBack 0.5. `src/client/Menus.luau`: UiTap on a section tap and a pet tap; Equip on a wear; UiBack on a take-off.
- `src/client/AmbientAudio.luau`: no own SoundGroup; beds use Ambience (Music for `kind = "music"`); bed volume adds `GroupDb` (0 dB), so it does not change.

## Sound picks
Candidate A for 8 rows (Daniel, 2026-12-02). WinJingle and LoseSting: searched ProSoundEffects only (Creator Store search API, details checked).
- WinJingle 9114898840 "Kazoo Fanfare 9 (SFX)", 2.5 s.
- LoseSting 9119198140 "Slide Whistle 4 (SFX)", 1.4 s. The slide direction is unknown. Daniel must hear it.
No Daily Sounds clip fit these two (Daily Sounds clips are 0.5 s effects). Nobody has heard any id.

## Criteria and checks
| Criterion | Check | State |
| --- | --- | --- |
| 1 names, library comments | `soundmix` spec | green; ears: Daniel |
| 2 results plan | `resultsounds` spec | green |
| 3 cue order per rarity | `clawreveal` spec | green; Studio mode `claw` not run |
| 4 jitter, rise | `soundmix` spec | green |
| 5 groups, clamp | `soundmix` spec (source and maths) | green; Studio mode `groups` not run |
| 6 volumes at or under 0.6 | `soundmix` spec | green |
| 7 calm motion keeps sounds | `resultsounds`, `clawreveal` specs (source) | green; Studio not run |
| 8 motor stops | `clawreveal` spec (source) | green; the 0.15 s timing needs Studio |
| 9 equip, take-off, close | `soundmix` spec (source) | green; Studio mode `menus` not run |
| 10 no flash added | existing flash checks | green |
| 11 beds unchanged | `audiobeds` spec | green (spec now expects no SoundGroup in `AmbientAudio`) |

## Not done
- `scripts/studio/sound-check.luau` is written but never run (no Studio).
- `measure-ui.luau` at 750x381 not run (no layout change was made).
- The Results mode of the check logs a real result; it does not drive one.
- `scripts/studio/README.md` has no row for the new script.
- `docs/ui/sound-pack.md` (feedback map) and the `docs/design.md` Sound section (pack proposal D9) were not written; they were not in the files list.
- The code review and UI check are still open.
