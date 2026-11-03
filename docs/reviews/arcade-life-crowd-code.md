## Code review: arcade-life-crowd (review, pass 1 of 2)
Lane: Standard + world part · Risk: medium · Trends brief: current (review by 2026-12-31). Trend applied: "perks/pets removed when a match starts" and "remote validation": no remote, perk or pet touched; I checked that no extra can be challenged, held or placed by id.
Quality lessons applied: shared stage / private aura ring (stand-in facing kept), one palette (NpcLooks/Regulars tokens), crowd facing, kids audience (extras carry no name, tag or free text).

**Verdict** - fix first (0 Blocker, 2 Major, 4 Minor). Nothing loses value or opens an exploit; the Majors are missing acceptance evidence.

**Checks** - `scripts/check.sh --summary`: 99651 checks, 0 failed, 98 spec files. All checks passed.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | tests/adapters/rehearsal.luau (rows list 519-594) | The Test plan rows `regulars_facing` (AC13) and `regulars_collide` (AC17) have no check; only stats/parts/prompts/looks/tiers/keepout exist. | A watcher that faces the wrong way, or rigs that block a player, passes the rehearsal. | Add both rows (facing yaw within 3 degrees of the focus; a player root walked through a rig; rig root Y vs floor). |
| Major | tests/scenarios/regulars.scenario.luau | AC11 scenario "a player sits, the walker leaves" is not there (the scenario file adds only the wait and the stats cases), and AC2 only has the wait-to-match case, not "restart builds once". The pure `shouldYield` is tested, the wiring in `tick` (RegularService.luau:820, `seatedStations` 720) is not. | A change to `seated`/`players` input silently stops walkers yielding to a seated player. | Add the yield scenario (fake Seat.Occupant) and a devRestart-builds-once case. |
| Minor | RegularService.luau:58, 622, 696, 312 | `groundPoint` and the bench stand-up `PivotTo(spot.position)` use the fixed `ROOT_HEIGHT` 3.1; `snap` uses `rootHeight` (3.1 x look.height). Scaled rigs are placed sunk or floating until the next walk leg. | A 1.1-height extra stands up from a bench, held at the wrong Y while anchored until it walks. | Use `npc.rootHeight` in `standUp` and for stand points (floorAt + rootHeight). |
| Minor | RegularService.luau:724 | `{ "Seat1", "Seat2" }` table created per spot per tick (4 Hz); `players` list and 24 x players distance scans each tick. | Small garbage every tick; harmless at 24 rigs. | Hoist the names table to a module constant. |
| Minor | RegularService.luau:1071-1090 | `devRestart` does not reset `info` (corners/kept/waiting) or `keepOut`; `stats()` can report stale numbers until the rebuild finishes. | Rehearsal reads stats right after restart. | Reset `info` and `keepOut` in devRestart. Dev only. |
| Minor | RegularService.luau:64-102 | `collisionReady` is set before the pcall; a failure (e.g. group limit) is silent and never retried, with no warn. | Rigs would then collide with players and nobody is told. | `warn` in a failure branch. |

**Your five checks, in order**
1. Authority: `challenge` rejects `npc.isExtra` (878-882), `available()` lists only named (909-916), extras get no `MogPrompt`, no name tag, no `RegularId` attribute (413-416, 494); `Quests.mogTarget` and `FirstHint` need a prompt / `RegularId`, so extras never become targets. `hold/place/model` take ids only from `available()` (TournamentService 302-583). A non-number id just misses `byId`. No finding.
2. Collision groups (64-102, 461): character parts and later descendants (accessories, tools, pets welded into the character) get "Players"; "Players" vs "Default" and "Players" vs "Players" stay collidable, so seats, cannon launch, tournament placement and MogClones/AuraRooms stand-ins are unaffected (stand-ins cloned from a character keep "Players", which only means they pass through rigs). Raycasts use the Default group, so `legClear`, `floorAt` and the camera filter behave as before. One-frame gap before CharacterAdded tags a new character is harmless. No break found; confirm in Studio that a seated player and the cannon still work.
3. Performance: 4 Hz tick, walking capped by `RegularRules.animated`, standing rigs anchored, frozen rigs stop tracks, 8 unused humanoid states off, Atomic streaming. Only the Minor allocation above. Tracks for one-shots are destroyed (517-522). Numbers (AC8, AC9, AC26) need Studio.
4. Luau: `{ folder }` with a nil folder is an empty filter (fine); `generation` is checked after `buildNpc` yields (1126) and after each wait (1144) and in the wait loop (1180-1183); `stats()` with empty `npcs` and nil `folder` returns zeros; `chatPairs` partners come from `tick`'s own list and are only destroyed by `devRestart`, which also stops the loop, so `byId[...]` cannot be nil there; stand-up and sit paths clear `spotSat`. No bug.
5. Other work preserved: `AuraRooms.standInPosition` in the busy branch (784), prompt text "Aura battle" (497), no "mog" player-facing string (`auranames.spec` passes). NpcLooks and Regulars hold tokens only; skin tones exempt.

**Acceptance criteria** (AC1-AC27)
| Criterion | Status | Where |
| --- | --- | --- |
| AC1 waits, 0 cut-off, 1 waiting line, 0 rigs | met | scenario "a venue of another layout waits" |
| AC2 matching version builds once | met (restart variant not tested, see Major 2) | same scenario; devRestart 1071 |
| AC3 corners 37 / spots per game | needs Studio | rehearsal `regulars_stats` |
| AC4 real cut-off still warns | met | existing scenario, buildGraph 169-171 |
| AC5 pruneToLargest | met | regulars.spec |
| AC6 24 rigs, prompts/tags on named only, Atomic | met in code (494, 417); count needs Studio | `regulars_prompts` |
| AC7 extras out of challenge/tournament | met | 880, 909; scenario "an extra's id starts nothing" |
| AC8 tier caps over 10 min | needs Studio | `regulars_tiers`; regulars.spec |
| AC9 parts <= 480 | needs Studio | `regulars_parts` |
| AC10 no stopping in keep-out | met (stop points: nodeOk 183); in-Studio part needs Studio | `regulars_keepout` |
| AC11 yield | not met at the scenario level (pure rule met) | Major 2 |
| AC12 meetings | met (pure) | regulars.spec; wiring 855-871 |
| AC13 facing | not met in rehearsal (row missing); code faces focus (680, 633) | Major 1 |
| AC14, AC15 mix and zone caps | met (pure) | regulars.spec |
| AC16 CrowdLod | unmet for now: module committed, not wired (aura-card holds Main.client) | CrowdLod.luau |
| AC17 walk-through, floors | not met in rehearsal (row missing); code sets groups | Major 1 |
| AC18-AC23 looks | met | npclooks / venuepalette specs |
| AC24 rig matches look | needs Studio | `regulars_looks`, stats 1005-1019 |
| AC25 before/after screenshots | needs Studio | |
| AC26 10-minute run | needs Studio | |
| AC27 phone FPS | needs Studio (Daniel, physical phone) | |

**Missing or untestable criteria** - AC13 "within 3 degrees" and AC17 depend on rows not yet written; AC8 "sampled over 10 min" only exists in Studio; nothing covers the `setupCollision` side effect on non-regular parts (add a rehearsal row that a seated player, the cannon and a stand-in still behave).

**Risk checks** - Risk medium: no value, remote, persistence or receipt path touched; remote abuse limited to `challenge`, unchanged and still range-, state- and extra-checked.

**Missing tests** - Yield wiring scenario; devRestart-builds-once; collision-group tagging scenario (fake PhysicsService calls).

**Test plan** - Rows AC1, AC4-AC7, AC12, AC14-15, AC18-AC23 exist and pass (check.sh green). Rows missing: AC2 (restart), AC11 scenario, AC13 `regulars_facing`, AC17 `regulars_collide`. L3/L4/L6 rows (AC3, 8, 9, 24-27) are for the Studio agents and Daniel.

---

## Re-review (pass 2 of 2, commit 1bc951b)
**Verdict** - ready. All six findings fixed, no Blocker or Major open. `scripts/check.sh --summary`: 99662 checks, 0 failed, 98 spec files.

| Previous finding | Status | file:line |
| --- | --- | --- |
| Major 1: rows `regulars_facing`, `regulars_collide` missing | fixed | rehearsal.luau (rows after `regulars_tiers`); RegularService.luau 988-1000 (`collisionFacts`), 1017-1041 (facing, offFloor) |
| Major 2: yield and restart-builds-once scenarios missing | fixed | regulars.scenario.luau "a walker never stands at a cabinet that has a player in its seat", "a restart builds the crowd once" |
| Minor: fixed ROOT_HEIGHT in standUp | fixed | RegularService.luau 626, 700 use `npc.rootHeight`; 1038 audits it |
| Minor: per-tick seat-name table | fixed | seatedStations 724-735 allocates only `out` |
| Minor: devRestart leaves info/keepOut stale | fixed | RegularService.luau ~980-982 clears keepOut, nodeOk, resets info |
| Minor: collision setup silent | fixed | RegularService.luau 104 warns and resets `collisionReady` so the next start retries |
| AC16 CrowdLod not wired | fixed | Main.client.luau:350 `CrowdLod.start()` |

Checks of the new work: `collide` is read correctly (`CollisionGroupsAreCollidable` pairs: rigs/players off, rigs/rigs off, rigs/Default on, players/players on, players/Default on; AC17 pairs are right). The yield control is meaningful (the free cabinet must be visited, and the occupied one has a fake Humanoid in Seat1, which `seatedStations` reads). The restart scenario would fail on a doubled crowd (count and folder children both 6).

| Severity | file:line | Problem | Fix |
| --- | --- | --- | --- |
| Minor (new) | rehearsal.luau `regulars_facing` | Passes vacuously when `facingSeen` is 0 (nobody stopped at a cabinet, watch spot or bench in 20 s); a walker still turning after arrival could also read above 3 degrees. | Require `facingSeen >= 1` in the check; Studio run will show if the 3 degree limit is too tight right after arrival. |

Needs Studio, unchanged: AC3, AC8, AC9, AC24-AC27.
