# Preferences: process lane

How Daniel wants work run: approvals, tokens, tasks for him, Studio, git. Read at PO session start; paste the **Brief slice** into every brief (it is short). Sources: memory notes `ask-for-approvals-in-chat`, `daniel-tasks-as-trello-cards`, `feedback-capture-lessons-for-agents`, `feedback-token-care`, `one-studio-user-at-a-time`, `studio-mcp-gotchas`, `scripting-on-windows`, `feedback-check-name-before-new-module`; `docs/workflow.md`; `docs/agent-coordination.md`.

## Brief slice

- **Finish what is open before new major features (Daniel, 2026-11-18).** Do not ticket, dispatch or start a new major feature while approved tickets, a pending publish or a verifier wave are still open. New major requests are written to the ledger and parked (status stays `clarified`, note says why), and the PO tells Daniel what they wait behind. Small fixes (the tiny-fix lane) and bugs on things already built may still go in. Daniel can lift the hold in chat.
- **Daniel is asked in the chat,** with options and a recommendation first, and the answer is recorded. Not in a card pack, a report or a checklist.
- **Token cost matters a lot.** Fresh session per milestone or about 250k tokens (PO: 150k); batch tool calls; `studio-lock.py acquire --wait`, never a polling loop; Grep or line ranges, not whole big files; Sonnet by default, Opus only for Risk high; agents return at most 15 lines and write the rest to a file.
- **One writer per file, one Studio user.** Claim before editing (`scripts/agent-claims.py`), commit through `commit-lock.py run <owner> -- ... -- <paths>`, stage by path, never `git add -A`, amend, stash, reset, rebase or push. `git ls-files | grep -i <name>` before creating a module.
- **Studio:** read `docs/studio-gotchas.md` first; take the lock for one stretch of at most 5 minutes; never `require` `Shared.Net` from the server datamodel.
- **Scripts on Windows:** write multi-line Python or Luau with the Write tool, open files with `encoding="utf-8"`, keep CRLF.
- **When Daniel flags something that looked wrong,** the same session adds a row to `docs/quality-lessons.md` with a check that exists, and the brief names the lessons that apply.
- **Close-out:** every outstanding item becomes its own Backlog card before a session ends; Daniel's own tasks are `Daniel: <task>` cards with numbered steps and a "Done when" line in the first comment. Trello writes happen only under that rule or when Daniel asks.
- **UI mockups pass a judge before Daniel sees them (2026-11-04).** The PO builds a rubric from his feedback (`docs/product/arcade-retro-rubric.md` for the arcade), an independent Haiku subagent scores every game 1 to 10 on every line, and design repeats until every line is 8 or more. The PO also renders every frame itself first. Daniel then reviews.
- **Decide routine matters yourself; ask only for the hard limits (Daniel, 2026-11-23).** Daniel wants to launch fast. Do not ask him to confirm routine steps: starting builders, reviews, Studio stretches on the plan, ordering, small fixes, Trello write-back. Pick the best option, do it and report in one line. Ask only before a push, a publish, a venue edit that changes the live design, spend outside the plan, or a product choice only he can make. This lifts the "wait for approval before each build or Studio session" step of `po-dispatch` for an approved launch scope.
- **Process decisions go to the active PO session (Daniel, 2026-11-24).** `docs/product/active-po.json` names it and a SessionStart hook prints it. Every session sends process decisions there by `SendMessage`; only the hard limits reach Daniel. A new PO writes its id there first.
- **`Needs Human` is only for what Claude cannot do (Daniel, 2026-11-24).** A card gets the label only when Claude cannot complete it even when told to: account, Creator Hub, publish, group upload, a second real client, money, signing. Decisions and "say go" cards are not `Needs Human`; the PO asks in chat or decides.
- **Chat replies to Daniel are short STE (2026-11-23).** A Stop hook (`scripts/hooks/ste-reply-check.py`) lints each reply with `scripts/ste-lint.py` and sends the flags back once. Keep replies short: result first, at most about 15 lines, long detail in a file, no big tables. Address Daniel as "you".
- **Done means verified.** A requirement is `verified` only when the verifier lane attaches evidence; "a session said so" is `built`.
- **A live bug starts with a sync check (2026-11-14, R-0021).** The published place can lag git: the 'E does nothing' report came from a place running an older MogService while every test on git passed. Before any investigation or verification of a live or playtester-reported bug, run `scripts/studio/studio-hashes.luau` (Edit datamodel) and `python scripts/studio/compare-hashes.py <file>` and expect `0 differ`; if Studio differs, sync with Rojo (Disconnect, Connect, Accept) and publish before anything else. Tell Daniel the place needs a Rojo accept and a publish after every build phase he wants live.

## Rules Daniel has stated (with dates)

| Date | Rule |
| --- | --- |
| 2026-11-01 | Approvals are asked in the chat. |
| 2026-11-02 | Tasks for Daniel become `Daniel: <task>` Backlog cards. |
| 2026-11-02 | A flaw he points out becomes a lesson row and agents are made aware. |
| 2026-11-03 | Use fewer tokens: short sessions, batched calls, lean subagents. |
| 2026-11-04 | Every outstanding item becomes its own Backlog ticket at close-out (the Close-out rule). |
| 2026-11-04 | Feedback batches go through a product owner: requirements read back and approved before work starts, proof before "done", one session he talks to. |

## Decisions Daniel made

- The PO workflow (this folder) approved 2026-11-04: a dedicated disposable PO session, a requirements ledger, preference pages, skills for intake, tickets, dispatch and close-out, one verifier session per wave.
- Not yet answered by Daniel, so these are defaults until he says otherwise: the repo is the source of truth and Trello is a view; a wave runs unattended after plan approval and stops only for decisions.

## Corrections log

| Date | Correction | Change here | Req |
| --- | --- | --- | --- |
| 2026-11-04 | (seeded from memory notes and `docs/workflow.md`) | whole page | none |
| 2026-11-23 | "take more autonomy over decisions like this because it has been slowing down the development process asking for follow-ups on every little piece" | Brief slice bullet "Decide routine matters yourself" | none |
| 2026-11-23 | "How do we make you consistently respond to me in that style" (answer: "1 and 3": Stop hook plus shorter replies) | Brief slice bullet "Chat replies to Daniel are short STE" | none |
| 2026-11-25 | "how do we make sure that PO sessions are always top level in the future?" | Step 0 of `.claude/agents/product-owner.md` (detach self) and README "Rotation" (the old PO detaches the new one) | none |
| 2026-11-24 | "cards that need someone to "say go" should not qualify as "needs human". "Needs human" is for cards you are incapable of completing by yourself if i told you to complete them." | Brief slice bullet "`Needs Human` is only for what Claude cannot do"; workflow.md and po-closeout | none |
| 2026-11-24 | "can we make sure that all roblox related process decisions are routed to whichever product owner session is active" | Brief slice bullet "Process decisions go to the active PO session"; `docs/product/active-po.json`, `scripts/hooks/active-po.py` | none |
| 2026-11-23 | "You dont need to ask me for permission to save the place" | Brief slice bullet "Decide routine matters yourself": `save_place` is no longer a hard limit (Claude saves the open place and never publishes) | none |
| 2026-11-18 | "let's prioritize finishing the outgoing tasks before we add new major features to the backlog" | Brief slice bullet "Finish what is open before new major features" | R-0053 parked |
