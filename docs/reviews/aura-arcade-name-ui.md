## UI review: facade board and arena screen (card aura-arcade-name, R-0064, commit `693195f`)

**Verdict: NOT VERIFIED.** The captures show no clipped or overlapped text that this commit causes. One Blocker and one Major are open. Both look older than this commit. This run did not use Studio.

Review type: Part 1 (code and captures). Do not tick "UI checked" in the card pack. The trends brief is current (review again by 2026-12-31).

| Severity | Count | From this commit |
| --- | --- | --- |
| Blocker | 1 | 0 |
| Major | 1 | 0 |
| Minor | 4 | 0 confirmed (see m1) |

| Id | Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- | --- |
| B1 | Blocker (pre-existing) | overlap | The lobby ceiling hides the whole name on the facade board. The board spans y 30.8 to 39.2. The ceiling is at y 32. The lobby view shows only the lower neon trim and no text. | `src/shared/ArcadeDressPlan.luau:145-175`, `src/shared/VenueLayout.luau:554`, `lobby-view-750x381.jpg` | Gate: unintended overlap. Lens 2 and 9 | Move the sign below y 32, or open the ceiling in front of it. Take a lobby capture with no hidden parts. |
| M1 | Major (pre-existing) | style | The arena screen content sits high. At tablet, the top margin is about 34 image px and the bottom margin about 68. The "HIGHLIGHTS" column shows two fixed labels and no data, so it looks like a placeholder. | `src/server/Venue.luau:1326-1337`, all three arena captures | R4, R12 (looks right) | Centre the three columns in the screen. Show real highlight data, or remove the column. |
| m1 | Minor | sibling | Headings in one row differ in height: "BRACKET" about 21 image px, "NEXT BATTLE" 18, "HIGHLIGHTS" 17. Rows differ too: "Semi" 15, "Final" 18, "Big wins" 20. The longer new header fills its box width, so `TextScaled` limits its size. I did not see the old size. | `Venue.luau:1327-1336`, `arena-1375x1032.jpg` | Lesson 2026-11-04 (one text size for each type) | Give one size limit to all headings and one to all rows. Fix it with M1. |
| m2 | Minor (pre-existing) | overlap | The top of the neon arch touches the lower trim of the facade board. It does not touch the text. | `facade-1375x1032.jpg`, `facade-750x381.jpg` | Lesson 2026-11-04 (pieces that meet) | Leave a gap between the arch and the trim. |
| m3 | Minor (pre-existing) | usability | Arena rows are small on the phone from this camera: capital height about 6 to 7 image px (about 9 logical px, an estimate). | `arena-750x381.jpg` | U10 | Use fewer rows or larger rows. |
| m4 | Minor (pre-existing) | usability | A young player can fail to understand "TBD". | Arena screen, `TournamentRules.luau:554` | U9 | Use a plain word or a dash. |

### Judgement on the hidden facade board

I agree that B1 goes to the Backlog as its own card. This commit changes only the words on the board. I do not agree that the fault is cosmetic, and by the gate rule it is a Blocker.

The code review found one saved sign with the game name: the facade board. Its two `MOG ARCADE` labels are the text and its shadow. The board faces the lobby, so the new name is probably not visible in normal play. I did not test other camera angles or zoom levels. Fix B1 before the next publish, or ask the PO to accept the risk.

The caller states that the fault existed before this card. The code agrees, because the position values are separate from the text line. I did not read the git diff, because this run has no shell.

### What I see in each capture

- `facade-750x381`: "AURA ARCADE" is complete, centred and clear inside the neon frame. The arch meets the lower trim.
- `facade-401x778`: The text is complete and centred. The camera view cuts both side posts of the frame. This shot cannot show the whole board.
- `facade-1375x1032`: The whole board and the text are visible and centred. The board has much dark space at the left and right of the text.
- `arena-750x381`: All labels are complete. The posts do not cover text. The rows are small, and the content sits high.
- `arena-401x778`: All labels are complete and fit the width. The shot shows sky at the top, and the caller hid trusses for it.
- `arena-1375x1032`: All labels are complete. Text sizes differ between siblings, and the lower part of the screen is empty.
- `lobby-view-750x381`: The facade name is not visible. Only the arch and a thin trim line show.

### Contact sheet

All paths start with `reports/2026-11-29/aura-arcade-name/`.

| Device | State | Image | What it shows |
| --- | --- | --- | --- |
| Phone landscape | Facade, parts hidden, no HUD | `facade-750x381.jpg` | Full board with the new name |
| Phone portrait | Facade, parts hidden, no HUD | `facade-401x778.jpg` | Full name, frame sides out of view |
| Tablet | Facade, parts hidden, no HUD | `facade-1375x1032.jpg` | Full board with the new name |
| Phone landscape | Arena idle, no HUD | `arena-750x381.jpg` | "AURA ARENA" and "NEXT BATTLE" |
| Phone portrait | Arena idle, trusses hidden, no HUD | `arena-401x778.jpg` | Same words, all complete |
| Tablet | Arena idle, no HUD | `arena-1375x1032.jpg` | Same words, all complete |
| Phone landscape | Lobby, HUD at rest with a hint | `lobby-view-750x381.jpg` | Ceiling hides the facade name |

The phone images have an aspect near 2.18 to 1. This differs from 750x381. The likely cause is a capture of the full device screen. I did not confirm it.

### Mockup against build

| Device | Difference | Accepted? |
| --- | --- | --- |
| All | No mockup exists, so I made no comparison. | Yes. The card says "No design run" and "The layout does not change". |

### Rubric

Pixel numbers are estimates by eye on the opened images (about 3 px error). Nobody measured them with `execute_luau`.

| Line | Result | Measured number | Evidence |
| --- | --- | --- | --- |
| R1 | n/a for the card | Heading heights 21, 18, 17 | World headings are not chips or buttons. See m1. |
| R2 | n/a | none | No door or button changed |
| R3 | n/a | none | No icon changed |
| R4 | fail (M1). 1 px rule NOT VERIFIED | Facade text centre offset about 2 px. Arena margins 34 and 68 | Facade and arena captures |
| R5 | fail (B1) for the world sign | Ceiling y 32, board y 30.8 to 39.2 | Lobby view |
| R6 | n/a | none | World signs |
| R7 | pass | none | Neon frame, magenta text and Arcade font match the venue |
| R8 | n/a | none | No mockup |
| R9 | n/a | none | No brief |
| R10 | pass | Facade 2 words. Arena about 16 words | Same word count as before for the header |
| R11 | n/a | none | Not an arcade game |
| R12 (looks right) | fail | See B1 and M1 | I opened all 7 captures |
| R12 (retro arcade) | n/a | none | Not an arcade game screen |
| RM | n/a | none | Nothing moves |

I did not score V1 to V8, because the card changes sign words and not the venue dress. I did not score the eight game screen elements.

### U and S lines, references

| Line | Result |
| --- | --- |
| U1, U3 | Pass: "AURA ARENA" and "NEXT BATTLE" say what the screen is. |
| U5 | Fail (B1). |
| U9 | Minor (m4). |
| U10 | Minor (m3). |
| U2, U4, U6, U7, U8, U11, U12 | n/a, or NOT VERIFIED for the other tournament states (U7). |
| S1, S2 | n/a for 2D kit parts. The review found no new colour in the lines that it read. |
| S3, S4, S5 | Pass by eye. M1 covers the layout fault. |
| S6 | n/a. |
| S7 | Pass by eye on dark plates. Nobody measured the contrast. |
| S8 | Fail through B1 and M1. |

Reference screens: I compared the six changed views with each other and with the lobby view. No second reference capture came with the card.

### Design review lens

| Question | Result |
| --- | --- |
| 1, 4, 8, 10, 11, 12 | Pass on the captures. "Battle" is clear. |
| 2, 9 | Finding: B1. Question 9 also covers m3. |
| 3 | Finding: m1. |
| 6 | Finding: m4. |
| 5, 7 | n/a. |
| 13, 14 | NOT VERIFIED. The sky in the captures can come from the hidden parts. |

### Overlap audit

| Screen | State | Device | Overlaps | Clipped | Off-screen | Overflow | Result |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Facade board | idle | all three | Arch on trim (m2) | No text clipped | Frame sides in portrait (camera) | none seen | By eye only. Script not run. |
| Facade board | lobby view | phone landscape | Ceiling on board (B1) | Name fully hidden | n/a | n/a | Fail |
| Arena screen | idle | all three | none seen on text | none seen | none seen | none seen | By eye only. Script not run. |
| Arena screen | sign-up, live, results, long names | all three | not audited | not audited | not audited | not audited | NOT VERIFIED |
| Scoreboard and ribbon mirrors | all | all three | not audited | not audited | not audited | not audited | NOT VERIFIED |

### Text census

| Surface and device | Words | Budget | Verdict |
| --- | --- | --- | --- |
| Facade board, all | 2 | 6 (banner) | pass |
| Arena screen idle, all | about 16 | 20 (panel) | pass |

### Code (Part 1)

- `src/shared/VenueText.luau` rewrites a label only when the whole text is a retired one. It maps the retired venue strings to the new words.
- `Venue.luau:1327-1328` and `TournamentRules.luau:551-552` use the same new words.
- `src/client/ScreenMirrors.luau` copies "TimerHeader" to the scoreboard and the ribbons through `MirrorPlan`. The longer words therefore show there too. No capture shows these mirrors.
- I found no layout spec for these world signs. The code review reports that `playertext_nomog` passes. I did not run it.

### Brief and criteria

| Item | Result |
| --- | --- |
| No player-facing string says "mog" | met in code and in the captures (spec result from the code review) |
| The game name shows as "Aura Arcade" | text met. The lobby view does not show it (B1). |
| No label, sign or button clips at 3 sizes | no clipping from this commit on the two captured signs. Mirrors and other states need Studio. B1 hides the facade name. |
| `Needs Human` card for the place rename | not checked. The pack holds no card id. |

### Outstanding items

All items use the pack `docs/cards/aura-arcade-name.md`.

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| B1: lobby ceiling hides the facade name | Older than this card | same | A lobby capture at player height, with no hidden parts, shows "AURA ARCADE" at 3 sizes. |
| M1 and m1: arena screen balance, placeholder column, text sizes | Older layout | same | Captures show equal margins and one size for each text type. |
| UI gate NOT VERIFIED: overlap audit, measured centres, contrast | No Studio in this run | same | `overlap-audit.luau` and `execute_luau` measurements pass. |
| Scoreboard and ribbon mirrors | No capture | same | Captures show "NEXT BATTLE" complete on each mirror. |
| Tournament states with long player names | No capture | same | Captures of sign-up, live and results show no clipped text. |
| Arena screen with no hidden trusses | The portrait shot needed hidden parts | same | A player-height capture shows the screen with no hidden parts. |
| m2, m3, m4 | Minor | same | Check them again in the sign follow-up. |

The lobby view also shows HUD items over world signs. One example is a cut "PRIZES" sign at the left edge. I did not score these items, because this card does not change the HUD.

**Screens not opened:** arena sign-up, live and results states, the scoreboard mirrors, the ribbons, and all 2D screens. The caller reports that no 2D screen text changed.

**Checked on:** Part 1 only, on the 7 captures. I did not run Studio, the tests or `scripts/ste-lint.py`, because this run has no shell.

**Lessons applied:** 2026-11-25 (check each shot), 2026-11-02 (sign plates, zone look, no overlap), 2026-11-04 (labels, one text size, pieces that meet, roof).
