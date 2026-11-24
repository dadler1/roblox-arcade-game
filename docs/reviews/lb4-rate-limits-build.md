# LB4 build report: remote limits and the report exploit

Lane: Fix. Risk: high. Gate: G14. Cards: 6afa36c6, 6af5dc70. Owner id: `lb4-rate-limits`.

## Result

LB4 closed the three Majors of `docs/reviews/security-audit-2026-11-15.md` in code. Two earlier commits already held most of the work. LB4 found and closed two gaps.

| Major | Fix | Commit | Test that fails without the fix |
| --- | --- | --- | --- |
| M1 `Equip` has no limit | Token bucket per player (`Config.RemoteGuard.Equip`) and a slower bucket for the analytics events | `be6b1c9` (earlier) | `tests/scenarios/equipguard.scenario.luau`: with the limiter removed, 2 checks fail |
| M2 `MatchInput` and `ArcadeInput` have no throttle | Token bucket per player and a size cap on the table (`RemoteGuard`, `StationService`) | `c1fc7ef` (earlier). LB4 change: `1e5ec98` | `remoteguard.spec` and `remoteguard.scenario`: with the old arcade numbers (45 a second, burst 60), 2 files fail |
| M3 a report voids a battle | A losing reporter cannot end the battle (`be6b1c9`, earlier). LB4 adds a limit: one player can end at most 2 battles a day with reports | `230ea93` | `mog.scenario`: with the limit removed, 3 checks fail |

## What LB4 changed

1. `Config.RemoteGuard.ArcadeInput` is now `PerSecond = 70, Burst = 90`. It was 45 and 60. A sender at 60 Hz lost inputs after 4 s. The client sends 30 Hz (`Config.GameShell.ArcadeSendHz`), so honest play never dropped. The task needs 60 Hz too.
2. New rows send 10 s of calls and drop nothing. They cover `ArcadeInput` at 30 Hz and 60 Hz, and `MatchInput` at 30 Hz. One spec uses the pure limiter. One scenario uses the real `StationService`. A 200 Hz sender still loses calls.
3. `MogFlow.reportVoidAllowed` (pure) and `MogService.onReport` set a limit. A player can end 2 battles with reports in 86400 s (`Config.Mog.ReportVoidsPerWindow`, `Config.Mog.ReportVoidWindowSeconds`). The server files the next report and the battle carries on. The pair stays apart. The reporter gets the same notice as a losing reporter. Each server counts in memory.
4. LB1 code in `StationService.luau` (bot seat) was not touched.

## Checks

- `lune run tests/run remoteguard`, `equipguard`, `mog`, `aura`: all pass.
- The commit hook ran `scripts/check.sh`: type check, lint, format and 225,011 checks, 0 failed (second commit).
- I ran each new row against the old behaviour. Each one failed, as the table shows.
- The first hook run found a seed flake in two scenario rows: a SpellVolley match can end before 10 s. The rows now count only the calls sent while the match runs. I ran remoteguard on 60 seeds with no failure.

## Unverified

- No Studio run (task rule). The real client send rate at 60 frames a second is not measured. The client cap of 30 Hz comes from the code, not from a run.
- `MatchInput` at 60 Hz is not allowed on purpose: its honest rate is 10 a second at most.
- The limit counts per server. A griefer who changes server resets it.
- The PO will run the `code-reviewer` for Risk high.

## Decisions for Daniel (not decided here)

1. **A report at a tied score still ends the battle with no result.** In a tournament, a no-result match goes to a coin flip. A player can turn a likely loss into a coin flip, at most 2 times a day. Option (a): a report never ends a running battle. Option (b): it ends the battle only if the reporter is strictly ahead. Option (c): in a tournament, count the void as the reporter's forfeit.
2. **Is 2 voids a day the right number?** It is in `Config.Mog.ReportVoidsPerWindow`.
3. **Persist reports** (audit M3, options b and c). Reports stay in an in-memory list of 200 entries. The score at the report time is not logged. Daniel must choose a DataStore list or a custom event with the reason only.

## Hand-off

- Done: `1e5ec98` arcade bucket holds 60 Hz, with 30 Hz and 60 Hz rows. `230ea93` limit on report voids, with spec and scenario. M1 and the base of M2 and M3 were in `be6b1c9` and `c1fc7ef`.
- Unverified: real-client send rate in Studio (a playtest with `ArcadeInput` counters will close it). The `code-reviewer` run waits.
- Files held: none, released.
- Next session needs: the three decisions above. Read `src/server/MogService.luau` `onReport` and `src/server/MogFlow.luau` `reportEndsMog`.
- Outstanding items: Daniel decision on the tie report. Persisted reports with the battle state (no card yet, the PO logs it under the close-out rule). Trello not written.

## Verdict

Needs decisions on the tie report. The code is ready for the `code-reviewer`.
