# Venue visual guide: doors, glass, floors and props

Extends `docs/venue-aesthetic-map.md` (which zone looks like what; data in `src/shared/ZoneAesthetics.luau`). The map says **what colour and mood a zone has**; this page says **how the four things Daniel keeps tripping over are built everywhere**: doorways, glass, floor pads and props. Each gets one deliberate treatment and a list of anti-patterns, so two builders asked for the same thing make the same thing.

Why (Daniel, 2026-11-03, reviewing the published redesign): glass panes and doorways were hard to tell apart, floor pads showed overlapping rectangles, the arcade had huge empty clumps of floor, and many props were basic shapes. This page **records the decisions of the sessions that fixed them** (`doors-glass`, `arcade-floor`; their code and reviews are named below) so the guide never contradicts the build. When a number here and the code differ, the code and its spec win; fix this page.

Read with `docs/venue-palette.md` (colours), `docs/design-review-lens.md`, `docs/arcade-redesign.md` (budgets, sections 2 and 5), `docs/ui/arcade-game-style.md` (the same look on the game screens) and `docs/quality-lessons.md`.

## 1. Doorways: open, framed, signed

**Treatment.** A doorway is an **opening you can walk through, outlined in light and named**. Never glass, never a bare hole in a wall.

| Part | Rule | Source |
| --- | --- | --- |
| Frame | a lit neon tube (Neon material, `FrameTube` 0.4 thick): two posts, a lintel and a threshold line on the floor, in the **identity colour of the room it opens into** | `DoorwayPlan.FrameTube`, `venue-aesthetic-map.md` section 5 rule 1 |
| Sign | a navy sign plate (bezel and lettering in the destination's identity colour) on each face above the opening, naming the room beyond: upper case, 12 characters or fewer, original names only | `DoorwayPlan.Names`, `server/SignPlate` |
| Header | where the wall stops at the door's top (Video Alley, the Party Room's glass) a navy header hangs in the opening and carries the plates | `DoorwayDress` |
| Gates that already have a frame | keep it and only gain the signs | `DoorwayPlan` |
| Collision and cost | decor only: no collision, no lights, no queries | `DoorwayDress` |
| Floor strip and step | as `venue-aesthetic-map.md` section 5 (6-stud strip, a physical step) | the map |

Status: built by `src/server/DoorwayDress.luau` from `src/shared/DoorwayPlan.luau`, applied to the saved venue by `scripts/studio/doors-glass.luau`; switch `Config.Venue.DressDoorways`.

**Anti-patterns:** a doorway with no sign; a sign that names the room you are standing in; a frame in the colour of the room behind you; a frame so dark it vanishes (the venue is dark: the tube must glow); a door-sized glass pane; text or an icon baked into a mesh; "private" or "reserve" wording (Party Room rule); a cream plate.

## 2. Glass: tinted, edged, banded

**Treatment.** Glass is **visibly there**: a frosted tint, a lit edge and, on tall panes, a band and mullions. It is the opposite of a doorway (open, framed, signed).

| Part | Rule | Value (`Config.Venue.Glass`) |
| --- | --- | --- |
| Pane | Glass material, tint token `LilacDeep`, half see-through | `Transparency` 0.5 (rails 0.55) |
| Lit edge | a thin cyan tube along the top of every pane (the one place the Cyan glow token may line a surface) | `EdgeThickness` 0.25 |
| Frosted band | tall panes (6 studs or more) get a band at chest height, like a shopfront safety sticker | `BandAt` 2.9 above the pane's bottom, `BandHeight` 1.1, `BandTransparency` 0.2 |
| Mullions | chrome uprights at both ends and at most every 8 studs | `MullionWidth` 0.5, `MullionSpacing` 8 |
| Cost | decor only: no collision, no lights | `GlassDress` |

Status: `src/server/GlassDress.luau`; saved venue by `scripts/studio/doors-glass.luau`; switch `Config.Venue.DressGlass`. Trim lives in `Venue/GlassTrim`.

**Anti-patterns:** an unlabelled, fully clear pane (over 0.6 transparency, no edge, no band) that players walk into; glass in a bright cyan or white fill; a glass wall with no kick plate or edge; glass next to a doorway without the doorway's frame and sign, so the two read the same; baked reflections.

**Checks:** the glass-audit and screenshot test is "a player at 30 studs can point at the doorway and the pane and say which is which". Counts come from `doors-glass.luau` mode `check` (trim, plates, parts 5,000, lights 64, guis 114 budgets).

## 3. Floor pads and rugs: one treatment per spot

**Treatment.** One spot on the floor gets **one** floor treatment: either a station's own base, or a single round rug under a pocket of props, or a lit strip. Never a plate with another plate or an inset on it, never two rectangles that nearly line up.

| Thing | Rule | Source |
| --- | --- | --- |
| Reserved station slots (lanes, mallet, gallery, racers) | no plate and no neon inset: an **invisible marker** with the same name, size and attributes (the contract and the future station read it) | `VenueV2.buildSlots`, `arcade-floor-plan.md` |
| Pocket (a lounge, snack stop, ball wall, party hub) | a small group of kit meshes round **one round rug**: a 0.1 thick cylinder in a dark tint of the room's palette, no plate under it | `ArcadeFloorPlan` (rug at `RugY` 0.15) |
| Loop LED dashes | 4 long every 8 studs | `ArcadeDress` |
| Gold chevrons | the two bars of a chevron differ by 0.04 in height | `ArcadeDress` |
| Heights | flat floor parts that overlap are at least 0.03 apart (no z-fight) | `LobbyPlan` |
| Aisle strips | the same colour and material may overlap at a junction (invisible: listed as "seamless") | `floor-overlap-audit.luau` |
| Deliberate tile grids | a named allow-list entry (the Show Lounge dance floor) | `floor-overlap-audit.luau` |

**Filling the floor.** No room keeps empty clumps. Rule of thumb in code: at most one pocket per 450 square studs of a room (`arcadefloor.spec`), the biggest empty room (the Sports Court) gets the most; a pocket sits off aisles, stations (with their front clearance), columns and reserved slots. Empty on purpose: the walkway cells of the loop and aisles, and reserved-slot footprints. Result of the pass: empty share 18% to 9% (`docs/reviews/arcade-floor-plan.md`).

**Anti-patterns:** **stacked rectangles** (a plate with a lit inset on it); coplanar parts of different colours (z-fight); a stray flat rectangle of 40 square studs or more with nothing next to it; a rug under a rug; a rug with sharp corners in a round-themed room; an empty 12-stud radius in a room; a pocket that blocks an aisle or a station's front.

**Checks:** `scripts/studio/floor-overlap-audit.luau` (target: 0 coplanar, 0 stacked, 0 orphans) and `scripts/studio/arcade-empty-audit.luau` (empty share per room); specs `arcadefloor.spec`, `arcadedress.spec`, `prizehall.spec`, `venuev2.spec`. Add the overlap audit to the `studio-rehearsal` run (workstream B).

## 4. Props: meshes with a job

**Treatment.** A prop is a **kit mesh with one albedo and a rounded, chunky silhouette**, standing in a pocket or a threshold, in its zone's prop family (`venue-aesthetic-map.md` section 3, "Prop family"). A box with a colour is a placeholder, not a prop.

| Rule | Detail |
| --- | --- |
| Source | `ServerStorage.ArcadeKit` templates first (the lobby, west wing and arcade pockets reuse them); a new mesh goes through `roblox-asset-pipeline` and the 3D modeler agent, flat hand-painted with one albedo, no text, logos or baked glow |
| Family | the zone's row in the map: arcade benches, bins, cabinets in banks; Sports Court hoops and racks; Party Room balloons and poufs; no prop on its zone's "must not" list |
| Silhouette | readable at 30 studs from the loop; a recognisable object (a couch, a pouf, a bar stool), not a slab |
| Count | within the Arcade's part and triangle budgets (`arcade_parts` 1,900, pockets add at most `PartCap` parts and `TriCap` triangles); no new lights (the dressing has eight) |
| Placement | off aisles and stations, facing the thing people look at (`face` point in the pocket recipe) |
| Replacement | the open list of basic shapes to replace is the mesh-replacement plan (`docs/mesh-replacement-plan.md`): bar counter, stools, chairs, tables, carpet |

**Anti-patterns:** a primitive standing in for a named object (a cylinder for a stool, a box for a table); a prop with the wrong colour family for its zone (a cream couch in the Video Alley); props in a straight line against a wall with nothing between (the "empty clump" again); detail that costs triangles nobody sees.

## 5. Review checklist (for `ui-reviewer`, `playtester`, art builders)

Fail the change if any of these is wrong in the zone you touched; each takes one overhead shot and one player-height shot (the contact sheet).

| # | Check | How |
| --- | --- | --- |
| V1 | Every doorway has a frame in the destination colour and a sign naming the room beyond | screenshot each doorway; `DoorwayPlan` spec |
| V2 | Every pane has a lit edge and a frosted tint; tall panes have a band and mullions; no pane is clear | screenshot; `doors-glass.luau` check |
| V3 | At 30 studs the doorway and the pane cannot be confused | player-height shot |
| V4 | No stacked rectangle and no coplanar pair on a floor | `floor-overlap-audit.luau`: 0 and 0 |
| V5 | No empty clump (a 12-stud radius with no prop) except the declared ones | `arcade-empty-audit.luau` |
| V6 | Each rug is a single round pad; each reserved slot is an invisible marker | screenshot; `arcadefloor.spec` |
| V7 | Props are kit meshes from the zone's family, none a bare primitive | scan of the zone; `venue-aesthetic-map.md` section 7 checks 6 and 9 |
| V8 | Colours are palette tokens only; Gold only on tickets; Cyan a thin glow | `venuepalette.spec` |

## 6. Open items

- The glass-audit script (transparency floor, edge and tint present, doorways distinguishable) is a workstream B item owned by the `doors-glass` session; register it here when it lands.
- `Config.Venue.DressDoorways` and `DressGlass` are off in `Config` (the saved venue gets the parts from `doors-glass.luau`); the rebuild path should flip them on once the saved venue and the code agree.
- Daniel is supplying the remaining reference stills (mini-games, doorway neon signs, glass; the first cabinet still is in); `docs/ui/references/README.md` lists them as pending.
