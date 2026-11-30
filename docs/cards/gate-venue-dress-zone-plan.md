# Zone plan: gate-venue-dress (R-0063)

Status: draft for Daniel. No live venue edit happens before Daniel says yes.
Author: `game-designer`, 2026-11-25. Pack: `docs/cards/gate-venue-dress.md`.
Findings: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`, section "Venue views".
Trends: `docs/trends/game-designer.md` was not read for this plan. No trend changed it. Run the trend check before the build card starts.

Daniel's words: "The tables with board games on them are empty".

## How to read this plan

- Shot numbers follow the pack: V5 Board Cafe, V6 Food Court, V7 Party Room, V8 Video Alley. V1 to V4 follow the order of the findings list (Lobby, Prize Hall, Raceway, Arcade). The builder must check this order against the shot list.
- "Live design change: YES" means the item adds or moves something Daniel has not seen. Daniel must say yes first.
- "Live design change: no" means the item completes a design that already exists. Daniel still sees it in this plan.
- Every colour is a `VenuePalette` token. Plates are neon plates only. No cream plates. No Gold.
- All new parts are Anchored, `CanCollide` false, `CanQuery` false and `CanTouch` false. Nothing walkable hangs below 8.5 studs.
- Light budget for the venue: 64 lights, 8 emitters. The builder counts the lights now in the venue before the build and reports the new total.
- Numbers for lights are start values. The builder tunes them in one pass and records the final values.
- Props are original. No real brand names. No copy of a known game.

## Rules and lessons applied

- Venue aesthetic map: each zone below names its sub-aesthetic (`boardCafe`, `diner`, `partyBay`, `videoAlley`).
- Design review lens: questions 1, 2, 12, 13 and 14 (grounded, one hero, says what it does, every object has a reason, populated).
- Quality lessons: dense sectioned arcade, real arcade signs, signs that fit their mesh, visible prizes on wheels (the same idea for board tables: the board is visible).
- Preference slice: real things get real meshes. Each prop has a room and a function.

## Cause to check first (V5)

`Venue.boardTable` already builds a board on each table (`checkersTop`, `mancalaTop`, `fourTop`). The shot still shows empty tables. Likely causes:

1. The new table skin (`FurnitureDress`, stage 4) hides or covers the old board parts.
2. The board is too small or too flat to read from the camera.
3. The capture shows a table that no player has sat at, and the board parts have no pieces.

The builder must find the cause in one Studio look before the build. The fix below works for all three causes.

## V5 Board Cafe (sub-aesthetic `boardCafe`, grade `warm`)

**Problem seen:** the 9 game tables are empty. A player cannot see which game each table has. The sign icon is a grey checker placeholder. A giant die is cut at the left edge.

**Layout (from `VenueLayout`):** 3 rugs of 3 tables around a lamp. Rug Checkers at (-208, 98). Rug Mancala at (-162, 98). Rug Four in a Row at (-185, 55). Each table is 6 x 5 studs, top at y 2.6.

**Fix: board and pieces on each table** (Live design change: no, it finishes what the code already intends)

| Game | Board (visible from 30 studs) | Pieces at rest |
|---|---|---|
| Checkers | 8 x 8 board, 4.8 studs square, frame 0.3 wide in Rosewood, dark squares Plum, light squares Blush | 12 discs each side on the start squares. Disc 0.5 wide, 0.15 high. Side A Coral, side B Ink with a Peach rim |
| Mancala | Board 4.6 x 1.8 with 12 pits, plus a store at each end | 4 beads in each pit (48 beads). Bead 0.22 wide. Colours Coral, Sun, Lilac, Lime in rotation |
| Four in a Row | Upright frame 4.2 x 3.6 with a 7 x 6 hole grid, standing on the table | 8 discs in the lower holes in 2 colours (Coral and Sun). A tray at the table edge holds 6 spare discs |

- The pieces are an idle display. They hide when a match starts at the table and show again when it ends. The match screen and `BoardService` keep their own state. The builder must check that no match piece overlaps a display piece.
- Part budget: at most 60 parts for each table. Use `Neon` material on nothing here. Use `SmoothPlastic` for pieces and `Wood` for frames.

**One prop that shows the player what to do** (Live design change: YES)
A table tent, 1.2 studs wide, stands on the table edge facing the chair. It shows a pictogram built from parts (a disc pair for Checkers, a row of pits for Mancala, a 4-dot line for Four in a Row) and 2 seat dots (2 players). It has no extra words. The existing game name board stays.

**Zone hero:** the lamp at the centre of each rug with 3 tables facing it. The dice sculpture is the landmark.

**Light changes** (Live design change: YES)

| Light | Position | Colour | Brightness | Range |
|---|---|---|---|---|
| Pendant PointLight, 3 (one per rug lamp) | at the lamp, y 14 | (255, 196, 120) | 1.2 | 18 |
| Table SpotLight, 9 | 7 studs above each table, facing down | (255, 214, 150) | 0.8 | 10 |

The room stays one warm temperature. No magenta or cyan.

**Sign icon and die** (Live design change: no, a defect fix)
- Replace the grey checker placeholder with a real icon built on the sign plate: a die with a Coral pip face over a Sun disc. It fills the sign area (inset at most 6%).
- Move the giant die in by at least 6 studs from the left edge of the V5 view, or the camera card moves back. The whole die must show in the capture.

**Files the builder will touch:** `src/server/Venue.luau` (only if the cause is the old board parts), `src/server/FurnitureDress.luau`, `src/shared/FurniturePlan.luau` (board and tent data), new `src/shared/ZonePropPlan.luau` (pure data), new `src/server/ZonePropDress.luau`, `src/shared/SignStyle.luau` (cafe icon), a spec in `tests/specs/`.

## V6 Food Court (sub-aesthetic `diner`, grade `warm`)

**Problem seen:** bare grey concrete walls. No food stalls in view. (The "SPORTS ANNEX" door is correct. No change.)

**Layout:** polygon x -130 to -40, z 6 to 130. The counter, 6 stools, 4 table sets and 2 booths exist.

**Fix: walls** (Live design change: YES)
- Lower band, 0 to 5 studs: Pearl tile with a CoralDeep stripe 0.6 high at y 5. Upper wall: Lilac. The grey concrete is no longer visible from inside.
- Trim must not share a plane with the wall. Offset each layer by 0.05 studs.

**Fix: 3 food stalls** (Live design change: YES)
Three stall fronts on the north wall at x -110, -85 and -60 (z 128). Each is 14 wide and 10 high. Each has:
- a striped awning (Coral and Pearl) at y 8 to 9.5,
- a counter shelf with a wide front (a serving shelf, not a second counter station),
- a menu board with 3 pictograms (cone, cup, fries) built from parts, with no text.

The stalls are set dressing. They have no prompt. The snack counter stays the only place to buy a snack. The builder must keep 8.5 studs clear at every door and keep a 6-stud walkway in front of each stall.

**One prop that shows the player what to do:** the menu board above the counter shows the snack pictograms, so a player sees "snacks are here" before reading anything.

**Zone hero:** the curved counter with the soft-serve cone.

**Light changes** (Live design change: YES)

| Light | Position | Colour | Brightness | Range |
|---|---|---|---|---|
| PointLight, 4 | along the north wall at x -115, -90, -65 and -40 (y 12) | (255, 214, 150) | 1.0 | 18 |
| Neon strip under each awning | y 7.6, 0.2 wide | Coral | n/a | n/a |

**Files:** new `src/server/ZonePropDress.luau` (wall bands, stalls), new `src/shared/ZonePropPlan.luau`, `src/shared/ZoneAesthetics.luau` (only if a new prop family is added to the `diner` row), `docs/venue-aesthetic-map.md` (same change), a spec.

## V7 Party Room (sub-aesthetic `partyBay`, grade `orange`)

**Problem seen:** a dark, nearly empty room with 1 cabinet. A neon shape is cut at the top.

**Layout:** polygon x 156 to 232, z -176 to -124, ceiling 20. 3 Brick Buddies stations on an arc at (194, -144), r 26. 3 Shuffle Slide slots are held (reserved, not built) on the west wall.

**Fix: confirm the 3 Brick Buddies cabinets stand and show** (Live design change: no)
The shot shows 1. The builder checks that all 3 exist. If the camera hides 2, the camera card fixes the view.

**Fix: party props** (Live design change: YES)

| Prop | Count | Place | Function |
|---|---|---|---|
| Balloon cluster (3 balloons, Magenta, Orange, Sun, Lime) | 6 | the 4 corners and either side of the arch | marks the room as a party |
| Bunting string, 2 lines | 2 | across the room at y 15 | fills the upper view |
| Round party table with 4 chairs | 2 | x 175 and x 215, z -164 | real seats for friends |
| Floor ring, Orange neon, 0.3 wide | 3 | in front of each cabinet stool | shows where to sit |

Do not add a door. Do not write "reserve" or "private" anywhere.

**One prop that shows the player what to do:** the Orange floor ring in front of each cabinet. A player steps in the ring and sees the prompt.

**Zone hero:** the Brick Buddies arc under a balloon arch.

**Light changes** (Live design change: YES)

| Light | Position | Colour | Brightness | Range |
|---|---|---|---|---|
| PointLight, 4 | the 4 quarters of the room, y 15 | (255, 160, 60) | 1.4 | 22 |
| PointLight, 2 | above the cabinet arc, y 14 | (255, 214, 102) | 1.0 | 18 |

Only Orange and Sun lights. Lime appears only on the balls of the ball pit (a separate card).

**Neon shape cut at the top:** lower or scale the shape so its top is at least 1 stud under the ceiling (y 19 or lower). The whole shape must show in the V7 capture.

**Files:** new `src/server/ZonePropDress.luau`, new `src/shared/ZonePropPlan.luau`, `src/shared/ZoneAesthetics.luau` (prop family text), a spec.

## V8 Video Alley (sub-aesthetic `videoAlley`, grade `blackLight`)

**Problem seen:** a dark corridor with bare walls. The cabinets stand together at the far end.

**Layout:** polygon x 192 to 232, z -112 to 30. 3 Run and Escape stations on an arc at (197, -58). 2 banks are held (Mole Mallet at z -90, Target Gallery at z -40) and are not built.

**Fix: light and props** (Live design change: YES)

| Prop | Count | Place | Function |
|---|---|---|---|
| Glow tape strip on the walls, Purple, 0.3 wide | every 20 studs on both walls | y 6 | shows where the walls are |
| Floor chevrons, Lime neon, 4 wide, raised 0.05 | one every 12 studs from the door to the cabinets | centre line | leads to the cabinets |
| Black-light wall panels with Magenta and Lime shapes | 6 | alternate walls, y 9 to 13 | fills the empty walls |
| Haptic-style frame at the light-lock | 1 | at the door | keeps the light-lock look |

**One prop that shows the player what to do:** the floor chevrons lead to the cabinet bank and end at a Lime ring at each stool.

**Zone hero:** the Run and Escape arc under violet light.

**Light changes** (Live design change: YES)

| Light | Position | Colour | Brightness | Range |
|---|---|---|---|---|
| PointLight, 6 | x 212, z -100, -76, -52, -28, -4 and 20 (y 11) | (150, 60, 255) | 1.6 | 24 |
| Lime accent PointLight, 3 | at the 3 stools | (150, 255, 90) | 0.8 | 8 |

Rule for "not dark": every point on the camera path is within 24 studs of a light. No warm or white light in this room.

**Cabinets fill the near and middle view.** Two options. This is an open question for Daniel:
- Option A (default): keep the 3 stations where they are. The chevrons, panels and tape fill the near and middle view.
- Option B: build the 2 held games (Mole Mallet, Target Gallery) in this alley. This is a new card with its own design. It fixes the empty middle for good.

**Files:** new `src/server/ZonePropDress.luau`, new `src/shared/ZonePropPlan.luau`, a spec.

## V1 to V4: no dress change in this card

| Shot | Problem seen | Plan |
|---|---|---|
| V1 Lobby | the first view is the outside of the Prize Hall over a large empty floor | Camera card `gate-g2-shot-states`: aim at the compass inlay and the tunnel mouth. Optional (Live design change: YES): 4 planter pairs on the empty floor. Not in the R-0063 criteria |
| V2 Prize Hall | the camera faces a wall with 2 benches. No wheel, no prizes | Camera card: aim at the wheel and the counter. The builder checks that the shelves hold prizes in the capture. If not, a new card opens |
| V3 Raceway | the camera sits inside a cabinet | Camera card |
| V4 Arcade | the NPCs have the same build and hair | Trello card 121 |

## Order of work

1. Check the cause for V5 (one Studio look). Show Daniel the capture.
2. Build the V5 board pieces, tents, icon and lights. Capture V5.
3. Build V6, V7 and V8 in this order. Capture each.
4. Run `studio-rehearsal` and the audits. Export the backup.

Each zone is its own commit if the part count or the review is large.

## Metrics

- Count of game tables with a board and pieces against 9 tables (target 9 of 9).
- Count of lights within 24 studs of the camera path in V7 and V8 (target 1 or more at each point).
- Venue light total (target 64 or fewer) and emitter total (target 8 or fewer).
- Time for a new player to find a game table in the Board Cafe. If it is long, add a floor path.

## Ethics

This plan touches no rewards, money or social pressure. No countdown, no paid item, no prompt change.

## Decisions (2026-11-25)

Daniel answered in chat on 2026-11-25. The PO decided the routine items.

1. Board Cafe (V5): Daniel approved the full plan (pieces, table tents, pendants and table spots).
2. Food Court (V6) and Party Room (V7): Daniel approved both zone plans.
3. Video Alley (V8): Daniel chose Option A (props and light only). No new games card.
4. Lobby (V1): the PO chose a new camera only. The builder adds no planters.
5. Shot order in `tests/golden-shots.json`: V1 `venue-lobby`, V2 `venue-arcade`, V3 `venue-raceway`, V4 `venue-prizehall`, V5 `venue-boardcafe`, V6 `venue-foodcourt`, V7 `venue-partyroom`, V8 `venue-videoalley`.

## Checks not run

- Studio was not opened. All coordinates come from `VenueLayout.luau` and `Venue.luau`. The builder must check each position against the live venue.

## Build notes (2026-11-29, PO answers)
- The builder put the 3 food stalls on the south walls (x -118, x -74 and the diagonal wall), not on the north wall. The north wall is a doorway 40 studs wide. The doorway stays clear.
- The live venue has 7 Brick Buddies stations and 13 Run and Escape stations, not 3 and 3. The builder dressed around them and moved none.

