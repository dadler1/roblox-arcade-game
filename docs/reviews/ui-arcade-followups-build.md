# Build note: ui-arcade-followups (R-0041, T8)

Owner `ui-arcade-followups`, 2026-11-08. Commits: `160cabb` (allow-list and guard on 750x381), `fdc4585` (everything else). Studio not used: every check below is offline (Lune); the drawn parts have never been seen in the engine.

## What was built, by acceptance criterion

| Criterion | Where | Checked by |
|---|---|---|
| (1) every stat carries a word or is the progress pictogram; every pad carries its word | `ArcadeLayout` (`worded`, decals, plaque slots, pad `word`), `GameCopy.arcade`, `GameHud.stat` / `plaque` / `keycap`, `ArcadeShell` (decals, cells) | `arcadelayout`: word rule per game x device (2,540 checks), decal 3 px from its tab, plaques 120 x 66, 12 px apart, pad words, 44 px taps |
| (1) Brick Buddies wall dimmed | `ArcadeScenery` op `dim` (`Config.ArcadeHud.WallDim` 0.60), `ArcadeStage` veil | `arcadescreens`: veils outside the field, on the grid, after the tiles and before the bevel, 45 percent bound, budget |
| (1) Leave 42 px in a 48 x 48 tab, hit 45 holds it | `Config.ArcadeHud.LeaveKey/LeaveTab`, layout `KeyTab` + `Leave`, `GameHud.keycap("leave")` (rectangles, drawn X) and `keyTab` | `arcadelayout`: key 42, tab 48 in the corner with 3 px margins, hit 45 holds the key, 6 px clear of every stat and the chip, on 5 scales |
| (2) allow-list: four tablet cells + `RunEscape@short`, each with `decided`; guard checks 750x381 | `tests/specs/arcadelayout.spec.luau` `ALLOW` | removing the entry fails; skipping short again fails; a halved field fails on all four devices |
| (2) bands carry play space or content on 401x778 | layout panels (`Plate`, `MarqueeCell`, `DeckCell`, `Meter`, big pads, `Stat:mine/theirs` scoreboards), `ArcadeScenery.bandOps` (plate, no hero row except Snake's fruit), `GameHud.cell` / `meterPlate`, `ArcadeShell:powerMeter` | `arcadelayout`: `purpose` share 0.40 or more (Run 52, Racers 54, Basket 50, Bagel 51, Snake 48 percent), panels inside their band, off the field, 9 px apart |
| (2) all 28 cells keep their verify-2 numbers | nothing moves a field or screen | `arcadelayout`: screen share and field fill pinned to the printed digit for 7 games x 4 devices |
| replay contract untouched | no marker line, send, step, seed or score literal edited | `replaycontract`, `arcadescore`, `arcadescore3d` pass and are unchanged (`git diff` of those specs: empty); Basket Toss only adds lines around the segment loop, none of them a marker |
| no overlap, 3 px grid, one text size, no round shape, 3 bright modules a side | layout + scans | `arcadelayout` overlaps and grid on all games x devices; per-side module count on 750x381; `arcadescreens` size, colour and shape scans |

## Where the build follows the mockup and not the pack
Per the pack's Design update: plaques 120 x 66 (114 where the tablet's 126 px column allows only that: `BrickHud.columnPlaque`); pads 111 x 84 beside the field and 180 x 102 thumb keys (not 105 x 60 / 183 x 120); one wide objective cell (REACH THE DOOR, FINISH FIRST) instead of three; Snake keeps SCORE, BEST and COMBO as plaques (no tab left); TIME is the one wordless stat on 387 px strips; the stat word goes between icon and number on the full bars (icon kept on the phone upright); the title plate is 54 px with 3 px rules; Bagel scoreboards 180 x 120; the POWER meter plate 369 x 96 with 10 segments of 24 x 30 (the game's own count).

## Decisions the builder took (small, flagged)
1. **`Config.ArcadeHud.Key` stays 33.** The board games' table (T7: `TableLayout`, `TableArt`) and `GameLayout`'s chip read it. The arcade uses new `LeaveKey = 42`, `LeaveTab = 48`; `ChipH = 33` keeps the chip slot and `TOP_CLEAR` (so no field moved).
2. **Racers on 750x381: PLACE is a decal 3 px under the top tab** (its tab cannot widen: the field starts at the top). The tournament chip's slot gets a third candidate row under that decal.
3. **Snack Drop on the phone upright has no tournament chip slot** (SCORE with its word, TIME and the Leave tab fill the 387 px strip; the field is the whole screen, so there is no second row). `Tournament.luau` already treats `chip == nil` as "banner stays away until the game closes". `arcadelayout` allows exactly this cell (`noRow`). Needs a PO decision (Backlog item below).
4. **Basket Toss's sweet-spot bar is hidden together with the in-field POWER stack** on the upright layout (it is drawn beside that stack); the wide meter shows the lit segments only.
5. **Words are centred in `WordW` (18 px) boxes.** The conservative advance is what the layout reserves; the real Arcade advance is about 14 px, so the gap each side of a word reads a little loose (about 10 px at 5 letters). Studio will show whether to tighten `WordW` to 15 (multiple of 3).
6. `ArcadeLayout` required `GameCopy`; `GameCopy.arcade` is not in `entries` (the sentence-case rules are for the lower-case copy).
7. `BrickHud.plaqueAt` and `columnPlaque` snap to the **screen's** 3 px grid, not the panel's (the screen's origin is not a multiple of 3 on 750x323); the `arcadescreens` grid check now measures from the screen.

## Mutation checks (each fix reverted on the live file, spec run, file restored; all failed as they should)
allow-list entry removed (2 fail); guard skips 750x381 again (6); Leave 33 (58); hit 40 (86); no words (71); no decals (7); no Snake plaques (7); pads lose words (32); bands off (22); a field moves (chip gap 33: 2); no wall veil (8); veil 0.30 (2); key from a sprite (1); deck meter not painted (1).

## Not verified (the verifier's rows; no Studio here)
- Every drawn part in the engine: keycap rim, bevel, hover, pressed and shadow; the X glyph; the key tab seam against the shortened top bar; decals and plaques; cells (pictograms are the intro card's sprites at their own size, only those 27 px tall or less); the deck meter; the scoreboards; the veil.
- 401x778, 750x381, 1375x1032, 1032x1375 contact sheets and the compare against the mockup renders (`ui-reviewer`, R12); the judge re-run; Daniel's eyes on 401x778.
- The scored rounds (`score-compare`); not needed by the code (no replay line changed) but listed in the pack's Test plan.
- Real Arcade-font word width (decision 5).

## Backlog items for the PO to log
1. Snack Drop on the phone upright: the tournament chip has no slot (decision 3). Options: move TIME into the bottom bar, or a chip row inside the arena.
2. Basket Toss deck meter: bring the sweet-spot hint to the wide POWER meter (decision 4).
3. Studio pass: contact sheets, hover and pressed states, `measure-ui.luau` on the drawn keys, word width (`WordW` 18 or 15).
4. Rubric A10 versus R-0041 (judge v2 log, section 8): the words and cells are what the requirement asks for; the rubric line has to give.
5. Tablet upright (1032x1375): cells, keys and plaques are drawn at the phone's sizes (keys up to 240 wide); scaling them to the bigger band is a design question.
