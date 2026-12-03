# R-0048 fair claws: verifier pass after card 503

Verifier4, 2026-12-02, after commit a92f75f. Result: R-0048 stays `ticketed`. The three pass 2 failures (AC7, AC13, AC14) now pass. Four new failures and one blocked check stop `verified`.

Studio was equal to HEAD a92f75f (`rig/sync-check.luau`: 0 differ, 323 scripts). No script push. Not saved, not published. Raw data: `docs/reviews/fair-claws-verify/studio.txt`.

## Results
| Criterion | Check | Result | Evidence |
|---|---|---|---|
| AC7 sticker | 3,760 points, pick set, 750x381 | pass: Super Epic sticker 'This play/100%', gold tag, other cards 'About ...' | `studio.txt`, `claws-750x381-nextplay.jpg` |
| AC13 landscape cards | measure at 750x381 | pass: 4 cards 171x202, row 215 | `studio.txt` |
| AC14 block and gap | measure at 401x778, 1032x1375, 1375x1032 | pass: 361x68 and 936x76, 12 px under the block, 12 px between tablet cards | `studio.txt`, `claws-1032x1375-nextplay.jpg` |
| fair-claws 20 after a counted game | Snack Drop game of 59.5 s | pass: server 10 points, client '10 / 4,000' | `studio.txt` |
| fair-claws 18 re-check | real tap on Odds at 1375x1032 | pass: meter card, luck line, 100% line, 4 rule rows | `studio.txt` |
| fair-claws 19 re-check | real taps at 750x381 | pass: pick in 2 taps | `studio.txt` |
| AC1 re-check | luck line on 4 devices | pass: all fit | `studio.txt` |
| AC10 states | no pick, picking, filling, next play, full, all owned, loading, error on 3 devices | **fail**: portrait "Full with no pick" line cut to 'Meter full. Pick a...'. Loading or temporary not reachable (see findings). Other states pass | `studio.txt`, `claws-401x778-full-nopick.jpg` |
| AC16 pressed and loading | real press, code | pass: UIScale 0.94 in 0.08 s, tile busy dim 0.5, Pick disabled with no view | `studio.txt` |
| AC17 sounds | code | pass: `BrickPop`, `Point`, `Denied` only | `src/client/WheelMenu.luau` |
| AC18 reduced motion | code only | pass in code (fill tween, pop, bump check `UI.reducedMotion()`); not toggled in the engine | `studio.txt` |
| AC19 idle | 2 s sample of every visible object | pass: only the existing prize-chip shimmer moves | `studio.txt` |
| AC20 overlap audit | `overlap-audit.luau` | not run: its kit install needs HTTP in the playtest | none |
| AC21 text fit | 4,000 / 4,000, 123,456 tickets | **fail**: the portrait "Full" line is cut (same as AC10). The stub shows '123K' (compact form, PO ruling) | `studio.txt`, `claws-401x778-full-nopick.jpg` |
| AC22 words | count at 750x381 | pass (reported): 25 words on the landscape claw list; brief limit 20, over by the mandated luck copy (Conflicts) | `studio.txt` |
| AC23 refusal | owned pet tapped in the picker | **fail**: tile bump and old pick pass. No toast 'Pick another pet.' was seen, in the picker or 1.5 s after the X | `studio.txt` |
| AC25 contrast | luminance ratio | pass: 12.43 to 17.58 on meter text and tags | `studio.txt` |
| AC26 drawn icons | read the disc | **fail**: the empty disc and picker tiles show the emoji '🐾' (`Icons.luau:74` paw is a glyph) | `studio.txt` |
| AC27 mockup compare | needs `docs/ui/fair-claws-mockup-<device>.png` | blocked: no mockup PNG exists (only `docs/ui/fair-claws.html`) | none |

Offline: `lune run tests/run pity` 468 checks, 0 failed. `lune run tests/run wheellayout` 3404 checks, 0 failed.

## Findings
1. AC10 and AC21: on phone portrait the "Full with no pick" line 'Meter full. Pick a Legendary pet.' does not fit 189 px (`TextFits` false).
2. AC23: the server sends `Notice` 'Pick another pet.'. `Main.client` holds a toast while a window is open. The player saw no toast after the X.
3. AC26: `Icons.paw` is a text glyph. The brief names `paw` as a drawn icon.
4. Loading or temporary: `DataService.luau:177` sends `pity` for a temporary profile, and no client file reads `temporary`. The meter shows normal, not 'Meter paused.'.
5. All owned on phone landscape: the capsule keeps the bar and '4,000 / 4,000'. The States table says "no bar". The code does this on purpose (`track.Visible = not allFound or capsule`). The PO must rule.
6. The stub shows '123K' for 123,456 tickets. The PO must rule if a compact form meets AC21.

## Hand-off
- Done: verifier pass on R-0048 after a92f75f. AC7, AC13, AC14, criterion 20 (counted game), 18, 19 and AC1 pass. R-0048 stays `ticketed`.
- Unverified: AC20 (the overlap audit needs HTTP in a playtest). AC27 needs mockup PNGs. AC18 in the engine and the loading or temporary state are not run.
- Files held: none, released.
- Next session needs: this report and `docs/reviews/fair-claws-verify/studio.txt`. A fix card for findings 1 to 4, then a verifier pass on AC10, AC21, AC23, AC26.
- Outstanding items: "Fair claws: portrait full-meter line cut" (AC10, AC21), "Fair claws: refused-pick toast not shown" (AC23), "Fair claws: drawn paw icon" (AC26), "Fair claws: meter paused for a temporary profile", "Fair claws: render mockup PNGs for AC27", "Fair claws: run overlap audit (AC20)", and PO rulings on findings 5 and 6. Pack `docs/cards/fair-claws.md`.
