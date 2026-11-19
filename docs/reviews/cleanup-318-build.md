# Build note: card 318, R-0051 flash-safety source (cleanup-318, 2026-11-19)

Offline only: no Studio, nothing pushed, published or saved. Requirement R-0051 stays `built`; the open criterion now has a source and a measured spec, with the gaps below stated.

## What changed
| File | Change |
| --- | --- |
| `docs/cards/wheel-prize-shimmer.md` | New section "Flash safety": sources with URLs, how the shimmer meets them, and a "Not confirmed" list |
| `src/shared/PrizeShimmer.luau` | One header comment naming the source (WCAG 2.1 SC 2.3.1) |
| `tests/specs/prizeshimmer.spec.luau` | New block S6 (below) |

`src/shared/Config.luau` untouched, as told.

## Sources (read in the built-in browser on 2026-11-19)
- Confirmed: WCAG 2.1 SC 2.3.1 normative text and the definition of the general and red flash thresholds, <https://www.w3.org/TR/WCAG21/>; Understanding SC 2.3.1, <https://www.w3.org/WAI/WCAG21/Understanding/three-flashes-or-below-threshold.html>. The 3 a second limit, the 25 percent of a 10 degree field area route, the 10 percent luminance definition and the saturated red working definition are quoted from there.
- Confirmed: Roblox Creator Docs "Accessibility guidelines" covers Reduce Motion (`GuiService.ReducedMotionEnabled`); it has no flash, strobe or seizure text.
- **Not found, not confirmed:** any Roblox rule or guidance on a flash limit. The Community Standards landing page has no such text; its `/safety` subpage is a 404; no Roblox Help Center photosensitivity article was retrieved (only third-party pages mention a "health notice"). A Developer Forum answer was seen only as a search summary and is community opinion. The pack says so; no Roblox citation or quote was invented.
- WCAG 2.2 was not opened. The `roblox-policy-compliance` skill has no flashing guidance (grep found none).

## Spec S6 (`lune run tests/run prizeshimmer`: 26,285 checks pass, 0.2 s)
- Measured rate, independent of `flashesPerSecond`: samples `PrizeShimmer.sample` at 240 Hz over 28.8 s (two repeats of the venue pattern), takes the peaks of the ring, glint and every star, merges coincident peaks, and fails if any closed one second window holds more than 3 events (and more than the 2.5 shipped ceiling). Runs for every rarity and checks the result does not depend on phase.
- A guard: Legendary retuned to a 0.9 s period must measure over 3 (it does).
- Reduced motion: `resolve(rarity, true)` sampled over the same run at three phases has no ring or glint peaks, no stars, no sweep, so no moving flash.
- `scripts/check.sh --summary`: 221,409 checks, 0 failed, all passed.

## Open (not done here)
- The per tile rate is proven; the whole screen is not. Many desynced tiles share a 10 degree field, so that case rests on the area route (2 to 3 px ring, small stars, S4's at most a quarter of tiles at peak). It is an estimate. Neither the 10 percent luminance test nor a PEAT run on a recording was done. A card for it would belong to the verifier lane; the pack tells readers to treat the policy note as non-final until then.
- A Roblox statement, if Daniel or the PO can find one (for example in the Creator Dashboard policy pages), would replace the WCAG-only basis.
