# The mog as a directed cutscene (draft, 2026-11-01)

> **R-0043 P8 (2026-11-15):** the rock-paper-scissors reads, the pick pedestals and the legacy tournament panel described below are gone; the battle is the Timing Clash (`docs/cards/aura-timing-clash-spec.md`). The intro, the cannon, the winner moment, Skip and the rematch vote still work as described.

Status: **approved by Daniel, 2026-11-01.** Answers: both players are **placed on the challenge pad** on accept (the pad's in-place layout when it is busy; Done takes them back; nothing flings or ragdolls a real avatar); the **pick window is 4 s** and closes early when both have picked; **movement is locked** during the cutscene with a Leave pill always one press away; the signature move is the star toggle; the Watch camera for spectators comes after the soft launch (the other questions in section 6 take the recommendations). Builds on MG1 (`MogService`, `MogFlow`, `MogRules`, `client/Mog.luau`), TN1 (`TournamentService`), NPC1 (`RegularService`) and the arena hooks in `Venue.buildMogArena`. Policy source: `docs/review-policy-mog.md`. Rules source: `docs/arcade-plan.md` 3c and 3d.

**Daniel's words (2026-11-01):** "The mogging minigame right now shouldn't be a UI interface, it should be an interactive cutscene where the camera pans around and zooms in on the player at different moments with fun, interactive animations." **His input decision:** moves are picked with three large glowing pedestals in the world, not menus or panels.

**What changes:** the pick panel, the reveal text and the end card go. A client CameraDirector plays shots from a data table, timed by the server. Three pedestals rise in front of the player for each read. The pick timer is a ring of lights. The score is two pips over each head. Callouts are world signs. Only two things stay on screen: a small **Leave** pill and a **Report** flag.
**What stays UI:** the incoming challenge card (Accept / No thanks), the Mog menu (Duels off, move skins) and the report sheet with preset reasons. These are consent and safety screens, and they need to stay plain.
**What does not change:** the rules (`MogRules`), the cycle, best of 3, the signature rule, the seeded tie-break, server-held picks, no tickets, no tallies, the stunt-double cannon.

> **Update 2026-11-03 (Daniel, approved): a casual aura battle is no longer played on the challenge pad.** The arena and its pad show contestants only during a tournament. A casual battle (a regular, a friend or the Studio practice bot) is played in a private aura ring far from the venue (`layout = "room"`; `src/server/AuraRooms.luau`, `src/shared/AuraRoomPlan.luau`), and a stand-in idles where each player stood. Where this document says "the pad" for a casual mog, read "the player's ring": the warp, the shot sets (written in the pair frame, so no camera spot is needed), the cleanup and the rematch are unchanged; there are no spectators (no `MogShow`), and the ring list of reasons to go home gained `timeout`. Details: `docs/cards/aura-private-arena.md`.

## 1. Storyboard: one casual mog on the challenge pad

**Terms.** The *pair frame* is a CFrame at the midpoint of the two marks, at chest height (mark + 4.5 studs). +X points from seat 1 to seat 2, +Y is up and +Z faces the audience (the arena entrance). Offsets below are in studs in this frame. *Me* is the local player and *them* is the opponent. Roblox's default FOV is 70. Every move ends on a still pose. In Calm mode (section 3) every move becomes a hard cut to its end pose.

| # | Beat | Length | Camera (type, target, distance, FOV, easing) | Avatars (animations) | Sound / VFX | Live input |
|---|---|---|---|---|---|---|
| 0 | Accept | 0.3 s | Player's own camera | Unchanged | Accept chime | The card's Accept button |
| 1 | Warp to the pad | 1.2 s | Fade to Ink 0.3 s (Quad Out), cut to the Wide shot, fade in 0.3 s | Server places both 3 studs behind their marks; each client walks its own avatar onto its mark (0.6 s, own walk animation); controls locked | Whoosh; pad ring pulses cyan/pink | Leave |
| 2 | Establishing shot | 1.2 s | Dolly from (0, 8, 24) to (0, 5, 16), look (0, 1, 0), FOV 60 to 55, Sine InOut | Both `MogReadyIdle` (loop) | Short arcade stinger; crowd murmur if regulars are in the bleachers | Leave, Skip |
| 3 | Challenger close-up | 1.4 s | Push-in on the challenger's face from 6 to 4.5 studs, 30 degrees off the face axis, FOV 50 to 45, Quad Out | Challenger `MogIntroPose`; the other one idles | Name sting; a world name plaque rises at their feet | Leave, Skip |
| 4 | Opponent close-up | 1.4 s | Mirror of beat 3 | Opponent `MogIntroPose` (a regular uses its own intro from `Regulars`) | Name sting, plaque | Leave, Skip |
| 5 | Pick setup | 0.4 s | Blend to over-the-shoulder: 5 behind me, 2.5 to my right, 3 up, look at their chest, FOV 62, Quad Out | Both `MogReadyIdle` | Three pedestals rise (0.3 s, Back Out); timer ring lights up | Leave |
| 6 | **Pick** | up to 4 s; closes 0.4 s after both have picked | Hold, with a slow 0.5-stud push (Linear) | Both `MogReadyIdle`. On a pick: `MogLockedIn` (one nod, **the same for every move**) | Ring segments go out one by one; big 3-2-1 numerals over the middle pedestal for the last 3 s; tick each second; the picked pedestal flashes gold (local only); each head lantern turns gold when that player locks in, with a ding | Pedestals, signature star, Leave, Report |
| 7 | Suspense | 0.6 s | Cut to a profile two-shot (0, 3.5, 11), push to 9.5, FOV 50, Quad In | Both hold `MogReadyIdle` | Pedestals sink; short drumroll; lanterns spin | Leave |
| 8 | **Reveal** | 1.5 s | At 0.45 s (the key pose) a punch-in FOV 50 to 42 over 0.15 s (Back Out), hold; colour grade +0.3 saturation for 0.5 s | Both play their move animation (equipped emote or free default), 1.5 s | Reveal sting plus a family sound (Aura shimmer, Disrespect record-scratch, Goofy slide-whistle); move-name signs pop over heads; "Super effective!" sign over the read winner; one confetti puff in the winner's colour | Leave |
| 8b | Clash | +1.2 s | Same shot, small shake (trauma 0.2, Full mode only) | Both `MogClashBounce` (a cartoon hop back, no contact), then the signature flourish or the seeded flourish | "Clash!" or "Signature move!" sign; gold star burst on a signature | Leave |
| 9 | Reaction | 1.0 s | Cut to a medium shot of the read winner, 5 studs, FOV 50, 10-degree orbit, Sine InOut. The loser is never shown in close-up | Winner `MogReadWin`, loser `MogReadShrug` (in the background) | The winner's score pip fills with a pop and a coin sound. A wash shows a two-shot of both shrugging and "Dead even. No point." | Leave |
| 10 | Back to pick | 0.6 s | Blend to beat 5 | Idle | none | Leave |
| 11 | Cannon | 1.8 s | Static wide side shot (0, 6, 20), FOV 60. No tracking: the double leaves the top of the frame | Real loser hidden (as today). Stunt double plays `MogWheee` (a happy star pose with a spin) | Boing, whoosh, confetti pop in the sky. No impact sound | Leave |
| 12 | Winner moment | 2.5 s | **Winner's client:** a 30-degree orbit at 3/4 front, 7 to 5.5 studs, FOV 55 to 48, Sine InOut. **Loser's client:** a "Good game" two-shot (0, 4, 13), FOV 55 | Winner `MogVictory`; the loser reappears and plays `MogConsolation` (wave and thumbs up) | "<name> wins the mog" sign over the pad; confetti on the winner only; key lights sweep (AO8) | Leave, Skip |
| 13 | End and rematch | up to 8 s | Blend to the Wide shot (0, 5, 16), FOV 55 | Both `MogReadyIdle` | Two end pedestals rise: Rematch (gold) and Done; the sign reads "Good game! Rematch?"; under Rematch a second line from the server's `rematchTake` message: "(no take today)" or "Winner may take aura" (aura policy PA-2.4; absent against a regular or bot, or while the take is off) | Rematch, Done, Report, Leave |
| 14 | Exit | 0.4 s | Blend to a camera behind me at the default Custom distance, then hand back (`Custom`, FOV restored) | Controls unlock. Done takes you back to where you accepted (fade, as in beat 1) | Pedestals sink | Normal play |

**Rematch is a vote.** A rematch needs both players to choose it on their end pedestals; that is the second player's accept. Once both do, a new mog starts with the short intro and no warp. A regular always votes yes. If either player picks Done, or 8 s pass, both exit.

**Lengths.** A read takes about 6 s (pick 2-4, reveal lead 0.15, suspense 0.6, reveal 1.5, reaction 1.0, reset 0.6).
- **Casual target:** about 30 s with 2-3 reads (warp 1.2 + intro 4.0 + reads 12-19 + cannon 1.8 + winner 2.5), plus the end pedestals.
- **Ceiling:** 50 s (5 reads with washes).
- **Short intro:** after a player's first mog in a session, beats 2-4 shrink to one 1.5 s two-shot.
- **Skip:** Skip works only when both contestants have pressed it; a regular always counts as pressed. The server owns the vote, so one player can't rush the other.

**Tournament (stage) version.** The same reads and timings for fairness. Five differences:
- **Walk-out instead of a warp.** Signed-up players already stand at TN1's wait points. They walk to the stage marks (1.5 s) while the key lights follow them.
- **6 s intro.** It opens on `CameraSpot_Reverse`: the contestants' backs, with the big screen behind them showing "SEMI-FINAL 1". Then the two close-ups, then a 1.2 s versus two-shot from `CameraSpot_StageFront`.
- **Winner moment of 4 s** with the big screen. After the final, a 5 s champion crane from `StageFront` up to `Wide`, with the champion banner on the screen.
- **No rematch pedestals.** The end shows "Next match soon" on the screen. A beaten player stays on the deck to watch, or presses Leave.
- **Typical length** about 45 s, well under `MatchTimeoutSeconds` (150).

**In-place fallback.** If the pad is busy, or a player turns down the warp (see question 1), nobody is moved. The shots switch to *singles*: each shot frames one avatar where it stands, and the two-shots become alternating cuts. The pedestals and timer work the same.

## 2. Input design

**The pedestals.** There are three, one per move, in `MogMoves.Order`. Each is a short arcade plinth with a neon top, a big white icon (Aura: a halo ring, Disrespect: a lightning zap, Goofy: a spring squiggle) and the move name on a world label. In a player's first 3 mogs, each pedestal also says "beats <move>". A floor decal of arrows between them shows the cycle.
- **Only the picker sees them.** The pedestals are built on the picker's client; nobody else ever sees which one glows. For the same reason the avatar's pick pose (`MogLockedIn`) is the same for every move: an animation on your own character replicates to everyone.
- **Placement.** The director projects three screen points (x = 0.22, 0.5, 0.78 of the width; y = 0.72 of the height) onto the floor at the pick shot's end pose. Each pedestal is sized so that its invisible hitbox (larger than the visual) covers **at least 88 px** on screen. Phone portrait uses its own higher, closer pick shot (`pickPortrait`) so the three fit across 401 px.
- **Touch and mouse:** tap or click a pedestal. `InputBegan` with `gameProcessedEvent` false, then a raycast from `ViewportPointToRay` against the three hitboxes only. One tap picks, as today: a commit is final. On desktop, hovering grows a pedestal 1.08x and brightens it.
- **Keyboard:** 1 / 2 / 3 pick; E toggles the star.
- **Gamepad:** a highlight ring starts on the middle pedestal. D-pad or left stick moves it left and right, A picks, Y toggles the star, B is Leave. Glyphs are shown beside each control only while a gamepad is the last input.
- **Controls are locked during the cutscene** (the PlayerModule's controls are disabled), so the thumbstick and jump zones are free and walking can't trigger a confusing forfeit. They are restored on every exit path (section 3).

**The signature move.** A gold **signature star** hovers above the middle pedestal. Tap it to charge it: all three pedestals get a gold rim and a hum, and the next pick spends the signature. Tap again to cancel. Once spent it shows as a dim outline for the rest of the match. This replaces the Signature toggle button. The rule is unchanged: one per match, spent on use, and it wins only a clash.

**Timer in the world.** A ring of 12 neon segments around the pedestal row goes out one segment per third of a second (4 s window). The big 3-2-1 numerals and the tick give the same information without colour. With reduced motion the segments still go out, because that is a change of state, not motion. A missed pick greys the pedestals and shows the move sign as "No move".

**Leaving, reporting and skipping.**
- **Leave:** a small pill at the top right, below Roblox's top bar, on screen from beat 1 to beat 14 (gamepad B). One press leaves at once, with no confirmation: the camera hands back in 0.4 s (a cut in Calm), controls come back and the warp-back follows. The server treats it as today's forfeit; a forfeit has no cannon.
- **Report:** a flag pill beside Leave, shown against real players only. It opens the existing preset-reason sheet. **Decision:** sending a report during a mog also ends it with no result for either player and no cannon, so the reporter is out at once and nobody "wins" because of a report. That costs nothing, because there are no stakes.
- **Skip:** a quiet "Skip" pill during the intro and the winner beat only. It never skips reads.

**What a spectator sees.** Nearby players keep their own camera. They see what the server shows:
- both avatars on the marks with the pad ring glowing
- a thinking lantern over each head that turns gold when that player locks in
- the score pips
- the reveal animations with the move signs and callouts
- the confetti and the cannon

They never see pedestals or a pick before the reveal. The arena screen shows "A vs B, read 2". An opt-in **Watch** prompt (card MC6) gives spectators the director's spectator shots; any movement input ends it.

## 3. Technical design

**Files.**
- `src/shared/MogShots.luau`: the shot list, as data.
- `src/client/CameraDirector.luau`: plays shots.
- `src/client/MogStage.luau`: pedestals, star, ring, signs, pips and lanterns, replacing the pick panel in `client/Mog.luau`. `Mog.luau` keeps the cards, the menu and the report sheet.
- `src/server/MogTimeline.luau`: a pure module that turns config values and events into scheduled times.
- Timings live in a new `Config.MogCutscene`.

**Shot data.** Each shot is a table with these fields:
- `id`
- `from` and `to`: an anchor plus an offset. Anchors: `pair`, `me`, `them`, `winner`, `loser`, `spot:<CameraSpot name>`, `double`.
- `look`: an anchor plus an offset.
- `fov = {from, to}`, `seconds`, `ease = {style, direction}`
- `shake` (0 to 0.3)
- `calm`: the id of a still replacement, or `"hold"`
- `cut`: true for a hard cut; otherwise a 0.3 s blend
- `variant`: optional, `portrait` or `singles`

**Wide pairs (VR3).** The two-shots were written for avatars about 5 studs apart. In the redesigned arena the stage marks are 42 apart and the pad marks 18, so `MogShots.pose` pulls a `pair`-anchored shot back along the pair frame's +Z until both avatars fit across the frame (narrowest field of view of the shot, a body's half width of margin, 16:9 for landscape and 401:778 for a portrait variant), up to `Config.MogCutscene.MaxPairDistance` (40). A pair that already fits keeps the shot as written, so the live pad is unchanged. An upright phone cannot fit two contestants 42 apart in one frame; it gets the pulled-back frame at the cap, and the close-ups (`me`, `them`, `seatN`) are unaffected.

Shot sets: `casual`, `casualShort`, `stage`, `singles`, `spectator`. Shots are written in the pair frame, so the pad, the stage and the in-place fallback all reuse them, and AO2's arena rebuild can't break them (only `spot:` shots read `CameraSpot_*`).

**CameraDirector.**
- `play(setId, beat, ctx, startAt)`, `stop(reason)` and `isActive()`.
- Each frame, through `BindToRenderStep` at `Camera + 1`, it resolves the anchors, eases the progress with `TweenService:GetValue`, and lerps position, look and FOV.
- **Comfort limits:** turning is capped at `MaxTurnDegPerSec` (90). No roll, ever. An FOV change is at most 15 degrees per shot. Shake uses decaying trauma on the camera only, never the body.
- **Occlusion:** a raycast from the look target to the camera, ignoring characters, pulls the camera in when something is in the way. This matters for the in-place fallback.
- **Blends:** in from the live camera over `BlendInSeconds` (0.5); out to a pose behind the player over `BlendOutSeconds` (0.4). Then `CameraType = Custom`, the `CameraSubject` is the humanoid again and the FOV is restored.
- **Comfort modes, in the Mog menu:**
  - **Full**
  - **Calm:** hard cuts to still framings, no punch-ins, shakes, orbits or grade pulses. This is the default when `GuiService.ReducedMotionEnabled` is on.
  - **Off:** the player's own camera stays; the pedestals still appear in front of them.
  - The choice is saved in the profile as `mogCamera` (an additive field, no schema bump).

**Interrupt-safe cleanup.** One idempotent `stop(reason)` owns a cleanup list: connections, render binding, ContextActionService binds, client parts, billboards, the `MogGrade` ColorCorrection, sounds, the HUD hide and the control lock. Each step is in its own `pcall`, so a failure can't strand the camera. It runs on all of these:
- the `over` and `closed` messages
- Leave and Report
- `Humanoid.Died`, `CharacterRemoving` and `CharacterAdded`
- the opponent leaving
- the `InGame` attribute turning on
- a **watchdog:** no server message for `WatchdogSeconds` (8) beyond the expected next beat

When the watchdog fires, the client also sends `MogLeave`.
**Server side:** `MogService` adds `Died` and `CharacterRemoving` handlers that forfeit, and an abort when both sides are gone.

**Server drives timing.** `MogService` keeps the authority; `MogTimeline` replaces the loose `task.wait` calls. Every message carries **server times** from `workspace:GetServerTimeNow()`, and each client schedules its beat against its own `GetServerTimeNow()`, so both contestants and spectators start each beat within network jitter rather than a full ping late.
- `start` adds `layout` (`pad` | `stage` | `inPlace`), `marks` (two CFrames), `seat` (1 or 2), `intro` (`full` | `short` | `stage`), `introEndsAt` and `opponentKind` (`player` | `regular`).
- `read` adds `opensAt` and `closesAt`.
- `reveal` adds `showAt` (resolve time + `RevealLeadSeconds` + `SuspenseSeconds`; the suspense beat is planned at resolve time + `RevealLeadSeconds`, because the server cannot send the plan before the read resolves and a beat planned in the past can only start late), `reason` (`cycle` | `signature` | `flourish` | `wash`), `nextAt` and both move ids. This is unchanged in substance: the server still sends both picks together and only after both are committed. The server starts both move animations at `showAt` (as today, so spectators see them through replication), speed-normalised as in section 4.
- `over` adds `cannonAt` and `endsAt`; for a casual mog, `rematch = { open = true, until }`.
- **New client to server:** `MogSkip()` (a vote; accepted only during the intro or winner beat; throttled) and `MogRematchVote(bool)` (replaces the rematch challenge; throttled; both yes starts a new match through `startMatch`).
- **New broadcast:** `MogShow`, sent to clients within `SpectatorRange` (120 studs) of the pair. It carries public facts only: the match id, layout, marks, names, read, wins, ready flags and, after `showAt`, the two moves. A pick never appears before the reveal. Contestants ignore it.
- **Warp (2026-11-03: a ring, not the pad; see the update above):** on accept, the server claims a free ring from `AuraRooms` (one battle per ring; all busy: the battle is refused with a notice; rings off: the in-place layout) and makes the stand-in in the same step the avatar leaves. Before that update this read: the server checks the pad (one mog at a time, held in `MogService`). It uses `PivotTo` to place each player behind their mark (as TN1's `placePlayer` does), notes each player's previous CFrame for the warp back, and with `StreamingEnabled` on calls `RequestStreamAroundAsync` first. If the pad is busy, the layout is `inPlace`.

**NPC regulars.** These change nothing in the rules. The server moves the regular's rig to its mark (it is not a player). The regular "thinks" for `PickDelayMin..Max`, and then its lantern lights. It always votes Skip and Rematch. Its intro pose and move skins come from `Regulars`, checked by `fitsSlot` as today. The Studio practice bot works the same way, so a single-client playtest runs the whole cutscene.

**Tournaments.** `TournamentService` passes `layout = "stage"` and its marks to `startTournament`. The stage set adds the screen and crowd shots. `onDone` and `abort` are unchanged. A match between two regulars stays a seeded simulation shown on the screen, with no cutscene.

**Performance and mobile.**
- **Client-only parts:** about 25 per contestant (3 pedestals of 3 parts, the star, 12 ring segments, the decal), pooled and built once per session. Up to 6 billboards. **No new Light instances** (Neon material only, inside the arena's 6-light budget).
- **Effects:** one `ColorCorrectionEffect` (`MogGrade`), present only during the reveal. At most 2 particle emitters at rate 40 or less, as AO8's budget allows. No DepthOfField on touch devices.
- **Network:** about 8 messages per read.
- **Graphics quality:** at level 3 or below the director drops the grade pulse and the second emitter.
- **Hiding other screens:** the HUD column, toasts, FirstHint and the tournament banner hide for contestants during the cutscene, and come back on `stop`.

## 4. Animations

All of these are original, R15 and cartoon-only. The move animations carry the reveal, and the rest frame it.

| Name | Length | Purpose | Notes |
|---|---|---|---|
| `MogReadyIdle` | 2.0 s loop | Thinking, waiting | A small bounce, a hand to the chin. The same for everyone |
| `MogIntroPose` | 1.4 s | Close-up hero pose | A shoulder roll, then a point to the sky |
| `MogIntroWave` | 1.2 s | Sportsmanship before the first read | A wave to the opponent; also the rematch greeting |
| `MogLockedIn` | 0.6 s | "I picked" | One nod. **Identical for all moves** (it replicates) |
| `MogAura` (free default) | 1.5 s | Aura Farm move | Arms fold, a slow head turn, a calm lean; key pose at 0.45 s |
| `MogDisrespect` (free default) | 1.5 s | Disrespect move | A fake yawn, a pat on the mouth, a shoulder brush; no real-world gestures; key pose at 0.45 s |
| `MogGoofy` (free default) | 1.5 s | Goofy move | Jelly legs, windmill arms, a wobble; key pose at 0.45 s |
| `MogSignature` (free default) | 1.5 s | Signature flourish | A spin into a star pose; key pose at 0.45 s |
| `MogClashBounce` | 0.8 s | Both picked the same move | A surprised hop back, arms up; no contact |
| `MogReadWin` | 1.0 s | Took the read | A small "yes" fist pump |
| `MogReadShrug` | 1.0 s | Lost the read, or a wash | A cheerful shrug; never slumped |
| `MogVictory` | 2.5 s | Won the mog | Arms up, a hop, a twirl |
| `MogConsolation` | 2.0 s | Lost the mog | A wave plus a thumbs up ("Good game") |
| `MogWheee` | 1.5 s loop | The stunt double in flight | A happy star shape with a spin. **Never limp** (policy finding 1) |

The stock placeholders in `MogMoves` (`DefaultSignatureAnimation`, `Victory`, `Consolation`, the three move defaults) are swapped for these.

**Authoring (matches the project's practice: Claude drafts, Daniel publishes to the group).**
1. The pose data lives in `scripts/studio/mog-poses.luau`. For each animation it lists keyframe times, and for each time the R15 joints (`LowerTorso`, `UpperTorso`, `Head`, arms, hands, legs) with Euler angles in degrees and an easing.
2. `scripts/studio/build-mog-animations.luau`, run with `execute_luau` in Edit mode, builds a `KeyframeSequence` per animation under `ServerStorage.MogAnimDrafts`, with `Keyframe` and nested `Pose` objects in the R15 hierarchy.
3. For a Studio-only preview, `KeyframeSequenceProvider:RegisterKeyframeSequence` gives a temporary id.
4. Daniel opens each draft in the Animation Editor and publishes it under **Aether Sim Studio** (animations owned by anyone else don't play for other players). The ids go into `MogMoves`.

**Same length, for fairness.**
- Every move and signature draft is exactly `Config.Mog.MoveSeconds` (1.5 s) long, with its key pose at `KeyPoseSeconds` (0.45).
- The authoring script asserts the last keyframe time, and a Lune spec checks the pose data: times rising, the declared length, known joint names, and joint limits (no twisted or harm-looking poses).
- **At runtime**, `playAnimation` waits for `track.Length` (up to 1 s, then falls back to cutting) and plays at `AdjustSpeed(track.Length / MoveSeconds)`. Every equipped emote, paid or free, then fills exactly 1.5 s starting at the server's `showAt`.
- The camera's punch-in follows the server clock (`showAt + KeyPoseSeconds`), not the emote. No emote can show anything earlier or later than another.

## 5. Build plan

Each card is one commit, built in this order. Run `ui-reviewer` on MC3 and MC4, and `playtester` on MC4 and MC6. Economy: no change to payouts or caps, so no `economy-analyst` run.

**MC1. Add the shot data and the CameraDirector** (Tech/Data)
- **What:** `MogShots`, `CameraDirector` and `Config.MogCutscene`; the Full, Calm and Off modes; `stop()` with its cleanup list. A dev command `("shot", "<set>", "<beat>")` plays one shot on the practice pair.
- **Acceptance:**
  - [ ] Every shot plays.
  - [ ] Turning stays at or under 90 degrees per second, sampled.
  - [ ] Leaving, dying or resetting mid-shot restores `Custom`, the FOV, the subject and the controls.
  - [ ] Calm uses no moving shots.
- **Test:**
  - Lune: the `mogshots.spec` checks anchors, FOV bounds, the sampled turn rate, and that every shot has a `calm` entry.
  - Studio: play each set; read the camera properties back after each kind of interrupt.

**MC2. Drive the cutscene from server time** (Tech/Data)
- **What:** `MogTimeline` (pure); the new message fields; `MogSkip`, `MogRematchVote` and `MogShow`; the pad lock, the warp and the warp-back; the `Died` and `CharacterRemoving` forfeit; report ends the mog with no result.
- **Acceptance:**
  - [ ] Two clients start the reveal less than 0.2 s apart (log `GetServerTimeNow` at each beat start).
  - [ ] A pick never reaches a spectator before `showAt`.
  - [ ] Skip needs both votes.
  - [ ] A late pick is still rejected.
- **Test:**
  - Lune: `mogtimeline.spec` covers early close, skip votes, washes and the 5-read ceiling.
  - Studio: two-player local server, practice bot and regulars.

**MC3. Pick moves with pedestals in the world** (UI)
- **What:** `MogStage`: pedestals, the signature star, the timer ring, lanterns, pips and the Leave and Report pills; touch, mouse, keyboard and gamepad. Remove the pick panel.
- **Acceptance:**
  - [ ] Each hitbox is at least 88 px on phone landscape (750x381), phone portrait (401x778) and tablet (1375x1032).
  - [ ] The picked pedestal is invisible to the other client.
  - [ ] The star spends once per match.
  - [ ] Leave works in one press from every beat.
- **Test:** `measure-ui.luau`, plus `WorldToViewportPoint` sizes for the 3D props; gamepad emulation; a two-client check that no pick shows early.
- **Built (2026-11-01):** `MogPedestals` (pure layout, hitbox, ring, input, pick state) and `MogStage` (the client-only parts), measured in Lune on all three devices; wired into the game by MC4. Studio checks still to run.

**MC4. Script the casual pad mog** (Social)
- **What:** beats 0-14, the short intro, the singles fallback, the end pedestals and the rematch vote, the "beats X" hints for a player's first 3 mogs.
- **Acceptance:**
  - [ ] A 2-read mog against Pixel Pete runs in 26-32 s.
  - [ ] No close-up of a loser.
  - [ ] Done returns the player to their previous spot.
  - [ ] Pad busy gives the singles layout.
- **Test:** practice bot `win`, `lose` and `random`; a stopwatch log per beat; screenshots of beats 3, 8 and 12.
- **Built (2026-11-01):** `MogScript` (the plan for each server message), `MogCutscene`, `MogSigns`, the old pick panel kept only for tournament matches (`LegacyPanelForStage`), portrait two-shot variants. Studio checks still to run.

**MC5. Draft the 14 mog animations** (Art)
- **What:** the pose data and the build script; the drafts for Daniel to publish; the ids in `MogMoves`; the `AdjustSpeed` normalisation.
- **Acceptance:**
  - [ ] All moves and the signature are 1.5 s, with the key pose at 0.45 s.
  - [ ] An equipped 3 s emote plays in 1.5 s.
  - [ ] Policy vetting of each animation recorded in the card.
- **Test:** the Lune pose spec; the Studio preview with temporary ids; after publishing, a two-client check that the animations replicate.
- **Needs Daniel:** publishing the animations to the group.

**MC6. Add the stage version and the Watch camera** (Social)
- **What:** stage walk-outs, screen and crowd shots, the champion crane; the opt-in Watch prompt for players near the arena.
- **Acceptance:**
  - [ ] A full tournament runs with the cutscene.
  - [ ] Reads are timed exactly like casual.
  - [ ] Watch ends on any movement input.
  - [ ] A semi-final takes 50 s or less.
- **Test:** `DevCommands` force a sign-up; one player plus regulars; one screenshot per stage shot.

**MC7. Polish the cutscene's sound and effects** (Art)
- **What:** new sounds from Pro Sound Effects or Daily Sounds only (stinger, drumroll, the three family sounds, ding, slide-whistle); the grade pulse; confetti; haptics (`HapticService`, small, only where supported); key-light sweeps shared with AO8.
- **Acceptance:**
  - [ ] Every sound has a visual twin.
  - [ ] Nothing flashes faster than 3 Hz.
  - [ ] At most 2 emitters, stopped within 3 s.
  - [ ] Phone frame time does not drop by more than 2 ms during the reveal.
- **Test:** emitter and light counts by text; `rbx-perf-profiling` on the phone simulator.

**Risks.**
- **Nausea or annoyance on repeat.** Mitigated by Calm and Off, the short intro, and skip.
- **Phone portrait framing is tight.** The `pickPortrait` shot needs measurement early, in MC3.
- **Animation replication delay.** Network delay could put a server-started move a little behind the camera beat; the hold in each move absorbs about 0.3 s.
- **AO2 rebuilds the arena.** Only `spot:` shots depend on it; re-check after AO2.
- **The warp may feel abrupt.** Watch the decline rate and the leave rate during warps.

**Daniel needs to:** approve this doc and the five questions; publish the MC5 animations to Aether Sim Studio; approve the screenshots of beats 3, 8 and 12; and save the venue backup if the pad or the stage changes.

## 6. Open questions for Daniel

1. **May a casual mog warp both players to the challenge pad** (consent given by the challenge and the accept, the accept card saying "Meet at the Mog pad", with Done taking you back), the way a tournament sign-up already places you on the stage? *Recommendation: yes, with the in-place singles layout when the pad is busy.* The policy line "real avatars are never moved" is about flinging; nothing in this design flings, pushes or ragdolls a real avatar.
2. **Pick window: 3 s or 4 s?** A 3D picker with a camera move is slower to read than buttons, especially for young players on phones. *Recommendation: 4 s, closing early once both have picked, then check the missed-pick rate.*
3. **Lock movement during the cutscene** (Leave to exit), or let walking away count as leaving? *Recommendation: lock it.* An accidental thumbstick forfeit is confusing, and the Leave pill is always one press away.
4. **Signature:** tap the star, then a pedestal (two taps), or a long-press on a pedestal? *Recommendation: the star toggle.* It can be seen and taught, and a long-press is hidden and clashes with the 4 s timer.
5. **The spectator Watch camera:** in the first release, or after the soft launch? *Recommendation: after it (MC6 can ship the stage shots first).* Nearby players already see the whole show on their own camera.

## 7. Policy and accessibility checklist

| Condition | How the cutscene keeps it | Status |
|---|---|---|
| Opt-in every time | The challenge card and accept are unchanged; a rematch needs both votes; tournament sign-up is consent; regulars only when you tap them | Pass |
| A clear way to leave at once | The Leave pill and gamepad B in every beat, one press, no confirmation; the watchdog restores the camera | Pass |
| A report path | The flag pill against real players; preset reasons; reporting ends the mog with no result | Pass |
| Neutral preset callouts, no free text | Signs show only `MogMoves.Callouts`, move names and display names; no text entry anywhere | Pass |
| No harm look | Cartoon cannon, boing and whoosh, `MogWheee` happy pose, no impact effects, no close-up of a loser, confetti on the winner only | Pass |
| No tallies | Score pips are inside a match only; nothing saved or listed | Pass |
| Real avatars never flung | Only the server clone is launched; the real avatar is hidden, then shown. The consensual warp is question 1 | Pass, pending question 1 |
| Duels off and blocks | MogFlow checks are unchanged; `MogShow` is sent only to clients in range and carries no pick before the reveal | Pass |
| Fair to free players | Every emote is speed-normalised to 1.5 s; the camera follows the server clock; the free default signature; the same pick window for all | Pass |
| Motion comfort | Full, Calm and Off; ReducedMotion picks Calm; no roll; at most 90 degrees per second; FOV change at most 15 degrees; shake in Full only | Pass |
| Photosensitivity | Nothing flashes faster than 3 Hz; the grade pulse happens once per reveal | Pass |
| Not colour-only | Each pedestal has an icon, a name and a position; the timer has numerals and ticks | Pass |
| Touch and gamepad | Hitboxes of at least 88 px; one thumb is enough; full gamepad and keyboard mapping | Pass |
| Sound not required | Every sound cue has a visual twin (signs, lanterns, pips, ring) | Pass |
| Text size | World signs are at least 16 px on a phone, checked in MC3 | To measure |
| Ethics (social pressure) | The celebration is big for the winner and kind to the loser; there is a rematch; no purchase prompt anywhere in or after a mog | Pass |
