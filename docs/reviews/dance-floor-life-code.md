## Code review: dance-floor-life (review)
Lane: Standard · Risk: medium · Trends brief: current (review by 2026-12-31). The pet-motion guidance (client only, cheap per rig, skips far or hidden rigs, cleans up) shaped the LOD and cleanup checks. Quality lessons applied: the flaw-review rule is for art, not applicable here; the zone-aesthetic rule gave no new constraint (no colours chosen in this diff, looks come from NpcLooks).

**Verdict** — fix first (2 Major, no Blocker). Logic, determinism, LOD and limits are sound.

**Checks** — `scripts/check.sh --summary`: red, but not from this card. Failures: `src/client/AuraTags.luau(275)` type error, `doorway.spec` crash at `DoorwayPlan.luau:206` (both other agents' dirty files). `dance.spec` itself ran with no failure; 103817 checks, 1 failed spec (doorway). No files of this card are named in the lint output.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | tests/adapters/rehearsal.luau, tests/adapters/budgets.json | The pack's L3 rows `dance_world`, `dance_rigs` and the `dancers_parts` budget row do not exist (grep for "dance" in both files finds nothing). AC1, AC6 and AC7 therefore have no automatic L3 evidence; `dance-check.luau` and the `dancers` audit in DevCommands exist but are not wired into the rehearsal. | A later change to the floor or the rig builder puts 300 parts or a prompt on a dancer and nothing fails. | Add the rows reading `DanceService.stats()` (rigs 11, parts <= 260, wrongGroup 0, prompts 0, tags 0, dj true, onFloor 10) and the budget row. |
| Major | tests/specs/dance.spec.luau (AC3) | The test plan lists `dance.spec` for AC3 (looks from NpcLooks, neighbours differ), but the spec never calls `NpcLooks.assign(DancePlan.roster(), Tuning.Seed)`. It only checks the roster length. | A roster change (for instance the DJ key) makes `assign` give up after `Attempts` and return a best-effort look set with two neighbours in the same outfit; nothing notices. | Assert in the spec that `assign` succeeds for the roster, each key has a look, and adjacent keys differ in outfit and hat. |
| Minor | src/client/DanceFloor.luau:47,70-72,112 | A removed model leaves `rigs` only when `ChildRemoved` fires on its folder. If the whole `Dancers` folder is removed (`devRestart` destroys it, the new build adds a second folder), the old models keep `Parent == oldFolder`, pass the `model.Parent` test, are measured and animated, take LOD slots from the cap of 11 and collide on `model.Name` in `modes`. | Dev restart while a client is in the lounge: stale rigs animated at a stale spot, new rigs sharing names with them, and some of the 11 slots wasted. | Use `model:IsDescendantOf(workspace)` in `plan` and drop dead entries there; optionally also clear on the folder's `Destroying`. |
| Minor | src/server/DanceService.lua:44-68,118 | `build` checks `generation` before `place`, but `place` yields (`CreateHumanoidModelFromDescription`). A `devRestart` during that yield lets the old build parent its rig into the new `folder` upvalue and insert it into `rigs`. | Dev only: 12 rigs, two named `Dancer_03`. | Capture the folder in a local, re-check `generation` after `place` and destroy the model if stale. |
| Minor | src/server/NpcRig.luau:1-5 vs RegularService | The pack said the builder would be extracted and shared; the header admits RegularService keeps its own copy. Two copies of the HumanoidDescription/sleeve/face logic will drift. | A change to NPC look handling hits aisle walkers but not dancers. | Make RegularService call `NpcRig.build` (separate card is fine) or note the follow-up in the pack. |
| Minor | src/server/DanceService.luau:23, DancePlan.luau:36 | `CollisionGroup = "Regulars"` is duplicated as a literal and the group is registered only inside `RegularService.start()`; `Main.server` happens to start it first. | Reordering the `start()` calls or a layout where RegularService returns early leaves the group unregistered and the assignment errors or rigs collide with players (`CanCollide=false` limits the damage). | Read the name from `Config.Regulars.CollisionGroup` and register it idempotently in DanceService. |
| Minor | tests/specs/dance.spec.luau:100-134 | The "R15 limits" in `DanceMotion.Limits` are the module's own numbers, so the scan only proves the poses stay inside what the author chose. | A wrong limit (for example knee 2.0) passes silently; the real constraint ranges were not checked. | State in the header that these are chosen, conservative limits, or cross-check against the R15 AnimationConstraint ranges once in Studio. |
| Minor | src/shared/DancePlan.luau:41,55-120 | Placement uses `math.sin` noise. Lune and the Roblox engine may differ in the last bits of `sin`, so the live floor may not be the floor the spec tested; the constraints hold by construction, but the count can fall under 10 if the cluster loop (30 tries) fails for a member and the singles loop (200 tries) runs out. | Live floor with 9 dancers; the spec would not see it. | The rehearsal row above (dancers == 10) covers it; keep it. |
| Minor | src/shared/DanceMotion.luau:60-190 | Each `pose` allocates about 10 to 11 tables; 4 rigs at 60 fps plus 7 at 10 Hz is about 3k short-lived tables a second. Not a hot spot, but on a low-end phone it is garbage you can avoid. | Minor GC pressure only. | Optional: reuse a pose table per style. |

**Checked and fine:** `facingYaw` maths (front is -Z), DJ stands at the deck end facing the room; `lod` is deterministic (distance then id), caps at 11, honours 80 studs / 40 studs / 4 full / quality gate; `rest()` runs once when a rig leaves range; cleanup of the loop (one Heartbeat, started once; folder watchers only on `workspace`); streaming: atomic models re-tracked on `ChildAdded`; shared clock `GetServerTimeNow` keeps all clients in time and stays far below 2^53; no remote, no client trust, no value/save path, so the high-risk checks do not apply. Server cost: rigs are anchored, no loop on the server (a server Humanoid per rig still runs its own state machine, as the aisle walkers do; not new). Tabs, `--!nonstrict`, header comments and a `Tuning` table present; no real brands; looks come from NpcLooks so palette and kid-appropriateness follow that module.

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| 1 positions (11 rigs, on floor, DJ on deck, no overlap) | met for floor and gap; speaker stacks, pads and booth overlap are not in Lune; Studio run reported 0 overlaps | dance.spec:29-34,93-98; DanceService.stats |
| 2 seeded, not a grid, clusters and singles | met | dance.spec:37-72 |
| 3 looks from NpcLooks, neighbours differ | code met (DanceService:54), **no test** | see Major |
| 4 LOD caps, 80 studs, 40 studs / 4, quality 3 | met | DancePlan.lod; dance.spec:141-169 |
| 5 poses bounded, root not moved | met (limits are self-chosen; the Root joint moves up to 0.7 stud, the HumanoidRootPart never) | dance.spec:100-134 |
| 6 parts <= budget | needs Studio; measured 188 of 260, no `budgets.json` row | see Major |
| 7 collision group, no prompt or tag | needs Studio; measured, `stats` exposes it, no rehearsal row | see Major |
| 8 before/after screenshots | not met: `docs/reviews/dance-floor-life/` does not exist | needs Studio |

**Missing or untestable criteria** — Nothing covers that the joints really move on a device (the client loop is Studio only); the pack's phone FPS row is Daniel's. The pack's Status still shows Built unchecked and mentions `DanceLod.luau` / `DanceDress`, which became `DancePlan.lod` and `DanceService`; update the pack.

**Missing tests** — AC3 roster assignment (above). A pure test that every style's pose is a finite number for large `t` (about 1.7e9) would pin the server-clock behaviour.

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC1 positions | L1 | yes (dance.spec) | yes |
| AC1 `dance_world` | L3 | no | n/a |
| AC2 | L1 | yes | yes |
| AC3 | L1 | no (npclooks.spec generic only) | n/a |
| AC4 | L1 | yes (no source scan row) | yes |
| AC5 | L1 | yes | yes |
| AC6 `dancers_parts` | L3 | no | n/a |
| AC7 `dance_rigs` | L3 | no | n/a |
| AC8, phone FPS | L4 / L6 | not yet (Studio agents, Daniel) | n/a |
