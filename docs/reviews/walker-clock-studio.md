# Studio check: walker clock (walker-clock, 2026-11-04)

Studio: one PC, playtest of the redesigned venue (`PreviewRedesign` on for the runs, back to `false` after), Studio scripts equal to the repo for the files of this card (hash check before each run). The Studio window was hidden, so `RenderStepped` never fired: the client numbers below drive `CrowdGlide.step` from `Heartbeat` in the same callback that samples the drawn place. They prove the glide logic and its interplay with replication, not the real render loop.

## AC1: every walker keeps moving (server, `scripts/studio/walker-clock-check.luau`)
Player teleported to six places, 5 s settle then 10 s sampled each; walkers bucketed by distance at the window start; a walker counts if it was on a trip for the whole window; "moved" = path of its place on the plan (body for near) at least half of speed x 10 s.

| Bucket | On a trip all window | Moved | Bodies moved |
|---|---|---|---|
| near (< 40 studs) | 6 | 6 | 6 |
| mid (50 to 80) | 7 | 7 | 7 |
| far (> 100, and with the player in the lobby) | 29 | 29 | 29 |

Most near at a sample 5 (cap 8 walking), near plus mid 12 (cap 16). No walker failed; no jump of more than 1.5 x speed x 0.5 s + 2 studs in the server's place.

## AC5/AC6: the 10-minute route (6 stops x 100 s: plaza, lobby, arena mouth, east loop, Prize Hall, photo corner), second run on the fixed build
| Measure | Result |
|---|---|
| Server frames | 6,058 to 6,066 a stop, average 16.7 ms, worst 30.9 ms, 0 frames over 33 ms |
| Client frames | 36,001, average 16.7 ms every minute, worst 72.4 ms once (minute 10, 1 frame over 33 ms, not tied to a walker event) |
| Instances | server 17,989 at every stop (no growth); client 18,183 to 18,310 (+0.7%, the last 3 minutes at the Prize Hall and photo corner) |
| Caps | unanchored walkers at most 8, near at most 8, near plus mid at most 15 (cap 16) |
| Trips | 415 planned in 10 minutes |
| Stalls | **2** near rigs moved along their plan for making no headway (`unstuck`), 0 put back on their line (`replaced`) |
| Parts, floors, keep-out | 412 parts (budget 480), 0 walkers off their floor, none standing in a keep-out shape |

The first run (before fixes) had **23 stalls in 405 trips**: a near rig stopped short of the corner it steered for (`CornerSlack` 0.8 was smaller than the distance at which a Humanoid's `MoveTo` counts as arrived, so it stood 0.8 studs from the corner). Fixed with `CornerSlack` 1.6. The two stalls left are at the west end of the Prize Hall walk (7, 94) and at the Retro alcove end (15, -147); nothing solid was found in a body-height overlap box at either point, so the cause (something lower than 1.5 studs, or a prop's collision under the walker's feet) is **not found**. Each costs 2.5 s and a 3 stud nudge along the plan, where the old rule cost 12 s and a snap of up to 33 studs.

## AC4: jumps in the drawn place (client, 600 s, every frame)
Frames with a step larger than speed x dt + 0.5 studs: 160 in 36,001 frames x 24 walkers.

| Kind | Count | Size | Cause |
|---|---|---|---|
| near to mid and mid to near | 62 + 3 | about 1.5 studs | the engine interpolates a physics rig behind its last replicated place; anchoring it makes it show the latest place. About 0.15 s of walking, at 40 to 48 studs from the player |
| far to far, mid to mid (plan ends) | 67 | 3.6 to 4.6 studs | a walker **standing up from a bench** is put on the front point (`standUp`, unchanged from before); a walker sitting down now walks on to the seat (plan extended), which removed the sit-down jump |
| near to near | 28 | 1.0 to 1.6, once 6 | a 3 stud nudge (stall), or two walkers moved together for a wave (`chat`, unchanged) |

So AC4 ("never exceeds speed x dt + 0.5") is **not met** at three kinds of hand-off. The first (1.5 studs, 40 to 48 studs away) and the bench stand-up and the wave are not visible from where a player would be; the stand-up is behaviour from before this card.

## Rehearsal
`prepare` stopped the standard rehearsal: Studio is not in the baseline state it expects (`StationService` differs from the repo, which is another session's uncommitted change; `ServerStorage.Venue_Retired` and a patched `Config.Venue.Layout = "redesign"` are left over from an earlier cutover; the staged `VenueV2` is absent). I did not clean up someone else's state. I ran the same `regulars_*` checks by hand against the redesigned world with `dev:Invoke("regulars", "stats")` (player 20 s in the plaza, then in the lobby):

| Row (as in `tests/adapters/rehearsal.luau`) | Result |
|---|---|
| regulars, regulars_prompts, regulars_looks | 6 named and 18 extras, 24 prompts, 6 name tags, 24 rigs atomic, 24 of 24 looks |
| regulars_parts | 412 of 480 |
| regulars_tiers | walking at most 4 (cap 8), animated at most 15 (cap 16), near at most 6 |
| regulars_facing | 12 sampled, worst 0.0 degrees (limit 3); 0 off their floor |
| regulars_keepout | nobody stood still in a keep-out shape for 4 s |
| regulars_collide | rigs vs players false, rigs vs rigs false, rigs vs world true, players vs players true, players vs world true |
| regulars_far_moves (new) | player in the lobby: 23 walkers far, 19 on a trip, 14 trips planned in 15 s, 0 stalls |
| aisle graph | 37 corners, 0 dropped |

The full `studio-rehearsal` run (its 72 rows, console budget, perf) was **not** run for this card.

## Not verified
Phone frame rate; the real `RenderStepped` loop of `CrowdGlide` (hidden window); a second client (L5); a real network (Studio's local server has no latency, so the 0.5 s `PlanLead` and the clock slew are untested against ping); screenshots of far walkers; the stalls at (7, 94) and (15, -147).
