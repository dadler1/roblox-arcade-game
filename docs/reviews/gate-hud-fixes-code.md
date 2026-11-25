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
