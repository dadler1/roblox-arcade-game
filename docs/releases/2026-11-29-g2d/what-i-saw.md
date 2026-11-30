# What I saw: G2 venue recapture (R-0058)

Result: A6 still fails. Sets `2026-11-29-g2c` and `2026-11-29-g2d` give 0 same and 8 changed venue shots (`diff.json` in this folder). The idle motion stopped. The render of Studio causes the remaining differences.

Build: `git rev-parse HEAD` was `1dc4f67`. The Studio sync check gave 0 differ (282 scripts). The venue fingerprint was `parts=5624 stations=64 hash=504987907`. Nobody saved or published the place.

## Cause of the first fail (sets g2a and g2b)

- Another session did not cause it. The venue fingerprint in this run is the same as the fingerprint of the G2 run.
- The changed pixels were on items that move: the Spin halo, ceiling shapes, cabinet screens, sign bulbs, the crowd and the battle clock.
- Commit `1dc4f67` holds these items still in gate mode (`src/shared/GateClock.luau`). It also stops the dust of the light shafts.
- In the new sets, the halo, the shapes, the crowd and the clock (2:00) show no motion between sets.

## Cause of the remaining fail

| Difference | Where | Cause |
| --- | --- | --- |
| Glow (bloom) on in 1 set of 3 | all views | Studio graphics quality is `Automatic`. The extra set `2026-11-29-g2x` has glow. Sets g2c and g2d have no glow. This cause is probable, not proven. |
| Edges and light level | all views, 26 percent of V7 | Probably the same cause. |
| Cabinet colors differ | V8, far cabinets | Not known. A random color or a late texture are possible. |
| Hint banner shows in g2d | V4 | The hide loop and the hint script race. |

## Capture method

- A person or a tool had minimized the Studio window, so the 3D view showed white. I restored the window without focus. I minimized it again after the capture.
- Something sets the camera back to `Custom` after a capture. I pinned the camera with `BindToRenderStep` for each view.
- I hid the first hint and the aura name plates with a loop. `scripts/studio/gate-mode.luau` does not do these steps yet.

## Camera correction

The G2 captures (sets g2a and g2b) used the old cameras of commit `a3b547b` for the venue views. V3 proves this: the old picture agrees with the old eye offset `(0, 7, 0)`. Do not use the old A4 verdicts or the camera proposals.

## One line for each shot (set g2c)

| Code and id | Verdict | What I saw |
| --- | --- | --- |
| V1 venue-lobby | A4 pass, A5 pass | The inlay and the tunnel mouth are clear. |
| V2 venue-arcade | A4 pass, A5 pass | The arena screen, the stage and its marks are clear. |
| V3 venue-raceway | A4 pass, A5 pass | All 4 Racers cabinets and their seats are clear. |
| V4 venue-prizehall | A4 pass, A5 pass | The wheel and the counter are clear. Gate mode hides the 3D prizes. |
| V5 venue-boardcafe | A4 pass, A5 pass | 3 rugs and tables show. The Today card ends above the LOBBY sign. |
| V6 venue-foodcourt | A4 fail, A5 fail | The counter is small. Battle, Emotes and Style cover the PRIZES sign. |
| V7 venue-partyroom | A4 pass, A5 pass | The 3 cabinets, the rings and the arch are clear. |
| V8 venue-videoalley | A4 pass, A5 pass | The cabinets and the chevrons show. Style covers a neon shape with no text. |

## Not done

- I did not capture the 16 screen shots on build `1dc4f67`.
- No review of commit `1dc4f67` exists.
