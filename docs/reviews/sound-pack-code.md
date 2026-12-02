## Code review: sound-pack, commit 51c70cd (R-0080) (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked.

**Verdict:** ready (no Blocker, no Major). Two Minor findings and some open Studio and ear checks.

**Checks:** `scripts/check.sh --summary`: 272025 checks, 0 failed, 224 spec files. All checks passed.

Quality lessons applied: 2026-11-01 (sound layer must reach the bar of top games: more than one pop), 2026-11-14 (no motion added, so timed Sfx logs not a filmstrip).

## Findings
| # | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| 1 | Minor | `src/client/Sfx.luau` (play, `s.Ended:Once`) | A clone is destroyed only on `Ended`. A Sound whose asset fails to load or is moderated never fires `Ended`. | Each play of a dead id leaves one Sound in `SoundService.Sfx` for the session. Small, grows with use. WinJingle and LoseSting are "not yet heard" ids. | Also `Debris:AddItem(s, 10)` or a `task.delay` fallback destroy. |
| 2 | Minor | `src/shared/ClawReveal.luau` (`cues`, `finalCues`) | The Legendary stinger is cued only when `plan.extra` exists. `finalCues` (Skip, calm motion) always adds it for Legendary. | If a Legendary plan has no `extra`, a normal run plays no stinger but a Skip does. `plan.extra` is set for Legendary today (line 108-112), so it is latent only. | Test that every Legendary plan has `extra`, or drop the `~= Legendary` skip when `extra` is nil. |
| 3 | Minor | `docs/cards/sound-pack.md` Test plan | L4 rows (results, claw, groups, menus, measure-ui) are all `todo`. Builder says no Studio was used. | Motor stop on Skip/close and group routing are not seen in the engine. | Run `sound-check.luau` modes in Studio (Studio agents own L3/L4). |

## Checks you asked for
- **Id comments:** all 10 new ids in `Sfx.luau` name a library: UiTap, UiBack, Equip, ClawGrab are Daily Sounds; RewardBig, LegendaryStinger, WinJingle, LoseSting, ClawMotor, CapsuleCrack are Pro Sound Effects. The `soundmix` spec enforces the comment. Met. Nobody has heard WinJingle or LoseSting (builder says so): Daniel must listen.
- **SoundGroups:** `SoundService.Mix` holds Music, Sfx and Ambience, created once from `Config.Sound.Groups`. `setGroupVolume` clamps with `SoundMix.clampVolume` (NaN and non-number become 1). Plays route to `groups.Sfx`. AmbientAudio now routes beds to Ambience or Music, and adds `cfg.GroupDb` (0 dB) to the gain, so bed loudness is unchanged. OK.
- **Sfx.play returns a Sound, no leaks:** clones are destroyed on `Ended`; `Sfx.stop` fades then `Stop` and `Destroy` after the fade, with `handle.Parent` guards (safe when `Ended` already destroyed it, and when `play` returned nil). Templates are reused. Only finding 1 remains.
- **Claw motor stop:** `WheelMenu.luau` tracks motors with `stopAt`, stops them at `stopAt`, after the loop (Skip), and in `panel.Destroying`. A motor run whose window is over is not started late (`t < cue.stopAt`; catch-up loop skips `stopAt` cues). `table.clear` after stop prevents a double fade. OK.
- **Results:** open sound from `ResultSounds.plan` (win, soft lose, none for a spent pool). Ticks every 3rd step with rise, one catch guarded by `caught`, on both the fly and no-fly paths. Zero tickets gives no ticks and no catch. Calm motion keeps open and catch. The old `Point` is gone. OK.
- **WheelMenu:** Skip and calm motion play `finalCues` (pop plus Epic or Legendary stinger). The old non-motion `else` pop was removed, and calm motion plays `finalCues` earlier, so no double pop. OK.
- **Menus and UI:** UiTap on tabs and pet tap; Equip or UiBack on the confirming push (`isWorn` is in scope at line 1253). `UI.closeButton` plays UiBack. No layout change.
- **Conventions:** `--!nonstrict` on both new modules, tabs, tunables in `Config.Sound` and `Config.ClawReveal`, pure logic in `src/shared` with specs (`soundmix`, `resultsounds`, `clawreveal`). `SoundMix.pitch` uses `math.random`, but only in client-only `Sfx`, not shared simulation. No real brands.

## Acceptance criteria
| Criterion | State | Where |
|---|---|---|
| 1 8 to 10 new sounds, library named | met in code; needs ears (Daniel) | `Sfx.luau` IDS, `soundmix` spec |
| 2 Results win, loss, tick | met | `ResultSounds.plan`, `Results.luau`, `resultsounds` spec |
| 3 Claw grab, motor, rarity sounds | met in code; needs Studio for hearing and motor stop | `ClawReveal.cues`, `WheelMenu.luau` |
| 4 Repeats change pitch | met | `SoundMix.pitch`, `Sfx.play`, `soundmix` spec |
| Pack rows 5 to 11 (groups, volume ceiling, calm motion, motor stop, equip and close, no flash, beds) | met in code; L4 rows need Studio | see Test plan |

**Missing or untestable criteria:** "Sounds good" cannot be tested without ears. Nothing covers a failed asset load (finding 1).

**Missing tests:** none for pure logic. Sfx instance behaviour (destroy, stop) has no L2 fake.

## Test plan
| Row | Layer | Exists | Passes |
|---|---|---|---|
| soundmix, resultsounds, clawreveal, audiobeds | L1 | yes | yes (check.sh) |
| sound-check.luau modes results, claw, groups, menus; measure-ui | L4 | script exists | not run (Studio agents) |

## Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Daniel listens to WinJingle and LoseSting (slide direction unknown) and all 10 ids | Ears only | `docs/cards/sound-pack.md` | `sound-check.luau` mode `audition` |
| L4 Studio run: motor stop on Skip and close, group routing, phone layout | No Studio in build | `docs/cards/sound-pack.md` | `sound-check.luau`, `measure-ui.luau` |
| Fallback destroy for a Sound that never ends (finding 1) | Minor | this report | Spec or Studio count of `SoundService.Sfx` children |
