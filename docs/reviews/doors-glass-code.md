## Code review: doors-glass (review)
Lane: not stated (no card pack; diff reviewed alone) · Risk: normal (no DataService, ShopService, ProcessReceipt, ProfileSchema or remote touched; the security skills were not loaded) · Trends brief: current (review by 2026-12-31). No trend changed what I checked: no pets, emitters, perks or duels are involved. The new SurfaceGuis do not log analytics.
Quality lessons applied: the zone sub-aesthetic lookup (the signs use `ZoneAesthetics.accentFor`, and rule 9 is added to the map) and "visuals must reach the top-Roblox bar" (Studio check listed below).

**Verdict** - ready (no Blocker, no Major), with 4 Minors. One decision stays with Daniel: SurfaceGuis 90 -> 114. A Studio pass is still needed for the visuals.

**Checks** - `scripts/check.sh --summary`: 102,922 checks, 20 failed, all in other sessions' specs (auralayout, doorlayout, agents, ui-designer, ui-reviewer). `lune run tests/run` on doorway (575 checks), adapters (593) and zoneaesthetics (507): all pass.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | scripts/studio/doors-glass.luau:110 | The saved venue is dressed with `off = 0`, a hard-coded value. The venue folder carries an `OffsetX` attribute (VenueV2:884, reset to 0 at the cutover, :1038). | Run on a venue that is still staged (OffsetX = 3000-ish): frames and signs land in the old coordinates, 3000 studs from the doorways. Correct today only because the cutover is done. | Use `venue:GetAttribute("OffsetX") or 0`, as vr9-cutover.luau:117 does. |
| Minor | src/server/GlassDress.luau:21 and src/server/VenueV2.luau:570-573 | Ramp glass carries the `Glass` attribute only in a fresh build. The saved venue finds panes by name patterns, and none of them match ramp names. | Rebuild and saved venue differ: ramp panes get a trim and tint after a rebuild but not after `doors-glass.luau`. The spec only compares a fresh build against a re-dress of that same build, so it can't see this. | Add the ramp glass names to `Patterns`, or have the Studio script stamp `Glass` on panes first. Tell Daniel the saved venue may lack the ramp trim. |
| Minor | tests/specs/doorway.spec.luau:114-118 | The header head-room check is relative (`>= doorTop - 5`). The "9 studs of head room" in its message is never asserted, because no test reads the door tops. | A header gate with a low door top (the VideoLock and VideoSouth `top` defaults) could leave under 9 studs under a 4-stud beam. This is not a bug I can show; the number isn't checked. | Assert `doorTop - (h.y + ... ) >= 9` against the actual opening top, or fix the message. |
| Minor | src/shared/VenuePalette.luau:166 | `Surfaces.Glass = "Violet"` is no longer used by VenueV2 (the `GLASS` local is removed). The glass tint now lives in `Config.Venue.Glass.Tint = "LilacDeep"`. | Two sources for glass colour. A later edit to the palette surface changes nothing. | Point `Config.Venue.Glass.Tint` at the surface token, or remove the dead token. |

**What I verified**
- **Geometry and facing:** the sign uses `CFrame.lookAt(pos, pos + (dx, dz))`, so the front face looks into the room it stands in. The spec checks that the zone ahead is `standsIn` and the zone behind is `beyond` for every sign. The header beam, face offset and sign y agree (DoorwayPlan.luau:188-205). Posts, lintel and threshold use the gate's yaw, with local Z along the wall.
- **Idempotent re-run:** both dressers destroy their own folder first. `GlassDress` re-tints the panes from `size.Y` each time, ignores the trim folder, and the spec asserts `again2.parts == counts.parts`. The Doorways folder count stays at 1.
- **Budgets:** the venue parts baseline 4,685 of 5,000 and lights 55 (no light added; spec asserts 0) match the budgets.json note. `venue_guis` 114 is in both budgets.json and the adapters spec. `DoorwayPlan.Budget` (90 parts, 24 guis) and `GlassDress.Budget` (150; 89 used) are asserted. Signs are capped at `MaxDistance` 140.
- **Conventions:** all files start `--!nonstrict` and use tabs. The colours are palette tokens (Ink, Pearl, Steel, Cyan, plus the zone accents). Both flags default to false (spec lines 24-25). The decor has no collision, query or touch, and a spec asserts it. There is no gameplay logic and no remote.
- **Studio script vs generator:** it clones the same modules into a temp folder and calls the same `GlassDress.dress` and `DoorwayDress.dress`. The ctx shape matches. It has modes apply, check and remove. It calls pcall and cleans up the temp folder.

**Acceptance criteria** - no pack exists. Judged against your goal:
| Criterion | Status | Where |
| --- | --- | --- |
| Doorways have a neon frame and a sign naming the room beyond | met in code; needs Studio to see it in the dark | DoorwayPlan.luau:49-67, DoorwayDress.luau; spec 38-93 |
| Glass reads as glass (frosted tint, lit edge, band, mullions) | met in code; needs Studio | GlassDress.luau:87-125; Config.Venue.Glass |
| Parts and lights budgets respected | met (4,685 of 5,000; lights 55 of 64) | budgets.json, spec 121-123, 201 |
| SurfaceGuis 114 | needs Daniel's decision (90 -> 114 is a plan change) | budgets.json, adapters.spec:171 |

**Missing or untestable criteria** - nobody has measured that a plate is readable on a phone at the real mount height in the dark. The spec only computes pixel size at 30 studs. Glass-material cost on a mid phone (about 40 large panes with reflections) is not measured, so run a mobile frame check. No criterion covers walking into a pane now being visible versus still collidable: the spec asserts at least 30 panes collide, but not that every pane that was solid still is.

**Risk checks** - not applicable (Risk normal).

**Missing tests** - none that block. I'd add a test that a saved-venue style apply (by name patterns only, without the `Glass` attribute) finds the same panes as a fresh build.

**Test plan** - no pack, so no plan. The L0 (`check.sh`) and L1/L2 (`doorway.spec`, `adapters.spec`) rows exist and pass. L3 (a Studio rehearsal of the saved venue: the checks in doors-glass.luau "check" mode, plus a screenshot per doorway and pane) is left to the Studio agents.

**Design review lens** - the signs follow a neon-everywhere map and the identity colour of the room beyond (rule 9 is added). At night the plates need a Studio screenshot before approval.
