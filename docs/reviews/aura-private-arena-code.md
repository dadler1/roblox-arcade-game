## Code review: aura-private-arena (review)
Lane: Risk high (+ UI copy, L3 world) · Risk: high · Trends brief: current (review by 2026-12-31)

Reviewed the uncommitted working tree on 2026-11-03. The build changed while I was reading it: `exitPart` now calls `AuraRooms.streamHome`, `exitMatch` spawns one thread per part for "room", the sweep retries a timeout (`MaxRingSeconds`, `TimeoutRetrySeconds`), and `AuraRooms.standUp` was added. The findings below are against the later state. Line numbers are as of that read and may drift.

**Verdict:** fix first (2 Blockers, 5 Majors, 6 Minors).

**Checks:** `scripts/check.sh --summary` fails. Two of the errors are in this card's files:
- `src/client/MogCutscene.luau(88,2)`: TypeError, `Frame?` could be nil (the new uncommitted `fadeFrame:SetAttribute("IntendedOverlap", ...)` line).
- `src/server/AuraRooms.luau(483,3)`: DeprecatedApi, `LoadCharacter`.

The rest are sibling sessions' and are not counted here: `crowdplan.spec` type error, `arenadress.spec` and `crowd.spec` crashes. The `firststeps.spec` pitch-line failure was a race with the aura-rename edit; it passes on a re-run. This card's specs all pass when run alone: aurarooms 129, aurastandin 62, auraroomplan 272, mogplacement 168, zoneaesthetics 507, firststeps 66, mog.scenario 115.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Blocker | src/client/MogCutscene.luau:88 | `fadeFrame` is typed `Frame?`, so `fadeFrame:SetAttribute(...)` fails the type check | The commit hook refuses the commit | Use `(fadeFrame :: Frame):SetAttribute(...)`, or set the attribute inside the `UI.make` props |
| Blocker | src/server/AuraRooms.luau:483 | `player:LoadCharacter()` is flagged DeprecatedApi in the check summary | The check fails | Use `player:LoadCharacterAsync()` (already inside a `task.spawn` + pcall) |
| Major | src/server/AuraRooms.luau:573-588 (sweep) with :490 `returnStranded` | The strand sweep treats a dead avatar as a stranded one. `probe` says not in battle, because `exitPart` cleared `matchOf`; the dead character's HumanoidRootPart is still on the ring floor; `RespawnTime` is the default 5 s and nothing in `src` changes it. So about 3-4 s after a death, `returnStranded` pivots the corpse to the stand-in's spot and destroys the stand-in. | A child resets in a ring. The idling stand-in vanishes and their collapsed body appears in the hall, a second before the respawn. That is the "ghost / hint of the battle" the 2026-11-03 lesson forbids. The scenario misses it because it respawns after 1 s (tests/scenarios/aurarooms.scenario.luau:342), and in the "never respawning" case (:350) the sweep is what removes the stand-in. | Skip players whose humanoid is dead (or missing) and players with `pendingReturn` (`probe`'s second value). Add an L2 case that waits 5 s before `LoadCharacter`. |
| Major (needs Studio to confirm) | src/shared/AuraStandIn.luau:54 (`PartProps.Anchored = true`), used by AuraRooms.luau:190-194 for stand-ins and `cloneRig` | Every BasePart of the clone is anchored. Motor6D animation does not move anchored limbs, so `playIdle` (AuraRooms.luau:219) and every `playAnimation` on the regular's ring clone have no visible effect. AC4 itself asks for both "every part anchored" and "idle animation playing". | (1) The stand-in freezes in whatever pose the player had when it was cloned: mid-stride, mid-emote, or, for a seated player, a sitting pose hovering at standing height at the step-out spot. That reads as a statue, not idling. (2) Against a regular, the ring clone never plays its moves (MogService.luau:1021), victory or consolation animations; the regular was animated on the old pad. | Anchor only HumanoidRootPart. Keep CanCollide, CanQuery and CanTouch off on every part, and set the limbs Massless. Update AC4 and the `aurastandin`/`aurarooms` checks to match. Add a rehearsal row that reads a stand-in limb's CFrame twice, 0.5 s apart. |
| Major | src/server/MogService.luau:497 (`chooseLayout` fallback) and :599-600 (`spectate` gate) | `spectate` is skipped only for `layout == "room"`. When `bodyReady` is false or `AuraRooms.claim` fails (ring build error), a casual battle falls back to "inPlace" and still broadcasts MogShow to everyone within range; `ArenaCrowd` cheers on any MogShow. | A ring fails to build, and the casual battle is played in place with MogShow sent to nearby players. This breaks AC1 ("no MogShow for a casual battle") and D3 ("nobody can watch a casual battle"). | Gate `spectate` on `m.tournament` (only tournaments are public), or refuse the start with the busy notice instead of falling back when rings are on |
| Major | src/server/MogService.luau:683-695 with :698-706 | `exitPart` sets `part.exited` and then yields in `streamHome` (up to `ReturnStreamSeconds`) before `warpBack`. `exitMatch` now runs both parts in parallel. So the second thread sees both `exited` and calls `finishMatch`, which releases the ring while the first player is still in it. `pool:claim` takes the lowest free index, so the next battle gets this ring. | Two quick battles: battle B claims ring 1 while player A from battle A is still standing in it for up to a second. If B warps in first, B's players see a stranger in their "private" ring. | Mark the part out (or count returns) after `warpBack`, and call `finishMatch` only when both returns are done; or keep the ring held until every `returnCF` owner is out |
| Major | src/server/MogService.luau:683-692 | When the player leaves during that `streamHome` yield, `onRemoving` has already cleared `pendingReturn`. `warpBack` then finds no body and writes `pendingReturn[player]` again (plan "onSpawn"). | A Player object is kept in `pendingReturn` after it has left (a small leak per disconnect at the end of a battle). The sweep's `probe` reports "pending" for a gone player; that is harmless only because `ownerPresent` is checked first. | After the yield: `if not part.player.Parent then return end` before `warpBack`, or skip the onSpawn plan when `player.Parent == nil` |
| Minor | src/server/MogService.luau:722 (`doRematch`) | `startMatch` is not protected. If it throws, the old match is already `finished` and `handedOver`, `m.room` is nil, `roomMatch[ring]` still points to the finished match, and `matchOf` still points to it. The sweep's `probe` then says "in battle" forever, and `timeoutMatch` returns early because the match is finished. | Both players stay in the ring until they reset or leave (reset is available, so they are not fully trapped), and the ring leaks for the server's life | pcall `startMatch`; on failure clear `handedOver` and `finished`, restore `m.room`, then `exitMatch(m, "error")` |
| Minor | src/server/MogService.luau:927-928 (`endNoResult` when `placeRig` fails, :1095) | A clone failure ends the battle with reason "report". | The client shows the report-ending wording to a player who reported nobody | Pass `"error"` through `conclude`'s new `why` |
| Minor | src/server/AuraRooms.luau:199-201 | Attributes are cleared on the clone's root only. Descendants keep theirs (for example `PetAnchor` with `Home`, `PetStyle`, `PetTricks` on the stand-in's root), but the Chosen design says the aura value is the only attribute. | A future client system that reads descendant attributes treats the stand-in as a live avatar | Clear attributes on every descendant inside the same loop that removes tags |
| Minor | src/server/AuraRooms.luau:248, :293, :477 | Inline numbers: ray +4 / -24, pet home fallback `(2,1,2)`, spawn +5 | Convention only | Move them to `Config.AuraStandIn` / `Config.AuraRooms` |
| Minor | src/server/MogPlacement.luau (layout returns "full") vs MogService.luau:485-497 | `chooseLayout` treats "full" as "inPlace". It is unreachable today only because `ringsFull()` is checked with no yield before it. | A future yield added between the check and `startMatch` would play a casual battle in the hall | Return nil from `chooseLayout` on "full" and have `startMatch` callers refuse |
| Minor | src/shared/AuraRoomPlan.luau:205-240 | The truss and spot cans are primitive Parts, not the ArcadeKit `Truss`/`SpotCan` the pack names (2026-11-03 "basic objects" lesson) | The ring wide shot shows box trusses | Use the kit meshes, or record the deviation in the pack with Daniel |

**Acceptance criteria**

| Criterion | Status | Where |
|---|---|---|
| AC1 | met on the ring path; the fallback leaks MogShow (Major above) | MogService.luau:599-600, aurarooms.scenario:94 |
| AC2 | met (L2) | `start` message `layout`/`marks`; aurarooms.scenario:94 |
| AC3 | met | `ringsFull` in onChallenge, onRespond and startNpc; AuraRoomPlan pool; aurarooms.scenario:244 |
| AC4 | not met as written (anchored limbs cannot play idle): needs Studio | AuraStandIn.luau:54, AuraRooms.luau:219 |
| AC5 | met in L2, but a real 5 s respawn breaks it (corpse Major) | AuraRooms sweep; aurarooms.scenario:311, :329, :350 |
| AC6 | met | MogPlacement.returnPlan; warpBack; `pendingReturn` only ever gets `returnCF` |
| AC7 | met | sweep + returnStranded; aurarooms.scenario:387 |
| AC8 | met | timeoutMatch + sweep retry; aurarooms.scenario:365 |
| AC9 | met | doRematch carries `room`; aurarooms.scenario:427 |
| AC10 | met (L2); facing needs Studio | placeRig/cloneRig, RegularService tick, `release` destroys `rigs` |
| AC11 | met | aurarooms.scenario:474 (not in `tournament.scenario` as the plan says) |
| AC12 | needs Studio | rehearsal `tournament_*` |
| AC13 | met | aurarooms.scenario:505 |
| AC14 | met (L1); L3 `ring_budget` pending | auraroomplan.spec, zoneaesthetics.spec |
| AC15 | needs Studio | rehearsal `mog_start` |
| AC16 | met | FirstSteps.pickRegular, FirstHint `regularTarget` returns nil, Quests `mogTarget` |
| AC17 | needs Studio | followPet network-owner flip, `stillPetCopy` |
| AC18 | met | no addTickets/TicketService in the diff; the noResult path skips QuestService |
| UI-1 to UI-7 | needs Studio (L4) | |

**Missing or untestable criteria**
- No criterion covers what others see when a player dies in a ring (the corpse case).
- No criterion says the stand-in visibly animates or holds a neutral pose; AC4 contradicts itself.
- No criterion says a released ring is empty before it is reused.
- "Proximity voice is heard at the ring" is accepted in the pack but not tested anywhere.
- AC1 does not say whether the kill-switch "inPlace" path may broadcast MogShow.

**Risk checks**
- **Value safety:** no ticket, Flex, item or product path in the diff (AC18). Clean.
- **Remote abuse:** no new remotes. `MogChallenge`, `MogRespond` and the regular prompt keep their validation; the client cannot name or pick a ring (claim is server-side, lowest free index). Each player can have only one stand-in (`book:has`) and the server at most 12; a rematch makes no new clone. Clean.
- **Persistence:** ProfileSchema and DataService are untouched; rings and stand-ins are runtime only, outside `Workspace.Venue`. Clean.
- **Receipts:** untouched.
- **Never trapped:** the strand sweep, the timeout with retry, `MaxRingSeconds` and reset all work. Gaps: the rematch-throw case (Minor) and the corpse case (Major).
- **Privacy:** spectate is silent for "room". The stand-in carries the display name only, `Aura` is frozen, and BillboardGuis are stripped. The report flow is unchanged (`onReport` → `endNoResult` → everyone is returned).

**Missing tests**
- L2: a death followed by a respawn after the real default 5 s (`RespawnTime`): the stand-in stays and no character is moved to the spot before the respawn.
- L2: two back-to-back battles; no new battle's warp lands in a ring before the previous occupant has left it.
- L2: `startMatch` throws inside `doRematch`.
- L2: a disconnect during the `streamHome` yield leaves no `pendingReturn` entry.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC1, AC2, AC5-AC9, AC13 (aurarooms) | L2 | yes | yes (129) |
| AC3 | L1 + L2 | yes | yes |
| AC4 (aurastandin) | L1 + L2 | yes | yes, but it checks the contradictory anchoring |
| AC6 (mogplacement) | L1 | yes | yes |
| AC10 (`regulars.scenario` per the plan) | L2 | covered by aurarooms:211 instead | yes |
| AC11 (`tournament.scenario` per the plan) | L2 | covered by aurarooms:474; no new tournament.scenario case | yes |
| AC14 (auraroomplan, zoneaesthetics) | L1 | yes | yes |
| AC16 (firststeps) | L1 | yes | yes on a re-run |
| AC18 (aurastandin source scan) | L1 | yes | yes |
| AC12, AC15, AC17, arena_empty, standin_present, ring_budget | L3 | the rehearsal adapter has the rows (tests/adapters/rehearsal.luau:702-724) | not run (left to the Studio agents) |
| UI-1 to UI-7 | L4 | | left to the Studio agents |

The pack's Status column still says "todo" on every row; update it to point at these tests.

**Trends and lessons applied.** The trends guidance on block lists and Duels-off made me confirm that friends-only and `isBlockedPair` still run before any ring is claimed. Its pet-motion guidance made me check the pet code: the pet stays client-owned, and the server takes it over for only 0.25 s. Quality-lessons rows applied:
- 2026-11-03 private battles (a way home that cannot fail, no ghost or hint of the battle): the corpse, early-release and rematch findings.
- Zone aesthetic map: the AuraRings off-venue entry exists, with mogStage tokens and no cream.
- 2026-11-03 basic objects: the box truss.

**Design-review lens:** I did not view the ring (no Studio in this review), and the `frontend-design` skill was not available. The ring wide shot and the stand-in at 15 studs must go through `docs/design-review-lens.md` in the L4 row.

## Re-review

## Code review: aura-private-arena (re-review pass 2 of 2)
Lane: Risk high (+ UI copy, L3 world) · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict:** ready. No Blocker or Major is open. Two new Minors, and three earlier Minors are kept on purpose. The Studio rows (AC12, AC15, AC17, UI-1 to UI-7, the seated, pet and stream behaviours) still need the Studio agents.

**Checks:** `scripts/check.sh --summary` reports "99636 checks, 0 failed, 98 spec files. All checks passed." (the whole tree, run 2026-11-03).

| Previous finding | Status | file:line |
|---|---|---|
| Blocker: MogCutscene `Frame?` type error | fixed | src/client/MogCutscene.luau:80-89 (a local `frame`, then `fadeFrame = frame`) |
| Blocker: `LoadCharacter` DeprecatedApi | fixed: the check is green. `LoadCharacter` stays, which is accepted because DevCommands uses the same call and the linter only prints a note | src/server/AuraRooms.luau:485-491 |
| Major: the sweep pivoted a dead avatar | fixed. The sweep skips a dead humanoid and a pending return. L2 tests the body before the fake's 5 s respawn (it is not moved and the stand-in stays) | AuraRooms.luau:582-588; tests/scenarios/aurarooms.scenario.luau:357-375 |
| Major: anchored limbs could not idle | fixed in code; still needs Studio to see it move. Only `HumanoidRootPart` is anchored, and a pet copy is anchored whole. Every part is non-colliding, non-query and non-touch | AuraRooms.luau:194-199; src/shared/AuraStandIn.luau:56-57; aurarooms.scenario:139; aurastandin.spec:41 |
| Major: the in-place fallback broadcast MogShow | fixed: `spectate` returns unless `m.tournament`, and that also covers "closed" in `finishMatch` | src/server/MogService.luau:599-602 |
| Major: the ring was released while a player was still in it | fixed. `part.returned` is set after `warpBack` and `send`. `finishMatch` runs only when both parts have `returned`. `flow:finish` waits for that too, so neither player can start a new battle (`flow:begin` at :1705, :1811) during the yield | MogService.luau:688-698 |
| Major: a leaver left behind a `pendingReturn` entry | fixed: `onSpawn` writes only when `part.player.Parent` is set | MogService.luau:589-590 |
| Minor: `doRematch` threw with nothing to catch it | fixed for the likely throws, with one gap left (new Minor N2) | MogService.luau:725-734 |
| Minor: a clone failure was reported as "report" | fixed: `endNoResult(m, "error")` passes the reason through `conclude` | MogService.luau:939-950, :1118 |
| Minor: attributes cleared on the clone's root only | fixed: they are cleared on every descendant | AuraRooms.luau:187-206 |
| Minor: inline numbers | not fixed (on purpose). Accepted as a convention gap | AuraRooms.luau:253, :258, :298, :482 |
| Minor: `chooseLayout` treats "full" as "inPlace" | not fixed. It is still unreachable today, and it no longer leaks MogShow | MogService.luau:497 |
| Minor: box truss instead of the ArcadeKit meshes | not fixed (on purpose). The deviation is recorded in the pack (docs/cards/aura-private-arena.md:79). Daniel should see the ring wide shot, because the 2026-11-03 "basic objects" lesson applies | src/shared/AuraRoomPlan.luau |

**New findings (changed lines only)**

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor (N1) | src/server/MogService.luau:853 and :919 | The leaver's `exitPart` is called directly, not through `task.spawn`. For a ring battle where the leaver is alive and still in the game (the Leave button, or Done during the end beat), it now yields in `streamHome` for up to `ReturnStreamSeconds` (1 s) inside `conclude` or `forfeit`. | Bea presses Leave in a ring. `conclude` waits up to 1 s before it sends `onDone`, spawns the stage direction and spawns `runEnding`, so Ann's victory animation plays up to 1 s after her "over" screen. The MogLeave handler also holds its thread for that second. Nothing is lost or trapped: `concluded` and the `exited`/`returned` guards hold. | For `m.layout == "room"`, call `task.spawn(exitPart, ...)` in both places, as `exitMatch` already does |
| Minor (N2) | MogService.luau:725-734 with :1217 and :1253 | If `startMatch` throws after it sets `matchOf[player] = fresh` (:1253), the old match's `exitPart` will not clear `matchOf`, because it checks `matchOf[part.player] == m`. | Both players are sent home, but `matchOf` still points at the half-built match. The player then gets "Busy" on every challenge (:1756) until they rejoin. Only `send`, `stamp` or `Connect` can throw there, so this is very unlikely. | On failure, clear `matchOf[p]` for both players when it is not `m`, or set `matchOf` last in `startMatch` |

**Hard look at the areas you named (no bug found)**
- **`exitPart`, `returned` and the `task.spawn` order:** `task.spawn` runs each `exitPart` at once, up to its yield. When streaming is off, the two threads finish in order, and the second one calls `finishMatch`. The `prefetch` in `conclude` then finds `returnCF` nil and skips. When streaming is on, `prefetch` repeats the stream request, which does no harm. Every step between `exited` and `returned` is either pcalled or has no yield (`streamHome` and `warpBack` are pcalled, and `send` checks `Parent`), so `returned` is always set and the ring cannot leak.
- **`conclude` with no result, and tournaments:** `endNoResult` and `timeoutMatch` return right after `exitMatch`. A tournament is never "room", so its `exitMatch` stays synchronous, and `onDone` still runs after `finishMatch`, as before. The `run()` error path calls `conclude` (forfeit, so no rematch is offered) and then `exitMatch`. `runEnding` sleeps until `finished` or `endsClock`, so it does nothing during the yield. A second `exitMatch` (from `runEnding` after `noRematch`, or the 5 s timeout retry) stops on `exited`.
- **Sweep during the yield:** `matchOf` is cleared before `streamHome`, so `probe` says "not in battle" for at most 1 s. Two thresholds sit above that: `StrandGraceSeconds` (3) and `OrphanGraceSeconds` (3). So the sweep neither moves the player nor drops the stand-in early. `returnStranded` runs on its own thread. `strandedSince` is reset when it spawns, so two returns cannot overlap (3 s grace against a 1 s yield).
- **Death in a ring:** `exitPart` for the leaver streams, then writes `pendingReturn`, about 1 s before the 5 s respawn. The stand-in is kept for up to `ReturnPendingSeconds` plus grace (18 s).

**Risk checks (pass 2):** Value safety is still clean: the fix diff has no ticket, Flex, item or product path. Remote abuse: no new remotes, and the regular challenge now refuses `RingsFull` before the cooldown is spent (MogService.luau:1766). Persistence and receipts: untouched. Never trapped: the corpse case is closed. The absolute `MaxRingSeconds` plus the 5 s timeout retry put a hard ceiling on how long a ring is held.

**Missing tests (still)**
- L2 never runs the streaming yield. The fake world has no `StreamingEnabled` and no `RequestStreamAroundAsync` (grep of `tests/`), so `streamHome` returns at once and the new `returned`/`task.spawn` order is only tested for the zero-yield case. A fake `RequestStreamAroundAsync` that waits 0.8 s would test the order the Major fix depends on.
- From pass 1, still not added: back-to-back battles reusing ring 1, `startMatch` throwing inside `doRematch`, and a disconnect during the `streamHome` yield.
- The "dying and never respawning" scenario actually respawns after 5 s in the fake (its own comment at :368 says so). It still covers the corpse window. Rename it, or turn auto-load off in that case.

**Test plan:** the rows are unchanged from pass 1. The AC4 row now tests root-only anchoring (aurastandin.spec:41, aurarooms.scenario:139) and passes. The L3 and L4 rows are left to the Studio agents.

Pass 2 of 2 is closed with no Blocker or Major open, so this does not go to Daniel.
