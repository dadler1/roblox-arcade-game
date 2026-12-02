# first-claw-sooner: roblox-dev:roblox-reviewer audit (commit 7dc34c4)

No Critical or High defects.

1. Low. `src/client/FirstHint.luau:390-419`: after the claw stage ends (FirstSpin, then `guide = nil`), the loop keeps polling every 0.25 s for the session. Fix: break when `State.profile.guide == nil` after a stage was shown.
2. Low. `src/client/FirstHint.luau:267-290` with 406: when the player can pay but no claw cabinet is streamed in, `retarget` rebuilds the candidate tables every 0.25 s. Fix: retarget only after `RetargetSeconds` while the claws set is empty, or when the claw tag fires.
3. Low. `src/client/FirstHint.luau:279,286`: the claw map is keyed by `GetFullName()`. Two cabinets with the same name in one parent overwrite each other. Fix: key by the Instance.
4. Low, older than this commit. `src/server/DataService.luau:468`: a temporary (outage) profile is `ProfileSchema.new()`, so a veteran gets the cabinet and claw hints. Fix: `guideStage` returns nil when `s.temporary`.
5. Low. `src/server/DataService.luau:140-144`: `ClawOffered` is written at the first push after match 1, even if the hint cannot show yet. Accepted as intended (PO 11).
6. Note. `src/shared/Config.luau:792`: date 2026-12-02 is Daniel's decision date in the PO record (time zone). No change (PO 11).

Clean: profile safety for old profiles, welcome grant only for `migration == "new"` inside the locked `UpdateAsync`, no new remotes, client connections made once.
