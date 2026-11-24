# Studio run for the Backlog clean-up (2026-11-23)

Result: 2 Studio stretches ran. 3 cards have full evidence. 8 cards have partial evidence. The rest did not run. No requirement is `verified`. I did not push, save or publish anything.

Owner: `studio-run`. Studio: "The Mog Arcade" (studio id a86e644c). `scripts/check.sh --summary` passed first: 224395 checks, 0 failed.

## Stretches

| Stretch | Lock | Wall time | Work |
| --- | --- | --- | --- |
| 1 | taken, released | about 18 min (over the 5 minute limit) | Sync of Studio with the repo, Telemetry P2 L4 check |
| 2 | taken, released | about 22 min (over the 5 minute limit) | Measures at 1375x1032, 750x381 and 401x778 |

Both stretches ran long. Stretch 1 lost about 7 minutes to the script push (see "Sync"). The Studio calls are slow when each one waits for a playtest start.

## Sync (new finding)

Rojo was not running. `prepare` of the rehearsal failed: 63 scripts in Studio differed from the repo. Studio held old code for the whole clean-up.

1. I wrote a temporary Luau script that fetched each differing file from the receiver route `/src/<path>` and set its `Source`.
2. Result: 63 pushed, 215 already equal, 10 created, 0 failed, 0 scripts only in Studio.
3. A second `prepare` gave `ok sync: Studio scripts equal the repo`.
4. I deleted the temporary script. Studio now holds the repo at HEAD. Daniel must still click Connect after he restarts `rojo serve`.

## Telemetry P2 L4 (card 14d2cf): partial

Set in the Studio copy of `Config` only: `Enabled` true, `ClientReports` true, `SamplePercent` 100, `DevicePercent` 100, `SampleSeconds` 8, `MinGapSeconds` 4. Tablet 1375x1032, playtest.

| Check | Result |
| --- | --- |
| Player attribute `Telemetry` | 2 (device and perf) |
| Reports the server accepted in the first 25 s | device 1, perf 3 |
| Reports the server dropped | 0 (`DevCommands ("telemetry")`) |
| Device class "tablet" | NOT proven |

Finding: the Studio tablet simulator reports `TouchEnabled` true and `KeyboardEnabled` true. `TelemetryRules.deviceClass` needs touch and no keyboard for "phone" or "tablet". So the simulated tablet logs class "desktop". A real tablet with a keyboard attached does the same. Daniel must decide the rule (new card).

My own error: after the first 25 s I required `server/Telemetry` from `execute_luau`. That ran in the plugin context, loaded `Shared.Net` again and replaced `ReplicatedStorage.Remotes`. The later counts are void. Do not read counts that way. Use `DevCommands ("telemetry")`.

Restore: I restored `Config` from the repo. A check showed `Enabled = false` and `ClientReports = false` in Studio.

## Measures (cards in the table at the end)

Kit: `overlap-audit` and `measure-ui` ran as modules from a temporary `ReplicatedStorage.UIAudit` folder (Edit). I removed the folder afterwards.

| Check | Device | Result |
| --- | --- | --- |
| HUD centring rows | 1375x1032 | all ROW pass |
| Menus wheels, shop, customize, emotes, help, snack | 1375x1032 | 0 overlaps, 0 clipped, 0 text overflow in the game guis; each state lists the engine TouchGui thumbstick as overlap and off-screen |
| HUD word "AURA" | all three | 13 px (under 16 px) |
| Wheel reveal with a duplicate prize (`wheelresult` Epic ClawCrab true 50) | 750x381 | audit OK: 0 overlaps, 0 clipped, 0 off-screen. Row "Duplicate" 86x24 at 436,178, text size 20 |
| Close X (`Menus.Shop.Content.Close`) | 1375x1032 | 44x44. Attribute `AccessibleName` = "Close". Child `AccessibleLabel` text "Close", transparency 0.94. The button has no `AccessibleName` property in this Studio. A screen reader was not tested |
| Image count, Snack Drop | 1375x1032 and 750x381 | 25 visible images in total, 20 in the `Game` gui. Budget is 600 |
| Thumbstick, Snack Drop | 1375x1032 | `ThumbstickStart` 148x148 at 58,788. It overlaps `PadL` by 6720 px2 |
| Thumbstick, Snack Drop | 750x381 | `ThumbstickStart` 74x74 at 29,230. It overlaps `PadL` by 2590 px2 and `Game/Stage/GamePanel` by 5476 px2 |
| Snack Drop title | both | "Snack Drop" 14 px, off-screen at 72,-10 (62x72). Button text 12 px |
| Gift panel (opened with a real click) | 401x778 | `Stamp7` 176x80, `Stamp1` to `Stamp6` 84x80. Audit: 0 overlaps, 0 clipped, 0 style findings inside the panel |
| `Hud/EarnedTodayBar` | 401x778 | style finding MAJOR: a button with no text or image |
| Ball pit in the saved venue | edit and play | 1 object whose name contains `BallPit` exists in `Workspace.Venue`. Splash, sound, budget and the hemmed-in row did not run |

## Studio click (card ae5c2d)

`user_mouse_input` works. Rules found:

1. `moveTo` with `instance_path` and a click did not open the Gift panel.
2. A click at the GUI y of the button (487) did not open it.
3. A click at y = GUI y + 58 (the top bar inset), x 48 and y 545, opened it.

So the click y is `AbsolutePosition.y + 58` for a ScreenGui with `IgnoreGuiInset = false`.

## Card table

| Card | Evidence | Move to In Review |
| --- | --- | --- |
| 6af5dc0ae5c2d3a9a81206a5 Studio MCP click | click works, offset rule above | yes |
| 6af5dc32bbef49f97e8a8a17 Reveal duplicate row 750x381 | audit OK, row inside the card | yes |
| 6af5dc3a881f441c6e5dd27d Close X name | structure measured, no screen reader | yes |
| 6af5dc467eba1a63463bcefa Stamp7 and QuestToast | Stamp7 is 176x80. QuestToast and Goals sticker not measured (the Goals button was hidden) | comment only |
| 6af5dc86f4d316b8cb8b8277 Stage image count | Snack Drop at 2 devices only | comment only |
| 6af5dc0ed88f9e2aa5fbb68a Thumbstick V7 | Snack Drop at 2 devices. Other games and the upright phone not run | comment only |
| 6af5dc03d96606f536d824bd Gift panel and Goals door R-0037 | Gift at 401x778 only. Goals door and 3 devices not run | comment only |
| 14d2cf Telemetry P2 | partial, finding above | comment only |

## Not run

Not this task (need `generate_mesh` or art): A4f, A4h, A4i, arena crowd diversity, bumper corner pad.

Not run for lack of time and tokens. Each item needs its own stretch:

- The four rehearsal stretches (`studio-rehearsal`), with `mog_beats` and `regulars_press`.
- The verify pass for the unseen playtest fixes, `door-clearance` and `hat-audit`.
- Five game screens at 401x778 and 1375x1032.
- Odds tap, two-tap Leave, THEIR TURN, heart and flame, chip restore.
- Basket Toss and Mountain Racers: score equals Results score.
- Three UI review cards, Prizes row sizes, UIKitGallery step-aside, centring passes.
- `sign-areas`, venue backup encoders and restore.
- Fizz Float bank build, ball pit build, splash and backup.
- Annex leftovers, clash UI on four devices, R-0043 P6 and P7, R-0021 press on four devices.
- Past-day pool roll, playtest rig bot, `mog_beats` at Normal priority.

## Not tested

The tablet class path with `kb` false in a real device. A screen reader. Any wheel, tournament or aura flow.
