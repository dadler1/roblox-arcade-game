# Timing Clash overlay (R-0043 P6): Studio evidence for the UI review

Captured in Studio playtests with `Config.AuraClash.Enabled` patched to true in the Studio copy only (put back to false afterwards). Every picture is a live battle against the regular PixelPete, taken with `screen_capture` (the JPG is smaller than the viewport; the file name carries the device). Layout numbers below were measured in preview mode (`scripts/studio/clash-overlay-check.luau`).

## Images

| File | Device | State | What it shows |
| --- | --- | --- | --- |
| `750x381-sweep.jpg` | phone landscape | sweep, round 1 | Leave, score pill, 380x87 block (meter, orange Stop), both avatars at the sides, no toast |
| `750x381-round-result.jpg` | phone landscape | round result | plates "Missed" and "48" with star; pill shows 1 point for the opponent |
| `750x381-match-panel.jpg` | phone landscape | match panel | "Good match" ribbon, "Kept 70" strip, Rematch and Done; both avatars posing, Leave is gone |
| `750x381-ready-full.jpg`, `750x381-round-perfect-full.jpg` | phone landscape | ready, perfect round | earlier captures (not mine) |
| `401x778-sweep.jpg` | phone portrait | sweep | block at the bottom, pill under Leave; the left avatar is cut by the left edge, the right avatar by the right edge |
| `401x778-round-result.jpg` | phone portrait | round result | plates "Missed" and "40"; both avatars cropped at the edges |
| `401x778-match-panel.jpg` | phone portrait | match panel | ribbon, "Kept 83", Rematch and Done; no avatar in view at all (empty floor) |
| `401x778-sweep-full.jpg` | phone portrait | sweep | earlier capture (not mine) |
| `1375x1032-sweep.jpg` | tablet landscape | sweep (after the icon fix) | block centred, Stop 475 wide; left avatar almost fully out of frame (a hand and a foot), right avatar cut at the edge, large empty wall in the middle |
| `1375x1032-round-result.jpg` | tablet landscape | round result | plates "Missed" and "4"; same cropping |
| `1375x1032-match-panel.jpg` | tablet landscape | match panel | ribbon, "Kept 84", Rematch and Done; both avatars cut by the edges (left about half) |
| `1375x1032-sweep-full-BEFORE-icon-fix.jpg` | tablet landscape | sweep | earlier capture before the icon fix (not mine) |
| `1032x1375-sweep.jpg` | tablet portrait | sweep | both avatars fully in view and centred in the lower half, ceiling lamps above, block at the bottom |
| `1032x1375-round-result.jpg` | tablet portrait | round result | plates "Missed" and "18"; both avatars in view |
| `1032x1375-match-panel.jpg` | tablet portrait | match panel | ribbon, "Kept 85", Rematch and Done; no avatar in view (empty floor), the lower half is a bare arena |
| `1032x1375-round-missed-full.jpg` | tablet portrait | round result | earlier capture (not mine) |
| `clash-entrance-result.sheet.png`, `.trace.txt` | phone landscape | entrance and round 1 | filmstrip, 7 frames; see the report notes |

## Measured numbers (preview mode, nine states)

- 750x381: block 380x87 at x185, 24.9 percent of the view height with its margin, controls about 18 percent of the view area.
- 401x778: block 377x108, 14.9 percent.
- 1375x1032: block 475x135 (design 380x108 at scale 1.25), Stop 475x70.
- 1032x1375: block 475x135, Stop 475x70.
- All clean: no overlap, no tap target under 44, no text under 16, in the nine preview states.

## Observed in live battles

- **Avatars cropped (Full camera):** at 401x778 the sweep and the round result cut both avatars at the screen edges (about a third of each missing); at 1375x1032 the left avatar is nearly outside the frame in the sweep and the round result (only a hand and a foot) and the right one is cut. At 750x381 and 1032x1375 both avatars are fully in view.
- **Match panel with nobody in view:** at 401x778 and 1032x1375 the match-panel shot looks at empty floor, no avatar visible; at 750x381 and 1375x1032 the avatars are visible (cut at 1375x1032).
- **Overlay touching an avatar:** none seen. The block and plates sit below the avatars' feet line on every device; the pill sits above their heads. On 750x381 the left avatar's feet and the cyan ring are close to the meter's left lock, they do not overlap.
- **Leave and Report against an avatar:** no overlap on any device. Report was not visible in these captures (only Leave, top left); Skip appears top right in the intro only (it overlaps nothing).
- **Toast during the intro:** the "Aura battle!" toast is drawn over the middle of the stage and over the left avatar's head and hat during the whole intro, and it is still on screen for the first moments of round 1 (see the sheet frames and the first frames of the early captures); it sits right under the score pill. Not on screen at the sweep in the captures above.
- **Icon placement on the tablet buttons:** the Stop dot, the Rematch play mark, the Done tick, the "Missed" diamond, the pink score dot with a star on the right, the shield on "Good match" and the "Kept" sparkle are all inside their buttons, vertically centred and sitting directly next to their labels (button icons) or at the left edge (plates); no clipping at 1375x1032 or 1032x1375. The meter's lock icons are inside their discs.
- **Camera dead space on the tablets:** at 1375x1032 the upper half of the picture is bare neon wall.
