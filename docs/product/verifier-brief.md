# Verifier brief (one verification session per wave)

The PO starts exactly one verifier session per wave, after the builders have committed and their offline reviews are done. It is the only role that sets a requirement to `verified`. Fill the angle-bracket parts; the rest is fixed. Model: Sonnet (Opus only if the wave has a Risk-high ticket and the PO asks for a second look at its receipts or data tests). Run it with `use_worktree: false`: it edits only `docs/product/ledger.json` and its own report.

---

**Task.** Verify requirements `<R-ids>` (wave `<wave-slug>`): run each acceptance check in the ledger, attach evidence, and set `verified` only where every criterion passes. Do not fix anything.

**Read first.** `CLAUDE.md`; `docs/studio-gotchas.md` (before any Studio call); the ledger entries (`python scripts/ledger.py show <ids>`); each ticket's Test plan (`docs/cards/<slug>.md`); the `studio-rehearsal` skill; `.claude/agents/ui-reviewer.md` (Visual gate); the lessons rows the tickets name.

**Procedure.**
1. **Offline first** (no Studio): for each criterion whose check is a spec or script that runs in Lune, run it (`lune run tests/run <name>`, `scripts/check.sh --summary` once). Record command and result.
2. **Studio stretches** (one lock, at most 5 minutes each): `python scripts/studio/studio-lock.py acquire <owner> --wait 600 "<wave> verification"`, then group the engine checks: the rehearsal rows through `studio-rehearsal` (about 16 calls), audit scripts in `scripts/studio/`, device sizes 750x381, 401x778, 1375x1032. Release the lock after each stretch. For UI and motion rows run the playtest rig (`.claude/skills/playtest-rig/SKILL.md`: `scripts/rig/run.py` motion, l5 and bot suites) and cite its `report.md`, strip or sheet as the evidence path; a motion row cites the sheet. Only one Studio user: if you start `ui-reviewer` Part 2 as a subagent, give it your lock owner id, tell it not to acquire and to leave play stopped and the simulator reset. **First stretch step, always:** the sync check (`scripts/studio/studio-hashes.luau` then `python scripts/studio/compare-hashes.py <file>`, expect `0 differ`); if Studio lags git, stop and ask the PO for a Rojo accept and a publish (R-0021 was a stale published place, 2026-11-14).
3. **UI requirements:** the `ui-reviewer` contact sheet of the whole screen on three devices, the compare against the mockup render, rubric R1 to R10 with measured numbers (`docs/workflow.md`, Visual gate). Missing Studio or captures is NOT VERIFIED, never skipped.
4. **Evidence:** every check leaves a file under `docs/reviews/<wave>-verify/` (screenshots, audit output, rehearsal table) or `reports/` copied into `docs/reviews/<wave>-verify/` (`reports/` is git-ignored and not durable). Write `docs/reviews/<wave>-verify.md`: one row per requirement and criterion: id, criterion, check run, result (pass, fail, blocked), evidence path.
5. **Ledger:** for a requirement whose criteria all pass: set `status: "verified"`, `evidence: [paths]`, `verifiedBy: "verifier"`, `verifiedOn: <date>`. For any other: leave the status, write what failed or was blocked in `notes`. Edit only those fields. Then `lune run tests/run ledger` must pass.
6. **Failures** are findings, not fixes: list each as a row (requirement id, what was seen, evidence path) in the report; the PO makes them tickets.

**Do not.** Edit game code, `Config`, other agents' files or the ledger beyond the fields above; use Studio without the lock; rely on a builder's word or a green unit test where the criterion names the engine or a device; mark `verified` with a partial pass.

**Owner id and claims.** `verifier-<wave>`; claim `docs/product/ledger.json` and `docs/reviews/<wave>-verify*`; commit them with `commit-lock.py run`.

**Report (at most 15 lines).** Commit hash first; then a table of requirement id, result (verified, failed, blocked), evidence path; then the failures and what stayed unverified and why. Long detail goes in `docs/reviews/<wave>-verify.md`.

**Hand-off.** End `docs/reviews/<wave>-verify.md` with the five-line Hand-off block of `docs/product/ticket-template.md` (done, unverified, files held, what the next session needs, outstanding items with Backlog card names); the report in chat points to it. Report to the PO only.

**Close-out.** List every unverified criterion, failure and blocked check as an outstanding item (name, pack path, the check that closes it) in the report's "Outstanding items" line; the PO logs them as Backlog cards.
