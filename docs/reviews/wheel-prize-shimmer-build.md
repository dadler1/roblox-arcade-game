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
| U8 | partly | flash-safety note written below (2026-11-18, ticket ui-wave-cheap-fixes): measured against the pack's own ceiling and the accessibility benchmarks; **no official Roblox page on photosensitivity could be found**, so the official-source citation is still open |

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

## Fix round after the code review (FIX FIRST: 1 Major, 4 Minor), Daniel's decisions of 2026-11-18

- **Chips on the phone-landscape list (the Major).** The short cabinet is now: name left and cost stub right on one row, under it the 96 px pie with the four prize chips in a 2 x 2 grid beside it (44 x 44 taps, 8 px apart, the disc 40, no percentage: the odds stay behind the Odds button), then the buttons. `WheelLayout.chipsShown` is true for every size and `chipPercent("short")` is false. The cabinet is 198 px tall in a 200 px body; the padding is 8 px all round and the grid is centred beside the pie. A phone narrower than about 748 px sideways would not fit the 200 px row; none is a project size.
- **Measured with `execute_luau` at 750x381** (cabinet 216 x 198): name and stub y 8, x 8 and 120 to 208; pie 8 to 104; chip grid x 112 to 208, y 42 to 138, rows 42 and 94, chip centres x 134 and 186 (symmetric about 160), y 64 and 116 (symmetric about the pie's centre 90); buttons y 146 to 190 with bottom 8 and Odds right margin 8. All matches `WheelLayout`.
- **Spec rows:** `wheellayout` (926 checks): short has four chips, taps at least 44, no percentage, 8 px gaps, the grid level with the pie, centred, margins 8 on all four sides, cabinet within the body. `prizeshimmer` (22,180 checks): a 62-tile case (28 Common, 17 Rare, 11 Epic, 6 Legendary; at most 15 at peak for the ring and for the stars) and a guard that every tier's breath and glint stay under `StrokeBright`.
- **Minor, pause:** a spin panel that closes with no next panel now lifts the pause (`Driver.resumeIfIdle`, after `dropWithin` has dropped its tiles). Pack text updated to 64 handles and to 5 and 3 instances for Legendary and Epic.

### What I saw in the three new captures (opened with Read; `docs/ui/wheel-prize-shimmer-built-<device>.png`)
- **750x381:** three cabinets, each with the name and cost on one row, the pie at the left and four prize discs in two rows of two at the right, then Spin and Odds. Equal margins, nothing touching, the Epic and Legendary discs carry small white plus stars. The disc art is small but readable; the cabinets fill the panel body almost to its edge.
- **401x778:** unchanged layout; four chips with their percentages per cabinet and stars on Epic and Legendary.
- **1375x1032:** three full wheels with prizes on the face and four row chips each; stars on the Epic and Legendary chips; nothing overlaps.
- The disc art differs from the first round (the Prize Hall pedestals pick the featured pets per session): not a change in the build.

### Recorded motion beat (filmstrip): `docs/reviews/wheel-prize-shimmer-filmstrip-750x381.png` and `-trace.txt`
The 750x381 list, 7.15 s, trace every 0.2 s of one chip per tier (the gradient's ring and band colour channel, band rotation, each star's alpha), eight frames 0.5 s apart on the sheet. `filmstrip.luau` itself follows camera, sounds and GUIs and not property values, so a small recorder in the same format was used (it is not committed; the numbers are in the trace file). The trace shows: Common ring 0.79 to 0.82 with no glint (a slow breath); Rare band 0.71 to 0.89 and the band turning through 0 to 180 degrees in a 3.2 s cycle; Epic ring 0.46 to 0.80 and one star 0.00 to 0.70 on a 2.4 s cycle; Legendary ring 0.81 to 0.97 and two stars (one 0.00 to 0.80, the other 0.00 to 0.80, offset a third of a cycle) on a 1.8 s cycle. The frames show the stars on Epic and Legendary appearing at different corners from frame to frame and nowhere else; the glint is too thin to see in a 627 px frame. What the strip cannot prove: how it feels (about 2 frames a second), the glint, anything faster than the 0.5 s gap. Peaks a second come from the spec, not the strip.

### Still open for the PO
- U6 `measure-ui.luau` and `overlap-audit.luau` (the layout rects and measured centres above stand in for it), U7 fps before and after, U8 official-source citation (the note is written, the Roblox page was not found), and Daniel's own look at the motion (the stars are thin and small).
- Studio holds the pushed scripts (Config, PrizeShimmer, WheelLayout, PrizeShimmerDriver, WheelMenu) in the open, unsaved place; the device simulator is reset.

## Flash-safety and policy note (ticket ui-wave-cheap-fixes, 2026-11-18)

**What the shimmer does** (numbers from the verifier's engine sampling in `docs/reviews/ui-wave-1118-verify.md` and `Config.PrizeShimmer`): a ring that breathes, a glint band and one or two thin white plus-stars of 8 to 14 px per prize tile. Designed peaks per tile are 0.25 (Common), 0.63 (Rare), 1.25 (Epic) and 2.22 (Legendary) a second, ceiling `MaxFlashesPerSecond` 3 with a shipped margin to 2.5, each peak a smooth ramp (no hard cut), nothing near full area, and `UI.reducedMotion` switches the gradients and stars off live. The worst single star was one flash in any second.

**Roblox's own pages: not found.** I looked for an official statement on photosensitivity, flashing or strobe effects and could not retrieve one, so none is cited here:
- `https://about.roblox.com/community-standards` (read in the in-app browser): the landing page text has no mention of flashing, strobe, seizure, epilepsy or photosensitivity.
- `https://create.roblox.com/docs/production/promotion/content-ratings` (Content ratings, 37,896 characters of page text) and the help-center article `https://en.help.roblox.com/hc/en-us/articles/15869919570708` (Age-Restricted Content, 8,633 characters): no match for those words either.
- The help-center search for "photosensitive flashing lights" lists a "General Health Notice" article (`.../articles/360031603131`), but every URL for it answered "The page you were looking for doesn't exist" (HTTP 404) in the browser, and `WebFetch` got 403 from `en.help.roblox.com` and 404 for four guessed Creator Hub paths. Two web searches returned only DevForum posts (for example `https://devforum.roblox.com/t/a-question-about-using-flashing-images/305298`, a 2019 forum answer that flashing images are not against the Terms of Service and that a warning is advisable; a person's opinion, not Roblox policy).
- So: I found no Roblox rule that forbids or limits this effect, and I found no Roblox rule that allows it either. A reader must not take this note as an official clearance.

**Benchmark used instead (not Roblox policy):** the Xbox Accessibility Guideline 118 (`https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/118`, from the same search) and WCAG 2.3.1 (three flashes in any one second) put the line at three flashes a second, and ask for a smaller area, lower contrast and lower frequency as mitigations. The shimmer is under 3 a second at every tier, is small and localised, ramps smoothly and honours reduced motion, so by that measure it is low risk. This stays a **non-final risk review** until someone reads Roblox's current page for it.

**For the PO:** the criterion "cite the official Roblox source" is not met; the options are to ask Daniel to open the General Health Notice or Community Standards page in his own browser and paste what it says on flashing content, or to accept the benchmark above as the note. The `roblox-policy-compliance` skill has the other pre-publish checks.
