# Studio checks, 2026-11-01 (quest board, ONB1, TN1)

Run by the main session in "Arcade Cafe" with the Studio MCP, using the dev commands. Playtests use the test data store. One Studio user at a time, under `scripts/studio/studio-lock.py`. Results below are what was observed, not inferred.

## Quest board (X2a, X2b-1, X2b-2)
- **Server flows** (dev `("quest", ...)`): the first set deals playTwoGames 1/2, scoreSnake, finishMog. Finishing a goal pays its slot reward once (+3, +4), the day total reaches +10, shifting the UTC day deals three new goals, a swap replaces one goal and spends the day's swap.
- **Panel** at phone landscape (640x284, compact), phone portrait (368x600) and tablet (640x600), measured by re-parenting it into fake screens (the device simulator blocks the click tool): no button under 44 px, no text under 16 px, nothing outside the panel.
- **Toasts:** goal done (+N count-up), "All done today!" card with "🎟 +10 from goals" and "New goals tomorrow", removed after their hold time.
- **Lobby board:** moved from x 40 to 47.5 between the two lobby planters (a planter at x 35 hid the left edge). It drew the player's own goals, updated live (green outline, "+3 ✓", "Done!", a checked goal-day pip), 800x600 canvas, all text at least 36 px.
- **Show me:** the row's ▶ closed the panel and put the beam and arrow on `Snake_1`.
- **Not seen:** the confetti falling, the board's "Open" prompt triggered in the engine, a real match driving a goal.

## HUD row (Goals button added)
Ticket counter 12-180, Goals 188-236 (48x48), Mog 244-340 (96 wide) on phone landscape (750x381), phone portrait (401x778) and a tablet (1032x1375 portrait): no overlap, nothing off-screen in the row. The first-steps line sits below it (y 70) at 480, 320 and 360 px wide with 16-20 px text.

**Known and not from this work:** on phone landscape the left menu column (Customize, Emotes, How to Play, Spin) is scaled to 0.6, so its buttons are 38 px (under 44), the top one starts above the screen (y -35) and the next overlaps the ticket counter. It is the deferred "HUD menu column" item. Players on a phone in landscape cannot reach Customize until it is fixed.

## ONB1 (first minute)
- Cabinet stage for a reset profile: the line "Try Snake! Follow the arrow.", a beam, and the arrow on `Snake_1`'s seat. At 3 seconds the pitch ("Play arcade games, win style, mog your friends in the arena.") is gone from the line, as designed (6 seconds).
- After a first match (a forfeit from the Snake cabinet, which still counts as a finished match for the funnel): the arena stage, "Pixel Pete always opens with Disrespect. Tap to mog!", the beam on, and the arrow on `Regular_PixelPete` (89 studs away).
- A forfeited first match does not unlock the quest board (forfeits don't count).
- Not done: tapping Pixel Pete through the real prompt and finishing the tutorial mog.

## TN1 (tournament), server side
- `("tournament", "go")`: a bracket of the player, Ticket Tess, Retro Rae and Pixel Pete. Semi 1 went live after about 9 seconds.
- The player left mid-match (`("stand")`): Semi 1 was decided for Ticket Tess, the other semi and the final were settled between regulars, then results, then idle after about 25 seconds of results. The regulars are free again afterwards (frozen only because the player is out of their active range).
- The player got 10 Flex for reaching the semi-finals even though they walked out of the match. That follows `Config.Tournament.Flex` (semi 10) but rewards a forfeiter; worth a decision.
- Sign-up opened and closed with nobody in: back to idle.
- A player who signed up and then turned Duels off was removed from the sign-up (1/4 to 0/4).
- Not done: a two-client bracket, the banner UI on three devices after the review fixes, a real mog played through to the end inside a bracket.
