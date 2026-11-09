# UI wave 1 follow-ups: re-verification (wave `ui-wave1-followups`)

Verifier `verifier-ui-followups`, 2026-11-08, Sonnet. Requirements R-0035 and R-0036 at HEAD `5be7768` (fix commit `785dd8d`). Measured output: `ui-wave1-followups-verify/audit-output.md` (read its "Tool and sync" section first: Studio was stale for the six files of 785dd8d, patched in place and hash-checked; compact audit kit; board games started through a harness; Quests opened through a clone of the real module); offline: `ui-wave1-followups-verify/offline-check.txt`, `offline-specs.txt`; captures: `ui-wave1-followups-verify/captures/`. R-0034 (verified) and R-0038 (waits for Daniel's eyes) were not touched.

## Result

| Requirement | Result | Why |
| --- | --- | --- |
| R-0035 sizes | **verified** | F1 fixed: the seat-panel Leave is 112x44, 112x44, 112x44 and 84x44 (was 84x33) on 750x381, 401x778, 1375x1032, 1032x1375; every other listed control still passes |
| R-0036 overflows, layers, banner, store labels | **verified** | F2: Quests done row 0 overlaps on 4 devices; F3: 0 Tournament pairs on Checkers, Four in a Row and Mancala x 4 devices with a sign-up open; F4: 0 clipped on `Pit7` and `Pit14` x 4; regression criteria still pass |

## Offline (no Studio)

| Command | Result |
| --- | --- |
| `scripts/check.sh --summary` | 113,617 checks, 0 failed, 133 spec files, all checks passed |
| `lune run tests/run` gamelayout / quests / tournamentchip / tournamentlayout / menulayout / wheellayout | 16,048 / 1,217 / 32 / 609 / 182 / 860 checks, 0 failed each |

## One row per requirement and criterion

| Id | Criterion | Check run | Result | Evidence |
| --- | --- | --- | --- | --- |
| R-0035 | 1. Prizes Back, 7 Snack Buy buttons, Mancala store pits, Checkers Leave 44 px or more on both axes on every device (includes F1: Leave while seated) | tap check (under 44) per state, all guis and own gui, 4 devices | pass: waiting-panel Leave 112x44 / 112x44 / 112x44 / **84x44** (F1 fixed); game-shell Leave 120x44, 112x44, 120x44, 90x44; Snack Buy min 102x48 (401x778), 163x48 (tablets), tap 0 at 750x381; Mancala stores 52x211, 44x179, 115x466, 86x350, tap 0; Prizes Back 96x44 measured at 750x381 only this run (other devices carried from the first run: `Menus`, `WheelMenu` unchanged in `git diff cbbe16a HEAD -- src`) | audit-output.md (F1, regression table); captures/1032x1375-waiting-panel-leave.jpg |
| R-0035 | 2. No text under 16 px in the Snack Bar; board-game hint contrast 4.5:1 | text-size and contrast checks | pass: Snack Bar text under 15.5 px 0 on 4 devices; contrast 0 on the board games except the Mancala `Pit14` count label (2.45 against the board; its true backdrop is a sibling image the kit cannot read, the capture shows a legible digit; not the hint and not changed by the fix) | audit-output.md |
| R-0036 | 1. Perk legend glyph, reveal "Pets 0/58" and the Quests done-row status fit their labels and no two labels overlap (includes F2) | Quests panel with one goal done, audit, 4 devices | pass for the done row: 0 overlaps, 0 overflow, 0 clipped on all four (was 1 on all four), the badge declares `IntendedOverlap`; legend glyph and "Pets 0/58" not re-measured (their files are unchanged since the passing run: 14x16 in 16x16 and 81 px in 174 to 226 px) | audit-output.md (F2); captures/750x381-quests-done-row.jpg |
| R-0036 | 2. Checkers bottom row inside the frame | 128 Tile Hit and Ring rects against `Play`, clipped check | pass: 0 outside on 750x381, 401x778, 1375x1032, 1032x1375; clipped 0 | audit-output.md |
| R-0036 | 3. Board shell layers and Style tab icons declared: 0 undeclared overlaps | own-gui audit on Checkers, Four in a Row, Mancala, Style | pass: 0 overlaps on 4 devices (Style intended 5 / 9 / 9 / 9); gamelayout spec passes | audit-output.md |
| R-0036 | 4. With a tournament sign-up open the banner does not cover a board game's board, Leave or player card (F3) | all-guis overlap audit, `("tournament","open")`, Checkers, Four in a Row, Mancala x 4 devices; tournamentchip, tournamentlayout, gamelayout specs | pass: 0 Tournament pairs in all 12 states, own gui 0; chip docked in `TournamentChipSlot` (117x24 on the glass at 1032x1375, 156x33 at 1375x1032 and 750x381, 132x33 on Mancala 750x381); banner outside games unchanged (272x78, 299x78, 420x78, 401x78); arcade (Snake) still docks its chip in its own slot, 0 pairs | audit-output.md (F3); captures/1032x1375-checkers-chip.jpg, -fourinrow-chip.jpg, -mancala-chip.jpg |
| R-0036 | 5. Mancala store count labels fit: clipped 0 on `Pit7` and `Pit14` (F4) | clipped check on Mancala x 4 devices; gamelayout spec | pass: none clipped on all four (was 90.7 percent), text under 15.5 px 0 | audit-output.md (F4); captures/750x381-mancala-store-counts.jpg |

## Failures and findings (the PO makes the tickets)

None for R-0035 or R-0036. New observations, outside these criteria:

| # | Requirement | What was seen | Evidence |
| --- | --- | --- | --- |
| F6 | outside (R-0036 family) | An arcade Results card is covered by the tournament banner while a sign-up is open: 12 audit pairs at 750x381, 5 at 401x778 (tablets 0) | audit-output.md, Observations |
| F7 | outside (R-0035 family) | Results card on 1032x1375 (stage scale 0.75): `Again` 150x36 and `Leave` 105x36 under 44 px, `Game` text 43x16 in a 13 px label | audit-output.md, Observations |
| F8 | tool | The Studio MCP mouse tool reports success but does not move the cursor, so the Goals door could not be clicked; Quests was audited through a clone of the real module | audit-output.md, Tool |

## What stayed unverified, and why

- Quests ran on a clone of the real module, panel gui only: the real Goals door click and the HUD step-aside around the panel were not exercised (R-0034 already verified the step-aside).
- Prizes `Back` on 401x778, 1375x1032, 1032x1375, the perk legend glyph and the reveal "Pets 0/58" were not re-run; their code is unchanged since the passing run (`git diff cbbe16a HEAD -- src` lists only the six files of 785dd8d).
- No `ui-reviewer` subagent and no mockup compare ran; I read the six captures myself (waiting panel Leave, the three board games with the chip on 1032x1375, Mancala store counts, the Quests row). Contrast on the board hint is covered only where its backdrop resolves.
- Rojo and `compare-hashes.py` were not run (HTTP refused): 10 relevant files hash-compared, 6 patched in place.
- Studio: the simulator was reset (`StopSimulationAsync`), the temporary `VAudit` module and the `VQuests` clone are gone (0 left; the clone lived only in the playtest copy), the lock was released after each of five stretches (the first ran about 25 minutes: OVERLONG).

## Hand-off
- Done: offline checks green (113,617 checks, 6 filtered specs); Studio audits on 4 devices; evidence in `docs/reviews/ui-wave1-followups-verify/`; ledger: R-0035 and R-0036 verified.
- Unverified: Quests through the real Goals door; Prizes Back and the legend/reveal on three devices (unchanged code); ui-reviewer contact sheet and mockup compare.
- Files held: none, released
- Next session needs: R-0038 still waits for Daniel's eyes on the tablet contact sheet (`docs/reviews/ui-review-wave1-verify/captures/`); F6 and F7 as tickets if the PO wants them.
- Outstanding items: "Tournament banner over the arcade Results card" (F6); "Results card tap size and label on the portrait tablet" (F7); "Studio MCP mouse input does not move the cursor" (F8, tool); "Daniel: look at the tablet HUD captures (R-0038)" (open from the first run); "Board games: tournament chip row at the bottom of the portrait column, revisit in the arcade-family restyle" (from the build note, now seen working: 117x24 on 1032x1375)
