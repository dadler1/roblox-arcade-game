# Bumper cars mockup: judge v2 record (2026-11-13)
Mockup: `docs/ui/bumper-cars.html` (19 frames). Audit (M1 to M8): first run 11 of 19 frames failed (off-centre content, off-scale gaps); fixed; now 0 FAIL, no UNKNOWN, 3 exemptions (world layer marks). Output: `scripts/mockjudge/out/bumper-cars/` (not committed).

Round 1 (5 frames, 3 judgments each, anchor `top-game-2.webp`): the existing HUD drawn as dashed ghost boxes scored a defect (H10, 3 of 3 votes on two frames; H6 on portrait) and the engine controls read as unlabelled ovals (H6, H12). Fixes: the HUD is drawn in its real sticker style (ticket stub, doors with icon and word), the engine thumbstick and jump button look like the engine's, the ovals were world cars and are now drawn as cars, outlines on our controls are chunkier.

Round 2 (3 binding frames, 3 judgments each): pl-touch-driving, pp-touch-driving, pl-toast-idle: no defect majority and no line below the anchor; medians 6 to 8 on all lines (H4, H5, H11 at 6). One lone defect vote on portrait H5. Not re-judged: pl-keyboard-hint, pl-touch-hint (round 1 passed with median 6 to 8; the same HUD fix applies).

Result: mockup passes judge v2 for the Daniel look-over; the visual approval is still his.
