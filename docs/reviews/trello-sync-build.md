# Trello sync build (scripts/trello-sync.py)

Tooling ticket, owner `trello-sync`. One-way sync, ledger to Trello. No game code, no Studio, no ledger change. Nothing was written to Trello while building.

## What was built

- `scripts/trello-sync.py`: dry run by default, `--apply`, `--create-lists`, `--only R-0043`, `--adopt R-0043=<short link>`, `--selftest`.
- `docs/product/trello-map.json`: empty map (`cards: {}`) so the first apply creates every card and records the ids.
- Docs: `docs/product/README.md` ("Trello sync"), `.claude/skills/po-closeout/SKILL.md` step 3, `docs/workflow.md` (the "Trello stays a view" bullet).

## Rules as built

| Rule | How |
| --- | --- |
| Status to list | new, clarified: Requested; ticketed: Ticketed; built: "Built, to verify"; verified: Verified; wontfix: archive (only if a card exists) |
| One card per requirement | name `R-0043 <first sentence of the words, at most 60 chars>`; tickets are lines in the description |
| Description | under 1,500 chars: Daniel's words, criteria one line each, tickets with pack path and a one-line status (first sentence of the ticket note), evidence paths, trimmed notes, a footer. Shrinks in steps, footer always kept. Selftest checks all 48 real requirements |
| Idempotent | the map holds requirement id to card id; a mapped card is fetched and compared on name, description and list; only differences are written |
| Never touched | a mapped card with label `Needs Human` or `For Game Project` (found by name, plus the known id) is skipped; a card not in the map is never written; an archived or missing mapped card is skipped and reported |
| Never | deletes (archive only for wontfix), comments, board-wide card fetches |
| Calls made | lists, labels and the Backlog list (names and labels only, about 200 cards) once; one GET per mapped card; responses over 300,000 chars abort the run |
| Credentials | `TRELLO_KEY`, `TRELLO_TOKEN_WRITE` (reads use `TRELLO_TOKEN_READ` when set) from the process or Windows user environment, sent in an Authorization header, never printed or stored. Missing: offline dry run, `--apply` refuses |
| Lists | missing lists are listed in the plan; created only with `--apply --create-lists` (position top, so Requested, Ticketed, Built, Verified sit left of the others) |
| Crash safety | the map is saved after every created card, so a stopped run cannot duplicate cards |

## Checks

- `python scripts/trello-sync.py --selftest`: all passed (status to list, name, description cap, skip rules, plan idempotency, archive-not-delete, title matching, the real ledger). No network. `scripts/check.sh` has no Python step (the same holds for `scripts/ledger.py`), so the selftest is run by hand.
- Dry run against the real board (reads only): see below.

## Dry run against the current ledger (2026-11-16)

- Board lists today: Backlog, Current Sprint, Done, Game Ideas, In Progress, In Review. Backlog holds 202 cards. Two protected labels found.
- 48 cards to create: Requested 2, Ticketed 9, "Built, to verify" 27, Verified 10. 4 lists to create.
- Title matches with existing Backlog cards: 23 requirements, 52 cards. Most are per-task Build or Verify cards that only cite the requirement id in the title (for example #204 "Build: Bumper cars rink and ride (R-0044)"), not a card that is the request. Real adoption candidates: #121 for R-0013, #114 for R-0023, #112 for R-0025, #111 for R-0026, #178 for R-0038, #59 for R-0014 and R-0016 (check). Nothing was adopted.
- Hand-made cards named by number in the ledger notes (for example Backlog 263 to 267) are not matched unless the number is in the notes; `--adopt` links one by hand.

## Not checked

- No write call was made, so create, move, update, archive, list creation and `--adopt` against Trello are untested against the live API (the pure plan is covered by the selftest). Run the first write on one card (`--only`) and look at it.
- The `Needs Human` label was found by name only through the labels call; a card carrying it was not seen in the plan because none is mapped.
- Done and the other existing lists are not read, so adoption hints come from the Backlog only.
- Cards created in a list that Daniel later drags elsewhere are moved back on the next apply (the list follows the status). Say so before the first write.

## Recommended approval

Lists: `Requested`, `Ticketed`, `Built, to verify`, `Verified`; wontfix archived. First write on a single card:

```bash
python scripts/trello-sync.py --apply --create-lists --only R-0044
```

then check the card on the board, then `python scripts/trello-sync.py --apply` for the rest. Note the board already has Current Sprint, In Progress and In Review lists; they stay unused by the sync.
