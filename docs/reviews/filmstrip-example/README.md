# Filmstrip example (2026-11-14)

Two beats recorded with `scripts/studio/filmstrip.luau` and assembled with `scripts/studio/filmstrip-sheet.mjs` (procedure and measured rates: `docs/testing.md`, "Filmstrips"). The frames themselves are not committed (100 to 400 KB each); only the sheets and the traces are.

| Beat | Start | Sheet | Trace |
|---|---|---|---|
| Casual mog (practice match), entrance and camera sweep | `("mog", "win")` | `mog-win-casual.sheet.png` | `mog-win-casual.trace.txt` |
| Shop window opens | `("menu", "shop")` | `shop-window-opens.sheet.png` | `shop-window-opens.trace.txt` |

Capture rate this run: 10 frames in 7.8 s for the mog beat, one every 0.87 s on average (0.54 to 1.07 s); 3 frames in 1.4 s for the shop. Trace step 0.110 s (longest gap 0.120 s).

## Mog beat: what the strip showed

- **The order and look of the shots.** A wide shot of the ring (frame 1, t = 2.07 s, field of view 60), a drift in on the player while the field of view narrows from 58 to 52 (frames 2 and 3, the second already in the dolly), then a close-up behind the player with the crown, the popcorn back item and the dog pet (frame 3 onwards, held in frames 4 to 8) and a late pull-out to a profile shot (frames 9 and 10). The "Aura battle!" banner, the Leave and Skip buttons and the Skip button leaving are all visible.
- **What the floor does.** The cyan floor stripes go dark bar by bar between frames 5 and 8 as the match runs; the trace puts the sounds (`BrickPop` at 3.97 s, `WallBounce` at 5.37, 6.37 and 7.37 s, `Point` at 5.63 s) next to them.
- **The numbers of every move, from the trace.** The camera jumps to the ring at 1.67 s (6,000 studs from the venue), eases in over 1.4 s (position and field of view change every sample from 2.52 to 3.95 s), cuts with a 0.33 s dolly (4.05 to 4.38 s: 14 studs, field of view 52 to 62) and then turns 83 degrees in 0.6 s (4.38 to 4.95 s) before holding still for 4 s.

## Mog beat: what it missed

- **The entrance itself.** The camera type goes to `Scriptable` at t = 1.33 s, the ScreenGuis `Menus`, `Seat`, `Tournament` and `Hud` go off, and the camera is at the ring at 1.67 s. The first frame is at 2.07 s, so the cut, any fade and the first 0.7 s are only in the trace. A fade would have to be asked for with `UI = { "MogFade" }` to show its size.
- **The dolly cut between frames 3 and 4.** Frames at 4.11 s and 5.04 s straddle it; the strip shows the before and the after, the trace shows that it took 0.33 s and ended with the field of view back at 62.
- **Near-duplicates.** Frames 4 to 8 look alike (the camera holds for 4 s) while the interesting 0.9 s was covered by two frames. Frames are taken at a fixed pace, not where the trace says things change.
- **Sound.** The trace says what played and how loud; whether it sounds right is not tested.
- **Feel.** Suggests: the ease-in and the dolly cut read as a deliberate rhythm; nothing in the strip can say whether the hold after the turn (4 s of a still camera) feels like a pause or a stall.

## Shop window: what the strip showed and missed

The trace says `Menus` was absent at 1.22 s and 520x400 at (523, 147) at 1.33 s: **one 0.11 s sample, no size or position change in between**, so the window has no scale or slide tween (what it does with transparency or its children is not traced). The three frames (2.3 s, 3.1 s, 3.6 s of the trace clock) all show the finished window: the opening was over before the first frame arrived. A UI beat shorter than the first 0.7 s is a trace-only beat; the strip adds only the final look. (The trace position is 61 px above the screenshot position: the top-bar inset.)
