# Verifier report: audit-wave pass 2 (2026-12-02, owner verifier2, card 502)

Result: R-0083 and R-0084 pass all criteria. R-0079 now has its 1375x1032 row. The card 499 and card 501 rows pass. R-0048 fails: the 'This play' sticker shows '100%%' (verifier3, second Studio session). Nobody saved or published the place.

Pass 1 report: `docs/reviews/audit-wave-verify.md`. Evidence folder: `docs/reviews/audit-wave-verify-2/`.

## Setup

- Offline specs at HEAD `0774234`, all 0 failed:
  - petbook 1911, petmilestones 209, settings 245, settingslayout 91, pity 464
  - profileschema 317, toast 47, ui 193, adapters 674, rehearsal 294, ledger 3335
- First attempt (commit `2e3ad40`): Studio had no place open. The place then failed to load with error RCC-275. Daniel opened it again.
- Sync check (`scripts/rig/sync-check.luau`): 2 scripts differed, `client/Menus` and `shared/Config` (the card 496 fix). I pushed both from the receiver `/src` route. The re-check gave 0 differ, 323 scripts. Then Daniel connected Rojo. `src` had no uncommitted changes, so Studio stayed equal to HEAD.
- Five Studio stretches, each under 5 minutes with the lock. The simulator was reset at the end.

## Requirements

| Id | Criterion | Check run | Result | Evidence |
| --- | --- | --- | --- | --- |
| R-0084 | Header shows the next milestone and progress (fix 03f8f88) | Pet Book by a real tap, 10 and 30 pets, at 750x381 and 1032x1375, also 1375x1032 | pass: pill 176x44, chip and Close on screen, no overlap with the title tab, gaps 8 px | `studio-measure.txt`, `petbook-750x381-10pets.jpg`, `petbook-750x381-30pets.jpg`, `petbook-1032x1375-10pets.jpg`, `petbook-1032x1375-30pets.jpg` |
| R-0084 | Milestones, one-time claim; rewards through addTickets | specs (pass 1 and pass 2) | pass | this report |
| R-0083 | SETTINGS rows print (fix 30492f4) | `measure-ui.luau` at 750x381 after real taps on How to Play and Settings | pass: three SoundGroups, panel 690x284 centred (0, 0), 6 cards inside | `studio-measure.txt`, `settings-750x381.jpg` |
| R-0083 | Why two `Menus` guis | PlayerGui count with no script `require` | one gui. The second gui in pass 1 came from the verifier's own `require` of `Menus`, which makes a second module copy | `studio-measure.txt` |
| R-0083 | Calm motion, camera mode, rejoin | specs | pass | this report |
| R-0079 | Pet Book text at 1375x1032 | readable-text block of `measure-ui.luau` | pass: 10 cards fit, 148 names fit 2 lines in 97 px | `studio-measure.txt`, `petbook-1375x1032-10pets.jpg` |
| R-0048 | fair-claws 18: rule, points, pick and the 100% line before a play | odds list by a real tap at 750x381, 3,750 points, pick set | pass: meter card, luck line, 'This play: Arcade Dragon 100%.', rule card last with 1, 10, 60 and 4,000 | `fair-claws-studio.txt`, `odds-750x381-nextplay.jpg` |
| R-0048 | fair-claws 19: pick, change, clear in at most 2 taps on phone landscape | real taps at 750x381, server read after each | pass: 2 taps each, server target matches | `fair-claws-studio.txt`, `picker-750x381.jpg`, `picker-750x381-picked.jpg` |
| R-0048 | fair-claws 20: meter equals the server after a play and after a game | real Play tap that fills the meter; `snakepose` | after a play pass (0 / 4,000 equals the server, pick given). After a game not run: the Snake match ended at 4 s, under 15 s | `fair-claws-studio.txt`, `reveal-750x381-pick.jpg` |
| R-0048 | fair-claws 2 and AC1: luck line on cards on 3 devices | `menu wheels`, measure on 750x381, 401x778, 1032x1375, 1375x1032 | pass: 10,000 / 3,300 / 2,100, no text cut | `fair-claws-studio.txt`, `claws-*.jpg` |
| R-0048 | AC7: 'This play' on the card that fills the meter | 3,750 points, pick set, 750x381 | **fail**: the Super Epic sticker shows 'This play 100%%' (`WheelMenu.luau:1005` uses `ThisPlayShort` with no `:format`) | `claws-750x381-nextplay.jpg` |
| R-0048 | AC3, AC5, AC8, AC9, AC12 | measure and real taps | pass | `fair-claws-studio.txt` |
| R-0048 | AC13, AC14 | measure | fail by 4 px: landscape card 171x198 (spec 202); portrait block to first card gap 8 (spec 12). Tablet portrait shows the 280x44 capsule, not the 936x76 block | `fair-claws-studio.txt` |
| R-0048 | AC10 other states, AC16 to AC23, AC25 to AC27 | not run | not run: no mockup PNG for AC27, no time for motion, sound and contrast rows | none |
| card 499 | Close X at 1.5 s | client sound logger, Epic reveal | the reveal Close is disabled while the claw turns (by design). The close path leaves 0 motors at 0.3 s | `sound-check.txt` |
| card 499 | Menus beat | real taps: pet card two times, then X | pass: UiTap, UiBack, UiTap, Equip, UiBack, all in Sfx | `sound-check.txt` |
| card 501 | Rehearsal budgets and contract (`0774234`) | rehearsal stretch 1 to `world` | pass: world 27 of 27, 33 budgets in limits, contract matches | `rehearsal-stretch1.txt` |

Ledger: R-0083 and R-0084 set to `verified`. R-0079 got the new evidence. R-0080 and R-0048 got notes. No other status changed. R-0080, R-0081 and R-0082 still wait for Daniel (cards 481, 482, 484).

## Findings (not failures)

- A script `require` of `Menus` from `execute_luau` makes a second `Menus` gui and a copy with `State.loaded = false`. Pass 1 measured that copy. Future checks must open windows with real taps.
- The camera-mode options in Settings are 4 px apart (a segmented control). `measure-ui.luau` flags them as `GAP<8`.
- The HUD door tap plays BrickPop, not UiTap.

## Hand-off

- Done: R-0083 and R-0084 verified, R-0079 at 1375x1032, card 499 leftovers, card 501 rehearsal rows.
- Unverified: R-0048 fair-claws Studio checks. The check is in `docs/cards/fair-claws.md`, "Test plan", rows 2, 18, 19, 20 and UI AC1 to AC27.
- Files held: none, released after the commit.
- Next session needs: a fresh verifier for R-0048 with `ui-reviewer` Part 2 on 3 devices. Open windows with real taps, not with a `require`.
- Outstanding items: "Verifier: fair-claws Studio checks (R-0048)", "measure-ui: allow segmented controls in the GAP<8 rule".

## R-0048 Studio rows (owner verifier3, same day)

- Sync check at HEAD `ab984b5`: 0 differ (323 scripts). No push. Two lock stretches. Play stopped, simulator stopped, lock released at the end.
- R-0048 goes back to `ticketed`. Criterion 3 (the pick rule) fails on screen: AC7 shows '100%%' on the phone landscape sticker.
- Smaller findings: the landscape card is 198 px high (spec 202). The portrait gap above the first card is 8 px (spec 12). The tablet uses the capsule, not the AC14 block (PO ruling). The Season 1 card shows a luck line on portrait and tablet only.
- Not run: criterion 20 after a counted game (needs a match of 15 s or more), AC10 other states, AC16 to AC23, AC25 to AC27.
- Outstanding items: "Fix: fair-claws 'This play' sticker shows 100%%" (`docs/cards/fair-claws.md`, AC7, recheck at 750x381). "Verifier: fair-claws UI AC10, AC16 to AC27 and criterion 20 after a counted game" (`ui-reviewer` Part 2 on 3 devices). "PO: rule AC13, AC14 sizes and the tablet capsule".
