-- The venue wheel turns at most once per throttle window.

return function(t)
	local Rules = t.load("src/shared/VenueWheelRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local min = Config.VenueWheel.MinSeconds

	t.equal("min throttle is 20s", min, 20)
	t.check("first spin turns the wheel", Rules.shouldTurn(nil, 100, min))
	t.check("a spin 5s later does not", not Rules.shouldTurn(100, 105, min))
	t.check("a spin just under the window does not", not Rules.shouldTurn(100, 100 + min - 0.01, min))
	t.check("a spin at the window does", Rules.shouldTurn(100, 100 + min, min))

	local turns = 0
	local last = nil
	for _, at in { 0, 5, 10, 19, 21, 26, 41 } do
		if Rules.shouldTurn(last, at, min) then
			turns += 1
			last = at
		end
	end
	t.equal("spins at 0,5,10,19,21,26,41 make 3 turns", turns, 3)

	local final = Rules.endAngle(30, Config.VenueWheel.Turns, 0.5)
	t.check(
		"the wheel makes the configured turns plus a stop",
		final >= 30 + 360 * Config.VenueWheel.Turns and final <= 30 + 360 * (Config.VenueWheel.Turns + 1)
	)
end
