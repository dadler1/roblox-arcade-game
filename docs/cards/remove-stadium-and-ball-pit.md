# Card pack: remove the stadium and the ball pit for launch

Requirements: R-0068 (stadium), R-0075 (ball pit). Ticket T1 of the public launch plan. Lane: venue. Risk: medium (server start path, venue at run time, no save data, no remotes). Builder: Sonnet. Code review: one short review (`docs/reviews/remove-stadium-and-ball-pit-code.md`). Studio: one short check stretch.

## Status
| Step | Done |
|---|---|
| Designed (this pack, PO 5) | [x] |
| Approved by Daniel (plan, 2026-11-30) | [x] |
| Built | [x] |
| Code review | [ ] |
| Studio check and captures | [x] numbers pass; captures show only the HUD (`reports/2026-11-30-remove-stadium/report.md`) |
| Close-out cards | [ ] |

## Summary

Daniel, 2026-11-30: "I want the stadium removed for now. Its redundant since the mog battles are not in right now." And: "remove the ball pit for now. it doesn't look like a real ball pit". Both removals are for now. The code stays and one switch brings each one back (game-design preference: small removals use a config switch).

## Acceptance criteria

1. Stadium. With `Config.AuraBattles.Live = false`, the server does not build or dress `MogArena` (`VenueV2.buildArena`, `ArenaDress.dress`, `Venue.addMogArena`). At start it moves a saved `MogArena` model to `ServerStorage` (not `Destroy`). No `MogArena` stays in the Workspace.
2. The floor where the arena pit was is closed: a plain floor in the zone floor material covers the hole. A player walks over it and does not fall. The `AuraArenaClosed` wall from `MogService.closeArena` goes away, because no arena mouth exists.
3. Arena crowd (`ArenaCrowd`, `CrowdPlan` fans), arena signs (`MogSigns`), `ScreenMirrors`, `CameraDirector` arena spots and arena audio beds do not start when the arena is off. No console error or warning comes from a missing arena.
4. Ball pit. A new switch `Config.BallPit.Enabled = false` (comment cites R-0075). With it false, the server moves `Workspace.Venue.BallPit` to `ServerStorage` at start, skips `BallPitBuild.ensure` and does not count visits (`BallPitService`). The client `BallPit` builds no balls. The Party Room floor under the old pit is clean and walkable.
5. With each switch on, the old behaviour comes back (specs that exist pass with the switch on).
6. Rehearsal: the adapter rows for the arena and the ball pit report "skipped (R-0068)" and "skipped (R-0075)", not fail. First-hint and first-steps paths that point at the arena or the ball pit skip them.

## Files (expected, the builder confirms)

`src/shared/Config.luau` (only the `BallPit.Enabled` line), `src/server/VenueV2.luau`, `src/server/Venue.luau`, `src/server/ArenaDress.luau`, `src/server/MogService.luau`, `src/server/BallPitService.luau`, the ball pit build module, `src/client/BallPit.luau`, `src/client/ArenaCrowd.luau`, `src/client/MogSigns.luau`, `src/client/ScreenMirrors.luau`, `src/client/CameraDirector.luau`, `src/client/AudioBeds.luau`, `src/shared/FirstSteps.luau` or `FirstHint` if they point at the arena, `tests/adapters/rehearsal.luau`, one new spec `tests/specs/venue-removals.spec.luau`.

Shared file rule: `Config.luau` is also needed by T3 (`pets-only`). Claim it, make the one-line edit early and commit this card soon after. Do not touch `Catalog`, `CosmeticService`, `ProfileSchema`, `AuraChip`, `DoorLayout`, `AuraLayout` or `Menus` (T2 and T3 own them).

## Test plan

| AC | Layer | Test | Evidence |
|---|---|---|---|
| 1, 3, 5 | L1 | `venue-removals.spec` checks the switch logic (pure helpers decide build or skip) | check output |
| 4 | L1 | same spec, ball pit switch | check output |
| 2, 4 | L3 | one Studio stretch: no `Workspace` `MogArena` or `BallPit`, a raycast down hits floor over the old pit and over the Party Room spot, console clean | report in `reports/2026-11-30-remove-stadium/` with 2 captures (lobby, Party Room) |
| 6 | L3 | rehearsal rows skip (the PO runs the full rehearsal at the end) | final rehearsal table |

## Notes

- Studio: take `studio-lock.py acquire t1 --wait 600`. Rojo is often not connected; the fallback is `scripts/studio/README.md` step 5. Never require DataService from a Server `execute_luau` call.
- The venue in the place file changes only at run time (the model moves to `ServerStorage` in a play session). Do not save the place. The PO saves it at the end.
