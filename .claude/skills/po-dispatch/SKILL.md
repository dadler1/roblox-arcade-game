---
name: po-dispatch
description: Product-owner dispatch for Board Game Hangout. Use after tickets are approved. Shows Daniel the plan (order, parallelism, files, Studio need, models), waits for his approval, then starts one session per build ticket from the session brief template, runs design and reviews as subagents, and starts one verifier session per wave. After approval the wave runs unattended and stops only for decisions.
---

# po-dispatch

Goal: run an approved set of tickets with the fewest tokens and no collisions. Limits are in `docs/product/README.md`; the protocol for claims and locks is `docs/agent-coordination.md`.

## Steps

1. **Preconditions.** Every ticket in the wave has a pack with "Approved by Daniel" ticked and its requirements are `ticketed` (`python scripts/ledger.py wave <ids>`). Otherwise stop and go back to `po-tickets`.
1b. **Triage the lane.** A ticket that meets the tiny-fix rules (`docs/workflow.md`, "Tiny-fix lane": at most 3 files, no new screen, no `DataService`, `ShopService` or payout change, no Studio to build) takes the tiny-fix lane: a 10-line ticket in the ledger `tickets` table, one session that builds, runs the touched spec and self-reviews, no pack, no separate reviewer, and it joins the next verifier wave. Everything else follows the steps below. Run `python scripts/ledger.py sweep` first and ticket any `STALE` requirement.
2. **Build the plan.** One table, one row per ticket: slug, requirement ids, lane and risk, files touched (from the pack), builder model (Sonnet; Opus only for Risk high), depends on, group (A, B, ...), Studio need (none, or minutes), expected reviews. Rules:
   - **At most 2 to 3 writer sessions at once; never two on the same files.** Compare the files lists and `python scripts/agent-claims.py status`. Tickets that share `Config.luau`, spec files, `Icons.luau` or `Catalog.luau`, or any file another session has claimed, go in different groups. Groups run one after another.
   - **One Studio user.** List each ticket's Studio need; builders avoid Studio where a spec or script can answer; all engine verification is the one verifier session at the end. A builder needing Studio takes the lock for one stretch of at most 5 minutes (`studio-lock.py acquire <owner> --wait 600`), never a polling loop. Before dispatching a Studio ticket run `python scripts/studio/studio-lock.py status`: if a hold is flagged OVERLONG past 15 minutes, tell Daniel in chat before starting the ticket.
   - **Design and review run as subagents** (`card-pipeline`, `code-reviewer`, `ui-reviewer` Part 1, `economy-analyst`), in parallel when offline. Only the verifier (and its `ui-reviewer` Part 2) uses Studio.
   - Order by dependency, then by what Daniel will notice first.
3. **Show Daniel the plan in chat and wait for approval** (AskUserQuestion: approve, change, or hold; recommended first). Name the cost in plain terms: number of sessions, models, how much Studio time. Record the approved plan in `docs/product/progress.md` under "In flight". His approval is his instruction to start these sessions.
4. **Start one session per build ticket** (`mcp__ccd_session__start_session`, `initiation: "user_asked"`, `context: "fresh"`, `use_worktree: false` because the tree and the claims are shared, model Sonnet unless Risk high). The brief follows the session brief template in `docs/workflow.md` (Task, Read first, Do not, Owner id and claims, Report, Close-out) and adds:
   - **Task:** one sentence, the ticket slug, what done looks like.
   - **Requirements:** the ids, Daniel's words verbatim, the criteria and checks (from the ledger), the pack path (it holds the rest; do not paste the pack).
   - **Read first:** `CLAUDE.md`, the pack, the Brief slice of the lane (pasted), the lessons rows by date and quote, `docs/studio-gotchas.md` only if the ticket needs Studio.
   - **Do not:** edit files outside the pack's files-touched list; use Studio; write to Trello; mark any requirement `verified`; change a criterion (ask the PO).
   - **Owner id and claims:** `<slug>`; claim the files-touched list first; commit with `commit-lock.py run <slug> -- ... -- <paths>`; release after.
   - **Report:** at most 15 lines: commit hashes first, then which criteria the builder's own checks cover, then what is unverified; long detail in `docs/reviews/<slug>-build.md`. When Daniel flags a flaw the lessons row and the batch-pack row (rule 6) are part of the ticket.
   - **Quality bar:** the builder runs the touched spec while working and `scripts/check.sh` runs in the commit hook, not separately.
   - **UI lane only, Look before you present:** the builder captures the changed screen at 750x381, 401x778 and 1375x1032, opens each capture (Read tool), fixes what looks wrong (off-centre, uneven gaps, empty or clipped panels), and reports one "What I saw" line per capture with the capture paths. No UI report without them.
5. **The wave runs unattended.** After step 3 do not ask Daniel for anything that the preferences and packs already answer. Do not poll: the app wakes you when a session ends (`<side-sessions-event>`); check the report and the diff (`git show --stat`) before believing it. Stop and ask Daniel only for: a decision only he can make (policy, design direction, a cost beyond the plan), a Risk-high finding still open after the second review pass, a Studio lock held for more than 15 minutes (`studio-lock.py status` shows OVERLONG), a session or rate limit, a ticket that turns out to need files in another group's claim.
6. **Reviews and the fix loop** per ticket after its commit: `code-reviewer` (and `ui-reviewer` Part 1, `economy-analyst` where the lane says) as subagents, briefs naming the pack and the lessons; the builder or a follow-up session fixes findings; re-review on the fix diff, at most two passes; anything still open goes to Daniel. Reports go to `docs/reviews/<slug>-<kind>.md`.
7. **Mark `built`.** When the commit exists, the reviews passed offline and the pack's rows are ticked, set the requirement's status to `built` in the ledger (never `verified`) and commit `docs/product/`.
8. **Start the verifier** when the last build ticket of the wave is `built`: one session from `docs/product/verifier-brief.md` (Sonnet, `use_worktree: false`), filled with the wave's ids. Do not start it while a builder still has Studio.
9. **When the verifier ends,** go to `po-closeout`.

## Never

- Start a session before the plan is approved, run two writers on one file, or give a builder a `verified` write.
- Paste whole packs, reports or the preference pages into briefs: the slice and the paths only.
- Commit game code yourself.
