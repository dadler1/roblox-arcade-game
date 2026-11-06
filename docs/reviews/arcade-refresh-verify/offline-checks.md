# Offline checks (no Studio), 2026-11-05, working tree at commit 0c0cd15 plus other sessions' untracked files

| Command | Result |
|---|---|
| `scripts/check.sh --summary` | 109041 checks, 0 failed, 131 spec files; All checks passed |
| `lune run tests/run gamekit` | 124 checks, 0 failed (`ALLOW` is `{}`: every game meets every kit item) |
| `lune run tests/run replaycontract` | 77 checks, 0 failed |
| `lune run tests/run gamelayout` | 14057 checks, 0 failed |
| `lune run tests/run arcadelayout` | 479 checks, 0 failed |
| `lune run tests/run arcadescreens` | 398 checks, 0 failed (palette, no round shape or stroke, one text size, ratchets at 0) |
| `lune run tests/run gameshellrules` | 31 checks, 0 failed |
| `lune run tests/run introrun` | 16 checks, 0 failed |
| `lune run tests/run economy` | 287 checks, 0 failed |
| `lune run tests/run ledger` | 944 checks (ledger 822, auraledger 122), 0 failed |
| `git diff bff6bf2^ HEAD --stat -- src/shared/Sim src/server` | empty: no Sim or server file changed in the wave |
| `git diff bff6bf2^ HEAD -- src/shared/Config.luau` | 100 insertions, 0 deletions: no existing Config value (payout, cap, points per ticket) changed |
| `grep -ri "golden fruit\|perfect run" src` | no match: no objective change was built, so no E card or economy report is due (R-0028 criterion 2) |
| `ls docs/reviews \| grep economy` | no `arcade`/`snake`/`run-escape` economy report, none needed |
| existence | `src/client/Games/_Template.luau`, `docs/ui/new-arcade-game-checklist.md`, R11 and R12 in `.claude/agents/ui-reviewer.md` |
| `grep -c "Hand-off"` | ticket-template 1, workflow 1, verifier-brief 1 (R-0030) |
| `grep -c "OVERLONG"` | product/README 1, agent-coordination 1, studio-gotchas 1, po-dispatch skill 2 (R-0031) |
| `grep -c "Hub and spoke"` | product/README 2, agent-coordination 1, workflow 1; the "received, doing X" rule is at `docs/agent-coordination.md:107` and `docs/product/README.md:51` (R-0032) |
| Hand-off sections in the packs | arcade-kit 1, arcade-retro-art 1, arcade-hud-juice 2, arcade-live-finish 1, arcade-replay-2d 4, arcade-replay-3d 6, po-kit-handoff-queue-hubspoke 5 mentions |

`lune run tests/run gamescreens`, `gamefx` and `leaveconfirm` match no spec file (the ledger's `gamescreens` is `arcadescreens` in the repo; the leave rule is covered by `gameshellrules`).
