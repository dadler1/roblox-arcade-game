# Verification: R-0026 annex, R-0044 bumper cars, R-0051 commons (also the old P5 playtester pass)

Verifier `verifier-annex-bumper`, 2026-11-18, Studio place "The Mog Arcade" at saved version 662 (not published), scripts synced to HEAD `1e073ec`. Nothing was fixed, saved, published or pushed. No computer-use input, no `user_mouse_input`. Evidence is in `docs/reviews/annex-bumper-verify/` (`rehearsal.txt` holds every row and number quoted below; `img/` the device captures; `motion/` the 15 fps strips and chip crops). Every PNG and JPG listed was opened with the Read tool.

## Result

| Requirement | Result | Ledger |
|---|---|---|
| R-0026 annex | Rows `west_sealed`, `old_names`, `sky_door_open`, `reachability` (110 of 110), `contract`, door-clearance (0 offenders at 8.5) pass in the engine; the walk (Food Court gate, annex, DoorB, Sky door side) and a seat on each of the 5 annex stations pass; the sealed west part is unreachable. **Not verified**: "live equals git" for the *published* game (the open place was behind git, see Finding 1), the `budgets` row FAILS on three rows (Finding 2), Daniel's walk (Backlog 282). | stays `built` |
| R-0044 bumper cars | Prompts, avatar keep-out, park, drive, bump, Jump exit, idle release (60.25 s), strikes path, HUD on 4 sizes, no tickets, cars 1 and 6 moved: pass. **Not verified**: real keyboard, gamepad, touch, the X, B and Exit-button presses (no input allowed), spectator sparks (not seen, Finding 4), the thud (stand-in), the `bumper_bounce` rehearsal row FAILS (a test-probe fault, Finding 3), two real players, Daniel's look. | stays `built` |
| R-0051 commons | Overlap audit 0 at 750x381, 401x778 and 1375x1032 with the Wheels list open; motion recorded at 15.0 fps (750x381 and the 604x744 window); **Rare reads, Common is faint** (below). Flash-safety source not cited, Daniel's look (Backlog 298) not covered. | stays `built` |

## Method and environment

- **Offline first:** `scripts/check.sh --summary` 220,816 checks, 0 failed, 169 spec files; `bumpernoreward` 2,366, `bumperrules` 20,129, `bumpercars` (scenario) 360, `bumperrink` 888, `wheel` 1,235, `economy` 411, `rig_l5` 163 (the two-player fakes): all 0 failed.
- **Sync (Finding 1):** the first check said `14 differ`: five scripts only in Studio (`client/Dance`, `client/DanceFloor`, `server/DanceService`, `shared/DanceMotion`, `shared/DancePlan`, the W4 deletions) and nine older than HEAD (`DevCommands`, `Main`, `Venue`, `WestWingDress`, `PrizeShimmer`, `SignStyle`, `SkyClimbPlan`, `SurfacePlan`, `WestWingPlan`). Rojo was down; I pushed the nine through the receiver's `/src/` route, deleted the five Dance scripts in the open Studio (unsaved) and the second check said `0 differ (268 scripts)`. I used the rig's `sync-check.luau` (the same hash as `studio-hashes.luau` and `compare-hashes.py`, compared by the receiver's `/sync`) instead of the file route.
- **Studio stretches** (lock owner `verifier-annex-bumper`, Studio BelowNormal read back at the start): rehearsal about 4 min; annex walk about 1.5 min; bumper HUD at 750x381 about 3 min, 401x778 about 1.5 min, tablet (first at 1032x1375 by mistake, then 1375x1032) about 1.5 min each, desktop window about 3 min (the 60 s idle wait); commons motion and overlap 4m09 by the rig clock; spectator sparks about 1.5 min. None passed 5 minutes except possibly the desktop stretch (about 4.5). The device simulator is stopped and Studio is in Edit; the rig kit is removed; the receiver is stopped; the lock is released.
- **"Desktop" here is the unscaled Studio window, 604x744**, not 1920x1080 (Studio sits on Daniel's second monitor); noted wherever it matters.
- The rehearsal ran through `bootstrap.luau` phases; the playtest cannot post its parts (HTTP not configured there), so the rows are copied from the phase answers into `rehearsal.txt`, not filed by the receiver.

## R-0026 annex

| Criterion | Check run | Result | Evidence |
|---|---|---|---|
| 1 gone from the saved place | `old_names`: 230 texts read none of SHOW LOUNGE, JAM ROOMS, SKY CLIMB; `west_sealed`: 3 probes west of x -128 unreachable; navigation to (-170,-28) answers "Can not find a route" | pass (saved place v662) | `rehearsal.txt` |
| 1 gone from the *published* game | `compare-hashes` equivalent | **blocked**: the open place was 14 scripts behind git (W4 dead code still in it), so a publish of v662 would not match git; after my push 0 differ, but unsaved | `rehearsal.txt` |
| 2 annex stations seat and start | `stations` phase (10 types), plus a seat on BasketToss_4, 5, 6 and SpellVolley_4, 5 (`seated`, Seat1, `InGame` true); SpellVolley waits for a second seat by design | pass; a played payout is not covered here (the `westannex` scenario and `economy` cover pay) | `rehearsal.txt`, `img/annex-seat-view.jpg` |
| 3 routes | `reachability` 110 of 110; walk gate (-96,6) to (-96,-30), to (-95,-84) (Sky door side), to DoorB (-46,-58) and (-30,-58), back to (-95,-84): all Success; door-clearance.luau 0 offenders at 8.5 | pass | `rehearsal.txt` |
| 4 DJ, dancers, music off, data safe | console: 0 errors, 1 allowlisted warning each side; `check.sh` green; no saved-data run | pass for the engine console; the profile fixture is offline-only | `rehearsal.txt` |
| 5 look and budgets | `westannex_parts` 48 (max 220), `westannex_lights` 0, `venue_parts` 4,575 (max 5,000), `venue_guis` 111 (max 114): ok. **`budgets` row FAIL**: `padinsets_parts` (known), `streamed_spawn_r96` 38,422 vs baseline 32,442 (known, cap 250,000 ok), **`streamed_showlounge_r160` 195,408 vs baseline 185,820 (new)** | fail (ratchets); `streamed_skyfloor_r160` is 223,498 against its 250,000 cap: ok | `rehearsal.txt` |

`img/annex-seat-view.jpg` (opened): the player at the Sky door side of the annex facing a Bagel Tennis table, the BUMPER neon at the right edge, the HUD; nothing odd. Daniel's own walk (Backlog 282) stays his.

## R-0044 bumper cars

| Criterion | Check run | Result | Evidence |
|---|---|---|---|
| 1 seats and prompts | `bumper_prompts`: all 6 bay prompts seat in under 1 s, are off while taken and back on | pass | `rehearsal.txt` |
| 1 real bumping | `bumper_bounce` row FAILS ("a car tipped, UpVector.Y -0.03 and -0.02") but that is the probe (Finding 3): re-run 5 times, 4 reversed 0.23 to 0.25 s after the start (contact 0.18 s, so 0.05 to 0.07 s), cap held (max 12.0). A driven car: 12 s, 8 bumps, last "Car2\|rail closing 20.0 out (-0.1, 26.0)", max speed 25.6 (MaxBumpSpeed 26), seat UpVector.Y 1.00 throughout | pass for the physics; row FAIL stands until the probe is fixed | `rehearsal.txt` |
| 1 exit four ways | Jump (Humanoid.Jump each frame): seat clear in 0.02 s, deck (-82.0, 4.5, -126.0), HUD gone. Idle: 60.25 s, notice `idle`, deck. Strikes: car lifted to floor+9 four times, 3rd strike set the driver down, notice `strikes`, car back. Leave/reset/unseat/destroy: `bumper_park` (home within 4.0 s, a destroyed car rebuilt). **X, B and the Exit button could not be pressed** (`CAS:CallFunction` needs the RobloxScript capability; an `InputObject` cannot be made); only that `BumperExit` is bound to X and ButtonB was read | partial | `rehearsal.txt` |
| 1 keyboard, touch, gamepad | the input type is a Studio attribute; real devices not covered | **blocked** | |
| 1 keep-out | `bumper_avatar`: cars ignore avatars and regulars, keep-out holds at 3, 6, 8.5 studs, an avatar on the floor reached the deck in 0.23 s | pass | `rehearsal.txt` |
| 2 no reward | `bumpernoreward` 2,366 checks; tickets 1,620 in the HUD and `DevCommands state` before and after about 10 minutes of rides | pass | `rehearsal.txt` |
| 2 two players, spectator sparks | one head-on bounce of two server-owned cars 26 studs from the watching client, recorded at 15 fps: **no `BumperSparks` part was ever created, no sparks in the strip** | **not shown** (Finding 4) | `motion/spectator-sparks.strip.png` |
| cars 1 and 6 moved | Car1 x -88.80 and Car6 x -51.20 against the rink's x -92..-48 (3.2 studs from the rail); cars 2 to 5 at -82, -74, -66, -58 | pass | `rehearsal.txt` |
| AC10 HUD on 4 devices | helper measured Exit, hint and toast against every visible HUD element; 0 overlaps in every state. 750x381: Exit (12,64) 112x44; hints centred at x 375.0 (touch 128, keyboard 174, gamepad 188 wide, all 80 high); idle toast 310x58 at x 275 (centre 430, 55 px right of centre, Daniel's decision). 401x778: Exit (12,156); hints centred 200.0 (164, 316, 244); toasts centred. 1375x1032: Exit (12,75) 140x55 on touch, 112x44 otherwise; hints centred at 687.0 (205x100, 316, 244); toast 385x70 centred. 604x744 window: gamepad hint 244 wide centred at 302.0, toast centred | pass | `rehearsal.txt`, `img/pl-*`, `pp-*`, `t-*`, `tp-*` (an extra: iPad portrait 1032x1375), `d-*` |

**What I saw** (every capture opened): Exit sits under the ticket counter on every size with its glyph (door, X key cap, red B disc); the hint card is centred with an even key row, a stick and a bold car ring; the toast pill reads "Parked up. Hop back in!" or "Car back in its bay." fully inside its pill; the thumbstick and jump button are clear. The Aura chip and Earned-today bar are not drawn while riding (a world nameplate "Aura Rookie 12 AURA" is drawn behind the hint on portrait and tablet, a 3D billboard, known). On portrait and tablet the forced toast sits over the Exit button because the check forces the toast while still riding; the server removes Exit when it sets a driver down, so the real flow does not show both. The keyboard hint at the 604x744 window was not caught (the helper read after it faded); keyboard hints were measured and opened at the other three sizes.

**Not verifiable in Studio, and not claimed:** real keyboard, gamepad and touch input; the audible thud (stand-in sound); mockjudge was run by the builder, not repeated; Daniel's look at the floor brightness and the lamp size.

## R-0051 commons

Recorded 8 s at 15.0 fps (121 frames, longest gap 0.070 s) at 750x381 and 604x744 with the Prize Wheels list open (`motion/shimmer-commons-750.strip.png`, `.sheet.png`, `shimmer-commons-desktop.sheet.png`, crops `chips-750-basic.png`, `chips-desktop-basic.png`, 12 frames every 0.33 s).

- **Rare (blue) chips: the star reads.** A clear white plus at the chip's top-right corner appears, brightens and fades within about 0.7 s, clear in about 5 of 12 frames at 750x381 (3x zoom) and 8 of 12 at the 604x744 window, and noticeable in the 1x frame (the Super Epic card's Rare chip shows it at frame 1).
- **Common (grey) chips: faint.** A dim plus at the top-right of the mouse chip is visible in about 5 of 12 frames at 750x381 (t 0.00, 0.33, 1.33, 1.67, 2.00 s) and 6 to 8 at the 604x744 window, pale on a light grey disc; at 1x on a phone I could only just make it out. So **"every prize tile shimmers" is met in the code and in the zoomed crops but weakly for Common**: a PO and Daniel call whether 0.40 is enough (the build note's own open question).
- Epic and Legendary (earlier verifier) clearly read in the same strips.
- **Overlap audit with the Wheels list open (rbxtest kit `overlap.audit` on `Menus`): 750x381 0 overlaps, 0 clipped, 0 off-screen, 0 overflow (163 painting, 22 prize-shimmer intended); 401x778 0, 0, 0, 0 (24 shimmer intended); 1375x1032 0, 0, 0, 0 (694 shimmer intended).** Still 0 after the commons stars.
- **At the 604x744 window the Wheels list FAILS** (784 overlaps, 10 off-screen): the three wheel discs are larger than their cards and cross each other (`img/wheels-604x744.jpg`, opened). Not one of the three required sizes; see Finding 5.
- Odds, costs, payouts: `wheel` 1,235 and `economy` 411 unchanged.

## Findings (nothing fixed; the PO routes each)

| # | Requirement | What was seen | Where |
|---|---|---|---|
| 1 | R-0026 | The open place was 14 scripts behind git (5 W4 Dance scripts still in it, 9 older). Published equals git cannot hold until the place is saved with the synced scripts (now in the open Studio, unsaved) and published. | `rehearsal.txt` |
| 2 | R-0026, R-0044 | `budgets` FAILS: `streamed_showlounge_r160` 195,408 against a baseline of 185,820 (the rink's 9,588 counted triangles; cap 250,000 still fine), so the ratchet fails; and the two known rows (`padinsets_parts` root missing, `streamed_spawn_r96` 38,422 vs 32,442). `streamed_skyfloor_r160` is 223,498 (cap 250,000). | `tests/adapters/budgets.json:40` |
| 3 | R-0044 | `bumper_bounce` fails for the wrong reason: the probe reads the puck's `UpVector.Y`, but the puck is an upright cylinder whose `UpVector` is horizontal (its own comment says so), so it reads about 0 and can never reach 0.9. Also the first bounce after `bumper_park` rebuilt a car showed no contact in 1 s (endA 12, endB -12, UpVector 0.000), 1 run in 6. | `src/server/BumperCarService.luau:850-851` (reads the puck; `:489-493` reads the seat), `tests/adapters/rehearsal.luau:274-289` |
| 4 | R-0044 | No spectator sparks in the one test I could make (two server-owned cars bouncing 26 studs away, one client watching): the `BumperSparks` part was never created. Lead: `Touched` may not fire on a client for cars it does not simulate. A real two-client test (Test tab) is needed. | `src/client/BumperDrive.luau:177-211` |
| 5 | R-0051 | Wheels list at the 604x744 window: discs larger than their cards, 784 overlaps and 10 off-screen (the three required sizes are clean). | `img/wheels-604x744.jpg` |
| 6 | R-0051 | Common star is faint (0.40 peak on a light disc), visible about 5 of 12 frames at 3x on the phone, hard at 1x. | `motion/chips-750-basic.png` |
| 7 | R-0044 | The phone-landscape idle toast is 55 px right of the screen centre (275 to 585); by Daniel's decision, listed so nobody re-flags it. | `rehearsal.txt` |
| 8 | process | `rehearsal` phase answers cannot be filed by the receiver from a playtest (HTTP not configured), so a verifier copies rows by hand. | |

The three Mog-battle `ContentId` warnings did **not** recur: no battle was run this time, and the console held only the Rojo plugin's `203785492` (3 lines) plus allowlisted lines. Not run (5-minute limit, not in this task's list): `mog_start`, `aura_checks`, `mog_beats`, `aura_return`, `tournament_*`.

## Outstanding items

- Save the place and publish so the published game matches git (W4 dead code, the rink and the corrected scripts), then `compare-hashes.py` 0 differ (R-0026 AC15; Daniel).
- Update the `streamed_showlounge_r160` baseline in `tests/adapters/budgets.json:40` to the measured 195,408 (or re-centre it), and decide the two known failing rows (`padinsets_parts`, `streamed_spawn_r96`).
- Fix the `bumper_bounce` probe to read the car's seat up-vector, and look at the first-bounce-after-rebuild no-contact case (`BumperCarService.luau:850-851`).
- Two-client test of the spectator sparks (Test tab, a real second driver) and of the real keyboard, gamepad, touch, X, B and Exit-button presses (Daniel or a human).
- Choose the audible thud (`Sfx.BumperBump` is a stand-in) and Daniel's look at the rink floor brightness and lamp size.
- Decide whether the Common star (0.40) is strong enough; Daniel's own look at the spin menu motion (Backlog 298); cite the flash-safety source.
- The Wheels list at a 604x744 window overflows its cards (`img/wheels-604x744.jpg`): decide whether that window shape matters.
- Daniel's walk of the annex (Backlog 282).
- Run `mog_start` to `tournament_wait` of the rehearsal once more with a full stretch, and watch for the Mog ContentId warnings.

## Hand-off

- Done: sync put right (unsaved), rehearsal rows through `stations` and the console, annex walk and station seats, bumper drive/bump/exits/strikes/idle, HUD at four sizes with centre numbers and captures, commons motion and overlap audit at three sizes.
- Unverified: see the Result table (published equals git, real input, spectator sparks, thud, Common star, Daniel's looks).
- Files held: `docs/product/ledger.json` (notes only) and `docs/reviews/annex-bumper-verify*`; released after the commit.
- Next session needs: this file, `docs/reviews/annex-bumper-verify/rehearsal.txt`, the findings table.
- Outstanding items: the list above, for the PO to turn into Backlog cards.
