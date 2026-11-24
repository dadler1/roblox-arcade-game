# Card pack: visual release gate (R-0055)

Lane: process (tooling). Risk: normal (no game code, no DataService, ShopService or ProcessReceipt). Priority: HIGH (Daniel, 2026-11-24). Model: Sonnet.

## Why

The `ui-reviewer` gate checks one card at a time. No check looks at the whole game before a publish. A change in one card can spoil a screen that no card touched. Judge v2 (`docs/product/judge-v2.md`) scores HTML mockups only, not the built game.

## Tickets (one commit each, in this order)

### VG1: golden shot list and visual diff
- A data file `tools/rbxtest/golden-shots.json` lists about 25 shots: key screens (HUD, Results, wheel, shop, Goals door, a board game, an arcade game, the clash panel) at 750x381, 401x778 and 1375x1032, plus 8 venue views at player height (camera CFrame per view, from `src/shared/ZoneAesthetics.luau` zones).
- A Studio script captures every shot into `docs/releases/<label>/shots/` through the local receiver (the same path as the playtest rig frames). BelowNormal priority, stretches of at most 5 minutes.
- An offline script `scripts/visual-diff.py` (or `.mjs`) compares two shot sets (pixel diff with a threshold and a diff image per shot) and writes `docs/releases/<label>/diff.json`.
- Acceptance: one command makes a baseline; a second run with no code change gives 0 changed shots; a planted change (one moved button) gives exactly that shot as changed. Spec for the diff logic.

### VG2: judge v2 on Studio captures
- `scripts/mockjudge` takes a Studio capture PNG plus its measured rects (from `scripts/studio/measure-ui.luau`) instead of an HTML page. The [M] script rules run on the measured rects. The [J] lines go to the `mockjudge` agent pairwise against the anchors.
- Acceptance: the judge runs on the changed shots of VG1 and writes one verdict file per shot; `tests/specs/judgerubric.spec.luau` stays green; a planted fault (off-centre panel) fails its [M] line.

### VG3: pre-publish page for Daniel
- A generator builds one HTML page `docs/releases/<label>/review.html`: each changed shot before and after, the diff image, the judge verdict, and the 25 shots as a contact sheet.
- The PO publishes it as a private Artifact and sends Daniel the link before he publishes the place.
- `docs/launch-checklist.md` and `docs/workflow.md` (Ship step) gain the line: "Before a publish, run the visual release gate and open the page."
- Acceptance: a sample page from a real baseline and one planted change; Daniel opens it.

## Not in this pack
- Item 3 of the PO proposal: Daniel rates about 20 captures once to become anchors. It needs VG1 shots first. It becomes a `Needs Human` card after VG1.

## Test plan
- L1: specs for the diff and the judge input path (`lune run tests/run` filters, or a Node self-test for `.mjs`).
- L3: one Studio run that makes a baseline and a second set, under the lock.
- Evidence files in `docs/reviews/visual-release-gate-*`.
