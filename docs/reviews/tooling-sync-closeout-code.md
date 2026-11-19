## Code review: commit 98f3374, sync-to-head.py and closeout-drafts.py (review)
Lane: tooling · Risk: normal · Trends brief: current (review again by 2026-12-31); no trend changed what I checked.

**Verdict: READY** (no Blocker or Major; 3 Minor).

**Checks** — `sync-to-head.py selftest` passed; `closeout-drafts.py selftest` passed; `lune run tests/run pytools` 15 checks, 0 failed. I did not run the full `scripts/check.sh`, because 47 working-tree files belong to other agents.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | scripts/studio/sync-to-head.py:96 | `ls-tree --name-only` output is split on whitespace. | A `src` path with a space would be split into two bogus paths. No such path exists today. | Use `-z` and split on NUL. |
| Minor | scripts/studio/sync-to-head.py:248 | With compare-hashes input, a script that exists only in Studio cannot be detected. | A Studio-only script goes unnoticed and "0 differ" is reported. | The script prints a Note about this; the verifier should feed raw `studio-hashes.luau` output. |
| Minor | scripts/po/closeout-drafts.py:36-37 | Human-only detection is a wording heuristic. `HUMAN_START` needs "Daniel" or "Brandon" at the start. | "Publish the place (Daniel)" is classed as a builder item. | The PO confirms every draft, as the docs say. Fine for now. |

**Checks you asked for**
- **Only HEAD scripts that exist in both places** — met. Bytes and hashes come from `git cat-file` on HEAD (`head_scripts`, :94). `make_plan` (:120) refuses a venue or part route, a Studio-only script, a script missing in Studio, a script missing from the input, more than `--max`, and a working copy that is not HEAD.
- **Dry run is the default and sends nothing** — met. `check_receiver` is only called under `--apply` (:255-258). `--apply` and `--dry-run` together give exit 64. The script only GETs `/ping` and `/src/` from the localhost receiver and never contacts Studio.
- **Path traversal** — met. Push paths come from `git ls-tree` under `src/{shared,server,client}`, not from the input file (the input only supplies names). The receiver route `tools/rbxtest/python/report-receiver.py:277-281` uses `normpath`, requires the resolved path to start with `ROOT/src/`, and requires `.luau`. `../`, an absolute path and a `%2e%2e` path all fail that check. The server binds to 127.0.0.1.
- **No secrets** — met. No tokens or credentials anywhere.
- **No false success** — met. A git failure gives exit 1. An unreachable receiver or a hash mismatch gives exit 1 before any snippet is printed. The Luau snippet hashes the downloaded body again before it assigns `Source`, and prints `MISSING`, `GET FAILED` or `HASH MISMATCH` without touching the script. It only says `ok` after the assignment. The summary line tells the verifier that every line must end `ok`.
- **Re-check commands** — correct. They match `scripts/studio/README.md` step 3 and `verifier-brief.md`: `studio-hashes.luau`, then `compare-hashes.py`, expecting `0 differ`. The hash function and the compare tuple order `(name, studio, repo)` match `compare-hashes.py` and `studio-hashes.luau`. The default port 34891 matches the receiver, and `docs/studio-gotchas.md:53` confirms the Edit datamodel may call that port.
- **closeout-drafts is read-only** — met. It makes no network or Trello call, writes no file and only calls `print`.
  - A report with no "Outstanding items" section exits 2 with a message. Four existing verify reports hit this path.
  - Both fixtures parse as the selftest and the spec say: 9 drafts each, with the expected existing cards and requirement ids.
  - Human-only detection yields the `Needs Human` label and a plain title with no `Daniel:` prefix, which matches `.claude/skills/po-closeout/SKILL.md:17`.
- **Docs** — `docs/product/verifier-brief.md` line 13 is consistent with the script: the plan first, then `--apply` with the receiver running, the refusals leading to the PO, and a re-check for `0 differ`. It is already committed in cd0ba1b, so the build note's "left uncommitted" caveat is out of date. `scripts/studio/README.md` step 4 matches.

**Acceptance criteria / test plan** — no card pack (tooling). `pytools.spec.luau` runs both selftests and passes.

**Watch on first real use (the HTTP push cannot be tested offline)**
1. `execute_luau` with datamodel_type `Edit` must be able to `GetAsync` 127.0.0.1:34891. Check it with `/ping` first. `HttpEnabled` must be on.
2. Every line must end `ok`. `MISSING` means the instance path does not match. This is untested against a real place, for example a module that shares its name with a folder.
3. Start the receiver fresh. A stale process fails the `--apply` hash check.
4. Studio must be in Edit mode, not playing, because Source assignment is Edit-only.
5. Re-run `studio-hashes.luau` and `compare-hashes.py` and expect `0 differ`. Then run sync-to-head on the new hashes file, since only that also catches Studio-only scripts.
6. Do not save or publish the place, and say in the report that Studio was brought to HEAD by a script push.

**Outstanding items** — none needing a card. The `ls-tree -z` fix is optional.
