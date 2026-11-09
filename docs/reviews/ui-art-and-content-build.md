# Build note: ui-art-and-content (T6, R-0039)

Builder `ui-art-and-content`, 2026-11-08. Pack `docs/cards/ui-art-and-content.md` (with its "Design update of 2026-11-08"), mockup `docs/ui/ui-art-and-content.html`, judge v2 log `docs/reviews/ui-art-and-content-judge-v2.md`. Code commit `c1dc4d7`. No Studio use; every check below is Lune (L0/L1) or source search. The Studio rows (measure-ui, overlap audit, contact sheets, compare images) are the verifier's.

## What was built

| Part | Where |
| --- | --- |
| Pure numbers: whole-row viewport (`rows`, `viewport`), settle targets (`snap`, `snapToStarts`), the How to Play window (`howToPlay`: mode, window cap, columns, tile, plate, viewport, More button) | `src/shared/ListSnap.luau` (new, in the pack's list) |
| `Config.HowToPlayUI` (gap 8, pad 8, tile 76/84/112, plate 56/52, sprite 44/40, 16 px, window caps) and `Config.UIKit.ListSnap` (settle 0.12 s, idle 0.15 s, Snack step 72) | `src/shared/Config.luau` |
| Settle on release: waits until the list is still and no finger or mouse button is down, then glides to the target | `src/client/ListSettle.luau` (**new, not in the pack's list**: Menus and Mog both need it) |
| Per guide `art` (sheet and sprite from the pack's list), `icon` (drawn fallback) and `players` | `src/client/HowToPlay.luau` |
| How to Play tiles: the cabinet's sprite on a dark plate (`GameArt.sprite`; `DrawnIcons` if the sheet is missing), name wraps to 2 lines, "2 players"; art left of the words on short and wide, over the words on narrow; grid in a whole-row viewport; "More games" / "Back to top" 44 px button when rows are hidden; wide screens get 4 columns and no button | `Menus.openHowToPlay`, `howToPlayTile` |
| Snack Bar: window shrinks to its rows when all fit, viewport is n x 72 - 8 (`ListSnap.viewport`), release settles on a row top | `Menus.openSnackBar` |
| Shop: footer "Spend tickets on prize wheels. You can earn everything by playing." (11 words, 16 px), Buy buttons are chunky primary (coral), 72 px rows with a 56 px art plate, the pack with most tickets per Robux carries "Best value" and a gold edge; purchase, restricted and unavailable code untouched | `Menus.openShop` |
| Style chips: `StyleMenuLayout.chipLayout` gives ONE row of six when six 84 px chips fit the column, else TWO balanced rows of three; a grid, never a scrolling row; "Legendary" reads "Legend" in a cell under 100 px; the drawn bolt on Perks only in a cell of 84 or more | `StyleMenuLayout`, `Menus.openCustomize` |
| Wheel list: pie 96 px on the phone held sideways with no chip row (odds behind `Odds`, shown before a spin); every list pie gets the reveal finish: tier-colour rim over the ink band, gold hub, gloss sheen (code shapes); the wide list's 240 px pie is the full reveal wheel (pegs, dividers, a featured prize on each wide arc); cabinet edge 3 px in blue, purple, gold | `WheelLayout` (`Sizes.short.pie`, `Finish`, `fullWheel`, `chipsShown`), `WheelMenu.listWheel`, `spinWheel` (new `rim` argument) |
| Aura Battles: switches in two columns on a short screen, one column elsewhere; release settles on a row start; wording untouched | `Mog.buildMenu`, `settingRow` |

## Criteria covered by my own checks

| Criterion | Check | Result |
| --- | --- | --- |
| 1 art on every tile | `howtoplay` spec: ten guides, each `art` is the pack's sprite, sheet uploaded, sprite exists, all different; fallback icon is a `DrawnIcons` kind; Menus draws the art, fallback, players line | pass |
| 2 wheel list finish | `wheellayout` spec: pie 96 / 92 / 240, no chip rects on short, name and cost centred beside the pie, buttons 8 px under it; `listWheel` has hub, sheen, full wheel from 100 px; overlap audit on 4 devices x views still 0 | pass |
| 3 whole rows | `listsnap` spec: viewport = n x 72 - 8 for 91 heights, one more row never fits; snap lands on a row top or the end for 81 offsets | pass |
| 4 Aura two columns | `listsnap` spec (source): `twoColumns` on `gui.AbsoluteSize.Y < CompactHeight`, half-width cells; Studio measure is the verifier's | pass (source) |
| 5 Style chips | `stylemenulayout` spec: one row when six fit, else two of three, cells at least 60 px, fill the column, grid under the chips tiles a tile row on every device | pass |
| 6 Shop footer and coral | `shop` spec: footer under 12 words, 16 px, `role = "primary"`, no Secondary Buy, purchase call and refusal messages unchanged | pass |
| 7 Prizes unchanged | `Menus.openPrizes` is not in the diff | pass |
| 8 overlap, text, taps | model checks only (tile, plate, More button, chips, cabinets); the instance audit on four devices is the verifier's | unverified |

Whole suite at the commit hook: `scripts/check.sh` passed (115555 checks, 0 failed before the last specs; the hook ran it again).

## Mutation checks (one per fix, on the working copy, restored after; 18 of 18 killed)

Script `scratchpad/mutate.py` (not committed): apply, run the named spec, restore. Every one went FAIL:
art key removed · art sprite wrong · tile name wrap off · viewport without the gap · snap offset · More button off · Snack Bar bypasses `viewport` · Aura one column · pie 92 on short · chips back on short · sheen removed · wide list not the full wheel · chips one scrolling row · chips wrap again · "Legendary" never shortened · footer over 12 words · Buy button secondary. (The first run let "tile name wrap off" survive; the spec now reads the name label, and that mutation is killed.)

## Deviations from the mockup and the pack (the verifier and PO should look)

1. **Style chips on the phone held sideways are one row of six, not two rows of three.** Daniel's rule is "no sideways scrolling, two balanced rows of three". On 750x381 the column is about 564 px, six 84 px chips fit in one row without scrolling, and two rows would leave the grid 130 px tall (under one 158 px tile row; the old spec asserts a whole tile row). Portrait and any narrower column get the two rows of three. Say so if Daniel wants two rows everywhere.
2. **Odds chips on the narrow and wide cabinets are as built** (prize discs with pips and percent), not the mockup's tier-coloured text bars with the rarity word. The pie and the finish changed; the chip row did not (it carries the prizes). The judged chip complaints (H4, H9 on the landscape frame) are gone with the chips on short.
3. **The wheels window keeps its own plate** (`UI.cabinetPanel`, T4's deviation 1). Not moved to `UI.window` here.
4. **Aura Battles** wording and the mockup's "Show aura" / On-Off words are not built (the brief says do not touch the wording). Only two columns on short and the settle.
5. **Aura Battles settle is on the nearest row start**, because its rows differ in height (switch 56, section 28, row 48, hints, players). The viewport cannot be n x step for such a list, so a bottom row can still be cut by the viewport edge while scrolled; the Snack Bar and How to Play (equal rows) are exact. The pack's "Aura row step 72" applies to the challenge rows only.
6. **How to Play window** caps: 520 short, 520 x 720 narrow, 694 wide (mockup 686: four 161 px tiles need the 8 px more for an 80 px words column), and the window shrinks to its rows when they all fit.
7. The Shop's "Best value" is chosen by tickets per Robux from `GetShop`, not by product key. The art is the drawn ticket (one, two) on a dark plate; the mockup draws coins.
8. Wheel-list "Need 400" can't-afford state is the existing goal bar ("N more"), unchanged.

## Not verified here (Studio)

Everything on screen: the measured centres, the overlap audit on instances for the five changed screens x four devices, tile text fits in 80 px on a 160 px tile (`Mountain Racers` on two lines), the hub and sheen over the pie (the sheen ellipse is inside the disc by arithmetic, not by eye), the 240 px full wheel in the list (about 100 instances per wheel), chips fit at 68 px cells, the Aura two-column labels at 16 px on 750x381, settle behaviour under a real finger (the held-pointer counter uses `UserInputService`), compare images and contact sheets.

## Outstanding items (names for Backlog cards)

1. Odds chips as tier-coloured word bars (the mockup) on the narrow and wide wheel cabinets, if Daniel wants the rarity word on them.
2. Wheels list and reveal on `UI.window` (T4's open item, still open).
3. Aura Battles mockup copy: "Show aura", On/Off words, sub-lines (needs Daniel's copy approval).
4. Aura Battles list exact whole-row snap (needs uniform rows or a computed viewport).
5. UI-15: Prizes tiles ("Pet", "Hat", "Emote") art once the catalog items are final.
6. Tablet windows float in a big empty floor (judge v2 question 3: a UIScale near 1.4 on big screens).
7. Studio verification of T6 (measure-ui on the five screens x four devices, ui-reviewer contact sheets, compare images).
