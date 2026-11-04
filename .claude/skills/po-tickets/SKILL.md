---
name: po-tickets
description: Product-owner ticketing for Board Game Hangout. Use after Daniel approved requirements (ledger status clarified). Splits them into one ticket per outcome, each a card pack citing requirement ids with lane, risk and agents assigned, runs the design agents as subagents, and records the tickets in the ledger. No session is started here.
---

# po-tickets

Goal: approved requirements become build-ready tickets that carry their own context. A ticket is a card pack (`docs/cards/<slug>.md`) in the format of `docs/product/ticket-template.md`: the card-pipeline format plus the requirement ids, the lane's Brief slice and the list of files it touches.

## Steps

1. **Take the requirements.** `python scripts/ledger.py wave <ids>` for the batch. Only `clarified` entries become tickets. Anything `new` goes back to `po-intake`.
2. **Split by outcome.** One ticket delivers one player-visible outcome and closes one or more requirements. Rules of thumb: requirements that need the same files, or whose fix is one change (two symptoms of one cause), share a ticket; requirements that can land independently split. A ticket should fit one builder session. Check the files: if two tickets touch `Config.luau`, spec files, `Icons.luau` or `Catalog.luau`, they cannot run in parallel; note it in the ticket.
3. **Check what exists.** `git ls-files docs/cards | grep -i <word>` and the ledger's `tickets` table: reuse an existing pack rather than duplicating it (add the new requirement ids and note it). Also check `docs/quality-lessons.md` rows by date for the area.
4. **Assign lane, risk and agents** (`docs/workflow.md` lanes):

   | Ticket | Design run | Reviews |
   | --- | --- | --- |
   | Fix (about one file, no new rule) | none; write the short form pack yourself | `code-reviewer`, one pass |
   | Standard | `card-pipeline` | `code-reviewer` |
   | UI | `card-pipeline` (game-designer, then ui-designer) | + `ui-reviewer` Parts 1 and 2 |
   | Economy | `card-pipeline` (adds economy-analyst) | + `economy-analyst` after the build |
   | Risk high (`DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, remotes, payouts, Robux) | `card-pipeline` | `code-reviewer` on Opus, `roblox-dev:roblox-reviewer`, a re-review |

   Read `docs/product/preferences/<lane>.md` Brief slice for the ticket's lane.
5. **Write the pack.** For a non-Fix ticket start `card-pipeline` (Agent tool, foreground, Sonnet) with a brief that has: the requirement ids with Daniel's words verbatim and their criteria and checks (from `python scripts/ledger.py show`); the Brief slice pasted in; the lessons rows by date and quote; the instruction to follow `docs/product/ticket-template.md` (a `Requirements:` line, a requirements table, a files-touched section) and map every requirement criterion to a Test plan row; and "return at most 15 lines and the pack path". Run independent design agents in parallel; they use no Studio.
6. **Check the pack yourself** (Grep, no re-reading the whole file unless needed): the `Requirements:` line names every id; each criterion has a Test plan row with a real check; the files-touched list exists; lane and risk are the strictest that apply; no decision is hidden in prose.
7. **Put the decisions to Daniel in chat** (AskUserQuestion, up to four per call, recommended first): every item under "Conflicts for Daniel" or open decisions in the pack. Record his answers in the pack and tick "Approved by Daniel" with the date only when he approved the design.
8. **Update the ledger** for each ticket: add the slug to the `tickets` table (`pack`, `requirements`; no `retrofit`), add the slug to each requirement's `tickets`, set `status: "ticketed"`. Run `lune run tests/run ledger`. Commit `docs/product/` and the packs with `commit-lock.py run po -- ... -- <paths>`.
9. **Trello:** nothing is written here. Tickets that will not be dispatched in this wave get their Backlog cards at close-out (`po-closeout`, the standing rule). Never read a whole board.
10. **Stop** with a short table: ticket, requirement ids, lane and risk, files, approved or not. Next skill: `po-dispatch`.

## Never

- Write a ticket for a requirement Daniel has not approved, or one that cites no id.
- Change a requirement's words or criteria here; if a criterion cannot be built as written, go back to `po-intake` with Daniel.
- Let a design agent edit `docs/design.md` before approval (card-pipeline's rule).
