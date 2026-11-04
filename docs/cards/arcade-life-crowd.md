# Card pack: Fill the arcade with a lively, varied crowd
Slug: arcade-life-crowd · Trends brief: current (review by 2026-12-31) · Date: 2026-11-03
Lane: Standard (with a world part; no UI, no economy agent needed)
Risk: medium (no `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, `Net` remote, payout or Robux product is touched; the change is server world logic plus one client loop)
Owner: npc-life · Agents run: game-designer only. `ui-designer` skipped (no screen, HUD or prompt text changes under the recommended decision b). `economy-analyst` skipped: tickets, aura score, payouts and caps are NOT touched.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (decisions a-i: all nine recommendations, in chat, 2026-11-03) | [x] |
| Built (commits 7a6d9e4 pure logic, 1bc951b service, audit and rehearsal rows, and the Studio fixes) | [x] |
| Code review (docs/reviews/arcade-life-crowd-code.md): fix first, 0 Blocker, 2 Major, 4 Minor | [x] |
| Fixes re-reviewed | [x] (pass 2: ready; one Minor, regulars_facing must sample at least one walker, fixed) |
| UI checked, if UI lane | n/a |
| Economy checked after build, if Economy lane | n/a |
| Studio rehearsal (rows below, 10-minute run, screenshots) | [x] 71 of 72 (the failing row is the aura stand-in check, not this card): docs/reviews/arcade-life-crowd-rehearsal.md |
| Playtested / phone FPS (Daniel, physical device) | [ ] needs a device (docs/phone-test.md) |
| Commit | [x] 7a6d9e4, 1bc951b, 9cb796e and the final commit |

## Verdict
Needs decisions: the design is build-ready, but nine choices (a-i) are Daniel's. Three things to know:
1. The cut-off warning is a boot-time build against the old saved venue; Part 1 makes the service wait for a matching venue, so the warning only appears when it is real.
2. The recommended crowd is 6 named plus 18 scenery extras (24 rigs). The audit's single "MaxAnimated 4 to 10" knob is split in two: at most 8 walking (unanchored) and 16 animated (anchored, tracks playing), because the server and the client pay for different things.
3. The plaza (r96) is likely to go over its 250,000-triangle cap with extras in view (rig body triangles are unmeasured): the build measures first, and decision (h) says what to cut.

## Acceptance criteria
- [ ] [spec] AC1: Booting against a venue whose `LayoutVersion` differs from the configured layout gives 0 "cut off" warnings, exactly 1 line containing "waiting" and 0 rigs.
- [ ] [spec] AC2: Setting the matching `LayoutVersion` (or `regulars restart`) builds all rigs once; `stats().waiting == false`.
- [ ] [spec] AC3: In the cutover world `stats()` gives corners 37, dropped 0, and spots >= 1 for each of Snake, RunEscape, SnackDrop, BrickBuddies. The numbers are recorded in the report.
- [ ] [spec] AC4: A corner boxed in after the build still warns "1 of 37 aisle corners are cut off" (existing scenario).
- [ ] [spec] AC5: `pruneToLargest`: islands of 3 and 2 nodes keep the 3 and drop 2; a tie keeps the group with the lowest index; a connected graph drops 0.
- [ ] [spec] AC6: 24 rigs. Ids -101..-106 have a prompt and a name tag; ids -201..-218 have no `ProximityPrompt` and no `BillboardGui`; every rig has `ModelStreamingMode == Atomic`.
- [ ] [spec] AC7: `available()` returns only the 6 named; `challenge(player, -201)` starts nothing; `Regulars.get(-201) == nil`; `#Regulars.List == 6`.
- [ ] [spec] AC8: Over 10 minutes, sampled at 1 Hz: unanchored rig roots <= 8 and rigs with playing tracks <= 16 at every sample.
- [ ] [spec] AC9: BaseParts in `Workspace.Regulars` <= 480.
- [ ] [spec] AC10: No stop point produced from the layout is inside a keep-out zone. In Studio no rig stays still (speed < 0.5) for over 2 s inside a keep-out zone during 10 minutes.
- [ ] [spec] AC11: A walker at a play spot leaves within 1 tick when a player sits at that station or comes within 6 studs. A station with a seated player is never picked.
- [ ] [spec] AC12: A meeting puts both walkers facing each other within 3 degrees, with one `BigWave`. The stop lasts 4-7 s, then a 45 s cooldown. At most 2 meetings at once, never at a door node.
- [ ] [spec] AC13: Every watcher, sitter and wheel-watcher faces its focus point within 3 degrees (yaw jitter 0): `arena.focus` (100,-58), the cabinet `Screen`, `landmarks.PrizeWheels` (4,74), or the bench target.
- [ ] [spec] AC14: For 24 simulated walkers over 10 virtual minutes each trip kind's share is within +-5 points of its weight. The watch share at least doubles while a tournament is live.
- [ ] [spec] AC15: No zone ever has more walkers stopped in it or heading to it than its `ZoneCap`. At most 2 walkers at the wheel.
- [ ] [spec] AC16: `CrowdLod` has exactly one `Heartbeat:Connect`, `UpdateHz <= 10`, and reads `QualityLevel`. At quality 3 it hides extras farther than 40 studs and keeps at most 6 visible; at 0 (Automatic) and at 4+ it changes no part.
- [ ] [spec] AC17: A player walks through a rig; rigs stand on every floor of 1.2 or lower (Prize Hall included).
- [ ] [spec] AC18: `NpcLooks.assign` gives an identical result for the same roster and seed across two runs and two fresh module loads.
- [ ] [spec] AC19: No two neighbours (ring distance <= 2, or linked start corners after `placeStarts`) share a top token, an accessory or a silhouette. Holds for the shipped seed and for seeds 1..200, with 0 relaxations at the shipped seed.
- [ ] [spec] AC20: Every clothing colour is a token from the listed sets (never Cyan, Gold or Semantic) with contrast >= 1.6 against Carpet. Every skin colour is from `NpcLooks.Skin`, each tone used exactly 3 times.
- [ ] [spec] AC21: Every accessory exists in `Catalog` with the right kind, no season, not test, has a `model`. Extras wear Common/Rare only, named regulars at most Epic, no NPC wears Legendary, no id repeats among the 24.
- [ ] [spec] AC22: Variety: >= 20 distinct accessories, >= 10 distinct tops, >= 5 distinct bottoms, all 3 sleeve styles and both leg styles, all 3 height bands.
- [ ] [spec] AC23: Named regulars keep names, ids, habits, signatures, items. Their colours are the mapped tokens. Pixel Pete is still `TutorialRegulars`.
- [ ] [spec] AC24: In Studio every rig matches its look (UpperTorso = top, LowerLeg = skin or bottom by leg style, Foot = shoes, accessory names, scale values).
- [ ] [spec] AC25: Before/after screenshot pair of the plaza from 30 studs, attached for Daniel.
- [ ] [spec] AC26: 10-minute run with 24 rigs: client `Stats.InstanceCount` grows <= 1% after minute 1, <= 4 tracks loaded per rig, server heartbeat averages >= 55 Hz, new triangle and part rows recorded for the plaza, spawn and arena mouth.
- [ ] [spec] AC27: Phone frame rate >= 30 FPS in the plaza on a physical phone (Daniel, `docs/phone-test.md`).
- [ ] [ui] none (no screen, HUD, text or prompt change under decision b A).
- [ ] [economy] none (tickets, aura score, payouts untouched).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 waits on a mismatched venue | L2 | `regulars.scenario` "a venue of another layout waits" | `scripts/check.sh` output | todo |
| AC2 builds once on matching version or restart | L2 | `regulars.scenario` "setting the layout builds once" (falls back to devRestart if the fake has no attribute signals) | check output | todo |
| AC3 stats in the cutover world | L3 | rehearsal `regulars_stats` | `reports/<date>-arcade-life-crowd/rehearsal.json` | todo |
| AC4 a real cut-off still warns | L2 | existing `regulars.scenario` boxed-in case | check output | todo |
| AC5 pruneToLargest | L1 | `lune run tests/run regulars` | check output | todo |
| AC6 24 rigs, prompts/tags on named only, Atomic | L2 + L3 | `regulars.scenario`; rehearsal `regulars` (EXPECT 24) | check output; rehearsal.json | todo |
| AC7 extras out of challenge and tournament | L1 + L2 | `regulars.spec`; `regulars.scenario` | check output | todo |
| AC8 tier caps over 10 min | L1 + L3 | `regulars.spec` (animated tiers); rehearsal `regulars_tiers` | rehearsal.json | todo |
| AC9 parts <= 480 | L3 | `budgets.json` `regulars_parts` | rehearsal.json | todo |
| AC10 no stopping in keep-out zones | L1 + L3 | `regulars.spec` (spots from layout data); rehearsal `regulars_keepout` | rehearsal.json | todo |
| AC11 yield | L1 + L2 | `regulars.spec`; `regulars.scenario` "a player sits, the walker leaves" | check output | todo |
| AC12 meetings | L1 | `regulars.spec` | check output | todo |
| AC13 facing within 3 degrees | L1 + L3 | `regulars.spec`; rehearsal `regulars_facing` | rehearsal.json | todo |
| AC14 trip mix | L1 | `regulars.spec` (seeded, 24 walkers x 600 s) | check output | todo |
| AC15 zone cap, wheel <= 2 | L1 + L3 | `regulars.spec`; `regulars_keepout` sample | rehearsal.json | todo |
| AC16 CrowdLod gate | L1 + L4 | `regulars.spec` source scan + pure `CrowdLod.plan`; device sim at quality 3 | check output; `measure-ui` log | todo |
| AC17 walk-through, standing on floors | L3 | rehearsal `regulars_collide` | rehearsal.json | todo |
| AC18 looks stable | L1 | `lune run tests/run npclooks` | check output | todo |
| AC19 neighbours differ | L1 | `npclooks.spec`, `regulars.spec` (placeStarts) | check output | todo |
| AC20 palette tokens, contrast, skin set | L1 | `npclooks.spec`, `venuepalette.spec` | check output | todo |
| AC21 items valid, rarity rules, unique | L1 | `npclooks.spec` | check output | todo |
| AC22 variety counts | L1 | `npclooks.spec` | check output | todo |
| AC23 named identity kept | L1 | `regulars.spec`, `npclooks.spec` | check output | todo |
| AC24 built rigs match looks | L3 | rehearsal `regulars_looks` | rehearsal.json | todo |
| AC25 plaza before/after at 30 studs | L4 | screenshot at (100,12,80) looking at (100,4,50) | `reports/<date>-arcade-life-crowd/plaza-*.png` | todo |
| AC26 10-minute heartbeat and instances | L4 | scripted route (5b pass 4) with 24 rigs | `reports/.../route.json` | todo |
| AC27 phone FPS | L6 | `docs/phone-test.md`, manual by Daniel on a physical phone (Studio cannot throttle a PC) | Daniel's note | todo |

Also: the card changes the world, so the L3 rehearsal rows above double as the world audit; `scripts/check.sh` must stay green and the suite under 90 s. No re-run rule for Risk high (this is medium), but the rehearsal is re-run after review fixes.

## Daniel's decisions (all nine approved with the recommendation, in chat, 2026-11-03: "Approve all nine")
- [x] (a) Walker count. A: 6 + 12. **B: 6 + 18 = 24 (recommended)**, `ExtraCount` can drop to 12 if the measured triangles say so. C: 6 + 30 (only if the plaza numbers show headroom).
- [x] (b) Extras tappable? **A: pure scenery, no prompt, no tag (recommended)**: players have Roblox names over their heads, NPCs do not, a visible tell. B: a "Wave" prompt (no reward). C: extras wave back to a player's wave (needs an emote event that does not exist; later card).
- [x] (c) Cabinets. **A: stand beside and yield; sit only on benches (recommended).** B: really sit in a cabinet `Seat` (StationService change, Risk high, can block a kid). C: no cabinet play, only watching.
- [x] (d) Rarities and pets. **Rarities A: extras Common+Rare, Epic on the named 6 only, Legendary never (recommended).** B: extras Common only. C: anything but Legendary. **Pets A: none in v1 (recommended).** B: 3 named regulars get a tiny follower (3 models of 1-3 parts, 800-2,500 tris each, plus a mover; server PivotTo replicates every part, about 30 CFrames/s at 10 Hz).
- [x] (e) Clothing source. **A: palette colour-blocking + Catalog items only (recommended for v1).** B: also 3-4 free Roblox-made faces (ids checked, fallback on load failure); fixes the single stock face. C: also Creator Store hair and clothing (search, moderation, load-failure risk; its own card).
- [x] (f) Quality 3 or below. A: nothing extra (server caps are the guard). **B: `CrowdLod` hides extras beyond 40 studs and shows at most 6 (recommended).** C: hide every extra. Phones on Automatic count as high, as in every other gate.
- [x] (g) Players walk through walkers (collision group "Regulars"). **A: yes (recommended)**: no pushing, no getting stuck in the 30-wide tunnel pinch, no walker physically blocks a seat. B: rigs stay solid as today.
- [x] (h) If the plaza (r96) goes over 250k triangles. **A: lower the plaza `ZoneCap` to 3 (recommended).** B: accept a ratchet, as at the arena mouth (for example 265k). C: fewer extras.
- [x] (i) Combo Carl's blue shirt (70,130,235) has no body-colour token. **A: Coral (recommended).** B: Steel. C: add a blue token (palette-doc change).

## Conflicts for Daniel
No unresolved disagreement between agents (only one ran). Differences from the caller's audit and starting proposal, for Daniel to be aware of:
- Audit says the preview rebuilds once at the cutover; with a wait-and-listen design the attribute listener builds at the cutover and `preview`'s `regulars restart` rebuilds about 2 s later (a double build of about 1 s server work, Studio only). Accepted.
- Proposal "MaxAnimated 4 to about 10" is replaced by `MaxWalking` 8 + `MaxAnimated` 16 (standing rigs are anchored while idle and emote tracks play).
- Proposal "65% PlayChance" would park about 15 of 24 at cabinets; replaced by weighted trips (play 0.40).
- The snack bar is in the Food Court west of Door A (-40,94), outside the regulars' graph. v1 uses benches for "hang out"; walkers at the snack bar is a follow-up (layout data + `venuelayout.spec`).
- A cabinet with a walker beside it still blinks "PRESS START" (attract checks seats only); follow-up: server sets `NpcPlaying`.
- Sibling order: `aura-arena` should land first (this card's tier refactor touches the busy branch of `tick`); this card then rebases.

## Card spec (game-designer, verbatim apart from layout)

### Fill the arcade with a lively, varied crowd
Label: Art · Lane: Standard with a world part · Risk: medium · Economy: tickets and aura score are not touched. Nothing pays, costs or ranks, and no ticket or score code is in the diff.

**Summary**: The arcade gets 24 walkers instead of 6. The six named, challengeable regulars stay, and 18 unlabelled "extras" are added as scenery. They play at cabinets (standing, and they step away when a player arrives), watch the arena screen or a friend's game, sit on the plaza benches, look at the prize wheel and stop to wave at each other. Each walker wears a stable, palette-true outfit, and no two neighbours look alike. Before any of that, the boot no longer builds the aisle graph against the wrong venue, so the false "25 of 37 aisle corners are cut off" warning goes away and a real one can be seen again.

**Player goal and MDA**
- Mechanic: more walkers. Each picks a weighted trip (play, watch, hang out, wheel, wander), and two that meet stop for a short wave. Every rig has its own colour-blocked outfit and size, seeded so it never changes.
- Dynamic: every view of the arcade has people doing arcade things. Players see where the action is (a crowd watching the arena when a tournament is on) and recognise faces from visit to visit.
- Aesthetic: fellowship and atmosphere (a busy arcade at night). Discovery second: spotting a hat you could win.
- Needs: relatedness strong (lived-in place, social cues, no chat needed). Autonomy unchanged (extras never pull the player anywhere). Competence unchanged (named regulars keep their learnable habits and are easy to find by their tag).

**Trend fit** (`docs/trends/game-designer.md`, last run 2026-11-01, review by 2026-12-31, not overdue)
- Follows "Design for no chat: every social action must work with emotes": meetings are a wave emote and two bodies facing each other; no bubbles, no text.
- Follows the cosmetics "cute and bold side by side, spread themes" rule: every NPC accessory is unique across the 24 (Catalog has no theme field, so the 3-of-10 rule itself is not tested).
- Follows "socialising as a by-product": extras are scenery, not a feature to manage.
- Changed the spec: the no-chat rule decided "wave, never a speech bubble".

#### Part 1: fix the cut-off warning first (audit section 1)
Verified in the code: `RegularService.start()` (line 623) builds right away; `buildGraph` keeps the biggest group inline (lines 102-126); there is no `stats()`; `VenueLayout.versionStatus(stored, expected)` exists (VenueLayout.luau:294); `DevCommands.preview` already runs `regulars restart` after the cutover.
1. **Wait for a matching venue.** `start()` reads `Workspace.Venue:GetAttribute("LayoutVersion")` and compares it with `VenueLayout.get(Config.Venue.Layout).version` using `versionStatus`. If the result is not `"ok"`: no graph, no rigs, no warning; it prints one line `[RegularService] waiting for the <layout> venue (the saved venue is layout <n>)`. It connects once to `workspace.ChildAdded` (name `Venue`) and to the venue's `GetAttributeChangedSignal("LayoutVersion")`; when the status becomes `"ok"` it builds once (guarded by `generation`) and disconnects. `devRestart` always rebuilds (the rehearsal relies on "restarted"); if the world still does not match it waits again. In the live game (layout "current", venue v1) the status is "ok", nothing changes.
2. **A real cut-off after the cutover stays a `warn`** with the same text. The L2 scenario "a corner boxed in by walls is dropped" keeps passing.
3. **Pure `RegularRules.pruneToLargest(graph) -> (keep: {number}, dropped: number)`**: returns the indexes of the largest reachable group, sorted; on a tie keeps the group holding the lowest index (as today); skips seen nodes (O(n + links)). The service calls it and rebuilds the graph from the kept nodes.
4. **`RegularService.stats()`** returns `{ waiting, layout, venueVersion, corners, kept, dropped, legs, spots = { Snake, RunEscape, SnackDrop, BrickBuddies }, linger = { watch, hangout, wheel }, rigs = { named = 6, extras = n }, walking, animated }`. `DevCommands("audit")` adds it as `regulars.stats`, so real spot numbers become known (today 42 cabinets only bound them from above).
5. `docs/testing.md` line 186 (cut-off allowlisted before the cutover): the allowlist goes; the line says "RegularService waits; one info line".

#### Part 2: more walkers (critique of the starting proposal, with numbers)
Kept: 6 named + 18 extras = 24 rigs; ids -201..-218; no aura prompt and no tag on extras; the same server-built Humanoid rig; network owner nil.

Changed, and why:
- **"MaxAnimated 4 to 10" is the wrong single knob.** The server pays for physics and replication only while a humanoid is unanchored and walking; clients pay for every rig with a playing track. A standing rig (play, watch, sit, wheel, chat, idle) can be **anchored while idle and emote tracks play** (Motor6D animation works on an anchored assembly). So the cap splits: `MaxWalking = 8` (unanchored) and `MaxAnimated = 16` (rigs with tracks). A trip is about 6 s walking against a 5-17 s stop, so about 35% of walkers walk at any moment; 8 slots cover about 22 walkers in range. A rig that wants to walk but has no slot keeps standing (stop extended; `RegularRules.hold` already handles this).
- **Three tiers in `RegularRules.animated`** (returns `{ [id] = "walk" | "linger" }`): walk = one of the nearest `MaxWalking` within `ActiveRange` with a leg to walk, unanchored, `MoveTo`; linger = within `ActiveRange` and among the nearest `MaxAnimated`, anchored, idle and emote tracks; frozen = the rest, anchored, no tracks (as today). A busy named regular takes no slot.
- **65% PlayChance** would park about 15 of 24 at cabinets and empty the aisles; weighted trips replace it.
- **Clumps:** a per-zone cap (`ZoneCap`) limits crowding and triangle cost.
- **`ModelStreamingMode = Atomic`** on every rig so StreamingEnabled never sends half a body.
- **Collision group "Regulars"** (decision g): rigs collide with the floor but not with players or each other. The game has no collision groups today. `legClear` already ignores players and the folder.

**Budgets (before / proposed / cap)**

| Budget | Before | Proposed | Cap | How it is counted |
|---|---|---|---|---|
| Rigs | 6 | 24 (6 named + `ExtraCount` 18) | 24 | `stats().rigs`, rehearsal `regulars` |
| Unanchored humanoids (server physics, one assembly each) | <= 4 | <= 8 | `MaxWalking` 8 | `regulars_tiers`, 1 Hz for 10 min |
| Rigs with tracks (client animators) | <= 4 | <= 16 | `MaxAnimated` 16 | `regulars_tiers` |
| Server loops | 1 at 4 Hz | 1 at 4 Hz (same loop) | 1 | spec source scan |
| Work per tick | 6xP distances | 24xP + 276 pair checks | about 1k ops/tick at P=20 | trivial; Dijkstra on 37 nodes, about 24 trips/min |
| Replication | 4 moving assemblies | <= 8 moving; standing rigs send CFrame only on snap/face; tracks are one event each | n/a | |
| BaseParts in `Workspace.Regulars` (17-18 per rig) | 104 | about 440 (24x18 + 4 extras with hat and back) | 480 (`PartBudget`) | new `regulars_parts` row in `budgets.json` |
| Parts streamed in at worst view (phone cap 2,500) | venue-only value not measured in 5b | + at most `ZoneCap` 5 rigs x 19 = about +95 in the plaza | 2,500 | build measures parts within the streaming radius at plaza, spawn, arena mouth |
| Triangles streamed in, plaza r96 | 239,340 (rigs not counted) | + <= 5 rigs x (body UNMEASURED, estimate 1.5-4k; accessories Common 800 / Rare 1,500) = about +12k to +28k | 250,000 | new `regulars_tris` row; **likely over the cap: decision h** |
| BillboardGuis / ProximityPrompts | 6 / 6 | 6 / 6 (extras none) | 6 / 6 | `regulars` row |
| Client loops | 0 | 1 (`CrowdLod`, 2 Hz, acts only at quality 1-3) | 1, <= 10 Hz | spec source scan |
| Phone frame rate | not measured on a phone | not measurable in Studio | 30 FPS | **needs a physical device**, `docs/phone-test.md`, Daniel |

**Optional client LOD (`src/client/CrowdLod.luau`, decision f).** One `Heartbeat` connection acting at most every 1/`UpdateHz` = 0.5 s; looks only at streamed-in rigs tagged `Extra`; acts **only** when `QualityLevel` is 1-3 (Automatic 0 and 4+ change nothing). Deliberately the opposite of the ArcadeAttract/CeilingDrift gate: those add animation so they switch off at low quality; this only saves cost so it switches on there. At quality 1-3 it hides extras farther than 40 studs and shows at most the nearest 6, by setting `LocalTransparencyModifier = 1` on their BaseParts (write only on change). Named regulars always show. Honest note: most phones run Automatic, which the shared gate counts as high, so the real protection is the server caps (MaxWalking, MaxAnimated, ZoneCap); CrowdLod only helps players who lower graphics.

**Keep-out zones** (pure `RegularRules.inKeepOut(point, zones)`; a stop point must never lie inside one; walking through an aisle is allowed except where marked; coordinates from `docs/venue-layout-v2.md`)

| Zone | Shape (layout data) | Rule |
|---|---|---|
| Arena bowl and stage | `arena.rim` octagon (apothem 56 round `arena.focus` (100,-58)); `stageDeck`; `thrust` | never enter (no aisle node inside today; spec asserts no spot inside either) |
| Arena mouth and apron | `arena.mouth` x 86..114 at z -2, extended to the loop's inner edge: box x 84..116, z -4..12 | no stopping |
| Podium | `Podium.PromptAnchor` (118, 6) | no stopping within 6 studs |
| AisleSouth camera line | (100,5,28) to the mouth: box x 94..106, z -2..30 | no stopping (crossing the loop is fine) |
| Doors and gates | Arcade (100,130) w72, PrizeHall (12,130) w40, PrizeEast (70,94) w18, DoorA (-40,94) w14, DoorB (-40,-58) w12, Photo (214,130) w24, RetroArch (26,-132) w16, PartyArch (164,-132) w14, VideoLock (192,-58) w12, VideoSouth (214,38) w12 | no stopping within max(width/2 + 4, `DoorClearance` 8); door nodes are pass-through (stop time 0, never a meeting) |
| Tunnel and spawn axis | EntranceAxis z 94 to z 130 (pinch at z 109 is 30 wide) | pass-through only |
| Seats | every station's `Seat1`/`Seat2` | no stop point within `SeatClearance` 4 of a seat or in its front box (LookVector x 4, 3 wide); a play spot is beside the cabinet body, never on a seat line |
| Wheel sight corridor | from the PrizeWalk node nearest `landmarks.PrizeWheels` (about (6.7, 94)) to (4,74), 6 wide, plus 6 studs round the wheel's spin-prompt anchor | no stopping |

**Behaviours** (pure, in `RegularRules`). A trip is picked by weight from `Config.Regulars.TripWeights` among the kinds that have a free, reachable spot whose zone is under its cap.

| Kind | Weight | Where (layout hook) | Stays (s) | Pose and focus |
|---|---|---|---|---|
| play | 0.40 | cabinet spots of `PlayGames` (beside the body, facing the `Screen`) | 8-18 | stand; cheers as today |
| watch | 0.15 (x3 while a tournament is live) | (a) 4 `WatchSpots` on the loop's south flat outer edge: x = 100 +-22 and +-30, z = 18 + 6, facing `arena.focus` (100,-58), under the scoreboard mirror (100,53,-58); (b) "over the shoulder": 2.5 behind and 1.5 aside a spot where another walker is playing (never behind a real player) | 6-14 | stand; within 3 degrees of the focus, yaw jitter 0 |
| hangout | 0.15 | bench sit points from `ArcadeDressPlan` benches (plaza (85,52), (85,68), (138,70) facing the Joystick (124,60); Raceway 3; PhotoRest 3; Retro 2; Party 1; Video 1; Sports 2), 2 sit points per bench (width 5) | 10-25 | **sit** (anchored, stock R15 sit pose), facing the bench's target. Benches have no `Seat`, so no player loses one |
| wheel | 0.10 | 2 `WheelSpots` on the PrizeWalk band, (4-10, 94) and (4+10, 94), facing (4,74), outside the sight corridor and >= 2 studs from every `Reserved_Claw` 8x8 footprint | 6-12 | stand; at most 2 at the wheel |
| wander | 0.20 | another aisle corner (not a door node) | idle 3-8 | stand; signature emote as today (named only) |
| chat | interrupt, not a trip | two walkers stopped within `ChatDistance` 6 at a corner (not a door, not a keep-out) | 4-7 | both face each other (within 3 degrees), `ChatGap` 3 apart; lower id plays `BigWave` once; both cool down 45 s; at most 2 chats at once; chance 0.35 per meeting |

- **Yield rule (stand and yield):** a play spot whose station has a player in `Seat1` or `Seat2` is never picked. A walker at a spot leaves on the next tick (<= 0.25 s) when a player sits at that station or comes within `YieldDistance` 6 studs of the spot. Its next trip excludes that station for 30 s.
- **Real sitting at cabinets** (decision c B) would need `StationService` to ignore NPC occupants and evict them when a player uses the sit prompt; a kid might still see a taken seat. It touches StationService (Risk high): not recommended.
- **Snack bar:** in the Food Court west of Door A (-40,94), an aisle end outside the regulars' graph. v1 uses benches for "hang out". Extending the graph into the Food Court is a follow-up card.
- **Attract mismatch:** a cabinet with a walker beside it still blinks "PRESS START" (attract checks seats only). Follow-up: server sets `NpcPlaying` on the station. Not in this card.
- Walk speed is stable per NPC, 8.5 to 11 (seeded), so walkers do not move in step. Start times staggered with `IdleMax`, as today.
- Named regulars keep `challenge`, `available`, `hold`, `place`, `model` and the tournament flow. Extras are left out of all of them: `available()` lists named only, `challenge(-201)` returns at once, `Regulars.get(-201)` is nil (new `Regulars.extra(id)`).

#### Part 3: outfits (`src/shared/NpcLooks.luau`, pure)
Without outside assets (default): `HumanoidDescription` part colours plus recolouring R15 parts after the build: sleeves (UpperArm top / LowerArm + Hand skin = short; all top = long; arms in a second top token = raglan), legs (UpperLeg bottom / LowerLeg skin = shorts; all bottom = trousers), Foot = shoes, LowerTorso always = bottom (no bare midriff). Scale: height {0.94, 1.0, 1.05}, width {0.95, 1.0, 1.05}, head {0.95, 1.0}. Hats and back items from `Catalog` through `CosmeticAssets.clone`. Hair, Shirt/Pants textures and other faces need Creator Store ids, moderation and a load-failure fallback: option (e), not the default.

**Token sets** (each colour also needs contrast >= 1.6 against `Carpet`, checked with `VenuePalette.contrast`):
- Tops (13): Coral, CoralDeep, Magenta, Pink, Peach, Sun, Lime, Purple, Orange, Lilac, Pearl, Blush, Steel.
- Bottoms (6): Violet, Chain, Rosewood, RosewoodDark, LilacDeep, Steel. (Trim and Plum fail contrast; Ink, Carpet, Wall, Body too dark.)
- Shoes (8): Pearl, Coral, Sun, Lime, Magenta, Peach, Purple, Steel.
- Never: Cyan (glow only), Gold/GoldDeep (tickets only), any `Semantic` colour.
- Taste rule: the bottom is always a base or surface token; an outfit has at most 2 neon or identity tokens.

**Skin set** (documented exception, added to `docs/venue-palette.md` as "NPC skin", not a palette role): the 6 existing tones (240,190,140), (150,100,70), (255,214,170), (205,150,110), (110,75,55), (250,205,165), plus (232,170,128) and (88,58,42). Dealt round-robin, so each tone is used exactly 3 times in 24.

**`NpcLooks.assign(roster, seed) -> { [key] = Look }`**: Look = `{ skin, top, sleeve, sleeveTone?, bottom, legs, shoes, hat?, back?, height, width, head, walkSpeed, silhouette }`. Deterministic: each NPC's own `Random.new(fnv1a(seed .. key))` (FNV-1a in the module). Roster fixed: named 6, then extras by id. Greedy: each NPC takes the first of its shuffled candidates that breaks no rule against those already assigned. Named regulars are pinned. Adding an extra at the end changes no earlier look. `Config.Regulars.LookSeed` is fixed, so every server and visit gives the same result.

**`RegularRules.placeStarts(graph, looks, seed)`** deals start corners deterministically so two rigs on linked corners never conflict.

**"Neighbour" and the rule (exact):**
- Neighbours are (a) roster ring distance <= 2 (24 in a ring) and (b) rigs whose start corners are linked in `graph.links` at the build.
- Two rigs conflict if they have the same `top` token, share any accessory id, or have the same `silhouette` (headwear class none / hat / back / both x height band). Neighbours never conflict.
- Global: no accessory id twice among the 24; each top token at most 2x; each skin tone exactly 3x.
- Extras' headwear mix: 7 hat only, 5 back only, 4 both, 2 none (11 hats, 9 backs from about 28 Common+Rare hats and 24 backs once named items are removed).

**Items extras may wear:** kind Hat or Back, no `season`, not `test`, has a `model`, not one of a named regular's items. Extras Common and Rare only; named regulars up to Epic (Bonus Benny's PaddleWings is Epic); Legendary never. `perk` does nothing on an NPC. **Wheel-visibility lesson:** the crowd is a walking showroom of winnable Common and Rare prizes, so they feel within reach; Legendaries are seen only on the wheel and on real winners, so winning one stays special. An NPC never points at the wheel, never says "win this", never links to a spin. Pets: none in v1 (decision d).

**Named regulars' raw colours against the palette** (none is a token today; `venuepalette.spec` does not scan `Regulars.luau`):

| Regular | Shirt today, closest token | Pants today, closest token |
|---|---|---|
| Pixel Pete | (60,200,110), Lime | (40,50,90), Steel (navy off palette, fails contrast) |
| Joystick Jo | (235,110,40), Orange | (50,50,60), Chain |
| Ticket Tess | (230,70,160), Magenta | (70,40,110), Violet |
| Combo Carl | (70,130,235) blue: no token, so Coral (decision i) | (30,30,40), RosewoodDark |
| Retro Rae | (250,205,70), Sun | (120,50,70), Rosewood |
| Bonus Benny | (150,90,220), Purple | (35,70,70) teal off palette, so LilacDeep |

Recommendation: migrate to tokens (`Regulars.List` holds token names, e.g. `shirt = "Lime"`); `venuepalette.spec` adds `Regulars.luau` and `NpcLooks.luau` to its scan. Names, ids, habits, tells, signatures, hats and backs unchanged. Pixel Pete stays `Config.FirstSteps.TutorialRegulars`.

**Extra names and tags.** Recommended: no tag (decision b). Keys still kid-friendly, original, used as seeds: PinballPia, GumdropGus, TurboTam, NeonNico, BubbleBea, JoypadJay, SprinkleSam, HighScoreHana, BounceBo, CometCleo, GlitchGil, MarqueeMax, PopcornPoppy, RallyRen, DoodleDee, ZippyZed, CoasterCora, BeepBix (ids -201..-218). They avoid "Lucky" and "Jackpot" and avoid sounding like a named regular.

#### Proposed docs/design.md changes (not made)
See the section below.

#### Config
- `Config.Regulars` changed: `MaxAnimated = 16` (was 4; now means rigs with tracks). Removed: `PlayChance` (replaced by `TripWeights.play`).
- Added:
```lua
MaxWalking = 8, ExtraCount = 18, ExtraIdBase = -200, PartBudget = 480,
TripWeights = { play = 0.40, wander = 0.20, watch = 0.15, hangout = 0.15, wheel = 0.10 },
LiveWatchBoost = 3,
WatchMin = 6, WatchMax = 14, HangoutMin = 10, HangoutMax = 25, WheelMin = 6, WheelMax = 12,
WatchOffsets = { 22, 30 }, WatchEdge = 6, ShoulderBack = 2.5, ShoulderSide = 1.5,
WheelSpotOffset = 10, MaxAtWheel = 2, WheelCorridor = 6,
ChatDistance = 6, ChatChance = 0.35, ChatMin = 4, ChatMax = 7, ChatCooldown = 45, MaxChats = 2, ChatGap = 3,
YieldDistance = 6, YieldStationSeconds = 30, SeatClearance = 4, DoorClearance = 8, PodiumClearance = 6, LingerSpacing = 4,
ZoneCap = { default = 6, EntrancePlaza = 5, PrizeHall = 3 },
WalkSpeedMin = 8.5, WalkSpeedMax = 11,
SitAnimation = "rbxassetid://2506281703", -- stock R15 sit, verify it loads (Roblox-owned)
LookSeed = 1103, ExtraHeadwear = { hat = 7, back = 5, both = 4, none = 2 },
ExtraRarities = { "Common", "Rare" }, NamedMaxRarity = "Epic",
CollisionGroup = "Regulars",
```
- New `Config.CrowdLod = { UpdateHz = 2, MaxLowQuality = 3, Radius = 40, MaxVisibleExtras = 6 }`.
- Data, not Config: `Regulars.Extras` (id, key, name), `NpcLooks.Skin`, `NpcLooks.Tops/Bottoms/Shoes`.

#### Metrics
1. Average session time in the Arcade zones: if it does not rise 10% or more within 2 weeks, the crowd is not the missing piece.
2. Share of sessions with an aura battle against a named regular: if it drops 20% or more, the named six are lost in the crowd; add a subtle tell (rim light on their tag) before adding extras.
3. Phone FPS p10 in the arcade: a drop of 10% or more week on week means lower `ExtraCount` to 12 or `ZoneCap`.
4. Time from spawn to first game in the first session: if it grows, walkers are in the way; widen keep-out zones at the tunnel and plaza.

#### Ethics check
All pass: no loss-framed pressure (NPCs say nothing); no grinding (no reward); purchases separate (NPCs never link to a shop, wheel or spin); no pay-to-win (perks do nothing on NPCs); paid random items (Common/Rare shown reveals no odds and steers no spins; Legendary never worn; wheel odds unchanged); positive social pressure (no NPC rates looks or counts spending; extras have no names, appear in no list or count, players keep their Roblox name labels); works for a 9-year-old with no Robux (everyone sees the same crowd).

#### Build notes
Order, three commits: (1) Part 1: the wait, `pruneToLargest`, `stats()`. (2) Part 3: `NpcLooks`, applied to the named 6, palette migration. (3) Part 2: extras, tiers, behaviours, CrowdLod, collision group. Looks come before extras so extras never ship as clones.

Unconfirmed from code (the build checks them): the rig body's triangle count (decision h), the stock R15 sit animation id, the wheel's facing and spin-prompt position (checked via `regulars_keepout`), and whether the L2 fake supports attribute-changed signals.

## Build notes (npc-life, 2026-11-03): where the build differs from the pack
- **Names.** The plan module is `src/shared/AisleWalkPlan.luau` (not `CrowdPlan`, which is the arena spectator crowd's plan and is untouched); its spec is `tests/specs/aislewalkplan.spec.luau`. The crowd's tuning lives in `AisleWalkPlan.Tuning` (like the other `*Plan` files), not in `Config.Regulars`; `Config.Regulars.MaxAnimated` and `PlayChance` are now unused legacy keys.
- **Extras only in the redesigned arcade.** `RegularService` builds the 18 extras only when `Config.Venue.Layout == "redesign"`; the old venue keeps its six until the VR9 cutover.
- **Over-the-shoulder watching (watch kind b) is not built;** watch trips go to the four watch spots. Walkers at the snack bar stay a follow-up.
- **"Live tournament" boosts watching** when any named regular is held for a bracket (`npc.held`), so TournamentService needed no change.
- **Named regulars' heights.** To keep neighbours apart in silhouette, the six named regulars got small height bands (Pete and Rae normal, Jo and Carl 1.05, Tess and Benny 0.94). Names, ids, habits, signatures, hats and backs are unchanged; Jo's tell reads "Loves to Flex." (aura rename).
- **Crowding zones.** Outside the plaza and the Prize Hall a crowding zone is a 40-stud square (`Tuning.CellSize`), because one "Arcade" zone with a cap of 6 would have capped all cabinet play at 6.
- **Bench seat height** (`SeatTop`, `SitRootAbove`) are first guesses to tune in Studio.
- **Review (docs/reviews/arcade-life-crowd-code.md):** the two Majors (no `regulars_facing` / `regulars_collide` rows, no L2 scenario for yielding and the restart) and the four Minors are fixed in 1bc951b.

## UI brief
No UI change under the recommended decision (b) A: no screen, HUD, copy or prompt text changes, so `ui-designer` was not run (no `docs/ui/arcade-life-crowd.md`). If Daniel picks (b) B: extras get a `ProximityPrompt` ActionText "Wave", no ObjectText, HoldDuration 0, MaxActivationDistance 8, RequiresLineOfSight false; it hides while a named regular's "Aura" prompt is within 12 studs; a tap makes the extra face the player and play `BigWave` once (5 s per-player cooldown, no reward, no text). `ui-designer` still not needed; `ui-reviewer` checks prompt overlap on a phone. Quality-score line: n/a.

## Economy check
No economy change. Tickets, aura score, payouts, caps, boosts, wheels, snack prices and Robux products are not touched; no `DataService.addTickets` path is in the diff. `economy-analyst` not run.

## Files the build will touch (claims list)
- Part 1: `src/server/RegularService.luau`, `src/server/RegularRules.luau`, `src/server/DevCommands.luau` (audit adds `regulars.stats`), `tests/specs/regulars.spec.luau`, `tests/scenarios/regulars.scenario.luau`, `tests/adapters/rehearsal.luau`, `docs/testing.md`.
- Part 3: `src/shared/NpcLooks.luau` (new), `src/shared/Regulars.luau`, `src/shared/Config.luau`, `tests/specs/npclooks.spec.luau` (new), `tests/specs/venuepalette.spec.luau`, `docs/venue-palette.md`, `src/server/RegularService.luau`.
- Part 2: `src/server/RegularService.luau`, `src/server/RegularRules.luau`, `src/shared/Regulars.luau`, `src/shared/Config.luau`, `src/client/CrowdLod.luau` (new), `src/client/Main.client.luau` (start it), `tests/specs/regulars.spec.luau`, `tests/scenarios/regulars.scenario.luau`, `tests/adapters/rehearsal.luau`, `tests/adapters/budgets.json`, `docs/arcade-redesign.md` (5b rows), `docs/design.md` (after approval only).
- Always `python scripts/agent-claims.py check npc-life <path>` first and re-read before editing.

## Sibling-session overlap
- **aura-rename-aura-score-p:** edits the regulars' text in `Regulars.luau` (tells), prompt text "Mog" to "Aura", and the tag/score display in `RegularService.buildNpc`/`nameTag`. This card does not touch those strings; it changes only the colour fields and adds `Regulars.Extras`. Same files: take turns through claims.
- **aura-arena:** edits `RegularService.challenge`, busy handling, how a regular who starts a battle looks (private session), plus arena and cutscene code. This card's `tick` tier refactor touches the busy branch, so aura-arena lands first and this card rebases. This card does not touch `challenge`, MogService, TournamentService or the arena; watch spots sit outside the rim and only read `arena.focus`. Agree the `regulars.stats` field names with that session.
- Any new player-facing text says "aura" (this card adds none).

## Proposed docs/design.md changes (after approval)
- In the "Loop" bullet, after "NPC spectators": "**Arcade crowd (arcade-life-crowd):** six named regulars (tagged 'Regular', challengeable to an aura battle) and 18 unlabelled extras (scenery: no prompt, never in a list, never passed off as players: no name over the head). Each has a stable palette-true look (no two neighbours alike). They play standing and step away from players, watch screens, sit on benches, visit the wheel and wave to each other. They never stop on seats, doors, the arena mouth, the stage or the wheel's sightline. NPCs never wear Legendary items; Epic only on the named six."
- `RegularService` header rule "labelled Regular, never passed off as players" becomes "named regulars are labelled; extras carry no name or tag and appear in no list."

## Quality lessons applied
Visuals bar of top Roblox games (no clone crowd: colour-blocking, size variety); dense sectioned arcade (aisles busy, but seat, front and door clearance kept); one palette (tokens only, named regulars migrated, Carl's blue flagged); crowd faces focus (every audience states its focus and is held to 3 degrees, jitter 0); wheel shows its prizes (sight corridor kept clear, Legendary never worn, Common/Rare as showroom); zone map looked up (clothing is not a zone surface); ask for approvals in chat (decisions a-i); kids audience (no midriff, original names, no text). Not applicable: model flaw reviews, varied cabinet looks, real arcade signs, signs that fit their mesh.

## Design-review-lens self-check (`docs/design-review-lens.md`; the `frontend-design` skill was not loadable)
1 Grounded: pass. 2 One hero: pass (wheel and arena mouth corridors stay clear). 3 Typography: n/a. 4 Structure carries meaning: pass (only challengeable NPCs wear a tag). 5 Sparing motion: pass (<= 2 meetings, cheer gaps, 16 animated). 6 Copy: n/a. 7 Tokens first: pass. 8 One palette: **Major finding today** (named regulars are raw RGB, Carl's off-palette blue, Benny's teal pants); fixed by Part 3. 9 Quality floor: pass (contrast >= 1.6 against Carpet). 10 Generic defaults: **Minor finding**: one stock face on all 24 (option e B).

## Trello description (paste-ready)
Arcade life: 24 walkers (6 named + 18 scenery extras) with stable palette-true outfits, no two neighbours alike; they play, watch, sit on benches, visit the wheel and wave.
Part 1 first: no false "25 of 37 corners cut off" warning (wait for matching venue, pruneToLargest, stats()).
Budgets: <= 8 walking, <= 16 animated, <= 480 parts, plaza triangles measured (cap 250k).
No tickets, aura score or UI touched. Extras: no prompt, no tag. NPCs never wear Legendary.
Needs Daniel: decisions a-i; phone FPS test on a device.
Pack: docs/cards/arcade-life-crowd.md. No UI files.


## Hand-over from npc-life, 2026-11-03 (read this first in a fresh session)

Daniel's follow-up requests after the playtest went to npc-life through the VR8 session. State at hand-over:

### Done (committed)
| Item | Commit | Notes |
| --- | --- | --- |
| Aisle walkers, outfits, tiers (this card) | 7a6d9e4, 1bc951b, 9cb796e, f9cb49b | 24 walkers, `RegularService`, `AisleWalkPlan`, `NpcLooks`, `CrowdLod` |
| Dance floor: 1 DJ + 10 procedural dancers; couches and poufs sized for the tallest avatar with real Seats and Sit prompts (west wing) | 4c1dc63 | packs `docs/cards/dance-floor-life.md`, `docs/cards/show-lounge-couches.md`; review `docs/reviews/dance-floor-life-code.md` |
| Arcade pockets adopt `SeatPlan` (arcade-floor session) | 0d6fe6c | 23 seats in the Arcade; those couches are arcade-floor's (`ArcadeFloorPlan.recipe()`) |
| Hats fitted to NPC heads | b7d6674 | `NpcRig.addAccessory` + `WearScale.SceneryHatFootprint` 1.15; all 49 catalog hats 0.88 to 1.15 head widths on the smallest head, the 14 walkers 0.91 to 1.15, limit 1.4; `dev:Invoke("npchats")`, `scripts/studio/hat-audit.luau`, `npcrig.spec`, `wearscale.spec`. Only hats were audited: back items still get the players' readability boost. |
| Every walker can be challenged (all 24 have the MogPrompt) | 244ef7d (aura-arena) | the far-walker rewrite must keep the prompt on extras, enabled by busy/held |

### NOT done
1. **Arena crowd diversity** (men and women, skin tones, builds, hair, outfits): pack `docs/cards/arena-crowd-diversity.md` is approved (decision a: generate 9 to 10 new fan meshes with Studio `generate_mesh`, at most 700 triangles each). Nothing built. Needs a Studio session for the art, then `CrowdPlan` seeded mix + `ArenaDress` tint rule + specs. The arena crowd is `CrowdPlan`/`ArenaDress`/`CrowdMotion`/`ArenaCrowd`, not the aisle walkers.
2. **Walker freeze rewrite: DONE by card `docs/cards/walker-clock.md` (2026-11-04); the text below is the brief.** (Daniel: walkers beyond `Config.Regulars.ActiveRange` 90 studs freeze, which looks strange). Design as VR8 sent it: a walker's position is a pure function of (seed, path, shared clock) so a far walker is always where it should be and already mid-walk when it comes into range; distance changes only the update rate and whether it animates, never whether it moves. Tiers: near (full animation, collision avoidance), mid (lower rate, interpolated, simple walk cycle), far (position only at 1 to 2 Hz with smoothing, no animation); hide only what is out of view or beyond streaming range. Verify in Studio by measuring each walker's displacement across a 10 s window at near, mid and far distances (each must move), re-run the 10-minute route (frame times, instance growth), add a spec for the pure position function. Needs a pack and Daniel's approval of tiers and rates (decision in chat) before building. Touches `RegularService` (tiers `walk`/`linger`/`frozen`), `RegularRules`, `AisleWalkPlan`, `CrowdLod`; keep aura-arena's challenge changes (extras challengeable, prompt enabled by busy/held).
3. **Walker wall problem: investigated and fixed in `walker-clock` (unchecked first leg from a place to the second corner; plans now go through the place's own corner; stalls cut from 12 s and a snap to 2.5 s and a nudge; two stall spots left, see `docs/reviews/walker-clock-studio.md`).** Brief: Start from `RegularService.legClear` (blockcast y 1.5..5.5), the keep-out shapes and the graph legs.
4. **Lounge guests** (Show Lounge): 4 sitters on couch seats near the stage and 4 lingerers on a small waypoint loop; plan is in `docs/cards/show-lounge-couches.md`. Use `NpcRig.build`, `NpcLooks.assign` with own roster keys, seats from `WestWingPlan.build(layout).meshes[i].seats`, set the seat attribute `Guest = true` while seated (`SeatDress` hides the prompt), stock sit animation `AisleWalkPlan.Tuning.SitAnimation`. Not built.
5. **Rehearsal rows and budgets**: `dance_world`, `dance_rigs`, `dancers_parts` and lounge rows are not in `tests/adapters/rehearsal.luau` / `budgets.json` (they were claimed by other sessions). The 67 new west-wing Seat parts raise `showlounge_parts` (157 to 205) and `jamrooms_parts` (137 to 156): update the baselines. `DanceService.stats()` and `dev:Invoke("dance")` give the numbers (188 parts of 260, 0 overlaps, 0 prompts, 0 parts outside the Regulars collision group).
6. **Docs**: the section 5d text for `docs/arcade-redesign.md` (dance floor, couch sizes) is saved at `C:\Users\danie\AppData\Local\Temp\claude\C--Users-danie-dev-roblox-game\6c4b9018-f351-4fc5-bd5f-0446e0026c4a\scratchpad\section-5d.md`; add it before section 6 (the file was claimed by arcade-floor at the time).
7. **Venue backup**: I changed the saved venue's west wing in Studio (`scripts/studio/westwing-seats.luau`, couches and 67 seats). arcade-floor says it backed up the venue after its own change, which was after mine; confirm with `scripts/studio/README.md` steps and the fingerprint. Daniel must save the place.
8. **Not verified**: phone frame rate; any screenshot of the dancers, DJ, couches or hats (`screen_capture` times out when the Studio window is hidden); sitters seen sitting with the stock animation (the seat test was numeric: seated, faces the right way, prompt hides and returns).

### Files involved
`src/shared/DancePlan.luau`, `DanceMotion.luau`, `SeatPlan.luau`, `WestWingPlan.luau` (exports `DanceFloor`, `StageTop`, `DJBoothAt`; `mesh()` sizes couches through `SeatPlan`), `WearScale.luau`; `src/server/DanceService.luau`, `NpcRig.luau`, `SeatDress.luau`, `WestWingDress.luau`, `RegularService.luau`, `DevCommands.luau` (`dance`, `npchats`), `Main.server.luau`; `src/client/DanceFloor.luau`, `Dance.client.luau`; specs `dance`, `seatplan`, `npcrig`, `wearscale`, `westwing`; Studio scripts `dance-check.luau`, `westwing-seats.luau`, `hat-audit.luau`.

### Traps I hit
- R15 rigs made from a `HumanoidDescription` have `AnimationConstraint` joints, not `Motor6D`; writing `Transform` works on both (`DanceFloor.findJoints` accepts either).
- `execute_luau` resets the camera after each call; set `CameraType = Scriptable` and `CFrame` inside the same call as the measurement. A hidden Studio window renders nothing, so `screen_capture` times out and `BindToRenderStep` never fires.
- Client modules loaded by `require` in `execute_luau` can be a second instance; use attributes or `dev:Invoke` for facts.
- The venue is saved in the place: code that builds parts (seats) must be re-run on the saved venue in Edit mode (`westwing-seats.luau`), and signal connections made at build time are lost, so seats are tagged `CouchSeat` and wired at run time by `SeatDress.start()`.
- The Lune fakes have no signals: wrap connections in code that specs build through in `pcall` (see `SeatDress`).
- Hat ratios: measure in the head's own axes (a rig turned in the world looks 1.4x wider in an axis-aligned box).
- Claims are all-or-nothing: one held path fails the whole claim; the files `Config.luau`, `rehearsal.luau`, `budgets.json`, `arcade-redesign.md` are often held by others, so put tunables in your own module's `Tuning` table.
- I ran `git reset` on one path once (against the rules); nothing was lost, but do not.
- Never overwrite a module with Write before `git ls-files` (see memory `feedback-check-name-before-new-module`).
