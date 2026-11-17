# Build note: remove-west-wing-annex W2 (server side and `Venue.ensure` hook, L1 and L2, no Studio)

Owner `annex-w2` · 2026-11-16 · pack `docs/cards/remove-west-wing-annex.md` · requirement R-0026 · one commit (`3ee0f92`).

## What W2 changed

| File | Change |
|---|---|
| `src/shared/WestAnnexPlan.luau` (new, pure, not on the pack's list) | The annex as data: the five stations read from the layout (zone `WestAnnex`), the wall `AnnexWest` (from the layout's wall), the Jam gap fill (the retired gate (-170,-90), 12 wide, door height), the Sky door panel (from the `LoungeSkyWall` opening: x -95, z -90, 16 wide plus a 0.2 overlap, 14 high, 2 thick), two benches and a bin in the east block (x -84..-40, z -90..-64), and `problems(layout)` (props inside the block, off both lanes and off every station footprint). Needed so Lune can test the geometry; `WestAnnexBuild` holds only the Instance code. |
| `src/server/WestAnnexBuild.luau` (new) | `ensure(venue, builders, options)`: adds, each only when missing, `Arcade/WestAnnex/{BasketToss_4..6, SpellVolley_4..5}` (Venue's own `hoopGame` and `airHockeyTable`, greyed like the blockout's stations, tagged `GameStation` by those builders, so StationService gives every seat its Sit prompt), `Bench_1`, `Bench_2` (each a real invisible `Seat` tagged `CouchSeat` with a Sit prompt, like the arcade's benches) and `Bin_1`, then in `Shell`: `Wall_AnnexWest_1`, `JamGapFill`, `SkyDoorPanel` (no plate, no SurfaceGui, no text). Idempotent. The station builders live in `Venue`, which requires this module, so `Venue` passes itself as `builders`. `options.dress = { dress, skin }` (VenueKit's functions) puts the ArcadeKit shells on the stations: W3 passes it, the live ensure does not (Config `DressStations` is false). |
| `src/server/Venue.luau` | One line in the redesign branch of `ensure`, after `BallPitBuild.ensure`: `WestAnnexBuild.ensure(venue, Venue)`. As before, `ensure` returns early on a layout mismatch, so a saved place still at LayoutVersion 2 gets nothing from this hook; W3 calls `WestAnnexBuild.ensure` itself and sets `LayoutVersion` 3. |
| `src/shared/Config.luau` | `Config.Venue.WestLounge = false` (only that line). |
| `src/server/Main.server.luau` | `DanceService.start()` only `if Config.Venue.WestLounge`; requires `Config` for it. |
| `tests/specs/westannex.spec.luau` (new) | 99 checks: plan numbers, the wall, the fill, the panel, props clear of lanes and stations, the builder run on plain Instances (counts, names, idempotence, the fill only where a gap is, the panel not re-added once `SkyDoorOpen` is set, no GUI or light), the `WestLounge` gate, the hook's place in `Venue.ensure`, the rehearsal helpers, `contract.json` and `budgets.json`. |
| `tests/scenarios/westannex.scenario.luau` (new, L2) | 74 checks: the five stations get a Sit prompt per seat and firing it seats the player and starts the match (Basket Toss at once, Bagel Tennis when the second seat fills); an annex Basket Toss lane pays exactly what a Sports Court lane pays (same seed, a scripted run of three made shots found with the real `Sim`, both players paid `floor(score / pointsPerTicket)`; each player's arcade pool holds only their own tickets); no `Workspace.Dancers`. |
| `tests/adapters/contract.json` | Entry "3": the `backHall@-132,-150` extra target carries `expectClosed` (a reason: behind the Sky door's panel until bumper-cars P3). Not dropped (decision 4). |
| `tests/adapters/budgets.json` | `arcade_parts.exclude` gains `Arcade/WestAnnex`; new rows `westannex_parts` (max 220, baseline 48) and `westannex_lights` (max 2, baseline 0), each with a W3 todo; `streamed_showlounge_r160` gets a W3 todo (re-centre on (-84,5,-42) needs the Studio Tris stamps). |
| `tests/adapters/rehearsal.luau` | World phase reads the contract entry of the venue's `LayoutVersion` (2 before W3, 3 after; it was hard-coded "2"); `boot_postcutover` accepts venue layout 2 or 3; `reachability` walks only the targets that are not `expectClosed`; new rows `reachability_closed` (the closed targets must stay unreachable), and on a layout 3 place `west_sealed` (three probes west of x -128 must fail), `old_names` (no plate text reads SHOW LOUNGE, JAM ROOMS or SKY CLIMB) and `sky_panel` (AC14). Pure helpers exported for Lune: `sealedProbes`, `oldNames`, `skyPanel`, `oldNameHits`, `skyPanelProblems`, `splitTargets`. |
| `tests/specs/adapters.spec.luau` | The `arcade_parts` exclusion and the two new rows. |
| `docs/cards/remove-west-wing-annex.md` | Status and Test plan rows for W2 (ticked where a check passes; L3 rows say "row written, runs at W3"). |

`scripts/check.sh` is green (194,685 checks). Nothing was run in Studio.

## Criteria: what W2 covers

| AC | Covered by | Left |
|---|---|---|
| AC4 | `westannex.scenario` (seat, start, Bagel Tennis waits for seat 2); contract count 64 was W1 | L3 prompt firing in the saved venue (W3) |
| AC5 (props) | `westannex` spec: benches and bin off the lanes, stations, and inside the annex | `door-clearance.luau` in Studio (W3) |
| AC9 | `Config.Venue.WestLounge = false`; Main.server gate; scenario: no `Workspace.Dancers` | client side: see decision 1 below |
| AC11 | budget rows and the `arcade_parts` exclusion, checked by `adapters.spec` | numbers measured at W3; `streamed_showlounge_r160` re-centre at W3 |
| AC13 | scenario payout case; pool per player | none |
| AC14 | builder spec (plain panel, no GUI); rehearsal row `sky_panel` | the row runs at W3 |
| AC2 (world), AC3, AC7 | rehearsal rows written (`reachability` with the extra targets, `west_sealed`, `old_names`), helpers unit-tested | they run at W3 |
| AC1 (saved venue), AC15, AC16 | not W2 | W3, W3/Daniel, W4 |

## Choices I made where the pack or the brief left room

1. **Client dance loop (AC9).** `Main.client.luau` has no dance reference; the loop that could run is `Dance.client.luau` (`DanceFloor.start()`), a script of its own, and the brief forbids touching the dance files. With no `Workspace.Dancers` its Heartbeat returns at once (`next(rigs) == nil`), so nothing animates, but the connection exists. I left both client files alone. The one-line gate is `if Config.Venue.WestLounge then` around the `require` in `Dance.client.luau`; W4 deletes the file anyway. If the PO wants the literal "no loop", that one line is the change.
2. **Sky panel and bumper P3.** `ensure` puts `SkyDoorPanel` back whenever it is missing, so P3 must set the attribute `SkyDoorOpen = true` on `Workspace.Venue` when it removes the panel (`WestAnnexPlan.SkyOpenAttribute`), and drop the `sky_panel` row and the `expectClosed` mark on `backHall@-132,-150` in `contract.json` (the row `reachability_closed` then fails by design until it does). Also an opening that already holds a solid piece (a door the rink brought) is not panelled.
3. **Jam fill and a rebuilt venue.** The fill is added only where the lounge's south wall has a gap at (-170,-90) (a collidable shell piece standing at the point means no fill); a venue rebuilt from version 3 has no gap, so it gets none. The Sky panel and the fill test a point at the opening's centre against each collidable `Shell` part's own box.
4. **Open questions of the W1 note.** (1) door label `SPORTS ANNEX` kept; (2) `SkyTower` and `Beacon` boxes untouched; (3) AC7 wording: the doorway machinery names the room on the other side of each face (Food Court side reads SPORTS ANNEX, annex side reads FOOD COURT). That is how the plate is meant to work; `DoorwayPlan` rules unchanged; (4) the Back Hall target is expected-closed (above); (5) `AnnexSpine` ends at z -78.
5. **Budget baselines.** `adapters.spec` needs a baseline inside the cap on every row, and a baseline of 0 would fail every part in Studio, so `westannex_parts` carries 48, the code's count for the grey build (3 hoop lanes x 8, 2 tables x 6, 2 benches x 5, the bin 2), not a Studio number. The kit shells (W3 `dress`) add parts; W3 measures and sets the baseline.
6. **Benches and bin** are part-built (a bench is a plank, two legs and a back; the bin a body and a lid), not ArcadeKit meshes: W2 has no kit and no Studio. Their colours are palette tokens (`ZoneAccents.WestAnnex`, `Surfaces.Station`). W3 may swap them for the kit's `Bench` and `Bin` templates if the look needs it.
7. **Rehearsal on a layout 2 place.** `west_sealed`, `old_names` and `sky_panel` are skipped (with a note) on a place whose venue is still LayoutVersion 2, because they would fail on the old rooms; they run once W3 sets 3.

## For W3 (`scripts/studio/west-annex.luau`, not part of W2)

- Read-only look first; delete the stage, DJ booth, dance floor, couches, Jam instruments, the lounge and Jam lights and the old plates (retext the doorway plates).
- Call `WestAnnexBuild.ensure(workspace.Venue, VenueModule, { dress = { dress = VenueKit.dress, skin = VenueKit.skin } })` (require the server modules from a copy next to each other, as the other Studio scripts do; never require Net on the server). `ensure` adds the stations, props, wall, fill and panel; check the returned counts.
- Set `Workspace.Venue:SetAttribute("LayoutVersion", 3)` last. Until then a Studio session on the saved place (version 2) logs "older" and the hook adds nothing.
- Then the rehearsal (rows above), `door-clearance.luau`, screenshots, the venue backup and fingerprint; re-measure `westannex_*`, `venue_parts`, `streamed_showlounge_r160`, `skyclimb_*`.
- Roofs: the annex has the old lounge's roof over it; the L3 audit checks coverage.

## Not checked

- Anything in Studio: the builder runs in Lune on plain Instances with fake station builders, so the real `hoopGame` / `airHockeyTable` output, the greying, the kit dress, the roof over the annex, the pathfinder's view of the wall and panel, and every part count are unverified until W3.
- `reachability_closed` and the three rehearsal rows are unit-tested through their pure helpers only.

## Commit

`3ee0f92` ("Annex W2: server build, WestLounge off, rehearsal rows (R-0026)"); this note's hash line is the follow-up commit.
