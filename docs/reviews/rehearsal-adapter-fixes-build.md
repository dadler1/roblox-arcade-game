# Build report: rehearsal adapter fixes

Owner: `rehearsal-fixes`. Date: 2026-11-23. Four items, four commits. The offline checks pass. I did no engine run.

## Commits

| Item | Commit | What changed |
|---|---|---|
| 2. `zone_grades` count | `e5bbffe` | `tests/adapters/rehearsal.luau`: the expected room count is the number of rooms in `Config.ArcadeLook.RoomTints`. The literal 14 is gone. The row detail now reads "N of M graded rooms". |
| 1. `hall_redressed` | `cdf23be` | `boot` files the row `hall_redressed`. New pure helpers `Adapter.hallExpected` and `Adapter.hallProblems`. New spec `tests/specs/rehearsal-hall.spec.luau`. `docs/testing.md` and the `studio-rehearsal` skill list the row. |
| 3. CandyUfo warning | `e71a7cb` | `tests/adapters/console-allowlist.json`: a rule for `rbxassetid://128534018977593` with a reason. `adapters.spec` has three cases for it. |
| 4. Back-item limit | `059e919` | The decision is in the pack `docs/cards/playtest-feedback-2026-11-04.md` and in lessons row (k) of `docs/quality-lessons.md`. `split-agent-docs.py` rewrote 3 slices. |

## Item 1: how the new check works

The saved hall is in the place file, not in git. The old `redress` step rebuilt the hall from current code, so a stale hall failed there. Commit 1421146 removed that step.

The new check compares and does not rebuild. `PrizeHallPlan.build` gives the plan, which lists about 300 parts. Each part has a name, a centre and a size. The check reads the parts of `Workspace.Venue.Arcade.PrizeHallDress` and `PrizeHall`. Each planned part must stand in the saved hall, within 0.05 studs.

- The row fails when a planned part has no match, moved or changed size. The detail names the first 6 parts of each kind.
- The cost is one pass over about 300 parts. The stretch time stays the same.
- The spec fails in two cases. First, a stale or empty hall makes `hallProblems` report parts. Second, a removed row fails the source test, which reads the `boot` phase and looks for `hall_redressed`, `Adapter.hallProblems(` and `PrizeHallPlan`.

## Not verified (needs a verifier run in Studio)

| What | Why |
|---|---|
| Items 1 to 3 in the engine | I used no Studio. A verifier must run the rehearsal on the saved place. |
| `hall_redressed` passes on the current saved hall | A later pass may have moved or resized a plan part by hand. The row then fails and names the parts. If it fails, decide: rebuild the hall, or change the plan. |
| `hall_redressed` does not check the mesh pieces | The check covers plan parts only. The meshes depend on `ServerStorage.ArcadeKit`. A missing mesh gives a false failure. |
| The CandyUfo rule | Run stretch 1 on a cold Studio. The two console rows must pass. |
| `zone_grades` | It must now report 13 of 13 graded rooms. |

## Follow-up

If `hall_redressed` fails in the first verifier run, no rebuild path for the live hall exists. The `redress` hook in `DevCommands` only rebuilds a staged `VenueV2`. The fix is a new Edit-mode script. I made no card for it, because the row has not failed yet.
