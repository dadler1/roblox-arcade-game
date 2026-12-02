-- Seating rules: Play Again only soon after the result and near the seat, and
-- seats accept only the player the station put there.

return function(t)
	local SeatRules = t.load("src/server/SeatRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local window = Config.PlayAgain.Seconds
	local reach = Config.PlayAgain.MaxDistance

	local station = { name = "RunEscape_3" }
	local entry = SeatRules.remember(station, 100)

	t.equal("remembers the station", entry.station, station)
	t.check("fresh and near is allowed", SeatRules.playAgainAllowed(entry, 105, 4))
	t.check("allowed right at the edge", SeatRules.playAgainAllowed(entry, 100 + window, reach))
	t.check("expired is refused", not SeatRules.playAgainAllowed(entry, 100 + window + 5, 4))
	t.check("25 s after the result is refused", not SeatRules.playAgainAllowed(entry, 125, 4))
	t.check("too far is refused", not SeatRules.playAgainAllowed(entry, 105, 30))
	t.check("just past the range is refused", not SeatRules.playAgainAllowed(entry, 105, reach + 0.1))
	t.check("no entry is refused", not SeatRules.playAgainAllowed(nil, 105, 4))
	t.check("no character is refused", not SeatRules.playAgainAllowed(entry, 105, nil))
	t.check("a cleared entry is refused", not SeatRules.playAgainAllowed(nil, 101, 1))

	local alice, bob = { name = "Alice" }, { name = "Bob" }
	t.check("the tracked player may sit", SeatRules.occupantAllowed(alice, alice))
	t.check("an untracked seat refuses everyone", not SeatRules.occupantAllowed(nil, alice))
	t.check("someone else's seat is refused", not SeatRules.occupantAllowed(alice, bob))
	t.check("a non-player occupant is refused", not SeatRules.occupantAllowed(alice, nil))

	-- "Play again together" (R-0082 criterion 5): which finished matches offer it.
	local function offer(over: { [string]: any }): boolean
		local m = { gameType = "Checkers", humans = 2, rosterSize = 2 }
		for k, v in over do
			m[k] = v
		end
		return SeatRules.playTogetherOffered(m)
	end
	for _, game in { "Checkers", "Mancala", "FourInRow", "SpellVolley", "BrickBuddies", "BottleSplash", "TowerStack", "SnackTray" } do
		t.check(game .. " with two humans offers it", offer({ gameType = game }))
	end
	t.check("Mountain Racers does not", not offer({ gameType = "MountainRacers" }))
	t.check("a solo cabinet does not", not offer({ gameType = "Snake", humans = 1, rosterSize = 1 }))
	t.check("a forfeit does not", not offer({ forfeit = true }))
	t.check("a partner who left does not (leaver)", not offer({ leaver = 2, humans = 1 }))
	t.check("a partner who left does not (one human at the end)", not offer({ humans = 1 }))
	t.check("a bot match does not", not offer({ botMatch = true }))
	t.check("a practice round does not", not offer({ practice = true, humans = 1, rosterSize = 1, gameType = "TowerStack" }))
	t.check("a three-player roster does not", not offer({ rosterSize = 3, humans = 2 }))

	-- Who may vote and be seated (criterion 9): the server's own state only.
	local window, near = Config.PlayTogether.Seconds, Config.PlayTogether.MaxDistance
	local function allowed(over: { [string]: any }): boolean
		local c = { inVote = true, now = 100, closesAt = 100 + window, distance = 3, seated = false, seatFree = true }
		for k, v in over do
			c[k] = v
		end
		if c.distance == false then
			c.distance = nil -- no character
		end
		return SeatRules.playTogetherAllowed(c)
	end
	local rows = {
		{ "a voter near a free seat inside the window", {}, true },
		{ "at the edge of the range", { distance = near }, true },
		{ "just past the range", { distance = near + 0.1 }, false },
		{ "no character", { distance = false }, false },
		{ "not in the vote (a stranger)", { inVote = false }, false },
		{ "seated somewhere else", { seated = true }, false },
		{ "the old seat taken", { seatFree = false }, false },
		{ "the window ended", { now = 100 + window }, false },
	}
	for _, row in rows do
		t.equal("playTogetherAllowed: " .. row[1], allowed(row[2]), row[3])
	end
	t.check("the window is a server cap of about 12 s", window >= 8 and window <= 20)
end
