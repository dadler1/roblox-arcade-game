## UI review: Style (Customize) window, card style-menu-tabs (commit 2473a84)

**Verdict: NOT VERIFIED.** The Studio gate was not run. Reasons:
1. `.studio.lock` was held when I started (owner `arcade-floor`) and changed hands while I read code (owner `scoreboards-all`). This session has no shell, so I could not run `studio-lock.py acquire --wait`, and I did not take Studio without the lock (one Studio user at a time).
2. No contact sheet, no mockup-vs-build compare (there are no `docs/ui/style-menu-tabs-mockup-*.png` or `-built-*.png` files in the repo), no measurements this pass, no overlap audit.

Part 1 (code) was done. The card must not be ticked done until a Studio run verifies it.

Reviewed: the brief, `Menus.openCustomize` (src/client/Menus.luau:444-903) and `window` (:56), `StyleMenuLayout.luau`, `CategoryIcons.luau`, `style-menu-check.luau`. I did not read `CustomizeFilter.luau` line by line. The specs `stylemenulayout`, `customizefilter` and `categoryicons` exist but I did not run them.

| Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| Blocker (process) | gate | Studio gate not run (lock held by others), so there is no sheet and no overlap audit. | n/a | Visual gate step 4 | Re-run when the lock is free: `style-menu-check.luau` on 750x381, 401x778, 1375x1032. |
| Major | usability | On a phone held sideways the grid shows 182 px, about 1.15 tile rows, with 5 columns, so only one row of items is visible. The brief declares it, but a thumb-sized window that shows five items is cramped. Confirm on the sheet. | StyleMenuLayout.luau:83; Menus.luau:531-535 | U1, R4 | Consider smaller tiles or a shorter tile in compact. |
| Minor | style | The phone-landscape panel is 96% x 96%, while sibling windows (Shop, Emotes) are 92% x 88%. The brief declares and explains it. Check on the sheet that it still reads as the same family (R7). | Menus.luau:453-455 | R7 | Declared difference; verify visually. |
| Minor | usability | Gamepad focus: only tab -> first chip and chip -> tab are wired. There is no link from the chips to the grid tiles or from the grid back to the rail, so a gamepad walk-through is unverified. | Menus.luau:797-799 | U8 | Add `NextSelectionDown` from the chips to the first tile, or confirm Roblox's default selection handles it. |
| Minor | style | The empty-state buttons use `maxTextSize` 18, but the brief says only 26/18/16 and "Show all" is 124 px wide. Fits, but the empty block's `math.max(120, ...)` can exceed the 182 px grid window if a perk rack is above (44 px), which adds a scrollbar to an empty state. | Menus.luau:655, :810 | U7, R4 | Check the empty-with-rack state on the phone. |
| Minor | process | The brief's "Measured" table says portrait numbers were taken before the final cell-size change, and the landscape empty states were never clicked. These are exactly the states to re-measure. | docs/ui/style-menu-tabs.md:116, :124 | U7 | Include them in the Studio run. |
| Minor | style | `CategoryIcons` is a separate constructor from `DrawnIcons`, so `iconweight.spec` does not cover it. The icon fill ratios (paw, hat, backpack, footprints, smiley) are not held by a number check. | CategoryIcons.lua:30-80 | R3 | Confirm the `categoryicons.spec` asserts at least 60% fill and strokes of 0.09 or more. |

### What the code gets right (Part 1)
- Layout is by construction: `UIListLayout` rail, a wrapping chip list, a `UIGridLayout` grid with whole-pixel cell width.
- `placeGrid` follows the chips' real height, so a wrapped chip row pushes the grid down.
- The X is `UI.closeButton` (Menus.luau:94) and the window is replaced by the next one. R6 passes by code; confirm the X is not covered by the collection pill (the brief says pill to X is 8 px).
- Tokens only (no `Color3.fromRGB`). Chips use `Config.RarityColors`. Text sizes are 26, 18 and 16, and the minimum is `Config.UIKit.MinText`.
- Drawn icons, no emoji. Every dismissible surface has an X. Connections are disconnected in `panel.Destroying`, and no tweens are created, so reduced motion is moot.
- Item tiles are unchanged.
- The "46 to find" tile hides under any filter, as the brief says.

### Contact sheet
NOT CAPTURED. No device was captured, because the lock was not available.

### Mockup against build
NOT DONE. No mockup or build PNGs exist (`docs/ui/style-menu-tabs.html` exists only as HTML).

### Rubric (code-only, unmeasured)
| Line | Result | Note |
| --- | --- | --- |
| R1 | likely pass | The 5 tabs are the same size by construction (`buttonH`); chips are all 44 tall. Not measured. |
| R2 | likely pass | Every tab has a label and a count; the label sits in one box. Not measured. |
| R3 | NOT VERIFIED | `CategoryIcons` fill and stroke are not spec-held by the iconweight spec. |
| R4 | NOT VERIFIED | Centring is by layout (the brief claims 0.0 px off); the checker was not run. |
| R5 | pass in design | A window, not a banner. |
| R6 | pass (code) | Uses `UI.closeButton`. |
| R7 | NOT VERIFIED | Needs a side-by-side with the Shop and Emotes windows. |
| R8 | NOT VERIFIED | No compare done. |
| R9 | NOT VERIFIED | Brief numbers 1-7 not measured by me this pass. Only the author's measurements exist. |
| R10 | pass (brief) | 15-20 words, within the 20 budget. Cover-the-words test not done. |

U1-U12 / S1-S8 and the arcade-game section 7 score: not scored (need the contact sheet).

### Overlap audit
Not run (all states, all devices). `overlap-audit.luau` and `style-menu-check.luau` still to be run.

### Screens not opened
Everything: Style window on all three devices, its empty states, the Perks switch, and the regression screens (Shop, Emotes, HUD).

### Checked on
Part 1 only (code read, no Studio). Lessons applied: no overlap by construction, 44 px taps, 16 px text minimum.
