# Card pack: Replace the Show Lounge and Jam Rooms with a small arcade annex
Slug: remove-west-wing-annex · Trends brief: current (review by 2026-12-31) · Date: 2026-11-16
Requirements: R-0026 (status new, no criteria yet; the PO adds them from the acceptance criteria below)
Lane: Standard (world and data; no screen UI, no economy change; L3 world audit added) · Product lane: venue
Risk: normal (touches no DataService, ShopService, ProcessReceipt, ProfileSchema, Net remote, payout or ticket path, or Robux product; the profile fixture test in AC12 only proves that)
Agents run: game-designer (spec). Not run: ui-designer (no screen; door plates are world art, copy goes to the ui-designer at build time), economy-analyst (no payout, cap, boost or round change), market-researcher (brief is current).

## Requirement
| Id | Daniel's words | Criterion and check |
|---|---|---|
| R-0026 | 2026-11-04: "Remove the Show Lounge, the Jam Rooms and Sky Climb; put a small arcade annex in their place, like the other annexes". 2026-11-16: "the dance floor, jam rooms, and sky tower", and he sees none of it in the live game | The Show Lounge, Jam Rooms (this pack) and the Sky Climb tower (bumper-cars P0) are gone from the saved venue and from the published game; a small annex with playable stations stands in their way; routes keep working. AC1 to AC16. |

Why he sees none of it live: `Config.Venue.DressWestWing = false`, and nothing reaches the live game until Daniel saves and publishes the place. Phase W3 first checks, read-only, what the saved place holds (the budgets still count 157, 137 and 105 parts in the three rooms, so the rooms exist in the saved place).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-16 |
| Approved by Daniel (in chat; record date and answers to decisions D1 to D10) | [x] 2026-11-16 in chat: D1 and D2 annex site and content as recommended (5 stations, 3 Basket Toss + 2 Bagel Tennis); D3 Orange sports look; D4 and D5 retire the DJ, dancers and lounge and jam music; D10 B, removal publishes first, Sky door panelled until bumper P3; D9 cost accepted. D6, D7, D8 taken as recommended (not asked separately: no Sky Climb achievement or saved data, corridor widths as written) |
| Built (commit hashes per phase W1, W2, W3, W4) | [ ] W1 built 2026-11-16 (commit "Annex W1", note `docs/reviews/remove-west-wing-annex-w1-build.md`); W2 built 2026-11-16 (commit 3ee0f92, note `docs/reviews/remove-west-wing-annex-w2-build.md`); W3 built in Studio 2026-11-17 and saved to Roblox as place version 625 (not published) (see the note `docs/reviews/remove-west-wing-annex-w3-build.md`: annex stations grey, two budget questions for the PO); W4 built 2026-11-18 (commits f946f03 dance code and the switch, 3b05e1f lounge/Jam plan and builders, and the close-out commit; note `docs/reviews/remove-west-wing-annex-w4-build.md`; src and scripts only, nothing in the saved place touched) |
| Code review (docs/reviews/remove-west-wing-annex-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked | n/a (no screen UI); design-review lens on the doorway plates and annex: [ ] |
| Economy checked | n/a (confirmed by AC13) |
| Venue backup exported and fingerprint checked after W3 | [x] 2026-11-17 `backups/venue-2026-11-17-151652.json`, 6915 instances (6820 saved + 95 UIGradients the backup cannot save), `6915 parts=4454 stations=64 hash=224562824`; before W3: `venue-2026-11-17-145611.json`, 7362 + 100 = 7462, hash 85749595 |
| Daniel saved and published; `compare-hashes.py` 0 differ | [ ] |
| Playtested (a walk through the annex and both routes) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Verdict
Needs decisions: the design is complete and consistent, but Daniel must pick what goes in the annex, its look and the ship order, and accept the cost below.
1. It removes finished work: the DJ and 10 dancers (dance-floor-life), the lounge and jam music, the couches and about 67 west-wing seats, and the lounge and Jam part of the WestWing kit. Nothing in saved player data is tied to any of it (no profile key, no badge ever built), so no player loses anything.
2. The annex uses the east half of the old lounge, so every west-wing route (Food Court door, DoorB, the Sky door to the bumper rink) keeps a clear lane; the west half is sealed (roof and shell stay), not rebuilt.
3. Studio need is about 13 minutes in three stretches of 5 minutes or less, plus Daniel's save and publish. Nothing is live until he does that.

## Daniel to approve (answer in chat; recommendation first)
- [ ] D1 Site: a new zone `WestAnnex` in the old lounge's east half (x -128..-40, z -90..6), lanes kept, everything west of x -128 sealed with shell and roof kept (recommended). Alternative: tear the sealed part down fully (more Studio time, no gain).
- [ ] D2 Content: 5 playable stations, 3 Basket Toss lanes (BasketToss_4..6) and 2 Bagel Tennis tables (SpellVolley_4..5), because those two games have the fewest stations today (3 each); 2 benches and a bin; no reserved slot (recommended). Alternative: 6 one-seat cabinets (2 each Snake, Snack Drop, Run and Escape).
- [ ] D3 Look: reuse the `sportsCourt` sub-aesthetic (Orange accent, grade cyan), so no new look; retire `showJam`; the sealed zones use `backHall` (recommended). Door label of 12 characters or fewer, e.g. HOOPS (copy chosen by the ui-designer, approved by you at the door-plate stage).
- [ ] D4 DJ and the 10 dancers: retire. Switch off first (`Config.Venue.WestLounge = false`), delete the code in W4 after your publish (recommended). Alternative: move them to another room (no stage exists elsewhere; costs a new card).
- [ ] D5 Music: delete the lounge and jam beds and their ids; the annex hears the Sports Court bed; the APM Music allowance stays in the docs (recommended).
- [ ] D6 Sky Climb achievement: nothing to migrate (never built); drop "the Sky Climb perch" from design.md (recommended).
- [ ] D7 Saved data: none tied; a fixture test proves a profile saved before the change loads and saves back byte-identical (recommended).
- [ ] D8 Route corridor: `AnnexSpine` 24 wide from (-96,6) to (-96,-90) and `AnnexDoorB` 12 wide from (-40,-58) to (-96,-58); no station, bench or sign inside either (recommended).
- [ ] D9 Accept the cost to finished work listed under Cost (recommended: yes, he asked for it twice).
- [ ] D10 Ship order versus bumper-cars: Option B, R-0026 ships first in its own publish (bumper P0, then W1 to W3), the Sky door closed by a plain wall panel until bumper P3 opens the rink (recommended, because his request has been waiting since 2026-11-04). Option A: one publish for both packs (no panel, but his request stays off the live game until bumper P4 is done).

## Cost (what Daniel asked to see first)
| What | Cost |
|---|---|
| Work already done and lost | dance-floor-life (DanceService, DancePlan, DanceMotion, DanceFloor, Dance.client, dance.spec, scripts/studio/dance-check.luau, dance DevCommands); show-lounge-couches seats for the lounge, Jam and Hall (about 67 seats; LoungeCouch stays, the Buddy Lounge uses it); lounge music commits `41c4089` and `4c1dc63` (not verified by the designer; the builder checks `git log`); the lounge and Jam parts of the WestWingPlan and WestWingDress kit; the DJ booth, drum kit and amp generated meshes (assets stay on Roblox, unused). Bumper-cars P0 and its Sky Climb files are that pack's cost, not counted here. |
| Builder time | 4 sittings on Sonnet: W1 (may split in two), W2, W3, W4. |
| Studio time | about 13 minutes in three stretches of 5 minutes or less (W3), one Studio user at a time; queued behind the aura wave and Fizz Float venue work. Plus a read-only look at the start of W3 (about 3 minutes, inside the 13). |
| Daniel's time | about 10 minutes to answer D1 to D10; about 5 minutes to accept in Rojo, save and publish; about 5 minutes to walk through. |
| Risk to players | none to saved data (AC12). Roof coverage is the one world risk (roofs were built per zone): the L3 audit checks coverage, not part names. |

## Acceptance criteria
- [ ] AC1 [spec] Layout: zone `WestAnnex` exists with polygon {-128,6},{-64,6},{-40,30},{-40,-90},{-128,-90} and ceiling 34; `ShowLounge` (kept as the internal name of the sealed west part, as `SpellVolley` and `SkyClimb` kept theirs) shrinks to x -240..-128 with no gate; `JamRooms` keeps its polygon and loses its gate; solid wall `AnnexWest` (h 34) runs (-128,6) to (-128,-90); the Jam gate at (-170,-90) is deleted and its gap filled.
- [ ] AC2 [spec] Routes: from the Food Court gate (-96,6) a walker reaches the annex side of the Sky door (-95,-90) and DoorB (-40,-58); from DoorB it reaches the Sky door side. Lanes are at least 24 and 12 studs wide; no footprint, prop or sign enters them.
- [ ] AC3 [spec] Sealed: no point west of x -128 between z -200 and 34 is reachable from spawn (probes at (-170,-28), (-222,-28), (-195,-140) all fail), except the Back Hall through the atrium once bumper P3 opens it.
- [ ] AC4 [spec] Stations: BasketToss_4..6 and SpellVolley_4..5 exist, tagged `GameStation`, each with seats and a Sit prompt; contract GameStation count 59 to 64. Firing each prompt's server handler seats the player and starts a match (solo) or waits for player 2 (Bagel Tennis).
- [ ] AC5 [spec] Density and clearance: Basket Toss step 10.4, tables 12.7 or more; fronts and seats clear; every opening at least 8 wide and 8.5 high; nothing hangs below `Config.Venue.DoorClearance`.
- [ ] AC6 [spec] Look: `ZoneAesthetics` maps `WestAnnex` to `sportsCourt`, `ShowLounge` and `JamRooms` to `backHall`; no zone uses `showJam`; `docs/venue-aesthetic-map.md` and the data agree.
- [ ] AC7 [spec] Doorways: gate (-96,6) has an Orange tube frame and a plate on both faces naming the annex; the DoorB plates name the annex; in the saved venue 0 plates read SHOW LOUNGE, JAM ROOMS or SKY CLIMB (the Sky door plate itself is bumper-cars P3; until then the panel carries no plate).
- [ ] AC8 [spec] Scoreboards: every annex station has a board or a zone board covers it; the inventory row is filled in.
- [ ] AC9 [spec] DJ and dancers off: with `WestLounge = false` no `Workspace.Dancers`, `DanceService` does not start, no client dance loop runs.
- [ ] AC10 [spec] Music: `AudioBeds` has no LoungeAudience, RoomTone, LoungeMusic or JamMusic (TowerWind stays for bumper-cars); an annex player hears only the Sports Court bed.
- [ ] AC11 [spec] Budgets: `venue_parts` ends no higher than its baseline before W3 (4,814 less what P0 removed); `venue_guis` 114 or fewer; new `westannex_parts` (max 220) and `westannex_lights` (max 2); `showlounge_*` and `jamrooms_*` re-baselined to the shell; `streamed_showlounge_r160` re-centred on (-84,5,-42) at 250,000 or fewer.
- [ ] AC12 [spec] Saved data: a profile fixture saved before the change loads and saves back unchanged.
- [ ] AC13 [spec] Economy unchanged: an annex station pays exactly what its game pays elsewhere; the arcade pool, versus cap and diminishing returns stay per player; `economy.spec` numbers do not change.
- [ ] AC14 [spec] Sky door (Option B only): `SkyDoorPanel` closes the 16-wide opening, no plate, no SurfaceGui; bumper P3 removes it.
- [ ] AC15 [spec] Live equals git: the venue backup fingerprint is recorded; after Daniel's publish `compare-hashes.py` reports 0 differ.
- [ ] AC16 [spec] Dead code gone (W4): `src` and `tests` have no reference to DanceService, DancePlan, LoungeMusic, JamMusic, `buildSkyClimb` or the karaoke builder; `scripts/check.sh` passes.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 zones, gates, wall | L1 | `lune run tests/run venuelayout` | check.sh output | pass (W1) |
| AC2 routes (data) | L1 | `venuelayout` (lanes clear of footprints) | check.sh output | pass (W1) |
| AC2 routes (world, route audit) | L3 | rehearsal `reachability` with walk targets `annex@-96,-40`, `skyDoorSide@-95,-84`, `door@-40,-58` (Food Court to Sky, DoorB to Food Court, DoorB to Sky) | `reports/2026-11-17-west-annex/rehearsal.json` | pass (W3: Food Court gate to Sky door side, DoorB, 108 of 108 targets; `reachability_closed` holds) |
| AC3 sealed | L3 | rehearsal row `west_sealed` (new, 3 probes must fail) | same | pass (W3: 3 probes west of x -128 fail) |
| AC4 stations register and seat | L2 | `lune run tests/run --layer L2 westannex` (new scenario) | check.sh output | pass (W2) |
| AC4 in the saved venue | L3 | rehearsal rows `stations_register`, `contract` (GameStation 64); each prompt fired, not only present | rehearsal.json | pass for `stations_register` (94 of 94 seats) and GameStation 64; `contract` passes (it failed first on `Zones/BO_SportsCourt/Floor`: that zone was saved unanchored; `west-annex.luau` step 4b anchors it, see the W3 note). Each annex prompt fired through DevCommands `seat` (the `StationService.sitAt` the prompt calls): 5 of 5 seated, in a game |
| AC5 density, clearance | L1 | `arcadefloor`, `doorway`, `venuelayout` | check.sh output | pass (W1) |
| AC5 saved venue | L3 | `scripts/studio/door-clearance.luau` | `reports/2026-11-17-west-annex/doors.json` | pass (0 offenders at 8.5) |
| AC6 look | L1 | `lune run tests/run zoneaesthetics`; `venuepalette` | check.sh output | pass (W1) |
| AC7 doorways | L1, L3 | `doorway` spec; rehearsal row `old_names` (new, plate text count 0) | rehearsal.json | pass (W3: `old_names` 226 texts, none old; the doorways were dressed again from the layout: 6 frames, 22 plates) |
| AC8 scoreboards | L1 | `scoreboardplan` | check.sh output | pass (W1; inventory row in the W1 build note) |
| AC9 dancers off | L2 | `westannex` scenario (flag false: no Dancers folder) | check.sh output | pass (W2); W4: the dance code is deleted, so the case became a source check in `westannex.spec` (no dance file, no `WestLounge` key, no mention in `src`); the client loop is gone with `Dance.client` |
| AC10 music | L1 | `audiobeds` | check.sh output | pass (W1) |
| AC11 stage budget audit | L3 | rehearsal `budgets` rows `venue_parts`, `venue_guis`, `westannex_parts`, `westannex_lights`, `streamed_showlounge_r160` | rehearsal.json | measured at W3: `venue_parts` 4,454, `venue_guis` 109, `westannex_parts` 48, `westannex_lights` 0, `streamed_showlounge_r160` 185,820 at the old centre; the re-centre on (-84, 5, -42) measures 356,236 and cannot hold 250,000 (PO decision). Baselines filled in `budgets.json` |
| AC12 saved data | L1 | `lune run tests/run profileschema` (new fixture case) | check.sh output | pass (W1) |
| AC13 economy | L1, L2 | `economy`, `payoutrules`; `westannex` scenario payout case | check.sh output | L1 pass (W1); L2 pass (W2) |
| AC14 Sky door panel | L1, L3 | `westannex` spec (builder); rehearsal row `sky_panel` (removed by bumper P3) | check.sh output, rehearsal.json | pass (W2 L1; W3 `sky_panel`) |
| AC15 live = git | L3, L6 | `studio-hashes.luau` + `compare-hashes.py`; venue backup | `backups/` fingerprint | fingerprint recorded (W3); 0 differ after Daniel's publish: todo |
| AC16 dead code | L0, L1 | `scripts/check.sh` plus a grep step | check.sh output | pass (W4: `westannex.spec` greps `src` for DanceService, DancePlan, DanceFloor, DanceMotion, LoungeMusic, JamMusic, WestLounge, buildSkyClimb, karaokeRoom; 218,994 checks, 0 failed; the spec itself names the words, so a grep of `tests` finds that one list) |
| Design lens, doorway plates and annex | review | `docs/design-review-lens.md`; top-down screenshot of the annex and one of each doorway face | `docs/reviews/remove-west-wing-annex-art.md` | todo |
| Whole card | playtest | playtester walks Food Court to rink door and DoorB to both, plays each station once | `docs/reviews/remove-west-wing-annex-playtest.md` | todo |

## Phases (one sitting each, builders on Sonnet; venue phases always need Venue.ensure code, an Edit-mode Studio script and a backup)
Order: bumper P0 then W1, W2, W3 (publish), then bumper P3, P4, P5, then W4. Bumper P1 and P2 can run alongside W1 to W3 (they share only `Config.luau`, through claims).
- **W1 data and specs (L1, no Studio).** `src/shared/VenueLayout.luau` (zones, ceilings, walls, gates, aisles, stations, walk targets, grades; bump `version`), `ZoneAesthetics.luau` and `docs/venue-aesthetic-map.md`, `VenuePalette.luau` (zone rows), `DoorwayPlan.luau`, `AudioBeds.luau`, `VenueBlockout.luau` (stage boxes, Proscenium, GuitarSign and the SkyTower extra; this pack owns the file), `Config.luau` (grade tints). Specs: venuelayout, zoneaesthetics, doorway, audiobeds, roofplan, surfaceplan, westwing, adapters, profileschema. May split W1a (layout, look) and W1b (audio, blockout, palette).
- **W2 server and Venue.ensure (L1, L2).** New `src/server/WestAnnexBuild.luau` builds the annex stations, `AnnexWest`, the Jam gap fill and the Sky panel when missing, in the redesign branch of `Venue.ensure` after `BallPitBuild.ensure`; `Config.Venue.WestLounge = false`, gate in `Main.server.luau` and `Main.client.luau`; `tests/scenarios/westannex.scenario.luau`, `tests/adapters/contract.json`, `budgets.json`, `rehearsal.luau` (rows `west_sealed`, `old_names`, `sky_panel`).
- **W3 Studio, Edit mode (about 13 minutes, three stretches of 5 minutes or less).** New `scripts/studio/west-annex.luau`: read-only look first, then deletes the stage, DJ booth, dance floor, couches, Jam instruments, 6 lounge and Jam lights and the old plates; runs WestAnnexBuild; retexts doorway plates; sets LayoutVersion. Then the rehearsal, `door-clearance.luau`, screenshots, the venue backup and its fingerprint. Daniel: Rojo accept, save, publish.
- **W4 dead code (after the publish and after bumper P3).** Delete the dance files and `dance-check.luau`, the Sfx ids (lines 30, 36, 37), the lounge and Jam parts of `WestWingPlan`, `WestWingDress`, `SignStyle` and `SurfacePlan`, `westwing-check.luau` and `westwing-seats.luau` if unused, `Venue.luau` `buildSkyClimb`, the karaoke builder and the lobby directory text (dead under `Layout = "redesign"`), then the `WestLounge` switch. Update `docs/quality-lessons.md` check column for the 2026-11-04 dance-floor row. **Built 2026-11-18 (see the W4 build note for what was kept and why).**

## Files touched and the split from bumper-cars (no file edited by two packs at the same time; use `agent-claims.py`)
| File | Bumper-cars | This pack |
|---|---|---|
| `WestWingDress.luau`, `SkyClimbPlan.luau`, `skyclimb.spec.luau` | P0 only | W4 only, after bumper P3 (lounge and Jam parts of WestWingDress) |
| `VenueBlockout.luau` (incl. SkyTower extra, ~line 1217) | none (not in its list) | W1 owns the whole file |
| `Venue.luau` | P3 `addBumperRink` | W2 hook in ensure; W4 legacy builders, after P3 |
| `DoorwayPlan.luau`, `AudioBeds.luau`, `ZoneAesthetics.luau` | P3 (Sky door name, TowerWind, bumperRink row) | W1, before P3 (different entries) |
| `WestWingPlan.luau` | P3 (lanes) | W4, after P3 |
| `contract.json`, `budgets.json`, `rehearsal.luau` | P3 | W2 before P3 |
| `Config.luau` | `BumperCars` block | `Venue.WestLounge`, grade tints, via claims |
| `VenueLayout.luau`, `VenuePalette.luau`, `Sfx.luau`, dance files | none | this pack |
| Studio lock | P3, P4 | W3; one user at a time |
New files: `src/server/WestAnnexBuild.luau`, `tests/scenarios/westannex.scenario.luau`, `scripts/studio/west-annex.luau`. The Fizz Float (R-0027) bank shares only the Studio lock. `docs/design.md` only after approval.

## Conflicts for Daniel
No agent disagreed (ui-designer and economy-analyst did not run). Differences I settled or left:
1. Ship order: my first draft was one publish for both packs (A); the game-designer recommends B because A keeps a twice-asked request off the live game. Left as D10; B recommended.
2. Annex content: my draft was 6 one-seat cabinets; the designer chose Basket Toss and Bagel Tennis (fewest stations, and next to the Sports Court door). Left as D2.
3. Not verified: commits `41c4089` and `4c1dc63` (no shell); which bed the Sports Court plays; whether roofs were built per zone in the saved place (the W3 look checks).
4. The doc line "the Food Court reaches the Show Lounge through Door B" in venue-aesthetic-map rule 6 is wrong (DoorB is the Sports Court's door); fixed in the proposed edits.

## Card spec (game-designer, quoted in short; full text is in the Decisions and criteria above)
Summary: the east half of the Show Lounge (x -128..-40, z -90..6) becomes a small arcade annex: a 24-wide lane from the Food Court to the Sky door, a 12-wide lane from DoorB and 5 playable stations. The stage, DJ, dancers, dance floor, Jam Rooms and the lounge and jam music all go; everything west of x -128 is sealed (floor, shell, roof stay). The Sky Climb tower is bumper-cars P0.
MDA: mechanic, walk from the Food Court or Sports Court through a short annex of hoops and air-hockey tables on the way to the rink; dynamic, shorter queues at the busiest games and a walk past playable games instead of an empty stage; aesthetic, challenge and fellowship. Trend fit: "arcade with mogs, socialising as a by-product"; the Jam Rooms were closed rooms ("reservable private spaces are a hangout risk").
Art: none new (Basket Toss lane, air-hockey table, `ArcadeDressPlan.Bench`, bin). Config: `Config.Venue.WestLounge = false` (removal switch, deleted in W4); grade tints `ShowLounge` and `JamRooms` replaced by `WestAnnex` with the SportsCourt tint; no payout, pool or ticket key changes.
Ethics: no loss framing, no grinding, purchases separate, no pay-to-win, no paid random items, positive social pressure, free for a 9-year-old: all pass.
Metrics: plays per hour at annex stations against the Sports Court; share of time all Basket Toss lanes are busy before and after; share of sessions through gate (-96,6); median session length within 5% of before (a drop means lost social seating: log a lounge-corner card).
Design-review lens (designer): Q1 sportsCourt is the sub-aesthetic next to DoorB; Q8 palette tokens only; Q12 door copy to the ui-designer; Q13 benches and bin have a function; Q14 sealed zones keep their roof and the rink door is panelled, so nothing reachable is empty. `frontend-design` was not available.
Quality lessons applied: dense banks with real playable machines and no decoys; aesthetic map looked up first; door labels say what is behind; door clearance; every prop has a function; scoreboard inventory; interaction audit fires each prompt; live equals git after publish; no empty social space.

## UI brief
No UI change. Door plates and the annex section plate are world art in the sportsCourt plate style, 12 characters or fewer, copy chosen by the ui-designer at build time.

## Economy check
No economy change (AC13). The arcade pool is per player (`TicketService` works on the player's profile), so more stations do not raise any cap.

## Proposed docs/design.md changes (not made; after approval)
- Line 30: replace "Karaoke rooms and lounge pit 1" with "Arcade annex (west, the old Show Lounge's east half)".
- Lines 46 to 47: mark the 2026-11-04 decision as carded (this pack) with Daniel's answers.
- Line 51: remove the lounge with DJ booth and dance floor, the Jam rooms and Sky Climb from the landmark list.
- Line 101: remove "the Sky Climb perch".
- `docs/venue-aesthetic-map.md`: zone row `WestAnnex` to `sportsCourt`; `ShowLounge` and `JamRooms` to `backHall`; remove `showJam`; new pair diner to sportsCourt at gate (-96,6) (Orange frame, warm light fading over 12 studs); fix threshold rule 6.

## Hand-off
- Done: (builder fills)
- Unverified: (builder fills)
- Files held: (builder fills)
- Next session needs: this pack, `docs/cards/bumper-cars.md`
- Outstanding items: (builder fills; each its own Backlog card)

## Trello description (paste-ready)
R-0026: replace the Show Lounge and Jam Rooms with a small arcade annex (5 stations: 3 Basket Toss, 2 Bagel Tennis) in the old lounge's east half; seal the west half; retire DJ, dancers and lounge music; Sky Climb tower is bumper-cars P0. Lane Standard, Risk normal, no economy change, no saved data tied.
Criteria: gone from the saved venue and live; routes Food Court to Sky door and DoorB keep working; GameStation 64; budgets hold; profile fixture unchanged.
Needs Daniel: D1 to D10 in the pack (site, content, look, DJ, music, achievement, data, corridor, cost, ship order).
Studio: about 13 minutes in 3 stretches; Daniel saves and publishes.
Pack: docs/cards/remove-west-wing-annex.md
