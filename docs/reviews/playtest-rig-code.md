## Code review: playtest rig, R-0054 (1686f29, 66c960a, b3a5aba, 21ca42d) (review)
Lane: process/tooling · Risk: normal (it touches `src/server/DevCommands.luau`, so the security checks were run) · Trends brief: current (review by 2026-12-31); it changed nothing here, no player-facing remote or paid path is touched.

**Verdict: READY.** No Blocker, no Major. Four Minors and five outstanding items. Criteria 1 and 2 are met (2 as reworded), 3 is partly met, 4 is partly met with "one command" not met and the hitch test unproven. Wording the claims honestly is the builder's job in the pack; the build note already does most of it.

**Checks** `scripts/check.sh --summary`: 217634 checks, 0 failed, 166 spec files, all passed. The gate and rig specs ran inside it (a combined filter is refused by the runner, so I did not run them separately).

## 1. Safety of the published game (all clear)
- `git diff --stat 1686f29^..21ca42d -- src` is `src/server/DevCommands.luau`, +26 lines. No remote, service, DataStore, HttpService call or EditableImage/CaptureService use was added under `src/` (Grep of `src` for EditableImage, CaptureService, RbxtestRig, 127.0.0.1, PostAsync, RequestAsync: no hit). The existing `HttpService` use in DevCommands is `JSONEncode` only.
- `botstate` (`DevCommands.luau:807-830`) is a plain entry in the `commands` table, read-only. It is reached only through `DevCommands.run`, which returns the refusal when `not RunService:IsStudio()` (`DevCommands.luau:834`). `start()` makes no BindableFunction outside Studio (`:844`) and the hook is in ServerStorage, so no client reaches it.
- `tests/specs/devcommands_gate.spec.luau` proves it: it loads the real module with `isStudio=false`, runs every command found by a source scan (36) plus an unknown name, expects the refusal for each, checks no ticket moved and no hook exists, and runs the same module with `isStudio=true` so the test is not vacuous. A structure test fails if a new `DevCommands.x` function or assignment appears outside the table. It passes in `check.sh`.
- Rojo: `default.project.json` maps only `src/shared`, `src/server`, `src/client`. `tests/`, `scripts/` and `tools/` (the whole rig, the receiver, the motion script) are not synced and cannot ship.
- Frame grab: there is no EditableImage or POST of frames. `scripts/studio/motion.luau` is a Studio `execute_luau` script (CaptureService, a StringValue, a calibration ScreenGui), not game code; the PNGs are copied by the host from Studio's capture folder.
- The `RbxtestRig` RemoteFunction (`tests/adapters/rig_bot.luau:86`) is created by a server snippet run through `execute_luau` in a Studio playtest copy, destroyed by `bot_close` (`:149`) and never in `src/`. Its relay only forwards names in `ALLOWED_DEV` (`:29-43`).
- Nothing the rig does can run in a live server: HttpService calls (install, sync-check, receiver) are Studio Edit `execute_luau` only.

## Findings
| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `scripts/rig/install.luau:1-8` (no guard), `docs/launch-checklist.md` (no mention) | The kit (`ReplicatedStorage.RbxtestKit`: rig adapters, the receiver URL) is installed into the Edit datamodel and the only protection against saving it is a comment and a run.py reminder. | Daniel saves or publishes while a stretch was interrupted: inert ModuleScripts ship in the live place (no remote, nothing requires them, but it is junk and a leak of the dev port). | Add a line to `docs/launch-checklist.md` ("no `ReplicatedStorage.RbxtestKit`"), and make `run.py finish` / `status` print a warning when the last stretch has no `kit removed` answer. |
| Minor | `tests/adapters/rig_bot.luau:86-104` | The relay never checks `RunService:IsStudio()`; its safety is only that the hook it indexes (`ServerStorage.DevCommands`) exists in Studio only. It also relays to `ALLOWED_DEV` (`resetProfile`, `tickets`, `forceRarity`) for any client that calls it, not just the bot. | In a playtest with a second client, that client could reset or fund the profile. Studio only, so no live exposure. | Add `if not game:GetService("RunService"):IsStudio() then return end` at the top of `bot_open`, and check `_caller == Players:GetPlayers()[1]`. |
| Minor | `tools/rbxtest/python/report-receiver.py:288-297, 313-317` | The receiver is bound to 127.0.0.1 only (good, `:381`) and file names go through `safe_name` / `os.path.basename` (frame paths are `frame-%04d.png` under `run_dir/motion/<safe beat>`; `/src` is normpath-checked against `ROOT/src`, no traversal). But it checks neither `Host` nor `Origin`, takes bodies up to 200 MB into memory, and `int(Content-Length)` raises on a bad header. | A web page the user opens can POST text/plain to `127.0.0.1:34891/report` or `/venue` and write files under `reports/` / `backups/`, or use DNS rebinding to read `/src` and `/sync`. Only source already in git is exposed; the writes are confined. | Reject requests whose `Host` is not `127.0.0.1:<port>` / `localhost:<port>` and any with an `Origin` header; wrap the length parse; lower `MAX_BYTES` for `/report`. |
| Minor | `tests/specs/devcommands_gate.spec.luau:22-27` | The command scan matches `\nfunction commands.<name>` only. A command added as `commands.foo = function` or `commands["foo"] = ...` is not listed, so it would not be run for refusal. | The gate itself is in `run`, so it would still be refused; only the spec's list is blind to it. | Also scan `\ncommands%.([%w_]+)%s*=` and fail on any match, or iterate `commands` through a test-only export. |

No Blocker or Major was found in the Luau, Python or JS.

## 2. Honesty of the claims (acceptance criteria)
| Criterion | Verdict | Where / what I saw |
|---|---|---|
| AC1 (ledger 1): 10+ fps, strip and sheet a reviewer can open | **Met.** | I opened `docs/reviews/playtest-rig-motion-sample/wheel-reveal.sheet.png`: 12 of 135 frames at 626x744, header "15.0 frames/s of real pixels over 8.92 s, longest gap 0.089 s". The frames are real game pixels (HUD at rest, the Epic Wheel window, the wheel's gold wedge in different places in frames 25-74, then a reveal card). The shop sample README gives 15.1 fps with a calibration clock. Caveat: fps is the host's file times of overlapping `CaptureScreenshot` calls (completion order), not render times; the README says so. It is also not one command: about 60 lines of Luau are pasted per recording (build note item 5). |
| AC2 (ledger 2): 2 to 4 players in Studio's local server from one command | **Partly met, reworded.** | 2, 3, 4 players run on the fakes in Lune (`tests/scenarios/rig_l5.scenario.luau`, 163 checks, in check.sh) plus one real Studio client (32 checks, `docs/reviews/playtest-rig/l5/report.md`). Several real clients were not achieved (the spike is in `studio-gotchas.md`). Daniel approved the fallback (decision 2); the build note and testing.md say it. The ledger text still says Studio's local server with 2 to 4 players, so it must be recorded as a departure, not "done". |
| AC3 (ledger 3): bot plays walk, sit, play, win, spin, goals, gift over 5+ seeds, zero crashes, one file, screenshot per finding | **Partly met.** | 5 seeds, 0 crashes, 3 findings each with a screenshot (`bot-report.md`); I opened `bot-1-1.png`: the empty dark banner (about 440x75) under the top bar over the "Aura Rookie" tag is real and visible. Not met: the bot teleports instead of walking, sits through `StationService` not the prompt, sends noise to arcade games so nothing is won, drives Goals and Gift by remote, and opens menus without a layout read (its own "Not tested" list says so). So "play, win, walk" are not exercised. |
| AC3/AC6 detectors | **Partly met.** | All five proven in Lune (`rig.spec`). In Studio only the console and world detectors fired on real faults; the empty-panel detector missed the real empty banner and its lowered 50 px floor was never re-run in Studio. Stuck, softlock and off-centre never fired in Studio. The build note says this plainly. |
| AC4 (ledger 4): one command, stretches at most 5 min, BelowNormal, no computer-use | **Partly met; "one command" not met.** | Stretches were 41 s, 56 s, 4 min 6 s (within 5 min, read from the reports). BelowNormal is read back for `RobloxStudioBeta` in each report. "One command" is `run.py` plus about 16 MCP calls guided by the skill; Python cannot call the MCP, and the build note says so. No computer-use in the scripts or skill (Grep: only prohibitions), but that cannot be proven from files for the sessions themselves. A `RobloxPlayerBeta` process (possibly Daniel's game) was lowered to BelowNormal for a few seconds and restored to Normal (its earlier priority unknown); the script now touches Studio only (`priority.ps1:9`). |
| AC8: sample run with a game open, Daniel's word | **Unproven.** | Not done, needs Daniel. |
| AC9: dev commands refuse outside Studio; nothing else in `src/` | **Met.** | See section 1. |
| Test plan | Present with a row per criterion; L1/L2 rows exist and pass inside `check.sh`; L3/L4 rows left to Studio agents. | |

Missing or untestable criteria: AC1's "reviewer can open" is met but nothing states how the strip is used by `ui-reviewer` beyond the new RM row; the "one command" wording in ledger criterion 4 cannot be met by Python alone and should be restated (the PO should rewrite it as "one runner plus a skill").

## 3. Code quality
- Every new Luau file starts `--!nonstrict` (install, sync-check, rig_bot, rig_common, rig_l5, rig.spec, devcommands_gate). Tabs and style pass StyLua in check.sh.
- Specs exist for the new logic: `rig.spec` (191 checks, seed plan, detectors, findings format), `rig_l5.scenario`, `devcommands_gate.spec`, `run.py --selftest`, `motion-sheet.mjs --selftest`.
- Rig tunables (`ALLOWED_DEV`, floors, the 5-minute limit, port, `KEEP`) live in the rig files, not `Config`; this is tooling, not gameplay, so acceptable.
- Leaks: the bot's console connection (`ctx.state.botConsole`) and the relay are closed by `bot_close`; the motion script's clock GUI is only a calibration aid. No game-side leak.
- Receiver: see the Minor above.

## Missing tests
None blocking. The spec gap in the Minor on the command scan is the only one.

## Outstanding items (to be logged as Backlog cards)
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| AC8 hitch-free run while a game is open | Needs Daniel's word | `docs/cards/playtest-rig.md` | Daniel runs a stretch during a game and says so in chat |
| Real multi-client local server (AC2 original) | The MCP cannot start the Test tab's server | `docs/cards/playtest-rig.md` | A spike that starts 2 to 4 real clients, or Daniel accepts the fakes plus one client in the ledger |
| HTTP permission for playtest datamodels so reports file themselves | Studio setting is Daniel's | `docs/reviews/playtest-rig-build.md` item 2 | The Studio setting allows 127.0.0.1:34891 and `run.py ingest` is not needed |
| Re-run the empty-panel floor (50 px) and the new station and stand-up code in Studio | Last change proven in Lune only | `docs/reviews/playtest-rig-sample-run.md` | One more bot stretch that detects the empty banner |
| Owner findings: empty banner under the top bar and the `UI.luau:774` TextBounds re-entrancy error, missing FizzFloat station on the server, wheel reveal card cut at 626x744 | Defects found by the rig, not rig faults | `docs/reviews/playtest-rig/bot/bot-report.md` | The owning cards and a UI verifier pass at 750x381, 401x778, 1375x1032 |
| The four Minors above | Optional hardening | this file | The next rig change |
