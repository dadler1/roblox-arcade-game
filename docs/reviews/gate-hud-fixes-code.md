## Code review: gate-hud-fixes, commit `53fde9e`, R-0060 (review)

Lane: UI · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict:** fix first. There are 0 Blockers, 1 Major and 5 Minors.

**Checks:** `scripts/check.sh --summary` passed (229712 checks, 0 failed, 199 spec files). I did not use Studio.

**Trends and lessons:** No trend changed this review. I applied the layer lesson (2026-11-09) to the Today bar and the meter tag. The eyes-on lesson (2026-11-25) stays open for `ui-reviewer`. I found no layer fault in the code.

**Design lens:** The new colours use `UI.Colors` tokens (question 8 passes in the code). The other questions need captures. The `frontend-design` skill was not available in this session.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `src/shared/DoorLayout.luau:178-200` | The Spin! fallback test uses `inset`, and `inset` depends on the doors that show. The brief says that the Spin! rect is the same for each set of doors. | Touch screen 673x800: with Gift and Goals, Spin! is at x 327 and ends on the Battle column. Without them, it is at x 278 and shares no column. A new player sees Spin! move 49 px when Gift appears. The sweep found this at wide widths 600 to 706 and compact widths 320 to 526. The old code also moved the button. | Compute a separate inset for Spin! from the full door widths (`d.bw` and `d.pw`), not from `present`. Add 673x800 and 500x320 to the spec. |
| Minor | `src/client/Main.client.luau:299-302` | A change of `ShopRestricted` calls `refreshSpin`, and `State.profile` can still hold the default 0 tickets. | The attribute arrives before the first profile. The tag shows "Earn 50" to a player who has 520 tickets, until the profile arrives. The brief (A4) says that the tag hides. | In `refreshSpin`, call `setMeter` only after the first profile arrives. |
| Minor | `src/shared/DoorLayout.luau:87-94` | The tag rule ignores `ShopRestricted` and a part cover by bought tickets. The brief defines this rule, so the PO or `ui-designer` must decide. | (a) A restricted player has 60 tickets, 50 of them bought. The tag hides, but the server refuses the spin (`src/server/WheelService.luau:110-112`). (b) An unrestricted player has 40 bought tickets and 0 earned. The tag says "Earn 50", but 10 more tickets pay for the spin. | Pass the restricted flag to `spinTag`. Decide the words for the part cover. |
| Minor | `tests/specs/doorlayout.spec.luau:155`, `tests/specs/hudcentring.spec.luau:127` | The specs are weaker than they look. The move test uses 6 sizes only. The centring spec selects its branch from the value that it tests. The plus spec checks `bar.x` and `bar.y`, but the client does not read them. No spec pins the `setMeter` call, the `AnchorPoint` of the bars or the `ZIndex` of the Today words. | A change to the client anchor puts the plus off centre, and all specs pass. The Major above also passes. | Sweep a range of widths. Select the branch from the size. Add source pins for the three call sites. |
| Minor | `scripts/studio/measure-ui.luau:111` | The script has no row for the centre of the plus mark. The card names this script as the check for criterion 1. | The Studio agent runs the script and gets no number for the plus mark. | Add a `ROW` that compares the centre of each bar in `ShopPlus.Icon` with the centre of the button. |
| Minor | `src/shared/Config.luau:424-426`, `:458`, `:468` | Comments are old. They name `barH` and a 24 px track, a readout end of 202 and an `inset` for both sides. | A builder reads the old numbers and changes the wrong value. | Update the 3 comments. |

I checked these items and found no fault:

1. Top rows: the new row fill gives the order Help, Battle, Emotes, Style. The row counts are the same as before.
2. Spin! at 750x323, 667x375, 568x320, 360x640, 768x954 and 1032x1317 does not move between door sets.
3. The sweep (320 to 1400 wide, 270 to 1098 high) found no overlap risk at a real device size. It tested even sizes only. Overlaps and Jump hits occur only on very small windows, at widths of 464 or less.
4. The plus bars have whole-pixel positions on both button sizes.
5. `Door.setMeter` keeps one tag, replaces the icon and keeps the state through `layout`.
6. The swell 1.08 stays inside the 8 px gap on both stub sizes.

### Acceptance criteria

| Criterion | Result | Where |
|---|---|---|
| 1. Plus centre within 1 px on 3 devices | needs Studio | `src/client/Main.client.luau:121-136` centres each bar by scale 0.5 |
| 2. Today chip on the ticket grid | met | `DoorLayout.readout`, `PoolBar.gap`, `poollayout` and `hudcentring` specs |
| 3. Spin! shares an edge, in thumb reach, clear of Jump | met on the 3 target devices, not met in the narrow band of the Major | `src/shared/DoorLayout.luau:193-201`. Sprint clearance needs Studio |
| 4. A new player understands the meter | needs Studio | `DoorLayout.spinTag`, `Door.setMeter`. See the Minors on truth |
| 5. Same top icon order | met | `src/shared/DoorLayout.luau:127-162`, `doorlayout` spec |

**Missing or untestable criteria:** The card does not cover the swell change, the tag states "hidden" and "not loaded", or the Today bar style. The swell value changes each ticket stub, not only the HUD stub. "A new player understands" has no test that a program can run.

**Risk checks:** Not applicable (Risk normal). The diff changes no remote, save or ticket value.

**Missing tests:** The items in the spec Minor. Also add `spinTag` cases for 49 earned tickets and a part cover by bought tickets.

### Test plan

| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 | L4 | no plus-mark row in `measure-ui.luau` | open |
| A2 | L1 | yes (`poollayout`, `hudcentring`) | yes |
| A3 | L1 | yes (`doorlayout`) | yes, but it does not reach the narrow band |
| A4 | L4 | copy in the brief; captures not filed | open |
| A5 | L1 | yes (`doorlayout`) | yes |

The pack has a Test plan row for each criterion. The evidence paths still say "to be set by the builder".

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| The results card meter still shows "x/50" (`src/client/Results.luau:200`) | Not in this card | `docs/cards/gate-hud-fixes.md` | The card shows the same words as the HUD tag |
| `uicheck.luau` can report `unlabelled` for `ShopPlus` (the button has no text or image) | Needs an audit tool change | same | The UI audit has no major row for `ShopPlus` |
| The PRIZES sign is under the top icons in the tablet lobby view | World object, brief item 3 | same | A gate shot with the sign clear of the top row |
| Studio captures and numbers for criteria 1, 3 and 4 on 3 devices | No Studio in this review | same | `ui-reviewer` report with captures |
| The card Status and Hand-off tables are empty | The builder did not fill them | same | The tables show commit `53fde9e` |

## Re-review (commit e869553)

Pass 1 of 2. Lane: UI · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict:** ready. There are 0 Blockers, 0 Majors and 0 new Minors.

**Checks:** `scripts/check.sh --summary` on a clean copy of `e869553` passed (229729 checks, 0 failed, 199 spec files). The same command on the shared working tree failed with 8 checks. The agent `gate-venue-dress` (R-0063) holds changed files in that tree. These failures are not part of this diff. I did not use Studio.

**Trends and lessons:** No trend changed this review. I applied the layer lesson (2026-11-09) to the done disc. The layer numbers are correct in the code. The eyes-on lesson (2026-11-25) stays open for `ui-reviewer`.

**Design lens:** The done disc uses `UI.Colors` tokens. The other questions need new captures. The `frontend-design` skill was not available in this session.

| Previous finding | Result | file:line |
|---|---|---|
| Major: the Spin! slot depends on the doors that show | fixed | `src/shared/DoorLayout.luau:115-130`, `:214-216`. Cases and sweep: `tests/specs/doorlayout.spec.luau:174-204` |
| Minor: `ShopRestricted` shows a meter tag before the first profile | fixed | `src/client/Main.client.luau:299-304` |
| Minor: the specs are weak (sweep and branch selection) | fixed | `tests/specs/doorlayout.spec.luau:186-199`, `tests/specs/hudcentring.spec.luau:125-143`. The source pins stay open (logged item) |
| Minor: old `Config` comments | fixed | `src/shared/Config.luau:424-426`, `:458`, `:468-469` |
| Minor: `spinTag` ignores `ShopRestricted` and a part cover | not fixed, PO logs it | `src/shared/DoorLayout.luau:87-94` |
| Minor: no plus-mark row in the measure script | not fixed, PO logs it | `scripts/studio/measure-ui.luau:111` |
| UI F1: Spin! is not centred under a door | fixed in code, needs capture | `src/shared/DoorLayout.luau:115-130` |
| UI F2: the done tick is thin and close to the plus | fixed in code, needs capture | `src/client/Progress.luau:126-148`, `:198-199` |

**New findings:** none.

**Sweep of the new Spin! rule** (touch, widths 320 to 1500, heights 300 to 1100, step 1):
- At widths of 600 or more, Spin! does not meet the Jump button.
- Spin! overlaps a top door only at widths of 337 or less.
- At 700 to 763 wide and 700 or more high, neither column fits. Spin! then uses the fallback in rule 2 of the brief and has no door centre line. These are not target sizes.

**Acceptance criteria:** Criterion 3 is now met in code for the narrow band. Sprint clearance and the eye check need Studio. Criteria 1 and 4 need Studio. Criteria 2 and 5 stay met.

**Test plan:** The L1 rows A2, A3 and A5 exist and pass. The L4 rows A1 and A4 stay open.

### Outstanding items after the re-review

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| `spinTag` rule for a restricted player and a part cover | PO logs it | `docs/cards/gate-hud-fixes.md` | `doorlayout` spec cases for both states |
| Client source pins (`setMeter`, plus `AnchorPoint`, Today `ZIndex`, done disc) | PO logs it | same | A spec fails when a pinned line changes |
| Plus-mark row in `measure-ui.luau` | Outside the file list of the pack | same | The script prints the plus centre error |
| New captures for F1, F2 and Sprint clearance | No Studio in this review | same | `ui-reviewer` captures on 3 devices |
