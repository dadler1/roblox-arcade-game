# play-with-friends: roblox-dev:roblox-reviewer audit (1c3694d)

One Medium and four Low findings.

1. Medium. `src/server/StationService.luau:1022-1026` with `src/client/Results.luau:512-524`: repeat "yes" taps use up the `MaxVotes` budget (4), so a later `FireServer(false)` is ignored. The `chunkyButton` `onClick` is on `Activated` (`UI.luau:594`) and still fires when `Active = false`. A player who taps yes 4 times and then closes the card can still be seated when the partner says yes. Fix (server): always handle `yes == false` before the count, or count only calls that change state. Fix (client): a local `voted` flag in the Play `onClick`.
2. Low. `src/server/StationService.luau:1296-1300`: players already in the server when the service starts get no `noteJoin`. Fix: call `StationService.noteJoin(player, joinData(player))` in that loop too.
3. Low. `src/server/StationService.luau:995-1009`: one poll loop per open vote. Bounded. No fix now.
4. Low. `src/server/StationService.luau:1055` and `InviteRules.luau:35`: anyone can forge `LaunchData`. It only feeds the `JoinedFromInvite` count. Never attach a reward to it.
5. Low. `src/client/Invite.luau:31-37`: an error from `CanSendGameInviteAsync` is cached for `CheckCacheSeconds`. Fix: on `ok == false`, leave `checkedAt` nil or set a short retry.

Clean: boolean-only remote, only players in a server-opened vote, seat, distance and window re-checked on the server, two yeses give one start, leave and respawn end the vote, SocialService calls in pcall, client connections removed.
Not verified: whether `sit()` then `checkStart` can start a match after only the first of two seats in `startTogether` (lines 943-945).
