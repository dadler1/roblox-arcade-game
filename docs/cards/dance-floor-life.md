# Card pack: Dance floor life (an animated DJ and a floor of dancers)
Slug: dance-floor-life · Trends brief: current · Date: 2026-11-03
Lane: Standard (world + one client loop; no UI, no economy, no save data) · Risk: medium (new rigs, new client loop, a budget)
Owner: npc-life · Agents run: none of the design agents (scope fixed by Daniel's request); `code-reviewer` after the build.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (a: procedural dances, in chat 2026-11-03; b to e: recommendations stand unless he says otherwise) | [x] |
| Built (the pure plan, motion, service, client loop; the module names differ from the plan below: `DancePlan` holds the level of detail, `DanceService` builds the rigs, `NpcRig` is the shared rig builder, `Dance.client` starts `DanceFloor`) | [x] |
| Code review (docs/reviews/dance-floor-life-code.md): fix first, 0 Blocker, 2 Major, 7 Minor; fixes applied except the rehearsal rows | [~] |
| Studio rehearsal (new `dance_*` rows) and a 10-minute look | [ ] rows wait for `tests/adapters/rehearsal.luau` (held by aura-arena) and `budgets.json` (arcade-floor); `scripts/studio/dance-check.luau` gives the numbers meanwhile: 11 rigs, 188 parts of 260, 0 overlaps, 0 prompts, all in the Regulars collision group |
| Phone FPS (Daniel, device) | [ ] |
| Commit | [ ] |

## The problem
The Show Lounge's dance floor (`WestWingPlan`, layout x -192..-140, z -58..2, floor -1.2 in the blockout, slab + 4x4 pads + mirror ball) and the DJ booth (hero mesh at (-231.2, stage top 4, -28), facing +x, stage deck x -240..-210) have no people. Daniel: "looks empty and eerie".

## Design
- **Who.** One DJ rig on the stage behind the booth, plus **10 dancers** on the floor: 11 animated rigs in all (the cap). They are the aisle walkers' kind of rig (R15, `NpcLooks` outfits so they are palette-true, kid-appropriate and distinct from each other), extras only: no prompt, no name tag, no challenge, no collision with players (the `Regulars` collision group).
- **Where.** Dancers: seeded blue-noise placement over the floor polygon (minimum 3.4 studs apart, 1.5 from the slab edge, nobody on the DJ's lane or the stage ramp), grouped into 3 loose clusters of 2 to 4 plus a few singles, never a grid. Each faces a seeded direction near the stage or a partner. Placement is a pure function `DancePlan.place(layout, cfg)` (Lune-testable).
- **How they dance (decision a).** Recommended: **procedural dances** driven on the client: a pure `DanceMotion.pose(style, t, phase)` returns the Motor6D `Transform` offsets for 12 joints, and a client loop writes them. Six styles: bounce, arm-wave, two-step, disco point, sway-and-clap, spin-step (plus a DJ style: head nod, one hand on the deck, one arm up). Each dancer has a seeded style, speed (0.9x to 1.15x) and phase, so no two are in step. No published assets are needed, so it works the moment it is built and in every place. The alternative is real `Animation` assets (KeyframeSequences built with a Studio script, published by Daniel to the group, ids in `Config`): smoother at low frame rates, but it needs Daniel to publish about 7 animations before anything moves in the live game.
- **Cost on phones.** The server only builds and parks the rigs (anchored, no Humanoid state changes, no MoveTo: zero server cost per frame). The client loop (`DanceLod`, modelled on `CrowdLod`/`ArenaCrowd`): one shared loop, **10 Hz** beyond 40 studs and every frame within 40 studs for at most 4 rigs, **80 studs** range (beyond it nobody animates), and nothing animates at graphics quality 3 or below (they stand still in a pose). Animated rigs are capped at **11**; parts budget 11 x 20 = about 220 (`DanceBudget`, in `Config`, separate from the aisle walkers' 480).
- **DJ.** Studio-made pose style on the booth; a light-bar pulse is not added (no new lights; the room's existing magenta underglow stays).
- **Music.** Not in this card (an audio source is a separate card; flag it as a follow-up).
- **Interplay.** Dancers stay put (they do not join the aisle walkers' graph). They hide with the rest at distance because the floor is in the Show Lounge's streaming cell.

## Acceptance criteria
1. 1 DJ and 10 dancers exist after the cutover, are on the floor polygon (DJ on the stage deck behind the booth), none overlaps a pad, the booth, a speaker stack or another dancer (min 3.4 studs).
2. Placement is seeded, deterministic, and not a grid (spec: no two dancers share an x or z within 0.5 studs; clusters and singles both occur).
3. Each dancer's look comes from `NpcLooks` (palette tokens, neighbours differ), the skin set is the documented eight.
4. At most 11 rigs animate; none animates beyond 80 studs or at quality 3 or lower; nobody is animated at 10 Hz when closer than 40 studs and in the top 4 nearest (spec on the pure `DanceLod.plan`).
5. Poses are bounded: every joint offset stays within the R15 limits (spec scans `DanceMotion` for max angle per style) and never moves a rig's root.
6. Parts of the dancers and DJ at most the new budget (about 220, `budgets.json` row `dancers_parts`); the West wing's own 850 parts budget is not used.
7. Players walk through dancers (collision group, same rule as the aisle walkers); dancers have no prompt or name tag.
8. A before/after screenshot of the dance floor from the entrance door and from the DJ booth.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 positions | L1 + L3 | `lune run tests/run dance`; rehearsal `dance_world` | rehearsal.json | todo |
| AC2 seeded, loose | L1 | `dance.spec` | check output | todo |
| AC3 looks | L1 | `dance.spec`, `npclooks.spec` | check output | todo |
| AC4 LOD | L1 | `dance.spec` (pure `DanceLod.plan`) + source scan | check output | todo |
| AC5 pose limits | L1 | `dance.spec` | check output | todo |
| AC6 parts | L3 | `budgets.json` `dancers_parts` | rehearsal.json | todo |
| AC7 collision, no prompt | L3 | rehearsal `dance_rigs` | rehearsal.json | todo |
| AC8 shots | L4 | Studio screenshots | `docs/reviews/dance-floor-life/*.jpg` | todo |
| Phone FPS | L6 | `docs/phone-test.md` | Daniel's note | todo |

## Decisions for Daniel
a. **Dance method.** Procedural client-driven dances, no published assets [recommended], or published Animation assets (smoother, but you publish about 7 first).
b. **Count.** 10 dancers and 1 DJ (the cap is 11 animated rigs) [recommended]; or more (each extra rig costs about 20 parts and a Motor6D write on the client).
c. **Quality gate.** Dancers stand still at graphics quality 3 and below [recommended, like the aisle walkers' LOD].
d. **Music.** Leave out; no sound in this card [recommended]; a separate card for a looping track (needs an audio asset from Pro Sound Effects only).
e. **Where the DJ stands.** Behind the booth on the stage deck, facing the floor [recommended].

## Dependencies and conflicts
- `WestWingPlan`/`WestWingDress` are not claimed by anyone right now. I read them for the floor and booth; I add the dancers in a new `DanceDress` module (built after the cutover, like the regulars) so the West wing's 850-part budget and `westwing.spec` stay as they are. New files (checked against `git ls-files`): `src/shared/DancePlan.luau`, `DanceMotion.luau`, `src/server/DanceService.luau`, `src/client/DanceLod.luau`, `tests/specs/dance.spec.luau`.
- Shares `NpcLooks` and the rig builder with `RegularService`; I extract the builder into a shared function rather than copy it (touches `RegularService`, nobody else claims it).
