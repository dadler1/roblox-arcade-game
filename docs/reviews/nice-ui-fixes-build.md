# Nice UI fixes: build report

Result: 2 cards needed new code (2 commits). 4 cards were already fixed in earlier commits. Specs pass. I did not run Studio.

## Cards

| Card | State | Commit | Spec |
| --- | --- | --- | --- |
| 6afbd1a6 Results card drops the XP line (3252cc) | Already fixed. The layout grows the card by the shortfall. | `203c275` | `gamelayout` |
| 6afd43c7 Tournament banner over Results (ed225d) | Already fixed. The banner steps aside while Results is open. | `1430ba5` | `tournamentchip` |
| 6afbd1b7 Banner over Results Close, Mastery rail, tablet Mastery pane (ca56e6) | Already fixed. Banner rule in `1430ba5`. Scroll cue and content-sized pane in `227a7e8`. | `1430ba5`, `227a7e8` | `tournamentchip`, `masterylayout` |
| Tournament banner over the round pill, two Leave buttons (LS2 finding 2, no card id) | New code. The banner also steps aside while the clash overlay `MogHud` exists. | `47dd752` | `tournamentchip` |
| 6afce4e6 Goal done toast black tile (a8a7b4) | Already fixed. The drawn kinds exist and a spec checks every quest and perk icon. | `47d7d8c` | `drawnicons` |
| 6afbd1a8 Mastery sockets order | Already fixed. Each socket has a `LayoutOrder`. | `257c6c8` | `progressui` |
| `PadR` over the jump rect (LS5 finding 2; cards 6aead2ec, 6af5dc0e) | New code. | `08c6927` | `arcadejump` |

The Trello triage text said "not fixed" for 5 of these cards. The triage read code from before these commits. I ran the five specs above and all pass.

## What changed

- `TournamentChipRules.steppedAside` takes a third input: the clash overlay is open. `Tournament.luau` reads `PlayerGui.MogHud` and follows its start and end at once.
- `Config.ArcadeHud.Jump` holds the measured engine jump rect: 70 px on a phone and 120 px on a big screen, with a 9 px margin.
- `ArcadeLayout.jumpButton` and `jumpKeepOut` place the rect. A pad that lies in it moves up. If that is not free, it moves left. The two pads stay level.
- On 1032x1375 `PadR` rises 24 px. On 1375x1032 `PadR` moves to x 1089, left of the jump rect. `PadL` stays at x 216, so the pair is not a mirror there.
- Phone layouts do not change. Their gaps to the jump rect were 12 px or more.

## What Studio must still check

1. 1032x1375: start a tournament battle. The banner must hide. One Leave must show. The round pill must be clear.
2. 1375x1032 and 1032x1375: open Run and Escape and Mountain Racers. `PadR` must be clear of the jump rect (run `ls5-probe.luau`).
3. 1375x1032: look at the pad pair in Mountain Racers. `PadR` sits 120 px left of its old place. Decide if the look is good.
4. Capture the Results card, the Goal done toast and the Mastery window at 750x381, 401x778 and 1032x1375. Earlier commits only had offline checks.

## Batch 2

Result: 3 cards built (3 commits). 1 card was already done. 2 cards stay open and need a Studio check or a design step. Source: `docs/reviews/nice-studio-1.md`.

| Card | State | Commit | Spec |
| --- | --- | --- | --- |
| 6af5dc86 Stage image count over 600 | Built. Studio counted the whole Game gui (stage plus HUD). The stage plan stays under 600 (Snake 564, Run and Escape 448 at 1375x974). `Config.ArcadeHud.GuiImageBudget` = 700 now bounds the whole gui. The 20 counts from Studio are pinned under it. | `40e5d45` | `arcadescreens` |
| 6af5dc44 Prizes list `Animation` text 15.0 px | Built. The cause is the placeholder art of a prize tile. It showed the raw kind "Animation" in 72 px of art. `Catalog.kindWord` now gives "Moves", the word the wheels use. The label keeps the 16 px floor. | `31d091c` | `catalog` |
| 6af5dc3a Close X accessible name | Open. The engine has no `AccessibleName` member in this Studio build (pcall error). The attribute and the 94 percent transparent `Close` label are the only mechanism now. A new mechanism needs a Studio check of what the screen reader reads. | none | none |
| 6af5dc10 Wheels plate on `UI.window` | Already done in `77b6409`. `WheelMenu.openPanel` calls `UI.window` now. The triage row read old code. | `77b6409` | `wheellayout`, `windowlayout` |
| 6af5dc12 Quests and Aura layouts re-flowed to the mockup | Open. It is more than 1 hour of work: two windows, mockup frames, a mockjudge run and a Studio audit. It needs its own card pack. | none | none |
| Results spin counter showed "50/5" on Mountain Racers (nice-studio-1) | Built. The cause is a text fit: the count box was 48 px and held "50/50" with no margin. The heavy digits are about 0.66 em, so the last digit wrapped off the box. The box is now 60 px, the label never wraps, and the stub gives up 7 px on the phone upright. | `a3970cf` | `gamelayout` |

### What Studio must still check

1. Prizes list at 1032x1375: no text under 15.5 px. The prize tile art must show "Moves" for animations.
2. Run the Game gui image count again for Bagel Tennis, Brick Buddies and Fizz Float. They have no count yet.
3. Close X: find out if the engine screen reader reads the transparent `Close` label.
4. Mountain Racers Results card with a full meter: the count must read "50/50" on one line at 1032x1375.
