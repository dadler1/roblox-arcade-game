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
