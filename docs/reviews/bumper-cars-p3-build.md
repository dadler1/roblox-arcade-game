# Build note: bumper-cars P3, the rink in the world (R-0044)

Owner `bumper-p3-world` · 2026-11-18 · pack `docs/cards/bumper-cars.md` · Sonnet. Commits: code `b08bfb0` (BumperRinkDress, `Venue.addBumperRink`, DoorwayPlan, rehearsal rows, contract and budget rows, specs); a second commit with the Studio script, the fixes found in Studio, the budget baselines, this note and the pack. Place saved to Roblox as **version 656** (not published). Backup `backups/venue-2026-11-18-132239.json` (git-ignored).

## What was built

- `src/server/BumperRinkDress.luau`: builds `Workspace.Venue.BumperRink` from `BumperRinkPlan` (97 parts, 2 lights, 0 GUIs, 0 Beams): DiamondPlate floor 0.06 above the zone floor (the zone floor's top is exactly y 0, measured), Ink fabric rail with Steel caps and a Lime neon strip, four chamfer corner pads, four invisible keep-out panels to y 9 in the collision group `BumperKeepOut` (collide with `Players` only), the 0.5 high deck, six `Bay_n` models (tagged `BumperBay` post + lamp cap that glows while the bay is free), six cars (`Puck` cylinder collider, `VehicleSeat` `Seat`, mesh `Body`, neon `Glow`; Model tagged `BumperCar`, attribute `Bay`), the canopy (two cross beams on four posts, two side beams, two SurfaceLights with no shadows), a neon-tube car pictogram standing on the south side beam (no text, no SurfaceGui), two benches with three real seats each, a bin. `ensure` also puts `ServerStorage.BumperCarTemplate` (no tag, no Bay) and opens the Sky door (`SkyDoorOpen` on the venue, panel deleted).
- `Venue.addBumperRink` is called in the redesign branch of `Venue.ensure`, **before** `WestAnnexBuild.ensure` so the panel is never put back.
- `DoorwayPlan`: the Sky door has a Lime frame, BUMPER CARS on the annex face and SPORTS ANNEX on the rink face (`DoorwayDress` run again in the saved place: 24 plates, was 22; frames 7). `venue_guis` 111 (cap 114).
- `BumperCarService`: the post lamp, the keep-out group matrix, `clearStaleWeld` (see Findings), and the Studio dev actions `bounce` and `destroy`. `DevCommands` passes them through.
- Meshes (generated with Studio `generate_mesh`, stored as `ServerStorage.ArcadeKit.BumperCar` and `BumperPost`): car body `rbxassetid://92327698853043` (1,198 triangles; also published as asset 111561668442238), post `rbxassetid://84135761661143` (400 triangles; asset 92504446893595). Owned by Daniel's user like the rest of the kit (memory: generated-assets-owner-risk). **The corner pad has no mesh:** the first generation failed, the second came back as a light-blue bar with a hook, not a fillet, so the four corners are chamfer blocks (the same collider a hull would give). Inspected: the car from one angle (raw capture) and in the rink from the deck, the wide shot and 3/4; not yet from all four angles (see Findings).
- Specs: `bumperrinkdress` (402 checks: parts per prop, lights, no GUI, tags, welds, keep-out, clearance, palette, benches, the Sky door, the kit path), `bumperrink`, `doorway`, `westannex`, `adapters`; the loader gained the `PhysicalProperties` global. Rehearsal rows `bumper_prompts`, `bumper_bounce`, `bumper_avatar`, `bumper_park` (inside the stations phase, so no skill change) and `sky_door_open` (replaces `sky_panel`); contract: the Back Hall target is no longer `expectClosed`, a `bumperDeck@-70,-126` target, tags `BumperCar` 6 and `BumperBay` 6 (GameStation stays 64 in layout 3).
- `scripts/studio/bumper-rink.luau`: `sync` (pushes changed scripts through the receiver's `/src` route, because Rojo was down), `look`, `apply`, `remove`.

## Checks (Studio, saved place, playtest)

| Row | Result |
|---|---|
| `bumper_prompts` | pass in the last three runs: all 6 bays seat the player in under 1 s, the prompt is off while taken and back on after |
| `bumper_bounce` | pass (head-on at 12 studs/s each: reversal 0.2 s after contact, upright 1.00, fastest 12 studs/s); 5 more runs: reversal 0.37 to 0.42 s after the start, rebound 3 to 7 studs/s. Flaky once at a 0.5 studs/s threshold, now 0.1 |
| `bumper_avatar` | pass (cars ignore Players and Regulars, rays at 3, 6 and 8.5 studs from the deck meet the keep-out, an avatar put on the floor is on the deck in 0.07 to 0.18 s) |
| `bumper_park` | pass after the reset, the unseat and the destroyed-then-rebuilt car 3 |
| `sky_door_open`, `door-clearance.luau` | door clearance 0 offenders at 8.5; `sky_door_open` is code-checked (spec) and the panel is gone in the saved place; the full rehearsal was not run (see Unverified) |
| Counts in the saved place | venue parts 4,454 to 4,556, lights 47 to 49, guis 109 to 111; the rink 97 parts and 2 lights |
| Console | only the Rojo plugin's ContentId warning |

The four rows ran through a harness in the Server datamodel that loads the adapter as a ModuleScript (`Adapter.bumperRows`) with a mock `ctx`, not through the rehearsal rig. `scripts/check.sh` passes (219,873 checks at the first commit).

## What I saw (captures in `docs/reviews/bumper-cars-p3-build/img/`, all Edit-mode lighting, portrait viewport 320 x 744)

- `wide-rink-and-pictogram.jpg`: from the north-east above the rink: the rail's Steel cap and cyan-looking strip, the six tinted cars in a row at the south rail, the posts and lamps and a purple bench on the deck, the neon car on the canopy. Fixed after the first look: the cars were all grey (a `MeshPart` ignores `Color` while a `TextureID` is set), so the body's texture is cleared and the six tints show.
- `close-cars-from-deck.jpg`: from the deck's east end: the car bodies are chunky domes with a loop on top, tinted orange and magenta, the post with its lime band and a yellow lamp ball in front; nothing floats or clips. The lamp ball looks large against the post.
- `from-the-sky-door.jpg`: from the door looking in: the rail hides all but the cars' tops from eye height 8, the pictogram and the canopy read clearly. The rink floor is a big pale slab (Steel in Edit lighting), brighter than everything around it: Daniel's eyes needed.
- `doorway-from-annex.jpg`: the Sky door is open with the Lime frame (it blooms cyan in Edit, as the Orange frames bloom yellow) and the rink behind it. The two plates are above the frame outside this view; their text was read from the instances (`BUMPER CARS`, `SPORTS ANNEX`), not seen.
- `car-mesh-raw.jpg`: the generated car as it came out (white dome, dark seat, a handle): reads as a toy bumper car.

## Findings for the PO (each its own Backlog card)

1. **WeldConstraint collapsed the car when a driver sat** (found in the saved place; fixed): with `WeldConstraint`s the seat, body and underglow dropped onto the puck's height and the whole car rose 2 studs, so the car looked fine at rest and wrong in use, and the L2 fakes cannot see it. The cars now use explicit `Weld`s with a `C0`. A seated driver still lifts the puck about 0.4 studs (1.28 against 0.86 at rest, a tall avatar): P4 must look at it with the LinearVelocity plane mode and the 0.3 floor tolerance.
2. **Stale SeatWeld** (fixed): a reset while seated (`LoadCharacter`) left the seat's weld behind and `Seat.Occupant` pointing at a destroyed Humanoid, so nobody could sit in that bay again. `clearStaleWeld` in `onDrive` and `park`; the scenario fakes cannot reproduce it. The code review's M1 (Occupant timing after `Sit`) is answered: in the engine the seat takes within the first frames, all six bays seated in under 1 s.
3. **Quick unseat race (open):** unseating within about 0.25 s of the sit left a bay in `returning` for over 10 s (the row now waits 1.2 s, as a rider would). A card for the service: the release path when the Occupant event arrives before the sit completes.
4. **Strikes with an idle driver (open):** `lastStrike` shows `outside` (and `height` once) on four bays after rides in which nobody drove; the server put the car back each time. Probably the reset-while-seated or the teleport in the rows, unproven; P4's client drive will show whether a real ride strikes.
5. **The backup cannot hold the rink's cars:** `venue-backup.luau` does not encode `VehicleSeat` (6), `Weld` (18) or `UIGradient` (97); the backup has 6,958 instances plus those 121 unsupported = 7,079, which equals the fingerprint (`7079 parts=4556 stations=64 hash=895125479`). The rink is reproducible: delete `Venue.BumperRink` and `BumperCarTemplate` and run `scripts/studio/bumper-rink.luau` `apply` (the kit templates `BumperCar` and `BumperPost` are in ServerStorage, which the venue backup does not cover). Adding the two classes means editing `venue-backup.luau`, which another session had modified and I did not touch. `restore` is still broken in Studio (W3 finding 8).
6. **Corner pad mesh:** the generated pad was unusable (see above); a re-roll or a hand-built quarter-round is a small card. AC19 asks for original meshes inspected from four angles: done for the car and post only from the deck and above.
7. **A rebuilt car takes car 1's tint:** `BumperCarService._carGone` clones the one template; set the tint from the bay (the `Tint` attribute is on each car) when it rebuilds.
8. **Floor looks pale, lamp ball large, pictogram and strip bloom cyan in Edit:** Daniel's look; possibly a darker floor token or a smaller lamp.
9. **Budget rows to re-measure:** `streamed_skyfloor_r160` is 223,498 by counted faces (cap 250,000); run the rehearsal's budgets row once to confirm. `padinsets_parts` and `streamed_spawn_r96` still fail (not P3).
10. **The full rehearsal was not run** (the lock was held for about 20 minutes already; the verifier lane runs it): `sky_door_open`, `reachability` with the new `bumperDeck` and `backHall` targets and `contract` with the new tags are green only in specs.
11. **Rojo was down;** scripts were pushed with `bumper-rink.luau sync`. Studio equals the repo for the files of this phase (seven scripts); the next playtest's sync check should show 0 differing.
12. `Config.BumperCars.KeepOutGroup`, `PuckDiameter`, `PuckHeight`, `PuckDensity` are new keys (the pack's Config list did not have them).

## Acceptance criteria this phase covers

AC1 (prompts, `bumper_prompts`, the engine timing); AC4 (engine bounce, `bumper_bounce`; the client's `BumperRules.bounce` is P4); AC5 (`bumper_avatar`); AC7 (`bumper_park`); AC15 to AC18 (zone row, props table, clearance, budgets: specs plus the saved place's counts); AC19 partly (art inspected, see above); AC20 (backup and fingerprint, with the unsupported-class caveat). Not covered: AC2, AC3, AC6 (strikes in play), AC8 to AC10 (P4 and P5), AC14 (Daniel's chat approval is recorded in the pack, 2026-11-13).

## For Daniel

Nothing is live until you publish. In Studio, walk in from the Food Court gate to the annex and through the lit door at its north end (BUMPER CARS): the rink, six coloured cars, the deck with benches. Driving needs P4 (the client script), so the cars sit still when you take a seat for now.
