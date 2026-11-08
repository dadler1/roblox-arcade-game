# UI wave 1 verification: measured output (verifier-ui-wave1, 2026-11-08)

Studio: The Mog Arcade, the test data store, new-player profile, 2,000 to 13,000 tickets. Devices: iPhone 17 Pro landscape 750x381, portrait 401x778, iPad Pro M5 (13in) landscape 1375x1032, portrait 1032x1375. Offline: `offline-check.txt`, `offline-specs.txt`. Captures: `captures/`.

## Tool (honest)

Studio refused HTTP to localhost ("not in the Assistant HTTP allowlist", also for `push-scripts.py`), so `overlap-audit.luau` and the full `uicheck` were not installed. A compact copy of `tools/rbxtest/studio/overlap.luau` (`collect`, `find`: rules unchanged, plus a `gui` tag per rect) with the tap (44), unlabelled, text-size (15.5) and contrast (4.5, 3 for 24 px up) checks of `uicheck.luau` ran as a temporary `ReplicatedStorage.UIAuditLite` and a suite module `UIAuditSuite` (both deleted afterwards: 0 left). Not run: the palette, font and default-look checks of `uicheck`, `measure-ui.luau` as a file, the full `compare-hashes.py` (needs the Studio listing saved to a file). Each state was audited on the screen's own gui and with all guis (Roblox's TouchGui, ContextActionGui, Freecam and FirstHint switched off in the audit). `Hud` is the HUD gui; a "HUD pair" is an overlap where one side is in `Hud` and the other is not.

Sync: Studio held HEAD for `GameShell`, `Menus`, `Modal`, `UI`, `WheelMenu`, `HudStepAside` but the T5 files were stale (`AuraChip`, `Main`, `Tournament`, `UIArcade`, `CloseLayout`, `Config`, `DoorLayout`, `TournamentLayout`, `WheelLayout`). With Rojo not connected and HTTP refused, I patched those nine scripts in place with `execute_luau` (hunks of `git diff cae839a HEAD`) and compared hashes with the repo: 9 of 9 equal, byte length equal. Rojo started for the attempt was stopped (PIDs), the lock was released.

## R-0034 HUD steps aside (counter / plus / door buttons visible; HUD pairs)

| State | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| idle (baseline) | 1/1/5 | 1/1/7 | 1/1/7 | 1/1/7 |
| Shop, Style, Emotes, How to play, Wheels list, Snack Bar | 0/0/0, pairs 0 | 0/0/0, 0 | 0/0/0, 0 | 0/0/0, 0 |
| wheel spin and reveal | 0/0/0, 0 | 0/0/0, 0 | 0/0/0, 0 | 0/0/0, 0 |
| Quests, Gift, Aura Battles menu | 0/0/0, 0 | 0/0/0, 0 | 0/0/0, 0 | 0/0/0, 0 |
| seated at Checkers (waiting panel) | 1/1/0, 0 | 1/1/0, 0 | 1/1/0, 0 | 1/1/0, 0 |
| after every close | back to idle | back | back | back |

Results card: counter shown, plus and doors hidden, 0 HUD pairs (750x381). The Aura chip slot was hidden in every state (no battle running). Close X: `unlabelled 0` in every state; `UI.closeButton` sets the attribute `AccessibleName` = "Close" and a child `AccessibleLabel` (white, TextTransparency 0.94) on a 44x44 cap of (200,50,60): the label adds 3 to 12 levels of 255 on a thin glyph, and the 750x381 captures show a clean X.

## R-0035 sizes

| Control | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| Prizes Back | 96x44 | 96x44 | 96x44 | 96x44 |
| Snack Bar Buy x7 | 163x48 | 102x48 | 163x48 | 163x48 |
| Snack Bar text under 16 px | 0 | 0 | 0 | 0 |
| Mancala stores / pits (min) | store 52x211, pits min 52 | min 44 | min 115 | min 86 |
| Checkers Leave (game shell) | 120x44 | 112x44 | 120x44 | 90x44 |
| audit tap check on Prizes, Snack, Mancala, board games | 0 | 0 | 0 | 0 |
| **seated at Checkers: waiting-panel Leave** | 44+ (tap 0) | tap 0 | tap 0 | **84x33 (tap 1)** |
| contrast on the board games | 0 | 0 | 0 | 0 |

## R-0036 overflows, clip, layers

| Check | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| perk legend glyph label / text | 16x16 / 14x16 | 16x16 / 14x16 | 16x16 / 14x16 | 16x16 / 14x16 |
| reveal "Pets 0/58" text in `Count` label | 81 in 174 | 81 in 184 | 81 in 226 | 81 in 226 |
| longest lines "Emotes 12/40" / "Animations 12/40" | 116 / 150 in 174 | in 184 | in 226 | in 226 |
| Prizes, reveal overlaps / overflow | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| **Quests (one goal done): audit overlaps** | **1 (48 px2)** | **1 (48 px2)** | **1 (36 px2)** | **1 (36 px2)** |
| Checkers Hit and Ring rects outside Play (128 rects) | 0 | 0 | 0 | 0 |
| Checkers clipped | 0 | 0 | 0 | 0 |
| Checkers / Four in a Row / Mancala, Game gui alone: overlaps | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| Style (customize), overlaps | 0 (5 intended) | 0 (9) | 0 (9) | 0 (9) |

Quests pair, named: the "check" badge label (22x22, bg) on the Done row against the star glyph label (36x36) it sits on (rect overlap 10x10; ink overlap 48 px2). Nothing else on the row overlaps: Done! (60x22) and "+3 check" (64x30) are 12 px apart. So the builder's UI-26 change moved the wrong labels. Mancala: `Pit7` and `Pit14` (stores) each hold a count label 62 to 73 px wide inside a 44 to 52 px store; the audit reports CLIPPED 90.7 percent on both in every device (the board frame clips the label box, the digit shows).

## R-0038 tablet scale, plate, banner

| Element | phone 750x381 / 401x778 | tablet 1375x1032 / 1032x1375 | ratio |
| --- | --- | --- | --- |
| ticket readout | 136x44 | 170x55 | 1.25 x 1.25 |
| shop plus | 44x44 | 55x55 | 1.25 |
| top doors | 56x64 | 80x92 | 1.43 x 1.44 |
| Goals, Gift | 72x86 | 104x124 | 1.44 x 1.44 |
| Spin | 108x122 | 150x164 | 1.39 x 1.34 (1.44 x 1.32 of Goals) |

Phone layout is the pre-T5 numbers (readout, plus, doors all phone sizes). Close X on the Wheels plate (plate 52 px high): insets top / right / bottom 4 / 4 / 4 at 750x381, 4 / 3 / 4 at 401x778 (344.5 px plate), 4 / 4 / 4 on both tablets. Banner with `("tournament","open")`: card 272x78 at (210,12) at 750x381 (docked between the plus, ends x 202, and the first door, x 490: 8 px each side); 299x78 under the doors row at 401x778 (y 156); 420x78 at (477,12) at 1375x1032; 401x78 at (255,12) at 1032x1375; the signed-up pill is 52 high. Heading 132 px wide on the phone card; the Goals door and avatar are clear (0 HUD pairs).

Plate 52 px and pie 64: Wheels list, spin (two samples) and reveal on 750x381: overlaps 0, clipped 0, overflow 0; results card 0 / 0 / 0; waiting panel 0 / 0 / 0; UIKitGallery's own gui 0 overlaps (two arrow glyphs 10 and 13 px are a wheel-art pointer).

## Observations outside the four requirements

- **Tournament sign-up banner over games.** With a sign-up open, all-guis audits of the board games read 5 to 14 overlaps, all `TournamentBanner` against `GamePanel` (750x381, 401x778, 1375x1032); with the Tournament gui switched off every board game reads 0. On 401x778 the pill covers the bottom 5 px of Leave and the player card (`captures/401x778-mancala-banner-over-leave.jpg`); on 750x381 it covers 9 px of the Mancala pit tops (`captures/750x381-mancala-tournament-over-board.jpg`). 1032x1375 is clear.
- Prizes: "Animation" 15 px (two rows, every device), "Odds are rounded, so" 10 px at 401x778.
- Gift at 401x778: one 16 px2 overlap, `Stamp7` label on its inner label.
- QuestToast over the Goals door sticker (784 px2) for a few seconds after a quest completes (750x381).
- UIKitGallery (Studio-only dev screen) is not stepped aside by the HUD rules: 37 HUD pairs.
- Mancala at 1032x1375 shows no stones in the capture (`captures/1032x1375-mancala.jpg`); the other devices show them. Not investigated (fake `MatchState` view; may be timing).
