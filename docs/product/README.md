# Product-owner (PO) workflow

A thin layer over `docs/workflow.md`, the agents, the card packs and the quality lessons. It exists because feedback reached sessions as chat briefs: requirements were cut off or misread, "done" meant "a session said so", and nothing tied a request to proof. Approved by Daniel 2026-11-04. The design basis is Anthropic's orchestrator-worker and long-running-harness write-ups, spec-driven development (spec, plan, tasks, tied back) and BMAD story files; cost is why writers are capped and agents report briefly.

## The files

| File | What it is |
| --- | --- |
| `ledger.json` | One entry per Daniel request (`R-0001` ...): his words, acceptance criteria with a check each, lane, status, tickets, evidence. Also the ticket table. Checked by `lune run tests/run ledger`; read with `python scripts/ledger.py summary\|sweep\|show\|wave`. |
| `preferences/<lane>.md` | What Daniel prefers, per lane (ui, venue, game-design, economy, process): a **Brief slice** that goes into briefs, his rules by date, his decisions, a **Corrections log**. |
| `progress.md` | The hand-over note: in flight, next, open decisions, Backlog card ids. |
| `ticket-template.md` | The card pack plus requirement ids. |
| `verifier-brief.md` | The brief for the one verification session per wave. |
| `.claude/agents/product-owner.md` | The PO's charter. Skills: `po-intake`, `po-tickets`, `po-dispatch`, `po-closeout`. |

Two meanings of "lane" (kept separate): the **product lane** in the ledger and the preferences (`ui`, `venue`, `game-design`, `economy`, `process`) says whose preferences apply; the **verification lane** in a card pack (Fix, Standard, UI, Economy, Risk high; `docs/workflow.md`) says which reviewers run. `docs/ideas/ledger.json` is the unrelated game-ideas intake.

## Statuses and who may set them

| Status | Meaning | Set by |
| --- | --- | --- |
| `new` | Recorded in Daniel's words; criteria not agreed | PO (`po-intake`) |
| `clarified` | Criteria read back and approved by Daniel in chat | PO |
| `ticketed` | Cited by an approved or drafted ticket (card pack) | PO (`po-tickets`) |
| `built` | Committed and offline-reviewed; not proven in the engine | PO, after the builder's commit and reviews |
| `verified` | Every criterion run by the verifier, evidence attached | **Verifier lane only**, with `evidence`, `verifiedBy: "verifier"`, `verifiedOn` |
| `wontfix` | Daniel dropped it; the reason is in `notes` | PO, on Daniel's word |

Rule from Anthropic's harness: an agent flips the flag only after end-to-end testing. Here, a requirement without an evidence path cannot be `verified` (the spec fails). `python scripts/ledger.py sweep` lists everything not yet verified.

## The flow of one wave (one playtest or one batch)

1. **Intake** (`po-intake`): Daniel talks. The PO reads each request back with criteria and checks, detects cut-off messages and asks. Daniel approves in chat. Nothing starts before that.
2. **Tickets** (`po-tickets`): one ticket (card pack) per outcome, citing requirement ids, lane and agents assigned; design runs as subagents (`card-pipeline`, `game-designer`, `ui-designer`, `economy-analyst`); Daniel approves design decisions in chat.
3. **Dispatch** (`po-dispatch`): the PO shows the plan (order, parallelism, files, Studio need, model) and waits for approval. Then one session per build ticket from the session brief template; at most 2 to 3 writers at once, never two on the same files; reviews as subagents. After the approval the wave runs unattended and stops only for decisions.
4. **Verify**: one verifier session per wave (`verifier-brief.md`) runs each requirement's acceptance checks, in Studio where needed, and is the only role that sets `verified`.
5. **Close-out** (`po-closeout`): evidence check against the ledger, every leftover becomes its own Backlog ticket (`docs/workflow.md`, Close-out rule), one digest to Daniel.

The ledger and card packs are the source of truth; the Trello board mirrors the ledger through `scripts/trello-sync.py` (below). Daniel's decision cards (label `Needs Human`) stay manual.

## Trello sync

`python scripts/trello-sync.py` is a one-way sync, ledger to Trello (it never reads Trello back into the ledger). With no flags it prints a plan (cards to create, move, retitle, re-describe) and writes nothing; `--apply` performs it; `--selftest` runs offline checks.

- One card per requirement, `R-0043 <short words>`, in the list for its status: new or clarified in "Requested", ticketed in "Ticketed", built in "Built, to verify", verified in "Verified"; wontfix cards are archived. The description (under 1,500 chars) holds Daniel's words, one line per criterion, the tickets with pack path and a one-line status, evidence paths and trimmed notes. Tickets are not separate cards.
- The requirement-to-card map is `docs/product/trello-map.json`; re-runs change only what differs.
- Missing lists are created only with `--create-lists`. `--only R-0043` limits a run; `--adopt R-0043=<short link>` links an existing hand-made card (the dry run lists likely title matches but never adopts one).
- Hard rules: it never touches a card labelled `Needs Human` or `For Game Project`, nor any card not in the map; it never deletes (archive for wontfix only), never comments and never fetches the whole board's cards.
- Credentials: Windows user variables `TRELLO_KEY` and `TRELLO_TOKEN_WRITE` (reads use `TRELLO_TOKEN_READ` if set). Without them the dry run is offline and `--apply` refuses.

## Rotation and the session-start routine

One PO session per wave, or at about 150k tokens (`get_usage`). The PO is disposable because its state is files: before it ends it updates `progress.md` and commits `docs/product/` (through `commit-lock.py`). A fresh PO session starts with this prompt:

> You are the product owner for Board Game Hangout. Read `.claude/agents/product-owner.md` and follow its session-start routine. Then ask me what is on my mind.

**A PO session is always top level (Daniel, 2026-11-25).** The old PO that starts the next PO with `start_session` calls `detach_session` on the new session id right after the start. The new PO also checks itself at step 0 and calls `detach_session` "self" if it still has a parent. A nested PO is archived together with the old PO, and the old PO gets its turn notes.

The routine (about 10k tokens): `docs/product/progress.md`; `python scripts/ledger.py summary` and `sweep`; the **Brief slice** of the preference pages for the lanes in play (not the whole pages); `python scripts/agent-claims.py status`.

## Hub and spoke, hand-off and the Studio queue

- **Hub and spoke:** builders, reviewers and the verifier report only to the PO session that started them; they message other sessions only about file claims or to hand a file back. What must happen is in the starting brief and the pack, never only in a peer message. A must-happen message carries the ticket id and the receiver replies "received, doing X"; no reply means not received (`docs/agent-coordination.md`, Hub and spoke).
- **Hand-off:** every ticket's pack has a "Hand-off" section (done, unverified, files held, what the next session needs, outstanding items with Backlog card names) that the builder fills before it ends; the verifier ends its report with the same block. Chat reports are hashes and a pointer.
- **Studio queue:** `python scripts/studio/studio-lock.py status` shows holder, purpose, age and queue. A stretch is at most 5 minutes; a longer hold is flagged OVERLONG (never killed). The PO runs `status` before dispatching a Studio ticket and tells Daniel as soon as a hold passes 15 minutes.

## Close-out drafts

`python scripts/po/closeout-drafts.py docs/reviews/<wave>-verify.md` reads a verifier report's "Outstanding items" (and any finding they do not name) and prints one draft per item: short card name, steps, "Done when", report path, requirement ids, `Needs Human` (human-only) or builder/verifier, and a `[Game]` comment for each existing Backlog card the item names. It never calls Trello or writes a file; the PO confirms, searches the board and posts (`po-closeout` step 3).

## Limits

- At most 2 to 3 writer sessions at once, none on the same files (claims enforce it, `docs/agent-coordination.md`); one Studio user; Sonnet by default, Opus only for Risk-high tickets; agents return at most 15 lines and write the rest to files.
- The PO writes no game code, uses no Studio, and never sets `verified`.
- Daniel's corrections are written to the matching preference page in the same turn he gives them; a flaw he points out also becomes a lessons row with a check (`docs/quality-lessons.md`, rule 2).
