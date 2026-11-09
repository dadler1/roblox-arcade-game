# UI wave 1 follow-ups: measured output (verifier-ui-followups, 2026-11-08, HEAD 5be7768, code 785dd8d)

Studio: The Mog Arcade, test data store, new-player profile, 5,000 tickets. Devices: iPhone 17 Pro landscape 750x381, portrait 401x778, iPad Pro M5 (13in) landscape 1375x1032, portrait 1032x1375 (simulator reset afterwards). Offline: `offline-check.txt`, `offline-specs.txt`. Captures: `captures/`.

## Tool and sync (honest)

- **Sync.** Studio was stale for 6 of the 10 files hashed (GameShell, Mancala, Quests, Tournament, WaitingPanel, GameLayout: the whole of commit 785dd8d). Rojo was not running and Studio refuses HTTP to localhost ("not in the Assistant HTTP allowlist"), so I patched those six scripts in place with `execute_luau` (the hunks of `git diff cbbe16a HEAD -- src`) and compared the Studio hash with the repo hash (same function as `studio-hashes.luau`, LF-normalised): 6 of 6 equal (length and hash), Config, Main, TournamentLayout, TournamentChipRules already equal. `git diff cbbe16a HEAD -- src` is exactly those six files, so nothing else changed since the first verifier run.
- **Audit kit.** `overlap-audit.luau` and `uicheck` could not be installed (HTTP). A compact module `ReplicatedStorage.VAudit` (about 10 KB, written for this run, deleted afterwards: 0 left) re-implements the rules of `tools/rbxtest/studio/overlap.luau` (`collect`, `find`: painting elements, ancestors, IntendedOverlap and IntendedScope, clipped, offscreen, text overflow; tolerance 1 px, 16 px2) plus tap (under 44 px on a visible button), text size (under 15.5 px) and contrast (WCAG ratio, 4.5, 3 from 24 px; skipped when the nearest backdrop is an image or a gradient, so a sibling image such as a store's `Hole` is not seen). Not run: the palette, font and default-look checks, `measure-ui.luau`, the full `compare-hashes.py`. Roblox's TouchGui, ContextActionGui, Freecam and FirstHint are left out of the audit.
- **Board games.** Studio gives one player, so Checkers, Four in a Row and Mancala were started with a harness (like `docs/reviews/arcade-refresh-verify/tools/verify-harness.luau`): the real `Server/Games/<Game>` module plus a stand-in partner, firing the real MatchStart and MatchState at the real client screens. The seat panel and Snake use the real station (`("seat", ...)`).
- **Quests.** The Goals door needs a real click and the Studio MCP mouse tool reported success but did not move the cursor (`GetMouseLocation` unchanged). The panel was opened with a clone of the real `Client/Quests` module with one function appended (`__open`: sets the panel gui and door stub, subscribes to QuestState, calls the module's own `openPanel`); the layout is the file's own code. The HUD step-aside (Modal.watch) is not wired for the clone, so only the panel's own gui is judged (all-guis shows HUD and banner over it, a clone artefact, and R-0034 is already verified).
- **Tournament.** `("tournament","open")` sign-up stayed open for every run (the baseline banner step shows it before and after the games). In the board games it is either docked as the chip in the slot or hidden: both satisfy the criterion; the chip was seen docked on 1032x1375 (`TournamentChip` 117x24 inside `TournamentChipSlot` 117x24 at 779,1005).

## F1 seated at a Checkers station: waiting-panel `Seat/Waiting/Leave` (R-0035)

| 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- |
| 112x44 | 112x44 | 112x44 | **84x44** (was 84x33) |

tap<44 reads 0 on all four with the panel up; overlaps 0, text under 15.5 px 0, contrast 0. Capture `captures/1032x1375-waiting-panel-leave.jpg`.

## F2 Quests with one goal done (`Snake: 10 fruit` Done; R-0036)

Audit on the Quests panel gui (clone of the real module): 750x381, 401x778, 1375x1032, 1032x1375: overlaps 0, clipped 0, offscreen 0, overflow 0, intended 1 (the check badge declares `IntendedOverlap`; 4 marked elements in the panel), tap 0, text under 15.5 px 0. Was 1 overlap on every device. Capture `captures/750x381-quests-done-row.jpg` (badge on the star tile corner reads as a normal done tick; the toast and banner over it are the HUD not stepping aside for the clone).

## F3 tournament sign-up open, board games (R-0036 criterion 4): Tournament pairs, all guis

| Game | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| Checkers: all-guis overlaps (Tournament) | 0 (0) | 0 (0) | 0 (0) | 0 (0) |
| Four in a Row | 0 (0) | 0 (0) | 0 (0) | 0 (0) |
| Mancala | 0 (0) | 0 (0) | 0 (0) | 0 (0) |
| own Game gui overlaps (all three) | 0 | 0 | 0 | 0 |
| chip slot (x,y wxh, screen px) Checkers / FourInRow / Mancala | 586,118 156x33 / 586,118 156x33 / 610,118 132x33 | 237,738 156x33 / 237,710 156x33 / 237,652 156x33 | 1039,930 156x33 (all three) | 779,1005 117x24 (all three) |
| Leave (x,y wxh) | 622,66 120x44 | 281,69 / 96 / 154 x 112x44 | 1075,121 120x44 | 806,392 90x44 |
| tap<44 / text<15.5 in all guis | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |

Slot against the Play field: 750x381 Checkers Play 221,66 307x307 (slot right of it, under Leave); 401x778 slot at the bottom of the column (y 652 to 771, viewport 778); 1032x1375 Checkers Play 245,447 540x540 and the chip row at y 1005, below the hint line, right of Hint. Docked chip on 1032x1375 (Checkers, FourInRow, Mancala): `TournamentChip 779,1005 117x24` with `Line 785,1005 105x24`; captures `captures/1032x1375-checkers-chip.jpg`, `-fourinrow-chip.jpg`, `-mancala-chip.jpg` (the contact sheet of the three; no image library on the machine to stitch them).

Outside games (unchanged): banner with sign-up open, no game: 272x78 (750x381), 299x78 (401x778), 420x78 (1375x1032), 401x78 (1032x1375), same sizes as the first run; the signed-up pill is 52 high; 0 pairs on all four devices. Arcade (Snake with sign-up open): chip docked in the arcade slot 117x33 at 558,68 (750x381), 156x33 at 184,73 (401x778), 1143,68 (1375x1032), 816,73 (1032x1375); Tournament pairs 0 on all four.

## F4 Mancala store count labels (R-0035/R-0036 criterion 5)

Clipped check (all guis and the Game gui alone, with and without the tournament): none on `Pit7` or `Pit14` on all four devices (was 90.7 percent on both). Stores `Pit7`/`Pit14` 52x211, 44x179, 115x466, 86x350; pits tap 0; the count label is as wide as its store (Pit14 label 52x25, text 13x25 on 750x381); text under 15.5 px: 0 on all four. Capture `captures/750x381-mancala-store-counts.jpg` (digit at the top of each store). Contrast check lists `Game:Pit14/TextLabel 2.45` on every device: the label's nearest painted ancestor is the board, the real backdrop is the sibling `Hole` image, which the kit cannot read (the colour code was not part of the fix); the capture shows a legible blue digit.

## Regression sweep

| Check | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| Prizes `Back` (real `Menus.openPrizes`, own gui) | 96x44, 3 buttons, 0 under 44 | not re-run | not re-run | not re-run |
| Snack Bar Buy x7 min size | tap 0 | 102x48 | 163x48 | 163x48 |
| Snack Bar text under 15.5 px; tap<44 | 0; 0 | 0; 0 | 0; 0 | 0; 0 |
| Checkers Leave in the game shell | 120x44 | 112x44 | 120x44 | 90x44 |
| Mancala stores / pits | tap 0 | 44x179 stores, tap 0 | 115x466, tap 0 | 86x350, tap 0 |
| Checkers Tile Hit and Ring rects inside Play (128) | 0 outside (Play 221,66 307x307) | 0 (8,205 385x385) | 0 (327,187 720x720) | 0 (245,447 540x540) |
| Checkers / FourInRow / Mancala own gui: overlaps, clipped | 0, 0 | 0, 0 | 0, 0 | 0, 0 |
| Style (customize) own gui overlaps (intended) | 0 (5) | 0 (9) | 0 (9) | 0 (9) |
| Wheels list own gui overlaps | 0 | 0 | 0 | 0 |
| contrast in all guis on the board games | 1 (Pit14 label, see F4) | 1 | 1 | 1 |

Prizes `Back` on the other three devices: not re-run. `Menus.luau`, `WheelMenu.luau`, `WheelLayout` and `Config.MenuLayout.BackWidth`/`UIKit.MinTap` are not in `git diff cbbe16a HEAD -- src` and the first run read 96x44 on all four, so the value is unchanged by construction; the `menulayout` and `wheellayout` specs pass. The perk legend glyph and the reveal "Pets 0/58" (R-0036 criterion 1, first two parts) were not re-measured for the same reason (their files are unchanged since the run that passed them: glyph 14x16 in 16x16, 81 px in 174 to 226 px).

## Observations outside the requirements (the PO decides)

- **Results card (Seat gui) after an arcade game, with a sign-up open.** 750x381: the banner lies over the card (12 audit pairs, the Tournament gui against `Seat:Stage/Results`, 14,144 px2 the largest); 401x778: 5 pairs. Tablets: 0. The Results card is not a board game; nothing in this ticket changed it.
- **Results card on 1032x1375.** `Results/Again` 150x36 and `Results/Leave` 105x36 (tap under 44) and `Results/Game` text 43x16 in a 402x13 label (the 0.75 stage scale, the same class as F1). Not in the R-0035 control list.
- **Chip size on the portrait tablet:** 117x24 on the glass (stage 0.75); the text under-15.5 check reads 0 with the chip showing.
- **Harness artefact:** after a harness match the Game gui stays on the client, so all-guis audits of menus opened afterwards read the leftover Game gui as overlaps (750x381 first run steps 10 to 12 only; the menus' own-gui lines are clean). Menus were audited before any harness match on the other devices.
- Arcade Snake: `Tiles/Alt` clipped by design (decor), contrast `ArcadeStage/TextShadow` 1.13 (a shadow label).

## Raw per-state lines (condensed)

All lines have the form `overlaps N (tournament N), clipped, offscreen, overflow, intended, tap<44, text<15.5, contrast`. Every board-game and menu state above reads `0` for the first five and tap and text, as tabulated; the only non-zero entries are the ones named in the observations and `Game:Pit14/TextLabel` contrast.
