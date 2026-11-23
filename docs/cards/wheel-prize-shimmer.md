# Card pack: Prize tiles shimmer in the spin menu
Slug: wheel-prize-shimmer · Trends brief: current (review by 2026-12-31) · Date: 2026-11-17
Requirements: R-0051
Lane: UI · Product lane: ui · Risk: normal

Why normal: client-side drawing only. No `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, `Net` remote, payout or ticket path, no Robux product; `Config.Wheels` odds, costs and pools are not edited. `economy-analyst` not run (nothing in its scope changes). If the build needs a new remote or a new `WheelResult` field, stop: the card becomes Risk high.

Process note: this pack was written directly to the PO brief's design (pure module, one driver, per-tier look); `game-designer`, `ui-designer` and `economy-analyst` were not run. There is no HTML mockup: a still cannot show a shimmer, so the gate is the recorded motion beat below. Trends brief read (header only): current.

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0051 | "in the spin menu, rewards should be flashing so they look more attractive to players" | On the spin menu, every prize tile shimmers or pulses so it looks worth winning, stronger and livelier for rarer tiers (Daniel chose 'all prizes, rarer ones stronger', 2026-11-18). Check: `ui-reviewer` motion review and contact sheet; a recorded motion beat, not one screenshot (lessons row 2026-11-14). |
| R-0051 | (same) | The effect is flash-safe for children: at most 3 flashes a second, no full-area flash, and it stops with reduced motion on. Check: `ui-reviewer` motion review; `roblox-policy-compliance` note; a spec on the rate and the reduced-motion path. |
| R-0051 | (same) | Odds, costs and payouts are unchanged. Check: `lune run tests/run wheel` and `economy` unchanged. |

## Preferences and lessons applied
Brief slice (`docs/product/preferences/ui.md`), as it bears on this card:
- The bar is the top Roblox games: effects are glossy and say "worth winning"; build against `docs/ui/references/README.md` and name the pattern (rarity shine, below).
- Look before presenting (2026-11-18): the builder opens its own screenshots on three sizes and fixes what it sees.
- Centred, spaced, fun: measure centres; icons drawn in code (`DrawnIcons`), never emoji; the sparkle is a drawn four-point star.
- Phone landscape first: 750x381 binding, also 401x778 and 1375x1032; `scripts/studio/measure-ui.luau`.
- Built in code with `UI.make`; `--!nonstrict`; every tunable in `Config` (`Config.PrizeShimmer`).

Lessons: 2026-11-14 "A motion beat ... is not checked by one screenshot: record it with the filmstrip ... say in 'motion and feel notes' what the strip suggests but cannot prove" (applied: Test plan rows M1 to M3; the strip sees about one frame a second, so the flash rate is proved by the spec and a property trace, not by the strip). Wheel rows (show what can be won, odds before the spin, both surfaces; no near-miss effect on the slow-down). Rule "a prize wheel never pulses" (`docs/ui/hud-doors.md`, Decision 5 and the 2026-11-03 exception for the Spin halo, `ui.md` Decisions): Daniel supersedes it for the prize tiles only (ledger R-0051 notes); it still holds for the Spin button, the reveal and the floor wheel.

## What already exists (reuse, do not rebuild)
From `docs/cards/wheel-engaging.md` and `docs/reviews/wheel-engaging-code.md`, built in `src/client/WheelMenu.luau`: `itemDisc(parent, item, rarity, size, ring)` (neutral disc, drawn or uploaded icon, rarity ring `UI.stroke(Config.RarityColors[rarity], ring)`), `prizeChip` (the list rows' chips, pips as a second rarity signal), the classic wheel face (`spinWheel`, discs named `FaceChip<rarity><index>`, placed by `placeChips`), `WheelArt.layout` wedges and `WheelArt.rank`, `Config.RarityColors` and `Config.Rarities` (Common, Rare, Epic, Legendary), `UI.reducedMotion()` (already honoured by `wheel.kick`). The shimmer is one more layer on the disc's existing ring; it changes no layout.

## Design

**Where.** Every prize disc drawn by `itemDisc` in the Prize Wheels menu: the three cabinet rows' four chips each (up to 12) and the chips riding the wheel face (about 16 to 24 at once on the spin screen). **Not** on: the "Prizes & odds" policy screen (`Menus.openPrizes`; the disclosure stays calm), the reveal card (its own burst by rarity already plays), the Spin and Play buttons, the floor wheel in the Prize Hall.

**One pure module `src/shared/PrizeShimmer.luau`** (no Roblox types, Lune-testable; reads `Config.PrizeShimmer`):
- `PrizeShimmer.params(rarity)` returns `{ period, peak, sweep, stars, calm }` for a tier.
- `PrizeShimmer.phaseOf(index, count)`: a deterministic per-tile phase (golden-ratio spread) so tiles never peak together.
- `PrizeShimmer.sample(rarity, t, phase)` returns `{ ring = 0..peak, sweepAngle = degrees or nil, stars = { alpha, ... } }` at time `t`. Pure and total.
- `PrizeShimmer.flashesPerSecond(rarity)`: peaks per second summed over the ring glint and each star; `PrizeShimmer.MaxFlashesPerSecond = 3` is read from `Config.PrizeShimmer.MaxFlashesPerSecond`.
- `PrizeShimmer.resolve(rarity, reduced)`: with `reduced` true returns the static look (steady ring, no sweep, no stars, no time input).

**One shared driver `src/client/PrizeShimmerDriver.luau`.** One `RunService.Heartbeat` connection for the whole menu, not one thread or tween per tile. API: `Driver.add(disc, rarity, index, count)` returns a handle; `Driver.remove(handle)`; `Driver.pause(bool)`; `Driver.destroy()`. Rules: connects on the first `add`, disconnects when the last handle is removed or the wheel panel closes; updates at most 30 times a second (accumulated `dt`); only writes a property when the value moved by more than 1/255; a destroyed disc is dropped (the `AncestryChanged` of the disc, one connection each, cleared on remove). `UI.reducedMotion()` is read on every `add` and once a second: when it turns on the driver applies `resolve(rarity, true)` to every handle and stops; when it turns off it resumes. Paused while the wheel is turning (`runSpin` calls `pause(true)` from the wind-up and `pause(false)` after the reveal card closes), so the slow-down has no extra effect and the chips riding a moving wheel are not animated.

**What moves on a disc** (only the existing ring and, for Epic and Legendary, up to two drawn stars; no frame behind or over the disc changes size or position, so no layout is touched and the overlap audit stays valid):
1. Ring glint: a `UIGradient` on the disc's `UIStroke` with a short bright band; the driver sets its `Rotation` (the band travels round the ring). Rounded-safe: no clipping rectangle is needed.
2. Ring breath: the stroke's colour lerps toward cream by `ring` (0 to peak).
3. Twinkle: a drawn four-point star (`DrawnIcons`, 14 px on the phone, `ZIndex` just above the disc) at fixed points on the ring edge, alpha 0 to `peak` and back, desynced from the glint. No star covers more than a corner of the item art.

**The exact look per tier** (values live in `Config.PrizeShimmer`; builder may tune within the stated ceilings after the motion review):

| Tier | Ring breath peak | Glint | Stars | Period | Peaks per second (ring plus stars) | Feel |
|---|---|---|---|---|---|---|
| Common | +10% toward cream | none | 0 | 4.0 s | 0.25 | a slow breath; present, never busy |
| Rare | +25% | 1 cool-white band per cycle | 0 | 3.2 s | 0.63 | a clean glint, like glass catching the light |
| Epic | +45% | 1 band, a little wider | 1 star, offset half a cycle | 2.4 s | 1.25 | a glint plus one twinkle, purple-white |
| Legendary | +60% | 1 band, widest, warm gold-white | 2 stars, offsets a third and two thirds of a cycle | 1.8 s | 2.2 | the liveliest tile on the screen, still under 3 per second |

Rarer is stronger in three ways at once (peak, number of events, shorter period), and the rarity still reads without motion (ring colour and pips, so colour and motion are never the only signal).

**Flash-safe rules (the spec asserts each):**
1. At most 3 flashes a second: `flashesPerSecond(rarity) <= Config.PrizeShimmer.MaxFlashesPerSecond (3)` for every tier, and the shipped tiers stay at or under 2.5 (a margin).
2. No full-area flash: effects are confined to the ring stroke (about 2 to 3 px) and the star glyphs; no tile fill, panel, wheel face or screen overlay changes. A tile's changing area is far below the 25 percent of a 10 degree field that the WCAG general flash threshold uses.
3. Peak is at most 0.6 for the ring and 0.8 alpha for a star, and a change from rest to peak takes at least a quarter of a cycle (a smooth rise, never a snap).
4. Tiles are desynced: over a sampled minute the share of visible tiles at peak at any moment is at most 25 percent.
5. Reduced motion: `resolve(rarity, true)` has no sweep, no stars, no time dependence; the driver never connects `Heartbeat` while it is on and the static ring shows the tier colour. Verified live with the `DevReducedMotion` player attribute.
6. No red-flash colours: ring and glint colours are cream and the tier colour only.

**Performance budget (phone).** One connection, 30 Hz. Worst case is the wide list (Daniel accepted 64 on 2026-11-18): at most `Config.PrizeShimmer.MaxAnimated = 64` handles (62 in use: 12 row chips and 50 face chips) and 23 star pairs; per tick one gradient colour write and one rotation write a tile plus the star writes, 0.08 ms measured for 62 tiles, each skipped when unchanged; target at most 0.3 ms per tick on a mid phone, no new `Instance` created after the build of the screen (stars and gradients are made once with the disc), instance count rises by 5 per Legendary disc (a gradient and two stars of two bars), 3 per Epic disc (a gradient and one star) and 1 per other disc (about 160 on the wide list) and `wheellayout.spec` keeps its mini-wheel cap by counting the design instances, not the shimmer ones. Paused while a spin turns. Phone frame rate with the panel open drops by no more than 2 fps (rehearsal `perf` before and after).

**Industry benchmark.** The rarity shine on cards and chests in mobile collection games (Clash Royale card frames, Brawl Stars drops, the glint on Roblox pet-egg and item-shop rarity tiles): a slow, tier-scaled highlight that travels round or across the frame, a sparkle on the top tiers, motion stopped while the player is choosing. This matches the pattern here (a glint plus rarity-scaled twinkles). Cited from the designer's knowledge of those games, not from a page fetched for this pack; a `ui-reviewer` reference capture is a nice-to-have, not a gate.

**Ethics and policy check (`roblox-policy-compliance`, `player-motivation`).**
- Paid random items and a young audience: the shimmer is the same kind of effect on every prize of every tier, so it makes the whole prize list look good, not just the rare ones; it is stronger on rarer tiers, which tells the truth about rarity and does not misdirect (the strength never changes with a wheel's real odds or with how many spins the player made).
- It is not a near-miss device: paused while the wheel turns; nothing added to the slow-down; the pointer, the landing rule and the reveal are untouched.
- No pressure at the purchase moment: the Spin button, its price and the "no shop link on the reveal" rule (S2) are untouched; no countdowns, no "ending soon" glint, no shimmer on a disabled or "Coming soon" wheel (the driver is not given those tiles).
- The "Prizes & odds" disclosure screen has no motion, so the odds text is read without distraction.
- Flash safety above is the child-safety requirement; the review writes a `roblox-policy-compliance` note into `docs/reviews/wheel-prize-shimmer-ui.md`.

## Flash safety (source for the 3 a second limit; card 318, 2026-11-19)
**Standard we follow (read in full on 2026-11-19):**
- WCAG 2.1 SC 2.3.1 "Three Flashes or Below Threshold" (Level A): "Web pages do not contain anything that flashes more than three times in any one second period, or the flash is below the general flash and red flash thresholds." Normative text: <https://www.w3.org/TR/WCAG21/#three-flashes-or-below-threshold>. Understanding page: <https://www.w3.org/WAI/WCAG21/Understanding/three-flashes-or-below-threshold.html> (technique G19 is the "no more than three in any 1 second" route; G176 keeps the flashing area small; G15 is a tool check).
- The definition of "general flash and red flash thresholds" (same document, <https://www.w3.org/TR/WCAG21/#dfn-general-flash-and-red-flash-thresholds>): content passes if there are no more than three general flashes and no more than three red flashes in any one second, or the combined area of concurrent flashes is no more than .006 steradians (25 percent of any 10 degree visual field, about a 341 x 256 px block at 1024 x 768) at typical viewing distance. A general flash is a pair of opposing changes in relative luminance of 10 percent or more of the maximum where the darker state is below 0.80; a red flash is a pair of opposing transitions involving a saturated red (working definition: R/(R+G+B) at least 0.8). Note 4 there: "no tool is necessary" when flashing is at most 3 in any one second.
- How the shimmer meets it: the spec counts the peaks of every shimmer signal (ring, glint, each star) as flashes and fails if any one second window holds more than 3 (`tests/specs/prizeshimmer.spec.luau`, "S6"); the shipped tiers stay at or under 2.5 a second as a margin; colours are cream and the tier tint (no saturated red); the changing area is a 2 to 3 px ring and small stars.

**Reduced motion:** Roblox Creator Docs "Accessibility guidelines" (<https://create.roblox.com/docs/production/publishing/accessibility>) describe the Reduce Motion setting (`GuiService.ReducedMotionEnabled`) as a request for UI motion to be reduced or removed. The driver goes static under it (`UI.reducedMotion()`); the spec samples a long run and finds no moving flash.

**Not confirmed (do not read more into this pack than this):**
- No Roblox statement on a flashing or strobing limit was found. The Creator Docs accessibility page (read 2026-11-19) mentions reduced motion only, with no flash or seizure text. The Community Standards landing page (<https://about.roblox.com/community-standards>) had no flash, strobe or seizure text when read; its `/safety` subpage returned 404, so the individual standards were not read. A search for a Roblox Help Center photosensitivity or "health notice" article found only third-party pages and game descriptions that mention one; Roblox's own page was not retrieved. A Developer Forum answer (<https://devforum.roblox.com/t/a-question-about-using-flashing-images/305298>, seen only as a search summary, not opened) says flashing images are not against the rules but an epilepsy warning is advised; it is a community post, not Roblox policy.
- WCAG is a web standard, not a Roblox rule; we adopt it as the best published threshold and as a child-safety choice. The 2.2 text was not opened (2.3.1 is unchanged there as far as the search results show; not checked).
- The 10 percent luminance and the area routes were not measured: no tool pass (for example the Trace Center PEAT tool listed on the Understanding page) has been run on a recording. The spec proves the per tile rate, not the whole screen: many desynced tiles share a 10 degree field, so the whole-screen case rests on the area route (small ring and star area, at most a quarter of the tiles at peak at once, S4), which is an estimate. A reviewer or Daniel should treat the policy note as non-final until a Roblox source or a PEAT run is added.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-18 in chat: shimmer pauses during the spin; Prizes and odds screen stays calm; sparkle stars on Epic and Legendary; ring glint on all tiles, rarer stronger |
| Built (commit hash) | [x] built 2026-11-17 by `prize-shimmer`; the commit that adds `docs/reviews/wheel-prize-shimmer-build.md` (`git log -1 -- src/client/PrizeShimmerDriver.luau`) |
| Code review (docs/reviews/wheel-prize-shimmer-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | n/a (no economy change) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

Decision on the 604x744 window (card 59b1f8, 2026-11-23): 604x744 is the unscaled Studio window, not a device. The three device shapes (750x381, 401x778, 1032x1375) decide the layout. The verifier records one Common strip at 604x744 as a spot check only. A fault found there only is a Minor.

Per-tile phase (card 59b1f8): the wheel menu passes each tile's place and the tile count to `PrizeShimmer.add`, so the face chips and the strip spread their phases (`prizeshimmer.spec`, source check).

## Files this ticket will touch
- New: `src/shared/PrizeShimmer.luau`, `src/client/PrizeShimmerDriver.luau`, `tests/specs/prizeshimmer.spec.luau` (check names with `git ls-files` before writing).
- Edit: `src/client/WheelMenu.luau` (register discs from `itemDisc` callers: `prizeChip` and the `FaceChip` loop; pause and resume around `runSpin`; remove handles when the panel closes), `src/shared/Config.luau` (new `Config.PrizeShimmer` table only; shared file, claim it, 64 KB so edit by range).
- **`src/client/Menus.luau`: not touched** (it already calls `WheelMenu`; the panel-close hook the driver needs is `WheelMenu`'s own `openPanel`). It becomes touched only if Daniel chooses to shimmer the "Prizes & odds" tiles (Conflict 2, not recommended). Several other packs (`ui-window-family`, `menus-kit-pass`, `progression-without-a-wall`, `cosmetic-perks`, `hud-overhaul`, `daily-gift`) edit `Menus.luau`; `WheelMenu.luau` is also in `wheel-engaging` and `ui-art-and-content`: run `python scripts/agent-claims.py check <owner> src/client/WheelMenu.luau src/shared/Config.luau` before starting.
- Not touched: `Catalog.luau`, `WheelRules`, `WheelService`, `Config.Wheels`, `Net`, any server file.

## Acceptance criteria
- [ ] S1 [spec] `PrizeShimmer.flashesPerSecond(rarity)` is at most 3 for Common, Rare, Epic and Legendary and the shipped values are at most 2.5; the spec also fails if a tuned `Config.PrizeShimmer` raises any tier over 3. (R-0051 flash-safe)
- [ ] S2 [spec] Strength rises with rarity: peak, peaks per second and star count are non-decreasing from Common to Legendary, with Common above zero (every prize shimmers). (R-0051 all prizes, rarer stronger)
- [ ] S3 [spec] `resolve(rarity, true)` has no sweep, no stars and does not depend on time; `sample` is pure (same input, same output) and in range (ring at most 0.6, star at most 0.8). (R-0051 reduced motion)
- [ ] S4 [spec] Desync: over a sampled minute with 24 tiles, at most 25 percent are at peak at any moment; rest-to-peak takes at least a quarter of a cycle. (R-0051 no full-area flash)
- [ ] S5 [spec] `wheel`, `wheelart`, `wheellayout`, `wheelshowcase` and `economy` specs pass unchanged, and `git diff` shows no change in `Config.Wheels`, `WheelRules`, `WheelService`. (R-0051 odds, costs, payouts unchanged)
- [ ] U1 [ui] Every prize disc in the cabinet rows and on the wheel face shimmers at rest at its tier's look in the table; the Prizes & odds screen, the reveal card, the Spin button and the floor wheel show none. (R-0051)
- [ ] U2 [ui] Rarer reads stronger on the recorded beat: Legendary visibly livelier than Common, Rare and Epic in between, without any tile looking like it is flashing as a whole. (R-0051)
- [ ] U3 [ui] One `Heartbeat` connection while the panel is open and none after it closes; no per-tile thread or tween; after 10 open and close cycles the connection count is 0 and the instance count is back to baseline. (perf, cleanup)
- [ ] U4 [ui] Reduced motion on (`DevReducedMotion`): static tier rings, no stars, nothing animates; toggled while the panel is open it stops within 1 s and resumes when off. (R-0051)
- [ ] U5 [ui] Paused while the wheel turns and during the reveal; resumes after. No effect added to the slow-down. (ethics)
- [ ] U6 [ui] On 750x381, 401x778 and 1375x1032: no change in layout (`measure-ui.luau` centres and rects equal the before run), stars stay inside their chip's box and clear of the item name and percentage, 0 unintended overlaps in the audit states, text at least 16 px as before.
- [ ] U7 [ui] Phone frame rate with the wheel list and the spin screen open drops by no more than 2 fps; the driver costs at most 0.3 ms a tick.
- [ ] U8 [ui] `roblox-policy-compliance` note written: same effect on all tiers, stronger on rarer ones, no near-miss device, no shimmer on disabled wheels, flash-safe numbers.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| S1 flash rate ceiling 3 a second | L1 | `lune run tests/run prizeshimmer` (`flashesPerSecond` per tier, and a tuned-config guard) | `scripts/check.sh` output | todo |
| S2 stronger with rarity, Common above zero | L1 | `lune run tests/run prizeshimmer` | check output | todo |
| S3 reduced-motion path, purity, ranges | L1 | `lune run tests/run prizeshimmer` (`resolve(r, true)`, `sample` ranges) | check output | todo |
| S4 desync and smooth rise | L1 | `lune run tests/run prizeshimmer` (24 tiles, sampled minute) | check output | todo |
| S5 odds, costs, payouts unchanged | L1 | `lune run tests/run wheel`, `wheelart`, `wheellayout`, `economy`; `git diff --stat -- src/shared/Config.luau src/shared/WheelRules.luau src/server` shows only the `Config.PrizeShimmer` addition | check output; diff stat in the build report | todo |
| U1 tiles shimmer, excluded screens calm | L4 | `ui-reviewer` motion review (execute_luau property trace via `scripts/studio/filmstrip.luau` on one Common, Rare, Epic and Legendary disc; strip of the list and the spin screen); same on Prizes & odds and the reveal | `docs/reviews/wheel-prize-shimmer-ui.md`, strip sheet and trace JSON | todo |
| U2 rarer reads stronger (recorded beat M1) | L4 | `filmstrip.luau` trace plus `screen_capture` run plus `filmstrip-sheet.mjs`; the review says what the strip suggests but cannot prove (about 1 frame a second, blind to the first 0.7 s, cannot judge feel); the 1.8 s and 2.4 s cycles are checked from the property trace, not the strip | strip sheet and trace in `docs/reviews/` | todo |
| U3 one connection, cleanup | L4 | execute_luau counts the driver's handles and the `Heartbeat` connection (a debug getter on the driver) over 10 open and close cycles, and counts descendants before and after | trace JSON | todo |
| U4 reduced motion, live toggle | L4 | set `DevReducedMotion` on and off with the panel open; trace shows ring values static, stars absent | trace JSON and notes | todo |
| U5 paused while spinning | L4 | trace sampled across wind-up, slow-down, reveal | trace JSON | todo |
| U6 layout unchanged on three devices | L4 | `scripts/studio/measure-ui.luau` before and after; `scripts/studio/overlap-audit.luau` (`ONLY = "Menus"`) | `docs/reviews/wheel-prize-shimmer-ui.md` | todo |
| U7 phone frame rate and tick cost | L3 | rehearsal `perf` with the panel open before and after; driver tick timed in the trace | perf JSON | todo |
| U8 policy note | review | `roblox-policy-compliance` skill read against the built effect | `docs/reviews/wheel-prize-shimmer-ui.md` | todo |
| Whole card | gate | `scripts/check.sh` clean; `code-reviewer` (Sonnet, Risk normal) | `docs/reviews/wheel-prize-shimmer-code.md` | todo |

Studio need: one short stretch (at most 5 minutes) after the build for the motion review only (U1 to U7), under `studio-lock.py`. No computer-use input: Daniel is gaming on the same machine; everything runs through `execute_luau` (open the panel with the dev command or the client module, set `DevReducedMotion`) and `screen_capture`, never mouse or keyboard control of the desktop. Run `scripts/check.sh` before the stretch.

## Hand-off
- Done: `PrizeShimmer`, `PrizeShimmerDriver`, `Config.PrizeShimmer`, `prizeshimmer.spec`, `WheelMenu` edits; S1 to S5 pass; U3, U4, U5 checked in Studio; three captures in `docs/ui/wheel-prize-shimmer-built-*.png`. Detail and deviations: `docs/reviews/wheel-prize-shimmer-build.md`.
- Daniel's decisions, 2026-11-18, after the code review: prize chips added to the phone-landscape (short) list as a 2 x 2 grid beside the pie with no percentages (the shimmer shows at every size); the shimmer stays paused during the spin and the reveal and the Prizes and odds screen stays calm; `MaxAnimated` 64 accepted. Built in the fix commit; layout rows in `wheellayout.spec`.
- Unverified: U1 and U2 judged on the strip (`docs/reviews/wheel-prize-shimmer-filmstrip-750x381.png`) by the reviewer, U6 `overlap-audit` and `measure-ui` runs, U7 fps, U8 policy note.
- Files held: none (claims released after the commit).
- Next session needs: this pack; `src/client/WheelMenu.luau` `itemDisc`, `prizeChip`, `spinWheel`, `runSpin`; `docs/testing.md` "Filmstrips"
- Outstanding items: see the last section of the build note.

## Verdict
Ready to approve with three small decisions: a safe, uniform shimmer on every prize tile, stronger on rarer tiers, built as one pure module plus one shared driver, with no change to odds, costs or payouts.
1. Flash safety is enforced by a spec (at most 3 flashes a second, shipped at 2.2 at most, ring and stars only, no full-area flash, static under reduced motion), and the "a prize wheel never pulses" rule is relaxed for the prize tiles only; the Spin button, the reveal, the floor wheel and the odds screen stay calm.
2. The motion can only be judged on a recording, so it needs one short Studio stretch after the build, with no desktop input; the strip cannot prove how it feels, so Daniel's own look at it in Studio is the final call.
3. The build touches `WheelMenu.luau` and `Config.luau`, not `Menus.luau`, so it can run beside the other packs that edit `Menus.luau`; check claims on `WheelMenu.luau` and `Config.luau` first.

## Daniel to approve
- [ ] Shimmer on every prize tile in the cabinet rows and on the spin wheel face, strength by tier as in the table (Common 0.25, Rare 0.63, Epic 1.25, Legendary 2.2 peaks a second). Recommend yes.
- [ ] The relaxed rule: prize tiles may shimmer; the Spin button keeps its approved halo only; paused during the spin and the reveal. Recommend yes.
- [ ] Decisions in Conflicts below (3 at most).

## Conflicts for Daniel
1. **Pause during the spin?** Recommended: yes, tiles are still while the wheel turns and during the reveal, then resume (keeps the slow-down free of any extra effect, which the ethics check requires and which is cheaper). Alternative: shimmer keeps running on the turning face (livelier, but near-miss risk and about 20 extra moving writes).
2. **Prizes & odds screen?** Recommended: no motion there (it is the policy disclosure; keeps `Menus.luau` untouched). Alternative: the tiles there shimmer too, which touches `Menus.luau` and the odds text sits beside moving art.
3. **Sparkle stars on Epic and Legendary, or ring only?** Recommended: stars (they are what makes a top tier look worth winning, and they stay inside the flash ceiling). Alternative: ring glint only, simplest and safest, but Epic and Legendary then differ from Rare by brightness alone.

## Proposed docs/design.md changes
Once approved: in the wheel section, replace "a prize wheel never pulses" with "a prize wheel's prize tiles shimmer, stronger on rarer tiers, at most 3 flashes a second, ring and stars only, still under reduced motion and while a spin turns; the Spin button halo is the only other pulse." Add the flash-safe rules above as a standing rule for any shimmer. (`docs/ui/hud-doors.md` Decision 5 notes the exception by reference.)

## Trello description (paste-ready)
Prize tiles shimmer in the spin menu (R-0051). Every prize disc in the wheels list and on the wheel face glints at its tier's strength (Common gentle breath, Rare glint, Epic glint plus 1 star, Legendary glint plus 2 stars).
Flash-safe: at most 3 flashes a second (spec), ring and stars only, no full-area flash, static with reduced motion, paused while the wheel turns.
No change to odds, costs or payouts (wheel and economy specs unchanged).
Build: new `PrizeShimmer` (pure) and `PrizeShimmerDriver` (one Heartbeat), edits `WheelMenu.luau` and `Config.PrizeShimmer`.
Verify: recorded motion beat (filmstrip trace plus sheet), three-device layout check, policy note.
Pack: `docs/cards/wheel-prize-shimmer.md`. No mockup (motion card).
