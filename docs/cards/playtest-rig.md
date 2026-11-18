# Card pack: Playtest rig (motion capture, multi-client harness, bot player, one-command run)
Slug: playtest-rig · Trends brief: current (review by 2026-12-31) · Date: 2026-11-17
Requirements: R-0054
Lane: Standard · Product lane: process · Risk: normal

Tooling only: no player-visible change. Lane is Standard (new Luau and Python logic, a few dev-only commands). Risk is normal because no remote, payout, DataService, ShopService or receipt path changes; the only game-side code is dev commands behind the existing `RunService:IsStudio()` gate (see "Dev-only hooks").

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0054 | "how can we give you more in depth capabilities so you can thoroughly playtest the game yourself? [...] unfortunately i do not have a second machine. if these changes will help you work more effectively and allow me to be more hands-off, you should work on those." | the four criteria below, copied from the ledger, unchanged |

Ledger criteria (verbatim):
1. "A motion-capture tool records the Studio client at 10 frames a second or more for a set time and writes a frame strip and contact sheet that a reviewer can open, so shimmer, reveals, doors and toasts can be judged as motion, not one still". Check: "`scripts/studio/` tool plus a recorded sample of a known animation filed under docs/reviews; the `ui-reviewer` rubric uses it for motion rows (lessons row 2026-11-14)"
2. "A multi-client harness runs 2 to 4 players in Studio's local server from one command (join, sit at a station, play a match, results, leave, a tournament) and asserts server state, filing a pass/fail table (layer L5 of docs/testing.md)". Check: "the harness run report; `docs/testing.md` L5 row changed from 'not yet' to a working layer"
3. "A bot player plays whole loops hands-off (walk, sit, play, win, spin, goals, gift) across several seeds and reports errors, stuck or softlocked states, empty panels and off-centre elements in one file". Check: "the bot run report over at least 5 seeds with zero crashes; the report lists each finding with a screenshot path"
4. "All of the above run in one command, in Studio stretches of at most 5 minutes, at Studio BelowNormal priority and with no computer-use input, so Daniel can game on the same machine; each run writes a short report he can read". Check: "the run scripts set priority and use only the Studio MCP and scripts; a sample run done while a game is open without a visible hitch (Daniel's word)"

## Preferences and lessons applied
Brief slice (process lane, pasted):
- Finish what is open before new major features (Daniel, 2026-11-18): lifted by Daniel for this tooling (ledger note on R-0054); nothing else rides on it.
- Daniel is asked in the chat, with options and a recommendation first; the answer is recorded. The three decisions below are for the chat, not for this file.
- Token cost matters: batched calls, `studio-lock.py acquire --wait`, never a polling loop, Grep or line ranges, Sonnet by default, agents return at most 15 lines.
- One writer per file, one Studio user. Claim before editing, commit through `commit-lock.py run`, stage by path, never `git add -A`, amend, stash, reset, rebase or push. `git ls-files | grep -i <name>` before creating a module.
- Studio: read `docs/studio-gotchas.md`; lock for one stretch of at most 5 minutes; never `require` `Shared.Net` from the server datamodel.
- Scripts on Windows: Write tool for multi-line Python or Luau, `encoding="utf-8"`, keep CRLF.
- Done means verified: only the verifier lane sets `verified`, with evidence.
- A live bug starts with a sync check (`studio-hashes.luau`, `compare-hashes.py`, expect `0 differ`): every run of the rig starts with it.

Lessons:
- 2026-11-14 "(a request to close the gap: Claude's playtests could read state and take single screenshots but could not see motion)": a motion beat is not checked by one screenshot; say what the strip cannot prove.
- 2026-11-14 "when u run up to the mogging NPCs ... nothing happens" (R-0021): a test on git proves nothing about the place; the run starts with the sync check.
- 2026-11-18 "there are a lot of issues with the UI having off-center elements. These things are easily detectible if you were to just review a screenshot of the game": the bot's findings carry screenshots and the report's reader opens them; measured numbers do not replace looking.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-18 in chat: frames come from an in-game grab (EditableImage at about 10 fps posted to the local receiver, dev-only, gated off in the published game); multi-player is tested with the Lune fakes (L2) plus one real Studio client and criterion 2 is reworded to match (fully hands-off, no Start press); Studio stays on Daniel's second monitor at BelowNormal in stretches of at most 5 minutes, and the PO asks in chat before any heavier run |
| Built (commit hash) | [x] 1686f29 (P1), 66c960a (P2, P3), b3a5aba (P4), and the P5 commit (docs, samples, last fixes); `docs/reviews/playtest-rig-build.md` |
| Code review (docs/reviews/playtest-rig-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | n/a |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## What exists today (checked in the repo, 2026-11-17) and what the Studio MCP allows
Reused, not rebuilt:
- **Filmstrip already exists** (`scripts/studio/filmstrip.luau`, `filmstrip-sheet.mjs`, `docs/testing.md` "Filmstrips", `docs/reviews/filmstrip-example/`): a 10 Hz text trace (measured 0.110 s per sample) plus `screen_capture` stills at one frame per **0.5 to 1.1 s, mean 0.84 s**, and the first frame of a beat is at least 0.7 s late (`docs/studio-gotchas.md`). P1 extends it; it does not start again.
- **Rehearsal** (`tests/adapters/rehearsal.luau`, `tools/rbxtest/studio/*`, the `studio-rehearsal` skill): phases `prepare`, `boot`, `world`, `client_world`, `living`, `regulars_press`, `stations`, `mog_start`, `aura_checks`, `mog_beats`, `aura_return`, `tournament_start`, `tournament_wait`, console audits, `restore`, `finish`, plus `tools/rbxtest/python/report-receiver.py` (port 34891, files `reports/<date>/<run>/`) and the kit install trick for Server and Client datamodels. The rig reuses the bootstrap, the receiver, the report merge and `report.md`.
- **DevCommands** (`src/server/DevCommands.luau`, `game.ServerStorage.DevCommands:Invoke(...)`): `seat` (calls `StationService.sitAt`), `stand`, `teleport`, `tickets`, `pool`, `mog`, `aura`, `tournament` (`"auto"`), `regulars`, `gift`, `quest`, `boardScore`, `hint`, `menu`, `wheelresult`, `resetProfile`, `state`, `profile`, `grant`, `events`, `receipt`, `shot`. Most take an optional Player argument (`pickPlayer(...)` falls back to the first player): that is the hook for 2 to 4 players.
- **Gate:** `DevCommands.run` and `DevCommands.start` return at once unless `RunService:IsStudio()`; no hook exists in a live server.
- **L2 fakes** (`tools/rbxtest/lune/fakes/player.luau`, `tests/scenarios/`) already run many fake players on the server logic in Lune; the rig adds the engine layer, not a duplicate.

What the Studio MCP can and cannot do (from `docs/studio-gotchas.md` and the filmstrip measurements; items marked SPIKE were not measured and are the first job of their phase):
- `screen_capture` takes a `capture_id`, returns one JPG of the Studio viewport, calls run one at a time and **do not overlap a yielding `execute_luau`**. Ceiling by this route: about **1.2 frames a second** (0.84 s mean). Ten frames a second through `screen_capture` is not reachable; this pack does not pretend otherwise.
- `execute_luau` returns only its first value; Client datamodel calls time out near 60 s, so long work runs in a `task.spawn` thread that stores its result in an instance (the filmstrip and `living` already do this).
- Local server with 2 to 4 players: SPIKE. Whether `start_stop_play` can start the Test tab's local server, and whether `list_roblox_studios` or `execute_luau` can address each client datamodel, is not documented in this repo. P2 starts by testing it and records the answer in `docs/studio-gotchas.md` either way.

## Plan by phase
Studio minutes are per phase and each stretch is at most 5 minutes with the lock held; no phase needs computer-use input (no mouse, no keys, no window focus).

| Phase | What | New vs extended | Studio need |
|---|---|---|---|
| P1 Motion capture | `scripts/studio/motion.luau` (Client datamodel, MODE start / read / stop) and `scripts/studio/motion-sheet.mjs`. Records for N seconds into `reports/<date>/<run>/motion/<beat>/` and writes a frame strip PNG and a contact sheet. Frame source in order of preference (decision 1): (a) in-engine grab of the Client view into an `EditableImage` (`CaptureService`/`AssetService`) read with `ReadPixels` and posted to the receiver at 10 to 15 fps; (b) a host-side window grab of the Studio window with ffmpeg or Windows Graphics Capture, started by the runner (not input); (c) last resort: the 10 Hz trace drawn as a wireframe strip (named UI rectangles, alpha, position per sample) next to real `screen_capture` stills at about 1 fps. The receiver gains a `/frame` and `/motion/finish` route. A recorded sample of a known animation (the daily-gift or wheel reveal, the shop window opening, the mog cutscene) is filed under `docs/reviews/playtest-rig-motion-sample/` with a README saying what it showed and missed. The `ui-reviewer` rubric (`.claude/agents/ui-reviewer.md`) gets a motion row that cites the strip. | extended: `filmstrip.luau` trace code and `filmstrip-sheet.mjs` layout are reused as the strip's timeline; new: the frame source, the receiver routes, the strip builder | spike 3 min (does (a) work in a playtest Client, frames per second, size); sample record 3 min. One stretch each |
| P2 Multi-client harness (L5) | Spike first: can the MCP start Studio's local server with 2 to 4 players and run `execute_luau` per client? If yes: `tests/adapters/rig_l5.luau` with phases `l5_join` (N players present, profiles reset through `("resetProfile", player)`), `l5_sit` (each sits a different station through the real prompt handler: `StationService.sitAt` via `("seat", name, idx, player)`), `l5_match` (a two-seat game played to results), `l5_results` (each player's payout and ticket change asserted on the server), `l5_leave` (one leaves mid-match: the other is finished cleanly, no orphan seat), `l5_tournament` (the rehearsal's `("tournament","auto")` with 4 real players), `l5_console` (the existing console allowlist per datamodel). Asserts are server state through DevCommands (`("state")`, `("profile")`), never screenshots. Fallback if the MCP cannot drive clients (decision 2). | extended: bootstrap, kit install, receiver, console audit, `tournament_*` and `mog_*` bodies are reused; new: the multi-player drivers and asserts, the `("seat", ...)` Player argument checked | spike 4 min; first full run 5 min (split in two stretches if over) |
| P3 Bot player | `tests/adapters/rig_bot.luau`: a per-seed loop run in the Server datamodel that uses real paths where they exist and dev hooks only to skip waiting. One loop = spawn, `teleport` to a station (or walk with `Humanoid:MoveTo` and the nav graph from `tools/rbxtest/studio/nav.luau`), sit (real Sit prompt handler first, `("seat", ...)` if it fails and the failure is filed as a finding), play (arcade inputs fired from the Client datamodel through the real remotes with seed-derived noise; turn-based games through `Games/TurnGame` inputs; `("mog","win")` for a battle), results, `wheelspin` through the real remote, open the goals panel (`("menu","goals")`) and claim, claim the gift (`("gift")`), stand. The seed fixes station order, game choice, input timing and the profile start (new, mid, rich). Detectors run after every step: console errors and warnings (allowlist), no progress for 20 s (stuck), the player not moving or not seated when expected (softlock), a visible panel with no text or no children (empty panel), and the off-centre check from `scripts/studio/measure-ui.luau` and `overlap-audit.luau` (centre of a child against its parent, overlaps, clipped text); each finding takes one `screen_capture` named `bot-<seed>-<n>.jpg`. All findings go to one `bot-report.md` and `bot-report.json`. | extended: `nav.luau`, `uicheck.luau`, `overlap.luau`, `console.luau`, the DevCommands above; new: the loop driver, the seed model, the detectors' wiring, the report | 5 seeds of about 45 s each plus screenshots: two stretches of about 4 minutes |
| P4 One-command runner | `scripts/rig/run.py <suite>` (suites: `motion`, `l5`, `bot`, `all`; `all` runs them as separate Studio stretches) and `.claude/skills/playtest-rig/SKILL.md`. The script: takes the lock (`studio-lock.py acquire <owner> --wait 600`), runs the sync check (`studio-hashes.luau` plus `compare-hashes.py`, stops on a difference), starts the receiver, sets Studio processes to BelowNormal (PowerShell `PriorityClass`, re-applied after each play start because each client is a new process; the script also checks the setting took), prints the short list of MCP calls for the stretch (a Claude session runs them: Python cannot call the MCP, so "one command" is this script plus one skill, about 8 to 12 MCP calls a stretch), watches the 5-minute limit, then merges the report, stops the receiver by PID, resets the device simulator, releases the lock. Report: `reports/<date>/<run>/report.md` (a pass/fail table, the findings with screenshot paths, the frame strips, run time, tool calls, what was not tested) from `tools/rbxtest/templates/report.md`, at most one page. The verifier lane runs the rig for UI and motion rows, attaches the report path as ledger evidence, and a "motion" row cites the contact sheet. | new: `scripts/rig/` and the skill; extended: the receiver and the report template | sample run 5 min (all phases condensed) with Daniel's game open |
| P5 Docs | `docs/testing.md`: the L5 row ("not yet" becomes "Studio local server, `scripts/rig/run.py l5`" or the fallback wording), the Filmstrips section points at motion capture, a "Playtest rig" section; `scripts/studio/README.md` rows for the new tools; `docs/studio-gotchas.md` records the spike answers; `tools/rbxtest/README.md` lists the new adapters; `docs/product/verifier-brief.md` one line. Lessons row only if Daniel flags something. | extended | none |

Order: P1 spike and P2 spike first (the two unknowns, 7 minutes of Studio in two stretches), then P3 and P4 are built in parallel with P1's tool, P5 last. Phases P1 to P4 can be one builder session each in sequence; they share `scripts/rig/` and `tests/adapters/`, so no two run at once.

## Dev-only hooks and how they are gated
- New code in the place is limited to a few commands in `src/server/DevCommands.luau` (a Player argument added to `seat` and `stand` if missing, `("botstate", player)` returning one JSON line of what a detector needs, `("botstep", ...)` for a seed-driven input where the real remote cannot be called). They live in the `commands` table, so they sit behind the same two gates that exist now: `DevCommands.run` returns "dev commands run in Studio only" and `DevCommands.start` makes no BindableFunction unless `RunService:IsStudio()`. The BindableFunction is in `ServerStorage`, which no client can read.
- No new `Net` remote, no new service and no change to `StationService`, `TicketService`, `DataService` or `ShopService` logic. The bot and the harness call what a player calls.
- A spec (`tests/specs/devcommands_gate.spec.luau`, using the fake `runservice`) runs every new command with `IsStudio` false and expects the refusal string, and a Lune test loads the module and fails if a command is added outside the `commands` table. This is also a row in the test plan.
- The capture and harness scripts are Studio-only files under `scripts/` and `tests/adapters/`, not synced to the place (Rojo maps only `src/`), so they never reach the published game.

## Files this ticket will touch
New:
- `scripts/studio/motion.luau`, `scripts/studio/motion-sheet.mjs`
- `scripts/rig/run.py`, `scripts/rig/priority.ps1`, `scripts/rig/README.md`
- `tests/adapters/rig_l5.luau`, `tests/adapters/rig_bot.luau`, `tests/adapters/rig_common.luau`
- `tests/specs/rig.spec.luau` (pure parts: seeds, report merge, findings format), `tests/specs/devcommands_gate.spec.luau`
- `.claude/skills/playtest-rig/SKILL.md`
- `docs/reviews/playtest-rig-motion-sample/`, `docs/reviews/playtest-rig-sample-run.md`, `docs/reviews/playtest-rig-code.md`
Edited, and shared with other sessions (claim first, commit straight away):
- `docs/testing.md` (L5 row, Filmstrips, new section)
- `tests/adapters/` existing files: `rehearsal.luau` only if a shared helper is lifted into `rig_common.luau` (prefer leaving it alone); `console-allowlist.json` only with a reason; the `adapters.spec` list of adapters
- `tools/rbxtest/python/report-receiver.py` (new routes only; the rehearsal depends on it)
- `src/server/DevCommands.luau` (a hot file; additions at the end of the command list)
- `scripts/studio/README.md`, `docs/studio-gotchas.md`, `tools/rbxtest/README.md`, `.claude/agents/ui-reviewer.md` (one motion row), `docs/product/verifier-brief.md` (one line)
Not touched: `src/shared/Config.luau`, `Icons.luau`, `Catalog.luau`, `docs/design.md`, `docs/product/ledger.json` (the PO owns it), Trello.

## Acceptance criteria
Each is tagged [spec] (no UI or economy change here) and mapped to R-0054.
- [spec] AC1, R-0054 (1): the motion tool records the Client for a set time and writes a frame strip and a contact sheet that open in an image viewer, at 10 frames a second or more of real pixels (route a or b), or, if neither route passes the spike and Daniel accepts decision 1, a 10 Hz wireframe trace beside 1 fps stills, said in the sheet's title.
- [spec] AC2, R-0054 (1): a recorded sample of a known animation is filed under `docs/reviews/playtest-rig-motion-sample/` with the achieved frames per second and what the strip missed; the `ui-reviewer` rubric has a motion row that cites it.
- [spec] AC3, R-0054 (2): one run starts 2 to 4 players in Studio's local server and files a pass/fail table covering join, sit, match, results, leave and a tournament, asserted on server state.
- [spec] AC4, R-0054 (2): `docs/testing.md` L5 row reads as a working layer with the run command (or, under the decision 2 fallback, says exactly what L5 covers and what it does not).
- [spec] AC5, R-0054 (3): the bot plays walk, sit, play, win, spin, goals and gift hands-off over at least 5 seeds with zero crashes and files one report listing stuck, softlocked and empty-panel findings and off-centre elements, each with a screenshot path; a seed re-runs the same loop.
- [spec] AC6, R-0054 (3): the bot's detectors are proven: a planted fault for each (a stuck state, an empty panel, an off-centre element, a console error) is reported by the detector, in Lune or in the sample run.
- [spec] AC7, R-0054 (4): one command per suite, each Studio stretch at most 5 minutes, Studio processes at BelowNormal (read back and written to the report), no computer-use tool used, and the run writes a one-page report.
- [spec] AC8, R-0054 (4): a sample run is done while a game is open on the same machine, with Daniel's word that there was no visible hitch (recorded in the pack's hand-off; the verifier cannot decide this one).
- [spec] AC9: every new dev-only command refuses outside Studio, and nothing under `src/` besides `DevCommands.luau` changes.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 strip and sheet build from frames and a trace | L1 | `lune run tests/run rig` (the pure parts: frame-list ordering, strip layout maths) and `node scripts/studio/motion-sheet.mjs --selftest` | `tests/specs/rig.spec.luau` output | todo |
| AC1 frames per second of real pixels | L4 | `scripts/rig/run.py motion` on the sample animation; the header prints frames, seconds and achieved fps | `reports/<date>/<run>/motion/` and `docs/reviews/playtest-rig-motion-sample/` | todo |
| AC2 sample and rubric row | L4 | the sample README, `.claude/agents/ui-reviewer.md` diff | `docs/reviews/playtest-rig-motion-sample/README.md` | todo |
| AC3 local server, 2 to 4 players, six steps | L5 | `scripts/rig/run.py l5 --players 2`, then `--players 4` | `reports/<date>/<run>/report.md` | todo |
| AC3 the same flows on the fakes (so a regression shows without Studio) | L2 | `lune run tests/run --layer L2` (existing tournament and station scenarios stay green) | `check.sh` output | todo |
| AC4 L5 row and docs | L0 | `scripts/check.sh` (docs link check) and a read of `docs/testing.md` | `docs/testing.md` diff | todo |
| AC5 bot over 5 seeds | L5 | `scripts/rig/run.py bot --seeds 1-5` | `reports/<date>/<run>/bot-report.md` and `.json` | todo |
| AC5 same seed gives the same loop | L1 | `lune run tests/run rig` (seed model is pure: the same seed gives the same plan) | `tests/specs/rig.spec.luau` | todo |
| AC6 detectors catch a planted fault | L1, L4 | `rig.spec` feeds each detector a fixture; the sample run plants one fault of each kind in a throwaway playtest (Edit datamodel changes are not saved) | `docs/reviews/playtest-rig-sample-run.md` | todo |
| AC7 priority, 5-minute stretches, no computer-use input | L0, L4 | `scripts/rig/run.py` prints the priority readback and stretch times; a grep of the skill and scripts for `computer-use` finds nothing | `reports/<date>/<run>/report.md` | todo |
| AC7 one-page report | L4 | the sample run's `report.md` | `docs/reviews/playtest-rig-sample-run.md` | todo |
| AC8 no visible hitch while gaming | L6 | a sample run with a game open; Daniel's word | hand-off section | todo |
| AC9 dev commands refuse outside Studio | L1 | `lune run tests/run devcommands_gate` | `tests/specs/devcommands_gate.spec.luau` | todo |
| AC9 nothing else under `src/` changed | L0 | `git diff --stat -- src/` in the code review | `docs/reviews/playtest-rig-code.md` | todo |

## Hand-off
- Done: P1 motion capture at 15 fps of real frames (a third route: overlapped `CaptureService` calls plus a host-side copy of the engine's PNGs), P2 L5 on the fakes (2 to 4 players, 163 checks) and one real client (32 checks), P3 bot over seeds 1 to 5 (0 crashes, 3 findings with screenshots), P4 `scripts/rig/run.py` plus the skill and the one-page report, P5 docs. Sample runs in `docs/reviews/playtest-rig/` and `docs/reviews/playtest-rig-sample-run.md`.
- Unverified: AC8 (Daniel's word on a hitch-free run while gaming); the playtest datamodels cannot use HTTP here, so phase answers are ingested by hand; the empty-panel detector's new 50 px floor and the last bot changes were not re-run in Studio; several real clients (decision 2: the fakes). Details: `docs/reviews/playtest-rig-build.md`.
- Files held: none after the P5 commit.
- Next session needs: this pack, `docs/studio-gotchas.md`, `scripts/studio/filmstrip.luau`, `tests/adapters/rehearsal.luau`
- Outstanding items: allow `127.0.0.1:34891` for playtest datamodels (Daniel, optional); the empty banner and `UI.luau` line 774 re-entrancy error; no FizzFloat station on the server; the wheel reveal card cut at 626 x 744; AC8 hitch word. For the PO to log as cards.

## Verdict
Needs decisions: the design is settled, but two unknowns (a 10 frames a second frame source and Studio's local server under the MCP) decide how much of criteria 1 and 2 can be met, and Daniel's gaming setup decides whether a host-side grab is safe.
1. The existing MCP route tops out near 1.2 frames a second, so 10 fps needs a new in-engine or host-side frame source that has not been tried; the pack makes that the first spike, with a stated fallback.
2. "One command" is one script plus one skill: Python cannot call the Studio MCP, so a Claude session still issues the 8 to 12 MCP calls a stretch that the script lists.
3. No change reaches players: the only game-side code is Studio-gated dev commands, with a spec that proves the gate.

## Daniel to approve
- [ ] Decision 1, how to get 10 fps (see Conflicts).
- [ ] Decision 2, what to do if Studio's local server cannot be driven by the MCP.
- [ ] Decision 3, Studio's window while you game.
- [ ] Order: spikes first, in two Studio stretches of at most 5 minutes, then the build (recommended).

## Conflicts for Daniel
1. **Frame source for 10 fps or more.** Options: (a) in-engine grab to an `EditableImage` and post to the receiver: no window dependence, no input (recommended, try first, the spike takes 3 minutes); (b) host-side grab of the Studio window with ffmpeg or Windows Graphics Capture: 15 to 30 fps but Studio's window must stay un-minimised and visible to the capture; (c) 10 Hz wireframe trace plus about 1 fps real stills: always works but is not 10 fps of pixels, so criterion 1 would read "motion judged from a trace and sparse stills". Recommendation: a, then b, and c only with your agreement to the reduced criterion.
2. **If the MCP cannot drive Studio's local server.** Options: (a) the L5 harness runs the multi-player flows on the L2 fakes in Lune plus one real Studio client for engine facts, and the criterion is reworded to say so (recommended fallback: hands-off, no second machine); (b) you press Start in the Test tab once per L5 run (not hands-off); (c) launch Studio instances from the command line, which is unverified and may need focus. Recommendation: a if the spike fails.
3. **Studio's window while you game.** Studio draws nothing when minimised and an occluded window may throttle, so a capture can go blank behind a full-screen game. Options: run your game borderless windowed with Studio on its own virtual desktop or a corner of the screen (recommended; the rig checks the viewport is drawing and aborts the stretch, never focusing a window, if it is not), or tell the PO when you are gaming and it holds the rig until you are done.

## Card spec
Not applicable: a process ticket written directly from R-0054; the phase table above is the spec.

## UI brief
no UI change (the rig only reads the UI).

## Economy check
no economy change.

## Proposed docs/design.md changes
none.

## Trello description (paste-ready, under 15 lines)
Playtest rig (R-0054): tooling so the PO can playtest deeply without a second machine or Daniel's attention.
P1 motion capture (10 fps or more, strip and contact sheet; extends the filmstrip). P2 multi-client L5 harness (2 to 4 players). P3 bot player over 5 or more seeds, one findings report. P4 one command per suite, Studio stretches of at most 5 minutes, BelowNormal, no computer-use input. P5 docs.
Risk normal; dev hooks are Studio-gated, with a spec.
Open: 10 fps frame source, local-server fallback, Studio window while gaming.
Pack: docs/cards/playtest-rig.md
