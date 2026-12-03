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

## Pass 2 (after 3939f10, 2026-12-02)

Result: R-0048 stays `ticketed`. The four pass 1 failures (AC10, AC21, AC23, AC26) now pass, and AC27 passes. Three items need a PO ruling before `verified`. Studio was equal to HEAD 3939f10 (0 differ, 323 scripts). Raw data: `docs/reviews/fair-claws-verify/pass2-studio.txt`.

| Criterion | Check | Result | Evidence |
|---|---|---|---|
| AC10 and AC21 full-meter line | 4,000 points, no pick, 4 devices | pass: 401x778 line 189x34 on two lines, fits. Tablets 740x34, fits. The capsule has no line | `pass2-studio.txt`, `pass2-401x778-full.jpg` |
| AC21 numbers | 4,000 / 4,000 and 123,456 tickets, 4 devices | pass for '4,000 / 4,000'. The stub shows '123K' (PO ruling open) | `pass2-studio.txt` |
| AC23 toast | owned pet tapped in the picker at 750x381, then the X | pass: 'Pick another pet.' 318x40 over the open picker, still on screen 1.2 s after the X | `pass2-studio.txt`, `pass2-picker-750x381-after-toast.jpg` |
| AC26 drawn paw | text search and disc read, 4 devices | pass: 0 emoji labels, the disc holds a drawn `Icon` | `pass2-studio.txt`, `pass2-401x778-full.jpg` |
| AC27 mockup compare | 3 mockup PNGs against the build | pass: same structure, 5 differences, each accepted or out of scope (D1 to D5) | `pass2-studio.txt`, `pass2-1375x1032-full.jpg` |
| AC20 overlap audit | kit installed in Edit before Play, audit on 4 devices | **PO ruling**: no overlap in a fair-claws part. 12 overlaps on 3 devices, all the Season 1 chip veil of R-0056 (f73d79b), with no `IntendedOverlap` | `pass2-studio.txt` |
| AC7, AC13, AC14 re-check | 750x381, 401x778, 1032x1375, 1375x1032 | pass: 'This play/100%', cards 171x202, blocks 361x68 and 936x76 with 12 px gaps | `pass2-studio.txt` |

Offline: `lune run tests/run pity` 476 checks, `lune run tests/run drawnicons` 215 checks, 0 failed.

### What stops `verified`
1. AC20: the Season 1 veil overlap is outside this card. The PO must rule it out of scope, or a ticket must add `IntendedOverlap` to the veil.
2. AC10 loading or temporary: finding 4 of pass 1 is still open. The client does not read `temporary`, so no 'Meter paused.' shows.
3. Two PO rulings from pass 1 stay open. One is the stub '123K' (AC21). The other is the capsule bar when the player owns all pets (AC10).

### Minor findings
- The owned pet's tile stays in the open picker after the grant. The server refuses it and the toast explains it.
- The toast covers part of the picker's top row for about 3 s (builder note).

### Hand-off (pass 2)
- Done: verifier pass 2 on R-0048 after 3939f10. AC10 and AC21 line, AC23, AC26, AC27 and the AC7, AC13, AC14 re-check pass. R-0048 stays `ticketed`.
- Unverified: AC10 loading or temporary state, AC18 in the engine.
- Files held: none, released.
- Next session needs: PO rulings on AC20 scope, the '123K' stub and the all-owned capsule bar. A fix for the temporary profile meter, then one short verifier pass.
- Outstanding items: "Fair claws: meter paused for a temporary profile", "Season 1 veil: add IntendedOverlap (R-0056)", and PO rulings on AC20, AC21 stub and the all-owned capsule. Pack `docs/cards/fair-claws.md`.

## Pass 3 (after 432c27e, 2026-12-02)

Result: R-0048 is `verified`. AC10 and AC20 pass on 750x381, 401x778, 1032x1375 and 1375x1032. Studio was equal to HEAD 432c27e (0 differ, 323 scripts). The verifier did not push, save or publish. Raw data: `docs/reviews/fair-claws-verify/pass3-studio.txt`.

| Criterion | Check | Result | Evidence |
|---|---|---|---|
| AC10 temporary profile | `PityPaused` set on the server, Prize Claws open, 4 devices | pass: 'Meter paused.' fits on all 4 devices. The bar is grey with no number. Pick is disabled | `pass3-studio.txt`, `pass3-750x381-paused.jpg` |
| AC10 real flag | code read, L2 scenario, engine profile read | pass: `WheelService.markPaused` sets the attribute from `DataService.isTemporary`. The client reads the replicated attribute. A saved profile gets no attribute | `pass3-studio.txt` |
| AC20 overlap audit | kit installed in Edit before Play, audit on `Menus`, 4 devices | pass: 0 overlaps, 0 clipped, 0 off-screen, 0 text overflow. The Season 1 veil has an `IntendedOverlap` reason (24 marked) | `pass3-studio.txt` |

Offline: `lune run tests/run pity` 486 checks, 0 failed. The pity scenario makes a real temporary profile and checks the attribute.

Method note: Studio cannot make the data store fail. Thus the verifier set `PityPaused` from the Server datamodel, as the pass 3 Hand-off says. The scenario and the code read prove the server path.

### Minor findings
- The style check reports `ClawArt/PieTap` as an unlabelled button (MAJOR), 1 to 4 times for each device. It is not part of fair claws.
- In the paused state the Play buttons stay enabled. The server refuses a pity point on a temporary profile (builder note).

### Hand-off (pass 3)
- Done: verifier pass 3 on R-0048 after 432c27e. AC10 temporary state and AC20 pass. R-0048 is `verified`.
- Unverified: AC18 was not toggled in the engine. Pass 1 passed it by code read.
- Files held: none, released.
- Next session needs: nothing for R-0048.
- Outstanding items: "Claw art: label the PieTap button". Pack `docs/cards/fair-claws.md`.
