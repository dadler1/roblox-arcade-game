# Build note: ui-hud-tablet-scale (T5; R-0038; UI-05, 06, 07, 08)

Owner id `ui-hud-tablet-scale`. Pack: `docs/cards/ui-hud-tablet-scale.md`. Fix lane, Risk normal.

## Finding that changes the ticket
The review's UI-05 says the doors keep their phone size on tablets. The code says otherwise: `Config.Doors.Tablet` already exists and `DoorLayout.spec` picks it for any screen that is not short and at least `Config.Hud.NarrowWidth` wide (top 80x92, Goals and Gift 104x124, Spin 150x164; 1.43, 1.44 and 1.39 times the phone). The review took its numbers "from the phone probe". So the doors were not the gap; **the ticket readout (136x44) and the shop "+" (44x44) had no tablet size at all**. If Studio still shows phone-size doors on a tablet device, that is a different bug (the Hud `AbsoluteSize` the layout receives); the verifier's `measure-ui.luau` run decides. New specs pin the class for 1375x974, 1375x1032, 1032x1317, 1032x1375 and 1920x1080 (tablet) and the phone sizes.

## Arithmetic (criterion 1 and 2)
| Element | Phone | Tablet | Ratio |
| --- | --- | --- | --- |
| Top doors | 56x64 | 80x92 | 1.43 x 1.44 |
| Goals and Gift | 72x86 | 104x124 | 1.44 x 1.44 |
| Spin | 108x122 | 150x164 | 1.39 x 1.34 |
| Readout (new) | 136x44 | 170x55 | 1.25 x 1.25 |
| "+" (new) | 44x44 | 55x55 | 1.25 |

Proposal confirmed: at least 1.25 on everything (`Config.Doors.TabletOverPhone`, asserted each way). Spin stays the main door: at least 1.3 times the Goals and Gift column both ways (`Config.Doors.SpinOverBig`; tablet 1.44 by 1.32). UI-06: declared, not equalised; `docs/ui/hud-doors.md` "Declared sizes" holds the table and `doorlayout.spec` reads that doc and fails if it drifts from `Config`.

## What changed
- `Config`: `UIKit.Stubs.hudTablet` (170x55, font and icon 32), `Doors.TabletReadoutScale` 1.25, `TabletPlusSize` 55x55, `TabletPlusText` 42, `ChipGap` 8, `SpinOverBig` 1.3, `TabletOverPhone` 1.25.
- `DoorLayout.readout(size)`: the readout, the "+" and the aura +N slot per class; the top-row wrap bounds (`LeftBound`, `ReadoutBottom`) now follow the readout's right edge and bottom (`max` with the old Config numbers, so phones compute exactly what they did).
- `CloseLayout.plateHeight()`: X plus the inset above and below (52 px), so the X is 4 px from the plate's top, right and bottom.
- `TournamentLayout`: `strip(view)`, `top`, `reserve`; the card is 60 to 80 px (78 with the no-aura-taken note); on a wide or landscape screen it docks at the top edge (y 12) in the free strip between the readout's "+" and the first door (phone landscape: x 210 to 482, 272 px; Join 64 px wide there so the text keeps 132 px); on a phone held upright (no strip) it stays under the doors' row as before. `Tournament.luau` uses it (anchor, reserve for toasts, the doors listener).
- Specs: `doorlayout`, `hudlayout`, `tournamentlayout` extended (see below).

## Wiring (second commit, after the PO allowed Main.client, UIArcade)
- `Main.client.luau`: `buildReadout(DoorLayout.readout(hud.AbsoluteSize))` makes the readout, the boost tag and the "+" at the class's size; `refreshReadout` rebuilds on an `AbsoluteSize` change (and when a results card closes or a new match clears it), keeping the count, the counter and boost visibility and the "+" visibility. The step-aside set is untouched: `counter`, `plus`, `doors`, `chip` appliers still hide the rebuilt elements.
- `AuraChip.luau` (not in the PO's two files; needed, else the +N slot at y 64 would sit 3 px inside the 55 px tablet readout): the slot's resting position is `DoorLayout.readout(hud.AbsoluteSize).chipPos`; the phone value is the old `Config.Aura.Chip.Pos`.
- `UIArcade.cabinetPanel`: plate 52 px (`Config.UIKit.PlateHeight`), the X at the closeButton default (4 px top and right, 4 px bottom); the plate's other children moved 2 px down to stay centred. `WheelLayout.PlateH` 52 and a 4 px X inset in its layout; phone-landscape pie 68 to 64 so the cabinets keep their 8 px gaps in the 4 px smaller body.
- Screens touched: Wheels (list, spin, reveal), Results card, Waiting panel, UIKitGallery.

## Offline checks run
`scripts/check.sh` (type, lint, format, full suite 111,6xx checks) green; touched specs: hudlayout, doorlayout, tournamentlayout, wheellayout, menulayout, hudstepaside, auralayout, siblingparity.
Unverified (Studio, the verifier's): measure-ui door and pill sizes on 1375x1032 and 1032x1375; the banner on 750x381 with a tournament open (avatar, aura tag, Goals clear); Close X offset on the Wheels panel; contact sheet.
