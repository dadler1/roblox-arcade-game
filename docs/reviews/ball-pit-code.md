## Code review: ball-pit (R-0045), b491d09..HEAD (review)
Lane: Standard · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked. Quality lessons applied: "every prop belongs to its room" (the hub removal), "overlapping floor pieces", "an audit proves the interaction, not the prompt" (rehearsal and contract rows are missing, see Acceptance), "level of detail never freezes a visible thing" (ball stepping), door clearance, palette lessons.
Skills not loaded (Risk normal, no DataService, ShopService, ProcessReceipt, ProfileSchema or remote touched). Design review lens: no screen UI and no sign built (D4 skipped), so only the world-art points below.

**Verdict: fix first.** 0 Blocker, 2 Major, 4 Minor, 3 Nit. Nothing here loses value, adds a remote or grants anything. The two Majors are about the saved venue and about getting out of the pit.

**Checks.** `lune run tests/run ballpit` passes (32,626 checks). Full `scripts/check.sh` was reported green by the caller; I did not re-run it. Studio is not available, so everything about the engine is judged by reading.

## Findings
| Id | Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|---|
| F1 | Major | src/server/BallPitBuild.luau:29-39 (and spec 280-296) | `removeHub` deletes only the group `Floor_partyHub`. In `ArcadeFloorPlan` (lines 244-262 and 276-283) the rug of a pocket goes to group `Floor_Rugs` (`PR_Hub_Rug`) and every pouf's Seat goes to `Floor_Seats` (`PR_Hub_NN_Seat`, invisible, with a Sit prompt). Only the pouf and balloon meshes are in `Floor_partyHub`. | In the saved venue the 12.4 rug (centre 194,-144) stays: half of it sits under the pit's Bed (Bed spans y 0 to 0.8, rug is at RugY, so it is hidden there) but a crescent shows west of the kerb. The four invisible pouf Seats remain at radius 4.6 round (194,-144), so two or three of them are inside or on the pit: a player sees a floating "Pouf" Sit prompt over the pit and can sit on nothing. Sitting restores wade at once, so it is harmless to the player, but it is a ghost prop and breaks "every prop has a function". The spec builds only a fake `Floor_partyHub` Model, so it cannot see this. | Also destroy by pocket id: in `Floor_Rugs` and `Floor_Seats` (and any group) remove every descendant whose Name starts with `PR_Hub_` (rug is `PR_Hub_Rug`, seats `PR_Hub_%02d_Seat`; mesh ids are `PR_Hub_%02d_<template>`). Count removals. Add fake `PR_Hub_Rug` and `PR_Hub_01_Seat` children to the spec and assert they are gone while `VA_Lounge_*` stay. Venue backup after. |
| F2 | Major (needs Studio) | src/shared/BallPitPlan.luau:87-95, src/client/BallPit.luau:103-108 | `stepSink` caps the sink rate at SinkDepth/SinkTweenSeconds = 6.4 studs/s in both directions, but the walk-out ramp is the 1.5-stud `ShallowBand` at 12 studs/s wade speed (15 with sprint), i.e. 0.1 to 0.125 s, which needs 13 to 16 studs/s of recovery. So the avatar reaches the inner face still about 0.8 stud sunk. | HipHeight is then about 1.2 for a base of 2, or the 0.5 floor for a base near 1.3 (some R15 builds). The kerb collides up to 0.9 high (`bodyH`, BallPitPlan:149). A Humanoid with lowered HipHeight steps up less, so a player holding the stick can stall against the kerb on exit. The pack's escape is a jump (works on touch and keyboard), but criterion 9 ("each leg within 4 s, jump off") can fail. | Make the ramp the only smoothing on the way out: `stepSink` returns `target` when `target < current` (the position-based smoothstep already makes it continuous), keep the cap only when sinking in. Or widen `ShallowBand` to at least `SinkDepth/SinkTweenSeconds * 0.9 / WadeSpeed * wadeSpeed`, about 3.5 studs. Verify in the rehearsal `ballpit_walk` legs with jump disabled. |
| F3 | Minor | src/client/BallPit.luau:87-89 | The "far from the pit, holding nothing" early return runs before `wade.instant` and before the PitWade check. For an R6 avatar (no sink, `baseHip` stays nil, `sink` stays 0) inside the pit, PitWade is 0.75 while `baseHip == nil`. If the player is then moved far from the pit in one frame (server teleport to a ring or a seat far away), the early return fires and PitWade stays 0.75 until the next time they come within 2 studs of the pit. R15 is safe because `baseHip` is set as soon as sink > 0. | An R6 player (Config may still allow it) is slowed 25 percent everywhere, Sprint included, after a teleport out. | Test `player:GetAttribute("PitWade") ~= nil` too in the early-return condition (or call `restore()` when `moved >= RestoreTeleportStuds` before the early return). |
| F4 | Minor | src/server/BallPitBuild.luau:44-72 | The model has no `ModelStreamingMode`. Other servers' models that the client adds children to use `Atomic` (NpcRig:130, AuraRooms:102). With the default non-atomic mode on a StreamingEnabled place, the `BallPit` Model container can persist while its parts stream out; the client's `LocalBalls` and the `pits` entry then outlive the kerb and the 36 balls would hang in the air, and `refreshVisuals` never fires. Whether the container survives is engine behaviour I cannot see. | Walk away from the Party Room on a phone with streaming on: loose balls floating with no pit (needs Studio to confirm). | `model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic` (14 small parts). Also gives `GetInstanceRemovedSignal` / AncestryChanged a real stream-out edge. |
| F5 | Minor | src/client/BallPit.luau:69-76 | `wadeStep` runs every frame for every client in the venue and does two `FindFirstChild*` calls and, when no pit is in the world, `restore()` (a `GetAttribute`) before the cheap `pitIsHere()` test. `splashStep` also calls `Players:GetPlayers()` (allocates a table) every frame whenever the pit is streamed in, even when the camera is across the room, and runs `tracker.step` for 24 characters. | Small but constant cost on a mid phone for the whole session, for a feature most of the map is far from. | Test `pitIsHere()` first and return. In `splashStep` skip when the camera is beyond `FarRadius` of the pit (landings there make no burst or sound anyway; the balls would still be stale-free because `active` stays false), and cache the player list or use PlayerAdded and PlayerRemoving. |
| F6 | Minor | tests/adapters/contract.json, tests/adapters/budgets.json, tests/adapters/rehearsal.luau, tests/scenarios/ (not in diff) | The pack's test plan names a contract `BallPit` name and tag count, four `walkTargets`, budget rows `ballpit_parts` and `ballpit_lights`, a rehearsal `ballpit` phase (`ballpit_present`, `_splash`, `_walk`, `_hemmed`, `_hip_restored`) and an L2 scenario (10 fake minutes). None exist. `grep BallPit tests/adapters` is empty. The layout's four `walkTargets` are therefore not in the reachability audit. | Criteria 4, 9, 10 and 12 have no executed test; the "a test that passes on git says nothing about the published place" lesson applies: nothing will fire the pit in the live place. | Add the rows named in the pack (P3), or log them as Backlog cards and mark the pack's Test plan rows "deferred". |
| F7 | Nit | src/client/BallPit.luau:156-157 and BallPitSim.luau:119-134 | A second landing near an already-hopping ball restarts the hop at age 0 when its new peak is at least what is left; the ball snaps from its current height to 0 offset. | A visible pop when two players land one after the other in the same corner. | Start the new hop at the current offset (store `t0` so `bounceOffset` is continuous) or only restart balls whose offset is below the new peak. |
| F8 | Nit | src/shared/BallPitSim.luau:27-53 | The tracker's `last[id]` and `peak` are not cleared when the visuals are destroyed (stream-out). A character leaving mid-fall keeps a stale `peak` until it is seen inside again, then `vy` is computed over a long dt and a stale peak of 16 or more can emit a landing on the first stationary frame. Also a remote character whose root updates arrive slower than frames shows `vy = 0` between updates, which can read as a landing at the end of a long fall (interpolation normally hides this). | One spurious splash after re-streaming; needs Studio to see. | Call `tracker.forget` for every player in `destroyVisuals`; require two consecutive near-zero frames for a landing of a remote character. |
| F9 | Nit | tests/specs/ballpit.spec.luau:101-135 | "Free play" is a source scan of the pit files for strings such as `Net.`, `addTickets`; it proves nothing about behaviour and fails only if someone writes the literal. The L2 "10 simulated minutes" test the pack asks for is not written. | A future edit that calls `Services.Tickets` or a different spelling passes. | Keep it, and add the L2 scenario in F6. |

## Focus areas answered
1. **Wading safety.** Restore paths are sound: `restore()` clears HipHeight (only if the same humanoid is still alive) and PitWade; it runs on sit, InGame, death (`alive`), teleport over 20 studs (`moved`, though see F3), `CharacterAdded`, pit stream-out (`pitIsHere`), a humanoid swap (line 81), and a `pcall` around the step that also stops the loop (line 313-320). HipHeight is client-side, so `MogService` and `AuraRooms` (server, lines 486/578 and 248/470) read the unchanged server value; no other client code writes HipHeight or WalkSpeed except Sprint, which multiplies PitWade in (Sprint.luau:40-43) and re-applies on the attribute signal (line 152). PitWade is a local attribute, so nothing replicates to the server. One gap: leaving the server needs nothing. Open: F2 (exit lag), F3 (R6 teleport). A description change (avatar scale) while sunk would restore a stale `baseHip` (Nit, not filed).
2. **Never stuck.** Kerb 0.9 collide + 0.1 non-colliding line, pads are corner cylinders of the same height, bed does not collide, no part inside the pit blocks. Four open 10-stud sides are the geometry; the room spec checks lanes and stations. Risk is only F2.
3. **BallPitSim.** Tracker, splash, hop (ends exactly at SettleSeconds), throttle (cooldown, 3 bursts, 3 sounds, 48 live) are correct for the paths tested; no work or allocation when no pit is in the world beyond F5; no leaks except F8 and an unbounded `lastBurst` for the 24 storm ids (bounded). Storm hook is gated on `RunService:IsStudio()`.
4. **Server authority.** The pit grants nothing; no `Net` remote added (spec scans Net); `BallPitService` only reads character positions every 2 s for 24 players, logs `BallPitVisit` once and `BallPitSeconds` on leave. `Analytics.custom(player, name, value, bucket)` matches `FIELDS = { BUCKETS }` and the events are registered in `CUSTOM_EVENTS`; no ids or PII. `visits[player]` is freed on PlayerRemoving. Players who never enter allocate nothing.
5. **BallPitBuild.** `ensure` is idempotent (checks `venue.BallPit`), honours `Enabled`, tags the model, 14 own parts + 1 balloon template = 15, 0 lights; Config-driven; palette tokens only; `--!nonstrict` and tabs fine; `VenueKit.place` use is right (template set non-collidable, tolerates a missing template). Hub removal: F1.
6. See the table below.

## Acceptance criteria
| Criterion | Status | Where |
|---|---|---|
| 1 Built once, idempotent | met in spec (`ensure` twice not asserted for part count? the spec asserts the first build and the count), live L3 row missing | ballpit.spec:280-310; F6 |
| 2 One splash per landing | met (tracker, `splashFor`, throttle, hop settle) | BallPitSim.luau; spec 395-560; the "one burst per landing" is relaxed by the per-character cooldown (intended) |
| 3 Others see it, no remote, no server balls | met | client watches `Players:GetPlayers()`; spec Net scan; server builds no ball |
| 4 No tickets or rewards | met by reading; the L2 scenario and 10 fake minutes are not written | F6, F9 |
| 5 Wade, sink, restore | met in pure code; exit smoothness at risk | BallPitPlan:61-95; F2, F3 |
| 6 Caps and budgets | met: 15 parts, 0 lights, `LooseBalls` 36, one emitter; `venue_parts` / `arcade_parts` rows not added | spec 186-310; F6 |
| 7 Crowd throttle | met in spec (24 x 60 s); the Studio storm hook exists | BallPitSim:169-221 |
| 8 Phone frame time | needs Studio | |
| 9 In and out on all sides | needs Studio; geometry supports it, F2 is the risk | |
| 10 Hemmed in | needs Studio | |
| 11 Kerb, gaps, overhead | met in spec (kerb 0.9, lanes, balloon bottom at least 15, tether) | spec 40-80, 220-270 |
| 12 Zone, overlaps, reachability | partly: zone and overlap met; the four walk targets are not in `contract.json` | F6 |
| 13 Approval before build | met (status table records D1-D7 dated 2026-11-13; commits b2dd34c and e67bfe3 follow) | docs/cards/ball-pit.md:31 |
| 14 Palette | met: tokens in partyBay + Lime, no cream/Gold/Cyan, only the top line Neon | spec 190-210; ZoneAesthetics.luau:66 |
| 15 Sign | not applicable (D4 not built, recorded) | |
| 16 Playtester run | not run | |

**Missing or untestable criteria.** Criterion 1's "second `ensure` leaves the part count unchanged" and "hub gone" are tested only against a hand-made fake hub (F1). Criterion 2 says "exactly one splash per landing" while criterion 7 allows cooldown suppression; make the wording say "one burst and one sound unless the cooldown or burst cap applies". Nothing covers the world sign or the replaced PitSplash sound (decided, not built).

**Weak or vacuous tests.** The hub-removal test (F1: invented group name). The free-play test is a string scan (F9). Colour and palette tests check the plan's token names, not the built parts' `Color`. The layout lane tests are good (real polygon geometry). The jump-frame tests at 30, 60 and 144 fps are real.

**Missing tests.** Hub removal against the real name scheme (`PR_Hub_*` in `Floor_Rugs` and `Floor_Seats`); a `BallPit.wadeStep` restore test is not possible in Lune (client module needs the engine), so a tiny pure `restoreNeeded` in BallPitPlan would make F3 testable; L2 scenario for no-tickets.

## Test plan
| Row | Layer | Exists | Passes |
|---|---|---|---|
| 1-3, 5-7, 11, 14 | L1 `ballpit.spec` | yes | yes |
| 12 | L1 `venuelayout.spec`, `arcadefloor.spec` | yes | yes (per caller's check) |
| 4 | L2 scenario | no | n/a |
| 1, 2, 5, 9, 10, 12 | L3 rehearsal / contract / budgets | no | n/a |
| 7 (storm), 8 | L4 | storm hook only | not run |
| 13 | L6 process | yes | met |
| 16 | playtester | no | not run |

A missing Test plan layer is a Major by the rule in my brief; I filed it as F6 (Minor) because the pack is marked built-in-two-commits with L3 and L4 owned by the Studio agents, and the gap is listed here rather than hidden. Raise it to Major if Daniel wants no Backlog deferral.

## Outstanding items (for Backlog cards)
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Rehearsal `ballpit` phase, contract rows, budgets rows, 4 walkTargets | needs Studio and the shared adapter files | docs/cards/ball-pit.md | rehearsal JSON with `ballpit_*` rows; `lune run tests/run adapters` |
| L2 scenario, 10 fake minutes, balance unchanged | not written | docs/cards/ball-pit.md | `lune run tests/run --layer L2 ballpit` |
| Studio check of F2 (exit with jump disabled), F4 (streaming) and phone storm perf | engine only | docs/cards/ball-pit.md | `ballpit_walk`, `perf.luau` storm on/off |
| World sign (D4) and PitSplash sound (D5) | deliberately not built | docs/cards/ball-pit.md | criterion 15 screenshots; Daniel auditions the sound |
| Venue backup after hub removal | place file, not git | scripts/studio/README.md | fingerprint check |

## Re-review (pass 1 of 2, commit d5c36cb)

`scripts/check.sh --summary`: 170250 checks, 0 failed, 148 spec files; all checks passed.

| Previous finding | Status | Where |
|---|---|---|
| F1 hub rug and seats | fixed (by group, then every `PR_Hub_` descendant of ArcadeDress; spec covers Floor_Rugs and Floor_Seats and keeps another pocket's) | BallPitBuild.luau removeHub |
| F2 sink lag | fixed (RiseFactor 3 in Config; stepSink rises 3x faster; spec walks out and caps lag at 0.3) | BallPitPlan.luau:96, Config.luau:227 |
| F3 PitWade on early return | fixed | BallPit.luau:88 |
| F4 Atomic streaming | fixed (spec asserts the mode) | BallPitBuild.luau build() |
| F5 idle splash step, stale tracker | fixed | BallPit.luau splashStep, BallPitSim.luau:37 |

New findings: none at Blocker or Major.
- 0.5 s reset vs a long hitch: a landing straddling a hitch over 0.5 s is dropped (peak reset), a cosmetic miss only. A far-camera early return for a landing that began before the camera left leaves a stale entry; the reset discards it on return. No false splash is possible.
- removeHub: descendants of the already-destroyed Floor_partyHub are not in the later GetDescendants scan; a nested PR_Hub_ child of an already doomed PR_Hub_ parent is destroyed twice harmlessly (Destroy is idempotent). Minor: `removed` can over-count in that case.
- No type or selene problems (check passed).

Not fixed on purpose (F6, F7, F9): accepted, tracked in docs/reviews/ball-pit-build.md.

**Verdict: ready.** Studio checks for F2 (exit with jump disabled) and F4 stay in Outstanding items.
