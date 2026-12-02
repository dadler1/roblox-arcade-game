# pet-book-milestones: roblox-dev:roblox-reviewer audit (73f80fa)

No Critical, High or Medium findings. Each goal pays once per profile. Read only, no tests run.

Clean:
- Double pay: `PetMilestones.claim` sets `claimed[id] = true` before the payment (`src/shared/PetMilestones.luau:152`), nothing yields before the grant, a failed payment clears the flag (line 163), and `credited()` stops a second pay after a throw (`src/server/PetMilestoneService.luau:44-49`). Flag and tickets save together.
- Remote: string id, at most `MaxId`, known goal id; count and amount from server data and Config; `Config.RemoteGuard.PetMilestoneClaim` 1/s burst 4, cleared on leave.
- Old profiles: `ProfileSchema.luau:326` runs `PetMilestones.sanitize`; at most 16 keys.
- Client: connections removed when the panel is destroyed (`src/client/Menus.luau:1879-1887`).

Low:
1. `src/server/DevCommands.luau:1045`: `pickPlayer(a, ...)` gets `a`, which is also the pet count or goal id. Studio only. Fix: call `pickPlayer(...)` without `a`.
2. `src/client/Menus.luau:1630-1640`: `celebrate` delays still add ticket frames after the book closes. No leak. Fix: return early when `alive` is false.
3. `src/server/PetMilestoneService.luau:40-41`: sanitizes only a non-table field. Safe because `reconcile` cleans it on load. No fix.

Not read: `RemoteGuard.luau` (assumed keyed by player).
