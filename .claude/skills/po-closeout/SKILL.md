---
name: po-closeout
description: Product-owner close-out for Board Game Hangout. Use when a wave's verifier has reported, or when a PO session ends or rotates. Checks every requirement's status against its evidence in the ledger, turns every leftover into its own Backlog ticket under the standing close-out rule, updates progress.md and sends Daniel one digest.
---

# po-closeout

Goal: leave nothing only in a chat message, report or note, and tell Daniel the truth in one message.

## Steps

1. **Read the verifier's report** (`docs/reviews/<wave>-verify.md`, the table first) and run `python scripts/ledger.py wave <ids>` and `python scripts/ledger.py sweep`.
2. **Evidence check.** For each requirement in the wave: is `verified` backed by `evidence` paths that exist, `verifiedBy: "verifier"` and a date? Run `lune run tests/run ledger`. A `verified` entry without evidence, or one that you or a builder set, is reset to `built` with a note, and Daniel is told. Do not set `verified` yourself.
3. **Leftovers.** List every item that is still open: a criterion that failed or was blocked, a requirement still `built` or `ticketed`, a reviewer's outstanding item, a follow-up a session named, a decision Daniel has not made, a task only Daniel can do. **Each becomes its own Backlog ticket** (`docs/workflow.md`, Close-out rule):
   - **run `python scripts/po/closeout-drafts.py docs/reviews/<wave>-verify.md` first**: it prints a draft card (name, steps, Done when, requirement ids, human-only or not) and a `[Game]` comment per existing card number for every outstanding item; it posts nothing, so check and post them yourself;
   - check for an existing card first (`trelloSearch`, or `list_by_list` on the Backlog with a small `limit`; never `list_by_board`) and comment on it instead of duplicating;
   - a task only a human can do gets the label `Needs Human` and a plain title (no `Daniel:` prefix), with a short description that holds the numbered steps and a "Done when" line (put the steps in the description, or post them before attaching the label; any comment you post on a `Needs Human` card starts with `[Game]` or `[Claude]`); A decision or a "say go" never gets the label (Daniel, 2026-11-24): ask it in chat instead.
   - every card names its pack path or report and the check that closes it (a spec, an audit script, a rehearsal row, a rubric line, or the Studio steps) and the requirement ids;
   - keep descriptions short (every move echoes them); detail goes in a comment;
   - a failed criterion also reopens its requirement: status back to `ticketed` with the finding in `notes`.
   This is Daniel's standing request for Backlog cards only; do not move or close cards.
   To refresh the requirement cards on the board, run `python scripts/trello-sync.py` (dry run, shows the plan) and, once Daniel has approved the first write, `python scripts/trello-sync.py --apply`; it mirrors the ledger one way and leaves `Needs Human` cards alone.
4. **Lessons and backups.** Confirm each flaw Daniel flagged has its lessons row and its batch-pack row (rule 6 of `docs/quality-lessons.md`); if the wave changed the venue, confirm the export to `backups/` exists and the fingerprint matches (`scripts/studio/README.md`), else add the Backlog card. Daniel saves and publishes the place; that is a `Daniel:` card.
5. **Update `docs/product/progress.md`:** what is in flight, what is next, open decisions, the Backlog card ids (also in the notes folder `trello-card-ids.md`). Keep it under 60 lines. Commit `docs/product/` through `commit-lock.py run po -- ... -- <paths>`.
6. **One digest to Daniel,** in the chat, at most 20 lines, in this order:
   - the table: requirement id, status before and after, evidence path or "not verified", and **what is live**: built / pushed / published (`git log origin/main..main` for pushed; published is Daniel's, so say "unknown, needs publish" unless he told you);
   - **UI changes:** before the digest says a UI change is built, open its contact-sheet captures yourself (Read tool) and add one line of what you saw per screen (or "not looked at" with the reason). Never present a UI change you have not looked at; if captures are missing, ticket the capture run first.
   - the stale line from `python scripts/ledger.py sweep` (requirements with no ticket after 3 days), if any;
   - what is not verified and why, in plain words;
   - the decisions waiting for him, as **one batch** of at most 4 questions through AskUserQuestion, each with a recommended answer first, so he can clear them in minutes (open Needs Human decision cards too, not only this wave's);
   - the Backlog cards created (names and ids);
   - the suggested next wave and its cost;
   - whether to rotate: "this PO session has used about N tokens; start a fresh one with the prompt in `docs/product/README.md`" (rotate after every wave or at about 150k tokens).
7. **Archive nothing** unless Daniel says yes; offer to archive finished worker sessions in one line.

## Never

- Report a requirement as done because a session said so; the word is `built` until the verifier's evidence exists.
- Leave an open item only in the digest, a report or progress.md.
- Write to Trello beyond Backlog cards and comments on existing ones.
