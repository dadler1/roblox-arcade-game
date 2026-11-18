# Build note: ticket `ui-wave-cheap-fixes` (R-0051, R-0049)

Builder `ui-cheap-fixes`, 2026-11-18. Pack: `docs/cards/ui-wave-cheap-fixes.md`. Status of both requirements from this ticket: `built` (not verified; only the verifier lane sets `verified`). Evidence is in `docs/reviews/ui-wave-cheap-fixes-build/` (captures and the bot report). Rojo is down; Studio held the pre-fix scripts, so seven (then one more) were pushed through the receiver's `/src` route and the sync check said `0 differ (270 scripts)` before every capture. Nothing was saved or published. Studio stretches (all `BelowNormal`, no computer-use input): about 4m (audit, three sizes and 626), 4m10s (bot, seeds 1 to 5), about 1m30s (banner at 626).

## What changed

| # | Item | Change | Files |
|---|---|---|---|
| 1 | Backlog 294 | every `ShimmerStar` carries `IntendedOverlap` (its `Cross` child is covered by the ancestor rule) | `src/client/PrizeShimmerDriver.luau`, `tests/specs/prizeshimmer.spec.luau` |
| 2 | Backlog 295 | a centred notice, toast or hint that the readout would squeeze under `Config.Doors.NoticeMinWidth` (240) takes the band right of the readout instead (`DoorLayout.bandRight`, `noticeAxis`); 626x744 row in `hudcentring.spec` | `src/shared/DoorLayout.luau`, `src/shared/Config.luau` (one line), `src/client/Doors.luau`, `tests/specs/hudcentring.spec.luau` |
| 2b | found while looking | at 626x744 the tournament banner (not docked, centred) started at x = 103 over the earned-today bar; it now drops under the bar (`TournamentLayout.top`) | `src/shared/TournamentLayout.luau`, `tests/specs/tournamentlayout.spec.luau` |
| 3 | Backlog 296 | the title `fit` in `UI.titleTab` flip-flopped 26 to 22 to 26 because the size is measured at the current size and scaled; `WindowLayout.stepTitleSize` adds hysteresis (a small title needs 8 px more room to grow back), the write happens only on change, and a depth guard stops a future loop | `src/client/UI.luau`, `src/shared/WindowLayout.luau`, `tests/specs/windowtitlefit.spec.luau` (new) |
| 4 | Backlog 297 | the quest and gift card queue waits while any window is open (`Modal.isOpen`), a card already up is hidden until the last window closes, and its hold clock stops meanwhile | `src/client/Quests.luau`, `tests/specs/hudcentring.spec.luau` |

Files outside the pack's list that I had to touch (claimed through `agent-claims.py`): `DoorLayout`, `WindowLayout`, `TournamentLayout` and one `Config.Doors` line, because `noticeSpan`, the title step and the banner top are pure layout in `src/shared` (the pack named `Main.client`, which needed no change) and a tunable belongs in `Config`. No DataService, ShopService, Net or payout code.

## Criteria

| # | Criterion | Check | Result |
|---|---|---|---|
| 1a | overlap audit, three sizes, 0 failures | `overlap-audit.luau` ONLY Menus, the Wheels list, with the playtest running | 750x381: `0 overlaps, 0 clipped, 0 off-screen, 0 text overflow` (was 12); 401x778: 0 (12 stars tagged); 1375x1032: 0 (23 stars tagged, 216 intended). 9, 9 and 23 `ShimmerStar` found, all 9, 9, 23 tagged |
| 1b | `measure-ui` | run at the three sizes | no button under 44 px (the empty-text ones are 44x44), one `SMALL-TEXT 'AURA' 13 px` (HUD, older, not this ticket), `ROW pass one toast at a time` |
| 1c | official policy source cited | see below and `docs/reviews/wheel-prize-shimmer-build.md` | **not met: no official Roblox statement could be found** (details there); the PO decides |
| 1d | rings and 0.6 s blank-chip pop-in logged, not changed | | logged below |
| 2 | notice readable at 626x744 and the three sizes | spec rows (`hudcentring` 1,477 checks, `tournamentlayout` 618); engine capture | 626x744: the Gift card is 359x60 at x 254 to 613 (was 116 wide, four one-word lines). Three sizes: unchanged widths (440 at 750 and 1375, 321 at 401) |
| 3 | no re-entrancy error | `windowtitlefit.spec` (the old rule never settles for some widths, the new one settles in one step at every width, inset and reserve) and a 5-seed bot run | bot seeds 1 to 5: 0 crashes, 0 findings in seeds 1 to 4 (seeds 1 and 4 hit the error before), the Studio console after the run has no `re-entrancy` line |
| 4 | no toast over an open window | engine: a gift card up, then the Wheels window opened; and the gift fired with the window already open | 750, 401, 1375: card `Visible=false` while the window is open (captures show the window clean), no card is built while a window is open (0 toast frames), and it returns on close under the doors |

## What I saw (every capture opened; the Read tool for `bot-5-1.png` and `626-notice-gift-card.jpg`, the others as `screen_capture` returned them)

- `750-wheels-list.jpg`: Prize Wheels window, three wheels, the four prize chips each; the Epic and Legendary chips carry a thin white plus-star at a corner; nothing overlaps a word; the pill, plus and close sit in the title row.
- `401-wheels-list.jpg`: portrait list, three rows with the four chips, percentages under them; centred; nothing clipped.
- `1375-wheels-list.jpg`: the same three columns; chips and plus-stars; clear spacing.
- `750-gift-card-hidden-under-window.jpg`, `401-...`, `1375-...`: the window is open and no card shows anywhere; before the fix the verifier's capture had the card over the Goals header.
- `750-gift-card-back-after-close.jpg`: the HUD is back; "Gift ready! Tap to open +5" with its X sits in the band right of the Goals and Gift column (x 289 to 729), clear of the doors. `401-...`: the card is centred under the door rows. `1375-...`: the card is centred under the doors with the pill at the left.
- `626-notice-gift-card.jpg`: "Gift ready!" card from x 254 to 613 beside the pill and the earned-today bar, text, icon, +5 and X all showing; one line of copy, no stack of one-word lines.
- `626-tournament-banner-under-bar.jpg` (after the fix): the Aura Tournament card with Join and X sits under the earned-today bar with an 8 px gap, centred on the screen, and the "Play, win, aura up!" toast stacks under it on the same axis.
- `bot/bot-5-1.png` (before the banner fix; the bot ran with the pre-fix `TournamentLayout`): the "Tournament 0:39 . 0/4" banner starts at x 101 and its top-left lies over the earned-today bar under the ticket pill (about 18 px of overlap). That is how I found item 2b; the audit's three sizes never showed it because the banner docks or sits under the doors there.

## Logged, not changed (criterion 1d)

- Common and Rare rings change by 10 to 25 percent and are very hard to see in a still strip (verifier note); Daniel's own look is still open (backlog card "Daniel: look at the prize shimmer in Play").
- The prize chips are blank dark discs for about 0.6 s after the Wheels panel opens, then the art pops in (entrance pop, windows pass).
- Style finding from the audit, both unchanged: `ShimmerStar` fill `#FFF6D8` is not a palette token (MINOR, the star tint is `glintColor` lerped to white); `OddsBasic` fill `#7851C1` is not a token (MINOR, older).

## Not covered, say it plainly

- The Goals panel itself was not opened in the engine (no tap input; the dev commands open Menus, not Goals). The queue and the hide use `Modal.isOpen`, the same signal Goals and Gift panels set through `Modal.watch`, and the Wheels window drove it; a tap on Goals is a verifier row.
- A card tapped open (the Gift panel) goes through the same path; not exercised.
- Notices drawn by `Main.client` already wait for an open panel (`toastWhenFree`); direct panel feedback toasts ("Not enough tickets") still draw straight away over the window they belong to, by design (`Main.client` comment).
- Photosensitivity: the official page check failed (see `wheel-prize-shimmer-build.md`).
- Phone fps not measured; Studio vsync-caps at 60.
- The bot still teleports and does not tap Goals or Gift (R-0054 criterion 3 remains partial); FizzFloat bot finding `bot-5-1` is the known world gap (no station of that type in the bot's world), not caused by this ticket.
