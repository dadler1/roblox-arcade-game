## Code review: remove-west-wing-annex W2, commit 3ee0f92 (review)
Lane: Standard + L3 · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked (no pets, duels or perks in this diff).

**Verdict: READY** (no Blocker; one Major-leaning item is recorded as Minor because it is a documented one-line deviation with no runtime cost, see M1; fix before W4 or accept).

**Checks** - `scripts/check.sh --summary`: 194,685 checks, 0 failed. `lune run tests/run westannex`: spec 99, scenario 74, pass.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor (M1) | `src/client/Dance.client.luau:5` (not touched by the commit) | AC9 says "no client dance loop runs"; the pack's W2 paragraph names a gate in `Main.client`. The build note chose to leave the client alone. `DanceFloor.start()` still registers a Heartbeat and a `workspace.ChildAdded` hook; both return at once with no `Workspace.Dancers` (`next(rigs) == nil`). | Literal AC9 not met; cost is one idle Heartbeat callback per client. | Wrap the require in `if Config.Venue.WestLounge then`; or the PO accepts "inert" until W4 deletes the file. |
| Minor (M2) | `tests/scenarios/westannex.scenario.luau:152-157` | The AC9 scenario cannot fail: the L2 world never starts `DanceService` (only `npcrig.spec` and `westannex.spec` mention it), so "no Workspace.Dancers" is true whatever `Main.server` does. Only the spec's source-string match (`westannex.spec.luau:279`) guards the gate. | Remove the `if` in `Main.server` and the scenario stays green. | Rename the case to say it checks the flag only, or have the scenario call `DanceService.start()` behind the same flag and assert the folder. |
| Minor (M3) | `src/server/DevCommands.luau:382` | `dance restart` calls `DanceService.devRestart()` -> `start()` and builds the dancers even with `WestLounge = false`. Dev-only. | A dev command brings back the DJ and dancers in a Studio run. | Have `devRestart` return early when `Config.Venue.WestLounge` is false (W4 deletes it anyway). |
| Minor (M4) | `src/server/WestAnnexBuild.luau:222-225` | The station existence test is `venue:FindFirstChild(slot.name, true)` but props are checked only in `Arcade/WestAnnex`. On a venue rebuilt from layout 3 (stations already in `Arcade`, no benches or bin) this adds a second, empty-of-stations `WestAnnex` folder with props: harmless, but `westannex_parts` then counts only props. | Budget row under-reports on a freshly rebuilt venue. | Note for W3; none needed now. |

**Risk-focused checks (Risk normal, done anyway)**
- Server authority: no remote added, no ticket path touched; stations come from `Venue.hoopGame` / `airHockeyTable`, so `StationService` and `TicketService` pay as elsewhere. AC13 scenario compares an annex lane with a Sports Court lane with the same seed and pins each player's own pool. Met.
- `Venue.ensure` hook: placed in the redesign branch after `BallPitBuild.ensure` (`Venue.luau:1794`); each piece is guarded by name or a solid-point test (wall by name prefix, fill and panel by name plus `solidAt`, panel also by the `SkyDoorOpen` attribute), the Arcade/Shell folders may be missing (returns nil / skips shell). A layout 2 saved place returns before the hook (documented; W3 sets version 3). Spec runs it twice and adds nothing.
- `WestLounge=false`: `DanceService.start()` gated in `Main.server`; `Config` is required there with no other service affected (`DanceService.stats` with no rigs is safe). Client: see M1.
- AC14 Sky panel: plain `Part`, 16.2 wide x door/opening height, no SurfaceGui or plate; removable by P3 via the `SkyDoorOpen` attribute (build note says so; spec covers it).
- Budgets: `westannex_parts` max 220, baseline 48 labelled as code count with a W3 todo; `westannex_lights` 2/0; `arcade_parts` excludes the annex; `streamed_showlounge_r160` unchanged with a W3 todo. Honest. `contract.json` `expectClosed` carries a reason and `reachability_closed` is designed to fail when P3 opens the door.
- Conventions: `--!nonstrict` present, tabs, palette tokens, no brand names, no GUIs or lights added. Nothing W4 must delete was deleted. Files match the pack, plus the pure `WestAnnexPlan` the note justifies.

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| AC4 stations, seats, prompts | met in L2; saved venue needs Studio (W3) | `westannex.scenario`, `WestAnnexBuild.lua:buildStation` |
| AC9 dancers off | partly met: server met, client loop idle not absent | `Main.server.luau:49`, M1 |
| AC11 budgets | rows met; numbers need Studio (W3) | `budgets.json` |
| AC13 economy | met | scenario payout case |
| AC14 Sky panel | met in L1; row runs at W3 | `WestAnnexBuild.lua:ensureSkyPanel` |

**Missing or untestable** - AC9 "no client loop" has no test at all (client code not loadable in Lune).
**Missing tests** - none beyond M2.
**Test plan** - W2 rows present for AC4, AC9, AC11, AC13, AC14; L1/L2 exist and pass; L3 rows are written and run at W3.
**Outstanding items** - | Item | Why not closed | Pack path | Check |
| Gate `Dance.client` (M1) and `devRestart` (M3) | W4 deletes them; PO to choose | `docs/cards/remove-west-wing-annex.md` | grep `DanceFloor.start` after W4 |
| Annex parts and tris numbers | need Studio | same | rehearsal `budgets` rows at W3 |
