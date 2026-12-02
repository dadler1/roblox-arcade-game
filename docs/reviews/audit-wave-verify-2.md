# Verifier report: audit-wave pass 2 (2026-12-02, owner verifier2, card 502)

Result: R-0083 and R-0084 pass all criteria. R-0079 now has its 1375x1032 row. The card 499 and card 501 rows pass. I did not run R-0048 and did not save or publish the place.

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
| R-0048 | Fair-claws criteria 2, 18, 19, 20 and UI AC1 to AC27 | not run | not run (session token limit) | none |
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
