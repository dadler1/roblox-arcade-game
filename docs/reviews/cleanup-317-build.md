# Cleanup 317: the rehearsal's `mog_beats` timeout and the stretch plan

Owner `cleanup-317`, 2026-11-19. Offline only: no Studio, no lock, nothing pushed, published or saved. Source: `docs/reviews/1118-rerun-verify.md` findings 4 and 5.

## Why `mog_beats` timed out (from the code)

1. **The wait was longer than the call.** `P.mog_beats` waited up to 90 s (`ctx.waitFor(read, 90, 1)`); the client call tool gives up near 60 s, and a phase that is cut off files nothing, so no row, three times in two runs.
2. **It waited for a beat that never comes.** `read()` was only true when the last logged beat was `end` or `exit`. `exit` is a server message, not a `[MogCutscene] ... at ... (planned ...)` line, and since the timing-clash battle the Final panel waits for Done: the match is closed by the rematch window, the cutscene `finish`es and its pending `end` shot never runs. The last beat logged is `winner` (16 beats in `docs/reviews/fix-wave-verify/rehearsal-table.md`). So the wait always ran to its full 90 s. It only ever finished in the older runs (23 to 25 s) because the pre-clash battle logged `end`.
3. **No marker on the client.** The `[rbxtest] marker mog` line is a server print; a client log does not hold it, so the beats were read from the start of the client log (harmless with one battle, wrong after a rematch).
4. **Order** was not the cause: `mog_beats` runs after `aura_checks` and the beats are already logging by then; the 5 min 8 s stretch just left no room (about 135 s of phases plus 16 calls).

## What changed

- `tests/adapters/rehearsal.luau`
  - `mog_beats` waits at most `EXPECT.beatWaitSeconds` = 45 s and the final beat is `winner` (`EXPECT.beatFinal`: `winner`, `end`, `exit`). The verdict is the pure `Adapter.beatsVerdict`: a battle still running, or no beat line at all, is a **FAIL row `mog_beats` with the reason** (and "call mog_beats again"); offsets over 25 ms stay a real finding. `Adapter.lastBeatRun` keeps only the last battle's beats (planned times restart for a rematch or an earlier mog).
  - `tournament_wait` waits 50 s, not 120 (same 60 s hazard; "call again" continues the same wait).
  - The phase plan is data: `Adapter.stretches` (four stretches), `phaseSeconds`, `estimateSeconds`. The header of the file names it.
  - `finish` reads the receiver's new `Phases filed:` line, works out the stretch from its signature phase and files a FAIL row (part `finish`) for every phase of that stretch with no part (`Adapter.missingRows`): `mog_beats` for a timed-out `mog_beats` call, `mog_return`, `console_server`, `tournament_champion` and so on, else `<phase>/missing`.
  - The client console's boundary marker is printed when the client console is first attached (`console(ctx)`), so a stretch without `client_world` audits its console in the right phases.
- `tools/rbxtest/python/report-receiver.py`: `merge_parts` keeps the newest row of an id (a "call again" retry replaces the earlier FAIL instead of leaving the run FAIL), and the table ends with `Phases filed: ...`.
- `.claude/skills/studio-rehearsal/SKILL.md`: the stretch table, the 60 s rule, the missing-phase rule, the call table rows for `mog_beats`, `tournament_wait`, consoles and `finish`; `docs/testing.md` two lines.
- `tests/specs/rehearsal-stretches.spec.luau` (193 checks): every stretch's estimate is within 270 s (limit 300 minus 30), each is prepare, play, boot, signature phase, consoles, stop, restore, finish, every adapter phase is planned, the mog phases run in order in one stretch, no wait reaches 60 s, `beatsVerdict` (pass, late beat, still running, no beat, earlier battle, old `end`), `missingRows`, `finish` run through the kit's core with a fake receiver, and the skill names each stretch.

## The plan

| Stretch | Phases | Calls | Estimated |
|---|---|---|---|
| 1 world and stations | `world`, `client_world`, `stations` | 11 | 226 s |
| 2 living venue and regulars | `living`, `regulars_press` | 10 | 223 s |
| 3 casual mog | `mog_start`, `aura_checks`, `mog_beats`, `aura_return` | 12 | 216 s |
| 4 tournament | `tournament_start`, `tournament_wait` (x2 at most) | 12 | 252 s |

Each stretch is its own prepare to restore with its own playtest and lock. The seconds are worst phase times from `reports/` plus 8 s a call; they are estimates.

## What only a verifier run can prove

- That `mog_beats` now reaches `winner` and files its row within 45 s in the engine, and what its offsets are (the 25 ms tolerance has failed before: three sweeps at +33 ms in the fix-wave run, a separate finding this card does not touch).
- That the client's log really holds the `[MogCutscene]` lines for a private-ring battle in each fresh playtest, and that the client's marker line lands before the audit boundary.
- The real wall time of each stretch (all four estimates are from old phase times). `living` ran 62 s in every recorded run, over the call tool's 60 s (its result is still filed); `regulars_press` is booked at its 50 s bound and was not measured.
- That `finish` in a real run reads the `Phases filed:` line and files the missing row through the receiver (the Lune spec covers the logic with fakes, not the HTTP route or the playtest relay).
- Nothing was run in Studio and no Lua string reached the engine: the Luau was type-checked and linted by `scripts/check.sh`, the logic by the spec.

## Not changed

Config, `BumperDrive`, `BumperRules`, `PrizeShimmer` and the bumper and shimmer packs were not touched. If a playtest cannot post at all (HTTP not configured), rows are copied by hand and `finish` has nothing to read: the skill now says to copy a FAIL row for each phase that gave no answer.

## Review fixes (second commit, after `docs/reviews/cleanup-317-code.md`)

- **Major 1, silent gap when the signature phase is the one that timed out.** A stretch is now recognised by any of its own phases (`Adapter.ownPhases`), so a missing `world`, `mog_start` or `tournament_start` is a FAIL row (`world/missing`, `mog_start`, `tournament_start/missing`) next to the other stretch phases. A run in which no stretch phase filed at all is one FAIL row `finish/stretch_unknown` (the old note-only branch is gone). The spec removes each own phase of each stretch in turn and expects exactly its row.
- **Major 2, empty client console window.** New phase `client_attach` (Client) right after `boot` in every stretch attaches the client console and prints its marker; `client_console` FAILs `console_client` (pure `Adapter.consoleWindowRow`) if it had to attach the console itself. The spec requires `client_attach` to be the first client phase of every stretch. This also widens the mog stretch's window to start before `mog_start`.
- **Minor 1.** The review says the spec does not run `finish` through the kit's core; it does (`finish, run through the kit's core ...`, with a fake receiver and `Audit`/`Core` both used, in 88964f3). Added: `report-receiver.py selftest` (newest row of an id wins, a retried FAIL is replaced, a repeated FAIL stays, the `Phases filed:` line) run by the spec, and the finish test now includes `client_attach`.
- **Minor 2 and 3.** `phaseSeconds` re-fitted to the last run: `world` 48, `stations` 26, `client_world` 30 (27.3 s last run, 27 s typical, one 67 s outlier), `prepare` and `boot` 5, plus `client_attach`; a second `tournament_wait` is booked at 25 s (`repeatSeconds`: the tournament takes 25 to 55 s in all). Margin is now 45 s: estimates 238, 238, 231, 234 s (limit 255). `living` is documented in the skill as cut off by design with the hand-filed `living/missing` row when no part arrived. Calls per stretch are now 12, 11, 13, 12.

Still only a verifier run can show: the real wall times (`prepare` and the play start are booked, not measured), that `client_attach` runs in each fresh client, and that `finish` posts its rows over the real receiver.
