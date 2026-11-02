## Code review: pet motion (uncommitted) (review, pass 1 of 1)
Lane: Fix · Risk: normal · Trends brief: current (review again by 2026-12-31). The 2026-11-01 pets update only motivated the cosmetic angle; it changed nothing I checked.

**Verdict** — ready. No Blocker, no Major, 4 Minor.

**Checks** — `scripts/check.sh`: all passed (13238 checks, 0 failed, 46 spec files).

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/server/CosmeticService.luau:78 | `tonumber(pet:GetAttribute("PetHover"))` is not clamped or checked for NaN/inf. | A template with PetHover = "nan" or 1e9 puts the pet and anchor at an invalid position. Only our own assets set this, so it is a content-mistake risk, not an exploit. | Clamp to a `Config.PetMotion.MaxHover` and ignore non-finite values. |
| Minor | src/server/CosmeticService.luau:112 | `pcall(SetNetworkOwner)` fails silently. If it ever fails, the server owns the pet, the client's local anchor writes move nothing, and the pet sits still for everyone with no log line. `CosmeticAssets` forces Anchored=false/Massless, so this is unlikely. | A pet that never bobs on live, with nothing in the log to explain it. | `if not ok then warn(...)`. |
| Minor | src/client/PetAnimator.client.luau:38-63 | Per-frame work for every player. It does 2-3 `FindFirstChild` calls, `FindFirstChildOfClass`, `GetState`, 2 `GetAttribute` calls and allocates two tables (input and pose) plus a CFrame. Players with no pet still run the root and `PetAnchor` lookups every frame. | Not measurable on a mid phone (about 10 calls a frame, one local pet), but it runs in the lobby for everyone with no pet. | Optional: cache `root`, `humanoid` and `anchor` on CharacterAdded and ChildAdded. Read the attributes once when the anchor changes (the style and home already do not change). Reuse one input table. |
| Minor | src/client/PetAnimator.client.luau:36,46-49 | `wasJumping` is not reset when the anchor changes, and `state` is rebuilt on every new anchor (so a re-equip restarts the bob and trick timeline). | Cosmetic only: one missed or extra hop kick on respawn. | Reset `wasJumping = false` in the `anchor ~= current` branch. |

Checked and fine (no finding):
- **NaN, dt and seeds.** `PetMotion.lua:122-125` clamps dt to [0, MaxStep] and replaces NaN speeds (a NaN dt is clamped by `max/min`). The hop spring is stable at the largest step: semi-implicit Euler, ω·dt about 1.2, which is under 2. Seeds: `phase` uses `%` (always positive in Luau, so negative UserIds are fine). `rand` uses `sin`, no `math.random`/`os.clock`/`pairs` order, values far below 2^53, and the output is cosmetic and client-only, so no shared determinism is needed.
- **Trick scheduling.** A trick only starts when idle and `t >= nextTrickAt` (`PetMotion.lua:150-161`). Once started it finishes even if the player moves (`:163-172`), and the next delay comes from `trickDelay`. An unknown name in the list skips the slot and reschedules (`:157-160`). An empty list is guarded. If the player moves for a long time, the next trick fires the moment they stop. This is intended and cute, so no finding.
- **Yaw wrap in Twirl.** Yaw goes 0 to 2π with smoothstep, so the peak rate is 1.5·2π/1.1 = 8.6 rad/s. At 60 fps that is 0.14 rad a frame and at 10 fps 0.86 rad, both under π, so AlignOrientation takes the intended direction. The final jump from about 2π to 0 is the same orientation. Only a frame hitch above about 0.37 s could pick the other way, and dt does not reach the pose (the clamp is on state time).
- **Authority and exploit.** The anchor `CFrame` and attributes are written only on the local client. Client writes to an Attachment or its attributes do not replicate to the server, and the server never reads `PetAnchor` attributes. It reads `PetStyle`, `PetTricks` and `PetHover` from the cloned asset template (`CosmeticService.luau:78,92-93`), so the client cannot change them. A client cannot move another player's pet, since the physics owner is the other player, and the server still creates and destroys the pet (`pet.Destroying` cleans up the anchor). What an exploiter gains is moving their own pet body, which they already could via SetNetworkOwner before this change (pre-existing). Model pets are non-colliding, non-touch, non-query and massless (`CosmeticAssets.luau:146-150`), so they cannot be used to fling others. No remotes are added and no tickets, items or saves are touched, so there are no value-safety paths.
- **Leaks.** One permanent Heartbeat connection for the life of the client (acceptable for a LocalScript), no tweens, and the server cleans the pet and anchor up through `clearPet` and `Destroying`. The module-level `state` and `tricks` are overwritten on each new anchor.
- **Conventions.** `--!nonstrict`, tabs, tunables in `Config.PetMotion`, and pure logic in `src/shared` with a spec. Studio and live run the same path: `SetNetworkOwner` works in both, and the only difference would be the silent failure above.

**Acceptance criteria** — no pack (Fix lane). The behaviour in the request (bob, sway, lean, hop, idle tricks, own pet only, replicated through network ownership) is implemented in `PetMotion.luau` and `PetAnimator.client.luau`. The Studio measurements were done by the author; I did not use Studio, so replication to other clients is **needs Studio** (a second-client check).

**Missing or untestable criteria** — there are no stated limits for a pet that is not owned by its player, or for PetHover.

**Risk checks** — Risk normal, so the high-risk checks were not required. I confirmed there are no new remotes, ticket paths, purchase paths or schema changes.

**Missing tests** (all optional)
- A player starts moving in the middle of a trick: the trick still finishes and returns to rest (the current spec only covers "no trick while running" from time 0).
- Twirl yaw is continuous within a frame step below π, and the pose after the trick ends equals the baseline pose.
- A NaN `dt` and a NaN `seed` give finite poses.
- `Config` rule for `PetHover` clamp, once added.

## Pass 2: Flip and Orbit (uncommitted change; pass 2 of 2)
`scripts/check.sh`: 13247 checks, 0 failed. Trends brief current (review again by 2026-12-31). No Blocker or Major. Verdict: ready.

| Severity | file:line | Finding |
| --- | --- | --- |
| Minor | PetMotion.luau:85-88 (Orbit) | Orbit speed is a constant r*2*pi/dur = 0.9*6.283/1.8 = 3.14 studs/s, but at u=0 and u=1 the velocity steps between 0 and 3.14 (z direction). Position is continuous (cos-1 and sin are 0 at both ends), so there is no snap, only an abrupt start and stop of motion. Acceptable and small. An envelope on the angle (smoothstep of u) would remove it. |
| Minor | PetMotion.luau:85 (Flip) | Peak angular speed is 1.5*2*pi/1.0 = 9.42 rad/s at u=0.5 (smoothstep slope 1.5). The pose is exactly 0 at u=0 and -2*pi at u=1 (same orientation as rest), with zero angular velocity at both ends, so it starts and ends at rest. Per-frame rotation is 0.157 rad at 60 fps and stays under pi until the frame rate drops below about 3 fps, so the constraint picking the wrong direction needs a near-frozen client. PetAnimator.client.luau:64 writes `anchor.CFrame` directly with `CFrame.Angles(pose.pitch, ...)`. I found no AlignOrientation in src/client, so the 45 responsiveness lives elsewhere (not in the diff). If a follower constraint tracks the anchor, its lag (about 1/45 s) is small against the 9.4 rad/s rate, and it can only go the wrong way if a single frame step passes pi. |
| Info | Studio note | "Pitch over 1.5 rad" is the Euler readout saturating at pi/2 (GetEulerAnglesXYZ). The real rotation is 2*pi, and the spec reads `pose.pitch`, not Euler angles. |

Bounds: Flip lifts at most 0.5 studs (hop*sin). Orbit stays within a circle of radius 0.9 centred 0.9 studs from the spot, so up to 1.8 studs from the home point (dx in [-1.8, 0], dz in [-0.9, 0.9]); the measured dx 1.61 and dz 0.73 are samples below those maxima. Orbit moves the pet through the player's side space but pets don't collide, so this is only visual.

Spec coverage: Flip is checked for maxPitch > 1.8*pi (a real check, since it only passes with a full rotation). Orbit is checked for maxOffset > 1.5*radius = 1.35 (met, max 1.8). The existing generic checks cover "finishes at rest" and the per-trick offset bound. Not covered (optional): Flip pitch step per frame below pi, Orbit speed bound, and exact pose equality at u=0 and u=1.
