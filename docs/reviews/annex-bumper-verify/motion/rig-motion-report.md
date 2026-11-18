# Playtest rig report: motion (2026-11-18-161519)

Date: 2026-11-18 · Suite: motion · Studio stretch: 4m09s of 5m00s · MCP/tool calls: 40 · Owner: verifier-annex-bumper

## Verdict

motion: shimmer-commons-750 121 frames at 15.0 fps (longest gap 0.071 s); shimmer-commons-desktop 121 frames at 15.0 fps (longest gap 0.075 s).

## Environment

- Studio priority: `RobloxStudioBeta pid 51868: BelowNormal`
- The stretch ran 4m09s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts).

## Motion

- `shimmer-commons-750`: strip and sheet next to this file (`shimmer-commons-750.strip.png`, `shimmer-commons-750.sheet.png`) if built; frames in `motion/shimmer-commons-750/`
- `shimmer-commons-desktop`: strip and sheet next to this file (`shimmer-commons-desktop.strip.png`, `shimmer-commons-desktop.sheet.png`) if built; frames in `motion/shimmer-commons-desktop/`

## Not tested

- anything shorter than about 0.07 s between two frames, feel, sound; the first 0.14 s of a recording
- whether a minimised or covered Studio window still draws (frames are opened by eye in every run)
