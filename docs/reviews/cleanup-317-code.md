## Code review: cleanup 317, commit 88964f3 (review)
Lane: cleanup (no pack) · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked. No visual change, so no design lens. Quality lessons: none touch this task.

**Verdict: FIX FIRST** (2 Major, 3 Minor). Nothing outside `tests/`, `tools/`, the skill and `docs/` changed; no `src/`, no Config.

**Checks:** `scripts/check.sh --summary`: 221644 checks, 0 failed, 171 spec files, all passed.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `tests/adapters/rehearsal.luau` `Adapter.stretchesFiled` / `P.finish` (about 297-309, 716-736) | The stretch is recognised only if its signature phase filed a part. If the signature call itself is the one that timed out, nothing is flagged: only a `ctx.note`, no FAIL row. | Stretch 1: `world` (48 s last run) is cut off, `client_world` and `stations` file. `stretchesFiled` returns none, `missingRows` returns `{}`, and finish shows PASS for the rest. Same for `mog_start` or `tournament_start` missing. This is the exact "silent gap" the card forbids. The spec even asserts it (`no signature phase filed` equals 0 rows). | Recognise a stretch when any of its non-boot phases filed (`world`, `client_world` and `stations` each point to stretch 1), or take the stretch from a `prepare` argument. Never answer with a note only: if nothing is recognised but the run holds phases beyond `prepare` and `boot`, file a FAIL row. Add a spec for each missing signature. |
| Major | `tests/adapters/rehearsal.luau:314-324, 2234-2246` | Stretch 4 (tournament) has no client phase before `client_console`, so `console(ctx)` attaches and prints the `marker cutover` inside `client_console` itself. `markPhases` then marks every earlier line as boot, so `console_client` audits an empty window and passes. | A client error or warning during the tournament never reaches the audit. The skill claims the "tournament's console is audited after a tournament". Stretch 3 is also partial: its client window starts at `mog_beats`, after `mog_start` and `aura_checks`. | Attach the client console (and print the marker) in `boot`'s client side or in a client step right after `boot`. Alternatively add a cheap client phase to stretch 4 and 3, or have `client_console` fail when its window is empty. |
| Minor | `tests/specs/rehearsal-stretches.spec.luau:1-12, 20-24` | `Audit` and `Core` are required and never used. The build note says the spec runs `finish` through the kit's core with a fake receiver; it does not. `P.finish` (the `Phases filed:` parse, the post, the re-read) and the receiver's newest-row merge in `merge_parts` have no test. | A parse or post bug in `finish` passes `check.sh`. | Add a finish test with a fake `ctx` (or a small Python test of `merge_parts`), and correct the build note. |
| Minor | `rehearsal.luau` `Adapter.phaseSeconds` | The numbers do not match the previous run (`docs/reviews/1118-rerun-verify/rehearsal.txt`): `world` 32 vs 48.3 s, `stations` 8 vs 25.9 s, `client_world` 67 vs 27.3 s. Stretch 1's sum is about right (107 s planned vs 101.5 s measured) only because the errors cancel. `prepare` (compares every script, snapshots) is booked at 1 s and is unmeasured. | The margin of 30 s per stretch is thin if `prepare` or the play start is slower than booked. Stretch 4 (252 of 270 s, with a second `tournament_wait`) has the least room. | Update the three figures from the latest run; the first verifier run measures `prepare` and the play start. |
| Minor | SKILL.md stretch 2 / `living` | `living` runs about 62 s, over the 60 s limit, so its call is cut off by design and relies on the receiver (or the hand copy) for its rows. In the previous run the playtest could not post at all (HTTP not configured), and then `living` would give no answer and `finish` has no data. | Stretch 2 can end with a gap for `living` when posting is unavailable. | State it in the skill, or bound `living`, or split its call (not needed now). |

**Hiding checks that held.**
- A timeout of `mog_beats` (no part) becomes a FAIL row `mog_beats` through `missingRows` when `mog_start` filed. A running battle or no beat line becomes a FAIL row in `beatsVerdict` (`pending=1`). Only a pass when the last beat is final and `beatsMin` and 25 ms hold.
- `tournament_wait`, `aura_return`, `regulars_press` and the consoles map to their headline row ids; any other phase becomes `<phase>/missing`. Consoles are in every stretch, so a missing console is caught.
- The newest-row merge keeps a retry's result: a retry replaces an earlier "call again" FAIL, and a timed-out retry leaves the FAIL in place. Duplicate ids inside one part could in principle let a later pass hide a FAIL; I found none in the recorded `reports/` (the check is by id across the part list). Worth a note.
- Existing row ids unchanged (`mog_beats`, `mog_return`, `console_*`, `tournament_champion`); the new ones are `<phase>/missing`.

**SKILL.md vs adapter:** the stretch table matches `Adapter.stretches` step for step (calls 11, 10, 12, 12; 3.8, 3.7, 3.6, 4.2 min match the 226, 223, 216, 252 s estimates). The `regulars_press` bound is 50 s and the `tournament_wait` bound 50 s, both as in the adapter. The consoles wording (see Major 2) is wrong for stretch 4.

**Needs a verifier run (engine only):** that `mog_beats` reaches `winner` and files within 45 s, and its real offsets (the 25 ms tolerance has failed before); that the client log holds the `[MogCutscene]` lines in a fresh playtest; real wall time of each stretch (all estimates are old phase times; `prepare` and play start unmeasured); that `finish` reads `Phases filed:` over HTTP and the post of the missing row works through the receiver and playtest relay; that `living` files when cut off; the client console window of stretch 4.

**Missing tests:** `P.finish`; `merge_parts` newest-row logic; a missing signature phase for each stretch.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Missing-signature hole and stretch 4 client console window | The fix is in the adapter | none (cleanup card) | New spec cases plus a verifier run of stretch 4 |
| Real stretch timings | Engine only | none | Verifier writes wall time per stretch |

## Re-review (pass 1 of 2), fix commit f874092

**Verdict: READY.** Checks: `scripts/check.sh --summary` 221708 checks, 0 failed, all passed.

| Previous finding | Status | Where |
|---|---|---|
| Major 1: timed-out signature phase hidden | fixed | `rehearsal.luau` `ownPhases` / `stretchesFiled` (any own phase) and `missingRows` (`finish/stretch_unknown` when none); spec removes each own phase of each stretch and expects exactly its row, plus the unknown and partial cases |
| Major 2: empty client console window | fixed | `P.client_attach` right after `boot` in all four stretches; `consoleWindowRow` FAILs `console_client` if `client_console` attached it; spec asserts client_attach is the first client phase and the row |
| Minor 1: unused imports, `P.finish` / `merge_parts` untested, note wrong | fixed | spec uses `process` for `report-receiver.py selftest` (merge, retry, `Phases filed:`); the finish test runs through the core; build note corrected |
| Minor 2: phaseSeconds | fixed | world 48, stations 26, client_world 30 match rehearsal.txt; margin 45 s, my sums 238/238/231/234 s vs 255 cap, asserted in the spec; SKILL.md table (12/11/13/12 calls, 4.0/4.0/3.9/3.9 min) agrees |
| Minor 3: `living` cut-off | fixed | SKILL.md documents it as cut off by design with the hand-filed `living/missing` row |

New findings: none. Existing row ids unchanged (`console_client`, `mog_beats`, ...); the only new ids are `client_attached` and `finish/stretch_unknown`. Still only a verifier run can show real wall times, that `client_attach` runs in a fresh client, and finish posting over the real receiver.
