--!nonstrict
-- The mutation list: deliberately injected bugs and the scenario that must catch each. Data only;
-- tests/mutation/run.luau applies them to a throwaway copy of the repo and tests/specs/mutation.spec.luau
-- keeps the list honest (every `find` must still occur exactly once in its file).
--
-- id        short name, also the argument to `lune run tests/mutation/run <id>`
-- bug       what the mutation breaks, in words
-- file      the game file changed, relative to the repo root
-- find      the exact text replaced (must occur exactly once)
-- replace   the text that goes in its place
-- runs      the file-name filter of the scenario file(s) to run (tests/run's first argument)
-- caughtBy  a fragment of the scenario name that must be reported failing ("[name] ...")

return {
	{
		id = "receipt-idempotency",
		bug = "a purchase id is granted every time it is delivered",
		file = "src/server/ReceiptRules.luau",
		find = [[	if ReceiptRules.seen(profile, purchaseId) then
		return "already"
	end
]],
		replace = "",
		runs = "shop.scenario",
		caughtBy = "a duplicate delivery of a granted purchase grants nothing more",
	},
	{
		id = "grant-twice",
		bug = "a ticket pack pays its tickets twice",
		file = "src/server/ShopService.luau",
		find = [[	DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))
	return true]],
		replace = [[	DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))
	DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))
	return true]],
		runs = "shop.scenario",
		caughtBy = "a purchase is granted once and saved with its receipt",
	},
	{
		id = "confirm-without-save",
		bug = "a receipt is confirmed even when the save holding it failed",
		file = "src/server/ShopService.luau",
		find = [[	if not DataService.save(player) then
		warn("[ShopService] Receipt not processed, save failed:", purchaseId)
		return NotProcessedYet
	end]],
		replace = [[	if not DataService.save(player) then
		warn("[ShopService] Receipt not processed, save failed:", purchaseId)
	end]],
		runs = "shop.scenario",
		caughtBy = "a failed save is not confirmed, and the retry grants once",
	},
	{
		id = "skip-daily-cap",
		bug = "the daily ticket caps never limit a payout",
		file = "src/server/PayoutRules.luau",
		find = "	local amount = math.max(0, math.min(wanted, cap - rec.earned))",
		replace = "	local amount = wanted",
		runs = "tickets.scenario",
		caughtBy = "versus tickets stop at the daily cap and come back after a day",
	},
	{
		id = "full-station",
		bug = "a player can sit in a taken seat of a running match",
		file = "src/server/StationService.luau",
		find = "	if seatedAt[player] or station.occupants[index] or station.match or station.ending then",
		replace = "	if seatedAt[player] or station.ending then",
		runs = "stations.scenario",
		caughtBy = "a third player and a taken seat cannot join a running or full station",
	},
	{
		id = "timer-early",
		bug = "a board-game turn timer fires ten times too early",
		file = "src/server/Games/TurnGame.luau",
		find = "	task.delay(seconds, function()\n		if self.alive and token == self.timerToken then",
		replace = "	task.delay(seconds / 10, function()\n		if self.alive and token == self.timerToken then",
		runs = "stations.scenario",
		caughtBy = "a turn that times out plays a random move, and two timeouts forfeit",
	},
	{
		id = "tournament-skips-final",
		bug = "the second semi-final is treated as the final: the champion is named without a final",
		file = "src/server/TournamentRules.luau",
		find = '	if index <= 2 then\n		loser.place = "semi"',
		replace = '	if index <= 1 then\n		loser.place = "semi"',
		runs = "tournament.scenario",
		caughtBy = "one player and three regulars play from sign-up to champion",
	},
	{
		id = "duels-off-at-signup",
		bug = "a player with Duels off can sign up for the tournament",
		file = "src/server/TournamentService.luau",
		find = [[	if duelsOff(player) then
		notice(player, "Turn Duels on to enter.")
		return
	end]],
		replace = "",
		runs = "tournament.scenario",
		caughtBy = "signing up is a choice",
	},
	{
		id = "remote-type-check",
		bug = "MogChallenge no longer checks that the target is a number",
		file = "src/server/MogService.luau",
		find = [[	if type(targetUserId) ~= "number" or not flow:allow(]],
		replace = [[	if not flow:allow(]],
		runs = "fuzz.scenario",
		caughtBy = "no malformed call to any remote raises, changes a balance, or kicks anyone",
	},
	{
		id = "pick-any-read",
		bug = "a pick is accepted for any read number",
		file = "src/server/MogService.luau",
		find = [[	if type(read) ~= "number" or read ~= m.rules.readsPlayed + 1 then]],
		replace = [[	if false then]],
		runs = "mog.scenario",
		caughtBy = "picks outside the window, for the wrong read or twice are rejected",
	},
	{
		id = "session-lock",
		bug = "another server's fresh session lock is ignored",
		file = "src/server/SessionLock.luau",
		find = '	return "held"\nend',
		replace = '	return "free"\nend',
		runs = "data.scenario",
		caughtBy = "another server's fresh lock makes a joiner wait, then kicks them",
	},
	{
		id = "final-save-keeps-lock",
		bug = "the final save on leaving keeps the session lock instead of releasing it",
		file = "src/server/DataService.luau",
		find = "			local session = if final then nil else SessionLock.claim(s.id, game.JobId, os.time())",
		replace = "			local session = SessionLock.claim(s.id, game.JobId, os.time())",
		runs = "data.scenario",
		caughtBy = "leaving does a final save that releases the lock",
	},
	{
		id = "aisle-walls-ignored",
		bug = "RegularService treats every wall as passable when it checks an aisle leg",
		file = "src/server/RegularService.luau",
		find = "		if hit.Instance.CanCollide then\n			return false\n		end",
		replace = "		if false then\n			return false\n		end",
		runs = "regulars.scenario",
		caughtBy = "a corner boxed in by walls is dropped, and nobody is placed on it",
	},
	{
		id = "score-guard-removed",
		bug = "TicketService no longer checks a solo-game score is a finite, non-negative number",
		file = "src/server/TicketService.luau",
		find = [[	if type(score) ~= "number" or score ~= score or score < 0 or score == math.huge then]],
		replace = "	if false then",
		runs = "tickets.scenario",
		caughtBy = "invalid scores pay nothing and leave the cap record valid",
	},
}
