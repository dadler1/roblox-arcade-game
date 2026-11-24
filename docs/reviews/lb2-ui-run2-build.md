# LB2: UI fixes from studio run 2 (build report)

Owner id: `lb2-ui-run2`. Source: `docs/reviews/studio-run-2-2026-11-23.md`, sections "UI audit 750x381" and "Findings and new cards". Launch scope row LB2.

Result: all five fixes are in code. Each fix has a spec or spec rows that fail without the fix. No Studio check ran. Studio did not run because the task forbids it.

## Commits

| Fix | Commit | Files |
| --- | --- | --- |
| 2. `Leave` word in the waiting panel | `882f88b` | `GameLayout.luau`, `WaitingPanel.luau`, `gamelayout.spec.luau` |
| 3. Wheels menu: goal label and `Spin` word | `ff77cf1` | `WheelLayout.luau`, `WheelMenu.luau`, `wheellayout.spec.luau` |
| 4. `EarnedTodayBar` label | `de0fa01` | `Config.luau`, `PoolLayout.luau`, `Progress.luau`, `poollayout.spec.luau` |
| 5. AURA word 13 px to 16 px | `9e0c091` | `Config.luau`, `auralayout.spec.luau` |
| 1. Arcade pads and the thumbstick | `dea8d71`, `702bc6d` | `Config.luau`, `ArcadeLayout.luau`, `arcadethumb.spec.luau` (new), `arcadelayout.spec.luau` |

The task named `GameShell.luau` for the `Leave` fix. The waiting panel lives in `src/client/WaitingPanel.luau`, so that file changed.

## What each fix does

1. **Pads and thumbstick (V7, card 6af5dc0e).**
   - `Config.ArcadeHud.Thumb` holds the audit numbers: 29 px from the left, 19 px from the bottom, 74 px, 9 px margin.
   - The size doubles on a screen whose shorter side is 700 px or more.
   - `ArcadeLayout.thumbstick` and `ArcadeLayout.keepOut` give the rectangles.
   - A pad in the keep-out rises until it rests on the keep-out.
   - If the raised pad hits the field or another element (the tablet deck row), the pad moves right instead.
   - The partner pad takes the same top edge.
   - Pad sizes stay at 44 px or more. The grid stays at 3 px.
2. **`Leave`.** The code caps the word at 24 px (`GameLayout.C.Waiting.leaveText`) and turns wrapping off. A TextScaled word grew to 32 px in the 44 px button. The audit reads a line over 30 px as a wrap (`scripts/studio/measure-ui.luau`).
3. **Wheels row.** The `More` label had an automatic width. The slot squeezed it to 71 px for 75 px of text. It now has a fixed box from `WheelLayout.goalLabel` (0.55 em a letter, text size 20 down to 16). `WheelLayout.Sizes.spinText` caps `Spin` at 24 px (28 px on a tablet).
4. **`EarnedTodayBar`.** The track now carries the words "Today 45/90" (`PoolLayout.barLabel`). The label is a child of the track, so the audit finds text on the button. The track grows from 16 px to 24 px (tablet 20 px to 28 px). The text is 16 px (tablet 18 px). The bar box and the aura slot stay where they were.
5. **AURA.** `Config.Aura.Tag.Word.Text` is 16. The plain plate row (sparkle, 5 digits, word) is about 127 px of 136 px.

## Checks that ran

| Fix | Check | Result |
| --- | --- | --- |
| 1 | `lune run tests/run arcadethumb` (423 checks: 8 games x 4 safe areas, overlap, 44 px, grid, field, strips, Leave hit, level pair) | pass |
| 1 | The bare thumbstick on `SnackDrop` and `RunEscape` at 750x381, before the move | 2590 px2 and 814 px2: the same numbers as the audit |
| 2, 3, 4, 5 | `gamelayout`, `wheellayout`, `poollayout`, `auralayout` | pass |
| all | `lune run tests/run` (full suite, run by the commit hook on every commit) | pass |

I ran two of the new specs against the old code. The `Leave` spec failed with 5 checks. The thumbstick spec failed with 18 checks. The wheels, bar and aura specs call functions or values that did not exist before, so they cannot pass on the old code.

## Not verified (wave LS5 must check in Studio)

All engine checks stay open. Read these numbers at 750x381 first, then 401x778 and 1375x1032. Use the audit coordinates (the ones that gave 2590 and 814 px2).

| Item | Expected number |
| --- | --- |
| Engine thumbstick | 750x381: 74x74 at (29,230). 1375x1032: 148x148 at (58,788). 401x778 and 1032x1375: unmeasured, the rule assumes 74 px and 148 px |
| `PadL` at 750x381 | (27,136) 111x84 in Snack Drop, Run and Escape, Fizz Float, Mountain Racers. Overlap with the thumbstick: 0 px2 |
| `PadR` at 750x381 | (612,136) 111x84 in the same games except Snack Drop (no right pad) |
| `PadL` at 1375x1032 | Snack Drop (27,694). Run and Escape (216,838). Fizz Float and Mountain Racers (216,862) and (216,856). Overlap 0 px2 |
| `Leave` in the waiting panel | TextBounds.Y of 24 or less, one line, no WRAPPED line |
| Wheels `Spin` | TextBounds.Y of 24 or less, no WRAPPED line |
| Wheels `More` label | text 75x20 or less inside a box that is at least as wide. No TEXT-OVERFLOW |
| `Hud/EarnedTodayBar` | a visible child `Label` with the text "Today 0/90" (or the real count). No `unlabelled` MAJOR. The label is 16 px in a 24 px track |
| AURA word | `TextSize` 16. No new overlap on the plain plate |

## Hand-off

- Done: five commits (`882f88b`, `ff77cf1`, `de0fa01`, `9e0c091`, `dea8d71` and `702bc6d`). All five fixes are in code with specs.
- Unverified: every engine check in the table above. Studio wave LS5 closes it.
- Files held: none, released.
- Next session needs: this report, `tests/specs/arcadethumb.spec.luau` and `scripts/studio/hud-check.luau`.
- Outstanding items (not written to Trello):
  - The thumbstick size on 401x778 and 1032x1375 is a guess (same rule as the two measured sizes). Measure it in LS5 and fix `Config.ArcadeHud.Thumb` if it differs.
  - The bottom-left stat strip and its decal still lie under the thumbstick. The task covered pads and their words only.
  - The right pad and the engine jump button were not measured. The right pad stays where it was, except that it now follows the left pad's top edge.
  - Other `chunkyButton` words that scale to 32 px can show the same false WRAPPED line in `measure-ui.luau`. The rule is "a short word with bounds over 30 px".
  - The UIKitGallery overlap (87 overlaps with a banner open, dev only) was not part of LB2.

## Verdict

Ready to approve after wave LS5. The three things Daniel most needs to know:

1. The left pad now sits 21 px higher on a phone held sideways. The pad pair stays level.
2. The earned-today bar now says "Today 45/90". The track is 8 px taller.
3. No Studio check ran. Daniel must not treat these fixes as verified.
