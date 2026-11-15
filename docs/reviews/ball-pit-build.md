# Ball pit (R-0045): build notes and the Studio checklist

Card pack: `docs/cards/ball-pit.md` (approved 2026-11-13, D1 to D7). Built unattended overnight on the cloud branch
`claude/sleepy-volta-srlo7b`, as D7 recommends: one card, two commits.

| Commit | Content |
|---|---|
| `b2dd34c` P1 | the pit, wading, exits: `BallPitPlan`, `BallPitBuild`, `BallPitService`, client `BallPit` (wade only), `Config.BallPit`, `VenueLayout.ballPit`, hub removal (D2), Lime (D3), analytics events, `Sprint` wade multiplier, specs |
| `e67bfe3` P2 | splash, bounce, sound: `BallPitSim`, the client balls, emitter and sound, the Studio storm hook, specs (landing, splash, hop, 24 x 60 s crowd throttle) |

Review fixes, if any, follow as separate commits (see `docs/reviews/ball-pit-code.md`).

## What nothing here could verify

The venue lives in the place file, not git, and there was no Studio. Everything below was checked by Lune only
(`scripts/check.sh` green: type check, lint, format and the full suite). **Nothing was seen in the world.** The pit has never
been built into a real venue, never been walked in and never been looked at.

## Studio checklist (someone with Studio; take the lock; backup the venue after)

Build and sync first: `rojo serve`, connect, then start a playtest. `Venue.ensure()` builds `Workspace.Venue.BallPit` on the first
run (it is saved with the place after that).

1. **Hub removal.** Confirm `Venue/Arcade/ArcadeDress/Floor_partyHub` existed and is gone; if the saved place names it
   differently, `BallPitBuild.removeHub` removed nothing and the old rug, poufs and balloons are still under the pit (find the real
   name, fix `removeHub`, and tell the next session). Check nothing else in the Party Room stands in the 12 x 12 footprint
   (x 194 to 206, z -152 to -140): benches at (184, -138), bin at (200, -131), Brick Buddies ring fronts.
2. **Built once.** Rehearsal or `execute_luau`: one `Venue.BallPit` model, tagged `BallPit` (`CollectionService:GetTagged("BallPit")`
   returns it), 14 parts plus one balloon mesh part (15, limit 30), 0 lights, no `Part` named Ball on the server. A second
   server start adds nothing.
3. **Balloons.** The `BalloonCluster` template is re-hung from the ceiling: bottom at y 15, hanging on the `Tether` part. Look
   at it: the template's real size and pivot (the plan assumes its mesh stands on its bottom, `VenueKit.place` scales to
   `Config.BallPit.BalloonHeight` 4.0). Nothing over the pit or its lanes may hang below 15.
4. **Door clearance.** `scripts/studio/door-clearance.luau`: no doorway has anything lower than `Config.Venue.DoorClearance`
   (8.5); the nearest door, PartyArch (164, -132), is 36 studs away.
5. **Kerb.** 1.0 high, steppable by an R15 avatar from every side without jumping, and the four padded corners do not catch.
   The kerb and corner pads collide; the bed and the neon lines do not.
6. **Wading (R15).** Walk in: the avatar sinks smoothly to about the thighs over the 1.5-stud shallow band, the bed (top y
   0.8) hides the legs, the camera does not clip. Walk speed 0.75 of normal, sprint and a walk perk included. Walk out:
   height and speed are back within 0.3 s. Check the default R15 `HipHeight` really lowers the avatar (the design assumes the
   root drops with it and the feet go under the floor; if the avatar floats or snaps, `Config.BallPit.SinkDepth` or the approach
   needs a rethink). R6 gets no sink, only the slower wade.
7. **Restore triggers**, one each: sit on the Party Room bench while in the pit, start a game, reset the character, die, teleport
   away (more than 20 studs), stream out (walk far away on a streamed server), and cause an error in `BallPit` on purpose
   (rename the tag, throw in `wadeStep`): height and speed are normal after each.
8. **Walk in and out on all sides** (acceptance 9): jump disabled, `Humanoid:MoveTo` from each of the four `walkTargets`
   (`VenueLayout.ballPit.walkTargets`: BallPitNorth (200, -155.5), South (200, -136.5), West (190.5, -146), East (209.5, -146))
   to the centre and back, each leg within 4 s; from the four inner corners out within 4 s.
9. **Hemmed in** (acceptance 10): four collidable avatar-sized blockers at the deep-zone centre; a player gets out with one jump
   plus a move within 3 s, height and speed restored. If this fails, add the non-colliding pit group the pack names as the
   follow-up.
10. **Splash** (acceptance 2, 3, 16): jump in from the kerb and from a 7.2-stud jump: one burst (6 to 12 bits, ball colours, no
    glow), one soft pop, balls within 4 studs hop and are home by 1.3 s. A second player's landing shows and sounds the same on
    the first player's client (two clients). A landing beyond 45 studs makes no sound.
11. **Storm hook** (acceptance 7, 8): `workspace:SetAttribute("BallPitStorm", true)` in the command bar (Studio only): 24 fake
    landers, one landing each per second. Count bursts and sounds per second (at most 3 and 3), live particles (at most 48),
    and measure the phone landscape (750 x 381) frame time at the pit view with the storm on and off: it must stay inside
    the perf audit's limit and within 2 ms of the no-storm view (`perf.luau`). If it does not, lower `LooseBalls` to 24 or
    `ParticlesPerBurst` to 8.
12. **Four devices**: phone landscape (750 x 381), phone portrait (401 x 778), tablet (1375 x 1032), desktop: the pit is visible
    and recognisable from the Party Room arch, the bed reads as a bed of balls (see art note), the corner pads and orange lines
    look intended. Run `docs/design-review-lens.md` on the built pit and the `frontend-design` skill.
13. **Budgets** (acceptance 6): the budget audit (`budgets.json`): `venue_parts` stays at or below 5,000 (about +15, minus the
    removed hub's pieces), `arcade_parts` does not grow (it falls by the hub's pieces), `venue_guis` unchanged (no sign built).
14. **Zone and palette**: `ZoneAesthetics.subFor("PartyRoom")` is `partyBay`; all pit parts are `Wall` or `Orange` (kerb, line,
    pads, tether); balls Orange, Sun, Magenta, Lime; no cream, Gold or Cyan.
15. **Reachability audit** reaches the four new walk targets (see 8).
16. **Free play**: 10 minutes in the pit change no ticket balance, quest, item or prompt (the code never touches them; confirm
    nothing in the world gave a ProximityPrompt to the pit).
17. **Venue backup** after the first successful build: export `Workspace.Venue` to `backups/` and check the fingerprint
    (`scripts/studio/README.md`); Daniel saves and publishes the place.

## What was not built (and why)

| Item | State |
|---|---|
| D4 world sign "BALL PIT" | **Not built.** The pack wants a short `ui-designer` pass and a mockup Daniel looks at first; unattended there was nobody to look. No sign means the pit is found by sight only; the metrics line in the pack (under 5% of sessions with `BallPitVisit`) says what to do. Acceptance 15 is open. `Config.BallPit.SignBottomY` (15) is kept for it. |
| D5 `PitSplash` sound | **Not built**; the approved fallback is in: `Sfx.play("BrickPop", volume, 0.7)` (`Config.BallPit.SoundName`, `SoundPitch`). A real Pro Sound Effects asset is for Daniel to audition. |
| Ball texture | **Not built.** The bed is plain `Wall` fabric with the 36 relief balls on it; the tiled 512 x 512 ball texture is an art request (generated asset, group upload, Daniel). Expect a flatter bed than the pack's picture. |
| `tests/adapters/contract.json`, `budgets.json`, `rehearsal.luau` (`ballpit` phase) | **Not built** (other branches edit these tonight; the Studio rehearsal could not run). The names, tag and four targets to add are in `VenueLayout.ballPit` and in the checklist above; the budget rows are `ballpit_parts` max 30, `ballpit_lights` max 0. |
| `tests/scenarios/ballpit.scenario.luau` (L2) | **Not built.** `ballpit.spec` covers the same ground at L1 (no ticket or remote word in the pit code, the visit counter over 10 minutes, the analytics events); an L2 scenario against the real `BallPitService` and fakes is a follow-up. |
| `DevCommands` storm hook | Built as a workspace attribute read by the client (`BallPitStorm`, Studio only), not as a `DevCommands` entry; no `DevCommands.luau` edit. |
| `docs/design.md` rows, Trello, ledger | Not touched (the pack's "Proposed docs/design.md changes" apply after approval of the built pit). |

## Decisions taken without Daniel (small, reversible)

- Lime added to `partyBay` with the doc row and the data together (D3, approved); the doc row says Lime is only the balls'.
- The pit's analytics are two new custom events, `BallPitVisit` and `BallPitSeconds` (playtime bucket only, no ids), in
  `AnalyticsEvents`; the specs' limits still hold.
- The hub recipe `partyHub` and the `ring` helper were deleted from `ArcadeFloorPlan` (nothing else used them); the pocket list has
  no Party Room pocket, and `arcadefloor.spec` asserts that.
- `Config.BallPit.Enabled = false` builds no pit, starts no service and no client code (the one-line removal switch).

## Environment notes (this session only, nothing is committed for them)

`rokit install` could not run (rokit calls the GitHub API, which the session proxy blocks). The pinned versions of `lune`,
`selene`, `StyLua`, `rojo` and `luau-lsp` were downloaded from their GitHub release pages and put in `/root/.local/bin`.
`selene generate-roblox-std` cannot reach its API dump through the proxy (its TLS store ignores the proxy certificate), so
selene 0.32.0 was built from its tag with one patch: read the dump from a local file. The generated `roblox.yml` is git-ignored.
