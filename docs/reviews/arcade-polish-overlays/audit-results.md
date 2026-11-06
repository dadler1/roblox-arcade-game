# Arcade polish 1: overlap audit, banner chip and Leave hit (2026-11-05, owner `arcade-polish-overlays`)

Pack `docs/cards/arcade-polish-overlays.md`; requirements R-0033 (criteria 12, 7) and R-0024 (criterion 4). Findings F1, F2, F8 of `docs/reviews/arcade-refresh-verify.md`.

## How it was run
Studio: The Mog Arcade playtest, device simulator iPhone 17 Pro landscape (750x381) and portrait (401x778), iPad Pro M5 (13in) landscape (1375x1032) and portrait (1032x1375); simulator stopped afterwards. The ticket's four files were pushed with the report receiver (`/src/...`) because Rojo was down; the other builder's game files were not touched.
Harness (`tools/arcade-audit-run.luau`, installed as `ReplicatedStorage.UIAudit.Run` in the playtest copy only): for each of the 7 games it builds the real shell on the real `Game` gui with `GameShell.new` and the game's own `mount` (a made-up start, no server match, no frames), hides the venue HUD as a real match does, waits 4.5 s, then runs the repo's audit modules (`tools/rbxtest/studio/overlap.luau`, `uicheck.luau`) over the whole PlayerGui:
- **banner open**: the venue's `TournamentState` remote was fired from the server (sign-up open, 25 minutes left), so the Tournament gui shows the chip;
- **banner closed**: the same screen with the `Tournament` ScreenGui switched off.
The harness also lists every painting element of the game that the banner or chip rectangle touches, scenery excluded (the "over" column), so the chip's own mark cannot hide a real hit.

## Result: unintended overlaps (raw script verdict), 7 games x 4 devices, banner open and closed
All 56 audits read **overlaps = 0**, offscreen 0, text overflow 0, and no MAJOR style finding (tap size included).

| Game | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
|---|---|---|---|---|
| Snake | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| Snack Drop | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| Basket Toss | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| Run and Escape | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| Mountain Racers | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| Brick Buddies | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| Bagel Tennis | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
(banner open / banner closed)

The verifier's run had 98 to 2158 raw overlaps per game and device.

## What was marked `IntendedOverlap` (all in `src/client/ArcadeShell.luau` and `Tournament.luau`)
| Mark | Why it is not a real overlap |
|---|---|
| `ArcadeStage` (the stage scenery) | tiles, backdrops and edges are layered behind the field, the strips and the keys by design |
| `StationFrame`, `StationStripe` | 9-slice pictures drawn over the whole panel with a clear middle; the audit sees their box |
| `Backdrop` (GameStage's ink fill on phone and portrait) | fill behind the stage |
| each strip (`TopBar`, tabs) | stats and the Leave key sit on their strip; `arcadelayout.spec` keeps strips off the field |
| `Play` (the field), scope **inside** | the game's own art layers (tiles under sprites) overlap each other only inside the field; anything of the shell over the field is still found |
| pad icons | an icon sits on its keycap |
| Snack Drop only (full-bleed): stats, Leave face, pad face | they sit over the edge of the field that is the whole screen; `safeTop` keeps play below the bar |
| Mountain Racers progress stat, scope inside | the car rides on the dashed track |
| `TournamentChip` | a layer above the shell's panel by design; its slot is kept clear of the field, stats, strips tabs, pads, Leave hit and intro card by `arcadelayout.spec` (1,200+ checks) and by the harness's "over" column below |
Not marked: any overlap between two stats, between a stat and the field of a non-full-bleed game, between the intro card and anything, or anything over the Play field's art from outside.

## Banner chip (F1)
The chip sits in the slot `ArcadeLayout` reserves (`layout.chip`, the shell's empty frame `TournamentChipSlot`): the widest free stretch of the top strip's row, else the row under the strip in a stage gutter beside the field, always at least 30 px from the field. "Over" lists every painting game element the chip touches, scenery excluded.

| Game | 750x381 chip x,y wxh | 401x778 | 1375x1032 | 1032x1375 (scale 0.75) | over |
|---|---|---|---|---|---|
| Snake | 558,10 117x33 | 184,15 156x33 | 1143,10 156x33 | 846,300 117x24 | nothing |
| Snack Drop | 519,10 156x33 | 241,15 99x33 | 1143,10 156x33 | 846,300 117x24 | the top 39 px of the full-bleed field, under the bar (play starts at `safeTop`) |
| Basket Toss | 27,55 90x33 | 241,15 99x33 | 1143,10 156x33 | 846,300 117x24 | nothing |
| Run and Escape | 27,55 90x33 | 241,15 99x33 | 1143,10 156x33 | 846,300 117x24 | nothing |
| Mountain Racers | 27,55 90x33 | 184,15 156x33 | 1143,10 156x33 | 846,300 117x24 | nothing |
| Brick Buddies | 27,55 114x33 | 184,15 156x33 | 1143,10 156x33 | 846,300 117x24 | nothing |
| Bagel Tennis | 15,13 102x33 | 184,15 156x33 | 1155,13 156x33 | 855,302 117x24 | nothing |

The first Basket Toss run (field gap 6 px) found the chip touching the rim, which hangs 26 px out of the field to the left (`Court/Hoop` 121 to 172 against a field at 147); the gap became `Config.ArcadeHud.ChipFieldGap = 30` and the run above is after that.
Screenshots (banner open, every game on every device; Brick Buddies with the banner closed too): this folder, `<device>-<game>-banner-open.jpg`. They were taken at the shell's mid state with no match behind it, so Brick Buddies shows no bricks and the live games show their idle field.

## Leave hit (F8)
`LeaveHit` AbsoluteSize read **45x45** on 750x381, 401x778 and 1375x1032 and **44x44** on 1032x1375 (it was 33x33): the layout takes the stage's UIScale (0.75 there) and grows the hit to `ceil(44 / scale)` = 59 design px, pushed back inside the screen; the drawn key stays 33 px. `arcadelayout.spec` checks scales 1, 1.25, 0.75, 0.6 and 0.5 for every game and device.

## Not covered
- Only the idle state 4.5 s after mounting each game. The intro card, results card, waiting panel and a real live match were not audited with the chip up (the layout spec keeps the chip clear of the intro card).
- The banner's own states: the expanded sign-up card and the "In!" and results lines are not shown while a game is open (the chip shows a line only); the venue banner outside a game was not re-checked on a device.
- `clipped` stays above zero (stage tiles cut by the screen's clip, scenery by design): Snake 22/25/5/5, Snack Drop 0/2/0/0, Basket Toss 12/24/40/40, Run 7/31/6/6, Racers 25/29/30/30, Brick 27/59/80/80, Bagel 1/2/0/0 on 750x381, 401x778, 1375x1032, 1032x1375.

## Addendum: after the review fixes (750x381, 2026-11-06)
Changes: the chip is a stepped-corner pixel plate (night fill, cyan edge, Paper text; `*-pixel-chip.jpg`); Snack Drop's marks on each stat, the Leave face and the pad face became one mark on the full-bleed field. Re-run on 750x381, all 7 games, banner open and closed: **overlaps = 0 for all 14 audits**, Leave 45x45, chip rectangles unchanged, nothing under the chip except Snack Drop's field top (above `safeTop`).
Restore check, scripted in the playtest (Mountain Racers, then Snake): game open `chip=true banner=false`; after the game was closed `chip=false banner=true`; second game open `chip=true banner=false`; second close `chip=false banner=true`. Character reset and a new match reach the same `closeGame()` (checked in `tournamentchip.spec`); they were not triggered live.
