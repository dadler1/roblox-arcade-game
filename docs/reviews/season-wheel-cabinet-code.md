## Code review: season-wheel-cabinet, R-0056 (review)
Lane: Risk high (UI + Economy) · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict**: fix first. One Major is open. No Blocker.

**Checks**: `scripts/check.sh --summary`: 227230 checks, 0 failed, 199 spec files. `lune run tests/run wheel`: 2882 checks, 0 failed. `lune run tests/run --layer L2 seasonwheel`: 44 checks, 0 failed. `lune run tests/run venuepalette`: 730 checks, 0 failed.

Scope: the uncommitted diff of the 11 files that the brief names. Other dirty files belong to other sessions. No Studio run in this pass.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `src/shared/WheelLayout.luau:302` (with the fixed `Sizes.wide.pie = 208`, `Sizes.short.disc = 32` and `Short.block`) | The cabinet width comes from the body width, but the pie, the chips and the stub keep fixed sizes. Four cabinets do not fit real devices between the three spec devices. The spec checks only 750x323, 401x720 and 1375x974. | I ran `WheelLayout.compute` in Lune. Tablet held upright 768x1024 (safe 768x966, "wide"): the cabinet is 176 px wide and the pie is 208 px. The pie goes 16 px out of each side, so neighbour pies overlap by 24 px. At 744 px wide the overflow is 19 px. Before this diff, three cabinets overflowed by 1.3 px. Phone held sideways 667x375 (safe 667x317): the chip grid goes 6.6 px into the cabinet padding and the stub is 54.75 px wide (digits at 18 px plus the ticket icon). At 640x360 (safe 640x302): the grid ends 2 px outside the cabinet, and the cabinet is 194 px high but its contents need 198 px, so the client list pushes the buttons 4 px into the bottom padding. | Size the art from the cabinet: for example `pie = math.min(S.pie, cabW - 2 * pad)` on "wide", and on "short" shrink the disc when `columnW < 2 * chipW + chipGap`. Or stack the cabinets with the scroll list when `cabW` drops under a minimum. Add 768x966, 667x317 and 640x302 to `DEVICES` in `tests/specs/wheellayout.spec.luau`, so the overlap audit sees them. |
| Minor | `src/client/WheelMenu.luau:897-905` | On a phone held upright, the scroll frame has `UIPadding` of `RimEdge` (3 px) and a canvas of `contentH + 2 * rim`. `WheelLayout` puts `Cab1` at `body.y` with `contentH` 696. | The client cabinets are 3 px lower than the layout rects, and the fourth cabinet shows 81 px, not the 84 px that the spec and AC4 state. A Studio measure will report a 3 px mismatch against the spec. | Put the rim in `WheelLayout._list` (top + rim, `contentH + 2 * rim`), or remove the top padding and let the trim stroke be cut at the top edge. |
| Minor | `tests/specs/venuepalette.spec.luau:351` and `src/client/UI.luau:47,64` | The hue-gap check compares the season colour with Cyan, Purple, Accent, Coral and the rarities only. `UI.Colors.Pink`, `UI.Colors.Frame` and `UI.PlaceColors.Wheel` are the same `Palette.Magenta` (0 degrees). | The wheel window's title tab is magenta for every wheel. `spinWheel` gives Epic, Super Epic and the season wheel the same magenta rim in the spin view (`WheelMenu.luau:465`, `rim` is nil from `runSpin`). The season trim is thus not a colour that only the season has (design lens 4: structure carries meaning). The PO approved magenta, so this is a note for the UI reviewer's contact sheet, not a code fault. | Record the shared colour in the pack. If the UI reviewer finds that the season cabinet does not stand out, pass `TIER_TRIM[tierKey]` as the spin rim and add Pink and Frame to the spec as a known exception. |
| Minor | `src/client/WheelMenu.luau:1112` | The "Coming soon" `TextButton` has no `Label` attribute. `PieTap` and every prize chip have one. | A tool that reads `Label` (the UI audit, a later screen-reader pass) finds a nameless tap. | `soon:SetAttribute("Label", "Coming soon")`. |
| Minor | `tests/specs/wheel.spec.luau:179` | The spec sets `Config.Season.Open = true` and sets it back to false nine lines later, with no guard. | If `WheelRules.listed` throws in between, `Open` stays true for each later spec that shares the loaded `Config`, and those specs give wrong results. | Wrap the block in `pcall` and reset `Open` after it. |

### The deliberate choices (judged)
1. `WheelLayout.NarrowMaxH = 720`: correct for AC4 (body 612). The spin and reveal views also use `WheelLayout.frame`. Their panels on a phone held upright also grow from 640 to 688. Their specs pass. A Studio measure of the spin and reveal views held upright must confirm it (outstanding item 3).
2. `Config.UIKit.Stubs.micro` (76x28, font 18): AC7 is met (18 is 16 or more).
   - It differs from the brief (20 px). The layout makes the stub 75.5 px. The client floors it to 75 px. AC5's "76x28" is thus 1 px short. Record the change in the pack. I do not raise a finding.
3. The shut dim is a veil circle: correct under the Global `ZIndexBehavior` of the Menus gui. The highest pie part is the pointer at ZIndex 6. The veil is 8, the lock is 9 and `PieTap` is 10.
   - The shimmer is off when a cabinet is shut. No star draws over the veil. The chip veils (`disc + 6`, `disc + 4`) cover the disc and its ring. The pip corners on a tap chip are a little outside the circle (cosmetic).
   - Toasts use their own ScreenGui (DisplayOrder 20). `openPrizes` replaces the list window. No layer leaks over another window.
4. The pie opens the odds on every device: correct. It is a transparent `TextButton` at ZIndex 10. In the portrait `ScrollingFrame`, a drag that starts on it still scrolls. While a spin request waits for the server, a pie tap opens the prize list. The Odds button did this before the diff. It is not new.

### Roblox API checks
- `ScrollingFrame` + `UIPadding` + `UIListLayout`: the list respects the padding inside the canvas. `ScrollingDirection = Y`, `ScrollBarThickness = 0` and `CanvasSize.X = 0` give no sideways scroll, because the canvas is never narrower than the window. The scroll frame clips its children, so the Global ZIndex veil and lock cannot draw outside it. `UI.window`'s body does not clip, so the `-rim` offset does not cut the side trims.
- `TextButton` "Soon": `Font = Enum.Font.FredokaOne`, `TextSize` 16 or 20, `TextWrapped`, `AutoButtonColor = false`, transparent. "Coming\nsoon" at 16 px fits 83.5x44. "Coming soon" at 20 px wraps to two lines in the 116x52 tablet slot. A tap only calls `denied`.
- `DrawnIcons`: `lock` and `star` exist (`DrawnIcons.luau:40,55`). `raise(icon, 9)` lifts all parts of the lock icon.
- `UI.ticketStub` takes `width` and `centerGroup` (`UIArcade.luau:351,470`). `size = "micro"` resolves through `Config.UIKit.Stubs`.

### No path sends `SpinWheel` while the season is shut
- List: `renderSlots` builds the Spin button only in the `elseif` after `if e.shut` (`WheelMenu.luau:1110-1127`). `shut` comes from `WheelRules.listed()` once per open, and `Config` does not change at run time.
- Prizes and odds: `available = not WheelRules.shut(wheel)` (`Menus.luau:298`), and the footer Spin sends only `if available and ...` (`Menus.luau:381`).
- Server: `WheelRules.find` returns nil for the season id while `Open` is false. The L2 `seasonwheel` scenario passes (44 checks).

### Acceptance criteria
| Criterion | Result | Where |
|---|---|---|
| AC1 | met | `WheelRules.luau` `listed()`; `wheel.spec` order and price 150 |
| AC2 | met | `WheelRules.shut`; `wheel.spec` (closed, open and full, empty, no Legendary, ticket wheel without Legendary) |
| AC3 | met (3 devices) | `wheellayout.spec` four cabinets, gap 8, inside `Body`, overlap audit. See the Major for other devices. |
| AC4 | met in the spec; needs Studio | spec 710 and 936 with no scroll, 696 in 612 with scroll. Client shows 81 px of the fourth cabinet (Minor). |
| AC5 | met in the spec; needs Studio | spec sizes. Stub 75.5 (client 75), not 76. |
| AC6 | met | spec: Pie and four chips on all three devices; Spin, Soon and Odds 44 or more |
| AC7 | needs Studio | `goalLabel` number-only case met (spec); 16 px text and no clipping need `measure-ui.luau` |
| AC8 | met in code; needs Studio | shut rects (spec), no Spin or goal bar (`WheelMenu.luau:1110`), fill and trim 0.5, veil, lock, Soon, Odds opens |
| AC9 | met | `featuredItems(poolId)`, `spinWheel(..., poolId)`, `runSpin`, `Menus.luau:254`; `wheel.spec` source checks; ticket pool has no `season` item |
| AC10 | met | `WheelMenu.luau:1283-1284`; `wheel.spec` |
| AC11 | met | `wheel.spec` (same table, prices 50, 100, 250, first three) and the TIER_TRIM pin |
| AC12 | met | `UI.luau` `Season = Palette.Magenta`; `venuepalette.spec` hue gap. See the Minor about Pink and Frame. |
| AC13 | met | `wheel.spec` string scan of `WheelMenu.luau` and `openPrizes` |
| AC14 | met in code; needs Studio | `openList` builds `"Cabinet" .. wheel.id` for each of the 4 listed wheels. The rehearsal row `wheel_list_four` does not exist yet. |
| AC15 | met | L2 `seasonwheel` 44 checks pass; server unchanged |
| AC16 | met (before the build) | no ticket source or economy Config change. The only Config change is `UIKit.Stubs.micro`. |
| AC17 | out of scope | Q1 = A |

**Missing or untestable criteria**
- No criterion covers device sizes other than the three named. The Major shows that four cabinets break between them.
- No criterion covers the larger portrait spin and reveal panels that `NarrowMaxH` causes.
- The pie tap and the "Soon" tap feedback (the `Denied` sound and bump) are in the brief only, not in an AC.
- AC8 "dimmed to 60%" is a veil of `Ink` at 0.6 transparency. Only a capture can show if that reads as 60%.

**Risk checks** (Risk high). I did all four checks by reading the code. This session has no Skill tool. I did not load `roblox-security-economy` or `roblox-datastore-persistence`.
- Value safety: no server file changed. The diff does not change `WheelService` or `WheelRules.find`. `WheelRules` now requires `Catalog`. `Catalog` requires nothing, thus no require cycle occurs. No ticket, item or Robux path changed.
- Remote abuse: no new or changed remote. The server refuses `SpinWheel(Config.Season.id)` while the season is shut (L2).
- Persistence: no `ProfileSchema` or DataStore change.
- Receipts and purchases: none in the diff. The plus beside the balance uses `shopAllowed` (`ShopRestricted == false`, so an unknown policy counts as restricted). The wheels cost tickets only.

**Missing tests**
- `wheellayout.spec`: the three extra devices from the Major.
- A source pin that `renderSlots` builds no Spin for `e.shut`. The layout spec checks only the rects.

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC1, AC2, AC9, AC11: `lune run tests/run wheel` | L1 | yes | yes |
| AC3 to AC6: `lune run tests/run wheellayout` | L1 | yes | yes (three devices only) |
| AC10: `wheel.spec` source check | L0/L1 | yes | yes |
| AC12: `venuepalette.spec` hue gap | L1 | yes | yes |
| AC15: `--layer L2 seasonwheel` | L2 | yes | yes |
| AC16: economy | economy | yes | passed before the build; the suite passes |
| AC5, AC7: `measure-ui.luau` | L4 | Studio agents | not run |
| AC8, AC13: Studio capture | L4 | Studio agents | not run |
| AC14: rehearsal row `wheel_list_four` | L3 | no (row not written) | not run |

**Trends and quality lessons**
- The trend guidance changed what I checked. I checked the paid-random gate (`shopAllowed`, unknown counts as restricted). I checked "perks never change wheel odds" (no odds change). I checked the name length and words ("Season 1", 8 characters).
- Quality lesson 2026-11-09 (Global ZIndex). A rect spec cannot see layers. I checked the ZIndex of the veil, lock and pie tap against each pie part.
- Quality lesson 2026-11-01 (top-game visual bar): it needs the Studio contact sheet.
- The zone aesthetic map does not apply: the change is UI only and Q1 = A has no venue work.

**Design review lens**
- Lens 9 (quality floor, works at all sizes): fails between the three devices (the Major).
- Lens 4 and 8 (meaning, one palette): the window tab uses the season magenta. The Epic and Super Epic spin rims also use it (Minor).
- Lens 6 and 12 (copy, says what it does): "Coming soon", "Spin" and "Odds" pass. The lock and the word give a signal that is not colour alone.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| 1. Four cabinets overflow on 768x1024, 744x1133, 667x375 and 640x360 | Major in this review | `docs/cards/season-wheel-cabinet.md` | `wheellayout.spec` with the three extra devices passes |
| 2. Rehearsal row `wheel_list_four` | not written; L3 | same | row in `tests/adapters/rehearsal.luau`, run by `studio-rehearsal` |
| 3. Portrait spin and reveal panels at the new 720 cap | Studio only | same | `measure-ui.luau` at 401x778 on the spin and reveal views |
| 4. AC5, AC7, AC8 and AC13 on device | Studio only | same | `docs/reviews/season-wheel-cabinet-ui.md` |

## Re-review (pass 1 of 2)
Lane: Risk high (UI + Economy) · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict**: ready. The fix diff closes the Major and the 4 Minor findings. Two new Minor findings are open.

**Checks**: `scripts/check.sh --summary`: 229210 checks, 0 failed, 199 spec files. `lune run tests/run wheel`: 4862 checks, 0 failed. A Lune sweep ran `WheelLayout.compute` on the list view, widths 560 to 1500 and heights 290 to 1100. No rect left its parent.

| Previous finding | Result | file:line |
|---|---|---|
| Major: four cabinets overflow between the three devices | fixed | `src/shared/WheelLayout.luau:306-339`, `:343-447`, `tests/specs/wheellayout.spec.luau:15-24` |
| Minor: portrait cabinets 3 px low | fixed | `src/client/WheelMenu.luau:891-905` (the frame starts at `-rim`, and the padding puts the first cabinet on the body top) |
| Minor: magenta shared with Pink and Frame | fixed (recorded) | `tests/specs/venuepalette.spec.luau` comment above `others`. The look stays with the UI reviewer. |
| Minor: "Coming soon" has no `Label` | fixed | `src/client/WheelMenu.luau:1124` |
| Minor: `Season.Open` has no guard | fixed | `tests/specs/wheel.spec.luau:181-188` |

**Client and layout agreement** (by code and by Lune numbers)
| Safe size | Frame, list mode | Result |
|---|---|---|
| 768x966 | wide, narrow | Cabinets 728x168, stacked, scroll. Pie 92. `openList` uses `layout.mode` for the list and `layout.frameMode` for the title. |
| 667x317 | short, short | Cabinets 150.75x198. Pie 58, Odds 60, Spin slot 66.75, Spin text 19, stub 68.75. |
| 640x302 | short, short | Cabinets 144x194, `cabPad` 6, name gap 6. Pie 56, Spin slot 64, Spin text 18, stub 68. The chip grid (68) fits the column (68). |

The client reads `S.cabPad` and `S.nameGap` at the same places as `_list`. The spin view keeps `mode == frameMode`.

| New finding | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `src/shared/WheelLayout.luau:332` | `spinText` has no floor. | On a phone held sideways 617 px wide or less, the Spin text is less than 16 px. At 600 px it is 14 px. At 568 px it is 10 px and the pie is 38 px. The smallest device of the spec is 640 px. | Add a floor of `Config.UIKit.MinText`, and make Odds or the padding give the space. Or record 640 px as the smallest supported width. |
| Minor | `src/shared/WheelLayout.luau:316-317` | A tablet held upright now stacks the cabinets, but the panel keeps the 640 px cap of "wide". | At 768x966 the body is 564 px. Only 36 px of the season cabinet shows, and the list has no scroll bar. The panel leaves more than 300 px of screen unused. | Use `NarrowMaxH` (720) when the list mode is narrow. The UI reviewer can judge this on a capture. |

**Risk checks**: the fix diff changes layout, the list UI and specs only. It changes no ticket path, remote, save schema or receipt. `renderSlots` still builds no Spin for a shut cabinet, and a source check now pins this (`wheel.spec`).

**Acceptance criteria**: no result of the first pass changes. AC3 is now met on 8 sizes in the spec. AC5 and AC7 still need Studio. AC5 states a 76 px stub, and the layout gives 75.5 px.

**Test plan**: the L1 rows `wheel`, `wheellayout` and `venuepalette` pass in the full run. The L2 row `seasonwheel` passes. The L3 and L4 rows are not run.

**Trends, lessons and lens**: the trend guidance changes nothing for this diff, because the diff changes no odds or purchase gate. I applied the 2026-11-09 layer lesson: the fix adds no scenery or layer. Lens 9 (works at all sizes) now passes for the list from 640 px wide. No capture ran in this pass.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| 1. Spin text below 16 px at 617 px wide or less | new Minor | `docs/cards/season-wheel-cabinet.md` | `wheellayout.spec` with a 600 px device, or a recorded minimum width |
| 2. Season cabinet shows 36 px on a tablet held upright | new Minor | same | capture at 768x966 |
| 3. Spin and reveal views overflow on 768x966, 667x317 and 640x302 | older than this card, out of scope | same | `wheellayout.spec` spin and reveal audits on these sizes |
| 4. "Coming soon" at 16 px, Odds at 60 px and the 56 px pie on small phones | Studio only | same | `measure-ui.luau` at 667x317 and 640x302 |
| 5. Rehearsal row `wheel_list_four` | not written | same | row in `tests/adapters/rehearsal.luau` |
| 6. Portrait spin and reveal panels, AC5, AC7, AC8 and AC13 on device | Studio only | same | `docs/reviews/season-wheel-cabinet-ui.md` |
