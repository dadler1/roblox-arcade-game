# Test report: aura-private-arena (studio rehearsal)

Date: 2026-11-03 · Layer(s): L3 · Commit: b660953 · Duration: 117 s wall clock, 89.8 s in the phases (final run `2026-11-03-112649`)

## Verdict

**Pass: 30 of 30 rows** in the final run (`2026-11-03-112649`, with `PreviewRedesign` turned off). Earlier runs found one real bug (stand-in collision), fixed in `b660953`.

- Every aura row passes: `mog_start`, `arena_empty`, `standin_present`, `ring_budget`, `mog_beats` (worst offset 16 ms against 25), `mog_return`.
- The tournament runs to a champion after 54 s with Flex awarded; the console has 0 errors and only allowlisted warnings.
- The three cutover rows (`boot_precutover`, `hall_redressed`, `cutover`) pass too.

## Results (final run 2026-11-03-112649)

| Id | Layer | Result | Detail and numbers | Evidence path |
|---|---|---|---|---|
| mog_start | L3 | pass | casual aura battle against the practice bot: started; layout `room`, player in ring 1 | reports/2026-11-03/2026-11-03-112649/mog_start.json |
| arena_empty | L3 | pass | 0 people within 12 studs of the stage or pad marks, no stage match, layout room, tournament idle | .../aura_checks.json |
| standin_present | L3 | pass | stand-in true, 0.0 studs from where the player stood, 0 loose parts, 0 scripts, name tag 'BiggestBoy20001' | .../aura_checks.json |
| ring_budget | L3 | pass | 1 ring: 62 parts (cap 70), 2 lights (cap 3), 0 guis, 0 inside the venue, 5,900 studs from the arena | .../aura_checks.json |
| mog_beats | L3 | pass | 17 beats, worst offset 16 ms, 0 over 25 ms | .../mog_beats.json |
| mog_return | L3 | pass | back 0.0 studs from where they stood (height off by 0.0), 0 stand-ins, 0 rings held | .../aura_return.json |
| tournament_start / bracket / champion / flex | L3 | pass | 3 matches, champion after 54 s, semi +10 Flex | .../tournament_wait.json |
| console_server, regulars_no_cutoff, console_client | L3 | pass | 0 errors; warnings on the allowlist | .../server_console.json, client_console.json |
| boot_hook, boot_player, stations_register, respawn_at_spawn, tournament_rebind, regulars_restart | L3 | pass | 59 stations, 87 of 87 seats, 24 regulars | .../boot.json |
| station_* (10 types) | L3 | pass | seated at each type (first run) | 2026-11-03-112016/stations.json |

## Failures

1. **standin_present, first run (112016) and npc-life's run (110356): real bug, fixed.** The stand-in's limbs had `CanCollide` true (15 loose parts), so a player could bump into it. Cause: the stand-in keeps a live Humanoid, whose state machine turns collision back on for the limbs and torso. Fix in `src/server/AuraRooms.luau` (`depart`): `EvaluateStateMachine = false` on the stand-in's Humanoid, and the collision props are applied again once the clone is parented (the torso is switched back on once as it enters the world). Second run showed 2 loose parts (the torsos), third run 0. Separately, `DevCommands.luau` `standInLoose` wrongly counted an unanchored limb as loose (the stand-in anchors only the root on purpose, `AuraStandIn.AnchorOnly`); npc-life corrected that line in their working tree. Severity: Major (fixed).
2. **boot_precutover, hall_redressed, cutover (runs 112016, 112223, 112310): my mistake, not a bug.** `ReplicatedStorage.PreviewRedesign` was on, so the playtest booted the redesigned venue and there was no staged V2 to move. I turned it off, ran again (112649) and all three pass; I put it back on afterwards, as Daniel had it. The studio-rehearsal skill already says to turn it off first.

## Not tested

- Pet over the long move (AC17): the test player has no pet equipped, so `pet in ring` read nil. Needs a run with a pet worn.
- A seated player teleporting out, and the ring wall against jumping: not exercised by the rehearsal (the seat weld and the 9-stud wall are covered by reading and the L2 fakes only).
- Streaming on the way home: `StreamingEnabled` is true and the return landed 0.0 studs off, but a slow client was not simulated.
- The idle animation: one animation track is playing on the stand-in's Animator (the torso moves by under 0.01 stud, which is the idle's small breathing), so it plays; how it reads at 15 studs was not looked at.
- UI-1 to UI-7 (device measurements and the screenshots of the ring and the stand-in): not run in this session.
- `world`, `client_world` and `living` phases: not run (not touched by this card).

## Environment

Studio id c9b09dc0-4cfd-4dc5-a653-4485979b8692, one Studio user, the human playtest of BiggestBoy20001 was stopped first at Daniel's word. Four runs: 112016 (found the collision bug), 112223 (partial, after the first fix), 112310 (collision fixed, preview still on, 27 of 30), 112649 (final, preview off, 30 of 30). Rojo synced the fix between runs. About 30 `execute_luau` and play calls in all, mostly waiting for the Studio lock held by npc-life for about 25 minutes.

## Follow-up stretch (same day, pet, seated start and devices)

- **Pet (AC17): pass.** A Sleepy Sloth was granted and equipped; during a battle the pet was in ring 1 (`petInRing` 1), and after the battle it stood 3.9 studs from the player in the venue (its home offset is about 3).
- **Seated start: only by the dev command, and it works.** With the player seated at `Checkers_1`, `("mog","win")` started the battle, stood the player up and moved them to ring 1 (layout room); no stand-in was made because the seat sets `InGame` (the rules say a player in a game gets none). Real challenges, regular challenges and the pad refuse a player who is `InGame` (MogService lines 1443, 1484, 1850), so a seated player cannot reach this path in play; only the dev command bypasses it.
- **Ring look and the stand-in at 15 studs: screenshots taken.** They found the sky gap (fixed, see `docs/reviews/aura-private-arena-ui.md` Part 2) and that the stand-in shows no name tag (open).
- **Ring wall jump and slow streaming: still not tested.**
