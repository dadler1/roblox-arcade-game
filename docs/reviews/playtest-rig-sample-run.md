# Playtest rig: sample runs (R-0054, 2026-11-17)

Three Studio stretches on the place "The Mog Arcade" (Studio at BelowNormal on Daniel's second monitor, no computer-use input, sync check `0 differ (270 scripts)` before each; six scripts were stale against git and were put right through the receiver's `/src` route, plus `DevCommands` with the new `botstate`). The run reports are copied under `docs/reviews/playtest-rig/` (`motion/`, `l5/`, `bot/`); the frames themselves are in the git-ignored `reports/`. Every picture below was opened and looked at.

| Suite | Run id | Studio time | Result |
| --- | --- | --- | --- |
| motion (the wheel spin and reveal) | 2026-11-17-183818 | 0m41s | 135 frames in 8.9 s, **15.0 frames a second**, longest gap 0.089 s |
| l5 (one real client; the fakes run in Lune) | 2026-11-17-184046 | 0m56s | 32 of 32 checks; fakes 163 checks (2, 3, 4 players) |
| bot, seeds 1 to 5 | 2026-11-17-184149 | 4m06s | 5 seeds, **0 crashes**, 3 findings, 3 screenshots |

An earlier motion sample (the Shop window opening, 15.1 fps, with the calibration clock) is in `docs/reviews/playtest-rig-motion-sample/`.

## Motion: the wheel spin and reveal (`docs/reviews/playtest-rig-motion-sample/wheel-reveal.sheet.png`)

What the sheet shows, frame by frame: 0.00 to 0.82 s the HUD at rest (355 tickets); between 0.82 s and 1.58 s the Epic Wheel window opens (the opening itself is not in a frame: the window is there at 1.58 s); 1.58 to 4.05 s the wheel turns (the gold wedge moves between the frames, prize chips "40%" and "17%" sit at the right); about 4.85 s it stops and a reveal card appears at the right; from 4.85 s to the end (8.92 s) the picture no longer changes. **At this 626 x 744 viewport (not one of the three device sizes) the reveal card is cut by the right screen edge** ("Claw..." and "Pe..." are the visible part) and the two buttons under it are tiny with a broken label ("Do / ne"). That is a lead for the UI verifier on 750x381, 401x778 and 1375x1032, not a verdict.

What the strip could not show: how the window opens, anything under about 0.07 s (the wheel's per-frame turn is bigger than that, so the spin reads as stepped at 15 frames a second, not as the game's own motion), and sound.

## L5: one real client (`docs/reviews/playtest-rig/l5/report.md`)

A real client joined and the server's state matched what the client was told: a table with one player waits (seat taken, other prompt on, no match), standing frees it; a Snake cabinet starts on sitting, the client received `MatchStart` (Snake, seat 1, a seed) and, after the stand-up, `MatchResult` (title "Game over", 0 tickets); the tournament ran from sign-up to a champion in 27 s with the real player placing in a semi; both consoles clean. The first attempt (run 183914) failed 3 rows that were the rig's own faults (a wrong assumption that a finished cabinet sends `StationState` "none", and the Studio assistant's own plugin warning on the console); they were fixed in the adapter and the run was repeated clean. The 2 to 4 player half is `lune run tests/run rig_l5`: join, sit at different stations, a match played to a win with the paid and unpaid balances asserted, a mid-match leave (the stayer gets the forfeit win, no orphan seat), and a tournament to a champion, for 2, 3 and 4 players (163 checks, changing an expected payout makes it fail).

## Bot: seeds 1 to 5 (`docs/reviews/playtest-rig/bot/bot-report.md`)

All five seeds ran to their end (26, 69, 26, 70 and 29 s; the even seeds include the battle against the practice bot, which came home each time). Findings, each with its screenshot, opened:

| Id | What the detector said | What the picture shows |
| --- | --- | --- |
| bot-1-1, bot-4-1 | console error `Maximum event re-entrancy depth exceeded for Object.TextBoundsChanged when calling fit on line 774 in Client.UI` (twice in 5 seeds) | **an empty dark banner, about 440 x 75 px, under the top bar**, laid over the player's "Aura Rookie" tag (bot-1-1); in bot-4-1 it sits under the tournament banner ("Tournament 0:48 - 0/4", Join, X). The error and the empty banner were captured at the same moment; the link is not proven (the error comes from the window-title `fit` in `UI.luau` line 774, a `TextBounds` handler that changes `TextSize`; which window it is was not traced). Two defects to look at; it was not found by the empty-panel detector because the banner is under that detector's old 80 px floor (the floor is now 50 px, changed after the run and proven in Lune only, not re-run in Studio) |
| bot-5-1 | `no station of type FizzFloat`: **the server has no FizzFloat cabinet** (`CollectionService` GameStation tags, asked of the server) | the player in the Basket Toss area, tournament banner on screen: nothing wrong with the picture; the finding is about the world (a FizzFloat cabinet is missing from the saved place, or its tag is) and should be confirmed by whoever owns that card |

What each seed did: profile reset to new, mid or rich, two or three solo cabinets teleported to, sat at through `StationService`, played 3 to 7 s with seed-made noise through the real `ArcadeInput` remote, left through the real `LeaveSeat` remote, a wheel spin through the real `SpinWheel`, goals and gift through their real remotes with server state read back, five menus opened through the real Menus. Nothing was won (the inputs are noise), so no prize or payout path was exercised beyond the gift claim.

## The detectors are proven (AC6)

In Lune with planted faults (`tests/specs/rig.spec.luau`): stuck, softlock, empty panel (including the 440 x 75 empty banner), off-centre window and label, console error not on the allowlist. In the sample runs: the console error and the world finding above were reported by their detectors; the empty banner was seen in the screenshots but missed by the empty-panel detector (floor too high, now lowered, unproven in Studio); no off-centre element, stuck state or softlock occurred, so those detectors were not exercised by a real fault in Studio.

## What the first runs taught (the rig's own bugs, found by running it)

The bot's relay passed the player as a trailing argument, which shifted `seat`'s seat index (every sit failed: three "stuck" findings that were mine); the mog wait read `inRing == true` where the game answers a table; a transparent full-screen container was reported as an empty panel; a tag placed on purpose looked off-centre; the first stations came from the client's streamed world (a "no station" finding that was streaming); the Studio assistant's own console warnings counted as the game's; the screenshot matching by capture counter drifted and is now by file time. All fixed before the final bot run except the detector floor (commits b3a5aba, then the P5 commit).

## Safety record

- Studio priority: BelowNormal before and after every stretch (`RobloxStudioBeta pid 33556`, read back in each `report.md`). **One slip, fixed at once:** the first version of `priority.ps1` also lowered a `RobloxPlayerBeta` process (pid 58736, probably Daniel's game) to BelowNormal for a few seconds; it was put back to Normal (its earlier value is not known) and the script now touches Studio only.
- No computer-use tool and no `screen_capture` during a recording or the bot; no play started by someone else was stopped; the kit was removed from the Edit datamodel after every stretch and the place was not saved.
- AC8 (a sample run while a game is open, Daniel's word that there was no visible hitch) is **not done**: it needs Daniel's word; the three stretches were 41 s, 56 s and 4 min 6 s.
