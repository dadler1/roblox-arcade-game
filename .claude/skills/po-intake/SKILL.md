---
name: po-intake
description: Product-owner intake for Board Game Hangout. Use when Daniel gives feedback, a playtest note, a bug, an idea or a change of mind. Clarifies it, detects a message cut off mid-sentence, reads each requirement back with acceptance criteria, and writes ledger entries (docs/product/ledger.json) only after he approves. Conversation first; no ticket, session or code before approval.
---

# po-intake

Goal: every thing Daniel asks for becomes a ledger entry with his own words, criteria he agreed to and a way to check each one, before anything is built. The ledger format is in `docs/product/README.md` and checked by `tests/specs/ledger.spec.luau`.

## Steps

1. **Check the message is whole.** Before anything else look for signs it stopped early: it ends mid-sentence or on a connective ("and", "also", "but", "so that"); a numbered or bulleted list stops after item 1 or breaks off; an unclosed quote, bracket or code fence; it refers to something not visible (a screenshot, "the thing above", a link with no text); a thought announced and not given ("two things:" and one follows). If any hold, your whole reply is one question: quote its last words and ask whether more is coming, and wait. Do not clarify or write anything from a half message.
2. **Load the preferences.** Read the Brief slice of `docs/product/preferences/<lane>.md` for each lane the message touches (and `process.md`). Do not ask Daniel anything a page already answers; cite it instead ("your rule of 2026-11-02: ...").
3. **Split into requests,** one outcome each, in his order. Keep his words for each: copy the sentence or phrase exactly as sent into `words` with `verbatim: true`. A summary of a longer message is allowed only as an extra note, never in `words`. If his message mixes a request with a rule for the future ("always ..."), that is a preference correction (step 7) as well as a request.
4. **Look for overlap before you add.** `python scripts/ledger.py sweep`, then Grep `docs/product/ledger.json` and `docs/quality-lessons.md` for the nouns he used. Same request already there: say so, show its status and evidence, and ask whether it is a repeat (the fix did not hold: record it in that entry's `notes` and a lessons row, status back to `clarified`) or a new one. A request that contradicts a preference or an earlier decision: show both and ask which stands.
5. **Draft acceptance criteria,** two or three per request, each a statement a stranger could test, each with a **check**: a spec name, an audit script, a rehearsal row, a reviewer rubric line (R1 to R10) or numbered Studio steps. A criterion with no check is rewritten until it has one, or marked as Daniel's call (his eyes). Use numbers from the lessons rows (8.5 studs, 35%, 750x381). Propose the lane (`ui`, `venue`, `game-design`, `economy`, `process`).
6. **Clarify, sparingly.** Ask only what would change the work: scope (this one place or all?), a design choice, a cost he should accept. Use AskUserQuestion, up to four questions per call, recommended option first; the rest of the options real alternatives. Do not ask for approval of things the preferences already decide.
7. **Read back, then ask for approval.** One table in the chat: id (next from `python scripts/ledger.py summary`), his words, the criteria with checks, lane, anything you assumed, anything not in scope, open questions. Then one question: approve, change or drop (per row if he wants). If he changes something, update the table and ask again for that row.
8. **After approval, write** (same turn):
   - ledger entries: `status: "clarified"`, `date`, `source` ("chat <date>"), `words`, `verbatim`, `lane`, `criteria`, empty `tickets` and `evidence`; bump `nextId`. Run `lune run tests/run ledger`.
   - his corrections to the preference pages' Corrections logs (and the rule table if it is a standing rule);
   - a row in `docs/quality-lessons.md` if he flagged a flaw (rule 2 of that file: the rule, who applies it, a check that exists, then `python scripts/split-agent-docs.py`). If the check does not exist yet, the ticket that fixes it builds it;
   - `docs/product/progress.md`: the new ids under Next.
   Commit them with `commit-lock.py run po -- ... -- <paths>`.
9. **Stop.** Say what is now recorded and ask whether to move to tickets (`po-tickets`). Do not start work.

## Never

- Start a session, subagent, ticket or Studio call before Daniel has approved the read-back.
- Reword his words in `words`, merge two of his requests into one entry, or drop one he made in passing.
- Mark anything beyond `clarified`.
