# Aura moves mockup: judge v2 record (2026-11-13)
Mockup: `docs/ui/aura-moves-loadout.html` (28 frames, overlay on real captures, window-family style). Audit (M1 to M8): first run 14 of 28 frames failed (clipped scroll lists, off-centre tiles, off-scale gaps in rotated tabs); fixed; now 0 FAIL, no UNKNOWN, 18 declared exemptions (layer marks).

Round 1 (moves-full-l, moves-p, starter-flip-l; 3 judgments each, anchor `top-game-2.webp`): starter-flip-l clean; moves-full-l H9 (3 of 3) crowded side tabs and cards, rows cut at the bottom edge, and H10 (2 of 3) a cut-off bottom row looks unfinished; moves-p H9 (2 of 3) an empty grid cell. Fixed: the scroll pane ends on a whole lane with a "More below" cue, a dashed Locked tile fills the last cell of a lane, lanes spaced 12 px.

Round 2 (moves-full-l, moves-p): moves-p clean (medians 6 to 8, no defect). moves-full-l (the grown-collection landscape frame): H3 (3 of 3) the Entrance side tab is tall and narrow unlike the 176x64 move cards, and H9 (3 of 3) still reads cramped. Medians 6 on every line (pass score 6).

Open for the builder and Daniel's look: the grown-collection state at 750x381 (323 usable height) is dense by nature; consider a one-lane-at-a-time layout with the lane tabs along the top instead of the side. The day-one landscape frames (starter, door, plaques, results) passed round 1 without defects.
