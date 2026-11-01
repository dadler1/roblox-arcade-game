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
end
