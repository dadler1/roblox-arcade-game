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
		find = [[	return DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))]],
		replace = [[	DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))
	return DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))]],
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
		id = "grant-ignores-refusal",
		bug = "a purchase is confirmed even when DataService.addTickets refused the tickets (the player is charged and gets nothing)",
		file = "src/server/ShopService.luau",
		find = [[	return DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))]],
		replace = [[	DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))
	return true]],
		runs = "shop.scenario",
		caughtBy = "a ticket change DataService refuses is never confirmed as a purchase",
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
		id = "stop-any-round",
		bug = "a stop is accepted for any round number",
		file = "src/shared/ClashRules.luau",
		find = [[	if self.phase ~= "sweep" or type(round) ~= "number" or round ~= self.round then]],
		replace = [[	if self.phase ~= "sweep" or type(round) ~= "number" then]],
		runs = "clash.scenario",
		caughtBy = "the server judges a stop from its own clock: forged times, positions and scores change nothing",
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
		caughtBy = "invalid scores pay nothing and leave the pool record valid",
	},
	{
		id = "add-tickets-guard-removed",
		bug = "DataService.addTickets no longer refuses a NaN or infinite amount",
		file = "src/server/DataService.luau",
		find = [[	if not TicketWallet.isAmount(amount) then
		warn("[DataService] refused a ticket change that is not a finite number:", tostring(amount))
		return false
	end]],
		replace = "",
		runs = "tickets.scenario",
		caughtBy = "no ticket route can put NaN or infinity into a balance",
	},
	{
		id = "board-inf-guard-removed",
		bug = "BoardService.record accepts an infinite score and stores it in the profile",
		file = "src/server/BoardService.luau",
		find = [[ or score <= 0 or score == math.huge then]],
		replace = [[ or score <= 0 then]],
		runs = "tickets.scenario",
		caughtBy = "a leaderboard score that is not finite is never stored in the profile",
	},
	{
		id = "cap-record-check-removed",
		bug = "a saved arcade pool record with missing or non-numeric fields is trusted and throws or never resets",
		file = "src/server/PayoutRules.luau",
		find = [[	if rec.day ~= today or not isFinite(rec.earned) or type(rec.games) ~= "table" then]],
		replace = [[	if rec.day ~= today then]],
		runs = "tickets.scenario",
		caughtBy = "a damaged pool record in a save is repaired and pays normally",
	},
	{
		id = "pool-ceiling-removed",
		bug = "the shared arcade pool no longer stops at its daily total, so every game pays its own half rate on top",
		file = "src/server/PayoutRules.luau",
		find = "	local amount = math.min(desired, room)",
		replace = "	local amount = desired",
		runs = "tickets.scenario",
		caughtBy = "one pool is shared by every cabinet, so a week never pays more than 630",
	},
	{
		id = "pool-renews-off-midnight",
		bug = "the arcade pool renews at noon UTC instead of at UTC midnight",
		file = "src/server/PayoutRules.luau",
		find = "	local today = PayoutRules.utcDay(now)\n	if rec.day ~= today or",
		replace = "	local today = PayoutRules.utcDay(now + 12 * 60 * 60)\n	if rec.day ~= today or",
		runs = "tickets.scenario",
		caughtBy = "a farm that plays across UTC midnight gets two pools in the hours around it but never more than one a UTC day",
	},
	{
		id = "fizz-idle-pays",
		bug = "a Fizz Float round with no accepted input is no longer marked idle, so it counts for quests and the gift",
		file = "src/server/Games/FizzFloat.luau",
		find = [[	result.idle = #self.inputs == 0]],
		replace = [[	result.idle = false]],
		runs = "fizzfloat.scenario",
		caughtBy = "an idle round pays 0 and does not count for quests or the gift",
	},
	{
		id = "fizz-shares-basket-cap",
		bug = "Fizz Float draws from Basket Toss's full-rate share in the arcade pool instead of its own",
		file = "src/server/TicketService.luau",
		find = [["Fizz Float", "FizzFloat")]],
		replace = [["Fizz Float", "BasketToss")]],
		runs = "fizzfloat.scenario",
		caughtBy = "its own full-rate share",
	},
	{
		id = "fizz-future-inputs",
		bug = "Fizz Float's server accepts events from any time in the future, so one far-future report shuts out every real one after it (the replay needs events in order)",
		file = "src/server/Games/FizzFloat.luau",
		find = [[				and tick <= now + AHEAD_TICKS
]],
		replace = "",
		runs = "fizzfloat.scenario",
		caughtBy = "a report from the far future is dropped",
	},
	{
		id = "bumper-no-deck",
		bug = "a driver who gets out of a bumper car is left where the car was instead of being put on the deck",
		file = "src/server/BumperCarService.luau",
		find = [[		putOnDeck(humanoid.Parent, Rules.exitSpotFor(Plan, bay.index))
]],
		replace = "",
		runs = "bumpercars.scenario",
		caughtBy = "getting out puts the player on the deck within half a second",
	},
	{
		id = "bumper-prompt-stays-off",
		bug = "a parked bumper car's Drive prompt is not switched back on, so the bay is dead after one ride",
		file = "src/server/BumperCarService.luau",
		find = [[	bay.idle = nil
	bay.state = "free"
	refreshPrompt(bay)]],
		replace = [[	bay.idle = nil
	bay.state = "free"]],
		runs = "bumpercars.scenario",
		caughtBy = "however the drive ends, the car is home and the prompt is on",
	},
	{
		id = "bumper-strikes-never-trip",
		bug = "three strikes in 20 s never set the bumper car driver down",
		file = "src/server/BumperCarService.luau",
		find = [[	if tripped then
		setDown(bay, "strikes")]],
		replace = [[	if false then
		setDown(bay, "strikes")]],
		runs = "bumpercars.scenario",
		caughtBy = "a car outside the bounds, too high, too fast or tipped is put back",
	},
	{
		id = "bumper-taken-car-can-be-retaken",
		bug = "the Drive handler does not check that the bay is free, so a stale trigger sits a player in a car that is on its way home",
		file = "src/server/BumperCarService.luau",
		find = [[bay.state ~= "free" or not bay.car]],
		replace = [[not bay.car]],
		runs = "bumpercars.scenario",
		caughtBy = "getting out puts the player on the deck within half a second",
	},
	{
		id = "bumper-wires-template",
		bug = "a tagged bumper car template in ServerStorage can be wired as a bay's car",
		file = "src/server/BumperCarService.luau",
		find = [[if not car:IsA("Model") or not car:IsDescendantOf(workspace) or bayByCar[car] then]],
		replace = [[if not car:IsA("Model") or bayByCar[car] then]],
		runs = "bumpercars.scenario",
		caughtBy = "a tagged template in storage is never wired",
	},
}
