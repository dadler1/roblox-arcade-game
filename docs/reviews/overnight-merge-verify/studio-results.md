# Studio results, 2026-11-16 (verifier-overnight-merge)

Studio id d606f538-3499-40d8-ad7a-1f2dd855c3ec after the Rojo accept; sync try 3: repo=265 studio=265 differ=0 (`sync-retries.txt`). Playtests on the test store. Nothing saved; the Edit venue was not changed (BallPit is absent from the saved Workspace.Venue, 7462 descendants).

## Scripted rehearsal: blocked
`prepare` ran and failed its baseline: `edit_baseline` (live Venue 7462:1818662556, staged VenueV2 absent, Config layout already "redesign"), `edit_no_leftovers` (`ServerStorage.Venue_Retired` exists), `config_patched` (Config already has `Layout = "redesign"`). The rehearsal adapter assumes the pre-cutover place; the place is past the cutover. Nothing was patched, `restore` not run. All rehearsal rows (stations, arcade pool, mog_beats, tournament-to-champion, ball pit, bumper) are NOT VERIFIED; hand-driven checks below replace some of them.

## Hand-driven checks (DevCommands, Server and Client datamodels)
| Check | Device | Result |
| --- | --- | --- |
| `("bumper")` | n/a | enabled, 0 cars, 6 bays "has no car": rink not built (P3) |
| Fizz Float stations (`GameType == FizzFloat`) | n/a | 0 (FF-2 not built). A test station cloned from SnackDrop_1 in the playtest copy only, to see the screen |
| Ball pit present | n/a | `Workspace.Venue.BallPit` exists after `Venue.ensure` in the playtest (kerbs, 4 pads, bed, balloons, 16 descendants); absent from the saved Edit venue |
| Ball pit walk: 4 sides plus 4 corners, `MoveTo` centre then back out (Client datamodel) | n/a | 8 of 8 enter and leave in 0.4 to 0.8 s; HipHeight 3.00 -> 1.40 inside, 3.00 again 1 s after leaving, final Y 4.1 to 4.3. (Server datamodel shows no sink: the sink is client-side.) |
| Earned-today bar and card, 0 of 90 | 750x381 | bar 136x44 at (12,64); card 580x284 at (85,19), bottom 303 of 381; Close 44x44; no text under 15.5 px, no overflow, no overlap, 5 game tiles + legend. `phone750-earned-today-card.jpg` |
| same | 401x778 | card 385x348 at (8,186), bottom 534 of 778; no violations. `portrait401-earned-today-card.jpg` |
| same | 1032x1375 (tablet, portrait; landscape 1375x1032 not run) | card 580x284 at (226,516); no violations. `tablet1032x1375-earned-today-card.jpg` |
| Clash round: `("mog","win")` vs practice bot, private ring | 750x381 | started, played to "Final / Good match", Rematch + Done, "Worn set bonus +25% aura, never taken" line, round pips, Perfect badge, meter and Stop at bottom, Leave top-left. `phone750-clash-*.jpg`. Overlay controls not measured numerically; portrait, tablet and desktop not run |
| Fizz Float screen | 750x381 and 401x778 | runs; field 453x270 and 384x231; Leave 45x45, pads 180x102; GuiObjects: Game gui 491 (field subtree 398) vs 93 on the Snack Drop screen; all enabled ScreenGuis 634. `phone750-fizzfloat-screen.jpg`, `portrait401-fizzfloat-screen.jpg` |
| Fizz Float frame cost | 750x381 | NOT measurable here: RenderStepped mean 66.7 ms (p95 68.6) with Fizz Float and 66.7 ms (p95 68.2) with Snack Drop, so Studio is capped near 15 fps in this window and cannot tell the two apart. The instance count is the finding: 398 field GuiObjects (491 in the screen) against the budget of 160 |

## Findings (not fixed)
1. **Earned-today card stays open when an aura battle starts** (R-0043 / R-0048): during the clash the card remains on screen and the meter, Stop and Leave overlay it; Leave touches the card's left edge (`phone750-battle-start-card-open.jpg`, `phone750-clash-round1-card-open.jpg`, `phone750-clash-final-card-open.jpg`). `Main` closes the card when a game starts, not for a mog battle. Plausibly the same for any other flow that does not call `Progress.close()`.
2. **Fizz Float has no tile on the Earned-today card** (R-0048.4 / R-0027): `PoolLayout.Games` lists Snake, SnackDrop, BasketToss, RunEscape and MountainRacersPractice only; Fizz Float pays through the pool but its share is not shown (`phone750-earned-today-card.jpg`).
3. **Fizz Float GUI instance count 398 in the field (491 in the screen) against a budget of 160** (Trello 257 part 2); frame cost unmeasured, Studio capped at 15 fps.
4. **The Mastery window cannot be reached in a playtest**: its entry button only appears once the pool is full and there is no DevCommand to fill the pool. The P4 last fit fix (the Mastery pane, medal row, portrait rail) stays unseen.
5. **The rehearsal adapter is out of date** for the post-cutover place (`prepare` baseline fails on three rows).
6. Shell frame decoration `StationFrame`/`StationStripe` of the Fizz Float screen is 429 px wide on a 401 px viewport (14 px bleed each side); that is the shared arcade shell, not Fizz Float specific.
