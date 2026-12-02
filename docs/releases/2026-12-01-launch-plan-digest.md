# Launch plan digest: Aura Arcade, 2026-12-01 (PO 9)

Claude built the 8-ticket public launch plan. Claude saved the place as version 777. Nobody pushed or published.

## Built (on `main`, not pushed, not published)

| Req | Ticket | Commits | Status |
| --- | --- | --- | --- |
| R-0068, R-0075 | T1 stadium and ball pit removed | `f25c276` | built |
| R-0069 | T2 aura pill removed | `dea1357` | built |
| R-0070 | T3 pets only, T4 Pet Book | `d6e27f7`, `0d03070`, `8fb6f6c` | ticketed to built |
| R-0071 | T5 90 new pets, 6 batches | `e172812`, `e7355a3`, `5c00e2f`, `4cc6b7f`, `5f92523`, `54724ef` | ticketed to built |
| R-0072 | T6 Roblox-made NPC looks | `8721161`, `a45a674` | ticketed to built |
| R-0073 | T7 four co-op and arcade games | `29d6785`, `ac36070`, `2db3181`, `a791e0a`, `980f7c8` | ticketed to built |
| R-0074 | T8 claw machines in place of wheels | `6ca96bc`, `885cb97`, `ebcd399` | ticketed to built |

No verifier checked these requirements. Launch mode has no verifier before launch.

## Studio checks (PO 9)

- The 4 new games pass at 750x381 for a solo player. Mole Mallet, Bottle Splash, Snack Tray Tilt and Tower Stack have all tap targets at 44 px or more and nothing off screen. Report: `docs/reviews/launch-plan-four-games-studio.md`.
- The console shows no errors from the 4 games.
- The rehearsal run 2026-12-02-005238 has 82 rows: 79 pass and 3 fail. The 3 red rows have stale budget numbers, not bugs. The 11 new stations add 11 lights and 11 SurfaceGuis. Report: `docs/reviews/launch-plan-rehearsal.md`. Card 479 updates the numbers after launch.
- The venue did not change. Fingerprint 8270 instances before and after. Backup `backups/venue-2026-12-01-020948.json` stays current.
- `save_place` saved version 777. The 11 new stations are not in the saved place. `Venue.ensure` builds them when the server starts.

## Not checked

- Two-player flows: Snack Tray seat 2 view, Bottle Splash and Tower Stack with 2 players, claw play, live NPC faces. These are in card 453 (Launch D5).
- Sounds were not heard. All 6 Sfx names exist in `Sfx.luau`.
- Pet Book on portrait and tablet.

## Live state

- Built: all of the above, 327 commits ahead of `origin/main`.
- Pushed: no. Daniel pushes.
- Published: unknown, needs publish. Card 452 (Launch D4) publishes version 777 as private.

## Backlog cards (2026-12-01)

- 469 pet art polish
- 470 Pet Book polish
- 471 claw leftovers
- 472 Mole Mallet polish
- 473 Bottle Splash polish
- 474 Snack Tray Tilt and Tower Stack polish
- 475 co-op shared rules
- 476 NPC looks Minor
- 477 after-launch cleanups
- 478 opengame skills check
- 479 rehearsal budgets

## Daniel next

1. Push `main`.
2. Publish version 777 as private (card 452).
3. Do the two-player test (card 453).
4. Do D1 questionnaire, D2 store page, D3 Max Players 12. Then go public.
