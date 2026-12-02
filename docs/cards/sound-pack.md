# Card pack: Sound pack (own sounds, result sounds, claw sounds, sound groups)
Slug: sound-pack · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0080
Lane: UI · Product lane: ui · Risk: normal

Build order: run this card BEFORE `docs/cards/hit-feel-haptics.md`. Do not run the two in parallel (shared files below).

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0080 | "now that you have the new opengame skills, could you do a full audit of the game and identify feature/ui/economy improvements that we can implement?" (approved proposal "P5 Sound pack") | 1. "8 to 10 new sounds from Pro Sound Effects or Daily Sounds, ids approved by Daniel". Check: Sfx spec; Daniel listens |
| R-0080 | (same) | 2. "Results play a win sound and a loss sound, and the count-up ticks". Check: results spec |
| R-0080 | (same) | 3. "The claw reveal has its own grab, motor and rarity sounds". Check: claw Studio check |
| R-0080 | (same) | 4. "Repeated sounds change pitch a little". Check: Sfx spec |

Sources: `docs/reviews/audit-2026-12-02-feel.md` findings 1, 2, 4, 5, 6, 7. The audit is a code reading: nobody has listened.

## Preferences and lessons applied
Brief slice of `docs/product/preferences/ui.md` (pasted; the two long arcade and aura bullets are shortened here, the full text is in that file):
- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. Build against `docs/ui/references/README.md` and name the patterns used.
- **Look at it before presenting it (2026-11-18).** Every ui build opens its own screenshots (three sizes) and fixes what it sees before reporting.
- **Centred, spaced, fun.** Measure centres in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code.
- **Phone landscape first.** 750x381 is the binding layout; also 401x778 and 1375x1032; use `scripts/studio/measure-ui.luau`.
- **Arcade game UI is retro (2026-11-04, 2026-11-13).** One pixel grid, one pixel scale; no smooth vector mixed in; every element has a function. (Shortened.)
- **The aura battle is a world scene (2026-11-12).** Not an arcade screen. (Shortened; not touched by this card.)
- **Keyboard keys (2026-11-13):** never Space as exit or confirm; Exit is X.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer`, contact sheet on three devices. A missing Studio means NOT VERIFIED.
- **Lessons that apply:** 2026-11-03, 2026-11-04, 2026-11-02 rows on HUD overlap, tooltips and button feedback.

Lessons (rows of `docs/quality-lessons.md`):
- 2026-11-01 "The arcade machines and assets still look like basic polygons, this doesn't look like a professional Roblox game": the sound layer must reach the bar of top Roblox games. One pop for a menu tap, a claw grab and a capsule crack is prototype quality.
- 2026-11-14 (motion beats): a motion beat "is not checked by one screenshot". This card adds no motion, so claw checks use timed `Sfx.play` logs, not a filmstrip.
- 2026-11-25 "copy that is true and clear": eyes-on review of every gate shot. The one UI change is a sound on `UI.closeButton`; a phone run at 750x381 confirms no layout change.
- No row in `docs/quality-lessons.md` names sound, Sfx or haptics by Daniel. The rules used come from the audit (`opengame-audio`) and CLAUDE.md: effects only from Pro Sound Effects and Daily Sounds (music only APM, none added). Flash-safe for children: this card adds no flash. Claw flash stays at most 3 a second.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash) | [x] one commit, 2026-12-01 (hash in the build report `docs/reviews/sound-pack-build.md`) |
| Code review (docs/reviews/sound-pack-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane (not needed) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/Sfx.luau` (SHARED with hit-feel-haptics only if that card later adds a `Sfx` call; claim it)
- `src/shared/Config.luau` (SHARED with hit-feel-haptics: new `Config.Sound` block here, `Config.HitFeel` there; also `Config.ClawReveal.Sounds`)
- `src/shared/SoundMix.luau` (new; name checked: absent)
- `src/shared/ResultSounds.luau` (new; name checked: absent)
- `src/shared/ClawReveal.luau` (SHARED with hit-feel-haptics: cue `name` there, `sound` and `stopAt` here)
- `src/client/WheelMenu.luau` (SHARED with hit-feel-haptics, large file)
- `src/client/Results.luau` (SHARED with hit-feel-haptics: win tap beside the win jingle)
- `src/client/UI.luau` (`closeButton` here; `reducedMotion` there)
- `src/client/Menus.luau`, `src/client/AmbientAudio.luau`
- `tests/specs/soundmix.spec.luau` (new), `tests/specs/resultsounds.spec.luau` (new), `tests/specs/clawreveal.spec.luau` (SHARED), `tests/specs/audiobeds.spec.luau`
- `scripts/studio/sound-check.luau` (new)
About 16 files. If the build runs long, split: slice 1 Sfx core, groups, jitter, Results, audition; slice 2 claw, equip, close.

## Acceptance criteria
1. [spec] (R-0080 c1) "8 to 10 new sounds from Pro Sound Effects or Daily Sounds, ids approved by Daniel". Sfx has the 10 names `UiTap`, `UiBack`, `RewardBig`, `LegendaryStinger`, `WinJingle`, `LoseSting`, `ClawMotor`, `ClawGrab`, `CapsuleCrack`, `Equip`. Each has an IDS id whose comment names "Pro Sound Effects" or "Daily Sounds", or a `Config.Sound.StandIns` entry that names an existing sound. The pack records Daniel's pick (A, B or stand-in) and date per row.
2. [spec] (R-0080 c2) "Results play a win sound and a loss sound, and the count-up ticks". `ResultSounds.plan`: WinJingle for tickets > 0; LoseSting for 0 tickets with the pool not spent; no open sound when the pool is spent; ticks on every 3rd step below `steps`, with rise; one catch when tickets > 0.
3. [spec] (R-0080 c3) "The claw reveal has its own grab, motor and rarity sounds". In Studio each rarity logs ClawMotor, ClawGrab, ClawMotor, CapsuleCrack, Collect in time order. Epic also logs RewardBig; Legendary also LegendaryStinger; Common and Rare no stinger. No two cues share a name except the two motor runs.
4. [spec] (R-0080 c4) "Repeated sounds change pitch a little". With no caller pitch, `SoundMix.pitch` is in [0.94, 1.06] and 100 rolls give at least 10 different values. A caller pitch is unchanged. `rise` adds 0.02 per repeat, stops at 1.2, resets to 1 after 0.8 s.
5. [spec] Three SoundGroups `Music`, `Sfx`, `Ambience` exist in `SoundService.Mix`. Each Sfx clone is in `Sfx`, each bed in `Ambience`. `setGroupVolume` clamps to 0..1; an unknown name does nothing.
6. [spec] Every new call and Config volume is at or under 0.6.
7. [ui] Calm motion keeps sounds: Results plays the open sound and the catch; the claw plays Pop plus the stinger (Epic, Legendary).
8. [spec] Skip and close stop the motor within 0.15 s. After a reveal no ClawMotor Sound stays in SoundService.
9. [ui] A pet wear plays Equip; a take-off plays UiBack; each `UI.closeButton` plays UiBack.
10. [ui] No visual flash is added. Claw flash stays at most 3 a second (flash-safe for children).
11. [spec] `AmbientAudio` makes no SoundGroup of its own. Bed volumes do not change (group defaults are 1).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 names exist, library comment or stand-in | L1 | `lune run tests/run soundmix` | `scripts/check.sh` output | done (spec green 2026-12-01) |
| 1 Daniel listens and picks | L6 manual | `scripts/studio/sound-check.luau` mode `audition` (phone speaker) | approvals table in this pack | todo |
| 2 results plan | L1 | `lune run tests/run resultsounds` | check output | done (spec green 2026-12-01) |
| 2 sounds play in a real result | L4 | `sound-check.luau` mode `results` (win, loss, spent pool) | `reports/<date>-sound-pack/results.json` | todo |
| 3 cue order per rarity | L1 | `lune run tests/run clawreveal` (extend A14) | check output | done (spec green 2026-12-01) |
| 3 claw Studio check, 4 rarities | L4 | `sound-check.luau` mode `claw` | `reports/<date>-sound-pack/claw.json` | todo |
| 4 jitter and rise | L1 | `lune run tests/run soundmix` | check output | done (spec green 2026-12-01) |
| 5 groups and routing | L1 + L4 | `soundmix` (clamp); `sound-check.luau` mode `groups` | `reports/<date>-sound-pack/groups.json` | todo |
| 6 volumes at or under 0.6 | L1 | `soundmix` (Config scan) | check output | done (spec green 2026-12-01) |
| 7 calm motion keeps sounds | L1 + L4 | `resultsounds` (reduced input); `sound-check.luau` with `DevReducedMotion` | `reports/<date>-sound-pack/claw.json` | todo |
| 8 motor stops on skip and close | L4 | `sound-check.luau` mode `claw` (skip at 1.2 s, close at 1.5 s, count after 0.3 s) | `reports/<date>-sound-pack/claw.json` | todo |
| 9 equip, unequip, close | L4 | `sound-check.luau` mode `menus` | `reports/<date>-sound-pack/menus.json` | todo |
| 10 no flash added | L1 | `lune run tests/run clawreveal` (existing flash checks) | check output | done (spec green 2026-12-01) |
| 11 beds unchanged | L1 | `lune run tests/run audiobeds` | check output | done (spec green 2026-12-01) |
| UI lane: nothing moved on phone | L4 | `scripts/studio/measure-ui.luau` at 750x381 | `reports/<date>-sound-pack/measure-ui.txt` | todo |

## Sound ids for Daniel
Daniel must approve every id by ear before the build ships it. Creator and length were checked with the public Creator Store details API (`apis.roblox.com/toolbox-service/v1/items/details`), first tested on 3 ids that `Sfx.luau` already uses (DailySoundsFX, ProSoundEffects, both verified creators). **Nobody has listened to any candidate.** The 11 existing ids and 6 beds count as verified.

| Name | Purpose | Where it plays | Candidate A | Candidate B | Creator | Length | Status |
|---|---|---|---|---|---|---|---|
| UiTap | light tap on a choice | `Menus.luau:619`, `:920`, Results tick | 106623224876186 "Tiny Click" | 9114215630 "Dvd Player Button 9 (SFX)" | A DailySoundsFX, B ProSoundEffects | A 0.2 s, B 0.9 s | creator verified by API |
| UiBack | close or go back | `UI.closeButton`, pet take-off | 138409154614452 "Toggle Click" | 80984744279155 "Fast Whoosh" | DailySoundsFX | A 0.3 s, B 0.9 s | creator verified by API |
| RewardBig | Epic stinger | claw reveal | 9116394545 "Magic Glows Soft Clusters Of Chiming Hits 1 (SFX)" | 9116394876 "... Hits 2 (SFX)" | ProSoundEffects | A 2.1 s, B 2.4 s | creator verified by API |
| LegendaryStinger | top moment | claw reveal Legendary extra | 9116395089 "... Chiming Hits 4 (SFX)" | 9116394756 "... Chiming Hits 3 (SFX)" | ProSoundEffects | A 2.9 s, B 3.9 s | creator verified by API |
| WinJingle | results open on a payout | `Results.show` | none found | none | none | none | NO CANDIDATE: stand-in `LevelUp` until picked |
| LoseSting | results open with 0 tickets, soft | `Results.show` | none found | none | none | none | NO CANDIDATE: stand-in `Stun` until picked |
| ClawMotor | toy crane moves | claw move, drop, lift, carry | 9120214801 "Toy Crane Small Servo Motor Buzzing Bursts 1 (SFX)" | 9120214849 "... Bursts 2 (SFX)" | ProSoundEffects | A 5.9 s, B 7.0 s | creator verified by API (risk: may sound like a drill) |
| ClawGrab | prongs close | grab step | 94604912061149 "Ratchet Wrench" | 9126136801 "Toy Projector Small Ratchety Plastic Motor T (SFX)" | A DailySoundsFX, B ProSoundEffects | A 0.9 s, B 1.4 s | creator verified by API |
| CapsuleCrack | capsule opens | crack step | 9117459499 "Plastic Cracking 5 (SFX)" | 9120293561 "Tupperware Lid 9 (SFX)" | ProSoundEffects | A 3.9 s, B 2.8 s | creator verified by API |
| Equip | pet put on | `Menus.luau:1241` | 131626394188859 "Mouth Pop" | 75223250925800 "Energy Charge Up" | DailySoundsFX | A 1.0 s, B 1.0 s | creator verified by API |

Count: 16 candidate ids with creator and length verified by API (8 rows). 2 rows have no candidate. 0 ids heard.
Search words for the 2 open rows (Creator Store, Audio, creator ProSoundEffects or DailySoundsFX): WinJingle "win", "level complete", "success", "glockenspiel", "music box"; LoseSting "fail", "power down soft", "slide whistle down", "toy horn".
Long clips (CapsuleCrack A 3.9 s, ClawMotor 5.9 s) are cut by a 0.15 s fade at the claw step end.
Daniel's picks (2026-12-02, "Build A, I listen"): candidate A for UiTap, UiBack, RewardBig, LegendaryStinger (PO: A, 2.9 s), ClawMotor, ClawGrab, CapsuleCrack, Equip. Daniel listens in Studio before a publish and names swaps.
Found by the builder 2026-12-01 (Creator Store search, creator ProSoundEffects, verified by the details API; not heard): WinJingle 9114898840 "Kazoo Fanfare 9 (SFX)" 2.5 s; LoseSting 9119198140 "Slide Whistle 4 (SFX)" 1.4 s (risk: the slide direction is unknown; if it rises, swap to Slide Whistle 1 id 9119197896, or set `Config.Sound.StandIns.LoseSting = "Stun"` and remove the id). The stand-ins `LevelUp` and `Stun` stay available through `Config.Sound.StandIns` (empty today).

## Sound groups (base for R-0083, not the panel itself)
- `Sfx.luau` makes folder `SoundService.Mix` with SoundGroups `Music`, `Sfx`, `Ambience` (the folder name avoids a clash with `SoundService.Sfx`).
- All 11 existing IDS and the 10 new names go to `Sfx`. The 6 BEDS go to `Ambience`. A bed with `kind = "music"` in `AudioBeds` goes to `Music` (none today; the group exists for R-0083).
- `AmbientAudio` stops making its own `VenueBeds` group. `Config.VenueAudio.GroupDb` (0 dB) moves into the bed level, so the volume does not change.
- Defaults: `Config.Sound.Groups = { Music = 1, Sfx = 1, Ambience = 1 }`. The current mix does not change.
- API R-0083 will call: `Sfx.setGroupVolume(group, value)` (clamp 0..1, value times the default), `Sfx.getGroupVolume(group)`, `Sfx.group(group)`, `Sfx.Groups = { "Music", "Sfx", "Ambience" }`.
- Saving the volumes after rejoin is R-0083. The `AmbienceOff` attribute stays.

## Hand-off
- Done: all 11 criteria built; 10 names in `Sfx.luau`; `SoundMix`, `ResultSounds`, three SoundGroups in `SoundService.Mix`; claw cues with motor stop; Results sounds; Equip, take-off and close sounds; `scripts/studio/sound-check.luau` written, not run. Specs: soundmix, resultsounds, clawreveal, audiobeds.
- Unverified: all ids by ear (Daniel); ClawMotor on a phone speaker
- Files held: none after the commit (claims released). `scripts/studio/README.md` has no row for `sound-check.luau` yet (not in the files list).
- Next session needs: this pack; `docs/cards/hit-feel-haptics.md` runs after
- Outstanding items: Backlog card "Daniel: pick WinJingle and LoseSting ids" (Needs Human); pet hop and sparkle at equip (audit finding 7, own card)

## Verdict
Needs decisions: the card is ready to approve once Daniel picks the sound ids.
1. 2 of 10 sounds (WinJingle, LoseSting) have no candidate; stand-ins `LevelUp` and `Stun` ship until Daniel or the PO picks from the Creator Store.
2. Daniel must listen to 8 rows (A or B) on a phone speaker; `ClawMotor` is the riskiest.
3. The three sound groups ship now at volume 1, so R-0083 only adds the sliders.

## Daniel to approve
- [ ] Q1 WinJingle and LoseSting: (a) pick from the Creator Store with the search words (recommended; stand-ins ship until then); (b) allow a short APM sting (APM is approved only for music, a 5 s sting is long).
- [ ] Q2 Listen to candidates A and B of 8 rows and pick one each (`sound-check.luau` mode `audition`).
- [ ] Pet equip gets the sound only. Hop and sparkle go to a later card (recommended).
- [ ] Three groups `Music`, `Sfx`, `Ambience`, all at volume 1 (recommended).
- [ ] Docs proposals D9 below.

## Conflicts for Daniel
- Cross-card: both cards edit `ClawReveal.cues` (this card adds `sound` and `stopAt`, hit-feel adds `name`) and `Results.luau` and `WheelMenu.luau`. Settled by build order: this card first; hit-feel-haptics rebases on it.
- The audit named `Config.ArcadeHud.NewSounds` as the stand-in home. It exists (`Config.luau:1802`, 6 names used by `GameFx.sound`) and stays untouched. Stand-ins for this card live in `Config.Sound.StandIns`.
- The `ui-designer` run adds a feedback map at `docs/ui/sound-pack.md` (no mockup: no screen changes). See "UI brief".

## Card spec
Condensed from the `game-designer` output (decisions D1 to D9 as written; Config and test text are in the sections above). Label: UI.

**Summary.** The game has 11 sounds. One cartoon pop plays for a menu tap, a claw grab and a capsule crack, and a loss is silent. This card adds 10 named sounds from the two approved libraries, gives results and the claw reveal their own sounds, adds a small pitch change on repeats and three SoundGroups.

**MDA.** Mechanic: each event class has its own short sound; repeats change pitch a little. Dynamic: the player hears what happened without reading. Aesthetic: the game feels finished. Needs: competence strong; autonomy grows with R-0083.

**Decisions.**
- D1 Names as in criterion 1. "Reward small" from the audit is not new: the ticket catch uses the existing `Collect`. The free slot goes to `ClawGrab` (criterion 3 asks for the claw's "own grab").
- D3 `Sfx.play(name, volume?, pitch?, opts?)`: no pitch gives `1 ± 0.06`. A caller pitch stays exact (`BumperBump` keeps 0.6). `opts.rise` adds 0.02 per repeat to 10 steps, with no jitter, reset after 0.8 s. Maths in pure `src/shared/SoundMix.luau` (`pitch`, `rise`). Only the Results tick uses `rise` here.
- D5 `Config.ClawReveal.Sounds = { Grab = "ClawGrab", Motor = "ClawMotor", Crack = "CapsuleCrack", Pop = "Collect", Epic = "RewardBig", Legendary = "LegendaryStinger" }`. `ClawReveal.cues(plan)` gives `{ t, sound, stopAt? }`: Motor from move start to grab; Grab at `grab.from + 0.13*factor`; Motor again from lift to carry end; Crack at `crack.from + anticipation`; Legendary at `extra.from`; Pop at `pop.from`; Epic stinger at `pop.from` for Epic only. Common and Rare get no stinger and no "miss" sound. `WheelMenu` stops the motor with `Sfx.stop(handle, 0.15)` at `stopAt`, on Skip and on close. Skip plays Pop plus the stinger. Calm motion plays Pop plus the stinger (silent today). Volumes: `MotorVolume` 0.35, `StingerVolume` Epic 0.55, Legendary 0.6.
- D6 `ResultSounds.plan({ tickets, done, steps, reduced })` returns `{ open = { name, volume }?, ticks, catch }`. WinJingle 0.5 when tickets > 0 (same `won` as `Results.luau:53`); LoseSting 0.35 when 0 tickets and pool not spent; no sound when the pool is spent ("Done for today" is not a loss). Tick `UiTap` 0.25 with rise on steps where `k % 3 == 0` and `k < steps`. Catch `Collect` 0.5 once when the flying tickets land (end of count in calm motion). Replaces the `Point` at `Results.luau:279`. Calm motion drops ticks.
- D7 Equip plays at `Menus.luau:1241` (`Equip` 0.5); take-off plays `UiBack`.
- D8 Flash safety: no visual change in this card.
- Config: `Config.Sound = { BaseVolume = 0.6, MinGap = 0.05, PitchJitter = 0.06, RiseStep = 0.02, RiseMaxSteps = 10, RiseResetSeconds = 0.8, Groups = {...1}, StandIns = { WinJingle = "LevelUp", LoseSting = "Stun" }, Results = { WinVolume = 0.5, LoseVolume = 0.35, TickVolume = 0.25, TickEvery = 3, CatchVolume = 0.5 }, EquipVolume = 0.5 }`; `Config.ClawReveal` adds `MotorFadeSeconds = 0.15`, `MotorVolume = 0.35`, `StingerVolume`. `Sfx.luau` reads `BaseVolume` and `MinGap` from Config.

**Ethics check.** All pass. The lose sting is soft and plays only for a real zero. A spent pool plays none. Common and Rare hear no "almost" sound. Stingers are local, at or under base volume and 3 s or shorter. Odds, caps and payouts do not change.

**Metrics.** Claw Skip rate (up more than 10 points means the motor is annoying). Results time to close (median up more than 1 s means the jingle holds players). After R-0083, share who lower `Sfx` (over 15 percent means too loud). Wheel spins per player as an ethics guard.

**Checked against src.** Nothing is built. `Sfx.play` has no jitter or group. `Results.luau:278-280` plays one `Point` on a win. `Config.ClawReveal.Sounds` still holds `BrickPop` for Grab and Crack. (No `git log` was possible: no Bash tool.)

## UI brief
Feedback map only, no mockup (no screen changes). `ui-designer` writes `docs/ui/sound-pack.md`: the sound, motion and reward map for Results and the claw reveal, with the sibling table and the quality score. The only UI-surface change is a sound on `UI.closeButton`. Mockup: none.

## Economy check
No economy change. Payouts, caps and pools do not change.

## Proposed docs/design.md changes
Add a short "Sound" section:
1. Effects come only from Pro Sound Effects and Daily Sounds, music only from APM Music. Daniel approves each new id by ear.
2. Three groups (Music, Sfx, Ambience); the player sets each (R-0083).
3. A sound without a pitch varies by about 6 percent.
4. Rare-moment sounds play only for the winner, at or under base volume. There is never a "near miss" sound.
5. Calm motion keeps sounds and drops motion.

## Trello description (paste-ready)
Sound pack (R-0080). Add 10 named sounds (Pro Sound Effects and Daily Sounds only), win and lose sounds with count-up ticks in Results, claw grab, motor, crack and rarity sounds, pitch jitter, and three SoundGroups (Music, Sfx, Ambience) for the R-0083 settings panel.
Criteria: 10 sounds with ids Daniel approved; results win, lose and ticks; claw cues per rarity; repeats vary pitch about 6 percent; flash cap stays 3 a second.
2 ids (WinJingle, LoseSting) have no candidate yet.
Pack: `docs/cards/sound-pack.md`. UI feedback map: `docs/ui/sound-pack.md`. Run before hit-feel-haptics.

## Decisions 2026-12-02

Daniel: "Build A, I listen (Recommended)": candidate A ships for the 8 rows; Daniel listens in Studio before a publish and names swaps. WinJingle and LoseSting: the builder searches Pro Sound Effects and Daily Sounds; stand-ins LevelUp and Stun until found. PO: LegendaryStinger A (2.9 s); catch sound on onLand; per-cue volumes replace the hard-coded 0.6; UiBack 0.5 via Config.Sound.CloseVolume and the docs updated.
