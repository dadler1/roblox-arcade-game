## Code review: cf8bda9 arcade-polish-overlays (review)
Lane: UI (Fix, short form) · Risk: normal · Trends brief: current (review by 2026-12-31). Trend applied: the tournament guidance (block lists, age limits) is not touched by this presentation-only diff; no remote or server file changed.
Quality lessons applied: bar of top Roblox games (chip reads as one line, truncates), interaction audit (Leave still reachable, chip does not eat taps: `Active = false`).

**Verdict** ready (0 Blocker, 0 Major, 3 Minor).
**Checks** `scripts/check.sh --summary`: all checks passed (110010 checks, 131 spec files). `lune run tests/run tournament`: 819 checks, 0 failed. `arcadelayout`: 1272 checks, 0 failed.

## Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/client/Tournament.luau (chip `UI.make` with `UI.corner(8), UI.stroke(...)`) | The chip puts a UICorner and UIStroke over an arcade screen; the arcade look is hard-edged. | Chip looks softer than the retro frame beside it. | Draw the chip with the shell's pixel-edge image or a plain frame. |
| Minor | src/client/ArcadeShell.luau (marks on strips, full-bleed stats/pad/Leave) and Tournament chip | Marks have no `IntendedScope`, so each also hides overlaps of that element with anything else (strip vs field, stat vs stat in full-bleed games, chip vs stat). They rely on `arcadelayout.spec` (chip slot clear of stats, pads, Leave, intro, field; strips off the field) for protection. | A future layout change that put two full-bleed stats on top of each other would pass the audit, caught only by the layout spec if it covers stat-vs-stat. | Confirm `arcadelayout.spec` has a stat/pad/Leave pairwise no-overlap check for full-bleed games, or add `IntendedScope = "inside"` where the mark is only about its own children. |
| Minor | src/client/ArcadeShell.luau (stageFrame mark) | The whole stage frame subtree is marked intended with global scope, so any overlap involving the stage or its children (including stage art over a shell element above it) is silenced. | A stage piece drawn at a higher ZIndex than the strips would not be reported. | Acceptable as scenery; keep ZIndex 1 for the stage (it is) and keep the layout spec; optional: scope "inside" plus a layer check. |

## Your five checks
1. **Presentation only.** The commit touches `src/client/ArcadeShell.luau`, `src/client/Tournament.luau`, `src/shared/ArcadeLayout.luau`, `Config.ArcadeHud` (three new tunables), specs, docs and screenshots. No `TournamentService`, server file, Net remote, payout or scoring change. Tournament specs and the scenario pass. The banner: `render()` begins with `clearBanner()` (disconnects chip links, resets `chipMode`), and the chip branch only runs when `chipSlot` is a live descendant of `game`. Restore on every exit: the slot is a child of the shell panel, so any close (leave, round end, error, shell destroy, character reset that rebuilds PlayerGui) fires `slot.Destroying`, which clears `chipSlot` and calls `render()`. With no game open `chipSlot` is nil, so `render`, `stepAside` (`not chipMode`), `cardOpen` and the timer tick behave as before. One behaviour to note: with no room for a chip (`Visible=false`) or nothing to say, the banner is hidden until the game closes, including the sign-up card (by design, per the card; the player cannot sign up from inside a game).
2. **F2 honesty.** Marked layers: stage frame (scenery; global scope), Backdrop ink fill (leaf fill), StationFrame and StationStripe pictures (clear middle), strips (stats and Leave sit on them), Mountain Racers progress frame (inside scope; car rides the track), Snack Drop full-bleed stats, move pads and Leave (the field is the whole screen), pad icons on keycaps, the field `body` (inside scope: only game art among itself, a shell layer over the field is still found), and the tournament chip. All reasons are real layering except the broad-scope ones in Minor 2 and 3. No whole-container mark on a play field or HUD root; `overlap.luau` honours `IntendedScope = "inside"` (covers/markerOf, lines 136 to 153). I read the audit logic; I did not run it in Studio (needs the engine). The card's `audit-results.md` reports 7 games x 4 devices clean.
3. **Leave hit.** `ArcadeLayout.hitSize(scale)` = max(45, ceil(44/scale)); drawn key stays 33 (spec asserts). Spec covers 5 scales x devices x games for `hit*scale >= MinTap`, key covered, hit on screen. Mutation on a scratch copy (ceil(40/s)): 65 failures, first "SpellVolley on tablet at scale 0.50: Leave hit is 44 px or more on the glass". The spec fails on 40. The hit is clamped to stay inside the right edge and 6 px above the screen; the spec checks this. Scale is read from the stage `UIScale` once at construction; a later window resize that changes the scale would leave the hit sized for the old scale (not a regression; the shell is already rebuilt per layout elsewhere, confirm in Studio).
4. **Lifecycle and conventions.** Chip links are in `chipLinks` and disconnected in `clearBanner`; `Destroying:Once`; `gameGui.DescendantAdded` and the early `GetDescendants` loop are connected once for the session (acceptable, one process-lifetime connection). Files keep `--!nonstrict`; numbers in `Config.ArcadeHud`; diff is ASCII. UICorner/UIStroke on the chip is Minor 1; the shell itself adds none.
5. **Acceptance criteria.**

| Criterion | Status | Where |
| --- | --- | --- |
| 0 unintended overlaps, 7 games on 3 devices + 1032x1375, banner open and closed | needs Studio (run recorded) | marks in ArcadeShell; `audit-results.md`, `tools/arcade-audit-run.luau` |
| Banner never overlaps field, strips, intro card | met in layout (spec), needs Studio for captures | `ArcadeLayout.compute` chip slot (blocked by stats, tabs, pads, Leave hit, intro, field + 30 px); captures committed under the card's folder |
| Leave hit 44x44 or more on all devices | met | `ArcadeLayout.hitSize`, `arcadelayout.spec` F8, mutation fails |

**Missing or untestable criteria** The pack's criteria are still unticked checkboxes and its Test plan row is a placeholder ("each criterion above", status todo); the pack should be updated to the real rows before the verifier lane. Nothing covers the chip text or its restore path in a Lune test (no spec drives `Tournament.render` with a slot being destroyed); a small scenario would be cheap if the module can be driven with fakes.
**Missing tests** Chip restore on game close (Tournament.luau lines around the `Destroying` hook).

**Test plan**
| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| Leave hit sizes | L1 `arcadelayout` | yes | yes (fails on mutation to 40) |
| Chip slot clear of field and HUD | L1 `arcadelayout` | yes | yes |
| Tournament rules unchanged | L1/L2 `tournament`, `tournamentlayout` | yes | yes |
| Overlap audit 0 unintended | L4 Studio | recorded | not re-run here |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Update the pack's criteria and Test plan rows | placeholders | docs/cards/arcade-polish-overlays.md | pack edit |
| Chip restore on close has no automated test | UI module not driven by fakes | docs/cards/arcade-polish-overlays.md | a tournament scenario with a fake slot, or a Studio rehearsal row |

## Re-review (pass 1 of 2) of 5e7eb6a
**Verdict** pass (0 Blocker, 0 Major, 0 new Minor to fix). `scripts/check.sh --summary`: 110113 checks, 0 failed, 132 spec files. `tournament` 849/0 (incl. `tournamentchip` 30/0), `arcadelayout` 1272/0, `replaycontract` 77/0, `arcadescore` 368/0.

| Previous finding | Status | file:line |
| --- | --- | --- |
| Minor 1: chip had UICorner and UIStroke | fixed | `src/client/Tournament.luau` `pixelPlate` (stepped-corner Frames, no UICorner, no UIStroke); chip frame has `BackgroundTransparency = 1`. Chip slot is unchanged, so it stays outside the field (`arcadelayout` 1272/0). |
| Minor 2: marks too broad (stat-vs-stat, chip-vs-stat) | fixed | `ArcadeShell.luau` full-bleed: one mark on the field `body` (the per-stat, Leave and pad-face marks are gone). `tournamentchip.spec` asserts ten shell marks, none on a stat frame, the Leave face or a pad face, Progress mark scoped inside, one mark in Tournament.luau. |
| Minor 3: stage frame mark global | accepted as before (scenery) | unchanged |
| Missing test: chip restore on close | fixed (structural) | `TournamentChipRules.mode` pure rules incl. open/close/open/close sequence, plus source checks of the slot Destroying chain and `closeGame()` on the three exits. Not a live-GUI drive; the playtest addendum in `audit-results.md` records the real chain. |
| Pack rows | fixed | `docs/cards/arcade-polish-overlays.md` Test plan has 5 rows, one per criterion. |

Proof 1: `git diff cf8bda9 5e7eb6a -- src/server src/shared/Sim` is empty. The diff touches only client files, `TournamentChipRules` (new, pure), specs, docs, captures. No Net, payout or score line.
Proof 2 (scratch-copy mutations): UICorner added in `pixelPlate` -> `tournamentchip` fails (1); `UI.stroke` added in the chip block -> fails (1).
New findings: none. Note: the Snack Drop field mark is global scope, so any overlap involving the field is silenced (stat-vs-stat and pad-vs-stat still audited); the audit re-run after the fix was on 750x381 only (needs Studio for the other devices).
