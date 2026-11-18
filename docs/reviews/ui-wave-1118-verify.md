# Verification: wave `ui-wave-1118` (R-0049 HUD pass, R-0050, R-0051, R-0052, R-0054)

Verifier `verifier-ui-wave`, 2026-11-18. Builds under test: R-0052 958d471, 7c84448; R-0051 67f5b69, 0637fc5; R-0049 and R-0050 174c0b2, 49836e2; R-0054 1686f29, 66c960a, b3a5aba, 21ca42d. Nothing was fixed. Evidence is in `docs/reviews/ui-wave-1118-verify/` (the rig's own run folders are copied under `motion/`, `bot/`, `l5/`).

## Result

| Requirement | Result | Ledger status set |
|---|---|---|
| R-0052 corner marks | **verified** (every criterion passes in the engine; one sub-path by spec only, see row 4) | `verified` |
| R-0050 empty toast panel | **verified** | `verified` |
| R-0051 prize shimmer | **not verified**: the overlap audit FAILS (12 overlaps, star over disc art, untagged); the 401x778 and 1375x1032 audits were not run | stays `built` |
| R-0049 HUD pass | HUD scope passes at three sizes; **status stays `ticketed`** (the windows and game-screen passes are later cards) and two findings are open | stays `ticketed` |
| R-0054 playtest rig | criteria 1 and 2 pass; criteria 3 and 4 only partly (as the builder said) so **not verified** | stays `built` |

## Method and environment
- Offline first: `scripts/check.sh --summary` = 218,602 checks, 0 failed, 167 spec files; then each pack's specs (`offline-specs.txt`): cornermarks 38, prizeshimmer 22,180, wheel family 1,235, economy 411, hudcentring 955, hudlayout 177, doorlayout 919, hudstepaside 88, doorway 648, rig 354, devcommands_gate 18, `rig_l5` 163; `motion-sheet.mjs --selftest` ok. R-0051 diffs: `Config.luau` +36 lines only (the `PrizeShimmer` table); no `src/server` or `WheelRules` change.
- Sync: Rojo is down. The sync check said `1 differ: client/UIArcade`; I pushed it from the receiver's `/src` route and the check then said `0 differ (270 scripts)` (before every stretch the rig's sync check again said 0 differ). Nothing was saved or published. Studio held a stale `UIArcade` (repo is 49836e2); the PO should know the open place was one script behind git.
- Studio stretches under `studio-lock.py` as `verifier-ui-wave`: 750x381 marks (two stretches), 401x778, 1375x1032, motion (3m43s), bot (4m22s), toast stress, l5 (1m20s), a last 750 check. Studio stayed BelowNormal; the game's `RobloxPlayerBeta` was never touched (its pid changed during the wave, Daniel restarted it). No computer-use tool was used. Two things to say honestly: (a) the first stretches (750x381 marks) were not timed by the rig and may have run past 5 minutes because I read and composed scripts with the lock held; the rig-timed stretches (3m43s, 4m22s, 1m20s) were inside the limit; (b) I used the Studio MCP `user_mouse_input` (in-engine, it sends a click to the playtest client, not the desktop) to tap Goals; it worked once with x = GUI centre + 62, y = GUI centre + 20 and failed on later tries.
- `loadstring` is off in a playtest, so `measure-ui.luau` was run as a compact inline copy of its HUD centring rows (the same tolerances, 1 px).
- Every capture below was opened with the Read tool (listed in each row's "What I saw").

## R-0052 corner marks

| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | Spin! never has a corner mark; keeps flash and ring chase | `cornermarks` spec (`spin_never_marked`); engine: no `Badge` frame exists under `SpinButton` in any state (join, gift ready, goal done, after claim) at 750, 401, 1375; ring and "50/50" visible in every capture | pass | `r52-750-01…`, `r52-750-badge-timeline.txt`, `r49-1375-01…` |
| 2 | Gift "!" only while ready; nothing after a claim | spec; engine: gift reset+ready gives bang; the real server claim cleared it within 2.2 s (timeline); claimed-today shows no badge | pass | `r52-750-02…`, `r52-750-03…`, timeline |
| 3 | Style "!" for an unseen cosmetic, clears on open | spec; engine: grant gives bang, opening Customize clears it; **owned at join**: server profile at join `{"ClawCrab","DicePup"}`, Style badge absent at join (1375 run); a new grant while playing marks it (401 run) | pass | `r52-750-02…`, `r52-401-03…`, `r49-r52-1375-rows.txt` |
| 4 | Goals "!" until viewed, tick for a finished goal, each clears, tick outranks "!" | spec (7 state rows); engine: join gives bang; tapped Goals: panel opened and the badge hid (stays hidden after close, no tick); a goal finished with the panel closed turned bang into tick (tick outranks bang) | pass; the tick's own clear-on-open was not tapped (a second tap attempt did not register); it is the same `refreshButton` path the bang clear used, and the spec row "viewed gives nothing" covers it | `r52-750-04…`, `r52-750-03…`, timeline |

What I saw: join 750: Goals red "!" on its corner, Gift and Style bare, Spin! with its dashed green ring and "50/50" and no mark. After grants: Goals, Gift and Style each carry a red "!" in the top-right corner of their art, Spin! none, nothing overlaps a word. After claim/open/goal: Gift bare, Style bare, Goals a green tick. 401 and 1375: same marks, larger on the tablet, each on its corner.

## R-0050 empty toast panel

| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | No empty panel in a normal session; never two toasts | (a) rig bot, 5 seeds, the empty-panel detector scans every visible window: **0 empty-panel findings**; (b) a per-frame sampler (1,321 frames, 22 s) while the server fired gift ready twice, quest done twice, quest unlock and day, tournament open and close: **max 1 toast at a time, 0 empty-shell frames**; (c) captures: "Gift ready! Tap to open +5" card with text, icon, +5 and X at 750 and 1375, the tournament banner with its Join and X at all three sizes, `Toasts.ZIndexBehavior = Sibling` in every read | pass | `bot/bot-report.md`, `r50-toast-stress.txt`, `r49-1375-02…`, `r49-750-02…`, `r49-750-03…`, `r49-401-02…` |
| 2 | Cause named; a check guards the fix | cause in `hud-centring-audit-build.md` (Global ZIndex, panel 5 over text 1); guard: `hudcentring` spec line "the Toasts gui is Sibling ordered" runs green (955 checks); the builder's mutation check is recorded there (I did not edit game code to redo it) | pass | `offline-specs.txt` |

Limits: Daniel's `_G.PopupWatch` log is from his own session and was not available; the bot and the sampler stand in. A "tournament end" screenshot was not taken (the rig's L5 tournament ran to its champion with 0 console errors). Other code-built ScreenGuis on Global order remain a Backlog risk (not part of this criterion).

## R-0051 prize shimmer

| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | Every prize tile shimmers, rarer stronger | recorded motion at 15.0 fps of real pixels, 1375x1032 (119 frames) and 750x381 (105 frames); sheets and strips opened, plus chip crops every 0.2 s; in-engine: 62 gradients and 23 stars live on the wide list | pass, with a caveat | `motion/shimmer-1375.sheet.png`, `.chips.png`, `shimmer-750.*`, `r51-750-wheels-list-after-motion.jpg`, `motion/report.md` |
| 2 | Flash-safe: at most 3 a second, no full-area flash, off with reduced motion | spec `prizeshimmer` (rate, tuned-config guard, reduced path) green; engine: every star sampled per frame for 9 s: worst single star 1 flash in any second, Legendary discs about 1.1 star flashes a second (two stars), designed peaks per tile 0.25, 0.63, 1.25 and 2.22 a second; effects are ring and a 8 to 14 px star, nothing near full area; `DevReducedMotion` on: 62 of 62 gradients disabled and the lowest star transparency 1.00 within 2.5 s, off again restored them | pass | this note |
| 3 | Odds, costs, payouts unchanged | `wheel` family and `economy` specs green; `git diff` of the two commits touches only `Config.PrizeShimmer` (no `WheelRules`, no `src/server`) | pass | `offline-specs.txt` |

Policy note (U8): I applied the pack's own ceiling (3 flashes a second, no full-area flash) and the measured numbers above. I did not fetch Roblox's current photosensitivity or Community Standards pages in this session, so this is a **non-final risk review**: low risk (small, localised, smooth ramps, slowest tiers breathe over 4 s, reduced motion honoured live), but the official source check is outstanding.

What I saw: the strips show Epic chips (purple) and Legendary chips (gold) with ring brightening and thin white plus-stars at the upper right and lower left that fade in and out frame to frame; the Legendary star is bright in some frames and gone in the next. The Common (grey) and Rare (blue) rings change by 10 to 25 percent and are very hard to see in a still strip. Frames 10 to 12 (about 0.6 to 0.9 s after open) show the chips as dark empty discs for a moment, then the art pops in (not caused by the shimmer; an entrance pop, noted for the windows pass). FPS: Studio's Heartbeat measured 60.0 with the shimmer on (62 tiles) and 60.0 with it off, a vsync cap, so before and after cannot be told apart in Studio; phone fps is not measured.

**Why it is not verified:** the pack's overlap audit (`overlap-audit.luau`, ONLY Menus, 750x381 wheels list) reports **FAIL: 12 overlaps**, all a `ShimmerStar` over its disc's art (24 px², untagged `IntendedOverlap`). The audit was not run at 401x778 and 1375x1032 and `measure-ui` was run only as taps (all chips 44x44, buttons 44 high). Row for the PO: tag the stars as intended overlaps (or move them), then re-run the audit at three sizes. Daniel's own look at the motion is still open (the Common and Rare rings are subtle).

## R-0049 HUD pass (always-on HUD only)

| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | Every HUD cluster, bar and button group centred and evenly spaced at 750x381, 401x778, 1375x1032 | contact captures at each size in the states join, banner open, bar full, gift ready, badges, toast, Goals open; measured rows | pass for the three sizes, see rows below | `r49-*`, `r49-r52-*-rows.txt` |
| 2 | A script asserts the centres and equal margins | `hudcentring` 955 checks green; `measure-ui` centring rows run in the engine | pass | `offline-specs.txt` |
| 3 | Every finding fixed or put to Daniel; lessons row current | build note table: 1 to 5, 7, 8, 9 fixed, 6 and 11 left as designed by Daniel, 10 on the Backlog; `docs/quality-lessons.md` row 2026-11-18 present with the five checks. The `hud-centring-audit-ui.md` file named in the Test plan row 8 does not exist; this note and the captures take its place | pass (with that gap) | build note |

Measured (750 / 401 / 1375): pill group centre -0.5 / -0.5 / 0.0 px ("123K", "123,484"); coin vertical 0.0; bar left and right edges against pill and "+" 0.0 / 0.0 / 0.0; door Art and Word centres on their hit boxes, 18 / 14 / 14 rows, 0 fails; 401 banner x8 to 393, centre 200.5 = screen 200.5, margins 8 and 8; 1375 floating banner centre 687.0 against 687.5; 750 docked banner x210 to 482 sits centred in the gap between "+" (ends 202) and Help (starts 490); right margins 12 px (top row, 401 grid, Spin!), left margins 12 px (Goals and Gift), 1375: Goals and Gift left margin 250 = Spin! right margin 250; toasts clear of Goals and Gift, one at a time, text drawn.
What I saw: the pill reads "123K" with the coin and number as one group in the middle; the earned-today bar runs from the pill's left edge to the "+" right edge with a green done tick; the banner and Join/X are inside the capsule with equal margins; the gift card sits under the banner on its axis; Goals and Gift stack at the bottom left, Spin! alone at the bottom right.

Not exercised: the hint-against-banner shared axis at 750x381 (the hint is hidden while the banner shows, as designed), the results card (out of scope), touch off, aura "+N". Statuses: the requirement stays `ticketed` because the windows and game-screen passes are later cards.

Findings from the rig bot (not in the checked sizes, still HUD-relevant):

| Id | What was seen | Evidence |
|---|---|---|
| F1 | At a 626x744 viewport (the unscaled Studio window) a notice "Pixel Pete takes ..." is squeezed to about 120 px: four lines, one word each, next to its X, right of the pill and under the doors. Probably the new notice span (`noticeSpan` or `readoutLimit`) giving a tiny width at an aspect ratio outside the pack's three sizes. | `bot/bot-1-1.png` |
| F2 | Console error, seeds 1 and 4: "Maximum event re-entrancy depth exceeded for TextBoundsChanged when calling fit on line 774 in Client.UI" (the window title's `fit` in `UI.window`, commit ad47b2e, the windows family, not this wave's change; heading size and bounds feed each other). Seen twice in 5 seeds. | `bot/bot-report.md`, `bot/bot-4-1.png` |

## R-0054 playtest rig

| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | Motion capture at 10 fps or more, strip and contact sheet a reviewer can open | I used it: `run.py start motion`, the recorder, `motion-collect.py`, `motion-sheet.mjs`; 15.0 fps both beats (longest gap 0.097 s and 0.084 s); sheets and strips opened and read; the ui-reviewer rubric has row RM; the builder's sample is `docs/reviews/playtest-rig-motion-sample/` | pass | `motion/`, `rig` spec 354 checks |
| 2 | 2 to 4 players hands-off: fakes plus one real client, pass/fail table | `lune run tests/run rig_l5` 163 checks; `run.py start l5`: 32 of 32 pass in 1m20s (join, sit, no match alone, match, leave unpaid, client results, a tournament to its champion, console clean); `docs/testing.md` L5 row says "yes" | pass | `l5/report.md` |
| 3 | A bot plays whole loops (walk, sit, play, win, spin, goals, gift) over several seeds and reports errors, stuck states, empty panels, off-centre elements in one file | `run.py start bot --seeds 1-5` in 4m22s: 5 seeds, 0 crashes, 3 findings each with a screenshot (opened: bot-1-1 and bot-5-1; bot-4-1 is the same error as bot-1-1). The report file is single and readable. But the bot teleports, does not use the real Sit prompt, plays noise and wins nothing, and does not click Goals or Gift. The ledger text says "plays whole loops", so this is partly met. | **partial** | `bot/bot-report.md`, `bot/` |
| 4 | One command, stretches of at most 5 minutes, BelowNormal, no computer-use input, short report, no visible hitch | BelowNormal read back each run; stretches 3m43s, 4m22s, 1m20s (under 5); no computer-use tool; a short `report.md` each. But it is not one command: this verifier made about 40, 20 and 20 MCP calls plus the runner; the bot had to be read by polling; Daniel's "no visible hitch" word is not available (he was gaming on the same machine; I have no report of a hitch). | **partial** | `motion/report.md`, `bot/report.md`, `l5/report.md` |

Also: the bot's 3 findings are real leads (F2 above; `bot-5-1`: "the server has no station of type FizzFloat" when the bot tried to play FizzFloat, a world or bot-table gap).

## Findings and rows for the PO

| Req | What was seen | Evidence |
|---|---|---|
| R-0051 | Overlap audit FAIL: 12 `ShimmerStar` over disc art; audit and measure not run at 401x778 and 1375x1032; Common and Rare rings barely visible; policy sources not checked | `r51-750-wheels-list-after-motion.jpg`, this note |
| R-0049 (F1) | Squeezed four-line notice at 626x744 | `bot/bot-1-1.png` |
| R-0049/windows (F2) | `UI.window` title `fit` re-entrancy error in the console | `bot/bot-report.md` |
| R-0049/R-0050 observation | A "Gift ready" toast draws over an open Goals panel (covers the "Goal days" header and the top Go button column); text is intact | `r49-750-02-gift-toast-over-open-goals-panel.jpg` |
| R-0051 observation | Wheel chips are blank dark discs for about 0.6 s after the panel opens, then art pops in | `motion/shimmer-1375.sheet.png` frame 12 |
| R-0054 | Bot: no real walking, Sit prompt, Goals or Gift tap, wins; "one command" not met; FizzFloat station missing from the bot's world | `bot/bot-report.md` |
| Process | Studio held a stale `UIArcade` against git (Rojo down); the bot's capture folder needs `run.py ingest` by hand because HTTP is closed in playtests | this note |

## What stayed unverified, and why
- R-0052 criterion 4: the tick clearing when the panel is opened, in the engine (mouse input did not register on later tries). Covered by the spec and the shared code path.
- R-0050: Daniel's `_G.PopupWatch` log and a "tournament ends" screenshot.
- R-0051: overlap audit pass at three sizes, fps before and after on a phone, the official policy read, Daniel's own look.
- R-0049: the windows and game-screen passes (later cards), the 750 hint/banner axis, touch off.
- R-0054: criteria 3 and 4 in full.

## Hand-off
- Done: verified R-0052 and R-0050 with engine evidence; R-0051, R-0049 (HUD scope) and R-0054 judged and left as above; this note and `docs/reviews/ui-wave-1118-verify/`; ledger updated for R-0050 and R-0052 (notes only elsewhere).
- Unverified: see the list above; closes with the PO's rows (tag the stars, notice width, `UI.window` fit, bot loops).
- Files held: none, released (`verifier-ui-wave` claims on `docs/product/ledger.json` and `docs/reviews/ui-wave-1118-verify*` released after the commit).
- Next session needs: this note; `docs/reviews/ui-wave-1118-verify/bot/bot-report.md`; `docs/reviews/wheel-prize-shimmer-code.md`; `src/client/PrizeShimmerDriver.luau` (star frames); `src/client/UI.luau` line 774.
- Outstanding items (Backlog cards to create): "R-0051 tag ShimmerStar IntendedOverlap and re-run overlap audit at three sizes"; "R-0049 notice squeezed at 626x744"; "UI.window title fit re-entrancy error"; "R-0054 bot: sit prompt, goals and gift taps, FizzFloat station"; "Daniel: look at the prize shimmer in Play".
