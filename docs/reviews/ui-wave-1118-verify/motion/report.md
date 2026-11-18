# Playtest rig report: motion (2026-11-18-002531)

Date: 2026-11-18 · Suite: motion · Studio stretch: 3m43s of 5m00s · MCP/tool calls: 40 · Owner: verifier-ui-wave

## Verdict

motion: shimmer-1375 119 frames at 15.0 fps (longest gap 0.097 s); shimmer-750 105 frames at 15.0 fps (longest gap 0.084 s).

## Environment

- Studio priority: `RobloxStudioBeta pid 33556: BelowNormal`
- The stretch ran 3m43s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts).

## Motion

- `shimmer-1375`: strip and sheet next to this file (`shimmer-1375.strip.png`, `shimmer-1375.sheet.png`) if built; frames in `motion/shimmer-1375/`
- `shimmer-750`: strip and sheet next to this file (`shimmer-750.strip.png`, `shimmer-750.sheet.png`) if built; frames in `motion/shimmer-750/`

## Not tested

- anything shorter than about 0.07 s between two frames, feel, sound; the first 0.14 s of a recording
- whether a minimised or covered Studio window still draws (frames are opened by eye in every run)
