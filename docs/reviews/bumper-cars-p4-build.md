# Build note: bumper-cars P4, the client drive, feel and HUD (R-0044)

Owner `bumper-p4-drive` · 2026-11-18 · pack `docs/cards/bumper-cars.md` · UI brief `docs/ui/bumper-cars.md` · Sonnet. Commits: `ca6ca02` (offline half), `c7544ab` (Studio fixes), and `060fbfe` (the tint fix, scenario line, this note, the pack rows). Place saved to Roblox as **version 661** (not published). Backup `backups/venue-2026-11-18-154140.json` (git-ignored), fingerprint `7079 parts=4556 stations=64 hash=895125479`, the same as P3's.

## What was built

- `src/client/BumperDrive.luau` (client, started from `Main.client`): while the local player sits in a `BumperCar`'s VehicleSeat it adds a `LinearVelocity` (plane mode, force `AssemblyMass x ForceAccel`) and an `AlignOrientation` (upright, following the heading) to the puck and sets them every `PreSimulation` from `BumperRules.driveTarget(seat.ThrottleFloat, seat.SteerFloat)` (input is read as 0 while `GuiService.MenuIsOpen`). A contact with another car (`Touched`) or the rail (the car's position against `BumperRules.railNormal`, because the venue's rail parts do not report touches) is read from the speed of the last four frames, so it is the speed BEFORE the engine's own bounce, and answered with `BumperRules.bounce` (reflect, kick, a yaw wobble, 0.3 s pair cooldown, `MaxBumpSpeed` cap), the thud, and one burst from a single pooled `ParticleEmitter` (at most 4 a second; spectators within 80 studs get sparks from the cars' own contacts). FallingDown and Ragdoll are off while seated. Exit: the HUD button, the X key and gamepad B (`ContextActionService`, high priority, sinks), plus the engine's Jump; all call one `exitRide` (`Humanoid.Sit = false`). No remote, no Net require.
- HUD, built from `src/shared/BumperHudLayout.luau` (pure): the Exit button (112x44, 140x55 on a tablet with touch; `UI.chunkyButton` in the battle Leave's quiet violet, glyph and word as one centred row: drawn door, `X` key cap, or red `B` disc), the first-ride hint (touch: stick and car; keyboard: WASD, arrow caps and car; gamepad: stick, RT/LT and car; 4 s, pop in, the stick's knob nudging at 0.5 Hz, fade; once a session) and the set-down toast ("Parked up. Hop back in!" / "Car back in its bay.", 3 s, from the player attribute `BumperNotice` the server already sets). All three are `RideHud` / `RideToast` ScreenGuis made on demand and destroyed after. Reduced motion turns the tweens off (`UI.reducedMotion`).
- `UI.keyCap(parent, text, opts)` (new, in `UI.luau`); `DrawnIcons` kinds `exit`, `car`, `stick`; `Icons.exit`; `Sfx.BumperBump` (a stand-in, see Findings 1); `HudStepAside` state `riding` (the Earned-today bar and the Aura chip wait while Exit takes their column, see Findings 2); Config keys under `Config.BumperCars` only (drive, HUD sizes, `SeatLift`, `BumpPitch`, `BounceTestSpeed` ...).
- Studio-only test hooks in `BumperDrive` (behind `RunService:IsStudio()`): player attributes `DevBumperKind`, `DevBumperHint`, `DevBumperToast`, `DevBumperThrottle` / `DevBumperSteer` (the engine writes the seat's throttle itself, so a check cannot) and the read-outs `DevBumpCount`, `DevBumpLast`.
- Server (`BumperCarService`, the P3 review's Minors and findings): see "Findings closed".
- `Main.server.luau`, `DevCommands`, the venue code: not touched (no new wiring was needed). No Net remote, no DataService, ShopService or payout touch: Risk stays normal.

## Findings closed (from `bumper-cars-p3-build.md`)

| P3 finding | Result |
|---|---|
| 4 strikes `outside` with an idle driver | **Reproduced and fixed, with two causes.** (a) `Seat:Sit` from the boarding deck drags the whole unanchored car to the avatar (the puck read `(-82, 1.95, -126)`, the deck spot) and the 5 Hz check then struck it back to the nearest inside point. The server now puts the character on the seat just before it sits it (`Config.BumperCars.SeatLift`). (b) The end bays' cars stood 2 studs from the side rails with a puck of radius 2.8, so they overlapped the rail: `BumperRinkPlan` keeps a car's centre 3.2 studs from the rail (cars 1 and 6 moved 1.2 studs in the plan and in the saved place). After both: a 70 s drive with 8 bumps had no strike. |
| 1 (lift of the puck with a driver) | The seated puck now sits at 0.85 to 0.86 (rest 0.86); the 1.28 of P3 came from the same drag. |
| 3 quick unseat race | **Did not reproduce.** Server-side `Sit = false` at 0.05, 0.15 and 0.30 s after the sit: all six bays `free` with the prompt on 5 s later (all three times). Not tried: a client-side unseat in the same window. |
| 7 a rebuilt car takes car 1's tint | **Fixed and checked in Studio** (cars 4 and 6 destroyed: Body and Glow colour and the `Tint` attribute equal their old ones). The first fix read the colour in `Destroying`, where the children are already gone; the colours are now noted when a car is wired and at each drive. A scenario line covers it. |
| Review Minor: inline `speed = 12` | `Config.BumperCars.BounceTestSpeed`. |
| Review Minor: `bounceTest` on a destroyed car | Guarded (`.Parent` checks, the bays are put back whatever happened). |
| New: the puck's own `UpVector` is horizontal | The puck is a cylinder built on its end (a quarter turn about Z), so `puck.CFrame.UpVector.Y` is 0 for a correct car: the 5 Hz check would have called every car "tipped" once the false `outside` was gone. `checkCar` reads the Seat's up; `strike` and `bounceTest` keep the puck's quarter turn when they move a car (a bare `CFrame.new(...)` laid the cylinder on its side). The test fakes now build the puck as the world does and move welded parts with a model's `PivotTo`, so the L2 scenario sees all of it (it failed first, then passed). |

Left (not done here, each a Backlog card): the dress module's `KEEPOUT_HEIGHT`, `BENCH_SPOTS`, `BIN_SPOT` inline numbers and `ensure` treating any existing folder as complete (`BumperRinkDress`, not in this phase's scope); the Players-group dependency of the keep-out (review Minor 1); a spec for `clearStaleWeld`.

## Checks

| What | Result |
|---|---|
| `scripts/check.sh` | green at each commit (about 220,200 checks). New: `bumperhudlayout` (613 checks), `railNormal` block in `bumperrules`, `riding` block in `hudstepaside`, the tint and quarter-turn lines in `bumpercars.scenario`. |
| Drive (Studio, playtest, car 2 from the deck, `DevBumperThrottle = 1`) | 80% of `MaxSpeed` (16) at 0.5 s, 20.0 studs/s at 0.6 s; the puck stays upright (axis vertical, `RightVector.Y` 1.00) and at y 0.85 to 0.86. |
| Bumps | car against a parked car: closing 8.9 to 19.4, out speed up to 26.0; car against the rail: closing 18.9, out (25.3, 5.9). 8 bumps in 7 s; the fastest horizontal speed seen 26.0 = `MaxBumpSpeed`, never above. |
| Exit | `Humanoid.Sit = false` from the client: the seat is clear 0.06 s later, the character stands on the bay's deck spot (z -126), `RideHud` removed. `X` and `ButtonB` are bound (`GetAllBoundActionInfo`); the key press and the Exit button press were not made (no input allowed): they call the same `exitRide`. |
| Idle release | a car left alone for the 60 s: `lastExit = idle`, the bay free again (seen once, by accident, in the first run). |
| HUD geometry in Studio (`AbsolutePosition`, `ScreenGui` size from the playtest) | 750x323: Exit (12,64) 112x44, hint touch (284,84) 182x96, keyboard (280,84) 346x96, toast (225,84) 300x48. 401x720: Exit (12,156), hint (109,216), toast (50,156). 1375x974: Exit (12,75) 140x55, hint (573.5,116) 227x120. The same numbers are asserted by the spec. |
| Console | only the Rojo plugin's ContentId warning, in every run. |
| Sync | Rojo was down; scripts pushed through the receiver's `/src` route (`BumperDrive` is a new ModuleScript in `StarterPlayerScripts.Client`). Studio equals the repo for the 12 files of this phase; the full hash compare was not saved to a file (the output went to the session). |

## What I saw (captures in `docs/reviews/bumper-cars-p4-build/img/`, opened with the Read tool; the viewport is the device simulator's, the game view is the rink from the seat)

- `pl-touch-hint.jpg` (750x381): Exit sits under the gold counter with an 8 px gap and the door glyph and word centred in it; the 182 px hint card is centred in the slot under the doors row with a drawn thumbstick (ring, four arrow heads, lime knob) and the car; the thumbstick and jump button are clear below. The car picture is a rounded lime square in a white ring and reads weakly as a car.
- `pl-keyboard-hint.jpg` (after the fix): X key cap and word in Exit; the 346 px card holds W A S D, the four arrow caps and the car, and now stands 8 px right of the Goals door instead of over it (it was 202 to 548, centred, in the first capture and covered Goals).
- `pl-gamepad-hint.jpg`: red B disc in Exit; stick, a lime RT and a violet LT, the car. **Taken before the fix**: the 262 px card is over the Goals door here; the layout now moves it to x 280 (spec), not looked at again.
- `pl-toast-idle.jpg`: Exit is gone and the pill reads "Parked up. Hop back in!" centred under the doors row. **Taken before the fix**: it touches the Goals badge; the layout now moves it right to x 280 (not looked at again).
- `pl-touch-driving.jpg`: Exit alone under the counter, nothing else of ours on screen; the Earned-today bar is gone from that column.
- `pp-touch-hint.jpg` (401x778): Exit at the left under the two door rows (y 156), the hint card centred under it; the player's name plate shows through between them.
- `pp-toast-strikes.jpg`: "Car back in its bay." centred under the door rows, 8 px clear of them.
- `t-touch-hint.jpg` (1375x1032): Exit 140x55 under the bigger counter, the hint 227x120 centred; the controls are the tablet's larger ones.

## Findings for the PO

1. **BumperBump has no approved ID yet.** `search_asset` only searches the universe's own inventory (no audio), so I could not find or verify a "soft rubbery thud". `Sfx.BumperBump` is a stand-in: `WallBounce`'s Pro Sound Effects clip (9117374754) played at pitch 0.6 (`BumpPitch`). Please choose the real ID (AC9 asks for it verified) and set it in `Sfx.luau`.
2. **The brief assumed a different HUD than the real one.** The real counter is 136x44 (the brief said 168x48), with the shop plus beside it and, under it, the Earned-today bar and the Aura chip, which is where Exit goes. While riding, those two wait (`HudStepAside` `riding`: counter, plus and doors all stay, per Daniel's "the ticket stub stays on screen"). Exit is therefore at y 64 on a phone (brief 68), y 75 on a tablet, and y 156 on a phone held upright (brief 166); `docs/ui/bumper-cars.md` and the mockup carry the old numbers. Confirm the bar and chip waiting.
3. **(Superseded by the follow-up below: the hints are centred; only the idle toast stays 8 px right.) Hint and toast move off-centre on a phone held sideways** when they would cover the Goals door (keyboard and gamepad hints, the toast): 8 px right of the Goals and Gift column. Everything else is centred within 1 px. The mockup's top-row doors did not have this column.
4. **Exit is 112 wide on every device** (the brief's "Numbers that must hold" says 128 for the keyboard; AC10 and the mockup say 112).
5. **A phone-landscape layout is the only one measured with every input** (touch, keyboard, gamepad by the Studio attribute); portrait and the tablet with touch only. The gamepad hint and the toast were looked at once, before the door fix.
6. **The place changed**: cars 1 and 6 moved 1.2 studs (`BumperRinkPlan` and the saved place, version 661). Backup `venue-2026-11-18-154140.json`; fingerprint unchanged. The venue backup still cannot hold the rink's `VehicleSeat`, `Weld` and `UIGradient` (P3 finding 5, `venue-backup.luau` is modified by another session).
7. **The venue's rail does not report touches** (parts built untouchable, as is the puck); the client turns the puck's `CanTouch` on for its own copy and reads the rail from the car's position. If the rink is ever rebuilt with a different rail shape, `BumperRules.railNormal` (a rectangle) is what to update.
8. **The hint's pictures** (the car in particular) are small drawn shapes; a second look by the UI reviewer, or art, would help.
9. The 4-device AC2 run, the first real keyboard, gamepad and touch input (the engine's own `ThrottleFloat` and `SteerFloat` were replaced by the Studio attribute in every drive), two real players bumping (spectator sparks), and the audible thud are P5's.

## Acceptance criteria this phase covers

AC2 (the speed and turn mapping by `driveTarget`, 80% of `MaxSpeed` at 0.5 s; the engine-to-seat mapping per device is P5); AC3 (Jump path 0.06 s to the deck; X and B bound; Exit button and key press unpressed); AC4 (the client bounce: car against car, car against rail, cap 26; two cars driven at each other is P5); AC6 (no false strike in a 70 s ride; a real strike with the new rotation-keeping put-back is only in the L2 scenario); AC8 (seen once); AC9 (thud stand-in, one pooled emitter, 4 a second by rule, no camera shake; the ID is open); AC10 (Exit 44 or more, the hint 4 s, the toasts, no counter: measured at three devices; the mockjudge run and the UI reviewer are the PO's). AC11 and AC13: `bumpernoreward` scans `BumperDrive` and `BumperHudLayout` (they are in its module list) and passes.

## For Daniel

Nothing is live until you publish. In a Studio playtest the cars are now drivable: walk through the annex's BUMPER CARS door to a bay, press Drive, steer with WASD, bump the rail, press X or the Exit button to get out onto the deck.

## Follow-up, 2026-11-18 (Daniel: "Centre the hints", "Yes, hide them")

Commit `127519b` plus the one naming this section. Place saved as version 662 (not published); the scratch measure module was removed from the place before the save.

- **Hints centred within 1 px on every device and input.** The card is 80 high (`HintHeight`, the banner rule) and as wide as its pieces (`Config.BumperCars.HintLook`, summed by `BumperHudLayout.hint`). On a phone held sideways the pieces are the compact ones: touch 128, keyboard 174 (WASD only, the arrow caps are left out there), gamepad 188 wide, so a centred card (x 281 at most) stands 9 px right of the Goals and Gift column (x 200 to 272). Elsewhere: touch 164, keyboard 308, gamepad 236 (x1.25 on a tablet with touch). The spec checks centring, the 8 px clearance from every door, and that each piece fits the card.
- **The idle toast cannot centre on a phone held sideways** (300 wide, and 48 high from y 84 reaches the Goals badge, which starts at y 131): it stays 8 px right of the column, x 280 to 580, its centre 55 px right of the screen's (measured). Daniel allowed this. Centred everywhere else (diff 0.5 px or less).
- **Touch hint drag cue:** a white ring round the stick's knob (it moves with the 0.5 Hz nudge). The car picture is 64 px (48 compact) with a thicker ring and a bigger body.
- **Seat swap** (code review Minor): `BumperRules.rideAction(riding, seated)` returns start, stop, swap or none; `check()` ends the old ride and starts the new car's on a swap. Spec in `bumperrules`.
- **Brief and mockup numbers** updated (`docs/ui/bumper-cars.md` and `.html`: counter 136x44, Exit y 64 / 156 / 75, hint y 84 / 216 / 116 and 80 high, Exit 112 for every input). `node scripts/mockjudge/run.mjs docs/ui/bumper-cars.html`: all 19 frames PASS, 0 WARN.
- **The Earned-today bar and the Aura chip stay hidden while riding** (Daniel: "Yes, hide them"); recorded in the pack Status row.

Centres measured in the playtest (`AbsolutePosition` of `Hint` and `Toast` against the gui's width / 2; `measure-ui.luau` ran too and reported only the existing HUD's own findings, none from the ride HUD):

| Device | Keyboard hint | Gamepad hint | Touch hint | Idle toast |
|---|---|---|---|---|
| 750x323 | x 288 to 462, centre 375.0 (diff 0.0) | x 281 to 469, 375.0 (0.0) | x 311 to 439, 375.0 (0.0) | x 280 to 580, centre 430 (+55, by design) |
| 401x720 | x 42 to 358, 200.0 (-0.5 of 200.5) | x 78 to 322, 200.0 (-0.5) | (first follow-up run: as before, y 216) | x 50 to 350, 200.0 (-0.5) |
| 1375x974 | x 529 to 845, 687.0 (-0.5 of 687.5) | x 565 to 809, 687.0 (-0.5) | (as in the first run) | x 537 to 837, 687.0 (-0.5) |

What I saw (new captures in `img/`, all opened with the Read tool; the keyboard and gamepad hints on the tablet are drawn at scale 1 because the layout scales only touch):
- `pl-gamepad-hint.jpg` (750x381, retaken): the 188 px card (B disc in Exit; stick with its four arrow heads, RT, LT, the car) is centred over the rink and 9 px right of the Goals door, nothing covered.
- `pl-toast-idle.jpg` (retaken): the pill reads "Parked up. Hop back in!" 8 px right of the Goals column and clear of its badge; Exit is gone; the 55 px off-centre is visible against the doors above.
- `pl-keyboard-hint.jpg`: the compact card shows W, A, S, D and the car, centred, with the X cap and word in Exit.
- `pl-touch-hint.jpg`: the 128 px card centred, the stick's knob has a white finger ring, the car is bolder; Exit is not drawn in this capture because the 60 s idle release had already set the car down (the toast was dismissed).
- `pp-keyboard-hint.jpg` (401x778): the full 316 px card (WASD, arrows, car) centred under Exit, the world nameplate showing through above it.
- `pp-gamepad-hint.jpg`: stick, RT, LT and car centred, B disc in Exit.
- `pp-toast-idle.jpg`: the pill centred under the two door rows.
- `t-keyboard-hint.jpg` (1375x1032): the card centred under the doors, X cap in a 112x44 Exit.
- `t-gamepad-hint.jpg`: the 244 px card centred, B disc in Exit.
- `t-toast-idle.jpg`: the pill centred under the doors, clear of everything.
