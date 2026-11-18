# Motion capture sample: the Shop window opening (R-0054, phase P1)

Recorded 2026-11-17 in a Studio playtest (phone-sized viewport 626x744) with `scripts/studio/motion.luau` (Client datamodel), the beat started by `game.ServerStorage.DevCommands:Invoke("menu", "shop")` about 1.3 s after the recorder. The frames were collected by `scripts/rig/motion-collect.py` (the receiver's `/motion/finish` route does the same) and laid out by `scripts/studio/motion-sheet.mjs`.

| File | What it is |
| --- | --- |
| `shop-window-opens.strip.png` | all 76 frames in time order, ten to a row, each labelled with its time |
| `shop-window-opens.sheet.png` | 12 of the frames, large, with the time and the gap to the frame before |

A recording of 5.11 s, with the on-screen calibration clock switched on (the yellow `t=` box; it is only there for the calibration and alters the frames).

## What was achieved (honest numbers)

- **76 frames in 4.95 s = 15.1 frames a second of real pixels** (the engine's own render of the game view: 3D scene and every ScreenGui), longest gap 0.076 s, shortest 0.031 s, mean 0.066 s. Criterion 1 asks for 10 or more: met by 5 frames a second.
- How: `CaptureService:CaptureScreenshot` called every 0.06 s without waiting for the call before. One call at a time gives 7.5 frames a second (133 ms each, 23 frames in 3.1 s); overlapped calls give 15. A script cannot read the picture back (`CreateEditableImageAsync` refuses an `rbxtemp://` id), so the engine's own PNG in `%LOCALAPPDATA%\Roblox\tmp-capture-storage` is copied by the host. This replaces the EditableImage-and-POST route in the pack: same in-game grab, no window dependence, no input.
- **Lag:** the picture is 0.11 s older than the moment the capture call returns. Measured against the on-screen clock on four frames (frame 28: clock 1.781, frame time 1.89; frame 35: 2.248 against 2.36; frame 76: 4.981 against 5.09), constant to 0.01 s. The sheet and the strip subtract it. The old `screen_capture` route lagged 0.58 s and gave 1.2 frames a second.
- **Cost:** about 465 KB a PNG, so 35 MB for this recording, on disk under `reports/` (git-ignored). The sheet and strip are committed, the frames are not.

## What it showed

- 0.00 to 1.42 s: the HUD at rest (ticket chip 7,784, the top row Help, Battle, Emotes, Style, a tournament banner "Tournament 1:44 - 0/4" with Join and a close X, the Aura Rookie tag, Goals, Gift, Spin).
- 1.48 s to 1.51 s: the Shop window is there. The frame at 1.48 s still shows the HUD, the frame at 1.51 s shows the finished window with its two ticket packs, close X and footer text, the HUD hidden behind it and the 3D view darkened. **There is no in-between frame: the window appears in one step**, either with no entrance animation or with one shorter than the 0.03 to 0.08 s between frames. Nothing moves in the window from 1.51 s to 4.98 s (the strip's last 45 frames look the same; the first ticket pack stays highlighted).
- The trace pairing (`--trace` with a `filmstrip.luau` trace of the same beat) was not used in this recording; the old filmstrip example (`docs/reviews/filmstrip-example/`) holds the trace of the same beat.

## What the strip cannot prove

- Anything shorter than about 0.07 s: a 3-frame pop in or a 0.06 s scale tween would still look like a cut.
- Feel: weight, easing and anticipation read differently on a moving picture than on 15 still frames.
- Sound (not recorded), and the first 0.14 s of a recording (the first frame arrives then).
- Frame times are the completion time minus 0.11 s; the true render time of each frame is not known, so a gap in the strip may be uneven capture, not an uneven game.
- Studio's frame rate while it was recorded: the 3D view renders at Studio's rate; recording costs some of it (not measured), so a stutter in the strip may be the recorder's.

## Second sample: the wheel spin and reveal (`wheel-reveal.sheet.png`)

Recorded in the same session by the rig's own stretch (`scripts/rig/run.py start motion`, run 2026-11-17-183818): **135 frames in 8.92 s = 15.0 frames a second, longest gap 0.089 s**, beat `("wheelresult", "Epic", "ClawCrab", false, 0)`. The sheet (12 of the 135 frames, large) shows the HUD at rest, the Epic Wheel window opening between 0.82 and 1.58 s (not caught in a frame), the wheel turning from 1.58 to about 4.05 s and stopping at about 4.85 s, then a reveal card on the right that is **cut by the right edge of this 626 x 744 viewport** with two tiny buttons under it ("Do / ne"). The strip with every frame is 1.5 MB and stays in `reports/` (git-ignored); the sheet is the committed evidence. What it cannot prove: how the window opens (before 1.58 s), the exact easing of the spin (a turn per frame is larger than the 0.07 s gap), sound, feel. The numbers and the rest of the sample run: `docs/reviews/playtest-rig-sample-run.md`.
