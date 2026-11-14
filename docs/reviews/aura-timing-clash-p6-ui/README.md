# Timing Clash overlay (R-0043 P6 follow-up): Studio evidence

Verifier run of 2026-11-14 on the working tree with the UI-review fixes ("Final" pill, "N off" plates, octagon Stop icon, set bonus chip) and the third camera change: clash fit margin `Config.AuraClash.UI.PairMargin` 4.0 studs on a landscape screen and `PairMarginUpright` 6.5 on a screen taller than wide, clash fit may pull back to 60 studs, upright sweep and goodGame at fov 70, and **the end-of-match shot is now the two-shot for the winner too** (the winner close-up is gone). `Config.AuraClash.Enabled` was patched to true in the Studio copy only and put back to false (checked in Edit mode); the place was not saved. Every picture is a live Full-camera battle against the regular PixelPete, taken with `screen_capture` and converted to PNG at the JPG's own pixel size (the capture is smaller than the viewport and leaves out the top-bar inset). My own stop is auto-fired 1.1 s into each sweep, so round results are real numbers. One battle per device, with the device set in the simulator (viewports confirmed in the recorder log). The result of a battle is not controllable: I lost the match on three devices ("Good match", PETE won 2 rounds) and **won on 1375x1032** ("You win!"); a win was not sampled on the other three.

Tags: ME = my character (wizard hat, popcorn back item, bunny pet), PETE = the regular (top hat, no back item or pet seen).

## Images (they replace the earlier pictures of the same names)

| File | Device | State | What it shows and the answers |
| --- | --- | --- | --- |
| `750x381-sweep.png` | phone landscape | sweep, round 1 | Both bodies, both hats, popcorn and bunny pet in frame (the pet is in frame in this shot). Nothing behind Leave, the pill or the block. Stop icon: dark octagon with a short coral bar, about 16 px, reads as a no-entry sign |
| `750x381-round-result.png` | phone landscape | round 1 result | Plates "66 off" and "11 off" with star, readable; all in frame |
| `750x381-match-panel.png` | phone landscape | match panel, I lost ("Good match") | Pill "Final", both avatars in frame posing, bunny in frame in this shot. Ribbon, "Kept 147", Rematch, Done. PETE's feet ring touches the top edge of the Kept strip (the only box overlap) |
| `401x778-sweep.png` | phone portrait | sweep, round 1 | **Fixed:** ME (hat, popcorn, bunny) and PETE all inside the frame with margin on both sides. The camera is now 44 studs out, so the avatars are small (about 14 percent of the view height) |
| `401x778-round-result.png` | phone portrait | round 1 result | Plates "63 off" and "29 off" with star; all in frame |
| `401x778-match-panel.png` | phone portrait | match panel, I lost | Pill "Final", both avatars in frame (pet touches x = 0), ribbon "Good match", "Kept 148", Rematch, Done; nothing overlapping |
| `1375x1032-sweep.png` | tablet landscape | sweep, round 1 | ME with hat and popcorn fully in frame; the bunny is half out at the left edge in this shot; PETE in frame |
| `1375x1032-round-result.png` | tablet landscape | round 1 result | Plates "63 off" with star (mine) and "Missed" (PETE); bunny at the left edge, mostly in |
| `1375x1032-match-panel.png` | tablet landscape | match panel, **I won ("You win!")** | The winner close-up is gone: both avatars posing in frame (ME at the left edge with the popcorn and bunny, the bunny partly out; PETE at the right). Ribbon, "+0" strip, Rematch, Done sit below the avatars; nothing overlaps them. Pill "Final" |
| `1032x1375-sweep.png` | tablet portrait | sweep, round 1 | ME, popcorn, bunny and PETE all in frame; the pair is a little left of centre; ceiling lamp rig above |
| `1032x1375-round-result.png` | tablet portrait | round 1 result | Plates "70 off" and "16 off" with star; all in frame |
| `1032x1375-match-panel.png` | tablet portrait | match panel, I lost | Pill "Final", both avatars in frame, ribbon, "Kept 174", Rematch, Done; nothing overlapping |
| `clash-entrance.sheet.png`, `.trace.txt`, `clash-result.sheet.png`, `.trace.txt` | phone landscape | filmstrips | recorded with the FIRST camera, not redone; see the section below |

Answers: **in the sweeps and round results all four devices now have both avatars, hats and back items inside the frame** (401x778 is fixed; the old left-edge crop is gone). The only part that still leaves the frame is the bunny pet, which hops: it is out by up to 0.08 to 0.13 of the width at some moment on 750x381 and 1375x1032 (at sweep start, round result or panel) and touches x = 0 once at 401x778; it is fully in frame at all probes on 1032x1375. Match panels: **both avatars are in frame on all four devices** (fractions below), including the win on 1375x1032, and no visible ribbon, strip, Rematch or Done overlaps an avatar (one box overlap on 750x381: PETE's feet ring against the Kept strip's top edge). No avatar covers Leave or the pill on any device.

## Measured numbers

Preview audit (`clash-overlay-check.luau`, nine states): **no `!!` line on any device** (from the first run; the overlay was not changed since).

| Device | Block (w x h) at | Bottom margin | Block share of view height | Controls share of area | Other boxes |
| --- | --- | --- | --- | --- | --- |
| 750x381 (gui 750x323) | 380x87 at 185,228 | 8 | 22.8 percent | 21.2 sweep, 28.7 match | pill 314x44 at 218,8; Stop 380x44; ribbon 240x44 at 255,172; set bonus line 380x28 at 185,130 |
| 401x778 (gui 401x720) | 377x108 at 12,604 | 8 | 13.9 percent | 20.2 sweep, 26.7 match | pill 314x44 at 43,60; Stop 377x56; ribbon 240x44 at 80,548; set bonus line 12,506 |
| 1375x1032 (gui 1375x974, scale 1.25) | 475x135 at 450,829 | 10 | 13.1 percent | 6.8 sweep, 9.0 match | pill 392x55 at 491,10; Stop 475x70 |
| 1032x1375 (gui 1032x1317, scale 1.25) | 475x135 at 278,1171 | 11 | 9.8 percent | 6.7 sweep, 8.9 match | pill 392x55 at 319,10; centre off -1.0 |

The set bonus line exists only in the preview states (the test character wears no full set); it was not photographed.

Live screen-space bounds. Method: in a Client recorder, `camera:WorldToViewportPoint` on the 8 corners of every visible BasePart (Transparency below 1, not the HumanoidRootPart) of ME (17 parts, accessory handles included) and PETE (16 parts), and of `Workspace.Pets.BiggestBoy20001_Pet` (1 part, "Body"). Fractions of the viewport; "OUT" means a part lies outside 0..1. Probes: sweep start +0.3 s, sweep late +1.5 s (the sweep lasts about 1.7 s here), round result +0.55 s after the plates, match panel +0.8 s after the strip. The avatars are 18.6 studs apart (pivots).

| Device | State | Camera to pair centre, fov | ME x | PETE x | Pet x |
| --- | --- | --- | --- | --- | --- |
| 750x381 | sweep start | 15.5 studs, 52 | .03 to .21 in | .77 to .90 in | -.08 to .05 OUT |
| 750x381 | sweep late | 15.7, 52 | .03 to .22 in | .76 to .90 in | .01 to .13 in |
| 750x381 | round result | 17.3, 48 | .04 to .21 in | .77 to .89 in | -.05 to .07 OUT |
| 750x381 | match panel (lost) | 14.8, 55 | .00 to .21 in (y .26 to .82) | .74 to .90 in (y .34 to .79) | -.13 to .04 OUT |
| 401x778 | sweep start | 44.1, 70 | .06 to .20 in | .78 to .86 in | .01 to .09 in |
| 401x778 | sweep late | 44.1, 70 | .06 to .20 in | .78 to .86 in | .04 to .12 in |
| 401x778 | round result | 45.5, 65 | .03 to .19 in | .80 to .88 in | .05 to .12 in |
| 401x778 | match panel (lost) | 43.8, 70 | .05 to .20 in (y .43 to .57) | .77 to .87 in | -.00 to .09 OUT (touching) |
| 1375x1032 | sweep start | 21.4, 52 | .04 to .20 in | .78 to .89 in | -.05 to .05 OUT |
| 1375x1032 | sweep late | 21.6, 52 | .04 to .20 in | .77 to .88 in | -.01 to .09 OUT |
| 1375x1032 | round result | 23.6, 48 | .05 to .20 in | .77 to .88 in | -.04 to .06 OUT |
| 1375x1032 | match panel (**won**) | 20.5, 55 | .03 to .21 in (y .36 to .73) | .76 to .88 in (y .41 to .73) | -.03 to .08 OUT |
| 1032x1375 | sweep start | 31.1, 70 | .11 to .24 in | .74 to .82 in | .06 to .13 in |
| 1032x1375 | sweep late | 31.2, 70 | .12 to .24 in | .74 to .82 in | .09 to .16 in |
| 1032x1375 | round result | 34.9, 64 | .12 to .24 in | .74 to .81 in | .13 to .19 in |
| 1032x1375 | match panel (lost) | 30.9, 70 | .10 to .24 in (y .43 to .61) | .73 to .82 in (y .46 to .61) | .04 to .12 in |

Every ME and PETE row has y inside 0..1 (feet at .82 to .96 on the landscape screens). Leave, pill, block and, in the match panels, the visible ribbon, strip, Rematch and Done, against the avatars' bounding boxes: no overlap anywhere except PETE against the Block and the Kept strip on 750x381 (the feet ring touching the strip's top edge; it is hidden under the strip in no frame). Leave is hidden during the match panel and was not counted.

Caveat for the portrait screens: the avatars shrink as the camera backs out (44 studs on the phone, 31 to 35 on the tablet), so the pair is only about 14 percent (phone) and 18 percent (tablet) of the view height; the pair also sits a little left of centre on both (the box middle is at about .46).

## Filmstrips (phone landscape, Full camera) - recorded with the FIRST camera

These two recordings were not redone: the camera numbers in them (fov 52 and cam z 13 to 16 at the sweep) are the earlier fit. The timing findings still hold.

Frame time offset: `--lag 100`, not 580 or 400. The result recording bounds the real lag between 0 and 0.12 s (a frame stamped 5.39 s after the start already showed round 2 with the plates gone at 5.27 s; a frame at 3.37 s already showed the plates that appear at 2.97 s), so the old 0.58 s correction would mislabel every frame by about half a second. Treat labels as good to about 0.1 s. A burst of captures is 0.45 to 0.5 s apart, but a `task.wait` call between two captures costs about 1 s of dead time, so one 0.08 s wait was interleaved after every three captures.

- `clash-entrance` (trace 9 s, UI Block and ScorePill): frames at 2.0, 3.5, 5.0, 6.5, 8.05 and 9.6 s. The intro close-up with the "Aura battle!" toast and Skip, the Block and pill appearing at 3.91 s as the padlocked Stop, the active Stop at 6.5 and 8.05 s, the "Missed" plate and "30 off" with star at 9.6 s. The trace has the dolly (cam z 24 to 14, fov 60 to 52 in 2.4 to 3.9 s) and the result pull-back at 8.4 to 9.1 s. Cannot show: the first 1.5 s, the 0.4 s dolly (start and end frames only), anything after 9.1 s.
- `clash-result` (trace 10 s, UI Block, ScorePill, Plates, started when the first padlocked Stop appeared): 10 frames from 0.7 to 8.4 s: get-ready, active Stop, "Locked", plates "60 off / 12 off" and "18 off / 14 off", the round 2 pill. The trace has plates on at 2.97 and 7.72 s, off at 5.27 s, the result pull-back (fov 42) at 3.5 to 3.9 s and 8.3 to 8.6 s, and the finisher camera at 9.37 s with the LevelUp sounds. Cannot show: the finisher itself (last frame 8.4 s) and the 0.5 s dolly in each result.
- The "Aura battle!" toast stays over the left avatar's head until about 4.5 s, so for about 0.6 s it overlaps the round 1 pill, Block and padlocked Stop.

## Beats

One full Full-camera battle in the first run (13 `[MogCutscene]` lines): largest lateness +33 ms; 2 of 13 over 25 ms (+33 and +32, both `sweep`). Not re-measured in the camera redo.

## Not done or weak

- The match result is not controllable: three losses and one win (1375x1032). The two-shot at the match end after a win was therefore sampled on the tablet landscape only; the phones and the tablet portrait showed the loss panel, which uses the same camera by the coordinator's description but was not seen with a win.
- The pet hops, so its x range changes by 0.1 or more within a state; one probe per state is a sample, not a bound. The numbers above show it leaving the left edge at some moment on three devices.
- The filmstrips and the beat lateness were not re-run with the final camera.
- The set bonus chip was only measured in preview, not seen on screen; no draw or washed round was seen.
- The first attempt of the second redo ran at the 1566x753 Studio viewport (the simulator had been cleared); it was discarded.
