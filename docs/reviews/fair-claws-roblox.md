# fair-claws: roblox-dev:roblox-reviewer audit (94551c3, cfa6cb3)

No Critical or High findings. One Medium and four Low. Read only, no tests run.

1. Medium. `src/server/WheelService.luau:181-190`: every `SetPityTarget` call does a full `DataService.push` and a Notice, refused calls included. On a temporary profile the push comes before the gap check. Spam of 1000 calls a second sends 1000 full profiles a second. Fix: on a refusal (gap or temporary profile) send nothing, or one Notice per window. Push only after a real target change.
2. Low. `WheelService.luau:179-180`: `lastPick` updates on refused calls too. Optional fix: update it only on calls that pass the gap check.
3. Low, older rule. `WheelService.luau:131-138`: `PityRules.spin` takes the meter before `DataService.addTickets`, and the result of `addTickets` is ignored. Fix: charge first, and call `PityRules.spin` and `grant` only when `addTickets` returns true.
4. Low. `src/shared/PityRules.luau:32-55`: `pickable` repeats the filter of `Catalog.pool(nil)` field by field. Fix: test membership in `Catalog.pool(nil)[TargetRarity]`, or share one filter function.
5. Low. `src/client/WheelMenu.luau:818-846`: after a refusal the picker's `State.changed` connection stays open until `U.WaitSeconds` ends. Bounded. Optional fix: disconnect on the first push where `target ~= id`.

Clean: remote type and length checks, `pickable` re-check, `sanitize` for old profiles (NaN, infinity, negative, future day, owned target), spin and target change in order with no yield, `onMatch` from server data with 60 points a UTC day, client connections removed on Destroying.
