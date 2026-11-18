# Re-verification: R-0051 and R-0049 after commit 11ae966 (`ui-wave-cheap-fixes`)

Verifier `verifier-1118`, 2026-11-18. Build under test: 11ae966 on top of the earlier wave (R-0051 67f5b69, 0637fc5; R-0049 174c0b2, 49836e2). Earlier verify note: `docs/reviews/ui-wave-1118-verify.md`. Nothing was fixed, saved, published or pushed. Evidence is in `docs/reviews/ui-wave-1118-reverify/`.

## Result

| Requirement | Result | Ledger |
|---|---|---|
| R-0051 prize shimmer | The three things this pass was asked about pass in the engine (overlap audit 0 findings at three sizes, motion at 15.0 fps, odds unchanged). **Not set verified**: the Common and Rare tiles are not visibly animated in the recorded strips (criterion 1 "every prize tile"), the official flash-safety source is still not cited (non-final policy note), and Daniel's own look (Backlog 298) is not covered. | stays `built` |
| R-0049 HUD pass | HUD centring re-measured at three sizes: pass. Both open items from the earlier verify (squeezed notice at 626x744, `UI.window` fit re-entrancy) are closed in the engine. Toast over an open **Goals** window not shown (no way to open Goals without input); shown with the Help window. | stays `ticketed` (windows and game-screen passes are later cards) |

## Method and environment

- **Offline first** (`offline-specs.txt`): `scripts/check.sh --summary` = 219,179 checks, 0 failed, 168 spec files. `lune run tests/run wheel` 1,235 checks (5 files) and `economy` 411, both 0 failed and the same counts as the earlier verify; `prizeshimmer` 22,183, `hudcentring` 1,477, `hudlayout` 177, `doorlayout` 919, `windowtitlefit` 10, `tournamentlayout` 618, `hudstepaside` 88, `rig_l5` 163: all green.
- **Odds, costs, payouts unchanged:** `git diff 67f5b69~1 11ae966 --stat -- src/server src/shared/WheelRules.luau src/shared/PayoutRules.luau` touches only `src/server/DevCommands.luau` (+26 lines, the Studio-gated rig hook). The R-0051 part of 11ae966 is one line in `PrizeShimmerDriver.luau` (the `IntendedOverlap` attribute) and the `Config.Doors.NoticeMinWidth` line.
- **Sync:** sync check `0 differ (270 scripts)` before stretches 1 and 2 (Rojo is down; Studio already held 11ae966, nothing needed pushing). Before the bot stretch it said `2 differ: shared/BumperRinkPlan, shared/Config`: those are another session's uncommitted bumper-cars edits in the working tree (4 lines of `Config.BumperCars`), not code under test; I did not push them. The open place has commit 11ae966.
- **Studio stretches** (all under `studio-lock.py`, owner `playtest-rig`, BelowNormal read back each time, no computer-use tool, no `user_mouse_input`; the kit was removed and Studio left stopped, device simulator stopped, lock released): stretch 1 750x381 about 3m40s (rig run 2026-11-18-125024); stretch 2 401x778, 1375x1032 and the unscaled 626x744 window about 3m50s (run 2026-11-18-125423); stretch 3 bot, 5 seeds, about 4m40s (run 2026-11-18-125819; the clock read 4m32s when I filed the answers, a little more before `finish`). All inside 5 minutes.
- **Rig note:** `motion-collect.py` refused the 750x381 recording because the engine skipped capture file number 73 (121 frames, files 1 to 122 with a hole), and the 401 one because my own `screen_capture` after the recording was picked up as a frame. I filed both by hand with a small script that takes the files by modification time inside the recording window (121 and 120 frames; per-frame times 15.0 fps, longest gap 0.070 s and 0.077 s). Leftover for the rig, below.
- `loadstring` is off in a playtest, so the audit and HUD measurement were run as compact inline copies of `overlap-audit.luau` (overlaps only, no style rows; the `ShimmerStar` count was not read) and `hud-centring-audit.luau` (same rows, same 1 px tolerance).

## R-0051 prize shimmer

| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | Every prize tile shimmers, rarer stronger | recorded motion, Prize Wheels list open, 8 s: 750x381 121 frames, 401x778 120 frames, 1375x1032 120 frames, each 15.0 fps; strips, sheets and chip crops every 0.2 s opened | **Epic and Legendary pass; Common and Rare not visibly animated** | `motion/shimmer-750.{sheet,strip,chips}.png`, `shimmer-401.*`, `shimmer-1375.*` |
| 2 | Flash-safe: at most 3 flashes a second, no full-area flash, off with reduced motion | `prizeshimmer` spec (rate, tuned-config guard, reduced path) green; this pass did not re-sample the engine (the only R-0051 code change since the earlier verify is one attribute line); earlier engine measurements stand: worst star 1 flash a second, designed peaks 0.25 to 2.22 a second, 62 of 62 gradients off under reduced motion | pass, by the spec and the earlier engine run | `offline-specs.txt`, `docs/reviews/ui-wave-1118-verify.md` |
| 3 | Odds, costs, payouts unchanged | `lune run tests/run wheel` and `economy`; diff of the server and rule files | pass | `offline-specs.txt`, diff above |
| overlap | Overlap audit 0 failures (the pack's gate; was FAIL 12) | `Overlap.audit` on `Menus` with the Wheels list open at each size | **pass** 750x381: 0 overlaps, 0 clipped, 0 off-screen, 0 text overflow, 74 intended (14 "prize shimmer"); 401x778: 0, 0, 0, 0, 77 intended (16 shimmer); 1375x1032: 0, 0, 0, 0, 2,133 intended (220 shimmer) | `audit-and-hud-rows.txt` |

**What I saw in the strips.** 750x381 sheet: three wheel cards, every prize tile shows its art; nothing moves except fine detail at this scale. Chip crops (every 0.2 s, 2x): on every wheel the **Legendary (gold) chips carry a white plus-star at a corner that appears, brightens and moves to a different corner within about 0.4 s** (clear at 0.46 s and 0.86 to 1.06 s on the Basic wheel, 1.46 s on the Super Epic wheel), and the gold ring is brighter in some frames. **Epic (purple) chips carry a smaller, fainter star** that comes and goes (1.06 s on Basic, 0.46 to 1.86 s on Epic), the ring changes less. **Common (grey) and Rare (blue) chips show no star and, to my eye, no change at all across the frames**; the data says the ring moves 10 to 25 percent, which these crops do not show. At 401x778 (288 px wide frames) and 1375x1032 the same: gold stars clear, purple faint, grey and blue static. Frames 10 to 12 of the earlier recording (blank dark discs for about 0.6 s after the window opens) are the entrance pop already logged; this recording started after the window was open, so it is not re-shown. Phone fps was not measured (Studio caps at 60 and cannot tell on from off).

**Why not verified.** (a) Criterion 1 reads "every prize tile shimmers or pulses, stronger for rarer tiers": the stronger-for-rarer part is plain; "every tile" is not visible for Common and Rare in these captures. Whether that is enough is a design call for the PO and Daniel, not a measurement. (b) The pack's policy criterion is still a non-final note: no official Roblox photosensitivity page exists to cite (see `docs/reviews/wheel-prize-shimmer-build.md`); the benchmarks are WCAG 2.3.1 and Xbox guideline 118. (c) Daniel's own look in Studio Play (Backlog 298, Needs Human) is not covered by anything here.

## R-0049 HUD pass

| # | Criterion / item | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | HUD centred and evenly spaced at 750x381, 401x778, 1375x1032 | HUD rows measured in the engine (see below) plus one capture of the gift-ready state at each size, opened | pass | `audit-and-hud-rows.txt`, `750-gift-card-over-hud.jpg`, `401-gift-card-over-hud.jpg`, `1375-gift-card-over-hud.jpg` |
| open item F1 | Squeezed four-line notice at 626x744 | unscaled Studio window (viewport 604x744 in the capture); gift card fired by dev command; tournament banner opened by `("tournament","open")` | **closed**: "Gift ready! Tap to open +5" is one card 443 px wide with icon, +5 and X, centred on the screen (x 80 to 523 of 604); the Aura Tournament card ("1:58 . 0/4 in", "No aura is taken.", Join, X) sits under the earned-today bar with a clear gap and the "Try Snake! Follow the arrow." hint stacks under it on the same axis; no one-word lines anywhere. The bot's seed 5 shows the in-game "Tournament 0:37 . 0/4" banner clear of the bar (it overlapped the bar before the fix) | `626-gift-card-notice.jpg`, `626-tournament-banner-and-hint.jpg`, `bot/bot-5-1.png` |
| open item F2 | `UI.window` title fit re-entrancy console error | rig bot, seeds 1 to 5 (seeds 1 and 4 hit it before); console read after the bot and after each size stretch | **closed**: 0 crashes, 0 findings in seeds 1, 3 and 4; no "re-entrancy" line in the Studio console (read in full after the bot, 3 times in all); `windowtitlefit` spec green (10 checks) | `bot/bot-report.md`, `bot/report.md` |
| Backlog 297 | Toast over an open window | Gift card fired, Help window opened 2 s later, closed 4 s later; a 10 Hz client sampler logged the card (epoch ms mod 1e6) | **pass for the Help window**: card visible 66 ms after ready, hidden 66 ms after the window opened, visible again 49 ms after it closed, then 1.2 s of hold left (the hold clock had stopped while the window was open); the open window capture shows the window clean with no card | `audit-and-hud-rows.txt`, `750-help-window-open-card-hidden.jpg` |
| 297, Goals | The same over an open **Goals** panel | not run | **not covered**: the Goals panel opens only by a tap on its door, `DevCommands` has no `goals` menu, and the standing rule forbids input. Same `Modal.isOpen` signal as the Help window (review of `Quests.luau`) | |

Measured HUD rows (px in HUD space; full text in `audit-and-hud-rows.txt`): **750x381** top band left margin 12, right margin 12; pill group centre 80.5 against button centre 80.0; earned-today bar from the pill's left edge (12) to the "+" right edge (202); 5 doors, art and word centred on their hit boxes (max dx 0.0); first-hint line centre 375.0 = screen centre 375. **401x778** top margins 12 and 12, bottom Gift left margin 12 = Spin! right margin 12; 6 doors max dx 0.0; hint centre 200.0 (screen 200.5). **1375x1032** top 12 and 12, bottom Gift left margin 250 = Spin! right margin 250; 6 doors dx 0.0; bar x12 to 247 = pill to plus; hint centre 687.0 (screen 687.5). The Goals door was not on screen in these runs (a reset profile has no board yet), so its column was seen only in the bot captures (`bot-2-1.png`: Goals with its green tick above Gift at the left edge, Spin! alone at the right).

**What I saw** (every capture opened): 750x381 gift-ready: pill and plus top-left, earned-today bar under them, Help, Battle, Emotes, Style top right, the Gift card centred between Gift and Spin! with its X, the red "!" on Gift, Spin! with its ring and "50/50"; with the Help window open the HUD is covered and no card shows. 401x778: doors in two columns at the right, the card under them, Gift bottom-left, Spin! bottom-right. 1375x1032: same as the phone landscape, larger, card centred under the pill/door gap. 626x744: as in the table. `bot-2-1.png` / `bot-2-2.png`: "Goal done! Finish 1 aura battle +4" card, centred, clear of the doors.

**Not exercised:** results card, touch off, aura "+N", the windows and game-screen passes (later cards). R-0049 stays `ticketed`.

## Rig bot findings (3, none about this build)

| Id | What was seen | Evidence |
|---|---|---|
| bot-5-1 | "the server has no station of type FizzFloat" (same known world gap as the earlier run; no Fizz Float cabinet in the bot's world) | `bot/bot-5-1.png` |
| bot-2-1, bot-2-2 | Console warnings during a Mog battle: `ContentId: rbxassetid://89360513202528 failed due to: No asset content representation found while do_not_fallback_to_baseline is set to true`, and the same for `117261247016003` (a third, `121610670969084`, in the 750 stretch). New since the earlier verify (it listed only the Rojo plugin's 203785492). Screens were fine | `bot/bot-report.md`, `bot/bot-2-1.png`, `bot/bot-2-2.png` |

## Outstanding items

| Item | Pack | Check that closes it |
|---|---|---|
| R-0051: PO and Daniel decide whether Common and Rare prize tiles must visibly shimmer (today only Epic and Legendary visibly do); then lift the two commons or accept | `docs/cards/wheel-prize-shimmer.md` | a new motion strip showing the change, or Daniel's accept |
| R-0051: Daniel looks at the shimmer in Studio Play (Backlog 298, Needs Human) | same | Daniel's word |
| R-0051: official flash-safety source (Daniel to paste Roblox's General Health Notice text) or accept the benchmark note as final | `docs/cards/ui-wave-cheap-fixes.md` | Daniel's decision |
| R-0049/297: a tap-free way to open the Goals panel (a `goals` entry in the dev menu list in `Main.client`, or a rig step) so the toast-over-Goals case can be shown | `docs/cards/ui-wave-cheap-fixes.md` | one capture of a gift card with Goals open |
| Rig: `motion-collect.py` should tolerate a skipped capture file number and ignore a capture taken after the recording ends (the 750 and 401 recordings needed filing by hand) | `docs/cards/playtest-rig.md` | collector run on a recording with a hole in the numbers |
| Console: three unknown `ContentId` assets failing with "No asset content representation" (89360513202528, 117261247016003, 121610670969084) around Mog battles | none yet | find the asset owner (likely the aura / cutscene art) and fix or allow-list in `tests/adapters/console-allowlist.json` |
| Bot: FizzFloat station missing from the bot's world; still no real Sit prompt or Goals / Gift taps (R-0054 criteria 3 and 4 remain partial) | `docs/cards/playtest-rig.md` | bot run over seeds with the station and taps |

## Hand-off
- Done: offline specs, three-size overlap audit and HUD centring, 626x744 notice and banner, window-over-toast with the Help window, motion at three sizes, 5-seed bot; this note and `docs/reviews/ui-wave-1118-reverify/`; ledger notes for R-0051 and R-0049 (statuses unchanged).
- Unverified: see the Outstanding items; R-0051 stays `built`, R-0049 stays `ticketed`.
- Files held: none after the commit (`verifier-1118` claims on `docs/product/ledger.json` and `docs/reviews/ui-wave-1118-reverify*` released).
- Next session needs: this note; `docs/reviews/ui-wave-1118-reverify/motion/` chip crops; `docs/cards/wheel-prize-shimmer.md`.
- Outstanding items (Backlog cards to create): "R-0051 Common and Rare tiles visibly shimmer (decision)"; "Daniel: look at the prize shimmer in Play" (Backlog 298, exists); "R-0051 flash-safety official source or accept"; "Goals panel opens by dev command so the toast-over-Goals case can be captured"; "rig motion-collect tolerates a skipped capture file"; "Console: three failing ContentId assets around Mog battles"; "R-0054 bot: FizzFloat station, sit prompt, Goals and Gift taps".
