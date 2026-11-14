# R-0043 P4 build: presentation data and the sweep drift shot

Owner `aura-clash-p4`. Data only: no client or server script changed. Not built in Studio.

## What changed
| File | Change |
| --- | --- |
| `src/shared/ClashShowcase.luau` (new) | The presentation table. Beats `entrance` (1.4 s), `roundResult` (1.5 s), `finisher` (2.5 s), each as long as the fixed beat it rides on (read from `Config`). Hat, Back, Pet play on the entrance; Emote plays its round-win flourish on `roundResult` and its Signature on `finisher`. Each kind x rarity gives `layers` (cumulative where the spec says "+"), `effect` (the last layer), `at`, `seconds`. `Default` for an unknown kind or rarity. `effectFor(kind, rarity, beat, id)` returns a fresh copy, or nil on a beat the kind doesn't play (a hat at the finisher) and always nil for `sweep` or any unlisted beat. |
| `ClashShowcase.ById` | Empty. `ById[id] = { [beat] = { layers, at, seconds } }` is looked up first for R-0046 (per-move effects); the answer is clamped to its beat, and a `sweep` entry is ignored. |
| `src/shared/MogShots.luau` | New beat `MogShots.SweepBeat = "sweep"` with a `sweep` shot (and `sweepPortrait`): a slow crane rise of the two-shot over `StopWindowSeconds` (3 s), 1.6 studs, Sine InOut, fixed field of view, no shake. In the casual, casualShort and stage sets, plus an over-the-shoulder version in `singles`. `calm = "auto"` gives a still end pose (`sweepCalm`, hard cut) for Calm. New `MogShots.sweepShot(setId, mode, options)`: Full returns the drift, Calm its still, Off nil. `CasualBeats` is unchanged (only a Timing Clash plays the sweep). |
| `src/shared/Config.luau` | `Config.AuraClash.Showcase`: `EntranceSeconds`, `RoundResultSeconds`, `FinisherSeconds` (from `MogCutscene` and `Mog`) and `SweepDriftDistance` 1.6. |
| `tests/specs/clashshowcase.spec.luau` (new, 402 checks) | Beat lengths equal the real shot-beat lengths; every kind x rarity x its beats resolves inside its beat; rarity ramps; fallback; nothing in the sweep (any kind, rarity, beat, id); `ById` seam overrides, clamps, restores; the drift exists for Full in every set, Calm gets a still, Off nothing; portrait variant; the avatars' inner edges stay outside the meter strip (|x| >= 0.49 of the half-width at 750x381) over the whole drift on the 18-stud ring and the 42-stud stage. |

`mogtimeline.spec` asserts nothing about shots that changed, so it is untouched. `mogshots.spec` (turn rate, FOV, distance, pair fit, Calm stills) now samples the new shots too and passes.

## Decisions
- The drift is vertical (a crane), not sideways: the pair-fit pulls the camera back along Z only, so a lateral drift pushed one contestant past the frame edge on the wide ring and failed `mogshots.spec`. Height keeps the framing and the avatars at the screen edges.
- Effect ids (for the client build in P6/P7): `BackSpotlight`, `ThemeSparkle`, `BackFlare`, `FloorRingBurst`, `PetHop`, `PetTrail`, `PetTrick`, `PetLap`, `HatGlint`, `PlaqueEdge`, `PlaqueFrame`, `PlaqueGoldFrame`, `CrownPop`, `Emote`, `SparkleBurst`, `RarityConfetti`, `SpotlightSweep`, `CannonTrailColour`. The Common-tier names the spec's "free default" emote as `Emote`.
- Not in the table (not cosmetic kind x rarity): variety crowd reaction, highest-rarity crowd colour, Perfect sign, set sign, cannon. They need no rarity row; P5/P6 can add them beside the table.

## Not verified
- No Studio run: how a drift looks, and whether the avatars clear the strip on the real ring, is checked only by projection in Lune (chest +/- 1 stud, 16:9-ish 750x381 aspect, seat 1 view).
- `singles` (in-place fallback) has the opponent near the middle of the frame; the strip rule is a ring/stage rule and is not asserted there.
- Spectator and `Off` need no shot: the director must treat `sweepShot(..., "Off") == nil` as "leave the camera" (P6/P7 wiring).
- The sweep shot is not yet in any `MogTimeline` plan; P6/P7 plays it at sweep start for `StopWindowSeconds` and may cut it early on an early close.
