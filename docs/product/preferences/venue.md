# Preferences: venue lane

Daniel's standing preferences for the world: floors, walls, roof, doors, signs, props, cabinets, NPCs, crowds and seats. Read at PO session start; paste the **Brief slice** into venue-lane briefs. Sources: `docs/quality-lessons.md` rows dated 2026-11-01 to 2026-11-04, memory notes `generated-assets-owner-risk`, `accessory-scaling-and-generate-mesh`, `place-owner-and-asset-pipeline`, `docs/venue-aesthetic-map.md`.

## Brief slice

- **Start from the zone** in `docs/venue-aesthetic-map.md` (data in `src/shared/ZoneAesthetics.luau`) before choosing colours, signs, materials or lighting. One consistent palette; the Prize Hall is dim neon like the arcade; no other room gets cream plates. Every visual change is also reviewed with `docs/design-review-lens.md`.
- **Real things get real meshes**, not a stack of primitives (bar, stools, chairs, tables, carpet). Inspect every generated model from front, back, side and 3/4 before accepting; cabinets must look complete. Mesh facing is -Z; send 2 to 3 `generate_mesh` calls at a time.
- **A sign is an object** (own shape, bulbs or tubes), not text on a rectangle; one name on every machine of a bank; a bank is never one cabinet look.
- **Nothing walkable hangs below `Config.Venue.DoorClearance` (8.5 studs).** No two floor, wall or trim pieces share a plane. The roof is continuous: no sky through slabs or wall-to-roof joints, proved by a ray grid and a joint audit on the saved venue.
- **Every prop belongs to its room and has a function**; seats are real Seat parts a tall avatar can sit on; a social space is built with its people and seats together.
- **Crowds and NPC casts** mix presentation (never below 35% of either), skin tones used evenly, builds and hair vary; everything worn is scaled to the head (hat at most 1.15 head widths); all spectators face the stage centre (numerically checked); level of detail never stops a visible thing moving.
- **Every station that has a score has a board.** After any venue rebuild or NPC change run an interaction audit (prompts present, enabled, usable), and a prompt fires: pressing E on an NPC must start the challenge (2026-11-13, R-0021 came back).
- **The venue lives in the place file, not git.** After any session that changed it, export `Workspace.Venue` to `backups/` and check the fingerprint (`scripts/studio/README.md`). Claude cannot save or publish the place; Daniel does.
- **One Studio user at a time** (`docs/agent-coordination.md`, Studio lock). Verification by `studio-rehearsal` and the audit scripts, not by looking at one screenshot.

## Rules Daniel has stated (with dates)

| Date | Rule |
| --- | --- |
| 2026-11-01 | Visuals reach the bar of top Roblox games; cabinets and assets must not look like basic polygons. |
| 2026-11-02 | The arcade is dense and arcadey, in sections, with several cabinet looks per game; triangle cuts must not hurt the feel (measure first). |
| 2026-11-02 | Pick one consistent palette; the cyan clashed on floor and walls. Prize Hall dimmed to match the arcade. |
| 2026-11-02 | Signs look designed per section; a sign on a frame must not cover or hide the frame. |
| 2026-11-02 | Crowds look packed and alive, face the centre, and the two contestants have room. |
| 2026-11-03 | Basic objects are replaced with proper meshes. |
| 2026-11-03 | The mog arena is empty outside tournaments; private battles happen elsewhere and look like idling. |
| 2026-11-04 | Floors, props, doors, roof, crowds, NPCs, scoreboards and prompts: the nine venue rows of 2026-11-04 above. |
| 2026-11-04 | Remove the Show Lounge, Jam Rooms and Sky Climb; a small arcade annex in their place (design pending). |

## Decisions Daniel made

- Generated meshes are owned by Daniel's user while the place belongs to the group; the group's experience loads them (verified 2026-11-02). No grant needed.
- Art comes from Studio `generate_mesh` and hand-built parts; no Tripo credits; no random Creator Store models for prizes.

## Corrections log

| Date | Correction | Change here | Req |
| --- | --- | --- | --- |
| 2026-11-04 | (seeded from memory notes and lessons rows) | whole page | none |
| 2026-11-13 | "when u run up to the mogging NPCs, apparently its still broken, e.g. if i hit e on them nothing happens" (a playtester, relayed) | Brief slice: the interaction audit must fire the prompt (E on a regular starts a challenge), not only check that it exists; lessons row added | R-0021 |
| 2026-11-13 | "area to left of basketball area is pretty open, could fit another game there. There are some game ideas in the backlog, make it a point to add those in soon.", "add bumper cars.", "add an interactive ball pit." | new attractions fill open floor areas; placement is proposed and approved before building | R-0027, R-0044, R-0045 |
