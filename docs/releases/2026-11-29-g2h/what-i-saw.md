# What I saw: G2 recapture (R-0058)

Result: A6 fails. Sets `2026-11-29-g2g` (set A) and `2026-11-29-g2h` (set B) give 22 same and 2 changed shots with the committed shot list. The changed shots are `wheel-menu-land` and `venue-partyroom`.

## Build

| Item | Value |
| --- | --- |
| `git rev-parse --short HEAD` | `9058aa7` |
| Studio sync check, start | 3 differ: `client/Boards`, `client/Games/Snake`, `shared/GateClock` |
| Sync action | `scripts/studio/sync-to-head.py` pushed the 3 scripts (Rojo did not run) |
| Studio sync check, after the push and at the end | `0 differ (282 scripts)` |
| Venue fingerprint, start and end | `8193 parts=5624 stations=64 hash=504987907` |
| Place | nobody saved or published it |

## Render settings (quality, edit quality, mesh detail)

| Moment | Values |
| --- | --- |
| Before | `Automatic`, `Automatic`, `DistanceBased` |
| During the capture | `Level21`, `Level21`, `Level04` |
| After the restore | `Automatic`, `Automatic`, `DistanceBased` |

The Client showed `Level21` at the start of the playtests that returned this value.

## Method

1. Order in each set: landscape H1, P1, P4, P6, P3, P9, G1, G2, G4. Portrait H2, P7, G3. Tablet H3, P2, P5, P8. Desktop V1 to V8.
2. Each set used 4 playtests. Each playtest started with `dev resetProfile`, `dev gate on`, gate mode and the V1 camera.
3. Picture sizes: 627x288, 288x627, 1146x860 and 1566x753.
4. All 16 screen shots of each set have rects. `visual-gate.py collect` filed all 24 shots of each set.

### The passes

1. Set A: the final pass ran from H1 to V8 with no playtest restart. I discarded 1 earlier start, because the P1 rects did not show the Results card.
2. Set B, first try: I sent 1 wrong `screen_capture` call at V1 and started the desktop playtest again. That V1 picture then had no Goals and Gift doors. I discarded the full try.
3. Set B, final: all 24 shots again, from H1 to V8, with no playtest restart.
4. I did not capture a single final shot again.

### Differences from the script files and the README

1. I pasted the Client scripts without comment lines. For the modes `armsnake`, `armclash`, `thaw` and the camera `restore`, I pasted only the code that runs in that mode. After the set A landscape playtest, the gate mode `on` paste also had no freeze mode code. The logic that ran is the same.
2. In the desktop playtests, I added the viewport and the quality level to the gate mode answer text.
3. Workaround: `dev teleport Lobby` fails. In both sets, a Server step moved the player to the base of each venue view and waited 6 s.
4. Workaround: the Results card closes after 8 s. For P1 and P2, I took the picture, waited 45 s, showed the same card again and measured it. Both sets did this.
5. The messages grouped the steps in different ways in set A and set B. The order of the steps is the same.
6. In the set A desktop playtest, 1 failed `dev teleport` call ran before V1. It changed nothing.
7. I did not run the M audit or the judges.

## Diff table

| Shot | Changed pixels | Cause | Confidence |
| --- | --- | --- | --- |
| `wheel-menu-land` | 203 (0.11 percent), box `[0, 39, 458, 182]` | The Basic wheel shows other prize pictures in each playtest. The mask starts at x 137. The left column of these pictures starts near x 125. | seen in the diff picture |
| `venue-partyroom` | 420872 (35.69 percent), full picture | In set A, the 6 `PointLight` objects of the Party Room did not light the picture. Balloons are dull and walls are dark blue. Set B is bright, as in g2e and g2f. | effect proven, source not proven |

The other 22 shots are the same.

### Party Room probes (after the pass, playtest copy only)

| Probe | Against set A | Against set B |
| --- | --- | --- |
| Video Alley ambient light, all lamps on | 35.73 percent | 2.93 percent |
| The 6 Party Room lamps off | 3.40 percent | 35.12 percent |

1. The ambient light of the next view is not the cause.
2. The remaining 3.40 percent includes the first hint box, which showed after the gate mode restore.
3. I think that the lamps were late after the long move from the Food Court. I did not prove this.
4. The venue lamps in the Edit datamodel are all on (6 of 6).

## Mask proposal (not applied)

1. A copy of the shot list in the scratchpad used `[0.19, 0.51, 0.77, 0.25]` for `wheel-menu-land`.
2. The trial gave 23 same and 1 changed (`venue-partyroom`).
3. I propose no mask and no limit change for `venue-partyroom`.

## Restore modes

| Script | Result in a playtest |
| --- | --- |
| `gate-mode.luau` `restore` | Works for the showcase prizes, the walkers, the particles, the toasts and the tournament chip. The camera type does not stay `Custom` (see below). |
| `gate-shots.luau` `restore` | Removes the render step. The camera stays `Scriptable`, because the Studio `execute_luau` tool sets the camera type back. The console shows this reset. |
| `gate-render.luau` `restore` | Works in the playtest Client and in the Edit datamodel. |
| `gate-measure.luau` | Has no restore mode. |

## Script and step problems

1. `src/server/DevCommands.luau`, `teleport`: the zone `Lobby` is a Folder with no `Floor` part, and the call stops with `GetPivot is not a valid member of Folder`.
2. P1 and P2: the card closes before a pasted measure script can run.
3. `tests/golden-shots.json`: the `wheel-menu-land` mask is too narrow on the left.
4. The venue views have no setup steps. The Goals and Gift doors in them depend on the profile from the earlier playtest. This cause is probable. Add `quest unlock` and `gift reset` steps, then test them.
5. `gate-mode.luau` mode `on` connects `ChildAdded` and mode `restore` does not remove it. A new toast screen can stay hidden. I found this in the code only.
6. `gate-measure.luau`: the G2 and G3 rects include the HUD controls behind the game. Rects also include items outside the screen, for example the AURA title.
7. G2 and G3: the `+1` text still shows in the frozen pictures. The snake position also differs a little between sets. The masks hide it.
8. G1: the turn timer runs in gate mode. It showed the same value in the 2 final sets. The discarded try showed a different value.
9. No lamp check exists before a venue picture.

## One line for each shot

| Code and id | Verdict | What I saw |
| --- | --- | --- |
| H1 `hud-land` | A5 fail | All controls show. Goals, Gift and Spin cover parts of the compass inlay in the pinned view. |
| H2 `hud-port` | A5 pass | All controls show. No control covers sign text. |
| H3 `hud-tab` | A5 fail | Goals, Gift and Spin cover parts of the compass inlay in the pinned view. |
| P1 `results-land` | A1 pass | The Checkers card shows "You win!" and +10 tickets. |
| P2 `results-tab` | A1 pass | The same card is at the center with +10 tickets. |
| P3 `wheel-menu-land` | A3 pass, A6 fail | 4 wheels show and Season 1 shows "Coming soon". Basic prize pictures differ. |
| P4 `wheel-reveal-land` | state correct | The Epic result shows Claw Crab with Done and Wheels. |
| P5 `wheel-reveal-tab` | state correct | The result shows. A thin line is on the lower part of the wheel. |
| P6 `shop-land` | state correct | 2 ticket packs show, with 1 bonus label. |
| P7 `shop-port` | state correct | 2 ticket packs show with wide Buy buttons. |
| P8 `shop-tab` | state correct | The window fits its content. |
| P9 `goals-land` | A3 pass | 3 goals and 3 empty circles show. |
| G1 `board-land` | state correct | Checkers is in play against the practice bot, with 26 s on the timer. |
| G2 `arcade-land` | A2 pass | Snake shows score 1. |
| G3 `arcade-port` | A2 pass | Snake shows score 1 and the fruit is at the same place. |
| G4 `clash-land` | A2 pass | The meter stopped near the middle. The opponent shows. |
| V1 `venue-lobby` | A4 pass, A5 pass | The inlay and the tunnel mouth are clear. |
| V2 `venue-arcade` | A4 pass, A5 pass | The arena screen, the stage and its marks are clear. The clock shows 2:00. |
| V3 `venue-raceway` | A4 pass, A5 pass | 4 Racers cabinets with their seats are clear. The room is very dark. |
| V4 `venue-prizehall` | A4 pass, A5 pass | The wheel and the counter are clear. |
| V5 `venue-boardcafe` | A4 pass, A5 pass | 3 rugs and tables show. The Today card ends just above the LOBBY sign. |
| V6 `venue-foodcourt` | A4 fail, A5 fail | The counter is small and too bright. Emotes and Style cover the PRIZE sign. |
| V7 `venue-partyroom` | A4 pass, A5 pass, A6 fail | The cabinets, rings and balloon arch are clear in the 2 sets. The light differs. |
| V8 `venue-videoalley` | A4 pass, A5 pass | The cabinets and chevrons show. The 3 boards show "Be the first!". |

## Open problems

1. A6: correct the `wheel-menu-land` mask or hold the prize pictures still in gate mode.
2. A6: find why the Party Room lamps can be late. Add a wait or a lamp check, then capture 2 full sets again.
3. A4 and A5: the V6 camera fails.
4. A5: decide if the H1 and H3 overlap on the inlay counts. A player does not see the pinned view.
5. Studio holds the 3 pushed scripts in the open place. Nobody saved them.
