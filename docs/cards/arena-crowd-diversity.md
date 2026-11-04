# Card pack: Arena crowd diversity (men and women, many skin tones, builds, hair and outfits)
Slug: arena-crowd-diversity · Trends brief: current · Date: 2026-11-03
Lane: Standard (venue/art; no UI, no economy, no save data) · Risk: low
Owner: npc-life · Agents run: none of the design agents (scope is fixed by Daniel's request; the only open questions are art decisions, put to Daniel in chat). `code-reviewer` after the build.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (a: generate new fans, in chat 2026-11-03; b to d: recommendations stand unless he says otherwise) | [x] |
| Built (art batch, then code) | [ ] |
| Code review | [ ] |
| Studio check (crowd preview shots, rehearsal `arena_crowd` rows) | [ ] |
| Commit | [ ] |

## The problem
Every fan in the Aura Arena bowl is the same two meshes (`CrowdFanA`, `CrowdFanB`, a male hoodie figure each), tinted one of 8 colours. `CrowdPlan` picks `variant` (1 of 2) and `tint` (1 of 8) from a sine hash. The tint multiplies the whole texture (skin, hair and clothes), so it cannot give a skin tone: a tinted face just goes magenta. Variety of people therefore has to come from the **meshes**, not from the code.

## Design
- **New fan templates** (ArcadeKit meshes, generated in Studio with `generate_mesh`, group `Fans`): each is one MeshPart, 450 to 700 triangles (the fan family is the largest single family and the streamed caps are tight: `docs/mesh-replacement-plan.md`). Skin, hair and clothes are baked into the texture, so each template is one person type. Matrix of 9 to 10 templates:
  - presentation: women and men, in roughly equal numbers (target 50/50, spec floor 35% each);
  - skin tone: light, medium, deep (spec floor 20% each of the crowd);
  - build: slim, average, broad (scale bands `scale` 0.92 to 1.08 stay, plus a width band for broad/slim);
  - hair: long, ponytail or bun, short, curls, a cap/beanie; outfits: hoodie, jacket, tee, dress-and-jacket, scarf; all arms-up cheering pose like the current fans.
  - Kid-appropriate: ordinary party-going clothes, nothing revealing, no logos or real brands, palette colours only on the clothing (`VenuePalette` tokens in the prompt).
- **Tint** drops from 70% saturation to a light accent: the tint is only applied to the templates flagged `tintable` (clothing-only textures); skin/hair-baked templates keep a faint 12% warm/cool wash so the crowd still takes the room's light, never a colour that changes a skin tone. `FAN_TINTS` stay palette tokens (no cyan).
- **Pure plan** (`CrowdPlan`): `variant` is picked from a seeded list weighted by `cfg.Mix` (presentation x skin x build) with a no-two-neighbours-the-same rule along each row (same idea as `NpcLooks`), seed `cfg.Seed`; same inputs give the same crowd. Facing, positions, budget (160 MeshParts), `CrowdMotion` phases and spot clearances are unchanged (facing 3 degree spec stays).
- **ArenaDress** stamps by `m.variant` as now; missing templates fall back to the first available, so a half-finished art batch never breaks the arena.

## Acceptance criteria
1. The crowd contains both presentations (each at least 35%) and three skin groups (each at least 20%), in every sector (west, east, south, balcony) and not in blocks: no row has the same variant three times in a row.
2. Same seed gives the same crowd (a spec compares two builds); a different seed differs.
3. Part count stays at or under `Config.ArenaCrowd.Budget` (160); each new template is at most 700 triangles (`mesh-audit`); `streamed_*` triangle rows do not rise above their caps.
4. Fans still face the stage centre within 3 degrees; positions, balcony clearances and the cheer animation are unchanged (existing `crowd.spec` and `arenadress.spec` stay green).
5. Skin tones are not recoloured by the tint (spec: tint applies only to `tintable` templates; the wash on others is below 15%).
6. The arena's aura battle read and the Mog cutscene cameras still see an identical bowl (a before/after screenshot at the balcony camera and one at 15 studs).
7. Missing template falls back without an error (spec with a lookup that returns nil for half the names).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 mix floors, no triple runs | L1 | `lune run tests/run crowd` (new cases on the real arena layout) | check output | todo |
| AC2 seeded | L1 | `crowd.spec` | check output | todo |
| AC3 budget, triangles | L1 + L3 | `arenadress.spec`; `scripts/studio/mesh-audit.luau`; rehearsal `budgets` rows | `reports/<date>-arena-crowd-diversity/` | todo |
| AC4 facing and layout | L1 | existing `crowd.spec`, `arenadress.spec` | check output | todo |
| AC5 tint rule | L1 | `arenadress.spec` (templates flagged `tintable`) | check output | todo |
| AC6 before/after shots | L4 | `scripts/studio/crowd-preview.luau` | `docs/reviews/arena-crowd-diversity/*.jpg` | todo |
| AC7 fallback | L1 | `arenadress.spec` | check output | todo |

## Decisions for Daniel
a. **Art route.** (1) Generate 9 to 10 new fan meshes with Studio `generate_mesh`, about 25 rolls, one Studio stretch per 3 templates [recommended: the only way to get real women, hair and skin]; (2) only recolour the two existing figures (cannot give women or skin tones, rejected).
b. **Old fans.** Keep `CrowdFanA/B` as two of the templates (still male, light skin) or retire them [recommended: keep B (V arms, peace hands) as a "light, average man", retire A (small hair spike flaw)].
c. **Mix.** Roughly even women and men, three skin groups (light, medium, deep) each about a third [recommended].
d. **Triangle ceiling.** 700 per fan at most; if a roll comes out as a lump we accept up to 900 for the hero sector only (the south tiers facing the stage)? [recommended: hold 700, re-roll instead].

## Dependencies and conflicts
- `Config.ArenaCrowd` in `Config.luau` (aura-arena and VR8 have touched it): the new keys (`Seed`, `Mix`, `TintableTemplates`) are added in one block at the end of the table. I claim `CrowdPlan`, `ArenaDress`, `crowd.spec`, `arenadress.spec`, `Config.luau` only when building, after the art batch exists.
- The arena crowd is not the aisle walkers: `RegularService`/`AisleWalkPlan` are untouched.
- Needs: Studio (lock) for generating and placing meshes; the mesh ids go into ArcadeKit like the earlier batches (generated-asset owner risk: already verified as loading in the group's place).
