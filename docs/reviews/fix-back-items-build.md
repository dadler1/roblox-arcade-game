# Build report: back items fit (card 6aeacd1a)

Owner: `fix-back-items` · Date: 2026-11-23 · Requirements: none cited in the brief (launch scope, `docs/product/launch-scope.md`)

## Result

`WearScale.fit` now scales a back item down when its longest side is above `Config.Wear.BackMaxLongest`. The spec proves that every back item from 0.2 to 4.5 studs ends under the 1.49 limit. `PaddleWings`, `CrystalWings` and `RainbowWings` are in the spec as numbers. Studio did not run. Only a Studio run can show the real result.

## What changed

| File | Change |
|---|---|
| `src/shared/Config.luau` | `Config.Wear` gets `BackMaxLongest = 2.25`, `BackFitMin = 0.5`, `BackSaneLongest = 8`. |
| `src/shared/WearScale.luau` | `fit("Back")`: above 8 studs the fit is 1. Above 2.25 studs the fit is `max(2.25 / longest, 0.5)`. Below that the old rule stays. Hats do not change. |
| `tests/specs/wearscale.spec.luau` | New checks. The old check "big back item is left alone" for a 2.63 stud item is now a shrink case. |
| `scripts/studio/hat-audit.luau` | The audit waits two `Heartbeat` steps before it measures. An item over the limit now prints 3 decimals and its furthest part. |

`CosmeticService` and `NpcRig` are not changed. They call `WearScale.factor`, and the signature is the same.

## The numbers

- Audit limit: `BackLongest * BackFitMax / DefaultTorsoHeight` = 1.4875 torso heights.
- Shrink target: 2.25 studs = 1.406 torso heights. The margin is 5.5 percent. The audit measures a box in the torso axes. A rotated part can make that box bigger than the size that `CosmeticAssets.size` reads.
- `PaddleWings` 1.66 (2.66 studs) becomes about 1.41. `CrystalWings` 1.52 becomes about 1.41. `RainbowWings` 1.49 becomes about 1.41 (it was at the limit within rounding).
- Items between 1.7 and 2.25 studs keep fit 1. Items below 1.7 studs keep the old boost. Items between 2.25 and 2.38 studs shrink by up to 5.5 percent. They fit before, but the margin needs this.

## JoystickJetpack 39.93

The cause is not proven. The cause is not in `WearScale`. 39.93 torso heights is about 64 studs. The other 37 items measure normally with the same function. The function in `hat-audit.luau` (`backRatio`) reads `d.CFrame` of every part right after `AddAccessory`. I see two likely causes:

1. The audit measures too early. A part that a legacy `Weld` joins stays at its stored position until the next physics step. The distance to the rig gives about 64 studs. The fix is in the audit: it now waits two `Heartbeat` steps.
2. A real asset fault in the `JoystickJetpack` model. A stray or invisible part sits far from the `Handle`, or a mesh has a huge scale. Only Studio can fix this. The audit now prints the furthest part with its size, class and transparency. The next run will name it.

`WearScale` does not shrink an item whose longest side is above 8 studs. Without this rule, a bad measurement of this kind can shrink the real jetpack on players to a speck. The item stays as before, and the audit still names it.

## Checks

- `lune run tests/run wearscale`: 95 checks, 0 failed.
- `lune run tests/run npcrig`: 4 checks, 0 failed.
- The commit hook runs `scripts/check.sh` on the whole tree.

## Hand-off
- Done: see the commit hashes in the chat report. Back items above 2.25 studs scale down. The spec proves the sizes. The audit waits for welds and names the furthest part.
- Unverified: the real worn ratios in Studio. Run `scripts/studio/hat-audit.luau` in a playtest (wave LS5). Expected: no item over 1.4875, except `JoystickJetpack` if it is a real asset fault. The audit then names the part. Also unverified: the look of the worn wings (about 5 to 15 percent smaller) on a player in Studio.
- Files held: none, released.
- Next session needs: the output line "back items: ..." of the LS5 run. If `JoystickJetpack` is still over, open the model in `ServerStorage.Assets.Cosmetics.JoystickJetpack` in Studio and fix the part that the audit names.
- Outstanding items: `JoystickJetpack` cause (Studio check in LS5, card 6aeacd1a). The brief forbids Trello, so the PO writes the card.

## Verdict
Ready to approve, but not verified in Studio.
1. The wings shrink to 1.41 torso heights. The spec proves the sizes, not the look.
2. The `JoystickJetpack` cause needs the LS5 Studio run.
3. The limit stays 1.49, as Daniel decided.
