# UI wave 1 verification (wave `ui-review-wave1`)

Verifier `verifier-ui-wave1`, 2026-11-08, Sonnet. Requirements R-0034, R-0035, R-0036, R-0038 at HEAD `cbbe16a`. Measured output: `ui-review-wave1-verify/audit-output.md` (read its "Tool (honest)" section first: compact copy of the overlap kit, patched Studio sync); offline: `ui-review-wave1-verify/offline-check.txt`, `offline-specs.txt`; captures: `ui-review-wave1-verify/captures/`.

## Result

| Requirement | Result | Why |
| --- | --- | --- |
| R-0034 HUD steps aside | **verified** | 0 HUD pairs and counter, plus, doors hidden in every panel state on 4 devices, restored after close; Close X `unlabelled 0`, name in `UI.closeButton` |
| R-0035 sizes | **failed** | the seat-panel Leave at a Checkers station is 84x33 on 1032x1375; every other listed control passes |
| R-0036 overflows and layers | **failed** | the Quests done row still reads 1 overlap on all 4 devices (UI-26 not fixed); the rest passes |
| R-0038 tablet scale | **blocked** (stays `built`) | every measured criterion passes; criterion 1 names Daniel's eyes on the tablet contact sheet |

## Offline (no Studio)

| Command | Result |
| --- | --- |
| `scripts/check.sh --summary` | 111,666 checks, 0 failed, 133 spec files, all checks passed |
| `lune run tests/run` hudstepaside / menulayout / gamelayout / wheellayout / doorlayout / hudlayout / tournamentlayout | 79, 182, 14,134, 860, 903, 177, 609 checks, 0 failed each |

## One row per requirement and criterion

| Id | Criterion | Check run | Result | Evidence |
| --- | --- | --- | --- | --- |
| R-0034 | 1. No HUD counter, plus or door overlaps a panel or shows above its top edge (wheels list, spin, reveal, Shop, Snack Bar, Style, Emotes, How to play, Quests, Gift, Aura Battles menu, seat panel at Checkers) on 750x381, 401x778, 1375x1032, 1032x1375 | overlap audit per state, own gui and all guis; HUD element visibility before, during, after | pass: HUD pairs 0 in every state; counter, plus and every door button hidden under every panel (the seat panel hides the doors; counter and plus stay and clear it); idle numbers return after each close. Visual: R5 read by me on 14 captures and the numbers, not by a ui-reviewer subagent | audit-output.md, R-0034 table; captures 750x381-waiting-panel, 401x778-waiting-panel, 750x381-reveal, -quests-done-row, -gift |
| R-0034 | 2. Close X has an accessible name | `unlabelled` check on every panel; Grep `UI.closeButton` | pass: 0 unlabelled in 40+ states; `AccessibleName` attribute and `AccessibleLabel` child in `src/client/UI.luau:599-605`. The reviewer doubt: the label is white at 94 percent transparent on the red cap, 3 to 12 levels of 255; no text shows in the captures | audit-output.md |
| R-0035 | 1a. Prizes Back, 7 Snack Buy buttons, Mancala store pits, Checkers Leave 44 px or more on both axes on every device | audit tap check on Prizes (plugin copy of `Menus`, layout only), Snack Bar, Mancala, Checkers, 4 devices | pass for Back 96x44, Buy 163x48 / 102x48, stores 52x211 and pits min 44, game-shell Leave 120/112/120/90 x 44 | audit-output.md R-0035 table |
| R-0035 | 1b. same, Checkers Leave while seated at the station | audit with the waiting panel up | **fail**: `Seat/Waiting/Leave` 84x33 on 1032x1375 (112x44 scaled by the 0.75 stage); 750x381, 401x778, 1375x1032 read 0 | audit-output.md; finding F1 |
| R-0035 | 2. No text under 16 px in the Snack Bar; board hint contrast 4.5:1 | text-size and contrast checks | pass: 0 under 16 px on 4 devices; contrast 0 on the board games (the check skips a text whose backdrop is an image or gradient, so the hint is covered only where its backdrop resolves) | audit-output.md |
| R-0036 | 1a. Perk legend glyph and reveal "Pets 0/58" fit their labels | label vs `TextBounds`, audit overflow | pass: glyph 14x16 in 16x16; "Pets 0/58" 81 px in a 174 to 226 px `Count` (the model said 202, UI-12 measured 77: it is 174 at 750x381); longest lines 116 ("Emotes 12/40") and 150 ("Animations 12/40") in 174 | audit-output.md; capture 750x381-reveal |
| R-0036 | 1b. Quests done-row status fits and no two labels overlap | audit on Quests with one goal done, 4 devices | **fail**: 1 overlap on every device (48 px2 phone, 36 px2 tablet): the check badge over the star glyph; Done! and +3 are 12 px apart | audit-output.md; capture 750x381-quests-done-row; finding F2 |
| R-0036 | 2. Checkers bottom row inside the frame | 128 Hit/Ring rects against `Play`; clipped check | pass: 0 outside on 750x381, 401x778, 1375x1032, 1032x1375; clipped 0 | audit-output.md |
| R-0036 | 3. Board shell layers and Style tab icons declared; audit reads 0 undeclared pairs | audit on the Game gui and Style (customize) | pass: Checkers, Four in a Row, Mancala, Style 0 overlaps on 4 devices (with all guis the only pairs are the Tournament banner, see F3); `arcadelayout`/`gamelayout` specs pass | audit-output.md |
| R-0038 | 1. Tablet top doors and ticket pill visibly larger; Spin still the main action | sizes read from the engine, 1375x1032 and 1032x1375 | pass on numbers: readout 1.25, plus 1.25, doors 1.43, Goals/Gift 1.44, Spin 1.39 x 1.34 and 1.44 x 1.32 of Goals. **Daniel's eyes not done** | audit-output.md; captures 1375x1032-hud-tournament, 1032x1375-hud-tournament |
| R-0038 | 2. Door sizes declared; Close X 4 px inside the plate; banner top-anchored and compact (60 to 80 px) | `doorlayout` spec (reads `docs/ui/hud-doors.md`), X insets on the Wheels plate, banner with a tournament open, phone unchanged | pass: doc and Config agree (spec); X insets 4/4/4 (401x778: right 3 on a 344.5 px plate); docked card 272x78, 420x78, 401x78 on 750x381, 1375x1032, 1032x1375, under the doors at 401x778; pill 52; phone numbers unchanged | audit-output.md; capture 750x381-tournament-banner-card |
| R-0038 (e) | 52 px plate and 64 px pie: Wheels list, spin, reveal, Results, waiting panel, UIKitGallery on 750x381 | audit | pass: 0 overlaps, 0 clipped, 0 overflow in each; Results and waiting panel have no plate | audit-output.md; captures 750x381-wheel-spin, -reveal, -results-card, -uikit-gallery |

## Failures and findings (the PO makes the tickets)

| # | Requirement | What was seen | Evidence |
| --- | --- | --- | --- |
| F1 | R-0035 | Seated at a Checkers station on 1032x1375 the seat panel's Leave is 84x33 (the stage scale 0.75 is not compensated like `GameShell._leave`) | audit-output.md |
| F2 | R-0036 | Quests with a done goal: the check badge (22x22) overlaps the star glyph (36x36) in the row icon, 1 pair on all 4 devices. UI-26 as the review described it (Done! against +4) never overlapped; the builder changed those columns. Fix is to declare the badge `IntendedOverlap` or move it | captures 750x381-quests-done-row |
| F3 | R-0036 / R-0038 (new) | With a tournament sign-up open, the banner (docked or under the doors) lies over the board games: 5 to 14 audit pairs on 750x381, 401x778, 1375x1032; on 401x778 it covers the bottom of Leave and the player card, on 750x381 the top of the Mancala pits. Predates T5 in kind; T5 did not make it step aside | captures 401x778-mancala-banner-over-leave, 750x381-mancala-tournament-over-board |
| F4 | R-0035 (minor) | Mancala store count labels (62 to 73 px) are wider than the 44 to 52 px stores: audit CLIPPED 90.7 percent on `Pit7` and `Pit14`, all devices | audit-output.md |
| F5 | outside | Prizes "Animation" 15 px, footer note 10 px; Gift `Stamp7` 16 px2 at 401x778; QuestToast over the Goals sticker; UIKitGallery not stepped aside (dev only); Mancala shows no stones at 1032x1375 in one capture | audit-output.md |

## What stayed unverified, and why

- R-0038 criterion 1 (and the tablet look of the readout, plus and doors): Daniel's eyes on the tablet contact sheet (two tablet HUD captures attached).
- Visual gate: no ui-reviewer subagent and no mockup compare ran; I judged the captures myself (14 files). Panels on 401x778 and the tablets were audited by numbers, with captures only for the waiting panel, Mancala and the HUD.
- Rojo and `compare-hashes.py`: not run. Hashes of the 15 files the wave touched equal the repo after my in-place patch; the other scripts were not compared.
- Prizes was audited through a plugin copy of `Menus` (the real path needs a mouse click): layout valid, no step-aside.
- The Aura chip's step-aside (hidden in every state, no battle running); a real wheel spin (only `("wheelresult")`); a forced `MatchResult` under Aura Battles.
- The device simulator was reset to iPhone 17 Pro landscape, the temporary modules deleted (0 left), Rojo stopped (PIDs), the lock released after about 25 minutes in several stretches (OVERLONG; the PO may tell Daniel).

## Hand-off
- Done: offline checks green; Studio audits on 4 devices; evidence in `docs/reviews/ui-review-wave1-verify/`; ledger: R-0034 verified, R-0035 and R-0036 failed (notes), R-0038 blocked on Daniel's eyes.
- Unverified: R-0038 criterion 1 (Daniel's eyes); ui-reviewer contact sheets and mockup compare; real Prizes path, real spin, Aura chip under a panel.
- Files held: none, released
- Next session needs: F1 to F4 as tickets; re-verify R-0035 (waiting-panel Leave on 1032x1375) and R-0036 (Quests done row) after the fixes; Daniel looks at the tablet captures for R-0038.
- Outstanding items: "Waiting-panel Leave 44 px on the portrait tablet" (R-0035); "Quests done row: declare the check badge or move it" (R-0036); "Tournament banner steps aside or docks as a chip during board games" (new); "Mancala store count label fits its store"; "Daniel: look at the tablet HUD captures (R-0038)"; "Audit tool: HTTP allowlist for the report receiver, or ship the kit as a plugin" (optional)
