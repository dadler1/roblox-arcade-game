# Overlap audit, measure and style results (2026-11-05, owner `verifier-arcade-refresh`)

Studio: The Mog Arcade (place 138310403112781), playtest, Rojo down, so two stale scripts (`StationService`, `client/Games/MountainRacers`) were put right from the repo through the report receiver before any capture; the hash check read 0 differ afterwards.

Tool: `scripts/studio/overlap-audit.luau`'s modules (`tools/rbxtest/studio/overlap.luau`, `uicheck.luau`) run through `tools/verify-mine.luau` on the `Game` ScreenGui only. The helper adds a **foreground** filter: an overlap counts as foreground when neither element covers more than 35 percent of the viewport and neither contains the other by 95 percent or more. The script's own verdict (FAIL when any unmarked overlap exists) is the **raw** column. The new shell's layered stage art (tiles, backdrops, frames) carries no `IntendedOverlap` mark, so raw is large on every game; the foreground column is only a triage aid, not the script's verdict.

State = mid-play unless noted. "clipped" = elements cut by a clipping ancestor (stage art cut by the field; most are intended scenery).

| Game | 750x381 raw / fg / clipped | 401x778 raw / fg / clipped | 1375x1032 raw / fg / clipped |
|---|---|---|---|
| Snake | not measured (the round ends 1 s after the intro with no input) | 1219 / 83 / 25 | 2120 / 148 / 5 |
| Snack Drop | 151 / 1 / 1 | 131 / 0 / 2 | 98 / 0 / 0 |
| Basket Toss | 617 / 110 / 14 | 1104 / 73 / 34 | 2053 / 209 / 50 |
| Run and Escape | 931 / 185 / 14 | 1707 / 84 / 38 | 679 / 113 / 10 |
| Mountain Racers | 1024 / 132 / 30 | 1519 / 112 / 32 | 2158 / 149 / 33 |
| Brick Buddies | 418 / 98 / 27 | 426 / 44 / 59 | 669 / 177 / 80 |
| Bagel Tennis | 232 / 11 / 1 | 292 / 8 / 2 | 248 / 8 / 0 |

Reading: the script reports FAIL for every game on every device (raw above 0); no game reads 0. Off-screen 0 and text overflow 0 everywhere. The only foreground overlaps that are real HUD elements: the word callout's `TextShadow` over its `Text` (a deliberate drop shadow, 85 percent; Snack Drop, Bagel Tennis) and the Bagel Tennis `ArcadeStage/Frame` x `creaseL/R`, `BottomTabL/R` (8 to 25 percent of 117 to 225 px2). The other foreground rows are stage tile layers over play layers (`Tiles/Tiled` x `Court/Frame`, `Moon/Frame`, `Lawn/Wall/Blocks`, `Mountain/Sky`), which are scenery, not HUD.

Style findings (uicheck): MAJOR `tap` `Stage/GamePanel/LeaveHit` 33x33 (under 44) on the portrait tablet 1032x1375 only; MAJOR `unlabelled` `Tournament/TournamentBanner/Close` (venue banner, not the arcade shell) when the tournament banner was up. MINOR everywhere: palette (the retro fills such as `#15123A`, `#2B2468`, `#FFF4DC` are not hangout-ui tokens, expected for a separate retro palette) and `font Arcade is not in the style guide` (the word callout).

Banner over the game: the venue's Aura Tournament banner (`Tournament/TournamentBanner`, a ScreenGui outside `Game`) sat over the play field in the screenshots `750x381-snackdrop-*` (before the banner closed), `750x381-runescape-intro-reduced-motion`, `401x778-brickbuddies-mid-tournament-banner-over-field`, `401x778-bageltennis-mid-tournament-banner-over-field` and `1375x1032-snackdrop-leave-tap1-sure-tournament-banner-over-field`. The HUD element it covers is the time plate or the play surface.

`measure-ui.luau` was run once (750x381 Snack Drop, whole PlayerGui): `BUTTON '' 105x60` (move pad), `BUTTON '' 45x45` (Leave hit), the venue's own small texts (`AURA` 13 px, `E`/`Snack Drop` prompt 14 px) and the leaderboard boards' wrapped tab labels; it measures the whole PlayerGui including the venue HUD, so it adds nothing about the arcade shell beyond the two pad and Leave sizes. All 44 px minimums hold on the shell's pads (105x60) and the Leave hit (45x45 on 750x381 and 1375x1032).
