# Card pack: Hit feel and haptics (shared hit punch, phone haptics, calm-motion flag)
Slug: hit-feel-haptics · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0081
Lane: UI · Product lane: ui · Risk: normal

Build order: run this card AFTER `docs/cards/sound-pack.md`. Do not run the two in parallel (shared files below).

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0081 | "now that you have the new opengame skills, could you do a full audit of the game and identify feature/ui/economy improvements that we can implement?" (approved proposal "P6 Hit feel and haptics") | 1. "The arcade games use one shared hit punch: small shake, squash and a short pause on a big hit". Check: GameFx spec; Studio motion capture |
| R-0081 | (same) | 2. "Phones vibrate on a hit and a win where HapticService is supported". Check: Studio device check |

PO constraint: the punch honours a calm-motion setting. R-0083 adds the switch; this card defines the flag it reads. Sources: `docs/reviews/audit-2026-12-02-feel.md` findings 3 and 8 (and 6 for the claw punch). The audit is a code reading: nobody has felt it.

## Preferences and lessons applied
Brief slice of `docs/product/preferences/ui.md` (pasted; the two long arcade and aura bullets are shortened, full text in that file):
- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges. Build against `docs/ui/references/README.md`.
- **Look at it before presenting it (2026-11-18).** Every ui build opens its own screenshots (three sizes) and fixes what it sees before reporting.
- **Centred, spaced, fun.** Measure centres in Studio; phone landscape; "would a 10-year-old want to tap it".
- **Phone landscape first.** 750x381 is the binding layout; also 401x778 and 1375x1032; `scripts/studio/measure-ui.luau`.
- **Arcade game UI is retro (2026-11-04, 2026-11-13).** One pixel grid and one pixel scale; no smooth vector, gradients or soft shadows mixed in. (Shortened.) This binds the squash: whole art pixels only.
- **The aura battle is a world scene (2026-11-12).** Not touched. (Shortened.)
- **Keyboard keys (2026-11-13):** never Space as exit; Exit is X.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer`, contact sheet on three devices. Missing Studio means NOT VERIFIED.

Lessons (rows of `docs/quality-lessons.md`):
- 2026-11-14 (motion beats): a motion beat "is not checked by one screenshot: record it with the filmstrip ... A strip sees about one frame a second and nothing in the first 0.7 s of a beat, so name what it missed; it never proves that something feels good." The punch is a motion beat: the strip shows shake and squash, the trace and timing file show the 35 ms flash and the 45 ms hold.
- 2026-11-13 "It should be consistently pixelated - as should other arcade games.": the shake and squash move in whole art pixels (AP = 3 px).
- 2026-11-01 "doesn't look like a professional Roblox game": one shared punch gives every arcade game the same feel.
- 2026-11-25 eyes-on gate: the punch is checked on a motion strip for each beat.
- No row names haptics or shake from Daniel. Rules used: `opengame-game-feel` (hit-stop 30 to 60 ms, never in timing games; reduced motion drops motion) and the child flash rule: at most 3 flashes a second, never white, low alpha.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Built (commit hash) | [x] see the build note `docs/reviews/hit-feel-haptics-build.md` |
| Code review (docs/reviews/hit-feel-haptics-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane (not needed) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/shared/GameFxRules.luau` (`punchPlan`, `calmMotion`, `hapticPlan`)
- `src/client/GameFx.luau` (`punch`)
- `src/client/Haptics.luau` (new; name checked: absent)
- `src/client/UI.luau` (`reducedMotion` only; SHARED with sound-pack, which edits `closeButton`)
- `src/client/ArcadeShell.luau` (`score` opts)
- `src/client/Games/MoleMallet.luau`, `BasketToss.luau`, `BottleSplash.luau`, `TowerStack.luau`, `SpellVolley.luau`, `_Template.luau` (comment only)
- `src/client/Results.luau` (win tap; SHARED with sound-pack)
- `src/client/WheelMenu.luau` (crack tap and punch; SHARED with sound-pack, claim late and keep small)
- `src/shared/ClawReveal.luau` (cue `name`; SHARED with sound-pack)
- `src/shared/Config.luau` (new `Config.HitFeel`; SHARED with sound-pack)
- `tests/specs/hitfeel.spec.luau` (new; name checked: absent), `tests/specs/clawreveal.spec.luau` (SHARED)
- This card does not touch `Sfx.luau`.

## Acceptance criteria
1. [spec] (R-0081 c1) "The arcade games use one shared hit punch: small shake, squash and a short pause on a big hit".
   - 1a `GameFxRules.punchPlan("small", g, h)`: shake 3 px, squash 1 AP of `h`, hold 0, flash 0, every arcade game.
   - 1b "big" in a hold game: shake 6 px, squash 2 AP, hold 45 ms (always 30 to 60), flash alpha 0.18 (never above 0.25).
   - 1c Hold is 0 for FizzFloat, RunEscape (Runner), MountainRacers (Racer), Snake, SnackDrop, SpellVolley and BrickBuddies, both strengths.
   - 1d A big hit less than 0.6 s after a hold gets no hold. A big hit less than 1 / `MaxFlashHz` s after a flash gets no flash (flash-safe: at most 3 a second).
   - 1e The flash colour is the `ArcadePalette.Sun` token, never white or a raw colour.
   - 1f Only four events pass "big": MoleMallet:283 (gold), BasketToss:339 (`shot.points > C.Points`), BottleSplash:315 (double), TowerStack:262 (perfect). All other `shell:score` calls are "small".
   - 1g [ui] `GameFx.punch` never yields (under 1 ms), so sim and input never wait.
   - 1h [ui] At 750x381 the field stays inside its panel through a big punch.
2. [ui] Under calm motion a score has no shake, squash, hold or flash. Pop digits and sound stay.
3. [spec] `GameFxRules.calmMotion(choice, dev, device)`: (nil,false,false)=false; (nil,false,true)=true; (true,any,any)=true; (false,false,true)=false; (nil,true,false)=true.
4. [spec] (R-0081 c2) "Phones vibrate on a hit and a win where HapticService is supported".
   - 4a `Haptics.tap` makes no engine call and raises no error with no touch, no support, `HapticsOff` true, or inside the 0.12 s gap.
   - 4b `hapticPlan` never returns strength above 0.6 or length above 0.15 s.
   - 4c An own score taps "hit" or "big"; a win result taps "win" once; a claw crack taps "crack". A pal's score, a loss, a near-miss and a menu do not tap.
   - 4d The crack tap is the same for every rarity.
5. [ui] At the crack cue the claw box punches once, no flash, no hold. Claw flashes stay at most 3 a second.
6. [spec] `GameFx.luau` and `Haptics.luau` never reference `CurrentCamera`. Bumper Drive keeps "no camera shake" and gets no punch.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1a small punch plan | L1 | `lune run tests/run hitfeel` | `scripts/check.sh` output | L1 pass (hitfeel spec) |
| 1b big plan and caps | L1 | `lune run tests/run hitfeel` | check output | L1 pass (hitfeel spec) |
| 1c no hold in timing games | L1 | `lune run tests/run hitfeel` | check output | L1 pass (hitfeel spec) |
| 1d hold gap and flash gap | L1 | `lune run tests/run hitfeel` | check output | L1 pass (hitfeel spec) |
| 1e flash colour is a token | L1 | `hitfeel`, `venuepalette` | check output | L1 pass (hitfeel spec) |
| 1f big at the four events | L4 | `scripts/studio/motion.luau` BEAT `punch-towerstack`, `punch-fizzfloat` plus filmstrip on `Play` | `docs/reviews/hit-feel-haptics-playtest/punch-*.strip.png`, `*.trace.txt` | todo |
| 1g punch never yields | L4 | `execute_luau` (Client) timing `GameFx.punch` with `os.clock` | `.../punch-timing.txt` | todo |
| 1h field inside panel on phone | L4 | `scripts/studio/measure-ui.luau` at 750x381 during a big punch | `.../measure-ui.txt` | todo |
| 2 calm motion drops motion | L4 | set `CalmMotion` true, score in Tower Stack, trace: `Play` position and size do not change | `.../calm.trace.txt` | todo |
| 3 calm-motion table | L1 | `hitfeel` | check output | L1 pass (hitfeel spec) |
| 4a gates, no error | L1 + L4 | `hitfeel`, then desktop and phone emulator: read `DevHapticCount` | `.../haptics-devices.txt` | L1 part pass; L4 todo |
| 4b caps | L1 | `hitfeel` | check output | L1 pass (hitfeel spec) |
| 4c call sites | L4 | phone emulator with `DevHapticsForce`: score, win, lose, claw; read `DevHapticLast`, `DevHapticCount` | `.../haptics-devices.txt` | todo |
| 4d crack same for all rarities | L1 | `hitfeel` | check output | L1 pass (hitfeel spec) |
| 5 claw punch, flash cap | L1 + L4 | `lune run tests/run clawreveal`; motion capture `claw-crack` | `.../claw-crack.strip.png` | L1 part pass; L4 todo |
| 6 no camera reference | L1 | `hitfeel` (reads the two files) | check output | L1 pass (hitfeel spec) |
| Real phone buzz | L6 manual | Daniel feels it on a phone | Backlog card "Daniel: feel the arcade haptics on a phone" | todo |

What the checks prove: the strip (about 15 fps) shows shake and squash, not the 35 ms flash or the exact 45 ms hold (the trace and timing file do). The device emulator proves the code path runs on touch and not on desktop. It cannot prove a phone vibrates or how it feels.

## Design details (from the `game-designer` spec, D1 to D12)
- D1 `GameFx.punch(frame, strength, gameType)` uses pure `GameFxRules.punchPlan`. `ArcadeShell:score` calls it where it calls `GameFx.nudge` now, so every scoring arcade game gets it. Direct `GameFx.nudge` calls stay (BrickBuddies 253, RunEscape 273, SpellVolley 184).
- D2 "small" (default): shake 1 AP (3 px), squash 1 AP, no flash, no hold. "big": shake 2 AP, squash 2 AP, one flash, hold only in `HoldGames`. Squash is a `UIScale`; scale = 1 - n*AP/height so the height changes by whole AP.
- D4 The "pause" is a 45 ms hold of the punched pose (clamped 30 to 60), then it settles in 2 steps over 0.08 s. The sim, rendering, input and `ctx.sendArcade` never stop, because the server replays these games from inputs. At most one hold in 0.6 s. `HoldGames` = MoleMallet, BasketToss, BottleSplash, TowerStack.
- D5 Flash: big hit only, one frame (0.035 s) of an overlay in `ArcadePalette.Sun`, alpha 0.18 (cap 0.25), at most one per 0.34 s (`Config.GameShell.MaxFlashHz`).
- D6 `ArcadeShell:score(points, at, nudgeX, nudgeY, opts)`, `opts = { big?, other? }`. Old 4-argument calls still work. `other = true` (BottleSplash:296 when not `mine`, SpellVolley:287 for the opponent) gets the visual punch only: no haptic, no hold.
- D7 Calm motion: `UI.reducedMotion()` becomes `GameFxRules.calmMotion(choice, dev, device)`. `choice` = LocalPlayer attribute `CalmMotion` (true, false, nil); `dev` = Studio-only `DevReducedMotion`; `device` = `GuiService.ReducedMotionEnabled`. If `choice ~= nil` it wins, then `dev`, then `device`. R-0083 only sets the attribute (the server sets it from the saved profile at join and on change). No game changes later. Same model as `CameraDirector`.
- D8 `src/client/Haptics.luau`, `Haptics.tap(kind)`, kind "hit", "big", "win", "crack". Gates in order: attribute `HapticsOff == true` (R-0083 sets it), `UserInputService.TouchEnabled`, support (cached, `pcall`), rate gap. Path: a `HapticEffect` (Type Custom, 2-key waveform); fallback `HapticService:SetMotor(Touch, Small, strength)` only if `IsVibrationSupported(Touch)` and `IsMotorSupported(Touch, Small)`. Roblox marks `HapticService` deprecated toward `HapticEffect`, and the docs do not say how `Touch` behaves on phones. Build step 1 is a spike: print what both report on the Studio emulator and record it here. Studio only: `DevHapticsForce` skips the support gate; each tap sets `DevHapticLast` and `DevHapticCount` on LocalPlayer.
- D9 Haptics are light and follow their own switch, not calm motion (a vibration is not on-screen motion). hit 0.25 for 0.03 s, big 0.4 for 0.06 s, crack 0.4 for 0.06 s, win 0.5 for 0.12 s. Caps 0.6 and 0.15 s, gap at least 0.12 s. No haptic on loss, near-miss, menu, shop, purchase or wheel spend.
- D10 Call sites: `ArcadeShell:score`; `Results.luau:278` "win" once when `won` (`msg.tickets > 0`), also in calm motion; `WheelMenu.luau:1065-1078` "crack" (`ClawReveal.cues` gets a `name` field), same strength for all rarities so a paid random reveal does not buzz harder for a Legendary. Also `GameFx.punch(clawBox, "small", nil, { flash = false })` at the crack cue (audit finding 6).
- D12 `GameFx.punch` moves a GuiObject only. Bumper Drive keeps "no camera shake".
- Config: new `Config.HitFeel` with `Punch.Small`, `Punch.Big`, `SettleSeconds` 0.08, `SettleSteps` 2, `HoldMinMs` 30, `HoldMaxMs` 60, `HoldGapSeconds` 0.6, `FlashMaxAlpha` 0.25, `FlashSeconds` 0.035, `HoldGames`, `Haptics.Kinds`, `Haptics.MinGapSeconds` 0.12, `MaxStrength` 0.6, `MaxSeconds` 0.15, `CalmMotionAttribute = "CalmMotion"`, `HapticsOffAttribute = "HapticsOff"`. `Config.ArcadeHud.NudgePx` and `NudgeSeconds` stay.
- Risks: (1) real-phone support for `HapticEffect` or `Touch` is unknown; only a real phone proves AC 4. (2) A `UIScale` below 1 can soften the pixel art for about 0.1 s; fallback is shake only plus a 1 AP `Size` squash. (3) On a slow phone the 45 ms hold can look like lag; `HoldMs = 0` turns it off. (4) The `score` signature change must keep 4-argument calls working. (5) `WheelMenu` is large and shared: claim late.
- Ethics check: all pass. No tap or punch on loss, near-miss, shop or wheel spend. Payouts and caps do not change. Presentation only. Flashes below 3 a second, never white, low alpha.
- Metrics: rounds per arcade seat; share who turn haptics off after R-0083 (over 20 percent means lower the hit strength); share with calm motion on (over 10 percent means review the punch size); client frame time p95 in Tower Stack and Mole Mallet (up more than 1 ms means pool the flash overlay and `UIScale`).

## Hand-off
- Done: Config.HitFeel; GameFxRules (punchPlan, settleAP, calmMotion, hapticPlan, hapticGate); GameFx.punch; Haptics (setEnabled, tap); ArcadeShell:score punch and tap; five games; Results win tap; claw crack tap and punch; hitfeel spec.
- Unverified: real-phone vibration (Daniel); `UIScale` softness (ui-reviewer on the strip)
- Files held: none after the commit
- Next session needs: this pack; `docs/cards/sound-pack.md` must be built first
- Outstanding items: Backlog "Daniel: feel the arcade haptics on a phone" (Needs Human); gamepad rumble (new card); R-0083 reads `CalmMotion` and `HapticsOff`

## Verdict
Needs decisions: ready to approve once Daniel answers three questions, with the sound-pack card built first.
1. The punch lives in `ArcadeShell:score`, so every arcade game gets it at once. Only four big events add a 45 ms hold, never in a timing game.
2. Calm motion is one flag (`CalmMotion` attribute, else the device setting). R-0083 only sets it.
3. Only a real phone can prove the vibration. HapticService is deprecated toward HapticEffect, so build starts with a spike.

## Daniel to approve
- [ ] Q1 Haptics on by default on phones at light strengths, with the R-0083 off switch (recommended: yes).
- [ ] Q2 Calm motion does not mute haptics; they have their own switch (recommended: separate).
- [ ] Q3 Gamepad rumble goes to a later card (recommended: yes).
- [ ] Docs proposals below.

## Conflicts for Daniel
- Cross-card: shares `Config.luau`, `UI.luau`, `Results.luau`, `WheelMenu.luau`, `ClawReveal.luau` and `clawreveal.spec.luau` with sound-pack. Settled by build order (sound-pack first). The two `Sfx`-style files do not overlap: this card never edits `Sfx.luau`.
- The request said GameFx spec covers the punch; the designer put the pure logic in `GameFxRules` (`hitfeel.spec`), because `GameFx` needs Studio. Accepted.
- `ui-designer` adds a feedback map at `docs/ui/hit-feel-haptics.md`, no mockup (no screen changes).

## Card spec
The `game-designer` spec D1 to D12 is in "Design details" above, as written and condensed. Label: UI. Summary: today a score is a sound, pop digits and a 3 px nudge; nothing moves like an impact and phones do not vibrate. This card adds one shared punch to `ArcadeShell:score` and a `Haptics` module, and defines the two flags R-0083 sets. Checked against src: nothing built (no `Haptic` or `punch` in `src`, no `hitfeel` spec). `ArcadeShell.luau:354` `score` is the one shared place for a score. `BumperDrive.luau:11` "no camera shake" stays.

## UI brief
Feedback map only, no mockup (no screen, layout or copy changes). `ui-designer` writes `docs/ui/hit-feel-haptics.md`: the event-to-feedback map (shake, squash, hold, flash, sound, haptic) per arcade game and for Results and the claw crack, with calm-motion behaviour. The `ui-reviewer` judges the motion strips against rubric A1 (retro read) and R7 (same game).

## Economy check
No economy change. Presentation only: no sim, input or payout reads `Config.HitFeel`.

## Proposed docs/design.md changes
- (a) Every arcade score uses one shared punch from `ArcadeShell`. A hold occurs only on a big hit in Mole Mallet, Basket Toss, Bottle Splash and Tower Stack, never in a timing game, and it never stops the sim or input.
- (b) Calm motion is one flag: the `CalmMotion` player attribute, then the device Reduced Motion. `UI.reducedMotion()` is the only reader games use.
- (c) Phone haptics are light and only for good moments (hit, crack, win). They have their own off switch.
- (d) Note for R-0083: route `CameraDirector.reducedMotion()` through `UI.reducedMotion()` too, so calm motion also gives still camera shots.

## Trello description (paste-ready)
Hit feel and haptics (R-0081). One shared `GameFx.punch` in `ArcadeShell:score`: whole-pixel shake and squash, a 45 ms hold and one low flash on four big events (never in timing games). `Haptics.tap` gives light phone taps on a hit, a claw crack and a win. A `CalmMotion` attribute (R-0083 sets it) drops the motion.
Criteria: shared punch; phone haptics where supported; calm motion honoured; flash at most 3 a second.
Pack: `docs/cards/hit-feel-haptics.md`. UI feedback map: `docs/ui/hit-feel-haptics.md`. Run after sound-pack.

## Decisions 2026-12-02

PO: squash by whole-pixel Size, bottom-anchored (not UIScale); Tower Stack hold 30 ms; ArcadeShell:score replaces nudge with punch; 6 px margin at 750x381; Racer gets a score call or is skipped with a note. Haptics on by default on phones; calm motion does not mute haptics; gamepad rumble later (Backlog).
