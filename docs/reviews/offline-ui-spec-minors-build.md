# Build report: offline-ui, seven spec and text minors

The builder finished all seven cards. Each card has its own commit. No game code or Config changed. The builder did not use Studio.

## Result

| Card | Commit | What changed | Mutation proof |
| --- | --- | --- | --- |
| 1 `wheellayout.spec` | 43ebc1d | The spec cuts the Count label block out of `WheelMenu.luau` and forbids any `AutomaticSize` in it. | `AutomaticSize = Enum.AutomaticSize.X` added to the label: 1 check fails. |
| 2 `hudstepaside.spec` | 0ed5375 | The no-op DEVICES loop now passes a screen size in the state and proves the result does not change. Three new tests run `Modal` for real on a fake PlayerGui. The remaining Main greps survive a reformat. | 6 mutations in `Modal.luau` and `HudStepAside.luau`: all fail. |
| 3 `arcadelayout.spec` | aa41f7a | The spec pins SegW 24, SegH 30, PlateH 54, CellW 117, WordGap 6, WordW 18 and PurposeMin 0.40 to literals. | The six mutations from the review (SegW, PlateH, PurposeMin, CellW, WordGap, and SegH) all fail. |
| 4 `arcadescreens.spec` | d2c7db4 | The spec builds the deck meter with `ArcadeShell.powerMeter` on a fake panel and needs a visible `Word` label that reads POWER. | `power = ""`, the `powerMeter` call removed, the word argument removed, and the label text emptied: all fail. |
| 5 `gamekit.spec` | a0186c8 | A `sprites-exist` miss now prints the game, the sheet and the rect. A fixture test pins the message. | A bad rect in `Snake.luau` gives: `Snake: sheet "rsnake" has no rect "wallBlockMoxx"`. |
| 6 Mancala banner | fd7a880 | `tablelayout.spec` pins the banner size, centre, hidden-when-empty rule and overlap mark. It also checks the mockup row against the build. Row 55 of `docs/ui/ui-board-games-arcade-family.html` now reads 1008x720. | Width 0.5, height 0.5, `Visible = true`, mark removed, and row back to 1008x600: all fail. |
| 7 pack text | 8b1f432 | `docs/cards/ui-art-and-content.md` now says one row of six (no scroll) or two rows of three. Four places changed (lines 33, 63, 103 and 158). | Text change only. |

## Notes on each card

1. The block starts at `Name = "Count"` and ends at the close of the `UI.label` call. A second check finds the Size and Text lines in the block. A reformat cannot make the spec pass with an empty block.
2. `Modal` loads under Lune with a fake `Players`, a fake `Instance.new` for the `BindableEvent`, and a fake camera. Test 1: every HUD element hides under a panel and returns after it. Test 2: the phone touch controls switch off and on. A gui that Modal did not switch off stays off. Test 3: a second panel closes the first with no HUD flash. 

   `Main.client.luau` cannot run under Lune. Its checks stay as source pins. They now ignore spaces and comments. The runtime assert in Main stays the real guard.
3. The board games part of this card was already done in commit ce5463c (the `tablelayout.spec` literals). I checked that `Rim`, `Gap`, `TextGap` and `PhoneBottomBand` are literals there. Only the arcade numbers were open.
4. Client modules load under Lune when `Sfx` finds a real `SoundService` instance and `Instance.new` skips stub parents. This is a useful pattern for other client specs.
5. `audit` in `gamekit.spec.luau` now returns a second value, a table of sentences by item id. Other items can use it later.
6. The banner call site cannot run under Lune, so the spec reads its numbers from the source.

## Found, not fixed

| Item | Why not fixed |
| --- | --- |
| Row 54 of `docs/ui/ui-board-games-arcade-family.html` (1375x1032) says Mancala 1008x504. The build and the mockup size data say 1176x588. | The card named row 55 only. The PO owns the mockup. A Backlog card is needed. |

## Checks

`scripts/check.sh` ran in each commit hook. The last full run shows 0 failed checks in 171 spec files. One commit (fd7a880) waited for a formatting fix in `judgerubric.spec.luau`, which belongs to another agent.
