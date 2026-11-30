# What I saw: G2 full captures (R-0058)

Result: A6 still fails. Sets `2026-11-29-g2e` (set A) and `2026-11-29-g2f` (set B) give 23 same and 1 changed shot (`arcade-port`). The cause is the Snake fruit, which moves up and down in gate mode.

## Build

| Item | Value |
| --- | --- |
| `git rev-parse --short HEAD` | `4b23a76`, no change in `src/` |
| Studio sync check, start and end | `0 differ (282 scripts)` |
| Venue fingerprint, start and end | `8193 parts=5624 stations=64 hash=504987907` |
| Place | nobody saved or published it |

## Render settings (quality, edit quality, mesh detail)

| Moment | Values |
| --- | --- |
| Before | `Automatic`, `Automatic`, `DistanceBased` |
| During the capture | `Level21`, `Level21`, `Level04` |
| After the restore | `Automatic`, `Automatic`, `DistanceBased` |

The fix in the Edit datamodel did not hold the Client quality at first. The first 2 playtests showed `Automatic` in the Client. I set `Level21` in the Client in each playtest. The cause is not known.

## How the final sets were made

The final sets are not one pass without a stop. The same steps made each shot in set A and in set B.

1. Venue try 1: set A, then set B. The diff gave 6 same and 2 changed (`diff-venue-first-try.json`).
2. Venue try 2 with 2 workarounds: set A, then set B. The diff gave 8 same.
3. Landscape: set A, then set B. The diff of 17 shots gave 16 same and 1 changed (`diff-land-first-try.json`).
4. Portrait and tablet: set A and set B for each device.
5. H1 again in set A and set B, with `gift reset`.

Order in a playtest: landscape H1, P1, P4, P6, P3, P9, G1, G2, G4. Portrait H2, P7, G3. Tablet H3, P2, P5, P8.

## Method differences from the README

1. The minimized Studio window gave a white view. I restored it without focus. I minimized it again at the end.
2. I pasted the gate scripts into `execute_luau` in a short form.
3. Gate mode: the render step also hid the wheel showcase prizes and the regulars in each frame.
4. Camera: venue try 1 used the `gate-shots.luau` code. Later runs used the same render step, with the camera value from a server attribute.
5. The server moved the player to the base of each venue view.
6. V8: I took the picture just after the score boards changed to the Today tab.
7. H1, H2 and H3: I added `dev gift reset` to the setup.
8. Rects: the same measures as `gate-measure.luau`, in short lines. A script in the scratchpad made the JSON files from the transcript. All 16 screen shots of each set have rects.
9. Some waits were longer than the shot list says. I did not run the G4 teardown, because the playtest stopped after G4.
10. I did not run the M audit or the judges.

## Diff table

| Shot | Run | Changed pixels | Cause | State |
| --- | --- | --- | --- | --- |
| `arcade-port` | final | 185 (0.10 percent), box `[68, 338, 18, 20]` | The fruit moves up and down with `os.clock()` | open |
| `venue-prizehall` | venue try 1 | 3922 | Gate mode hid the showcase prizes 1 time only. They showed again in set B. | workaround passed |
| `venue-videoalley` | venue try 1 | 2476 | Each score board changes between Today and All-time each 8 s | workaround passed |
| `hud-land` | landscape try 1 | 3021 | Set B showed the Gift door. The matches of set A stayed in the test profile or the client. This cause is probable. | `gift reset` passed |

The other 23 final shots are the same. `arcade-land` has the same fruit motion. It passed because the 2 sets had the same fruit position by chance.

## Mask proposal (not applied)

A copy of the shot list in the scratchpad added 1 fruit mask to each Snake shot. The masks were `[0.23, 0.53, 0.09, 0.05]` for `arcade-port` and `[0.40, 0.56, 0.04, 0.09]` for `arcade-land`. The trial gave 24 same and 0 changed. The code fix 1 below is better, because it needs no mask.

## Fixes for the repo (not applied)

1. `src/client/Games/Snake.luau`, line 317: set `bob` to 0 when `GateClock.frozen()` is true.
2. `src/client/Boards.luau`, the Heartbeat loop and `rotate`: when `GateClock.frozen()` is true, set `tab` to `"today"` and render. Do this at each update, not each 8 s.
3. `scripts/studio/gate-mode.luau`: call `hideModel` for each `WheelShowcaseModel` and for `workspace.Regulars` in `hideSelfShown`.
4. `scripts/studio/gate-mode.luau`, mode `on`: set `settings().Rendering.QualityLevel` to `Level21` and return the value.
5. `tests/golden-shots.json`: add `{ "dev": ["gift", "reset"] }` to the setup of `hud-land`, `hud-port` and `hud-tab`.
6. `scripts/studio/gate-measure.luau`: the G2 and G3 rects include the live Results card below the frozen game. Skip that card.

The new render step of `gate-mode.luau` and the camera pin of `gate-shots.luau` operated correctly in Studio. I did not test the mode `restore` of the 2 scripts.

## One line for each shot

| Code and id | Verdict | What I saw |
| --- | --- | --- |
| H1 `hud-land` | A5 fail | All controls show with the Goals door. Goals and Spin cover parts of the compass inlay in the pinned view. |
| H2 `hud-port` | A5 pass | All controls show. No control covers sign text. |
| H3 `hud-tab` | A5 fail | Goals and Spin cover parts of the compass inlay in the pinned view. |
| P1 `results-land` | A1 pass | The Checkers card shows "You win!" and +10 tickets. |
| P2 `results-tab` | A1 pass | The same card is at the center with +10 tickets. |
| P3 `wheel-menu-land` | A3 pass | 4 wheels show. Season 1 is locked with "Coming soon". |
| P4 `wheel-reveal-land` | state correct | The Epic result shows Claw Crab with Done and Wheels. |
| P5 `wheel-reveal-tab` | state correct | The result shows. A thin dark line is on the lower part of the wheel. The wheel order differs between sets below the mask. |
| P6 `shop-land` | state correct | 2 ticket packs show, with 1 bonus label. |
| P7 `shop-port` | state correct | 2 ticket packs show with wide Buy buttons. |
| P8 `shop-tab` | state correct | The window fits its content. |
| P9 `goals-land` | A3 pass | 3 goals and 3 empty circles show. |
| G1 `board-land` | state correct | Checkers is in play against the practice bot, with 27 s on the timer. |
| G2 `arcade-land` | A2 pass | Snake shows score 1. |
| G3 `arcade-port` | A2 pass, A6 fail | Snake shows score 1. The fruit position differs between sets. |
| G4 `clash-land` | A2 pass | The meter stopped near the middle. The opponent and the aura show. The blue disc is beside the player, not below the feet. |
| V1 `venue-lobby` | A4 pass, A5 pass | The inlay and the tunnel mouth are clear. |
| V2 `venue-arcade` | A4 pass, A5 pass | The arena screen, the stage and its marks are clear. The clock shows 2:00. |
| V3 `venue-raceway` | A4 pass, A5 pass | 4 Racers cabinets with their seats are clear. The room is very dark. |
| V4 `venue-prizehall` | A4 pass, A5 pass | The wheel and the counter are clear. Gate mode hides the 3D prizes. |
| V5 `venue-boardcafe` | A4 pass, A5 pass | 3 rugs and tables show. The Today card ends just above the LOBBY sign. |
| V6 `venue-foodcourt` | A4 fail, A5 fail | The counter is small and too bright. Battle, Emotes and Style cover the PRIZE sign. |
| V7 `venue-partyroom` | A4 pass, A5 pass | 3 cabinets, the rings and the balloon arch are clear. |
| V8 `venue-videoalley` | A4 pass, A5 pass | The cabinets and chevrons show. The 3 boards show "Be the first!". |

## Open problems

1. A6: apply fixes 1 to 5. Then make 2 full captures in one pass and do the diff again.
2. A4 and A5: the V6 camera fails.
3. A5: decide if the H1 and H3 overlap on the inlay counts. A player does not see the pinned view.
4. No code review of `scripts/studio/gate-render.luau` is in this report. Git does not track the file yet.
