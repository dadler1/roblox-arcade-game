## Test plan

One row per acceptance criterion. The designer fills the first column when the card is written; the pipeline adds the layer from the card's Lane and Risk; whoever runs the test fills the evidence and status.

Layers: L0 static, L1 unit and data (Lune), L2 server integration (Lune with fakes), L3 world and boot audit (Studio), L4 player simulation and devices (Studio), L5 multi-client, L6 release smoke. Status: `todo`, `pass`, `fail`, `blocked` or `n/a` (say why).

| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| <criterion copied from the card> | L1 | `lune run tests/run <name>` | `scripts/check.sh` output | todo |
| <criterion that needs the engine> | L3 | <audit id> | `reports/<date>-<slug>/<file>.json` | todo |

Required layers by Lane and Risk:

| Lane or Risk | Required layers |
|---|---|
| Fix | L1 |
| Standard | L1 and L2 |
| UI | add L4 (device matrix) |
| Economy | add the economy simulator report |
| Risk high | add L2 receipts and data tests, and a re-run after fixes |
| Venue or world | add L3 |
