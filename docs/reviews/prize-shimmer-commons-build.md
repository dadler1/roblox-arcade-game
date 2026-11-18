# Prize shimmer: Common and Rare tiles (R-0051 follow-up), build note

Owner `prize-shimmer-commons`, tiny-fix lane, no pack. **Not looked at in the engine** (the Studio lock was held by another session and no computer-use input is allowed); visibility is proved by numbers in `tests/specs/prizeshimmer.spec.luau`, and the next verifier must record the new 15 fps strips.

## Why
The verifier (`ui-wave-1118-reverify.md`, R-0051) saw Epic and Legendary move and nothing on Common and Rare: their ring breath (10 and 25 percent towards cream on a 2 to 3 px ring) is not visible, and they had no star. The stars are what reads.

## What changed (files: Config.PrizeShimmer only, PrizeShimmer.luau, the spec; the driver and WheelMenu are untouched, the driver already builds one star per entry in `tier.stars`)
| Tier | period | ring peak | glint | star peak | peaks a second (ring, glint, stars) | was |
| --- | --- | --- | --- | --- | --- | --- |
| Common | 4.8 s (was 4.0) | 0.20 (was 0.10) | none | 0.40, one star (new) | 0.42 (was 0.25) | no star |
| Rare | 3.6 s (was 3.2) | 0.30 (was 0.25) | 0.45 | 0.55, one star (new) | 0.83 (was 0.63) | no star |
| Epic | 2.4 s | 0.45 | 0.55 | 0.70, one star | 1.25 | unchanged |
| Legendary | 1.8 s | 0.60 | 0.60 | 0.80, two stars | 2.22 | unchanged |

Ceiling 3 a second and the 2.5 margin hold on every tier (worst 2.22). At most one flash per star per cycle (at least 1.8 s). Stars and ring only, no fill change, reduced-motion path, pause during a spin and cleanup on close are the driver's and are unchanged (`ensureParts` just makes one more star for Common and Rare).

## Visibility, measured on the samples the driver draws at 15 fps over a minute (`PrizeShimmer.visibility`, floors in `Config.PrizeShimmer.Visible`)
| Tier | amplitude (peak minus rest) | on screen (star alpha at least 0.2) | longest unbroken run | biggest frame step | strength (amplitude x share) |
| --- | --- | --- | --- | --- | --- |
| Common | 0.40 | 40 percent of the time | 29 frames (1.9 s) | under 0.35 of the amplitude | 0.159 |
| Rare | 0.55 | 47 percent | 26 frames | same | 0.259 |
| Epic | 0.70 | 53 percent | 19 frames | same | 0.369 |
| Legendary | 0.80 | 56 percent | 15 frames | same | 0.447 |
Floors: amplitude 0.35, share 0.25, run 6 frames, step 0.35. The spec asserts every tier clears them, that strength, ring peak, star peak and peaks a second are each strictly higher tier by tier, and that a tuned Common star of 0.05 fails the floors. The Common star at its peak is a cross at 40 percent over the disc art, about as visible as the Epic star the verifier called "smaller, fainter" at 70 percent; whether 40 percent is enough on a phone is the open question below.

## The one surprise: desync (spec S4) needed periods that repeat
With stars on all 24 tiles, the old S4 check ("at most 6 of 24 tiles with a star at 95 percent of its peak at once") failed (7 or 8). Nudging periods only passed by luck at t = 0 and failed from other start times, because tiers with unrelated periods drift through every alignment. Fix: the four periods are multiples of 1.2 s (4.8, 3.6, 2.4, 1.8), so the whole venue pattern repeats every 14.4 s and the spec's minute sees every alignment; a new optional `phaseShift` per tier (Common and Rare 1/12 of a cycle) puts the tiers' peaks apart. Worst 6 of 24 stars and 5 of 24 rings at the top at once (limit 6), 11 and 12 of 62 (limit 15). The spec also asserts each period divides 14.4 s and that samples repeat after 14.4 s, so S4 holds at any start time for the 24 and 62 tile mixes. The criterion itself is unchanged. The star margin is zero (6 of 6): a different mix of tiers per card can exceed it, as before.

## Self-review
Flash rate math: events per tier over period, checked by S1 (worst 2.22). Reduced motion: `PrizeShimmer.resolve(reduced)` still returns the static look and the driver hides stars, untouched. Cleanup: no new connections or instances beyond one star per Common and Rare tile (inside the 64 tile cap, about 3 instances each). Odds, costs, payouts: not touched (`lune run tests/run wheel` 1,235 checks and `economy` 411 checks, 0 failed).

## Leftovers (each a line for the PO to turn into a Backlog card)
- Next verifier: record the Common and Rare tiles at 15 fps in the spin menu (phone and desktop) and say whether the 40 and 55 percent stars read; if not, raise `starPeak` and `StarSize` per tier (the spec's floors and S4 will tell what room is left).
- S4 star margin is 6 of 6 on the 24 tile mix: a per-tile phase that knows the tile count (the driver gets no `tiles` from `WheelMenu`, so it uses golden-ratio phases of an unknown total) would give real headroom; needs `WheelMenu` to pass counts.
- Daniel's own look in Studio Play (Backlog 298, Needs Human) is still open.
