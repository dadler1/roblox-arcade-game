# Build report: readable-text (R-0079)

Owner: readable-text. Date: 2026-12-01. Evidence: `reports/2026-12-01-readable-text/` (`measure.txt` and nine captures).

## What changed
- `src/shared/ToastQueue.luau` (new, pure). It holds time, layout, width and the queue. Two toasts wait. The oldest drops. A duplicate drops. An urgent toast replaces the shown one.
- `src/client/Main.client.luau`: the toast is a CanvasGroup with radius 12 and a 2 px stroke. Text is 20 px or 16 px, never lower. The box is 40, 56, 72 or 80 tall by measured lines. Server notices queue. Panel feedback is urgent.
- `src/client/UI.luau`: `UI.label` default `MinTextSize = Config.UIKit.MinText` (16).
- `src/client/Menus.luau`: Pet Book name box uses `Config.PetBook.NamePad` (2).
- `src/shared/Config.luau`: `Config.Toast`, `Config.PetBook.NamePad`, `Config.UIKit.TouchJumpZone` and `TouchJumpGap`.
- `scripts/studio/measure-ui.luau`: rows for the toast, Pet Book cards, all pet names and the claw Skip against the jump zone.
- Specs: `toastqueue` (new), `uilabel` (new), `petbook` (new name-fit case).

## Criteria
| Crit | Result | Evidence |
| --- | --- | --- |
| 1 | pass at three sizes | measure.txt; petbook captures |
| 2 | pass (size 16, fits, queue shown in a trace) | measure.txt; toast captures; `toastqueue` spec |
| 3 | pass (spec). The overlap audit was not run | `uilabel` spec |
| 4 | pass; Skip stays left, gap 151, 60 and 325 px | measure.txt; claw-skip captures |

## What I saw
I opened each capture. Names sit centred on two lines with no cut. The rate row is inside the card. The toast icon, text block and box share one centre line (124.0). Skip is a labelled purple button with a drawn icon, far from the jump disc.

## Notes
- The 7 owned pets came from `grant` (long names: Gilded Claw Moose, Joystick Octopus, Pinball Hedgehog). The Catalog has 148 listed pets, not 147.
- A 111-character toast is 4 lines at 16 px on 401 wide (box 80, the cap). On 750x381 the toast box is 334 wide, narrower than 520, because `DoorLayout.noticeSpan` takes the band between the doors.
- Rojo was not running. I pushed the scripts into Studio through the receiver. I did not save or publish the place.
- Specs outside the pack list (`hudcentring`, `announce`) read the `toast` function text. The code keeps that shape. They pass unchanged.

## Unverified
- AC3b: `overlap-audit.luau` was not run on the HUD, Pet Book, wheel, Goals and Results; label clipping after the new 16 floor is not measured. Needs a follow-up pass.
- The reduced-motion instant swap and the urgent replace were not observed in Studio (logic is in the code and `ToastQueue` spec only).
- No `ui-reviewer` contact sheet and no mockup compare.
