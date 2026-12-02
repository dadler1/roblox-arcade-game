# Verifier report: audit-wave pass 2 (2026-12-02, owner verifier2, card 502)

Result: I did not run the Studio checks. Roblox Studio ran with no place open. The offline specs pass. No requirement changed status. Pass 1 report: `docs/reviews/audit-wave-verify.md`. I did not save or publish the place.

## Setup

- Offline specs at HEAD `0774234`, all 0 failed:
  - petbook 1911, petmilestones 209, settings 245, settingslayout 91, pity 464
  - profileschema 317, toast 47, ui 193, adapters 674, rehearsal 294, ledger 3318
- Studio: `list_roblox_studios` returned "Place is not open" at three checks across about 12 minutes, with the lock held during the checks. The PO asked Daniel to open "The Mog Arcade" and ruled: after the wait, report the Studio rows as blocked. No sync check and no playtest ran.

## Requirements

| Id | Criterion | Check run | Result | Evidence |
| --- | --- | --- | --- | --- |
| R-0084 | Header shows the next milestone and progress (fix 03f8f88, pill 176 px) | Pet Book at 750x381 and 1032x1375, 10 and 30 pets | blocked (no place open) | none |
| R-0084 | Milestones, rewards, saved flags | petbook, petmilestones, profileschema specs | pass (offline, as in pass 1) | this report |
| R-0083 | SETTINGS rows print (fix 30492f4), two `Menus` guis | `measure-ui.luau`, PlayerGui children list | blocked (no place open) | none |
| R-0083 | Criteria 1 to 3 offline | settings, settingslayout, profileschema specs | pass (offline) | this report |
| R-0048 | Fair-claws criteria 2, 18, 19, 20 and UI AC1 to AC27 | Studio checks of `docs/cards/fair-claws.md` | blocked (no place open) | none |
| R-0079 | Measure at 1375x1032 | `measure-ui.luau` | blocked (no place open); status stays verified from pass 1 | none |
| card 499 | Close X at 1.5 s, menus beat | `sound-check.luau` | blocked (no place open) | none |
| card 501 | Rehearsal budgets and contract rows (commit `0774234`) | adapters and rehearsal specs pass; Studio rehearsal | offline pass, Studio blocked | this report |

Ledger: notes added to R-0048, R-0079, R-0083 and R-0084. No status changed. R-0080, R-0081 and R-0082 stay blocked on Daniel (cards 481, 482, 484) and were not tested.

## Hand-off

- Done: offline specs at `0774234`, ledger notes, this report.
- Unverified: every Studio row above. The next verifier run closes them with the checks in the table.
- Files held: none, released after the commit.
- Next session needs: Studio with "The Mog Arcade" open, then the rows above. Read `docs/reviews/audit-wave-verify.md` for the method of pass 1.
- Outstanding items: "Verifier pass 3: audit-wave Studio rows" (all rows above), "Daniel: open The Mog Arcade in Studio before the verifier" (Needs Human).
