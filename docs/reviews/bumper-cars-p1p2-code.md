## Code review: bumper-cars P1 + P2 (a6b7fed, 73ca317; review pass 1)
Lane: UI · Risk: normal (security lens applied) · Trends brief: current (review by 2026-12-31). No trend changed what I checked; the pet/perk/duel guidance does not touch this ride.
Quality lessons applied: 2026-11-13 and 2026-11-14 interaction-audit rows (the prompt handler is exercised, but only in the fake; see M1), the 2026-11-03 "every exit returns the player, never a trap" row (sweep and deck exits checked), and the zone-map rule (Room added with spec and doc).

**Verdict: fix first.** No Blocker I can prove offline, but M1 may make every drive fail in the real engine, and M2 is a real hole. Both need Studio to confirm.

**Checks.** `lune run tests/run bumper`: 22,027 checks, 0 failed (4 files). `lune run tests/run --layer L2 bumpercars`: 340 checks, 0 failed. I did not run the full `scripts/check.sh` (offline checks only, as asked).

No ride module calls `DataService`, `TicketService`, `AuraService`, `QuestService`, `GiftService` or `ShopService`. No Net remote was added. `Config` gained only the `BumperCars` block, which has no payout key. Dev commands are gated by `IsStudio` (DevCommands.luau:756). The reward-path criteria (AC11, AC13) are met for P1 and P2.

### Findings
| Sev | file:line | Problem and failure scenario | Fix |
|---|---|---|---|
| Major (needs Studio) | BumperCarService.luau:343-352 | `onDrive` calls `seat:Sit(humanoid)` and at once checks `seat.Occupant ~= humanoid`, undoing the ride if it differs. The fake sets `Occupant` synchronously (fakes/instance.luau Seat `Sit`). The real engine, as far as I know, creates the seat weld and updates `Occupant` on the next physics step. If so, every real prompt press takes the "refused" branch: the bay is released, the prompt stays on, and the player is then thrown out by `onOccupant` as a stranger (line 383-394). The ride would never work in the engine while all L2 tests pass. | Do not read `Occupant` straight after `Sit`. Keep the bay `taken`, then confirm in a `task.delay(0.3)` (or on the first Occupant event) that the humanoid's `SeatPart == seat`, and undo only then. Make the fake's `Sit` set `Occupant` on the next `advance` so the scenarios catch this. Verify with `dev:Invoke("bumper","drive",n)` in Studio. |
| Major | BumperCarService.luau:644, 535-556 | `CollectionService:GetTagged("BumperCar")` also returns tagged instances in ServerStorage. The comment says the venue stores `ServerStorage.BumperCarTemplate`; if that clone keeps the `BumperCar` tag and a `Bay` attribute, `wireCar` wires the template as the bay's car (`bay.car.Parent` is ServerStorage), and the real car is then rejected with "already has a car". The bay would be unusable, and a later rebuild would clone a wired object. `wireCar` has no `IsDescendantOf(workspace)` check. | In `wireCar`, return unless `car:IsDescendantOf(workspace)`. In `wirePost`, do the same. Add a scenario with a tagged template in ServerStorage. |
| Minor | BumperCarService.luau:488-494 | The 5 Hz loop body has no `pcall`. One error (for example from a state race in `strike` or `checkCar`) kills the `task.spawn` thread. `looping` stays true, so `ensureLoop` never restarts it. Strikes, idle release and the avatar sweep stop for the rest of the server's life, and a driver could then leave the rink unchecked. | Wrap `step()` in `pcall` and `warn` on failure. |
| Minor | BumperCarService.luau:131-143, 353 | The result of `setOwner(bay, player)` in `onDrive` is ignored. If it fails, the car stays server-owned, the driver cannot steer, and nothing says so until the 60 s idle release. | If `setOwner` fails, undo the drive (the same path as a refused seat), or `warn`. |
| Minor | BumperCarService.luau:387-393 (also 289-292) | When a stranger or a set-down driver is moved with `PivotTo` while the SeatWeld still exists (the Occupant event fires when the weld is created), the weld may pull the character back for a step, or the character may be left on the rink. The sweep (line 453) catches the leftover within 0.2 s, so this is a flicker, not a trap. The fake cannot show it. | Do `Sit = false`, wait one `Heartbeat`, then `PivotTo`. Check in Studio. |
| Minor | BumperCarService.luau:445-449 | Idle is "moved under 1 stud in 60 s". A driver on a macro or AFK jiggle script that moves 1 stud a minute holds a car forever, and there are only 6. This is a griefing and fairness limit, not value loss. | Accept it, or also require input (the VehicleSeat's `Throttle`/`Steer`, which the server can read) or a speed average. |
| Minor | BumperCarService.luau:398-423, 440 | The speed check reads the client-owned puck's velocity. A malicious driver can ram a victim's car so that its speed reads over `MaxSpeed * SpeedSlack` (32), or tip it, and the victim collects "speed" or "tipped" strikes. Three in 20 s set the victim down. The attacker also takes strikes, but only gets a 0.5 s hold. | Low value. If it shows in play, count a strike only for violations that were not caused by a bump in the last second, or count the car's own `AssemblyLinearVelocity` before contact. |
| Minor | BumperCarService.luau:453-464, BumperRules.luau:65 | The avatar sweep teleports any non-driving avatar over the Outer rect with root `y` from -3 to +40. A mezzanine, bridge or jump-pad route over the Sky atrium below +40 would send players to the deck. I cannot check the live venue. | Check in Studio that nothing walkable crosses the rink footprint (the `FloorY = 0` plan value too), or lower the band. |
| Minor | BumperCarService.luau:633-662 | `stop()` only clears `started`. The `PlayerRemoving` and the two `GetInstanceAddedSignal` connections are never kept or disconnected, so `stop()` then `start()` doubles them. Test and hot-reload only. | Keep the connections and disconnect them in `stop()`. |
| Nit | BumperCarService.luau:271-296 | After the driver exits, the client still owns the puck for ParkDelay (1.5 s) and the `checkCar` loop skips `returning` cars. A client can teleport the car for 1.5 s. Harmless: the car is then anchored, ghosted and glided home. | None needed. |
| Nit | BumperRules.luau:250-253 | `exitSpotFor` with `#bays == 0` errors; not reachable with the 6-bay plan. | None. |

### Security and race checks (what I looked at)
- **Server authority.** The client only sends VehicleSeat input and `Sit = false`. The prompt handler re-checks the ride switch, bay state, character alive, not seated, and distance (`PromptDistance * 1.5 + 3`). A spoofed or late trigger is refused: the scenario covers a taken bay, far, dead and already-seated players.
- **Ownership handoff.** `SetNetworkOwner` is only called on an unanchored puck (onDrive unanchors first; scheduleHome and strike run on unanchored; `park` anchors last and never sets an owner). The anchored-part error the fake raises is therefore not hit. The 0.5 s strike hold is token-guarded (`hold`, `token`, `driver`).
- **Tokens and delays.** `release` bumps `token`. `scheduleHome`, the glide steps, `park` and the owner give-back all check it. `_carGone` bumps it as well, so a delayed step after destroy or a new ride is a no-op. Double `release` is a no-op (state check). The `task.delay` that clears the notice checks `noticeToken` and `player.Parent`.
- **Connections.** Per-drive `conns` are disconnected in `release`; car and post connections are disconnected on rewire and on destroy. No leak found other than the `stop()` note above.
- **Strikes, idle and sweep.** The rules are pure and tested. `MaxBumpSpeed` (26) is below `MaxSpeed * SpeedSlack` (32), so a legitimate bump is not a strike. NaN, infinity and 0 inputs fall through `finite()` to "invalid".
- **Exit spots.** Exit z = -126 is outside the Outer rect (maxZ = -132) and is asserted in `bumperrink.spec`, so the sweep cannot ping-pong a freshly set-down player.

### Acceptance criteria (P1 and P2 only)
| Criterion | Status | Where |
|---|---|---|
| AC1 six bays, prompts, off while taken, on when parked | met in the fake; **needs Studio** (M1 can break it) | scenario 1, `refreshPrompt` |
| AC3 exit to the deck within 0.5 s | met in the fake; needs Studio (weld timing) | `release`, `putOnDeck`; scenario "getting out" |
| AC5 no collision with avatars or Regulars; avatar on the floor moved within 1 s | collision-group setup met in the fake; the engine behaviour and the keep-out panels need Studio | `setupCollision`, `sweepAvatars` |
| AC6 bounds, strikes, three in 20 s | met | `checkCar`, `Rules.violation`, `Rules.addStrike` |
| AC7 park on exit, death, reset, leave, unseat; destroyed car rebuilt | met in the fake; the rebuild depends on the template (M2) | `release`, `scheduleHome`, `_carGone` |
| AC8 idle release | met | `Rules.idleStep` |
| AC11, AC12, AC13 no reward path | met | `bumpernoreward.spec`, scenario "twenty rides" |
| AC15 zone row | met (offline) | ZoneAesthetics, `zoneaesthetics.spec` |
| AC2, AC4, AC9, AC10, AC14, AC16 to AC20 | out of scope (P0 and P3+, Studio) | n/a |

**Missing or untestable.** The pack has no criterion for the "stranger sits by another route is put out" behaviour, the avatar sweep's height band, or the template tag guard. I suggest AC lines for the sweep band and the template.

**Missing tests.** (1) A fake whose `Seat:Sit` is deferred to the next step, so the M1 bug can be caught. (2) A scenario with a tagged template in ServerStorage. (3) A scenario that makes `step()` raise, to prove the loop survives.

### Would the tests catch what they claim?
- **Strong:** the no-reward scan (comment-stripped, banned requires and tokens, Config keys) and the rules spec (about 20k checks, boundary values, NaN).
- **Weak (the engine-vs-fake gap):** the L2 scenarios pass on a synchronous `Occupant`, a `PivotTo` that ignores welds and a `Humanoid.Sit = false` that unseats at once. They prove the logic under those assumptions, not engine behaviour. The fake's anchored-part error on `SetNetworkOwner` is a good guard and is respected.

**Outstanding items (to be logged as Backlog cards by the main session).**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Confirm `Seat:Sit` then `Occupant` timing in the engine (M1) | needs Studio | docs/cards/bumper-cars.md | `dev:Invoke("bumper","drive",n)` per bay, and rehearsal row `bumper_prompts` |
| Template tag guard (M2) | needs a fix and the venue's template | same | scenario with a tagged template; `bumper_park` row |
| Welded PivotTo and the sweep band | needs Studio | same | rehearsal rows `bumper_avatar` and `bumper_park` |
| Loop `pcall` | code change | same | new scenario |

### Could not verify without Studio
Engine seat timing (`Seat:Sit`, `Occupant`, SeatWeld lifetime); `Model:PivotTo` on a welded car with the puck anchored or unanchored; network ownership auto-assignment by VehicleSeat versus the explicit `SetNetworkOwner`; collision-group behaviour (`RegisterCollisionGroup` on already-registered groups, avatar parts in "Players"); whether the venue's car parts are all welded to the puck and unanchored with it; whether the template carries the tag; what is above the rink footprint.

**Test plan.** The pack's Test plan is present. I ran the L1 (`bumperrules`, `bumperrink`, `bumpernoreward`) and L2 (`bumpercars`) rows: they exist and pass. L3 and L4 rows are left to the Studio agents.

## Re-review (pass 2 of at most 2), fix diff 73ca317..10ef06a

**Verdict: ready** for P1/P2 offline. No new Blocker or Major. Engine seat timing still needs Studio (`bumper_prompts` row), but the code no longer depends on it. `lune run tests/run --layer L2 bumpercars`: 355 checks, 0 failed. `lune run tests/mutation/run bumper`: 5 mutations, all caught by the right scenario.

| Previous finding | Status | file:line |
|---|---|---|
| M1 Occupant read straight after Sit | fixed. The bay stays `taken`; a delayed check (`SitCheckSeconds` = 1) frees it only if the seat still does not hold the humanoid. Token and state guard the delay, so a release or re-drive in between makes it a no-op. An occupied seat is refused up front. | BumperCarService.luau:329, 349-361 |
| M2 template wired | fixed in `wireCar` and `wirePost` (`IsDescendantOf(workspace)`) | :509, :545 |
| Loop pcall | fixed | :497-500 |
| setOwner failure ignored | fixed: warn plus `Sit = false`; the 1 s check then releases | :349-353 |
| stop() leaks connections | fixed (`globalConns`) | :47, :656-676 |

Fake and tests: `FakeSitDelay` defers `takeSeat` and keeps the "taken seat refuses" rule. The new scenario covers a late seat (still driving) and a never-seating seat (`noseat`, car homes, prompt back on). The mutation `bumper-wires-template` is caught. I found no leftover issue with the test double.

New findings (Minor only):
| Sev | file:line | Problem | Fix |
|---|---|---|---|
| Minor | BumperCarService.luau:293 (via 359) | `release("noseat")` goes through `putOnDeck`, so a player whose seat never took them is teleported to the bay's deck spot up to 1 s after pressing, even if they walked away. The spot is next to the bay and they started within PromptDistance, so this is a small hop, not a trap. | Optional: skip `putOnDeck` when `reason == "noseat"` and the humanoid is not in the seat. |
| Minor | BumperCarService.luau:349-353 | If `setOwner` fails the driver is stood up silently (only a server `warn`) and the bay frees 1 s later; no player-facing notice. | Optional: use the existing set-down notice. |
| Minor | tests | No scenario makes `step()` raise (proves the pcall) and none covers `stop()` then `start()` not doubling handlers. | Add if cheap; not blocking. |

Outstanding (for Backlog): confirm in Studio that `Seat:Sit` then `Occupant` arrives within 1 s, and that `PivotTo` on a welded sitter behaves (earlier Minor on weld, unchanged). Pack: docs/cards/bumper-cars.md. Closed by `dev:Invoke("bumper","drive",n)` and rehearsal rows `bumper_prompts`, `bumper_park`.
