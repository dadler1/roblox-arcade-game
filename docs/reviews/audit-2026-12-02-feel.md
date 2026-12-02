# Audit 2026-12-02: game feel, audio, look, loading, performance (aud-feel)

Scope: read-only. No code, Config, venue, Trello or Studio change. Evidence is code and docs only. Nobody listened to sound or watched film for this audit, so each "feels" line is a code reading. Mark every finding as unverified by ear until Daniel or a verifier plays it.

Lenses used: `opengame-game-feel`, `opengame-audio`, `opengame-loading` (browser rules, translated to Roblox), `docs/venue-audio.md`, `docs/quality-lessons.md`.

Already planned (not re-proposed): R-0053 (gift roll flashy, ticketed), R-0043 (aura battle lacks weight, ticketed), R-0049 (off-centre UI, ticketed), R-0025 (aura screen clutter, clarified). Already built: R-0051 (spin rewards flash), R-0024 and R-0028 (arcade games bland).

Evidence for the frame budget: `docs/reviews/launch-plan-rehearsal.md:13` (client_world worst p95 18.1 ms). That is about 55 fps at p95 on the Studio machine. It is not a phone number.

## Findings (ranked by player impact over effort)

### 1. The game has 11 sounds, so very different events sound the same
- **Now:** `src/client/Sfx.luau:8-20` holds 11 ids. `BrickPop` is called 34 times in `src/client` (menus, doors, quests, Mole taps, claw grab, claw crack). `LevelUp` is "Platformer Jump" and plays for a legendary claw reveal (`Config.luau:1556`), combo up and Fanfare (`Config.luau:1802-1809`), tournament, quest claim and SnackDrop win. A kid hears one pop for a menu tap, a claw grab and a claw crack.
- **Rule:** `opengame-audio`: each event class has its own identity; sounds are heard whole and not reused for unlike events. `audio-design`: SFX variation.
- **Change:** Add 8 to 10 named sounds from Pro Sound Effects or Daily Sounds only: UI tap, UI back, reward small, reward big, legendary stinger, win jingle, lose sting, claw motor, capsule crack, equip. Daniel approves each id (CLAUDE.md rule). Keep stand-ins in `Config.ArcadeHud.NewSounds` until then.
- **Impact:** H. **Effort:** M.

### 2. Win, lose and results have almost no sound
- **Now:** `src/client/Results.luau:278-280` plays one `Point` (a coin pickup) after the ticket count rolls, and only when the player won. A loss is silent. The count rolls in at most 20 steps with 0.03 s gaps (`Results.luau:262-269`) with no tick sound. The flying tickets (`Results.luau:295`) make no sound.
- **Rule:** `opengame-game-feel`: layered audio and visual feedback on the event frame. `opengame-audio`: sounds heard whole.
- **Change:** Play a short win jingle on the panel open, a quiet tick per 3 count steps with rising pitch, one catch sound when the tickets land, and a soft lose sting. Keep volume at or under the 0.6 base. Respect reduced motion by keeping the sounds and dropping the motion.
- **Impact:** H. **Effort:** S.

### 3. Hit and score feedback is sound plus a pop, with no impact motion
- **Now:** The arcade games call `Sfx.play` and a digit pop (`GameFx.pop`, `src/client/GameFx.luau:121`). Only `RunEscape.luau:357` (crusher wobble) and `FizzFloat` have any shake. No game has a hit-stop, a screen punch or a squash on the thing hit. `BumperDrive.luau:11` states "no camera shake" by design.
- **Rule:** `opengame-game-feel`: confirmation lands on the hit frame, once per hit; hit-stop 30 to 60 ms only for heavy moments, never in timing games; reduced motion keeps the cue and drops the motion.
- **Change:** Add one shared `GameFx.punch(frame, strength)` (a 2-frame scale pulse plus a 1-frame white flash at low alpha) and call it on a score, a bonus and a hit in Mole Mallet, Basket Toss, Bottle Splash and Tower Stack. No hit-stop in Fizz Float, Runner or Racer (timing games). Gate on `UI.reducedMotion()`.
- **Impact:** H. **Effort:** M.

### 4. Sounds repeat at one pitch and one volume
- **Now:** Most calls use a fixed pitch, for example `Mole`, `Basket` and `Bottle` lines in `src/client/Games/*.luau`. Only 3 of 58 game calls use `math.random` (`SpellVolley.luau:173`, `Mancala.luau:322`). `Sfx.play` (`Sfx.luau:67`) has no built-in variation. A streak of 10 Mole taps is 10 identical clips.
- **Rule:** `audio-design`: vary pitch and volume a few percent on repeats. `opengame-audio`: no machine-gun repeats.
- **Change:** Add a default plus or minus 6 percent pitch jitter inside `Sfx.play` when the caller gives no pitch, and a `rise` option for streaks (pitch plus 2 percent per hit, reset after a gap). No new asset needed.
- **Impact:** M. **Effort:** S.

### 5. There is no sound mix: no SoundGroup, no volume setting, no loudness check
- **Now:** `Sfx.luau:45-58` sets every template to `Volume = 0.6` and the caller passes raw values from 0.1 to 0.8. Nothing uses a `SoundGroup` for effects. `docs/venue-audio.md` says there is "no audio settings screen yet" and that the beds were "not auditioned". A kid on a phone speaker cannot lower effects only.
- **Rule:** `opengame-audio`: buses, a limiter or cap, a person listens before shipping. `audio-design`: gain in dB, one bus per class.
- **Change:** Put effects in an `Sfx` SoundGroup (and beds in an `Ambience` group) so one number sets each. Add two sliders (Effects, Ambience) to Settings. Add a listening pass by Daniel for the 11 effects and 6 beds on a phone speaker before the next publish.
- **Impact:** M. **Effort:** M.

### 6. The claw reveal has a good plan but a thin sound layer
- **Now:** The motion plan is strong (anticipation 0.12 s, squash, light, 3 flashes per second cap, Skip after 1 s: `Config.luau:1515-1556`, `WheelMenu.luau:1060-1080`). The sound cues are `Grab = BrickPop`, `Crack = BrickPop`, `Pop = Collect`, `Legendary = LevelUp` (`Config.luau:1556`). The same BrickPop is the grab and the crack. A Legendary pet reveal plays a platformer jump. There is no sound for the claw motor or the lift.
- **Rule:** `opengame-game-feel`: layered cues on each beat. `opengame-audio`: the big moment gets its own identity.
- **Change:** Use finding 1's new sounds: a low motor loop during move and lift, a distinct crack, a rarity stinger per tier (Epic and Legendary only). Keep the cue table in Config. Add a light camera-free punch on the card (finding 3's helper). Rate stays at or under 3 flashes per second.
- **Impact:** H. **Effort:** S (once finding 1 lands).

### 7. Pet equip and the new-pet moment are quiet
- **Now:** `src/client/Menus.luau:1241` plays `Point` when a pet is worn. `Menus.luau:1262` plays `Collect` when the book opens on a new pet. `PetAnimator.client.luau` has no sound. There is no sparkle or hop on the pet in the world at equip. R-0053 covers the gift roll UI, not the equip beat.
- **Rule:** `opengame-game-feel`: the world answers the action. A reward the player wears should show on the body on the next frame.
- **Change:** On equip, play the equip sound, hop the pet once (a 0.25 s tween in `PetAnimator`) and show a 0.4 s sparkle burst. Cap at one burst per second. Skip the motion under reduced motion.
- **Impact:** M. **Effort:** S.

### 8. No phone haptics anywhere
- **Now:** `grep HapticService src` returns nothing. Players are mostly on phones.
- **Rule:** `opengame-game-feel`: feedback on every channel the device has. Keep it light for children and honour reduced motion.
- **Change:** Add a small `Haptics.tap(kind)` wrapper (light, medium) around `HapticService` for touch devices with support. Call it from the same events as finding 3 and from claw crack and results. Add a Settings off switch.
- **Impact:** M. **Effort:** S.

### 9. Start of play: 52 modules load in one blocking script, with no loading screen
- **Now:** `src/client/Main.client.luau` requires 52 modules and every game UI at the top (lines 7 to 60), then starts. The place has no `ReplicatedFirst` screen and no `PreloadAsync` of Sfx or HUD art (only `UI.luau:308` and `WheelMenu.luau:198` preload single images). Sfx templates (`Sfx.luau:56-63`) are not preloaded, so the first sound of each kind can lag. No time-to-first-action number exists in `docs/reviews/` (the rehearsal checks world health only).
- **Rule:** `opengame-loading`: a first frame that needs no fetch; one loading screen; measure cold joins; the lobby is the loading screen; count reads 100 only at play.
- **Change:** Add a 1 s `ReplicatedFirst` splash (logo and a bar), call `ContentProvider:PreloadAsync` on the Sfx folder and the lobby HUD art behind it, and lazy-require the game UIs the first time a station opens. Record join-to-first-input time in telemetry (`TelemetryCollector`).
- **Impact:** M. **Effort:** M.

### 10. Venue lighting is one flat setting with one bloom
- **Now:** `src/server/Venue.luau:1580-1593` sets ClockTime 14, Brightness 2, fixed ambient and one Bloom (threshold 1.6). There is no `Atmosphere`, no `ColorCorrection` and no per-zone tint on the client. `docs/venue-aesthetic-map.md` and `src/shared/ZoneAesthetics.luau` give each zone a look, but the global light is the same in every room, so the Prize Hall and the Arcade read alike. `client/ArcadeLook.luau` and `LightShafts.luau` add some local mood.
- **Rule:** `opengame-look`: global causes before per-room tuning; one tone curve and grade; neon needs a darker room to glow. `opengame-lighting`: measured exposure.
- **Change:** Add a client `ZoneGrade` that tweens one `ColorCorrection` (tint, contrast) and `Lighting.Ambient` by zone, reading `ZoneAesthetics`. Lower ambient in the Arcade so neon and screens glow. Keep it at 3 values per zone and cap the tween at 1 s. This is a venue-design edit, so Daniel approves the targets.
- **Impact:** M. **Effort:** M.

### 11. Frame budget on phones is not measured
- **Now:** 38 client files each run their own `RenderStepped` or `Heartbeat` connection (grep count). `CrowdLod.luau` and `AmbientAudio` (10 Hz) show care. The only perf number is the Studio p95 of 18.1 ms (`launch-plan-rehearsal.md:13`), which is near the 16.7 ms line on a desktop. A phone is slower. `Sfx.play` clones a Sound on every call (`Sfx.luau:73-80`); this is fine at the 0.05 s gap but adds up in busy rooms.
- **Rule:** `opengame-performance`: measure the real device, a budget that only falls, one update loop for many small systems.
- **Change:** Run `scripts/studio/measure-ui.luau` plus a frame-time probe on the phone emulator at the three busiest spots (lobby at 20 players, Prize Hall, Ball Pit). Record p95 per spot. Merge the small decor loops (`CeilingDrift`, `ArcadeSigns`, `ArcadeAttract`, `LightShafts`) into one scheduler tick at 30 Hz. Pool the Sfx Sound objects instead of cloning.
- **Impact:** M. **Effort:** M.

### 12. Results and big moments have no music or stinger bed
- **Now:** `docs/venue-audio.md` says the music layers were removed with the lounge (R-0026) and "nothing in the manager plays music now". No game plays a loop. `AmbientAudio` ducks beds 6 dB after any effect, so a busy game has a quiet floor and silent gaps between hits.
- **Rule:** `opengame-audio`: a person listens; loops are chosen for the place. `audio-design`: adaptive layers, duck under effects.
- **Change:** Add one short loop per arcade cabinet cluster from Pro Sound Effects or Daily Sounds (a quiet 8-bit-style bed is not in those libraries, so Daniel decides if APM Music is allowed for game loops, as he allowed it for lounge music on 2026-11-03). Duck the bed 6 dB under effects with the existing manager.
- **Impact:** M. **Effort:** L.

### 13. Beds are unheard and one may click at the loop seam
- **Now:** `docs/venue-audio.md` ("Not auditioned") says nobody listened to the 6 beds. `TowerWind` is "not marked as a loop" (`Sfx.luau:34`), so the seam may click. The beds are at -26 to -34 dB, and a phone speaker may not play them at all.
- **Rule:** `opengame-audio`: a person listens before shipping; loudness and harshness gates.
- **Change:** Daniel walks the venue on a phone with sound on and lists beds that are inaudible, too loud or clicking. Fix by editing `gainDb` (one line each) or crossfading the `TowerWind` loop by hand. No new code.
- **Impact:** L. **Effort:** S.

## Top 5

1. Finding 2, results win/lose sounds: impact H, effort S.
2. Finding 1, more distinct sounds: impact H, effort M (it unlocks findings 6 and 7).
3. Finding 3, shared hit punch on arcade scores: impact H, effort M.
4. Finding 4, pitch jitter and streak rise in `Sfx.play`: impact M, effort S.
5. Finding 6, claw reveal sound layer (after finding 1): impact H, effort S.

Next after these: finding 7 (pet equip), finding 8 (haptics), finding 9 (loading), finding 5 (sound mix).
