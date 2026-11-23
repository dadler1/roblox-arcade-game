## Build report: offline tooling and docs wave (owner offline-tools, 2026-11-23)

**Result:** five cards in four commits. Two Studio steps stay open. A verifier must run them. The "Questions" section holds two questions for Daniel.

| Commit | Cards |
| --- | --- |
| `14de6d7` | Card 1: tooling minors |
| `5a1856d` | Cards 2 and 3: pixelfont doc, testing.md rehearsal flow |
| `208e87f` | Card 4: judge v2 minors |
| `275e146` | Card 5: lesson checks |

The commit hook ran `scripts/check.sh` for each commit. It passed. For card 4, StyLua blocked the first attempt because of formatting in `judgerubric.spec.luau`. I ran `stylua` on that file and committed again.

## Card 1: tooling minors (`14de6d7`)

- `scripts/studio/sync-to-head.py`: `git ls-tree` now uses `-z` and splits on NUL. A path with a space stays one path. The selftest has a script named `Odd Name.luau` that pins this.
- `compare-hashes` input: the script already printed a Note that this input cannot show a script that exists only in Studio. I kept that Note and made no code change. The verifier must feed the raw `studio-hashes.luau` output to find Studio-only scripts.
- `scripts/po/closeout-drafts.py`: the human-only guess stays a wording heuristic. I recorded the decision in a code comment. The PO confirms every draft, so a wrong guess costs one edit. I added one cue: a closing `(Daniel)` or `(Brandon)` now marks an item as human-only. A selftest line pins it.

## Card 2: pixelfont and the stub (`5a1856d`)

- `docs/product/judge-v2.md` has a new section "4b. Mockup tooling: `scripts/pixelfont.mjs`". It gives the commands, the grid sizes, the character set and how to add a mark.
- `docs/cards/progression-without-a-wall-spec.md` is **not needed**. Its own first line says the spec moved into `docs/cards/progression-without-a-wall.md`. No file refers to it. I did not delete it. The PO or Daniel can delete it.

## Card 3: testing.md rehearsal flow (`5a1856d`)

I changed the three stale places in `docs/testing.md`. They now describe the post-cutover flow. The run starts from the saved place after the cutover. `prepare` requires that baseline. `boot` has a `boot_postcutover` row. `restore` never writes Config.

The note that the `("cutover")` hook stays in `DevCommands` is still in the doc.

## Card 4: judge v2 minors (`208e87f`)

| Item | Result |
| --- | --- |
| (a) M4 and M6 read svg and field text | Done in `run.mjs`. Three planted defects fail: `svg-small-text`, `svg-dim-text`, `input-dim-text`. |
| (b) `check.sh` runs the planted page | Done. `plant.mjs --quick` runs the good page and the all-defects page. It takes 2.8 s. `check.sh` fails if a planted defect is not reported. It skips with a message when Chrome or Node is missing. It retries once on a failure. |
| (c) signal-cleanup test | Done, with one limit. `plant.mjs` has two probes (`SIGINT`, `SIGTERM`). Node on Windows cannot send a catchable signal to a child. So `run.mjs` delivers the signal to its own handlers when `MOCKJUDGE_TEST_SIGNAL` is set. The probe checks exit 130, a stopped Chrome process and a removed temp profile. Both probes pass. A real Ctrl-C in a console is not tested. |
| (d) identical `data-skip` marks count once | Done. `countSkipMarks` is exported from `run.mjs`. `selftest.mjs` pins it (three checks). The Lune spec `judgerubric` runs the selftest. |
| (e) M9 sibling parity | Done. A control must be within 10 percent of its row or column mates in width and height. A chip, pill or door is compared on the shared axis only. `data-size` declares a difference and the audit lists it. H3 in `hangout-ui-rubric.md` is now `[M] M9`, and the H3 entry left `checklist.json`. A planted defect `sibling-parity` fails. |
| (f) `aggregate.json` for passScore 6 | Done. I re-ran `aggregate.mjs` on the 18 committed judgments. Only 14 `pass` flags changed. Medians and defect votes are the same. |

**Evidence:** `plant.mjs` plants 17 defects. It catches 17 of 17, and no other rule fails on a single-defect page. I compared the old and the new `run.mjs` on five real mockups (162 frames in total). The M1 to M8 results did not change. M9 found 0 problems in 85 checked pairs. `lune run tests/run judgerubric` passes (205 checks).

## Card 5: lesson checks (`275e146`)

| Lesson | Result |
| --- | --- |
| (b) tooltip lister | `tests/specs/tooltips.spec.luau` (13 checks). It lists every file in `src` that names a tooltip. A new file needs a reviewed entry. A door label must not repeat the word under the door. No `Doors.add` call may pass a label. A mutation test (empty list) made it fail as expected. |
| (i) presentation mix | `tests/specs/crowdmix.spec.luau` (21 checks). It has the counting helper and the 35 percent floor. No crowd declares a presentation today. So the walkers and the arena are pinned as `UNMEASURED`. The pin fails when the field appears, and that turns the floor on. |
| (k) back-item fit | `scripts/studio/hat-audit.luau` now also measures every Back item on the smallest walker body. The limit is 1.49 torso heights, derived from `Config.Wear`. **The script was not run.** It parses with StyLua. A verifier must run it in Studio. |
| (h) door-clearance run record | **Not done. It needs Studio.** A verifier runs `scripts/studio/door-clearance.luau` on the saved venue and files the output in `docs/cards/playtest-feedback-2026-11-04.md`. |

I updated the lessons rows (b), (i), (h) and (k) and the open item 3 in the pack. I ran `scripts/split-agent-docs.py`. The `agentdocs` spec passes.

## Questions for Daniel

1. **The dropped `hall_redressed` step.** The run no longer redresses the hall. A hall saved from older code now passes the baseline unnoticed. Do you want to accept this, or restore the check as a `boot` step?
2. **Back-item limit.** Is 1.49 torso heights the right limit for a back item? The number is my proposal. It comes from `BackLongest` times `BackFitMax` over the default torso height.

## Outstanding items

| Item | Why open | Check that closes it |
| --- | --- | --- |
| Run `door-clearance.luau` on the saved venue | Needs Studio (verifier, lesson (h)) | The output is in the pack and shows no sign below 8.5 studs |
| First run of the back-item part of `hat-audit.luau` | Needs Studio (verifier, lesson (k)) | The output line "back items: ..." names no item over the limit, or the limit changes by decision |
| The snack Tool tooltip repeats its label | Found by the tooltip lister (`src/server/SnackService.luau`, `tool.ToolTip = snack.name`). It is a game-code change. | Done 2026-11-23 (Backlog 331): the tooltip is dropped (`Tool.Name` already shows the snack and its uses left), the `REVIEWED` entry is gone, and `tooltips.spec` now asserts that `SnackService` sets no `ToolTip`. |
| Crowd presentation data | No crowd declares a presentation. The mix cannot be counted. | `arena-crowd-diversity` builds the field. Then remove the names from `UNMEASURED` in `crowdmix.spec` |
| Delete `docs/cards/progression-without-a-wall-spec.md` | Not needed (card 2) | The PO or Daniel deletes the file |
| Arcade rubric calibration with planted defects | Known open item in the pack `ui-judge-v2` | A calibration round on an arcade frame |
