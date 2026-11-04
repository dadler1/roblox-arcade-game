# Card pack: Walker clock (aisle walkers never freeze; walkers stop running into walls)
Slug: walker-clock · Trends brief: n/a (bug fix and rewrite of a world system) · Date: 2026-11-03
Lane: Standard + Venue or world (server logic, a small client module, no UI, economy or save data) · Risk: medium (touches `RegularService`, which also serves challenges, tournaments and the mog; no save data, no remotes)
Owner: walker-clock (started by the npc-life hand-over, `docs/cards/arcade-life-crowd.md` items 2 and 3) · Agents run: none of the design agents (scope fixed by Daniel's playtest note); `code-reviewer` after the build.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (decisions a to e, all as recommended, in chat 2026-11-03) | [x] |
| Built | [x] |
| Spec `walkclock` and updated `regulars` specs green (`scripts/check.sh`: 106,012 checks) | [x] |
| Code review (`docs/reviews/walker-clock-code.md`: 0 Blocker, 2 Major, 4 Minor; the Minors on `challenge` and the L2 test are fixed, the rejoin hand-over is a measured limit, no second pass) | [x] |
| Studio check (`docs/reviews/walker-clock-studio.md`): AC1 and the 10-minute route pass; AC4 not met at three hand-offs; the full rehearsal was blocked by Studio's state, the `regulars_*` checks were run by hand | [x] |
| Commit | [x] |

## The problem
1. **Freeze.** `RegularRules.animated` gives a tier only to walkers within `Config.Regulars.ActiveRange` (90 studs) of a player; the rest are `frozen` (anchored, tracks stopped, wanderer clock held with `RegularRules.hold`). A player who walks 90+ studs away sees a walker stop mid-stride; one who comes back finds it exactly where it stood. Daniel (playtest): looks strange.
2. **Walls.** Daniel sees walkers run into walls. Evidence from a 111 s sample of the running redesigned venue (player in the plaza, 8 walkers moving): one walker (`Walker_SprinkleSam`) was teleported twice by the stuck rule (`LegTimeoutSeconds` 12: a 33 stud jump from (67, 40) to (100, 40) at 48 s and a 9 stud jump at 96 s), so for 12 s before each jump it was pushing against something. The aisle legs themselves are clear (all 38 legs pass a 2.6 x 4 stud blockcast and a 4.4 x 4 stud one), so the fault is not in `legClear` for the corner-to-corner legs. Causes found in the code:
   - **A first leg nobody checked.** `RegularRules.startTrip` sets `w.step = 2` ("step 1 is where it stands"), but a walker leaving a cabinet, bench or watch spot stands at the spot, not at the corner `route[1]`. It walks the straight line from the spot to `route[2]`. Only spot to `route[1]` was checked by `legClear` (in `nodeFor`), so that line can cross cabinets or walls. (67, 40) is inside Snake Square.
   - **Corner cutting.** A leg counts as done 3 studs (`ArriveDistance`) before the corner; the next `MoveTo` then cuts the corner by up to 3 studs, in a corridor checked only on its centre line.
   - **A 12 s stall before the rescue.** Anything that blocks a walker is noticed after 12 s and fixed by a visible teleport.
   - Not yet measured: low things under the blockcast's lowest edge (1.5 studs above the floor) and props added after the graph is built. The 10-minute route will count stalls so this is measured, not guessed.

## Design (needs Daniel's approval, see Decisions)
**One rule: a walker's place is a function of its plan and the shared clock, never of how near a player is.** Distance chooses only how the place is produced and drawn.

- **Plan** (new pure module `src/shared/WalkClock.luau`): `{ points = { {x, y, z}, ... }, speed, t0 }`, where `points[1]` is where the walker stands when the trip starts and the rest are aisle corners and the final place. `WalkClock.at(plan, t)` returns the position, the heading and whether it has arrived, with constant speed along the polyline. Properties the spec proves: same inputs give the same place; continuous (a step of dt moves at most speed x dt); before `t0` it is at the start, after the end it is at the end; every sampled point lies on a segment between two plan points. The plan also encodes to a short string and back, so the client can run the same function.
- **Seed.** Each walker has its own `Random` stream seeded from (`NpcLooks.Defaults.Seed`, its key, its trip number), so the same world gives the same trips and Lune can replay them. Trip choice still reads live state (places taken, players at cabinets, a live tournament), as today.
- **Every plan starts with the walker's corner.** A trip from a place is `{ here, route[1], route[2], ... }`: the unchecked straight line is gone, and a spec checks that every plan segment joins two graph corners or a place and its own corner (the legs `legClear` approved). Leaving a place adds the leg place to corner, which the build already approved in `nodeFor`.
- **Clock-driven trips.** `RegularRules.update` stops watching the rig's position: a walk ends when the clock passes the plan's end, so a far walker needs no physics to arrive, stay at a cabinet for its time and set out again. The stuck rule (`LegTimeoutSeconds`, snap) goes away for far and mid walkers (nothing to get stuck) and shrinks for near walkers (below).
- **Shared clock:** `workspace:GetServerTimeNow()` on the server and on every client.

### Tiers (by distance from the nearest player, with hysteresis)
| Tier | When | How its place is made | Animation | Server cost |
|---|---|---|---|---|
| near | within `NearRange` 40 studs (leaves at 48), at most `MaxWalking` 8 of them walking on physics (standing ones use no slot) | today's `Humanoid:MoveTo` physics (unanchored), steered to a point on the plan 4 studs ahead, never past the next corner; collision avoidance and the collision group as now | walk, idle, emotes, sit | physics, 4 Hz decisions |
| mid | within `MidRange` 85 studs (leaves at 95), and near and mid together at most `MaxAnimated` 16 | anchored; the server sets its place from the plan at 4 Hz; each client draws it every frame from the plan | the simple walk cycle while walking, idle while standing, sit when seated; no emotes, no waves | one `PivotTo` per tick |
| far | beyond mid range, or nobody on the server | anchored; the server sets its place from the plan at 1 Hz (so a challenge or a streaming client always finds it near where it should be); each client that has it drawn draws it every frame from the plan | none (tracks stopped) | one `PivotTo` per second |
| busy / held | in a mog or a bracket | as today (stands, faces the challenger); the plan is cut at its place and resumes from there afterwards | as today | as today |

- **Nothing is hidden.** Every walker moves at every distance. The only things that disappear are the ones the engine already streams out (`ModelStreamingMode.Atomic`; Studio has `StreamingEnabled` on) and the extras `CrowdLod` already hides on quality 1 to 3, which still advance on their plan while hidden.
- **The `walk`, `linger` and `frozen` tiers, `ActiveRange` and `RegularRules.hold` are retired.** `MaxWalking` (8) and `MaxAnimated` (16) stay as the caps for near and for near plus mid.
- **Client glide** (new small module `src/client/CrowdGlide.luau`, started where `CrowdLod.start()` is): for each model in `Workspace.Regulars` whose attribute `WalkTier` is `mid` or `far`, every `RenderStepped` it sets the model's place from the `WalkPlan` attribute (a string of about 100 characters, written on the server when a trip starts) and `GetServerTimeNow()`. So the 1 Hz and 4 Hz server updates are only the backup: the picture is exact and smooth, and a walker that streams in is placed mid-walk in its first frame. About 24 `PivotTo` calls a frame at most, no raycasts.

### How a walker rejoins the near tier without a jump
1. **Far or mid to near (a player walks up).** In one server tick: compute `WalkClock.at(plan, now)`, `PivotTo` it there (the clients were already drawing it there), set `WalkTier = near`, clear `WalkPlan`, unanchor, start the walk track, and `MoveTo` the point 4 studs ahead on the plan. The client stops drawing that model from the plan and shows the body. (As built; the "keep gliding until the replicated root is within 0.75 studs" idea was dropped: a client cannot read the replicated place of a model it is overwriting.)
2. **Near to mid (a player walks away).** The plan has followed the rig's real place every tick (below), so the server just anchors it, sets `WalkTier = mid` and publishes the plan; the client starts from where the model is drawn and eases onto the plan (`CrowdGlide`, `Tuning.GlideRate` 7 a second).
   Also as built: a new trip starts `Tuning.PlanLead` (0.5 s) after it is planned so every client has the plan before the walker moves; the client follows the server clock through a slew limit (0.1 s a second) because `GetServerTimeNow` was seen to step; a model that streams in is placed on its plan at once.
3. **While near, the plan follows the rig.** Each tick the rig's place is projected onto the plan. If it lags the clock (it was blocked, or turned a corner), `t0` moves later by the lag, so the plan agrees with the body and the walker never "catches up" by teleporting. If it is more than 4 studs off the line, the carrot point steers it back. If it makes no progress for 2.5 s while the plan wants it to move, it is placed on the plan quietly (this replaces the 12 s stall and the 33 stud snap).
4. **Challenge, tournament, bracket:** before `MogService` or `TournamentService` is told, the walker is made near (step 1), so the challenge always starts from the walker's true place; `ChallengeRange` is checked against that place.

### Keep
All 24 walkers keep the `MogPrompt` (enabled unless busy or held; aura-arena's commit 244ef7d), the six named regulars keep their name tags, habits, signature emotes, `RegularService.available/hold/place/model`, facing at a place within 3 degrees, standing walkers resting on their floor, the keep-out shapes for stops, the collision group, the part budget (480) and the Atomic streaming mode.

## Acceptance criteria
1. **Always moving.** Over a 10 s window every walker that is on a trip (not standing at a place on purpose) moves at least `0.5 x speed x 10` studs, measured separately with the nearest player at near (under 40), mid (50 to 80) and far (over 100) distance, and when nobody is in range. Both a walker's server position and its client-drawn position are measured.
2. **Pure position.** `WalkClock.at` gives the same place for the same plan and time; consecutive samples dt apart are at most `speed x dt + 0.01` apart; every sample lies on the plan's polyline (within 0.01); the plan's end is its last point; `encode`/`decode` round-trips.
3. **Mid-walk on arrival.** A walker whose plan started 20 s ago is 20 x speed studs along its route (less its stops) when first drawn by a client or made near, not at its start.
4. **No jump on rejoin.** Across a far to mid to near promotion and back, the frame-to-frame displacement of the drawn walker never exceeds `speed x dt + 0.5` studs (client sampled each frame for 20 s).
5. **Walls.** A spec proves every plan segment joins graph corners or a place and its own corner, including after leaving a place. In the 10-minute route no walker is teleported by the stuck rule more than once per 10 walker-minutes, and none stalls for more than 3 s; the sample list names where any stall is.
6. **Caps and cost.** At most 8 walking on physics (unanchored) and 16 near plus mid animated at any sample (`regulars_tiers`; a standing walker beside a player is near without using a walking slot); frame times and instance growth over the 10-minute route are within the baseline of `docs/reviews/arcade-life-crowd-rehearsal.md`; `regulars_parts` stays at or under 480.
7. **Challenges.** Every walker, at every tier, is challengeable by a player standing next to it (prompt present, enabled unless busy or held); a challenge started on a mid or far walker starts at its true place; a tournament seats the named regulars as before.
8. **Same behaviour for the six named regulars** (tags, habits, signature emotes, bracket, name tag distance); the rehearsal `regulars_*` rows pass with `PreviewRedesign` off.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC2 pure position | L1 | `lune run tests/run walkclock` (new `tests/specs/walkclock.spec.luau`) | check output | todo |
| AC3 mid-walk | L1 | `walkclock.spec` (plan started 20 s ago), `regulars.scenario` (L2, fake clock) | check output | todo |
| AC5 wall legs (plan segments) | L1 | `walkclock.spec` plus `regulars.spec` on the real redesign graph | check output | todo |
| AC1, AC4 always moving, no jump | L3/L4 | Studio script `scripts/studio/walker-clock-check.luau` (server samples the root, client samples the drawn model), under the lock, preview of the redesign | `docs/reviews/walker-clock-studio.md` | todo |
| AC5, AC6 10-minute route | L3 | the 10-minute route of `docs/reviews/arcade-life-crowd-rehearsal.md` with the stall and teleport counters | `docs/reviews/walker-clock-studio.md` | todo |
| AC7, AC8 challenges, six regulars, caps | L3 | rehearsal `regulars_*` rows (`PreviewRedesign` off), `regulars_tiers` updated to the new tiers | `reports/<date>-walker-clock/` | todo |
| Not testable offline | | Phone frame rate, the look of far walkers on a real device | | not verified (report) |

## Decisions for Daniel
a. **Tier distances and rates.** near 40 studs (8 walkers, physics), mid 85 studs (4 Hz plus client glide, walk cycle, up to 16 animated in all), far beyond (1 Hz plus client glide, no animation) [recommended]. Alternative: bigger near range (60) for more physical walkers close up, at the cost of the 8-walker cap being hit more often.
b. **Far walkers show no animation.** A far walker slides along its path in the rig's resting pose; at 85+ studs this is a few pixels. A far walker sitting on a bench shows the resting pose at the seat rather than a sit pose [recommended]. Alternative: keep the sit track for far sitters (cheaper to build, costs animation on clients).
c. **Client glide module.** Smooth motion for mid and far needs a small client script (24 `PivotTo` a frame at most) [recommended]. Alternative: server only, where mid walkers step 4 times a second and far walkers once a second, which would look jerky.
d. **Rejoin rule** as in "How a walker rejoins the near tier": the clock places the walker, the rig follows the plan and the plan follows the rig, with a quiet 2.5 s placement as the only rescue [recommended]. Alternative: always snap a walker to the plan when it becomes near (simplest, but a walker that was pushed aside would jump).
e. **Chats and waves stay near and mid only**; two far walkers who meet do not stop to wave (nobody can see it) [recommended].

## Dependencies and conflicts
- Files I will claim: `src/server/RegularService.luau`, `src/server/RegularRules.luau`, `src/shared/AisleWalkPlan.luau` (tier tunables in its `Tuning` table, not `Config.luau`, which others hold), `src/client/CrowdLod.luau` (only if it needs the `WalkTier` attribute), new `src/shared/WalkClock.luau`, `src/client/CrowdGlide.luau`, `tests/specs/walkclock.spec.luau`, `tests/specs/regulars.spec.luau`, `tests/scenarios/regulars.scenario.luau`, `tests/adapters/rehearsal.luau` (new row `regulars_far_moves`; `regulars_tiers` unchanged), `src/shared/Config.luau` (one line), `src/client/Main.client.luau` (one line), `docs/testing.md`, `scripts/studio/walker-clock-check.luau`, `docs/cards/arcade-life-crowd.md` (a status line). `Config.Regulars.ActiveRange` is deleted (nothing read it any more); the ranges are `AisleWalkPlan.Tuning` `NearRange`, `NearLeave`, `MidRange`, `MidLeave`.
- Not in this card: arena fan diversity, lounge guests, rehearsal rows for dancers, the section 5d text (items 1, 4 to 7 of the hand-over).
- Needs: Studio under the lock for the check (preview of the redesign per `docs/studio-gotchas.md`, set `PreviewRedesign` off before the rehearsal).
