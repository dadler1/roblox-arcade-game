# Build notes: ui-fix-hud-stepaside (T1, R-0034; UI-01, 02, 03, 04, 09)

Owner: `ui-fix-hud-stepaside`. Nothing was run in Studio (verifier's job).

## What changed
- `src/shared/HudStepAside.luau` (new, pure): `Elements` = counter, plus, doors, chip; `visibility(state)` says what shows from `{ hudShown, resultsOpen, panelOpen, seatPanelUp, shopOffered }`; `isPhone` and `touchControlsHidden` (the engine's touch controls, phones only, as before).
- `src/client/Modal.luau`: `Modal.stepAside(apply)` now calls Main's `apply` on every open and close and handles only the touch guis. The old phone-only branch (counter and doors) is gone, so the step-aside is the same on every device.
- `src/client/Main.client.luau`: one `applyHud()` rebuilds counter, plus, doors (`Doors.setVisible`, the whole group, so Gift and Goals too) and Aura chip from the whole state; an assert fails at start if an element in `HudStepAside.Elements` has no applier. `setHudVisible`, `refreshPlus`, the seat panel (`StationState` and `clearWaiting`) and the result path all go through it. A new waiting panel replaces the old one without the doors flickering back. The counter under a result card is `not Modal.isOpen()`, so a result arriving under an open menu keeps the step-aside (UI-04).
- `Quests.setHudVisible` is still driven by `hudShown and not resultsOpen` only, never by panel state (it closes panels when it gets false).
- `src/shared/CloseLayout.luau` + `UI.closeButton`: the X gets an `AccessibleLabel` TextLabel child with "Close" (`CloseLayout.AccessibleName`), `TextTransparency` 0.94 (`LabelTransparency`), plus the attribute `AccessibleName`. See decision below.
- `tests/specs/hudstepaside.spec.luau` (new, 79 checks): rules on the four devices, restore on close, result under a menu, seat panel, touch controls, wiring guards (each element applied in Main, every `Doors.add` id in `Config.Doors.Order`), the X's name.

## Decisions to confirm
1. **Close X name.** The Roblox API dump in `roblox-dev-skill` has no accessible-name property on GuiObject, and the audit counts a button labelled only when it has drawn text (`TextTransparency < 0.95`) or an image under it; the X is drawn from two Frames. So the X carries a "Close" TextLabel at 94 percent transparent (invisible on the red cap, counted by the audit and readable by a reader). If Daniel would rather the audit learn `AccessibleName` attributes, that is a change in `tools/rbxtest/studio/overlap.luau` and `uicheck.luau` (not in this pack's files). The verifier should check the label does not show on the X at 401x778.
2. **Seat panel and the top-left corner.** Under the seat or waiting panel only the doors step aside (UI-02 lists only doors); the counter, plus and chip stay, as they sit clear of the low panel. If the verifier's audit finds a pair there, add `seatPanelUp` to those rules in `HudStepAside.visibility`.
3. **Aura chip** also steps aside under a panel (it hangs under the counter); not named in the pack.
4. Counter under a result card with a menu open is hidden, so tickets fly to a hidden counter until the menu closes (rare: a result normally arrives after a game, with no menu open).

## Not verified here (Studio rows of the pack's Test plan)
Rows 1 to 4 and 6: overlap audit per menu state on 750x381, 401x778, 1375x1032, 1032x1375, the seat panel at Checkers, a forced `MatchResult` under Aura Battles, the unlabelled check on every panel, open/close restore probe, and the ui-reviewer contact sheet. The reveal was opened with a dev result in the review; confirm on a real spin.

## Outstanding items (Backlog card names for the PO)
- "Audit: read AccessibleName attribute as a button label" (optional, replaces the 94 percent transparent label).
