# Build note: sync-to-head.py and closeout-drafts.py (owner `tooling-sc`, 2026-11-19)

Two small offline tools the PO asked for to cut round trips. No Studio, no lock, nothing pushed, published or saved.

## `scripts/studio/sync-to-head.py` (a verifier's first Studio step when Rojo is down)

- **Input:** the `studio-hashes.luau` output (preferred: it also finds scripts that exist only in Studio) or the printed output of `compare-hashes.py`.
- **Plan (the default, a dry run):** compares each Studio hash with git HEAD's bytes (not the working tree), lists the scripts that differ, and prints the re-check commands (`studio-hashes.luau`, `compare-hashes.py`, expect `0 differ`) and the one-line report sentence ("Studio was brought to HEAD by a script push of N scripts: ...").
- **`--apply`:** also checks the backup receiver is up, that its `/src/<path>` route serves HEAD's bytes for every script, and prints a Luau snippet for `execute_luau` (Edit). The snippet downloads each script from the receiver, checks the hash again, and only then assigns `Source`; it prints `ok` per script and touches nothing else. The script itself never talks to Studio: Studio pulls.
- **Refuses (exit 2, says why):** a script only in Studio, a script only in git HEAD or missing in Studio (a new script needs a Rojo sync), a line not under `shared/ server/ client/` (a venue or part line), more than `--max` (default 12) differing, and a differing file whose working copy is not HEAD (the receiver serves the working tree, so it would push another agent's half-done edit). Exit 1: git or receiver failure. Exit 64: usage.
- **Edge decided without asking:** the working-copy guard is mine, not in the brief; without it the `/src/` route could push uncommitted edits while builders share the tree. Cost: it can refuse while another builder holds a dirty file in the diff; the message says to wait for their commit.

## `scripts/po/closeout-drafts.py`

Input: a verifier report. Parses "Outstanding items" bullets and the findings table (a finding that no bullet names as "finding N" gets its own draft), the Result table (to map a Backlog number or a distinctive word to a requirement id), and `docs/product/trello-map.json` (requirement card link). Prints per item: short title (at most 60 chars), steps, "Done when" (guessed from the wording, or a TODO for the PO), report path, requirement ids (marked inferred when the item does not name them), builder / verifier / human-only (label `Needs Human`, plain title), and a `[Game]` comment per existing Backlog card the item names. It never calls Trello and writes no file. The classification and the "Done when" are heuristics from the wording: the PO confirms each draft.

## Tested offline

- `python scripts/studio/sync-to-head.py selftest` (about 1.4 s): hash equals `compare-hashes.py`'s; input parsing (raw hashes, compare tuples); in a temp git repo: nothing differs, two differ, only-in-Studio, missing-in-Studio, venue line, over the maximum, dirty working copy (refused, and fine when Studio already equals HEAD), compare-style input, empty input; with a local fake receiver serving the working tree like `/src/`: `--apply` prints the snippet with HEAD's hash, the snippet checks the hash before it assigns, a file edited after the plan is refused, receiver down gives exit 1. A manual dry run on the real tree (two doctored hashes) printed the plan; `--apply` on a dead port said how to start the receiver.
- `python scripts/po/closeout-drafts.py selftest`: on fixtures copied from `1118-rerun-verify.md` (9 drafts: human-only publish naming card 300; comment on 282 and 298 with R-0026 and R-0051 from the Result rows; builder items; the uncovered finding 5) and `bumper-fixes-verify.md` (9 drafts: four human-only, 317 and 318 comments). Fixtures: `tests/fixtures/closeout/`.
- `tests/specs/pytools.spec.luau` runs both selftests, runs the drafter on the two real reports, and checks the docs name the tools.

## Only a verifier run can prove

- That `execute_luau` (Edit) can run the printed snippet and assign `Source` in a real open place with `HttpService` enabled, and that the re-check then says `0 differ` (the earlier manual pushes did the same steps; the snippet is new).
- That the receiver process a verifier starts is current (an old process serving an old tree is caught by the `--apply` hash check, not prevented).
- Whether the closeout drafts read well enough for a real wave (the heuristics were tuned on two reports).

## Left for the PO

`docs/product/verifier-brief.md` holds the PO's own uncommitted edits (batching policy, standing rule). I replaced only the "once it exists; until then by hand" phrase with the command and did **not** commit that file: the PO commits it with their change.
