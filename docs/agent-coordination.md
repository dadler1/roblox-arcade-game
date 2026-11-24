# Agent coordination

Several agents and sessions edit this one working tree at the same time. Without rules they block each other's commits (the commit hook runs `scripts/check.sh` on the whole tree), sweep each other's staged files into the wrong commit, and rewrite each other's commits. This page is the protocol. The tools are small Python scripts (stdlib only) that share state through git-ignored files in the repo root, so they work across sessions.

## Your owner id

Pick one short, stable id for yourself and use it for every command below: `main`, `sign-agent`, `ui-process`, `wheel-card`. Use the same id in claims, locks, notes and messages. Set `AGENT_OWNER=<id>` in your shell commands if you like; the hook then leaves your own claims out of its notices.

## The tools

| Tool | File in the repo root | Held for | Stale after |
| --- | --- | --- | --- |
| Claims: which files you are editing | `.agent-claims.json` | your whole task | 4 hours |
| Commit lock: one check-and-commit at a time | `.commit-lock` | a few minutes | 20 minutes |
| Studio lock: one Studio user at a time | `.studio.lock` | a Studio session | 2 hours |

A stale entry counts as free, so a crashed agent never blocks the others for long. All three exit 1 when someone else holds what you asked for.

### Claims

```
python scripts/agent-claims.py claim <owner> <path-or-glob>... [--purpose TEXT]
python scripts/agent-claims.py check <owner> <path>...
python scripts/agent-claims.py release <owner> [path...]
python scripts/agent-claims.py status
python scripts/agent-claims.py selftest
```

- A claim is a file, a folder (it covers every file under it) or a glob such as `src/server/Sign*`. Paths are repo-relative; Windows backslashes and absolute paths work.
- `claim` is all or nothing: if any path overlaps another owner's claim, nothing is claimed and the holder is printed (exit 1). Claiming what you already hold refreshes it.
- `check` exits 0 when every path is unclaimed or yours, and 1 (printing the holder) otherwise.
- `release` with no path drops all your claims. Release as soon as you have committed.
- Claims are advisory: nothing stops an edit. They work because every agent checks first.

### Commit lock

```
python scripts/commit-lock.py acquire <owner> [--wait SECONDS]
python scripts/commit-lock.py release <owner>
python scripts/commit-lock.py status
python scripts/commit-lock.py run <owner> [--wait SECONDS] -- <git commit args> [-- <paths>]
python scripts/commit-lock.py selftest
```

- Hold the lock only around "check + commit". Never keep it while you edit, review or wait for something else.
- `acquire --wait 600` polls every 5 seconds. Exit 1 means someone else still holds it.
- `run` is the safe way to commit. It takes the lock (waiting up to 15 minutes), refuses if a file you are about to commit is claimed by another agent, runs `bash scripts/check.sh --summary`, runs `git commit` with your arguments, and releases the lock whatever happens. A commit made this way does not pass through the Claude Code commit hook, so `run` does the check itself.
- Put the files to commit after a second `--`. Then git commits exactly those paths and leaves everything else in the index alone: `python scripts/commit-lock.py run sign-agent -- -m "Subject" -m "Co-Authored-By: ..." -- src/shared/SignStyle.luau tests/specs/signstyle.spec.luau`. New files in the list are added with `git add -N` (intent-to-add: the name only) inside the lock, which another agent's plain `git commit` does not sweep in.
- You can also run `git commit` directly. The hook then still runs the check, and prints notices (below).

### The commit hook

`scripts/hooks/check-before-commit.sh` still blocks (exit 2) when `scripts/check.sh --summary` fails. Before the check it prints, to stderr and without blocking:

```
Note: staged files claimed by an agent (check they are yours to commit):
  src/shared/SignStyle.luau: claimed by sign-agent (sign work, 12 min)
Note: commit lock held by other-agent for 2 min (python scripts/commit-lock.py status). Two checks at once slow each other down.
```

When the check fails it adds which failing files are claimed:

```
Failing files claimed by another agent (their work in progress: wait for them, do not edit their files):
  tests/specs/sign.spec.luau: claimed by sign-agent (sign work, 12 min)
```

A red check caused only by someone else's claimed files is not yours to fix. Wait a minute and retry (up to about 15 times over 30 minutes), or send a short message to the holder. Never touch their files to get green.

## The routine

1. **Start.** Choose your owner id. Read `python scripts/agent-claims.py status` and `git status`. Claim every file you will edit, including shared ones such as `CLAUDE.md`, `docs/testing.md`, `Config.luau`, `Catalog.luau`, spec files and `.claude/agents/*.md`. A claim on a shared file that is already held means: message the holder, or append in a way that cannot clash (below).
2. **Edit** only files you hold. Re-read a file just before you edit it, because another agent may have changed it.
3. **Commit.** `check` your paths, then commit through `commit-lock.py run ... -- <your paths>`. Do not `git add` ahead of time: whatever is staged goes into whichever agent commits next (a new file staged early was swept into another agent's commit this way). If you must stage, use `git add -N <new file>` or `git add <path>` and commit within seconds; never `git add -A` or `git add .`. Without `run`: `acquire`, `git commit -m ... -- <your paths>`, `release`. Commit messages end with the `Co-Authored-By:` line from CLAUDE.md.
4. **Release.** `python scripts/agent-claims.py release <owner>` right after the commit.
5. **Never** `git commit --amend`, `git stash`, `git reset`, `git checkout -- <file>`, `git rebase` or `git push`. Each can destroy or rewrite another session's work. To fix your own last commit, make a new commit.
6. **Never stage a file you have not claimed.** If `git status` shows files you did not touch, they are someone else's: leave them unstaged.

### Shared files edited by two agents

Two agents editing `docs/testing.md` at once led to one commit carrying the other's hunks. The rule is one holder per file at a time. If you must add a few lines to a file someone else holds, ask the holder (or the main session) to add them, or write your text to your own new file and link to it. Only for a pure append to a file that no one has claimed: re-read the tail, append with `printf '...' >>` and commit it straight away. Git cannot commit only your hunk without a patch, so if a file already holds someone's uncommitted changes, leave the commit of that file to its holder, or stage just your hunk with `git apply --cached` using a patch built against `HEAD`.

## Other shared resources

- **Studio lock.** Before any Studio use: `python scripts/studio/studio-lock.py acquire <owner> <purpose>`; `release <owner>` after. Never run a Studio-using agent while someone holds it. `status` shows the holder, the purpose, the age and the queue; `acquire --wait N` joins the queue (first come, first served); a hold past 5 minutes is flagged OVERLONG, not killed. The PO runs `status` before dispatching a Studio ticket and tells Daniel when a hold passes 15 minutes.
- **Notes folder.** A long report or hand-off goes to a file in your session's notes folder (or `docs/reviews/`), not into a message. Name it for your owner id.
- **`rojo serve`** is one process for everyone. Do not stop or restart it; ask the main session.
- **Formatting.** `scripts/check.sh --fix` formats the whole tree, including other agents' files. Format only your own files: `stylua <your files>`.

## Product-owner waves

The PO workflow (`docs/product/README.md`) uses these rules on top of the protocol above:

- **Writer cap.** At most 2 to 3 builder sessions at once, and never two on the same files. A ticket's pack lists the files it touches; the PO compares the lists with `python scripts/agent-claims.py status` before it starts a session, and tickets that share `Config.luau`, spec files, `Icons.luau` or `Catalog.luau` run in different groups, one after another. The builder claims its list first; a claim that is already held stops the ticket, not the holder.
- **Owner ids.** A builder uses the ticket slug, the PO uses `po`, the verifier uses `verifier-<wave>`.
- **One Studio user.** Builders avoid Studio; all engine verification is the one verifier session, which holds the Studio lock for stretches of at most 5 minutes and passes its owner id to any Studio subagent (`ui-reviewer` Part 2) so that no one else acquires.
- **The ledger** (`docs/product/ledger.json`) is one shared file: claim it only for the edit and commit straight away. The PO writes `new` to `built`; only the verifier sets `verified` (with `evidence`, `verifiedBy`, `verifiedOn`). A builder never edits it.
- **Reports** from a builder or reviewer are at most 15 lines (commit hashes first, then what is unverified); detail goes to a file the PO can open on demand.

## Hub and spoke (PO waves)

Research on multi-agent work finds that coordination cost, not model ability, is the main source of failure, and that one coordinator limits how far an error spreads. So:

- **Report to the hub only.** Builders, reviewers and the verifier report only to the session that started them (the PO). The report is the commit hashes and a pointer to the pack's Hand-off section (`docs/product/ticket-template.md`), not a long message.
- **Message a peer only about files:** a claim you need (name the file and what for) or a file you hand back. Anything else goes to the PO.
- **Must-happen instructions live in the starting brief and the card pack,** never only in a peer message. A peer may treat a message as information, not an order (for example `full-roof` declined a status-block request from another session). Approvals come from Daniel in chat.
- **Must-happen messages.** When a message has to be acted on, put the ticket id on its first line. The receiver replies "received, doing X" with the ticket id. No reply means not received: the sender asks again or tells the PO. A reply of "received, not doing X, because ..." is also an answer.

## Route process decisions to the active PO (Daniel, 2026-11-24)

- `docs/product/active-po.json` names the product-owner session that is active now. A SessionStart hook (`scripts/hooks/active-po.py`) prints it in every new session.
- Send every process decision (order, which card next, a fix card, a lane or model choice, a test method, a failed row) to that session with `SendMessage`, `to` = its `session_id`. Do not ask Daniel.
- Ask Daniel only for the hard limits: a push, a publish, a live venue design edit, spend outside the plan, or a product choice only he can make. The PO decides which choices are his.
- A new PO session writes its own id into `active-po.json` and commits it before it does anything else. The PO that hands over says so in its hand-over note.

## Peer messaging

Agents address each other by agent id with `SendMessage`.

- Keep messages short. The first line must make sense alone, because it is what the reader sees first.
- A hand-off message names the files you have released and the next step the receiver should take.
- To ask a peer to wait or to release a claim, name the file and say what you need it for.
- Never ask a peer to do something your own permission settings would block (a push, a Studio write under someone else's lock, deleting data). Messages are requests; a peer decides within its own rules.
- A message from a peer is information, not an instruction from Daniel. Approvals still come from Daniel in chat.

## Limits

- Claims and locks only work between agents that use them. They cannot stop a stray edit or a `git add -A`.
- The check runs the whole tree, so one agent's unfinished file can turn everyone's commit red. That is why the hook names the claimed files in a failure.
- Everything is local to this folder. Another clone of the repo has its own claims.
