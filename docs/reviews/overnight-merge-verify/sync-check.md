# Sync check, 2026-11-16 (verifier-overnight-merge)

Studio: id 86add18f-c0d4-4156-85bc-4a9ec3f5a7cd, place 138310403112781 "[RELEASE] Aura Arcade", Edit mode. Rojo not running (`tasklist`: no rojo.exe).
Command: `scripts/studio/studio-hashes.luau` through `execute_luau` (Edit), lock held for under 1 minute and released.

Result: **Studio does not hold main.** The script list Studio returned (about 230 scripts) lacks every file the overnight merge added and still holds files the merge deleted:

| Missing in Studio (in git at ad4c704) | Still in Studio (deleted in git by aura P8) |
| --- | --- |
| shared/Sim/FizzFloat, server/Games/FizzFloat, client/Games/FizzFloat | server/MogRules, client/MogStage (both deleted in git) |
| server/MasteryService, shared/MasteryRules, MasteryAura, MasteryLayout | shared/MogPedestals (trimmed in git, so its hash differs) |
| server/BumperCarService, shared/BumperRules, BumperRinkPlan | |
| server/BallPitBuild, BallPitService, client/BallPit, shared/BallPitPlan, BallPitSim | |

Every engine criterion for the six requirements would therefore run on code that is not the code under test. Per `docs/product/verifier-brief.md` the Studio stretches were stopped here.
