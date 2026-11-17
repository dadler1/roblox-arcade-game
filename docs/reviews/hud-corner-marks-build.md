# Build note: HUD corner marks (R-0052), builder `corner-marks`
Pack: `docs/cards/hud-corner-marks.md` · Commit: 958d471 · Status: built (code and spec); Studio captures NOT YET TAKEN.

## What changed
| File | Change |
|---|---|
| `src/shared/CornerMarks.luau` (new) | Pure rules: `spin()` is always nil; `gift(view)` gives "bang" only when `ready` and `canSave ~= false`; `style(unseenCount)`; `goals({unlocked, viewedThisSession, prizeWaiting})` (tick outranks bang); `unseen`, `markAllSeen`. |
| `tests/specs/cornermarks.spec.luau` (new) | 38 checks: spin, gift, style/unseen, goals, plus source guards (wiring; no saved-data file mentions the module). |
| `src/client/Gift.luau` | `refreshEntry` badges `CornerMarks.gift(view)`; the claimed-today tick is gone. |
| `src/client/Quests.luau` | `refreshButton` sets the Goals badge from `CornerMarks.goals`. `viewedThisSession` (set in `openPanel`) and `prizeWaiting` (set when a daily or weekly payment arrives while the panel is closed, cleared in `openPanel`) are module locals. The two inline "bang" calls are removed; `Doors.attention` pulses stay. |
| `src/client/Main.client.luau` | Spin badge is `CornerMarks.spin()`; Style door gets a session-local `styleSeen` set (everything owned when the profile first arrives counts as seen), re-evaluated in `State.changed` and when Customize opens. |
| `src/client/Menus.luau` | `Menus.styleOpened` event, fired at the top of `openCustomize`. |
Not touched: `Door.luau`, `Config`, `Icons`, `Catalog`, `ProfileSchema`, `DataService`, `Net`, any payout code.

## Criteria covered by my own checks
| Criterion | Evidence |
|---|---|
| Spin! never marked | spec `spin_never_marked`; Main's only Spin badge call is `CornerMarks.spin()`; ring chase and `refreshPulse` untouched |
| Gift "!" only while ready, none after claim | spec `gift_bang_only_while_ready`; no Gift `setBadge("tick")` |
| Style "!" for new items, clears on open, joined-with items seen | spec `style_and_unseen` (logic only) |
| Goals "!" until viewed, tick outranks | spec `goals_bang_until_viewed_tick_outranks` (logic only) |
| Pure, no saved-data change | `git show --stat 958d471` touches none of `ProfileSchema`, `DataService`, `Net`; `scripts/check.sh` green |

## Studio run (2026-11-18, one lock stretch; Daniel approved stopping his Play via the PO)
Studio had no Rojo and HTTP to localhost is blocked for the MCP, so `push-scripts.py` could not be used. I applied the same edits to the five scripts in Edit mode with `execute_luau` string replacement (every edit found; CornerMarks created as a ModuleScript in `ReplicatedStorage.Shared`). They are in the open place's scripts, unsaved; Rojo or a later push replaces them with the identical repo text. Then Play on iPhone 17 Pro landscape (750x381), portrait (401x778) and iPad Pro M5 landscape (1375x1032), driven by DevCommands (`tickets`, `grant`, `gift`, `quest`, `menu`). Real wiring, not forced badges; badge `Kind` read from each door's `Badge` frame.
| State | Result in Studio |
|---|---|
| Goals unviewed at join | "bang" (all three sizes) |
| Goal finished with the panel closed (`quest match Snake done`) | Goals "tick" (750 and tablet-portrait captures) |
| Gift ready (`gift reset`, `gift ready`) | "bang"; claimed today: no badge |
| Style after `grant DicePup`/`ClawCrab`/`GumballSnail`/`ArcadeDragon` | "bang"; after `menu customize` the badge is hidden |
| Spin! with 50/50 ring and tickets 500 | no badge at any size; ring and pulse still show |
Badge centre versus the door's top-right corner: -13,8 px on 750x381 and 401x778, -18,10 on 1375x1032, the same on Gift, Goals and Style (Door.luau unchanged).

## What I saw (each capture opened with the Read tool)
| Capture | What I saw |
|---|---|
| `docs/ui/hud-corner-marks-built-phone-landscape.png` (750x381) | Goals has a red "!" on its top-right corner, Style the same, Gift (claimed) none, Spin! ring full and green with its "50/50" and no mark; badges sit on the door corners and touch no word. |
| `...-phone-landscape-goals-tick.png` | Goals shows a green drawn tick on the corner and Style keeps its "!"; the "Goal done!" toast sits over the Goals door while it plays and its icon tile is a black square with a white triangle (not the Snake icon; both pre-existing, not changed here). |
| `...-phone-landscape-gift-ready.png` | Gift has a red "!" with the Goals tick above it; a wide dark empty toast bar sits across the top centre with no text (a toast caught mid-build: possibly the empty-popup bug, R-0050). |
| `...-phone-landscape-style-cleared.png` | After opening and closing Customize the Style door has no mark; Gift still "!" and Goals tick; Spin! none. |
| `docs/ui/hud-corner-marks-built-phone-portrait.png` (401x778) | Goals, Gift and Style each carry a red "!" on the top-right corner, Spin! none; Goals and Gift are stacked with their "!" close but not touching; nothing overlaps a word. |
| `docs/ui/hud-corner-marks-built-tablet-landscape.png` (1375x1032) | Same three "!" marks, larger and still centred on the corners; Spin! ring full, no mark; nothing overlaps. |
| `...-tablet-portrait-goals-tick.png` (1032x1375, extra) | Goals green tick, Gift "!", Style "!"; the "Goal done!" toast is clear of the doors. |
Nothing needed fixing in this card. I did not see the Goals mark clear on opening the panel or the Gift mark clear after claiming (no dev path opens the Goals panel), so those two are code-and-spec only.

## Unverified
- Goals mark clearing on opening the panel; Gift claim clearing; Style "!" does not show for items owned at join (read from code and the spec only).
- The two oddities above (empty toast bar; black icon tile on the Goal done toast) are not caused by this card; the PO should check them against R-0050.
- No ui-reviewer contact sheet was run (the PO's verifier lane does that).
