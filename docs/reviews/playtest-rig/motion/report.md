# Playtest rig report: motion (2026-11-17-183818)

Date: 2026-11-17 · Suite: motion · Studio stretch: 0m41s of 5m00s · MCP/tool calls: not given · Owner: playtest-rig

## Verdict

motion: wheel-reveal 135 frames at 15.0 fps (longest gap 0.089 s).

## Environment

- Studio priority: `RobloxStudioBeta pid 33556: BelowNormal`
- The stretch ran 0m41s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts).

## Motion

- `wheel-reveal`: strip and sheet next to this file (`wheel-reveal.strip.png`, `wheel-reveal.sheet.png`) if built; frames in `motion/wheel-reveal/`

## Not tested

- anything shorter than about 0.07 s between two frames, feel, sound; the first 0.14 s of a recording
- whether a minimised or covered Studio window still draws (frames are opened by eye in every run)
