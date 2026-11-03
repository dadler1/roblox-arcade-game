# Test report: aura-private-arena (studio rehearsal)

Date: 2026-11-03 · Layer(s): L3 · Commit: eefa76f plus the follow-up fix below (uncommitted when run) · Duration: 87 s wall clock, 65.5 s in the phases (final run `2026-11-03-112310`)

## Verdict

Fail on 3 rows that are about the harness, not the aura rings (the cutover rows, see Failures); every aura row and every tournament row passes. The first run found a real bug (stand-in limbs and torso collided), fixed in `AuraRooms.depart`, and the third run proves it. 27 of 30 rows pass.

- `arena_empty`, `standin_present`, `ring_budget`, `mog_start`, `mog_return`, `mog_beats` pass; the beats are within 19 ms of the plan (budget 25 ms).
- The tournament still runs end to end: bracket of 3 matches decided, a champion after 30 s, +10 Flex for the semi.
- Console: 0 errors, 2 server and 1 client warning, all on the allowlist.

## Results (final run 2026-11-03-112310)

| Id | Layer | Result | Detail and numbers | Evidence path |
|---|---|---|---|---|
| mog_start | L3 | pass | casual aura battle against the practice bot: started; layout `room`, player in ring 1 | reports/2026-11-03/2026-11-03-112310/mog_start.json |
| arena_empty | L3 | pass | 0 people within 12 studs of the stage or pad marks, no stage match, layout room, tournament idle | .../aura_checks.json |
| standin_present | L3 | pass | stand-in true, 0.0 studs from where the player stood, 0 loose parts, 0 scripts, name tag 'BiggestBoy20001' | .../aura_checks.json |
| ring_budget | L3 | pass | 1 ring: 62 parts (cap 70), 2 lights (cap 3), 0 guis, 0 inside the venue, 5,900 studs from the arena | .../aura_checks.json |
| mog_beats | L3 | pass | 17 beats, worst offset 19 ms, 0 over 25 ms | .../mog_beats.json |
| mog_return | L3 | pass | back 0.0 studs from where they stood (height off by 0.0), 0 stand-ins, 0 rings held | .../aura_return.json |
| tournament_start / bracket / champion / flex | L3 | pass | 3 matches, champion after 30 s, semi +10 Flex | .../tournament_wait.json |
| console_server, regulars_no_cutoff, console_client | L3 | pass | 0 errors; warnings on the allowlist | .../server_console.json, client_console.json |
| boot_hook, boot_player, stations_register, respawn_at_spawn, tournament_rebind, regulars_restart | L3 | pass | 59 stations, 87 of 87 seats, 24 regulars | .../boot.json |
| station_* (10 types) | L3 | pass | seated at each type (first run) | 2026-11-03-112016/stations.json |

## Failures

1. **standin_present, first run (112016) and npc-life's run (110356): real bug, fixed.** The stand-in's limbs had `CanCollide` true (15 loose parts), so a player could bump into it. Cause: the stand-in keeps a live Humanoid, whose state machine turns collision back on for the limbs and torso. Fix in `src/server/AuraRooms.luau` (`depart`): `EvaluateStateMachine = false` on the stand-in's Humanoid, and the collision props are applied again once the clone is parented (the torso is switched back on once as it enters the world). Second run showed 2 loose parts (the torsos), third run 0. Separately, `DevCommands.luau` `standInLoose` wrongly counted an unanchored limb as loose (the stand-in anchors only the root on purpose, `AuraStandIn.AnchorOnly`); npc-life corrected that line in their working tree. Severity: Major (fixed).
2. **boot_precutover, hall_redressed, cutover: not caused by this card.** In this Studio copy the live place already boots as the redesigned venue (layout 2, 59 stations, no `Workspace.VenueV2` to move), so the rows that expect the old venue and a staged V2 cannot pass. npc-life's earlier run on a place with the old live venue passed these. Whoever owns the rehearsal (VR9) should make those three rows accept an already-cut-over place. Severity: Minor for this card; not changed here (VR9 cutover is not mine to start).

## Not tested

- Pet over the long move (AC17): the test player has no pet equipped, so `pet in ring` read nil. Needs a run with a pet worn.
- A seated player teleporting out, and the ring wall against jumping: not exercised by the rehearsal (the seat weld and the 9-stud wall are covered by reading and the L2 fakes only).
- Streaming on the way home: `StreamingEnabled` is true and the return landed 0.0 studs off, but a slow client was not simulated.
- The idle animation: one animation track is playing on the stand-in's Animator (the torso moves by under 0.01 stud, which is the idle's small breathing), so it plays; how it reads at 15 studs was not looked at.
- UI-1 to UI-7 (device measurements and the screenshots of the ring and the stand-in): not run in this session.
- `world`, `client_world` and `living` phases: not run (not touched by this card).

## Environment

Studio id c9b09dc0-4cfd-4dc5-a653-4485979b8692, one Studio user, the human playtest of BiggestBoy20001 was stopped first at Daniel's word. Three runs: 112016 (found the collision bug, 36 of 40), 112223 (partial, after the first fix), 112310 (final, 27 of 30). Rojo synced the fix between runs. About 30 `execute_luau` and play calls in all, mostly waiting for the Studio lock held by npc-life for about 25 minutes.
