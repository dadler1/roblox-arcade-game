# Card pack: UI wave cheap fixes (shimmer audit, squeezed notice, window title error, toast over a window)
Slug: ui-wave-cheap-fixes · Trends brief: n/a (fixes) · Date: 2026-11-18
Requirements: R-0051, R-0049
Lane: Fix · Product lane: ui · Risk: normal (no DataService, ShopService, Net or payout code)

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0051 | "in the spin menu, rewards should be flashing so they look more attractive to players" | The shimmer passes the overlap audit at 750x381, 401x778 and 1375x1032 and the flash-safety note cites the official Roblox source; `scripts/studio/overlap-audit.luau`, `measure-ui.luau`, `docs/reviews/ui-wave-1118-verify.md` |
| R-0049 | "there are a lot of issues with the UI having off-center elements. [...] this happens on the general HUD" | No HUD notice or toast is squeezed, and no toast covers an open window, at the three audit sizes and at 626x744; `hudcentring.spec`, captures opened |

## Preferences and lessons applied
Brief slice of `docs/product/preferences/ui.md` and `process.md` (read them). Lessons: 2026-11-18 "look before you present" (every capture opened and described); 2026-11-14 (motion beats need a recording, not one still).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-18 in chat: next wave is "Finish R-0051 and the cheap fixes first" |
| Built (commit hash) | [x] see the build note `docs/reviews/ui-wave-cheap-fixes-build.md` (hash in the commit log: subject "Build ui-wave-cheap-fixes"); criterion 1 official-source citation not met (no Roblox page found), PO to decide |
| Code review (docs/reviews/ui-wave-cheap-fixes-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | [x] n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/PrizeShimmerDriver.luau`, `src/client/WheelMenu.luau` (tag `ShimmerStar` with `IntendedOverlap`), `tests/specs/prizeshimmer.spec.luau`
- `src/client/Main.client.luau`, `src/client/Doors.luau` (notice span at odd aspect ratios), `tests/specs/hudcentring.spec.luau`
- `src/client/UI.luau` (the window title `fit` near line 774)
- `src/client/Quests.luau` (toasts wait while a window is open; the gift card already waits on the panel queue)
- docs: `docs/reviews/wheel-prize-shimmer-build.md` (policy note). Shared: none of Config, Icons, Catalog.

## Acceptance criteria
1. [ui] Backlog 294: tag the 12 `ShimmerStar` overlaps as intended (or move them); re-run `overlap-audit.luau` at three sizes with 0 failures; run `measure-ui`; read Roblox's current photosensitivity and Community Standards pages and cite them in the flash-safety note; the Common and Rare rings and the blank-chip 0.6 s pop-in are logged, not changed, unless a fix is trivial.
2. [ui] Backlog 295: the notice is readable at 626x744 and at the three audit sizes (no four one-word lines); add a 626x744 row to `hudcentring.spec`.
3. [spec] Backlog 296: the `UI.window` title `fit` no longer exceeds the TextBoundsChanged re-entrancy depth; a 5-seed rig bot run shows no such console error and a spec or rig row guards it.
4. [ui] Backlog 297: a toast never covers an open window (it waits, or goes behind the card), checked at 750x381, 401x778 and 1375x1032 with captures opened.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 overlap audit passes at three sizes | L3/L4 | `overlap-audit.luau` ONLY Menus at each size; `measure-ui.luau` | `docs/reviews/ui-wave-cheap-fixes-build.md` | todo |
| 1 official policy source cited | doc | read the Roblox pages; quote with a link | build note | todo |
| 2 notice readable at four viewports | L1 + L4 | `lune run tests/run hudcentring`; captures at 626x744 and the three sizes, each opened | build note | todo |
| 3 no re-entrancy error | L4 | `/playtest-rig` bot `--seeds 1-5`: console clean; spec guard | bot report | todo |
| 4 no toast over an open window | L4 | capture with Goals open and a gift toast pending, three sizes | build note | todo |
