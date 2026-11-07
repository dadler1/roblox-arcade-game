## Code review: arcade-polish-fieldsize, commits 538496c and 4e28f36 (review)
Lane: UI (Fix, short form) · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked (no pets, duels, paid-random or analytics in the diff). Quality lessons applied: 2026-11-04 retro direction/stage size, 2026-11-03 HUD overlaps, 2026-11-02 overlap audit on every state.

**Verdict** — fix first (one Blocker on the first acceptance criterion as written; the code itself is sound).

**Checks** — `scripts/check.sh --summary`: 110807 checks, 0 failed, all passed. `replaycontract` 77, `arcadescore`+`arcadescore3d` 368, `arcadelayout` 1910, `arcadescreens` 547: all pass.

**Play fields, rules, sends, seeds, scores: proven unchanged.** `git diff 538496c~1 4e28f36 --name-only -- src/shared/Sim src/server src/shared/Config.luau tests/specs/replaycontract.spec.luau src/client/Games` is empty: no Sim, server, Config, replay-spec or `Games/*.luau` file changed. The client files changed are `ArcadeShell`, `ArcadeStage`, `GameStage`, `GameFx` (three `SetAttribute("IntendedOverlap")` lines), plus shared `ArcadeLayout` and `ArcadeScenery`. What can differ is the field size the layout hands a game on non-phone-sideways devices (`ArcadeLayout.grow`, `ArcadeLayout.lua` ~221-243, 277-288). The sim runs at its own constants and the games draw into the field (card says "same game drawn larger"); Snake's wall rule is mirrored from `Games/Snake.luau` in `grow` (duplicated constant 12 / 300, see Minor 2). The 750x381 layout is untouched (`grown = mode ~= "short"`).

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Blocker | docs/cards/arcade-polish-fieldsize.md (Acceptance, line 1) vs `tests/specs/arcadelayout.spec.luau` | The criterion "field share of the view at least 80 percent on 750x381, 401x778, 1375x1032, 1032x1375 for all 7 games" is not met. The pack's own table: field share 29 to 53 percent in most cells (Snake 39/51/52/70, Run and Escape 48/29/74/43, Basket Toss 50/31/79/45, Racers 53/32/73/47, Brick Buddies 52/38/65/57); only Snack Drop (90-96) and Bagel Tennis tablet (85) pass. The pack re-reads the criterion as "glass share" (the frame, strips, marquee and deck count). The spec asserts only `L.screenShare` (the glass; `ArcadeLayout.lua:479`), no field share, so nothing guards the criterion as written. | R-0033 criterion 9 says "game screen about 90 percent", and the pack's criterion says "field". If the PO reads field as the play area, 20 of 28 cells fail and the check will say pass anyway. | Daniel or the PO decides in chat which reading is meant and the pack's criterion is rewritten to it; if glass, say so in the ledger text. Keep the spec as is, and add a `fieldShare` figure to the compute result so the table is spec output rather than hand-typed. |
| Major | tests/specs/arcadelayout.spec.luau (F3 block) | The pack says the share table is `lune run tests/run arcadelayout` output, but the spec never prints or asserts per-game field or glass numbers, only a range (0.88 to 0.985). The 28 numbers in the pack are not reproducible from a test and cannot regress loudly. Mutation check: halving the grown field (scratch copy) fails 10 checks (field under minimum), so geometry is guarded; halving `screenShare` fails 28. A field-share floor is not guarded at all. | A later change shrinks the grown field on one game but stays above the minimum: no spec fails and the table goes stale. | Assert each game's grown field is at least the largest-fit size (`grow` result equals the recomputed maximum) or record a per-game floor table in the spec and have the pack quote it. |
| Major | docs/cards/arcade-polish-fieldsize.md Test plan | The "no empty band" row is marked pass at L1 but only `arcadescreens` band operations are checked (rects, sprites inside the screen). Whether a band reads as missing is an L4/judge call; the pack itself lists Snack Drop's 3D arena as not drawn in captures, and the 1020x1281 flat floor with no bands as unverified. Criterion 2 (re-judge A6 and A8 at 8 or more) has not been run. | The portrait tablet Snack Drop may be a large empty floor: the exact failure R-0033 criterion 7 names. | Mark the row **needs Studio** until the re-judge and a real Snack Drop capture on 401x778 and 1032x1375 exist (the pack already lists these as Backlog cards). |
| Minor | src/shared/ArcadeLayout.luau (grow, ~line 225-241) | The Snake wall rule (12 px per 300, blocks 1 to 6) and `Config.Snake.GridSize` are duplicated from `Games/Snake.luau`; `TALL_W/TALL_H/TALL_RATIO/TOP_CLEAR/PAD_ROW/EDGE/BAND_MIN` are local, not in `Config` (CLAUDE.md: tunables in Config). The spec re-derives the same wall rule, so a change to the Snake wall passes both. | Snake's wall changes in the game file and `grow` returns a field the game draws with fractional cells: Snake pixels go non-square. | Export the wall rule from a shared function (Sim or Config) used by both; move the constants to `Config.ArcadeHud`. |
| Minor | src/shared/ArcadeLayout.luau:26-27 | `ArcadePalette` and `BrickHud` required into a layout module that was engine-free for the `Config`/`GameLayout` pair only; still pure, loads in Lune (spec passes). No issue found beyond the dependency growing. | none | none needed; note only. |

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| Field share at least 80 percent on four devices, 7 games | **not met** as written (met only as glass share 89 to 97 percent of the ScreenGui) | pack "Measured numbers"; `ArcadeLayout.compute` `screenShare` |
| No empty band that reads as missing (A6, A8 at 8 or more) | needs Studio (not judged); L1 band ops pass | `ArcadeScenery` bandOps; `arcadescreens.spec` |
| Nothing overlaps, every hit area at least 44x44 | met | `arcadelayout.spec` (4 devices x 7 games, Leave 45x45); Studio audit 28 runs, 0 overlaps (`audit-results.md`; ran with the repo's overlap logic, not `uicheck`, and with transient layers marked IntendedOverlap) |

**Missing or untestable criteria** — "field share" is ambiguous between field and glass and no test fixes it (Blocker). Snack Drop's 3D arena on tall screens is unseen. 750x381 glass is 75 to 78 percent of the whole viewport (unchanged layout, 89 to 92 of the ScreenGui). The temporary audit run used a Studio-side copy of the overlap module; no `uicheck` style pass.

**Checks asked for**
1. Field share per spec: the spec computes glass share from the layout (`screenShare`, spec line ~45, bounded 0.88/0.92 to 0.985 per device); mutating `screenShare` (scratch copy) fails 28 checks; mutating the grown field fails 10. There is no field-share assertion, and the pack's per-game numbers are not printed by the spec (Blocker and Major above). Numbers in the pack could not be matched to spec output beyond the ranges.
2. Hit areas and overlaps: spec covers Leave 45x45, strips, chip row, pads on the deck, bands off the field. Portrait bands: marquee with title plate, bulbs, game sprites (HEROES) and a deck with coin door, joystick, buttons, grilles are drawn (`ArcadeScenery` bandOps), so they are purposeful art by construction; not visually judged by me (no Studio run).
3. Budgets: `arcadescreens.spec` asserts instances at most `StageBudget` (600) for all 7 games on three devices incl. bands and text (`made += 2` per text op). Bands use rects and a handful of sprites placed individually (24 px sprites in a 6-wide row, bulbs along a border: one ImageLabel per bulb); no per-tile ImageLabels. The bulb loop adds one image per 9 px along the plate edge, which is counted by `Scenery.count`. Per frame: the stage is built once; no per-frame work added.
4. Lifecycle and conventions: no new connections, loops or tasks (only `SetAttribute` in `GameFx`). `ArcadeStage` text op uses `GameHud.text`. No UICorner/UIStroke added. `--!nonstrict` headers stay. Non-ASCII in the diff: none found by grep (the -P check failed in this locale; I spot-read the diff and found none). Art: no new sprite sheet and no upload (diff has only existing sheets: rsnake, rtoss, rrunner, rracers, rbricks, rbagel, rhud; the 42 captures are review jpgs under `docs/reviews/`).
5. Temporary audit module: `ReplicatedStorage.FsAuditTmp` lived only in Studio (pack says deleted); not in the tree of these commits. The older `docs/reviews/arcade-refresh-verify/tools/audit_mod.luau` is a tracked copy from a previous ticket; no new audit file added by this ticket. I could not verify the Studio-side deletion.
6. Acceptance vs code: above. Unverified per the pack: `uicheck`, receiver, Haiku re-judge, ui-reviewer contact sheet, Snack Drop arena, real station runs, 90 s suite budget (now parallel at 95538 per recent commit 95d6338; the full suite passed here).

**Risk checks** — Risk normal; not run.

**Missing tests** — a field-share assertion (or recorded per-game floor); parity test between `grow`'s Snake wall rule and `Games/Snake.luau` (the spec re-derives the same rule).

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| glass share, 4 devices | L1 `arcadelayout` | yes | yes (glass, not field) |
| grown field, Snake cells | L1 `arcadelayout` | yes | yes |
| bands, budget | L1 `arcadelayout`, `arcadescreens` | yes | yes |
| overlaps, hit areas | L1 `arcadelayout` | yes | yes |
| replay contract and scores | L1 `replaycontract`, `arcadescore`, `arcadescore3d` | yes | yes |
| game screens in Studio | L4 | captures committed | not judged here |
| 0 overlaps in Studio | L4 | `audit-results.md` | pass per pack (not re-run) |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Decide field vs glass share reading | needs Daniel | docs/cards/arcade-polish-fieldsize.md | PO decision recorded in ledger; spec assertion added |
| Snack Drop backdrop on tall screen, arena not seen | Studio capture failed | same | Studio capture 401x778 and 1032x1375 in a real flow |
| Re-judge A5, A6, A8 on the captures | not run | same | Haiku re-judge, banner open and closed |
| Move TALL/PAD/EDGE constants to Config; share the Snake wall rule | convention | src/shared/ArcadeLayout.luau | spec parity check |

## Re-review (pass 1 of 2), fix commit 810b36e on top of 4e28f36
Verdict: pass with one open question for the PO/Daniel (see N1). Tests: `replaycontract` 77, `arcadescore`+`arcadescore3d` 368 and 99, `arcadelayout` 1963, `arcadescreens` 547, all 0 failed.

| Previous finding | Status | Where |
|---|---|---|
| Blocker: criterion unmeasured / field vs glass | fixed: Daniel's decision recorded; `ArcadeLayout.compute` returns `screenShare` and `fieldFill`; both asserted per game per device | `ArcadeLayout.luau` (fieldFill ~511, compute ~486); `arcadelayout.spec` F3 block |
| Major: pack table not reproducible from spec | fixed: spec check names print both numbers per cell; allow-list has reason and floor; stale entry must be removed | spec `verdict`/`ALLOW` |
| Major: "no empty band" row marked pass | fixed: pack criterion and Test plan row marked open (Studio and re-judge) | pack lines 60, 87 |
| Minor: constants not in Config | fixed: `Config.ArcadeHud.Tall, PadRow, Edge, BandMin, ScreenShareMin, FieldFillMin, SnakeWall` | `Config.luau` ~1056-1063 |
| Minor: Snake wall rule duplicated | fixed: `ArcadeLayout.snakeWall` is read by `Games/Snake.luau` and `grow`; spec checks the source string and values (12 at 300, 36 at 882) | `ArcadeLayout.luau` ~219; `Snake.luau:61` |

Mutation: spec halves the field per grown cell (guard must fail); `screenShare` below min fails the same verdict. Both are inside the guard function, so they run on every test pass.

Visual scale only: `git diff 4e28f36 810b36e -- src/shared/Sim src/server tests/specs/replaycontract.spec.luau` is empty. `src/client/Games` changed in two files: `Snake.luau` (the `WALL` constant replaced by `ArcadeLayout.snakeWall(fieldW)`, identical formula 12 * max(1, round(fieldW/300)); no input, send, seed or score line touched) and `SnackDrop.luau` (+42 lines of Frame/sprite decoration inside `field`, nothing on input).

New findings
| Sev | Where | Problem | Fix |
|---|---|---|---|
| Minor (N1, decision call) | spec `verdict`: `if L.mode == "short" then return nil` | The 750x381 phone-sideways cells are exempt from the fill check. Run and Escape reads 82.5 percent there and is on no allow-list (Basket Toss 87.4, Racers 93.1 pass). Daniel's decision wording covers every device; the pack states "no fill target there". | Daniel/PO confirm 750x381 is exempt, or add RunEscape@short to ALLOW with its reason (1.78-wide field on a 1.39-wide-less screen, designed field kept). |
| Minor (N2) | SnackDrop.luau shelves, ~247-283 | Up to 3 rows x (2 frames + ~18-24 snack images) = about 60-80 extra instances on tall screens. `arcadescreens` counts the stage's own ops, not SnackDrop's own mount, so StageBudget (600) is not asserted for it. All are parented to `field`, so they are destroyed with the screen; no connections, tweens or tasks, no per-frame work. | Add a one-off count to the Studio audit, or a spec bound (rows <= 3, count <= 24). |

Pack table vs spec: the pack's per-cell numbers (screen/fill) are the output of the same `compute`; the four allow-list floors (0.82, 0.77, 0.82, 0.84) sit just below the pack's 82.8, 77.5, 82.1, 84.4. They match. The pack claims Snake 87.2 (tablet) which passes without an allow entry. "No empty band" row is open for Studio and re-judge.

Unverified (needs Studio): this Studio cannot render ViewportFrames, so the 3D arena is in no capture. For Mountain Racers and Snack Drop that leaves unseen: the arena itself on the tall layouts, whether the Snack Drop shelves sit clear of the arena's front edge (they are placed from `Billboard.project(cam, 0, 0, HalfDepth+3)`), the empty-band re-judge on those two, and the real look of the field fill. Also not run by me: the re-judge, `uicheck`, ui-reviewer contact sheet.

Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Re-judge A6/A8 and real Snack Drop and Racers capture on 401x778 and 1032x1375 | ViewportFrame not rendered in this Studio | docs/cards/arcade-polish-fieldsize.md | Studio capture on a ViewportFrame-capable build, Haiku re-judge |
| 750x381 fill exemption (Run and Escape 82.5) | decision wording | same | PO note in ledger R-0033 |
| Snack Drop shelf instance count | not asserted | same | Studio count or spec bound |
