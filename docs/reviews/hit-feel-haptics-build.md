# Build note: hit-feel-haptics (R-0081)

Result: the shared punch, the haptics module and the calm-motion flag Builders finished them. The hitfeel spec (260 checks) and the clawreveal spec pass.

## What changed
- `Config.HitFeel`: punch sizes, hold limits, flash cap, haptic kinds and caps, the two attribute names.
- `GameFxRules`: `punchPlan`, `settleAP`, `calmMotion`, `hapticPlan`, `hapticGate` (all pure).
- `GameFx.punch(frame, strength, gameType, opts)`: shake and squash in whole art pixels. The squash changes the Size by whole AP and keeps the bottom edge. A big hit in a hold game holds 45 ms (Tower Stack 30 ms), then settles in 2 steps over 0.08 s. One low flash in `ArcadePalette.Sun`. Nothing waits: a timer restores the pose.
- `GameFx.nudge` now also gives back a squashed size, so a direct nudge after a punch leaves no squash behind.
- `UI.reducedMotion` now reads `GameFxRules.calmMotion(CalmMotion attribute, DevReducedMotion, device)`.
- `Haptics.tap(kind)` and `Haptics.setEnabled(on)` (the one switch). The `HapticsOff` attribute also stops taps. Studio only: `DevHapticsForce`, `DevHapticLast`, `DevHapticCount`.
- `ArcadeShell:score(points, at, dx, dy, opts)`: punch and tap. `opts.big`, `opts.other` (a pal's score: no hold, no tap).
- Big events: Mole Mallet gold, Basket Toss `points > C.Points`, Bottle Splash double, Tower Stack perfect. Bottle Splash and Bagel Tennis pal scores use `other`.
- `Results`: one "win" tap when `msg.tickets > 0`, also under calm motion.
- `WheelMenu`: at the "crack" cue (new `name` field in `ClawReveal.cues`) a tap and one small punch of the claw box, no flash. The calm branch taps "crack" too (no punch).

## Decisions and notes
- Spike (pack D8): not run. No Studio in this wave. `Haptics.play` tries `HapticEffect` first and falls back to `HapticService:SetMotor` on Touch. Both paths are in pcall.
- Mountain Racers has no `shell:score` call. The card skips it (not in the files list): no punch there.
- Under calm motion `GameFx.punch` returns at once. Pop digits and sound stay.
- 6 px margin at 750x381: not measured. Needs `measure-ui.luau` in Studio during a big punch.

## Unverified (needs Studio, a device or ears)
Motion strip of the punch. Squash look. Flash frame. 1g timing, 1h field inside panel, 4a and 4c on the device emulator, real phone buzz, claw crack strip.
