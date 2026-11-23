# Card pack: Judge v2: measured lines by script, perceptual lines pairwise against anchors, calibrated
Slug: ui-judge-v2 · Trends brief: n/a (process) · Date: 2026-11-08
Requirements: R-0042
Lane: Standard · Product lane: process · Risk: normal (no game code, no Studio, no data or payout code)

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criteria and checks (from the ledger) |
|---|---|---|
| R-0042 | "the judge being unreliable seems like a serious issue. How do we improve the judge's ability to assess data?" | (1) Measured rubric lines are checked by a script, not by a model: one command exports every frame of an HTML mockup (all surfaces, devices and states) as a 1:1 PNG and writes a pass/fail audit of overlap, off-centre, clipped, text under 16 px, tap target under 44 px, contrast under 4.5:1, gaps off the scale and screen/field share from the browser's own layout numbers, exiting non-zero on any failure (check: `node scripts/mockjudge/run.mjs docs/ui/<mockup>.html` on the four mockups in docs/ui and on the planted-defect page (it must fail the planted page and report each planted defect by name)); (2) Perceptual rubric lines are judged pairwise against anchor frames (the approved arcade mockup, the wheel reveal, the Thin Ice reference) by three independent judges in both orders, on yes/no checklist questions that quote pixel evidence, with the median as the score; the protocol is written down and every line of both rubrics is tagged M (script) or J (judged) (check: docs/product/judge-v2.md exists; a Lune spec asserts every line of docs/product/hangout-ui-rubric.md and docs/product/arcade-retro-rubric.md is tagged M or J and every M line names a script rule (`lune run tests/run judgerubric`)); (3) The judge protocol is calibrated: from a known-good frame the suite makes variants each with one planted defect (an overlap, an icon 6 px off-centre, 12 px text, a 36 px tap target, a flat button, a button with no label) and the protocol catches every planted defect and does not fail the good frame; the numbers are recorded (check: docs/reviews/judge-v2-calibration.md with caught/missed per planted defect, false-fail on the good frame and the judge count; re-runnable with the command in docs/product/judge-v2.md) |

## Why (the evidence)
The Haiku judge of 2026-11-04 to 2026-11-08 scored mockups in an 800x270 browser pane from downscaled screenshots, misread sizes by eye (called a 288 px board "30 percent of the view", reported an 88 px button that measures 140 px), scored 1 to 10 without an anchor, and its scores did not follow fixes (`docs/reviews/ui-window-family-mockup-judge.md`, `ui-board-games-arcade-family-mockup-judge.md`, `arcade-retro-judge-4.md`). Research (pairwise comparison beats absolute scoring; swap the order and hide an anchor to catch position bias; no benchmark shows reliable pixel measurement by a vision model): MLLM-as-a-Judge (proceedings.mlr.press/v235/chen24h.html), WebDevJudge (ICLR 2026), Looks Right Works Right (arxiv 2607.28645), MLLM as a UI Judge (arxiv 2510.08783).

## Design
1. **Script `scripts/mockjudge/run.mjs`** (Node 24, no dependency: Node has a global WebSocket, so drive headless Chrome at `C:/Program Files/Google/Chrome/Application/chrome.exe` over the DevTools protocol; `--headless=new --remote-debugging-port=0 --allow-file-access-from-files`). Input: an HTML mockup. It enumerates every frame the mockup offers (the mockups here are interactive: tabs for surfaces, buttons for devices and states; find them by the page's own controls or by a small convention the script documents, for example elements with `data-frame`; the four current mockups were written without it, so support their controls: read each mockup's script and handle it, or add the `data-frame` attribute to the four mockups only if the mockup agents have finished: check `git log docs/ui` and ask the PO). For each frame: `Page.captureScreenshot` with a clip of the frame element at device pixel ratio 1 into `<out>/<frame>.png`, and a measurement pass in page context (getBoundingClientRect, getComputedStyle, text size, contrast of text colour against the real background colour behind it, tab targets) writing `<out>/audit.json` and a readable `audit.md`. Rules: M1 overlap (pairs of visible boxes whose rects intersect, minus elements marked `data-layer`), M2 off-centre (icon, number or label vs its container centre, more than 1 px), M3 clipped or outside its container, M4 text under 16 px, M5 tap target under 44 px on either axis, M6 contrast under 4.5:1 (text over a plain colour; over an image or gradient report UNKNOWN, not pass), M7 gaps off the 4/8/12/16/24 scale between siblings, M8 screen and field share (Daniel's two measures: lit screen share of the view 85 percent or more; field 85 percent or more of the shorter side, where a mockup marks `data-field` and `data-screen`). Exit 1 on any FAIL.
2. **Rubric tags.** In `docs/product/hangout-ui-rubric.md` (H1 to H12) and `docs/product/arcade-retro-rubric.md` (A1 to A15) tag each line [M] (decided by the script rules above: name which M rule) or [J] (judged). Measured examples: overlap, centring, sizes, gaps, contrast, share. Judged: pop, hierarchy, same game, child test, complete, retro read.
3. **Protocol `docs/product/judge-v2.md`.** Perceptual [J] lines only. Each frame is compared with an anchor frame of the same kind (the approved arcade mockup frame, the wheel reveal, the Thin Ice reference `docs/ui/references/thin-ice-arcade-ui.jpg`) in both orders (frame first, anchor first); three independent Sonnet judges (not Haiku) read the 1:1 PNG files (never the pane); each answers concrete yes/no checklist questions per line (for example "list every button with no visible label"; "does the eye land on one hero first: name it") and must quote pixel evidence (coordinates in the PNG); the line score is the median; a line is 8 or more only if the frame is judged at least as good as the anchor on that line in both orders. Give the judge the audit numbers as facts so it never estimates a size. Also record how to use it in a design loop (fix by audit failures first, then judged lines).
4. **Calibration.** A script (`scripts/mockjudge/plant.mjs`) takes a known-good frame (pick one frame that passes the audit) and writes variants with one planted defect each: overlap, an icon 6 px off-centre, 12 px text, a 36 px tap target, a flat button (no bevel or shadow), a button with no label. `docs/reviews/judge-v2-calibration.md` records, per planted defect, whether the script and/or the judged protocol caught it, whether the good frame was wrongly failed, and the judge count. Passing = every planted defect caught, the good frame not failed. Run it; if a defect is missed fix the protocol or the checklist and rerun (at most 3 rounds), and write what is still missed.
5. **Spec.** `tests/specs/judgerubric.spec.luau`: every rubric line has a tag, every [M] line names a rule M1 to M8 that `scripts/mockjudge/run.mjs` implements (read the file as text), and `docs/product/judge-v2.md` exists. Follow the spec conventions in `docs/testing.md`.

## Preferences and lessons applied
- **Daniel is asked in the chat,** with options and a recommendation first, and the answer is recorded. Not in a card pack, a report or a checklist.
- **Token cost matters a lot.** Fresh session per milestone or about 250k tokens (PO: 150k); batch tool calls; `studio-lock.py acquire --wait`, never a polling loop; Grep or line ranges, not whole big files; Sonnet by default, Opus only for Risk high; agents return at most 15 lines and write the rest to a file.
- **One writer per file, one Studio user.** Claim before editing (`scripts/agent-claims.py`), commit through `commit-lock.py run <owner> -- ... -- <paths>`, stage by path, never `git add -A`, amend, stash, reset, rebase or push. `git ls-files | grep -i <name>` before creating a module.
- **Studio:** read `docs/studio-gotchas.md` first; take the lock for one stretch of at most 5 minutes; never `require` `Shared.Net` from the server datamodel.
- **Scripts on Windows:** write multi-line Python or Luau with the Write tool, open files with `encoding="utf-8"`, keep CRLF.
- **When Daniel flags something that looked wrong,** the same session adds a row to `docs/quality-lessons.md` with a check that exists, and the brief names the lessons that apply.
- **Close-out:** every outstanding item becomes its own Backlog card before a session ends; Daniel's own tasks are `Daniel: <task>` cards with numbered steps and a "Done when" line in the first comment. Trello writes happen only under that rule or when Daniel asks.
- **UI mockups pass a judge before Daniel sees them (2026-11-04).** The PO builds a rubric from his feedback (`docs/product/arcade-retro-rubric.md` for the arcade), an independent Haiku subagent scores every game 1 to 10 on every line, and design repeats until every line is 8 or more. The PO also renders every frame itself first. Daniel then reviews.
- **Done means verified.** A requirement is `verified` only when the verifier lane attaches evidence; "a session said so" is `built`.

Lessons: 2026-11-04 "UI mockups pass a judge before Daniel sees them" (this ticket makes the judge reliable); the 2026-11-08 judge failures above.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-08 |
| Approved by Daniel (chat 2026-11-08: "okay, let's try it your way") | [x] 2026-11-08 |
| Built (commit hash) | [x] 2026-11-08, commit subject "Build judge v2 ..." (`git log --grep "judge v2"`) |
| Code review (docs/reviews/ui-judge-v2-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `scripts/mockjudge/run.mjs`, `scripts/mockjudge/plant.mjs`, `scripts/mockjudge/README.md` (new; the folder name is free: checked with git ls-files)
- `docs/product/judge-v2.md` (new), `docs/reviews/judge-v2-calibration.md` (new), `docs/product/hangout-ui-rubric.md`, `docs/product/arcade-retro-rubric.md` (tags)
- `tests/specs/judgerubric.spec.luau` (new)
- Does NOT touch `docs/ui/*.html` (four design agents are editing them right now) or any game file.

## Acceptance criteria
1. [spec] Script `run.mjs` exports every frame as a 1:1 PNG and writes the M1 to M8 audit with a non-zero exit on failure; it fails the planted-defect page and passes a known-good frame.
2. [spec] Both rubrics tagged; `judgerubric` spec passes.
3. [process] `docs/product/judge-v2.md` describes the pairwise, anchored, three-judge, swapped-order protocol with the audit numbers given to the judge as facts.
4. [process] Calibration run recorded: every planted defect caught, the good frame not failed.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 | L1 (Node) | `node scripts/mockjudge/run.mjs <planted page>` exits 1 and names each defect; on the good frame exits 0; on `docs/ui/ui-window-family.html` runs and writes PNGs and audit.json | docs/reviews/judge-v2-calibration.md | [x] |
| 2 | L1 | `lune run tests/run judgerubric` | spec output (181 checks, 0 failed) | [x] |
| 3 | doc | read `docs/product/judge-v2.md` | n/a | [x] |
| 4 | L1 + judge | calibration run | docs/reviews/judge-v2-calibration.md | [x] |

## Hand-off
- Done: judge v2 built and committed (subject "Build judge v2 ..."): `scripts/mockjudge/` (`run.mjs` frame export and M1 to M8 audit, `plant.mjs`, `brief.mjs`, `aggregate.mjs`, `checklist.json`, `fixtures/good.html`, README), both rubrics tagged [M]/[J], `docs/product/judge-v2.md`, `tests/specs/judgerubric.spec.luau` (181 checks), calibration in `docs/reviews/judge-v2-calibration.md` (round 1: 7 of 7 measurable defects caught by the script, flat button 6/6 on H5 and no-label 6/6 on H6 by 18 Sonnet judgments, good frame not failed). Build notes: `docs/reviews/ui-judge-v2-build.md`.
- Unverified: judge behaviour on the arcade rubric and anchor (not calibrated); text over images stays UNKNOWN (M6); the four mockups were audited while the design agents were still editing them, so their numbers are a first-run snapshot. Code review and the verifier lane have not run.
- Files held: none, released.
- Next session needs: the PO re-judges the four mockups with v2 (`node scripts/mockjudge/run.mjs docs/ui/<mockup>.html`, then `docs/product/judge-v2.md` section 2); read `docs/reviews/ui-judge-v2-build.md` for the attributes the mockups need and the decisions left open (the pass gate).
- Outstanding items: names in `docs/reviews/ui-judge-v2-build.md` ("Outstanding items", 8 entries); the PO logs them as Backlog cards.

## Verdict
ready to approve (approved). After the build the PO re-judges the four mockups with v2 (docs/ui/ui-window-family.html, ui-art-and-content.html, ui-board-games-arcade-family.html, ui-arcade-followups.html).

## Offline wave 2026-11-23 (owner offline-tools; report docs/reviews/offline-tooling-docs-build.md)
- Done: M4 and M6 read svg text and field text; M9 sibling parity (H3 is now [M] M9); identical `data-skip` marks count once, pinned in `selftest.mjs`; `plant.mjs` plants 17 defects (svg and field text, sibling parity) and probes the SIGINT and SIGTERM cleanup; `scripts/check.sh` runs `plant.mjs --quick` on every commit; `aggregate.json` regenerated for passScore 6.
- Still open: a calibration round for the arcade rubric; the pass gate for [J] lines; the lean `mockjudge` agent cost is not measured.
