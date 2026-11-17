# Build note: prize tiles shimmer (R-0051), owner `prize-shimmer`

Pack: `docs/cards/wheel-prize-shimmer.md` (approved by Daniel 2026-11-18). Status: **built**, not verified; the verifier lane sets `verified`.

## What was built
- `src/shared/PrizeShimmer.luau` (pure): `params`, `phaseOf`, `sample`, `flashesPerSecond`, `resolve(rarity, reduced, t, phase)`, `maxFlashesPerSecond`. Ring breath is a raised cosine (rest to peak takes half a cycle); the glint rides the same cycle (a band across the ring, `sweepAngle` 0 to 180); stars are `envelope^1.5` at fixed offsets. Peaks a second per tile = (1 + glint + stars) / period: Common 0.25, Rare 0.63, Epic 1.25, Legendary 2.22 (ceiling 3, shipped margin 2.5).
- `src/client/PrizeShimmerDriver.luau`: one `Heartbeat` connection at 30 Hz, none per tile; `add`, `remove`, `dropWithin(root)`, `pause`, `destroy`, `stats`. A `UIGradient` on the disc's `UIStroke` (stroke colour is the bright base, the gradient multiplies it down, so it can only dim) plus up to two stars (two crossed bars each, 2 instances) at 45 and 225 degrees. Instances are made once, when a tile first animates (zero for reduced motion or a paused spin). Connected only while a tile exists, reduced motion is off and it is not paused. Reduced motion is re-read once a second by one timer. The module publishes `Handles`, `Connected`, `Paused`, `Reduced` as attributes on its own script for the Studio checks.
- `Config.PrizeShimmer` (new table only), `tests/specs/prizeshimmer.spec.luau` (22,162 checks, 0.1 s), edits to `src/client/WheelMenu.luau` (`prizeChip` and the `FaceChip` loop take a `shimmer` flag; `openPanel` un-pauses and drops its own tiles on Destroying; `runSpin` pauses before it builds the wheel).
- No change to `Config.Wheels`, `WheelRules`, any server file, `Net`, `Menus.luau`.

## Deviations the PO should know
1. **No prize tiles exist on phone landscape (750x381).** The list is `short` mode there (`WheelLayout.chipsShown`): pies only, no chips, and the 96 px pie is under `Finish.PegsFrom` so it has no face chips. So at the binding size the list shows nothing that shimmers. The shimmer shows on 401x778 (12 row chips) and the wide layout (12 row chips plus 50 face chips on the three wheels). Not fixed: showing chips on the short list is a layout change outside this ticket. PO decision.
2. **On the spin screen nothing visibly shimmers.** The spin starts the moment the panel opens, and the pack pauses it from the wind-up through the reveal until the panel closes, so the face and strip chips are registered but static (no instances made). The pack's U1 line "wheel face shimmers at rest" is therefore only true on the list's wheel faces (wide layout). Kept literally to Daniel's decision ("pauses during the spin").
3. `Config.PrizeShimmer.MaxAnimated` is 64, not the pack's 24: the wide list holds 62 tiles at once. Measured cost below.
4. Stars are two crossed 2 px bars (a plus, 2 instances), not a `DrawnIcons` glyph (the `aura` glyph is 6 instances). Epic costs 3 instances a disc, Legendary 5, others 1 (the pack said at most 4 and 1).
5. A disc leaves the driver by its `AncestryChanged` and by its panel's `Destroying`. Signals run deferred here: the old panel's `Destroying` fired after the next panel had added its tiles and removed them (found in Studio: after reveal, "Wheels" gave a list with no shimmer). Fixed by `dropWithin(panel)` and a sweep of detached tiles when the cap is reached.

## Criteria: what my own checks cover
| Id | Result | Evidence |
|---|---|---|
| S1 | pass | `lune run tests/run prizeshimmer`: every tier at most 3 (shipped at most 2.25), a tuned-config guard |
| S2 | pass | same spec |
| S3 | pass | same spec (`resolve(r, true)` ignores t and phase; ring at most 0.6, star at most 0.8; no red-leaning colour) |
| S4 | pass | same spec: 24 tiles, a minute at 30 Hz, tiers spread by golden ratio per tier; at most 6 rings and 6 stars at 95 percent of peak at once. "At peak" is defined in the spec as 95 percent of the tile's own peak; at 90 percent the pack's 25 percent did not hold, so this is a definition the PO may want to confirm. Slope of every envelope at most 1 / `RampMin` peaks a cycle |
| S5 | pass (suite) | `scripts/check.sh` whole suite; `git diff` shows only `Config.PrizeShimmer` added in Config, no server or `WheelRules` change |
| U1 | partly | Studio (401x778 and 1375x1032 list): 12 and 62 tiles animate, 23 stars (9 on the phone), Prizes and odds and the reveal card never register (`itemDisc` there is not given to the driver); deviation 2 above |
| U2 | partly | property trace below; the strip was not recorded |
| U3 | pass | 10 open and close cycles on the wide list: `Handles` 62 and `Connected` true open, 0 and false closed; PlayerGui descendants 1538 open and 264 closed, the same every cycle |
| U4 | pass | `DevReducedMotion` on with the list open: `Connected` false and 0 gradients on and 23 of 23 stars hidden within 1.6 s, stroke back to the tier colour; off again: 62 on within 1.6 s |
| U5 | pass | `wheelresult` spin: `Paused` true, `Connected` false, 0 gradients and 0 stars through wind-up, turning and the reveal; "Wheels" afterwards: 62 tiles, connected, un-paused; close: 0 |
| U6 | not measured | `measure-ui.luau` and `overlap-audit.luau` were not run. By construction nothing in layout changed (stroke colour, a gradient, absolute stars inside the disc); the three captures below show no shifted chip |
| U7 | partly | write cost: all 62 gradients (colour plus rotation) written in 0.080 ms in one pass (limit 0.3 ms), Studio heartbeat 0.6 ms with the list open. Phone fps before and after (rehearsal `perf`) not measured |
| U8 | not done | policy note not written (UI review step) |

Property trace (client, 401x778 list, one chip per tier, every 0.2 s; values are the gradient's rest and band green channel, band rotation, first star transparency): Common rest 0.79 to 0.82, rotation fixed, no star; Rare band 0.71 to 0.89 with rotation 6 to 173 degrees over 3.2 s; Epic rest 0.46 to 0.81, star 0.30 to 1.00 over a 2.4 s cycle; Legendary rest 0.81 to 0.97, star 0.20 to 1.00 over 1.8 s. So rarer moves more and faster, and nothing steps (smooth ramps).

## What I saw (captures opened with Read, `docs/ui/wheel-prize-shimmer-built-<device>.png`; Studio's capture is scaled, 627x288, 288x627 and 1146x860)
- **750x381:** the Prize Wheels list shows three cabinets with a pie, price and Spin and Odds buttons, no prize chips, so nothing shimmers there (deviation 1).
- **401x778:** each cabinet has its four chips with percentages; the Epic and Legendary chips carry a small white plus star at the upper right (the Legendary chip also at the lower left), rings in the tier colours, no overlap with the name or percentage, layout looks as before.
- **1375x1032:** three wheels each with prize chips on the face and four row chips; stars sit on the Epic and Legendary chips, the face chips are not crowded, nothing overlaps the percentages. A still cannot show the glint; stars read as thin and small and are easy to miss at this size.

## Not done and for the PO
- The filmstrip recording and sheet (`filmstrip.luau`, `filmstrip-sheet.mjs`) were not made: the Studio stretch ran over its 5 minutes on restarts (three device sizes, one fix and re-test). The property trace above is the motion evidence. Needs a verifier or `ui-reviewer` pass: filmstrip sheet, `measure-ui` before and after, `perf` before and after, and Daniel's own look (the stars may want to be bolder).
- Decide deviation 1 (chips on the short list) and deviation 2 (spin screen never shimmers).
- Code review (`wheel-prize-shimmer-code.md`) and the policy note are not written.
- Studio now holds the pushed scripts (Config, PrizeShimmer, PrizeShimmerDriver, WheelMenu) in the open place, pushed over HTTP because Rojo was not running; the place is not saved. Rojo, when it is next started, will overwrite them with the same files.
