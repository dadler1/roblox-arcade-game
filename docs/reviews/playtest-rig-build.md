# Playtest rig: build report (R-0054, ticket playtest-rig)

Builder session `playtest-rig`, 2026-11-17. Pack: `docs/cards/playtest-rig.md` (approved by Daniel in chat 2026-11-18 with the three decisions recorded there). Sample runs and what they showed: `docs/reviews/playtest-rig-sample-run.md`, files in `docs/reviews/playtest-rig/`. The commits are listed at the end.

## What was built, against the pack's phases

| Phase | Built | Departure from the pack and why |
| --- | --- | --- |
| P1 motion capture | `scripts/studio/motion.luau` (Client, MODE start / read / stop), `scripts/rig/motion-collect.py` and the receiver's `/motion/finish` (frame collector), `scripts/studio/motion-sheet.mjs` (strip and sheet, `--selftest`), `ui-reviewer` rubric row RM, sample in `docs/reviews/playtest-rig-motion-sample/` | **The frame source is neither (a) nor (b) of decision 1 but a third route found by the spike:** `CaptureService:CaptureScreenshot` called every 0.06 s without waiting (overlapping calls) gives real pixels of the game view at **15 fps**; a script cannot read the picture (`CreateEditableImageAsync` refuses an `rbxtemp://` id), so the engine's own PNG (`%LOCALAPPDATA%\Roblox\tmp-capture-storage`) is copied by the host. No EditableImage, no POST of frames, no window dependence, no input, dev-only (it is a Studio MCP script, not game code). Lag 0.11 s, measured against an on-screen clock |
| P2 L5 | `tests/scenarios/rig_l5.scenario.luau` (2, 3, 4 fake players, six steps, 163 checks, mutation-checked), `tests/adapters/rig_l5.luau` (one real client: join, listen, sit, leave, results, console; the tournament uses the rehearsal's own phases) | Per decision 2 (a): the MCP cannot start the local server with more clients (spike recorded in `docs/studio-gotchas.md`). The fakes scenario is a scenario file, not a spec, because the scenario kit runs from `tests/scenarios/`; `docs/testing.md` L5 row and a section are changed |
| P3 bot | `tests/adapters/rig_bot.luau`, `rig_common.luau` (seed model, five detectors, findings format, 191 checks in `tests/specs/rig.spec.luau`) | The loop runs in a Client thread and reaches the dev hooks through a `RbxtestRig` RemoteFunction made by `bot_open` in the playtest copy. It does not press the real Sit prompt, click Goals or Gift, walk, or play arcade games for real (inputs are noise); the report says so |
| P4 runner | `scripts/rig/run.py` (start, tick, ingest, finish, rebuild, status, `--selftest`), `priority.ps1`, `sync-check.luau`, `install.luau`, `README.md`, `.claude/skills/playtest-rig/SKILL.md`, one-page `report.md`, `bot-report.md` / `.json` | **The playtest datamodels cannot use HTTP in this Studio setup** ("Assistant HTTP permissions are not configured"; only Edit may call the receiver), so no phase can post its part. Every phase answer carries its part as a `PART ... <json>` line (`Rig.run` wraps `rt.post`) and `run.py ingest` files saved answers. The rehearsal's own posting is affected the same way |
| P5 docs | `docs/testing.md` (L5 row, Motion capture, L5 and the playtest rig), `docs/studio-gotchas.md`, `scripts/studio/README.md`, `tools/rbxtest/README.md`, `scripts/rig/README.md`, `docs/product/verifier-brief.md` (one line) | no lessons row (Daniel flagged nothing) |

Dev hooks: one new command, `("botstate")` in `src/server/DevCommands.luau` (read-only JSON), behind the existing `IsStudio` gate; `tests/specs/devcommands_gate.spec.luau` runs every command (all 36) with `IsStudio` false and expects the refusal, checks `start` makes no hook, and fails when a function is added to the module outside the `commands` table (mutation: an added `DevCommands.rogue` made it fail). `git diff --stat -- src/` for the whole ticket is `src/server/DevCommands.luau` only, about 26 added lines. No remote, no service, no change to `StationService`, `TicketService`, `DataService`, `ShopService`.

## Acceptance criteria

| AC | Status | Evidence |
| --- | --- | --- |
| AC1 strip and sheet at 10 fps or more of real pixels | built and measured: 15.0 to 15.1 fps | `docs/reviews/playtest-rig-motion-sample/`, `motion-sheet.mjs --selftest` ok |
| AC2 recorded sample and the rubric row | done (Shop window, wheel reveal; row RM in `ui-reviewer.md`) | the sample README |
| AC3 2 to 4 players, six steps, server state | done on the fakes (163 checks) plus one real client (32 checks); **not** several real clients (decision 2) | `docs/reviews/playtest-rig/l5/report.md`, `lune run tests/run rig_l5` |
| AC4 testing.md L5 row | done, with what L5 does not cover | `docs/testing.md` |
| AC5 bot over 5 seeds, zero crashes, one report with screenshots | done: 5 seeds, 0 crashes, 3 findings, 3 screenshots opened; the same seed gives the same plan (spec) | `docs/reviews/playtest-rig/bot/` |
| AC6 detectors proven | in Lune for all five; in Studio only the console and world detectors fired on real faults (the empty banner was missed, the detector floor was lowered afterwards and is unproven in Studio) | `tests/specs/rig.spec.luau`, sample-run doc |
| AC7 one command per suite, 5-minute stretches, BelowNormal, no computer-use, one-page report | done: stretches 41 s, 56 s, 4 min 6 s; BelowNormal read back in every report; the report is one page. "One command" is the runner plus the skill (Python cannot call the MCP) | the three `report.md` |
| AC8 sample run with a game open, Daniel's word | **not done**: needs Daniel's word | |
| AC9 dev commands refuse outside Studio; nothing else under `src/` | done | `devcommands_gate.spec`, `git diff --stat -- src/` |

## Unverified or open (each is a follow-up for the PO, none was written to Trello)

1. AC8: Daniel's word that a stretch ran without a visible hitch while he games.
2. The HTTP permission: with the playtest datamodels allowed to call `127.0.0.1:34891` the parts would file themselves (and the rehearsal's reports too); today answers are saved and ingested by hand.
3. The empty-panel detector's new 50 px floor and the new station-list and stand-up code in the bot were not run in Studio after the last change (Lune: 191 rig checks, full `check.sh` green).
4. Three findings for the owners: the empty banner under the top bar and the `UI.luau` line 774 re-entrancy error (bot-1-1, bot-4-1), no FizzFloat station on the server (bot-5-1), and, from the sample, the wheel reveal card cut by the right edge at 626 x 744 (a lead for the device matrix).
5. The motion recording is a Studio-side script pasted in (loadstring is off in a playtest): about 60 lines of paste per recording. Moving it into the installed kit would need the permission above or a new install step.
6. `priority.ps1` slip: a `RobloxPlayerBeta` process was lowered to BelowNormal for a few seconds and put back to Normal (previous value unknown), then the script was restricted to Studio.

## Commits

`1686f29` P1 motion capture; `66c960a` P2 and P3 (fakes scenario, adapters, detectors, botstate, gate spec); `b3a5aba` P4 runner and bot fixes; the P5 commit (docs, sample files, the last adapter fixes) follows.
