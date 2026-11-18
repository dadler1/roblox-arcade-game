# Card pack: HUD centring audit and fix
Slug: hud-centring-audit · Trends brief: current (review by 2026-12-31) · Date: 2026-11-18
Requirements: R-0049, R-0050
Lane: UI · Product lane: ui · Risk: normal (touches no DataService, ShopService, ProcessReceipt, Net remotes or payout code)

## Requirements covered
Read from `docs/product/ledger.json` (the `ledger.py show` command could not run in the pack-writing session); words and criteria copied, not reworded.
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0049 | "there are a lot of issues with the UI having off-center elements. These things are easily detectible if you were to just review a screenshot of the game. [...] this happens on the general HUD" | 1. Every HUD cluster, bar and button group is centred and evenly spaced on phone landscape (750x381), phone portrait (401x778) and tablet/desktop (1375x1032); no element is off-centre. Check: contact sheet of the HUD with every state, opened and described by the builder, `ui-reviewer` (R4 and R12) and the PO; `docs/workflow.md` Look before you present. |
| R-0049 | (same) | 2. A script asserts the HUD centres and equal margins (panel centre against viewport centre, icon against label, left margin against right) so a regression fails offline. Check: L1 spec or `scripts/studio/measure-ui.luau` row; `scripts/check.sh`. |
| R-0049 | (same) | 3. Every finding is fixed or put to Daniel as a decision, and the lessons row 2026-11-18 stays current. Check: `docs/reviews/<slug>-ui.md` with "What I saw" lines; `docs/quality-lessons.md`. |

## Preferences and lessons applied
Brief slice (`docs/product/preferences/ui.md`), the points that bind this ticket:
- The bar is the top Roblox games: controls labelled, polished, each says what it does; build against `docs/ui/references/README.md`.
- Look at it before presenting it (2026-11-18): Daniel finds off-centre and empty elements by eye in seconds; the builder opens its own screenshots at three sizes and fixes what it sees before reporting; the reviewer and the PO open them too.
- Centred, spaced, fun: measure AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; icons drawn in code (`DrawnIcons`).
- Phone landscape first: 750x381 is the binding layout; also 401x778 and 1375x1032; `scripts/studio/measure-ui.luau`.
- Built in code with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- Visual gate: `ui-reviewer` with the contact sheet of the whole screen on three devices; a missing Studio means NOT VERIFIED.
Lessons: 2026-11-18 "Look before you present" (UI changes are opened and described before they are presented); 2026-11-02 negative-space pass and "new elements are centred (measured), have appropriate negative space"; 2026-11-03 HUD overlaps; 2026-11-04 balance readout and door labels.
Rubric lines: `ui-reviewer` R4 (icon, number and label within 1 px of the centre of what holds them; gaps from 4, 8, 12, 16, 24, equal where items are alike) and R12 (opened every capture; off-centre or empty found by eye is a Major).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-18 |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-18 in chat: run after hud-corner-marks; two phases, stop after the audit so Daniel sees the findings count; Studio via MCP and scripts only, no input; margins equal within each row with the thumb-zone inset documented; always-on HUD first, windows and games in later passes; clear design-choice findings fixed, the rest asked in chat |
| Phase 1 audit done (`docs/reviews/hud-centring-audit-findings.md`) | [x] 2026-11-18, session `hud-centring`: 11 findings (3 Major, 8 Minor); phase 2 waits for Daniel |
| Built (commit hash) | [x] 2026-11-18 phase 2, session `hud-centring-p2` (commit hash in the build note and the hand-off); `docs/reviews/hud-centring-audit-build.md`; NOT verified |
| Code review (docs/reviews/hud-centring-audit-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (contact sheet, three sizes, R4 and R12) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Already built (reuse, do not redo)
- `docs/cards/hud-overhaul.md`: the HUD dock (`src/shared/HudLayout.luau`: `mode`, `dock`; compact, narrow, wide).
- `docs/cards/ui-hud-tablet-scale.md` (R-0038): door and readout sizes by class, 4/8 px Close X inset, docked tournament banner; `DoorLayout.readout` gives the ticket pill, shop "+", earned-today bar (`poolPos`) and aura chip slot (`chipPos`).
- `docs/cards/ui-fix-hud-stepaside.md` (R-0034): HUD step-aside rules.
- Layout code that exists now: `src/shared/DoorLayout.luau` (`slots`, `readout`, `boxOf`), `HudLayout.luau`, `PoolLayout.luau` (`bar`), `TournamentLayout.luau` (`strip`), `CloseLayout.luau`; appliers `src/client/Doors.luau`, `Door.luau`, `AuraChip.luau`, `Progress.luau`, `Main.client.luau`. Specs that exist: `tests/specs/hudlayout.spec.luau`, `doorlayout.spec.luau`, `hudstepaside.spec.luau`, `doorway.spec.luau`. Verified by reading the files in `src/` on 2026-11-18.
- Known asymmetries to check first (hypotheses, the audit confirms or drops them): `DoorLayout.slots` insets the bottom groups by `d.inset` (200 phone, 250 tablet) on both sides but the top row uses `Config.Doors.Margin` (12) from the right while the ticket readout sits at `Config.Doors.TicketPosition` and the dock at `Config.Hud.CompactLeft` (12), so left and right margins are not stated as one rule; the left bottom column is as wide as its widest door, so Goals and Gift are not centred over each other if their boxes differ; `readout.right` includes the "+" so the pill and the earned-today bar below it are not the same width as the cluster.

## Files this ticket will touch
Phase 1 (audit): writes only `docs/reviews/hud-centring-audit-findings.md` and captures under `docs/reviews/hud-centring-audit-frames/`; no code.
Phase 2 (fixes), likely:
- `src/shared/DoorLayout.luau`, `src/shared/HudLayout.luau`, `src/shared/PoolLayout.luau` (centres and margins computed in the layout modules, never hand-placed in the clients)
- `src/shared/Config.luau` (shared file; keys `Doors.*`, `Hud.*` margins only; name each key in the commit)
- `src/client/Doors.luau`, `src/client/Door.luau` (icon against word, badge centring), `src/client/AuraChip.luau`, `src/client/Progress.luau`, `src/client/Main.client.luau` only where the audit finds an off-centre element that the layout modules do not own
- New spec `tests/specs/hudcentring.spec.luau`; `scripts/studio/measure-ui.luau` (new centring rows)
- `docs/quality-lessons.md` (keep row 2026-11-18 current), `docs/ui/hud-doors.md` if a declared size or margin changes
Parallelism: `Main.client.luau`, `Door.luau` and `Config.luau` are shared with pack `hud-corner-marks` (R-0052; its pack file is not written yet). Do not run the two in parallel; run corner-marks first (smaller), then this card. Also not in parallel with any other card that edits `Doors.luau`, `Config.luau`, or `tests/specs/doorlayout.spec.luau`.

## Phases
**Phase 1, audit (no code).** Under the Studio lock, in stretches of at most 5 minutes, Studio MCP and scripts only (no computer-use input: Daniel is gaming on this machine).
1. Capture a contact sheet of the whole HUD at 750x381, 401x778 and 1375x1032 for every state: idle; ticket readout with a 1-digit, 6-digit and "123K" balance; earned-today bar empty, part and full; aura chip +N shown; Goals and Gift present, hidden and with badges; Spin! with its ring; tournament sign-up banner open; hint line and toast shown; HUD returning after a game; touch on and off.
2. Open every capture and write one "What I saw" line per capture in the findings file (what is off-centre, uneven or empty, or "centred").
3. Measure with `execute_luau` (Client datamodel): the AbsolutePosition centre of each cluster and bar against the viewport centre or its own container centre; each door chip against its icon and its word; the left margin of the left-most element against the right margin of the right-most; the gaps inside each group; the ticket pill, "+" and earned-today bar against each other.
4. Write `docs/reviews/hud-centring-audit-findings.md`: a table `# | Element | Size | State | Seen (what) | Measured (px off, margin L vs R) | Cause (file, layout or applier) | Fix | Decision needed?`. Each finding is fixed in phase 2 or put to Daniel as a decision.
5. Stop and report the finding count to Daniel before phase 2 starts.

**Phase 2, fix.** Each finding is fixed in the layout module that owns it (`DoorLayout`, `HudLayout`, `PoolLayout`), so one rule covers all three sizes; clients only apply the result. Add the L1 spec where the layout is pure code and a `measure-ui.luau` row where it is only visible in Studio. Rebuild the contact sheet, open every capture again, and describe it in `docs/reviews/hud-centring-audit-ui.md`.

## Acceptance criteria
1. [ui] [R-0049 1] The audit findings file exists with a "What I saw" line for every capture (three sizes, every state in Phase 1 step 1) and a measured row for every cluster, bar, button group, door chip, icon against label, and left margin against right.
2. [ui] [R-0049 1] After the fixes, at 750x381, 401x778 and 1375x1032 every HUD cluster, bar and button group is centred on its container or the viewport axis it is meant to follow, within 1 px (R4), and gaps between like items are equal and come from 4, 8, 12, 16 or 24.
3. [ui] [R-0049 1] Each door chip's icon and word are centred on its hit box (horizontally within 1 px), the badge sits on the art, and the doors in a group share one baseline.
4. [ui] [R-0049 1] The left margin of the left-most HUD element equals the right margin of the right-most for each row (top, bottom) at the three sizes, or the difference is a stated, deliberate thumb-zone inset recorded in `docs/ui/hud-doors.md`.
5. [spec] [R-0049 2] A new L1 spec `hudcentring.spec.luau` asserts, from `DoorLayout`, `HudLayout` and `PoolLayout` at the three sizes (safe areas 750x323, 401x720, 1375x974, touch and mouse), the centres, margins and gaps in criteria 2 to 4, with present sets for every door state; a deliberate 2 px nudge of a Config margin makes `lune run tests/run hudcentring` fail.
6. [spec] [R-0049 2] `scripts/studio/measure-ui.luau` reports the Studio-only checks (icon against word centre on each door, pill against earned-today bar, aura chip slot, AbsolutePosition centres of clusters) as pass or fail rows with the pixel difference.
7. [ui] [R-0049 3] Every finding is marked fixed (with the commit) or sent to Daniel as a decision in the findings file; none is silently dropped. The lessons row 2026-11-18 is updated with what the audit found, as a check for later screens.
8. [ui] [R-0049 1] `ui-reviewer` (R4 and R12) and the PO open the captures and describe them; the builder's own "What I saw" lines are in `docs/reviews/hud-centring-audit-ui.md` before it reports.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 | L3 | Studio capture of the HUD, every Phase 1 state, three sizes (`studio-rehearsal` skill or `measure-ui.luau`), each opened and described | `docs/reviews/hud-centring-audit-findings.md`, `docs/reviews/hud-centring-audit-frames/` | todo |
| 2 | L1 | `lune run tests/run hudcentring` (cluster and bar centres and gaps at 750x323, 401x720, 1375x974) | spec output | todo |
| 2 | L4 | `measure-ui.luau` centring rows at 750x381, 401x778, 1375x1032 | probe output, `docs/reviews/hud-centring-audit-ui.md` | todo |
| 3 | L4 | `measure-ui.luau` icon-against-word rows per door; badge on art | probe output | todo |
| 4 | L1 | `lune run tests/run hudcentring` (left margin against right per row, touch and mouse) | spec output | todo |
| 5 | L1 | `lune run tests/run hudcentring`; then nudge a Config margin 2 px and confirm the spec fails, then revert | spec output (both runs in the hand-off) | todo |
| 5 | L0 | `scripts/check.sh` (type check, lint, format, whole suite under 90 s) | commit hook result | todo |
| 6 | L4 | `measure-ui.luau` run in a playtest at the three device sizes | probe output | todo |
| 7 | L3 | findings table reconciled: every row has a commit or a decision | `docs/reviews/hud-centring-audit-findings.md`, `docs/quality-lessons.md` | todo |
| 8 | L4 | `ui-reviewer` Part 2 with R4 and R12 (one Studio user at a time, after the build) | `docs/reviews/hud-centring-audit-ui.md` | todo |
| all | L1 regression | `lune run tests/run hudlayout doorlayout hudstepaside doorway` still pass | spec output | todo |

## Hand-off
- Done: (builder fills)
- Unverified: (builder fills)
- Files held: (builder fills)
- Next session needs: (builder fills)
- Outstanding items: (builder fills)

## Verdict
Needs decisions: the card is sound, but it should start only after `hud-corner-marks` lands and phase 1 reports its finding count before any fix is made.
1. Phase 1 changes nothing in the game; it is the audit that shows how many off-centre items there are, and Daniel sees that count before phase 2.
2. It conflicts on `Main.client.luau`, `Door.luau` and `Config.luau` with `hud-corner-marks`: run that first.
3. Studio is needed only for the audit captures and the verify, in stretches of at most 5 minutes, with no mouse or keyboard input, so it will not disturb Daniel's gaming.

## Daniel to approve
- [ ] Run order: `hud-corner-marks` first, this card second, never in parallel (recommended).
- [ ] Two phases with a stop after the audit, so you see the findings table before any fix (recommended).
- [ ] Studio use: capture and measure through Studio MCP and scripts only, at most 5 minutes per stretch, no computer-use input (recommended).

## Conflicts for Daniel
1. Margins: where the top row has a 12 px right margin and the bottom doors are inset 200 px (phone) or 250 px (tablet) from each side for the thumbstick and jump zones, "left margin equals right margin" cannot hold for the top and bottom rows at once. Recommended: equal left and right margins within each row, with the thumb-zone inset kept and written in `docs/ui/hud-doors.md`. Alternative: one margin everywhere, which puts doors under the thumbs.
2. Scope of "HUD": recommended is the always-on HUD (readout, "+", earned-today bar, aura chip, doors, dock, banner, hint and toast strips). Windows, shops and games are later passes (R-0049 notes). Alternative: include open windows now, which makes the card too large for one commit.
3. Where findings need a design choice (for example a Goals and Gift column of two different widths): recommended is that the audit lists them and the builder fixes the clear-cut ones and asks you, in chat, about the rest; alternative is to fix every finding without asking.

## Card spec
Not delegated: the PO brief supplied the problem, shape, criteria and constraints (R-0049), so no `game-designer` pass was run; the phases, acceptance criteria and test plan above are the spec.

## UI brief
No new screen. The mockup is the existing `docs/ui/hud-doors.md` (and `docs/ui/hud-overhaul*`); no new HTML mockup is needed: the audit compares built captures against the measured centres, and any changed declared size or margin is written into `docs/ui/hud-doors.md`. Required captures: contact sheet at 750x381, 401x778, 1375x1032 per Phase 1 and again after Phase 2 (`docs/workflow.md` Visual gate).

## Economy check
No economy change.

## Proposed docs/design.md changes
None.

## Trello description (paste-ready, under 15 lines)
HUD centring audit and fix (R-0049, UI lane, normal risk).
Daniel: off-centre elements on the general HUD are easy to see in a screenshot.
Phase 1: Studio contact sheet of every HUD state at 750x381, 401x778, 1375x1032, each capture opened and described, plus measured centres and margins; findings in docs/reviews/hud-centring-audit-findings.md. Stop and report.
Phase 2: fix each finding in DoorLayout / HudLayout / PoolLayout; new L1 spec hudcentring.spec.luau; measure-ui.luau rows.
Criteria: all clusters, bars and groups centred within 1 px and evenly spaced; left margin equals right per row (thumb inset stated); regression fails offline; every finding fixed or put to Daniel.
Run after hud-corner-marks (shared Main.client, Door, Config).
Studio: capture and verify only, at most 5 min stretches, no computer-use input.
Pack: docs/cards/hud-centring-audit.md

## Phase 2 scope (PO, 2026-11-18, after Daniel saw the phase 1 findings)

Findings file: `docs/reviews/hud-centring-audit-findings.md` (11 findings, commit 174c0b2). Daniel's answers in chat 2026-11-18:
- Finding 1 (ticket pill): centre the coin and number group in the pill.
- Finding 4 (banner and hint): one shared axis and width at every size.
- Finding 5 (earned-today bar): make the bar as wide as the whole pill-and-plus cluster.
- Findings 6 (lone Spin! row) and 11 (10 px plus gap): leave as designed; note them as intended.
- Findings 2, 3, 9 are clear-cut: fix them (the hint and toasts clear the bottom-left column; drop the stale 94 px menu column on the narrow banner; keep "1:37 · 0/4" on one line).
- Findings 7 and 8 also close R-0050 (the empty dark toast shell, which Daniel has seen himself, and the two toasts drawn on top of each other): measure with the motion tool (`/playtest-rig` skill, 15 fps) whether the toast panel appears before its text; if so, fade the panel and its text together or build the content before showing the shell; one toast at a time at one spot ("the newest one wins" must also hide the older one). Name the cause in the build note and add a spec or rehearsal row that fails if a toast card can show with no content.
- Finding 10 (banner over a results card) is out of scope for this pass (windows pass); it has its own Backlog card.
Order: fixes in `DoorLayout`, `HudLayout`, `PoolLayout`, `TournamentLayout`, the toast kit; add `tests/specs/hudcentring.spec.luau` and a `measure-ui.luau` row; re-capture at 750x381, 401x778 and 1375x1032, open every capture and file 'What I saw' lines.
