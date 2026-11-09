# UI design wave: measured output (verifier-ui-design, 2026-11-09, HEAD e562270 + ledger commit)

Studio: The Mog Arcade, test data store, new-player profile, 5,000 tickets. Devices: iPhone 17 Pro landscape 750x381 and portrait 401x778, iPad Pro M5 (13in) landscape 1375x1032 and portrait 1032x1375 (simulator reset afterwards). Offline results: `offline-check.txt`, `offline-specs.txt`. Captures: `captures/`.

## Tool and sync (honest)

- **Sync.** After Daniel connected Rojo: 241 scripts, digest 885758487 in Studio equal to the repo (same name-sorted "name hash" digest as `studio-hashes.luau` and `compare-hashes.py`, computed by `execute_luau` and by a Python replica): 0 differ.
- **Audit kit.** `overlap-audit.luau`/`uicheck` could not be installed (plugin HTTP to localhost refused). A compact module `ReplicatedStorage.VAudit` was written for this run (about 8 KB, in the Edit place for the playtest copy, deleted afterwards: 0 temporary instances left). It walks every enabled ScreenGui except Roblox's TouchGui, ContextActionGui and Freecam. Per state it counts: undeclared overlaps between painting elements that are not ancestor and descendant (1 px tolerance, 16 px2, not counting full-bleed over 35 percent of the screen or 95 percent containment; `IntendedOverlap` marks respected), clipped elements (scroll content apart), off-screen, text overflow, text under 15.5 px (TextScaled labels read their `UITextSizeConstraint` minimum, otherwise `TextBounds.Y`), taps under 44, contrast (nearest opaque ancestor, 4.5:1, 3:1 from 24 px) and emoji or arrow codepoints in text. It also measures each chunky button's `Rim` (the lit face) centre against the button centre. Exempted by design and listed here: the two arms of the drawn Close X, `TextShadow`/`WordShadow`/`DecalShadow` labels, the invisible `AccessibleLabel`, and the `AuraTags.AuraPlate` plate (it reads 0,0 136x44 over every screen but is not visible in any capture; its pairs are counted apart as an artefact). Not run: palette, font and default-look checks, `measure-ui.luau`.
- **Opening screens.** Menus through `DevOpenMenu` on the client (the real `Menus`). Board games and arcade games through the real `Server/Games/<Game>` module and remotes (a stand-in partner, `VHarness`, copied from `docs/reviews/arcade-refresh-verify/tools/verify-harness.luau`). Aura Battles through a clone of the real `Mog` module with one function appended (`__open`). Quests through a clone of the real `Quests` module the same way (panel gui only, one goal done). Gift and the real Goals door: not reachable (the plugin cannot click and its `require` cache is separate from the game's).
- **Engine touch controls.** `TouchGui` `ThumbstickStart` and `JumpButton` rects are read live; a board, key, text or `Play` rect inside one is a zone hit.

## R-0037 window family

| Check | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| Menus (Wheels, Shop, Style, Emotes, How to Play, Snack Bar), own gui: undeclared overlaps | 0 each (Close X arms exempt) | 0 each; Shop 2 (see R-0039), Snack 4 (drawn icon parts) | 0; Snack 4 (drawn icon parts) | same as 1375x1032 |
| HUD step-aside: Menus against other guis | 0 pairs (not counting the AuraPlate artefact) | 0 | 0 | 0 |
| Close X | 44x44, rim face dx 0 dy 0 | 44x44 | 44x44 | 44x44 |
| Lit-face centre of every chunky button (button centre vs `Rim` centre, 1 px) | 26 of 29 measured at 0.0; **3 Odds buttons dx = 11.0** (84x44, rim 54x42) | 3 Odds off by 11.0 (90x44, rim 60x42) | 3 Odds off by 11.0 (96x52, rim 66x50) | 3 Odds off by 11.0 |
| Results card (Seat gui): tab, Close, Done | lime tab "Checkers", Close 44x44, Done 170x48, faces 0.0, overlaps 0 | Close 44x44, Done 170x48, card 385x340, overlaps 0 | Close 44x44, Done 170x48, card 560x320 | **Close 33x33, Done 127x36 (taps under 44)**, card 420x240 |
| Aura Battles menu own gui | 1 (drawn shield `Icon_shield.Top` x `Point`) | 1 (same) | 1 (same) | not run |
| Aura wording | "Aura Battles", "Watch the fight", "Auto", hint "Cinematic swoops the camera. Still shots..." | same | same | not run |
| Quests panel (clone, 750x381 only) | 6 overlaps, all drawn icon parts (`Icon.Back`/`Tip`, `Chord0`/`Chord3`, `Chord1`/`Chord2`, tick outlines); 6 chunky faces at 0.0; tab and red Close as the family; emoji on the Toast over it (gift) | not run | not run | not run |
| Emoji or arrow glyph on a TextLabel of these screens | **How to Play: `More` button icon "❓", `Back to top` icon "⏫"** (More games is shown only while rows scroll: 750x381 only); Quests Toast 🎁 | 0 | 0 | 0 |

Captures: `captures/750x381-wheels-odds-face-offset.jpg` (the lit rim of each Odds button sits right of centre and is about two thirds of the button), `captures/750x381-results-card.jpg`, `captures/401x778-results-card.jpg`, `captures/750x381-quests-clone.jpg` (the HUD doors and a quest toast show over the panel: a clone artefact, no `Modal.watch`).

## R-0039 art and content

| Check | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| How to Play tiles with an `Art` image | 10 of 10 | 10 of 10 | 10 of 10 | 10 of 10 |
| How to Play grid | 3 columns, 160x76 tiles, viewport 496x160: 2 whole rows | 2 columns, 176x112, viewport 361x592: 5 whole rows | 4 columns, 161x84, viewport 670x268: 3 whole rows | same as 1375x1032 |
| Wheel list pies | 96x96 (three) | 92x92 | 240x240 | 240x240 |
| Style chips | one row of six (y 70, x 159 to 721, 87x44 each, Chips frame not scrolling) | two rows of three (237x96, 73x44 each) | one row of six (661x44) | one row of six |
| Shop footer | 11 words (limit 12), TextScaled min 16 px | 11 words | 11 words | 11 words |
| Shop Buy buttons | 163x56, `Role` = primary | 117x56, primary | 163x56, primary | 163x56, primary |
| Snack Bar rows | Buy 163x48, scroll cuts 0 | Buy 107x48, scroll 361x424 canvas 496, scroll cuts 0 | Buy 163x48, scroll 536x424, cuts 0 | same |
| Aura Battles switches | two columns: "Battles off" at 207,80 and "Hide aura" at 439,80; "Watch the fight" and the Auto button (456x48) inside the panel without scrolling | one column (209x56 each) | one column (304x56) | not run |
| Shop (own gui) overlaps | 0 | **2: `Sub.BestValue` (and its label) over `BuyTicketsSmall`, 358 and 116 px2** | 0 | 0 |
| Wheel Odds button opens the odds; shown odds equal the server wheel's | not run (no click) | not run | not run | not run |

## R-0040 board games (real `Server/Games` module, stand-in partner)

| Check | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| Undeclared overlaps, own gui, other than drawn layers (key `Base` under `Face`, the `Plaque` lip) | 0 on all three games | 0 | 0 | 0 |
| Clipped, off-screen, text overflow, taps under 44 | 0 / 0 / 0 / 0 | 0 | 0 | 0 |
| Name-and-portrait box, ring face | none: plain "PIXEL PETE" / "VS PIXEL ..." text | same | same | same |
| Turn words | "YOUR TURN" (Checkers, Four in a Row, Mancala); "THEIR TURN" not seen (no partner move) | same | same | same |
| Ring seconds | "28s" in the ring (Checkers) | "28s" | "28s" | "28s" |
| Board and keys (x,y wxh in game gui coordinates, the gui starts below the 58 px top bar) | Checkers Play 231,18 288x288; Four in a Row 207,18 336x288; Mancala pits 58x137, stores 58x281; Leave hit 45x45; Done 105x60; panel bottom gap 17 | Checkers Play 8,126 384x384; Four 11,186 378x324; Mancala 8,198 384x264; Leave hit 45x45 | Checkers 231,30 912x912; Four 236,99 903x774; Mancala 99,84 1176x588 | Checkers 72,132 888x888; Four 75,204 882x756; Mancala 12,210 1008x720 |
| Engine touch controls (`TouchGui`) | `ThumbstickStart` 29,230 74x74; no jump button shown; zone hits 0 | `ThumbstickStart` 29,627 74x74; zone hits 0 | `JumpButton` 1205,764 120x120, `ThumbstickStart` 58,788 148x148; zone hits 0 (Mancala board bottom 730, Checkers right edge 1143 against 1205, left edge 231 against 206) | `ThumbstickStart` 58,1131 148x148; zone hits 0 |
| Done | unlit at the start of a turn (muted blue) in the capture; lit-while-a-jump-can-end not driven | n/a | n/a | n/a |
| **The board is drawn** | **no: a flat peach rectangle where the squares and pieces belong (capture)** | not captured | not captured | **no (Checkers and Mancala captures)** |

Cause read from the live tree (1032x1375 Mancala): the game gui uses `ZIndexBehavior.Global`; `TableScenery` children `BoardLip` (z 7, peach 1,0.77,0.60, 1014x726) and `BoardShadow` (z 6) draw above `Play.Frame.Board` (z 1, brown) and its 14 pits, so the board and pits are covered. Captures: `captures/750x381-checkers-board-hidden.jpg`, `captures/1032x1375-checkers-board-hidden.jpg`, `captures/1032x1375-mancala-board-hidden.jpg`. The same code runs on every device.

## R-0041 arcade follow-ups (seven games; `fill` = Play extent across the lit stage's shorter side, as `ArcadeLayout.fieldFill`; `share` = lit stage area over the usable screen)

| Game | 750x381 fill / share | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| Brick Buddies | 0.990 / 0.903 | 0.992 / 0.917 | 0.844 / 0.955 | 0.994 / 0.961 |
| Snake | 0.990 / 0.903 | 0.992 / 0.917 | 0.872 / 0.955 | 0.953 / 0.961 |
| Snack Drop | 1.000 / 0.903 | 1.000 / 0.917 | 1.000 / 0.955 | 1.000 / 0.961 |
| Basket Toss | 0.874 / 0.903 | 0.992 / 0.941 | 0.828 / 0.955 | 0.994 / 0.975 |
| Run and Escape | 0.825 / 0.903 | 0.992 / 0.917 | 0.775 / 0.955 | 0.994 / 0.961 |
| Mountain Racers | 0.931 / 0.886 | 0.992 / 0.933 | 0.821 / 0.949 | 0.994 / 0.970 |
| Bagel Tennis | 0.931 / 0.916 | 0.992 / 0.937 | 0.884 / 0.966 | 0.994 / 0.973 |

(750x381 fills: Play height over the stage height 309 or 303, from the Play and stage rects of the first run.) Under 0.85: Run and Escape 750x381 (0.825) and the four tablet-sideways cells Brick Buddies 0.844, Basket Toss 0.828, Run and Escape 0.775, Mountain Racers 0.821: exactly the allow-listed cells (77.5 to 84.4 percent). Share 0.886 to 0.975 everywhere.

On all 28 cells: Leave tab 48x48, key 42x42, hit 45x45; own-gui overlaps 0 except the `Shadow`/`Word` label pairs (exempt); text under 15.5 px 0; taps under 44 0; clipped only decor (`Tiles.Alt`, `Tiled`, `ridge`, `hills`, `centerDash`, `StationFrame`). Words found on screen: SCORE, BEST, TIME, LEVEL, BRICKS, POWER, MOVE, BLAST, JUMP, LEFT, RIGHT, SWIPE, EAT, AVOID, "REACH THE DOOR", "FINISH FIRST", "FIRST TO 3", PLACE, SPEED, YOU, THEM. Phone-upright bands: titled plaques (BASKET TOSS, SNAKE, RUN AND ESCAPE, MOUNTAIN RACER, BAGEL TENNIS), a hint line, the POWER meter, and the pads (captures `captures/401x778-brickbuddies.jpg`, `401x778-runescape.jpg`; the wall stripes read dim in the first).

Engine controls against the arcade pads (observation): `PadLHit` (and its word) lies inside `ThumbstickStart` in Snack Drop, Run and Escape and Mountain Racers on 750x381, 1375x1032 and 1032x1375 (and the Snake `BEST` word on 750x381, Snake `SWIPE`, Bagel `YOU` on the upright phones). Not an R-0041 criterion.

## Baseline observation, outside the four tickets

At 750x381 the idle HUD shows `Hud.TicketButton` overlapping the invisible `AuraTags.AuraPlate` (3,171 px2): the plate sits at 0,0 and is not visible, so it is not a user-visible defect; every audit above sets it aside.
