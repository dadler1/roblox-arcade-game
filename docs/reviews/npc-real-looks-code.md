## Code review: npc-real-looks, R-0072 (review)
Lane: venue · Risk: normal (card says medium; no save data, no remotes) · Trends brief: current (review by 2026-12-31). No trend changed the checks (pets and perks do not apply; NPC hair is server-built, no client trust).
Quality lessons applied: crowd mix (35% each way, even tones, named in the spec), NPC hats scaled to the head (hair at most 1.15 head widths), interaction not touched.

**Verdict:** ready (no Blocker, no Major). Four Minor items.

**Checks:** `scripts/check.sh --summary`: 233392 checks, 0 failed, 206 spec files, all passed.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | src/server/RegularService.luau:~415-480 (`buildModel`) | The fallback finds a failing slot only when `CreateHumanoidModelFromDescription` throws. A hair or clothing id that builds but whose texture later fails to load (a content error, as with Brown Hair 62234425) is not caught. | A Roblox-side change breaks a texture: the NPC shows a grey item and the console logs a content error. AC 5 (no console error) is then not met for that case. | Keep the Studio check script in the release smoke; optionally check `ContentProvider` status for each id. |
| Minor | src/shared/NpcWardrobe.luau:8,76-77 | AC 1 asks for at least 10 pants and faces that are on sale. Only 9 pants exist (one off sale) and all 8 faces are off sale. Known, already reported. | None at run time. | Log the deviation as a Backlog card; ask the PO to accept. |
| Minor | src/shared/NpcWardrobe.luau:46-49 | Faces "Stitchface", "Sinister" and "Err..." look odd or creepy next to a kids' venue. | A child sees a stitched or sinister NPC face. | Optional: swap for friendlier faces. Needs the PO's taste call. |
| Minor | src/shared/HairFit.luau (no spec); src/server/RegularService.luau buildModel fallback (no L2 test) | The instance logic of `HairFit` and the multi-slot fallback have no Lune test. The Studio script covers hair, not the failing-id build path. | A refactor breaks the fallback and nobody notices until a bad id appears. | Add a Studio row that injects one bad id and counts console warnings (at most 1 per id). |

**Checked and found fine:**
- Server authority: no remote added; the cast is dealt by a seeded FNV/xorshift in `NpcLooks`, so it is the same on every server start.
- Server yields: `resolveFace` runs `InsertService:LoadAsset` once per face id and caches the result (8 ids at most).
- Failure paths: `markBad` returns true once per id (one warning per id). `partColors(look, true)` keeps the painted colour for a failed slot, and `stats()` uses the same call, so the match check stays consistent.
- Old catalog code: `itemPool`, `Mix` and `ExtraRarities` have no remaining users (grep).
- Presentation: 3 masculine and 3 feminine named, 9 and 9 extras; the spec checks both at 35% or more.
- Neighbour rule: the final ring loop covers the wrap-around.
- Conventions: `--!nonstrict`, tabs, data in a pure shared module, Lune spec present. The wardrobe table sits in a file, not in `Config`, which is a reasonable choice for item data.

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| 1 Asset table, creator Roblox, free, on sale | partly met (deviations known: 9 pants, faces and Pink Jeans off sale; hair 17, shirts 12) | `NpcWardrobe.luau`; `reports/2026-11-30-npc-real-looks/assets.md` (failures=0 for creator and price) |
| 2 Seeded hair, face, shirt, pants | met | `NpcLooks.dealWardrobe`; `RegularService.setWardrobe` |
| 3 Mix, tones, builds, no repeated set | met | `npclooks.spec` (sets, mix, 8 tones x3, body types, proportions) |
| 4 No catalog hat or back; named keep names | met | `npclooks.spec` (hat and back nil); pinned looks keep keys |
| 5 Failed asset falls back per part, one warning per id | met in code and spec for the id logic; needs Studio for a console-clean run with a bad id | `markBad`, `resolveFace`, `buildModel`; `npcwardrobe.spec` |
| 6 Performance, no extra parts | needs Studio (report says 17 parts per rig, 24 of 24 built) | assets.md line ~78 |
| 7 Hair at most 1.15 head widths | met per Studio report (after `HairFit`, at most 1.15) | `HairFit.fit`, assets.md line ~79 |

**Missing or untestable criteria:** no criterion covers the face-decal workaround (a face id is not an image), the skin-under-clothing colour rule, or the added load time of `LoadAsset` at start. All three are in the diff.

**Risk checks:** Risk is normal; the value, remote, persistence and receipt checks do not apply (no DataService, remotes or ProfileSchema in the diff).

**Missing tests:** `HairFit` and `buildModel` need engine instances (Studio only).

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC1 | L3 `npc-wardrobe-check.luau` | yes | yes (failures=0, with deviations) |
| AC2-4 | L1 `npclooks.spec`, `npcwardrobe.spec`, `crowdmix.spec` | yes | yes |
| AC5 | L1 `npcwardrobe.spec` (fake failed id); L3 console | spec yes; L3 not shown | spec yes |
| AC6-7 | L3 report and 3 captures | yes (captures present) | left to the Studio agents |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| 9 pants and off-sale faces versus AC 1 | Roblox lists no more classic pants and no classic faces for sale | docs/cards/npc-real-looks.md | PO accepts the deviation |
| Bad-id console run in Studio | not shown in the evidence | docs/cards/npc-real-looks.md | Studio row with one injected bad id |
| Face choice (Stitchface, Sinister) | taste call | docs/cards/npc-real-looks.md | PO view of capture-2 |
